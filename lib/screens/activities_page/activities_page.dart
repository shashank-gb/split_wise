import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:split_wise/firebase/activity_service.dart';
import 'package:split_wise/firebase/group_service.dart';
import 'package:split_wise/models/activity.dart';
import 'package:split_wise/models/group.dart';
import 'package:split_wise/services/ad_unit_ids.dart';
import 'package:split_wise/services/app_config_service.dart';
import 'package:split_wise/theme/app_theme.dart';
import 'package:split_wise/theme/custom_widgets.dart';
import 'package:split_wise/theme/native_ad_card.dart';

class ActivitiesPage extends StatelessWidget {
  const ActivitiesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final activityService = Provider.of<ActivityService>(context, listen: false);
    final groupService = Provider.of<GroupService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recent Activity'),
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<List<Group>>(
        stream: groupService.getGroups(),
        builder: (context, groupSnapshot) {
          if (groupSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final groups = groupSnapshot.data ?? [];
          final userGroupIds = groups.map((g) => g.id).where((id) => id.isNotEmpty).toList();

          if (userGroupIds.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.history_toggle_off_rounded,
              title: 'No Activity Logged Yet',
              description: 'Create or join a group to start tracking activity feed.',
            );
          }

          final Map<String, String> groupNamesMap = {
            for (final g in groups) g.id: g.name,
          };

          return StreamBuilder<List<ActivityLog>>(
            stream: activityService.getActivitiesForUserGroups(userGroupIds),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error loading activities: ${snapshot.error}',
                    style: const TextStyle(color: AppColors.negative),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }

              final rawActivities = snapshot.data ?? [];

              // Client-side guard filtering out any log whose groupId is not in user's joined groups
              final userGroupIdSet = userGroupIds.toSet();
              final activities = rawActivities
                  .where((log) => userGroupIdSet.contains(log.groupId))
                  .toList();

              if (activities.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.history_toggle_off_rounded,
                  title: 'No Activity Logged Yet',
                  description: 'Group creations, expense additions, edits, and settlements will automatically appear in this activity feed.',
                );
              }

              final interval = AdUnitIds.useTestAds
                  ? 2
                  : AppConfigService.instance.currentConfig.nativeAdInterval;

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: activities.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final activity = activities[index];
                  final itemTile = _buildActivityItem(activity, groupNamesMap);
                  if ((index + 1) % interval == 0) {
                    return Column(
                      children: [
                        itemTile,
                        const NativeAdCard(),
                      ],
                    );
                  }
                  return itemTile;
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildActivityItem(ActivityLog activity, Map<String, String> groupNamesMap) {
    final iconData = _getIconForType(activity.type);
    final iconColor = _getColorForType(activity.type);
    final displayActor = _resolveActorDisplayName(activity);
    final displayGroupName = _resolveGroupDisplayName(activity, groupNamesMap);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon Badge
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(iconData, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        activity.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        _formatTime(activity.timestamp),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activity.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      AvatarCircle(name: displayActor, radius: 10),
                      const SizedBox(width: 6),
                      Text(
                        displayActor,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      if (displayGroupName.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        const Text('•', style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            displayGroupName,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _resolveActorDisplayName(ActivityLog activity) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId != null && activity.actorId == currentUserId) {
      return 'You';
    }
    if (activity.actorName.isNotEmpty && !activity.actorName.startsWith('pending_')) {
      return activity.actorName;
    }
    if (activity.userName.isNotEmpty && !activity.userName.startsWith('pending_')) {
      return activity.userName;
    }
    return 'Member';
  }

  String _resolveGroupDisplayName(ActivityLog activity, Map<String, String> groupNamesMap) {
    if (groupNamesMap.containsKey(activity.groupId)) {
      return groupNamesMap[activity.groupId]!;
    }
    if (activity.groupName.isNotEmpty && activity.groupName != activity.groupId) {
      return activity.groupName;
    }
    return 'Group';
  }

  IconData _getIconForType(ActivityType type) {
    switch (type) {
      case ActivityType.groupCreate:
        return Icons.group_add_rounded;
      case ActivityType.groupUpdate:
        return Icons.edit_note_rounded;
      case ActivityType.groupDelete:
        return Icons.group_remove_rounded;
      case ActivityType.expenseAdd:
        return Icons.receipt_long_rounded;
      case ActivityType.expenseDelete:
        return Icons.delete_outline_rounded;
      case ActivityType.settleUp:
        return Icons.handshake_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  Color _getColorForType(ActivityType type) {
    switch (type) {
      case ActivityType.groupCreate:
        return AppColors.primary;
      case ActivityType.groupUpdate:
        return AppColors.tripColor;
      case ActivityType.groupDelete:
        return AppColors.negative;
      case ActivityType.expenseAdd:
        return AppColors.accent;
      case ActivityType.expenseDelete:
        return AppColors.negative;
      case ActivityType.settleUp:
        return AppColors.otherColor;
      default:
        return AppColors.textSecondary;
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM dd').format(dateTime);
    }
  }
}
