import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/utils/identity_helper.dart';

void main() {
  group('IdentityHelper Tests', () {
    test('emailToken normalizes case and trims whitespace', () {
      expect(IdentityHelper.emailToken('  Test.User@Example.COM '), equals('email:test.user@example.com'));
      expect(IdentityHelper.emailToken(''), isNull);
      expect(IdentityHelper.emailToken(null), isNull);
    });

    test('phoneToken strips non-numeric characters except plus', () {
      expect(IdentityHelper.phoneToken(' +1 (555) 123-4567 '), equals('phone:+15551234567'));
      expect(IdentityHelper.phoneToken(''), isNull);
      expect(IdentityHelper.phoneToken(null), isNull);
    });

    test('newPendingId generates unique pending_<uuid> string', () {
      final id1 = IdentityHelper.newPendingId();
      final id2 = IdentityHelper.newPendingId();

      expect(id1.startsWith('pending_'), isTrue);
      expect(id2.startsWith('pending_'), isTrue);
      expect(id1, isNot(equals(id2)));
    });
  });
}
