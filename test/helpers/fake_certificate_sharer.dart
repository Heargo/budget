import 'package:budget/domain/certificate_sharer.dart';

/// Records the certificates the user shared instead of opening the Android sheet.
class FakeCertificateSharer implements CertificateSharer {
  final List<String> shared = [];

  @override
  Future<void> share(String certificatePem) async => shared.add(certificatePem);
}
