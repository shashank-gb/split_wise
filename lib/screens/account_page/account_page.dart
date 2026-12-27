import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:split_wise/auth_services.dart';
import 'package:split_wise/models/app_user.dart';
import 'package:split_wise/screens/google_sign_in_screen.dart';
import 'package:split_wise/services/app_config_service.dart';
import 'package:split_wise/services/user_service.dart';
import 'package:split_wise/theme/app_theme.dart';
import 'package:split_wise/theme/custom_widgets.dart';
import 'package:url_launcher/url_launcher.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final config = AppConfigService.instance.currentConfig;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 12),
            // User Profile Header Card (bound to real-time StreamBuilder)
            if (firebaseUser != null)
              StreamBuilder<AppUser?>(
                stream: UserService.instance.watchCurrentUser(firebaseUser.uid),
                builder: (context, snapshot) {
                  final appUser = snapshot.data ?? UserService.instance.currentUser;
                  final displayName = appUser?.displayName ?? firebaseUser.displayName ?? 'User';
                  final email = appUser?.email ?? firebaseUser.email ?? 'No email available';

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          AvatarCircle(
                            name: displayName,
                            imageUrl: appUser?.photoUrl ?? firebaseUser.photoURL,
                            radius: 42,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  displayName,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.primary),
                                tooltip: 'Edit Name',
                                onPressed: () => _showEditNameDialog(context, firebaseUser.uid, displayName),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            email,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.g_mobiledata_rounded, size: 20, color: AppColors.primary),
                                SizedBox(width: 4),
                                Text(
                                  'Signed in with Google',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 16),

            // Subscription Plan & Ad Tier Card
            if (firebaseUser != null)
              StreamBuilder<AppUser?>(
                stream: UserService.instance.watchCurrentUser(firebaseUser.uid),
                builder: (context, snapshot) {
                  final appUser = snapshot.data ?? UserService.instance.currentUser;
                  final currentPlan = appUser?.effectivePlan ?? SubscriptionPlan.free;

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.workspace_premium_rounded, color: AppColors.primary),
                                  SizedBox(width: 8),
                                  Text(
                                    'Subscription Plan',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: currentPlan == SubscriptionPlan.pro
                                      ? AppColors.primary
                                      : (currentPlan == SubscriptionPlan.lite
                                          ? AppColors.tripColor
                                          : AppColors.surfaceSubtle),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  currentPlan.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: currentPlan == SubscriptionPlan.free
                                        ? AppColors.textPrimary
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _getPlanDescription(currentPlan),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Switch Tier (Testing Mode):',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _buildTierChip(
                                context,
                                firebaseUser.uid,
                                SubscriptionPlan.free,
                                'Free (₹0)',
                                currentPlan == SubscriptionPlan.free,
                              ),
                              const SizedBox(width: 6),
                              _buildTierChip(
                                context,
                                firebaseUser.uid,
                                SubscriptionPlan.lite,
                                'Lite (₹50/mo)',
                                currentPlan == SubscriptionPlan.lite,
                              ),
                              const SizedBox(width: 6),
                              _buildTierChip(
                                context,
                                firebaseUser.uid,
                                SubscriptionPlan.pro,
                                'Pro (₹100/mo)',
                                currentPlan == SubscriptionPlan.pro,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 16),

            // Minimal App Details Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.info_outline_rounded, color: AppColors.primary),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SplitWise Application',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Version 1.0.0',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Buy Me A Coffee Support Card (Rendered only if showBuyMeACoffee is true & URL is non-empty)
            if (config.showBuyMeACoffee && config.buyMeACoffeeUrl.isNotEmpty)
              Card(
                color: const Color(0xFFFFFBEB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFFDE68A), width: 1.5),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _openCoffeeUrl(context, config.buyMeACoffeeUrl),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_cafe_rounded,
                            color: Color(0xFFD97706),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Buy Me a Coffee ☕',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Support app development & server logs',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.open_in_new_rounded,
                          color: Color(0xFFD97706),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 32),

            // Sign Out Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.negative,
                  side: BorderSide(color: AppColors.negative.withValues(alpha: 0.4), width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _showSignOutDialog(context),
                icon: const Icon(Icons.logout_rounded, color: AppColors.negative),
                label: const Text(
                  'Sign Out',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.negative,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditNameDialog(BuildContext context, String uid, String currentName) {
    final controller = TextEditingController(text: currentName);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.edit_rounded, color: AppColors.primary),
                  SizedBox(width: 10),
                  Text('Edit Display Name'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Enter your updated profile name (propagates to all groups & activity logs):',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Display Name',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final newName = controller.text.trim();
                          if (newName.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Name cannot be empty')),
                            );
                            return;
                          }

                          setModalState(() => isSaving = true);
                          try {
                            await UserService.instance.updateDisplayName(uid, newName);
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Profile name updated to "$newName"')),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to update name: $e')),
                              );
                            }
                          } finally {
                            if (context.mounted) {
                              setModalState(() => isSaving = false);
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Save Name'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openCoffeeUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) _showBuyCoffeeSheet(context);
      }
    } catch (_) {
      if (context.mounted) _showBuyCoffeeSheet(context);
    }
  }

  Widget _buildTierChip(
    BuildContext context,
    String uid,
    SubscriptionPlan plan,
    String label,
    bool isSelected,
  ) {
    return Expanded(
      child: InkWell(
        onTap: () async {
          await UserService.instance.updateSubscription(
            uid: uid,
            plan: plan,
            status: plan == SubscriptionPlan.free ? 'none' : 'active',
          );
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Switched plan to ${plan.name.toUpperCase()}')),
            );
          }
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryLight : AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  String _getPlanDescription(SubscriptionPlan plan) {
    switch (plan) {
      case SubscriptionPlan.free:
        return 'Free Tier (₹0): Standard experience with Banner, Native, Interstitial, and Rewarded ads.';
      case SubscriptionPlan.lite:
        return 'Lite Tier (₹50/mo): Clean UI experience. All Banner, Native, and Interstitial ads disabled. Rewarded ad enabled for PDF export.';
      case SubscriptionPlan.pro:
        return 'Pro Tier (₹100/mo): 100% Ad-Free experience. ALL ads disabled across the entire app including PDF exports.';
    }
  }

  void _showBuyCoffeeSheet(BuildContext context) {
    final config = AppConfigService.instance.currentConfig;
    final coffeeUrl = config.buyMeACoffeeUrl.isNotEmpty ? config.buyMeACoffeeUrl : 'https://buymeacoffee.com/shashankgb';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFFBEB),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_cafe_rounded,
                  color: Color(0xFFD97706),
                  size: 36,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Buy Me a Coffee ☕',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'If SplitWise saved you time and hassle, consider supporting the developer with a small contribution!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),

              // Buy Me A Coffee Link Row
              _buildSupportTile(
                context,
                icon: Icons.link_rounded,
                title: coffeeUrl.replaceAll('https://', ''),
                subtitle: 'Tap to copy donation web link',
                copyText: coffeeUrl,
              ),
              const SizedBox(height: 12),

              // UPI Payment ID Row
              _buildSupportTile(
                context,
                icon: Icons.qr_code_rounded,
                title: 'gb.shashank@sbi',
                subtitle: 'Tap to copy UPI ID for GPay / PhonePe / Paytm',
                copyText: 'gb.shashank@sbi',
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD97706),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSupportTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String copyText,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFD97706)),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.copy_rounded, size: 20, color: AppColors.primary),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: copyText));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Copied "$copyText" to clipboard!'),
                duration: const Duration(seconds: 2),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _showSignOutDialog(BuildContext context) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out of your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _signOut(context);
            },
            child: const Text('Sign Out', style: TextStyle(color: AppColors.negative)),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    try {
      await authService.signOut();

      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const GoogleSignInScreen()),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error signing out: ${e.toString()}')),
        );
      }
    }
  }
}
