import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/utils/invite_code_helper.dart';

void main() {
  group('InviteCodeHelper Tests', () {
    test('generateInviteCode produces 6-character uppercase alphanumeric code', () {
      final code = InviteCodeHelper.generateInviteCode();

      expect(code.length, equals(6));
      expect(RegExp(r'^[A-Z0-9]{6}$').hasMatch(code), isTrue);
    });

    test('generateInviteCode excludes ambiguous characters 0, O, 1, I', () {
      for (int i = 0; i < 50; i++) {
        final code = InviteCodeHelper.generateInviteCode();
        expect(code.contains('0'), isFalse);
        expect(code.contains('O'), isFalse);
        expect(code.contains('1'), isFalse);
        expect(code.contains('I'), isFalse);

        for (final char in code.split('')) {
          expect(InviteCodeHelper.alphabet.contains(char), isTrue);
        }
      }
    });

    test('generateInviteCode generates unique codes', () {
      final codes = <String>{};
      for (int i = 0; i < 100; i++) {
        codes.add(InviteCodeHelper.generateInviteCode());
      }
      expect(codes.length, equals(100));
    });
  });
}
