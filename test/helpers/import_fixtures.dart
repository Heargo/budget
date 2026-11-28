import 'dart:io';

import 'package:budget/domain/file_gateway.dart';

import 'fake_file_gateway.dart';

/// A gateway whose picker answers with `test/fixtures/import/sample.xlsx`.
FakeFileGateway sampleImportGateway() => FakeFileGateway(
  pickResult: PickedFile(
    name: 'sample.xlsx',
    bytes: File('test/fixtures/import/sample.xlsx').readAsBytesSync(),
  ),
);

/// A gateway whose picker answers with `test/fixtures/legacy/sample.mmbackup`.
FakeFileGateway sampleBackupGateway() => FakeFileGateway(
  pickResult: PickedFile(
    name: 'sample.mmbackup',
    bytes: File('test/fixtures/legacy/sample.mmbackup').readAsBytesSync(),
  ),
);

/// A gateway whose picker answers with a file that is neither a workbook nor
/// a backup.
FakeFileGateway unknownFileGateway() => FakeFileGateway(
  pickResult: PickedFile(name: 'notes.txt', bytes: 'hello'.codeUnits),
);
