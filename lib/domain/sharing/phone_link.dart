/// Link with the second phone of a joint account (ADR 0008), a boundary faked
/// in tests.
abstract interface class PhoneLink {
  /// Listens on the local network and loads [paired]. Does nothing when started.
  Future<void> start();

  /// Closes the port and cuts what is under way.
  Future<void> stop();

  /// Text of the QR code to show; null when stopped.
  String? get invitation;

  /// Asks the phone of a scanned [invitation] to pair. Throws an [Exception]
  /// when the text is not an invitation or the phone cannot be reached.
  Future<PairingAttempt> join(String invitation);

  /// Pairing requests of a phone that scanned [invitation].
  Stream<PairingAttempt> get pairingRequests;

  /// The paired phone, known once [start] has completed.
  PairedPhone? get paired;

  /// Unpairs: the other phone is refused from now on.
  Future<void> forget();

  /// Sends [request] to the paired phone and returns its answer.
  /// Throws [PhoneUnreachable] on any failure.
  Future<Map<String, Object?>> exchange(Map<String, Object?> request);

  /// Answers the requests of the paired phone; refused while null.
  set responder(
    Future<Map<String, Object?>> Function(Map<String, Object?> request)? value,
  );
}

/// The one phone paired with this one.
class PairedPhone {
  const PairedPhone({required this.id, this.name});

  final String id;

  /// Name of the device when the link knows it; the screens name the phone
  /// after the other person.
  final String? name;
}

/// A pairing under way: both users compare [code], then confirm or reject.
abstract interface class PairingAttempt {
  /// Six digits, the same on both phones.
  String get code;

  /// True when the other phone confirmed too: both are then paired.
  Future<bool> confirm();

  Future<void> reject();
}

/// The paired phone did not answer: absent, refusing or cut.
class PhoneUnreachable implements Exception {
  const PhoneUnreachable();

  @override
  String toString() => 'PhoneUnreachable';
}

/// QR code reader of the phone.
abstract interface class QrScanner {
  /// False when the platform has no reader.
  bool get supported;

  /// Text of the QR code read; null when cancelled or not [supported].
  /// Throws [QrScannerUnavailable] when the reader cannot open.
  Future<String?> scan();
}

/// The reader could not open (Play services module absent or still loading).
class QrScannerUnavailable implements Exception {
  const QrScannerUnavailable();

  @override
  String toString() => 'QrScannerUnavailable';
}
