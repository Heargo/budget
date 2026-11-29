import 'dart:convert';

import 'package:share_plus/share_plus.dart';

import '../../domain/certificate_sharer.dart';

/// [CertificateSharer] on the Android share sheet (`share_plus`).
class ShareCertificateSharer implements CertificateSharer {
  const ShareCertificateSharer();

  @override
  Future<void> share(String certificatePem) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            utf8.encode(certificatePem),
            mimeType: 'application/x-pem-file',
          ),
        ],
        fileNameOverrides: ['budget-enable-banking.pem'],
      ),
    );
  }
}
