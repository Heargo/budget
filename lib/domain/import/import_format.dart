import 'package:archive/archive.dart';

enum ImportFormat { xlsx, legacyBackup, unknown }

const _legacyDb = 'MyFinance.db';
const _workbook = 'xl/workbook.xml';

/// Decodes the zip that starts at the first `PK\x03\x04` signature (the legacy
/// backup has a few header bytes before it). Null when there is none.
///
/// Some writers record the central directory offset from the start of the
/// whole file, header included; once the header is cut off, the offsets are
/// too large by its length. In that case the missing bytes are padded back.
Archive? decodeZipFromSignature(List<int> bytes) {
  final start = _signatureIndex(bytes);
  if (start < 0) return null;
  final zip = start == 0 ? bytes : bytes.sublist(start);
  try {
    final archive = ZipDecoder().decodeBytes(zip);
    if (archive.isNotEmpty) return archive;
    final pad = _missingPrefix(zip);
    if (pad <= 0) return archive;
    return ZipDecoder().decodeBytes([...List.filled(pad, 0), ...zip]);
  } catch (_) {
    return null;
  }
}

int _signatureIndex(List<int> bytes) {
  for (var i = 0; i + 3 < bytes.length; i++) {
    if (bytes[i] == 0x50 &&
        bytes[i + 1] == 0x4B &&
        bytes[i + 2] == 0x03 &&
        bytes[i + 3] == 0x04) {
      return i;
    }
  }
  return -1;
}

/// How many bytes the central directory offset overshoots, from the last
/// end-of-central-directory record (`PK\x05\x06`).
int _missingPrefix(List<int> zip) {
  for (var i = zip.length - 22; i >= 0; i--) {
    if (zip[i] == 0x50 &&
        zip[i + 1] == 0x4B &&
        zip[i + 2] == 0x05 &&
        zip[i + 3] == 0x06) {
      int u32(int at) =>
          zip[at] | zip[at + 1] << 8 | zip[at + 2] << 16 | zip[at + 3] << 24;
      return u32(i + 16) - (i - u32(i + 12));
    }
  }
  return 0;
}

ImportFormat detectImportFormat(List<int> bytes) {
  final archive = decodeZipFromSignature(bytes);
  if (archive == null) return ImportFormat.unknown;
  if (archive.findFile(_legacyDb) != null) return ImportFormat.legacyBackup;
  if (archive.findFile(_workbook) != null) return ImportFormat.xlsx;
  return ImportFormat.unknown;
}
