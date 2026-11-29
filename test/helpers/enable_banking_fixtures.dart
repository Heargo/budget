import 'dart:io';

/// The raw JSON of `test/fixtures/enable_banking/<name>.json`.
String enableBankingFixture(String name) =>
    File('test/fixtures/enable_banking/$name.json').readAsStringSync();
