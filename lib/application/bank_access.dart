import 'dart:convert';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/banking/key_backup.dart';
import '../domain/budget_error.dart';
import '../domain/file_gateway.dart';
import '../domain/secret_store.dart';
import 'providers.dart';

/// What the « Accès bancaire » card shows.
enum BankAccessStatus { notConfigured, configured, keyInvalidated }

/// Reads the key and the application id; refreshed after each change.
final bankAccessStatusProvider = FutureProvider.autoDispose<BankAccessStatus>((
  ref,
) async {
  try {
    final hasKey = await ref.watch(bankingKeyProvider).exists();
    final id = await ref
        .watch(secretStoreProvider)
        .read(SecretKeys.applicationId);
    return hasKey && id != null && id.isNotEmpty
        ? BankAccessStatus.configured
        : BankAccessStatus.notConfigured;
  } on KeyInvalidated {
    return BankAccessStatus.keyInvalidated;
  } on MissingPluginException {
    // No Keystore plugin on this platform (desktop, tests without fakes).
    return BankAccessStatus.notConfigured;
  }
});

/// Creates the key pair (replacing any previous one).
Future<void> generateBankingKey(WidgetRef ref) async {
  await ref.read(bankingKeyProvider).generate();
  ref.invalidate(bankAccessStatusProvider);
}

/// Shortest passphrase accepted for a key backup.
const minPassphraseLength = 12;

/// Whether [passphrase] is long enough and [confirmation] repeats it.
bool isValidNewPassphrase(String passphrase, String confirmation) =>
    passphrase.length >= minPassphraseLength && passphrase == confirmation;

/// Makes a key outside the Keystore, saves it encrypted with [passphrase],
/// and only then imports it into the Keystore. False (nothing imported) when
/// the user did not save the backup.
Future<bool> generateAndBackupKey(WidgetRef ref, String passphrase) async {
  final material = await ref.read(keyMaterialGeneratorProvider)();
  try {
    final bytes = await encryptKeyBackup(
      material,
      passphrase,
      iterations: ref.read(keyBackupIterationsProvider),
    );
    final saved = await ref
        .read(fileGatewayProvider)
        .saveFile(
          suggestedName: keyBackupFileName(ref.read(clockProvider).now()),
          bytes: bytes,
          mimeType: 'application/json',
        );
    if (!saved) return false;
    await ref
        .read(bankingKeyProvider)
        .importKey(material.pkcs8, material.certificatePem);
    ref.invalidate(bankAccessStatusProvider);
    return true;
  } finally {
    material.wipe();
  }
}

/// Imports the key of a chosen file: a backup (needs [passphrase]) or an
/// unencrypted PEM. Throws [WrongPassphrase] or [InvalidKeyFile], importing
/// nothing.
Future<void> importKeyFile(
  WidgetRef ref,
  PickedFile file, {
  String? passphrase,
}) async {
  final BankingKeyMaterial material;
  switch (detectKeyFile(file.bytes)) {
    case KeyFileKind.backup:
      material = await decryptKeyBackup(
        file.bytes,
        passphrase ?? '',
        minIterations: ref.read(keyBackupMinIterationsProvider),
      );
    case KeyFileKind.pem:
      material = readPrivateKeyPem(utf8.decode(file.bytes));
    case KeyFileKind.invalid:
      throw const InvalidKeyFile();
  }
  try {
    await ref
        .read(bankingKeyProvider)
        .importKey(material.pkcs8, material.certificatePem);
    ref.invalidate(bankAccessStatusProvider);
  } finally {
    material.wipe();
  }
}

/// Hands the certificate to the share sheet.
Future<void> shareBankingCertificate(WidgetRef ref) async {
  final pem = await ref.read(bankingKeyProvider).certificatePem();
  await ref.read(certificateSharerProvider).share(pem);
}

/// Stores the application id; false (nothing written) when it is not a UUID.
Future<bool> saveApplicationId(WidgetRef ref, String id) async {
  if (!isValidApplicationId(id)) return false;
  await ref
      .read(secretStoreProvider)
      .write(SecretKeys.applicationId, id.trim());
  ref.invalidate(bankAccessStatusProvider);
  return true;
}

/// New key; the old Enable Banking registration (and its id) is now unusable.
Future<void> regenerateBankingKey(WidgetRef ref) async {
  await ref.read(secretStoreProvider).delete(SecretKeys.applicationId);
  await generateBankingKey(ref);
}
