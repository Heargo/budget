import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/banking/enable_banking_source.dart';
import '../data/banking/key_backup.dart';
import '../data/banking/system_auth_browser.dart';
import '../data/db/database.dart';
import '../data/files/system_backup_destination.dart';
import '../data/files/system_file_gateway.dart';
import '../data/link/android_qr_scanner.dart';
import '../data/link/lan_phone_link.dart';
import '../data/link/mdns_discovery.dart';
import '../data/repositories/drift_account_repository.dart';
import '../data/repositories/drift_annual_habit_repository.dart';
import '../data/repositories/drift_bank_sync_repository.dart';
import '../data/repositories/drift_category_repository.dart';
import '../data/repositories/drift_log_repository.dart';
import '../data/repositories/drift_scheduled_payment_repository.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../data/repositories/drift_sharing_repository.dart';
import '../data/repositories/drift_transaction_repository.dart';
import '../data/secure/android_banking_key.dart';
import '../data/secure/memory_secret_store.dart';
import '../data/secure/secure_secret_store.dart';
import '../data/secure/share_certificate_sharer.dart';
import '../domain/account_repository.dart';
import '../domain/annual_habit_repository.dart';
import '../domain/auth_browser.dart';
import '../domain/backup_destination.dart';
import '../domain/bank_source.dart';
import '../domain/bank_sync_repository.dart';
import '../domain/banking_key.dart';
import '../domain/category_repository.dart';
import '../domain/certificate_sharer.dart';
import '../domain/clock.dart';
import '../domain/file_gateway.dart';
import '../domain/log_repository.dart';
import '../domain/scheduled_payment_repository.dart';
import '../domain/secret_store.dart';
import '../domain/settings_repository.dart';
import '../domain/sharing/phone_link.dart';
import '../domain/sharing/sharing_repository.dart';
import '../domain/transaction_repository.dart';
import 'bank_connection.dart';

/// Overridden in `main` (on-disk database) and in tests (in-memory).
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final clockProvider = Provider<Clock>((ref) => const SystemClock());

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => DriftAccountRepository(ref.watch(databaseProvider)),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => DriftCategoryRepository(ref.watch(databaseProvider)),
);

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => DriftTransactionRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(ref.watch(databaseProvider)),
);

final scheduledPaymentRepositoryProvider = Provider<ScheduledPaymentRepository>(
  (ref) => DriftScheduledPaymentRepository(ref.watch(databaseProvider)),
);

final annualHabitRepositoryProvider = Provider<AnnualHabitRepository>(
  (ref) => DriftAnnualHabitRepository(ref.watch(databaseProvider)),
);

final bankSyncRepositoryProvider = Provider<BankSyncRepository>(
  (ref) => DriftBankSyncRepository(ref.watch(databaseProvider)),
);

final logRepositoryProvider = Provider<LogRepository>(
  (ref) => DriftLogRepository(ref.watch(databaseProvider)),
);

final sharingRepositoryProvider = Provider<SharingRepository>(
  (ref) => DriftSharingRepository(ref.watch(databaseProvider)),
);

/// The link with the second phone of a joint account, on the local network.
/// Read it only when an account is, or is being, shared: nothing listens
/// before `start`. Overridden in tests.
final phoneLinkProvider = Provider<PhoneLink>((ref) {
  final link = LanPhoneLink(
    secrets: ref.watch(secretStoreProvider),
    discovery: MdnsDiscovery(),
  );
  ref.onDispose(() => unawaited(link.stop()));
  return link;
});

/// The QR code reader of the phone; overridden in tests.
final qrScannerProvider = Provider<QrScanner>(
  (ref) => const AndroidQrScanner(),
);

/// The bank behind the sync: Enable Banking. `main` swaps in the simulated
/// source in demo mode; tests override it.
final bankSourceProvider = Provider<BankSource>(
  (ref) => EnableBankingSource.lazy(
    clientFactory: () => ref.read(bankConnectionProvider).client(),
    store: ref.watch(secretStoreProvider),
  ),
);

/// The system file picker; overridden in tests.
final fileGatewayProvider = Provider<FileGateway>(
  (ref) => const SystemFileGateway(),
);

/// Where automatic backups are written (a folder chosen with the system
/// picker); overridden in tests.
final backupDestinationProvider = Provider<BackupDestination>(
  (ref) => SystemBackupDestination(),
);

/// The Enable Banking signing key (Android Keystore); overridden in tests.
final bankingKeyProvider = Provider<BankingKey>(
  (ref) => const AndroidBankingKey(),
);

/// PBKDF2 iterations of a key backup; tests lower it.
final keyBackupIterationsProvider = Provider<int>(
  (ref) => defaultKeyBackupIterations,
);

/// Fewest PBKDF2 iterations accepted when opening a backup; tests lower it.
final keyBackupMinIterationsProvider = Provider<int>(
  (ref) => defaultMinKeyBackupIterations,
);

/// Makes the key and certificate to back up and import; tests return a fixture.
final keyMaterialGeneratorProvider =
    Provider<Future<BankingKeyMaterial> Function()>(
      (ref) => generateBankingKeyMaterial,
    );

/// Encrypted storage for the application id; overridden in tests.
/// Keystore-backed on Android only: libsecret crashes the app without a
/// keyring (Linux desktop, Xvfb), so elsewhere secrets stay in memory.
final secretStoreProvider = Provider<SecretStore>(
  (ref) => defaultTargetPlatform == TargetPlatform.android
      ? const SecureSecretStore()
      : MemorySecretStore(),
);

/// The share sheet for the certificate; overridden in tests.
final certificateSharerProvider = Provider<CertificateSharer>(
  (ref) => const ShareCertificateSharer(),
);

/// HTTP client for the Enable Banking API; overridden in tests.
final bankHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// The system browser and the return link of the bank consent; overridden in
/// tests.
final authBrowserProvider = Provider<AuthBrowser>((ref) => SystemAuthBrowser());
