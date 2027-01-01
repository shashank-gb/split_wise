import 'package:cloud_firestore/cloud_firestore.dart';

enum SubscriptionPlan { free, lite, pro }

class AppUser {
  final String uid;
  final String displayName;
  final String? email;
  final String? phone;
  final String? photoUrl;
  final List<String> lookupTokens; // Normalized "email:..." and "phone:..." tokens
  final SubscriptionPlan plan;
  final String subscriptionStatus; // none, active, expired, cancelled, grace_period
  final DateTime? subscriptionExpiresAt;
  final String? subscriptionProductId;
  final String? purchaseToken;
  final int dailyTxCount;
  final String lastTxResetDate;
  final String? fcmToken;
  final DateTime createdAt;
  final DateTime updatedAt;

  AppUser({
    required this.uid,
    required this.displayName,
    this.email,
    this.phone,
    this.photoUrl,
    required this.lookupTokens,
    required this.plan,
    required this.subscriptionStatus,
    this.subscriptionExpiresAt,
    this.subscriptionProductId,
    this.purchaseToken,
    required this.dailyTxCount,
    required this.lastTxResetDate,
    this.fcmToken,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Alias for backward compatibility in Dart
  String get name => displayName;

  bool get isSubscriptionActive {
    final status = subscriptionStatus.toLowerCase();
    final isActiveStatus = status == 'active' || status == 'grace_period';
    if (!isActiveStatus) return false;
    if (subscriptionExpiresAt == null) return true;
    return subscriptionExpiresAt!.isAfter(DateTime.now());
  }

  SubscriptionPlan get effectivePlan {
    if (isSubscriptionActive) return plan;
    return SubscriptionPlan.free;
  }

  /// UI Ads (Banner, Native, Interstitial) enabled for FREE tier only
  bool get showUiAds => effectivePlan == SubscriptionPlan.free;

  /// Rewarded Ads (PDF export) enabled for FREE and LITE tiers only
  bool get showRewardedAds =>
      effectivePlan == SubscriptionPlan.free || effectivePlan == SubscriptionPlan.lite;

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    DateTime parseDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
      return DateTime.now();
    }

    DateTime? parseNullableDate(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
      return null;
    }

    final planStr = (data['pl'] ?? data['plan'] ?? 'free').toString().toLowerCase();
    final planEnum = SubscriptionPlan.values.firstWhere(
      (e) => e.name == planStr,
      orElse: () => SubscriptionPlan.free,
    );

    return AppUser(
      uid: doc.id,
      displayName: data['dn'] ?? data['displayName'] ?? data['name'] ?? 'User',
      email: data['e'] ?? data['email'] as String?,
      phone: data['p'] ?? data['phone'] as String?,
      photoUrl: data['pu'] ?? data['photoUrl'] as String?,
      lookupTokens: List<String>.from(data['lt'] ?? data['lookupTokens'] ?? []),
      plan: planEnum,
      subscriptionStatus: data['ss'] ?? data['subscriptionStatus'] ?? 'none',
      subscriptionExpiresAt: parseNullableDate(data['se'] ?? data['subscriptionExpiresAt']),
      subscriptionProductId: data['sp'] ?? data['subscriptionProductId'],
      purchaseToken: data['pt'] ?? data['purchaseToken'],
      dailyTxCount: (data['dc'] ?? data['dailyTxCount'] ?? 0) as int,
      lastTxResetDate: data['lr'] ?? data['lastTxResetDate'] ?? '',
      fcmToken: data['ft'] ?? data['fcmToken'],
      createdAt: parseDate(data['ca'] ?? data['createdAt']),
      updatedAt: parseDate(data['ua'] ?? data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'dn': displayName,
      'e': email,
      'p': phone,
      'pu': photoUrl,
      'lt': lookupTokens,
      'pl': plan.name,
      'ss': subscriptionStatus,
      'se': subscriptionExpiresAt != null ? Timestamp.fromDate(subscriptionExpiresAt!) : null,
      'sp': subscriptionProductId,
      'pt': purchaseToken,
      'dc': dailyTxCount,
      'lr': lastTxResetDate,
      'ft': fcmToken,
      'ca': Timestamp.fromDate(createdAt),
      'ua': FieldValue.serverTimestamp(),
    };
  }
}
