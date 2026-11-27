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
