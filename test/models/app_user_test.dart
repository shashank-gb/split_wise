import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/models/app_user.dart';

void main() {
  group('AppUser Model Tests', () {
    test('Subscription plan tier getters and compact key serialization', () {
      final freeUser = AppUser(
        uid: 'u1',
        displayName: 'Shashank GB',
        lookupTokens: const ['email:free@example.com'],
        plan: SubscriptionPlan.free,
        subscriptionStatus: 'none',
        dailyTxCount: 0,
        lastTxResetDate: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final map = freeUser.toFirestore();
      expect(map['dn'], equals('Shashank GB'));
      expect(map['pl'], equals('free'));
      expect(map['lt'], contains('email:free@example.com'));

      expect(freeUser.displayName, equals('Shashank GB'));
      expect(freeUser.name, equals('Shashank GB'));
      expect(freeUser.showUiAds, isTrue);
      expect(freeUser.showRewardedAds, isTrue);

      final proUser = AppUser(
        uid: 'u2',
        displayName: 'Pro User',
        lookupTokens: const ['email:pro@example.com'],
        plan: SubscriptionPlan.pro,
        subscriptionStatus: 'active',
        dailyTxCount: 0,
        lastTxResetDate: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(proUser.showUiAds, isFalse);
      expect(proUser.showRewardedAds, isFalse);
    });
  });
}
