import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/banking_key.dart';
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
