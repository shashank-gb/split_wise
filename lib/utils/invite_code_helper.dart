import 'dart:math';

class InviteCodeHelper {
  /// Unambiguous uppercase alphanumeric alphabet (excluding 0, O, 1, I)
  static const String alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// Generates a random 6-character invite code
  static String generateInviteCode({int length = 6}) {
    final rand = Random.secure();
    final buffer = StringBuffer();
    for (int i = 0; i < length; i++) {
      buffer.write(alphabet[rand.nextInt(alphabet.length)]);
    }
    return buffer.toString();
  }
}
