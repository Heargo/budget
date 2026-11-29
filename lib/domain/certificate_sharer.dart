/// Hands the public certificate to the user (system share sheet).
abstract interface class CertificateSharer {
  Future<void> share(String certificatePem);
}
