import 'dart:convert';
import 'dart:io';

/// The frozen v1 contract, as written by the export of `DemoData`.
String backupV1Json() =>
    File('test/fixtures/backup/v1.json').readAsStringSync();

/// The v1 contract with [edit] applied to its decoded JSON.
String editedBackupJson(void Function(Map<String, dynamic> json) edit) {
  final json = jsonDecode(backupV1Json()) as Map<String, dynamic>;
  edit(json);
  return jsonEncode(json);
}

/// A valid backup of the demo accounts and categories holding only two
/// operations: Auchan (tx-03) and Navigo (tx-04).
String twoOperationBackupJson() => editedBackupJson((json) {
  final keep = {'tx-03', 'tx-04'};
  json['transactions'] = [
    for (final t in json['transactions'] as List<dynamic>)
      if (keep.contains((t as Map<String, dynamic>)['id'])) t,
  ];
  json['scheduledPayments'] = <dynamic>[];
});

/// [json] as the bytes of a picked file.
List<int> backupBytes(String json) => utf8.encode(json);
