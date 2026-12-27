import 'package:uuid/uuid.dart';

class IdentityHelper {
  static const _uuid = Uuid();

  /// Normalizes email addresses into lookup tokens: "email:user@example.com"
  static String? emailToken(String? email) {
    if (email == null || email.trim().isEmpty) return null;
    return 'email:${email.trim().toLowerCase()}';
  }

  /// Normalizes phone numbers into lookup tokens: "phone:+1234567890"
  static String? phoneToken(String? phone) {
    if (phone == null || phone.trim().isEmpty) return null;
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return null;
    return 'phone:$cleaned';
  }

  /// Generates an immutable placeholder ID for pending, not-yet-installed members: "pending_<uuid>"
  static String newPendingId() {
    return 'pending_${_uuid.v4()}';
  }

  // Aliases for compatibility
  static String? normalizeEmail(String? email) => emailToken(email);
  static String? normalizePhone(String? phone) => phoneToken(phone);
  static String generatePendingMemberId() => newPendingId();
}
