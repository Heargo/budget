/// Days before the end of the consent from which the home screen warns.
const bankExpiryWarningDays = 7;

/// Whether the consent ending at [validUntil] ends within the warning window
/// (or already ended) at [now].
bool bankAccessExpiresSoon(DateTime validUntil, DateTime now) =>
    validUntil.difference(now.toUtc()) <=
    const Duration(days: bankExpiryWarningDays);
