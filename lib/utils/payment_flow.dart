// Shared payment / booking status logic (Paymob + Fatoorak, backend contract).

/// Polling: between 5–10s per spec; single constant for UI timers.
const Duration kPaymentPollInterval = Duration(seconds: 8);

/// Max time to poll while `pending` / `processing` (webhook may lag).
const Duration kPaymentPollMaxDuration = Duration(seconds: 120);

/// Normalized lowercase status string.
String normalizePaymentStatus(String? raw) =>
    (raw ?? '').trim().toLowerCase();

/// `payments` table: pending | completed | failed | refunded
bool isPaymentRecordCompleted(String? status) =>
    normalizePaymentStatus(status) == 'completed';

bool isPaymentRecordTerminalFailure(String? status) {
  final s = normalizePaymentStatus(status);
  return s == 'failed' || s == 'refunded';
}

/// Service booking: pending | processing | paid | failed | expired | refunded | partially_refunded
bool isBookingPaymentPaid(String? status) =>
    normalizePaymentStatus(status) == 'paid';

bool isBookingPaymentPending(String? status) {
  final s = normalizePaymentStatus(status);
  return s == 'pending' || s == 'processing';
}

bool isBookingPaymentTerminalFailure(String? status) {
  final s = normalizePaymentStatus(status);
  return s == 'failed' || s == 'expired';
}

bool isBookingPaymentRefunded(String? status) {
  final s = normalizePaymentStatus(status);
  return s == 'refunded' || s == 'partially_refunded';
}

/// Store/comics purchase row `status` (backend-dependent).
bool isPurchaseRowPaid(String? status) {
  final s = normalizePaymentStatus(status);
  return s == 'paid' ||
      s == 'completed' ||
      s == 'success' ||
      s == 'succeeded';
}

bool isPurchaseRowFailed(String? status) {
  final s = normalizePaymentStatus(status);
  return s == 'failed' || s == 'cancelled' || s == 'canceled';
}

/// Extract nested `data` from standard API envelope.
Map<String, dynamic> unwrapDataMap(Map<String, dynamic> res) {
  final d = res['data'];
  if (d is Map<String, dynamic>) return d;
  if (d is Map) return d.cast<String, dynamic>();
  return {};
}
