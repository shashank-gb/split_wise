import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:split_wise/firebase/group_service.dart';
import 'package:split_wise/models/group.dart';
import 'package:split_wise/screens/groups_page/create_group_screen.dart';
import 'package:split_wise/screens/groups_page/group_expenses_screen.dart';
import 'package:split_wise/theme/app_theme.dart';
import 'package:split_wise/theme/custom_widgets.dart';

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key});

  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  @override
  Widget build(BuildContext context) {
    final groupService = Provider.of<GroupService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Groups'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
            tooltip: 'Join with Code',
            onPressed: () => _showJoinWithCodeDialog(context),
          ),
        ],
      ),
      body: StreamBuilder<List<Group>>(
        stream: groupService.getGroups(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: AppColors.negative),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final groups = snapshot.data ?? [];

          if (groups.isEmpty) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const EmptyStateWidget(
                  icon: Icons.groups_outlined,
                  title: 'No Groups Yet',
                  description: 'Create a group for your trip, apartment, or shared bills to start splitting expenses.',
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _navigateToCreateGroup(context),
                      icon: const Icon(Icons.group_add_rounded),
                      label: const Text('Create a Group'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showJoinWithCodeDialog(context),
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      label: const Text('Join with Code'),
                    ),
                  ],
                ),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: groups.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final group = groups[index];
              return _buildGroupCard(group);
            },
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'groups_page_join_fab',
            onPressed: () => _showJoinWithCodeDialog(context),
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.primary,
            tooltip: 'Join with Code',
            child: const Icon(Icons.qr_code_scanner_rounded),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'groups_page_fab',
            onPressed: () => _navigateToCreateGroup(context),
            icon: const Icon(Icons.group_add_rounded),
            label: const Text('New Group'),
          ),
        ],
      ),
    );
  }

  void _navigateToCreateGroup(BuildContext context) async {
    final navigator = Navigator.of(context);
    final groupId = await navigator.push<String>(
      MaterialPageRoute(builder: (context) => const CreateGroupScreen()),
    );

    if (groupId != null) {
      final groupDoc = await FirebaseFirestore.instance.collection('groups').doc(groupId).get();
      if (!mounted) return;
      if (groupDoc.exists) {
        final newGroup = Group.fromMap(groupDoc.data()!, groupDoc.id);
        navigator.push(
          MaterialPageRoute(builder: (context) => GroupExpensesScreen(group: newGroup)),
        );
      }
    }
  }

  void _showJoinWithCodeDialog(BuildContext context) {
    final codeController = TextEditingController();
    bool isVerifying = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                  SizedBox(width: 10),
                  Text('Join Group with Code'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Enter the 6-character invite code provided by your group member:',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: codeController,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                      color: AppColors.primaryDark,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'X7K9P2',
                      counterText: '',
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isVerifying ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isVerifying
                      ? null
                      : () async {
                          final code = codeController.text.trim().toUpperCase();
                          if (code.length != 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a valid 6-character code')),
                            );
                            return;
                          }

                          setModalState(() => isVerifying = true);

                          try {
                            final groupService = Provider.of<GroupService>(context, listen: false);
                            final inviteDoc = await groupService.fetchInviteCodeDoc(code);

                            if (inviteDoc == null || !inviteDoc.exists) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Invalid or already used invite code')),
                                );
                              }
                              return;
                            }

                            final data = inviteDoc.data() as Map<String, dynamic>;
                            final groupId = data['g'] ?? data['groupId'] ?? '';
                            final groupName = data['gn'] ?? data['groupName'] ?? 'Group';
                            final pendingName = data['pn'] ?? data['pendingName'] ?? 'Member';

                            final groupDoc = await FirebaseFirestore.instance.collection('groups').doc(groupId).get();
                            if (groupDoc.exists) {
                              final group = Group.fromMap(groupDoc.data()!, groupDoc.id);
                              final currentUser = FirebaseAuth.instance.currentUser;
                              if (currentUser != null && (group.memberIds.contains(currentUser.uid) || group.members.containsKey(currentUser.uid))) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('You have already joined this group')),
                                  );
                                }
                                return;
                              }
                            }

                            if (context.mounted) {
                              Navigator.pop(context); // Close code entry dialog
                              _showConfirmClaimDialog(context, inviteDoc, groupName, pendingName);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error verifying code: $e')),
                              );
                            }
                          } finally {
                            if (context.mounted) {
                              setModalState(() => isVerifying = false);
                            }
                          }
                        },
                  child: isVerifying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Verify Code'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showConfirmClaimDialog(
    BuildContext context,
    DocumentSnapshot inviteDoc,
    String groupName,
    String pendingName,
  ) {
    bool isClaiming = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text('Confirm Membership'),
              content: Text(
                'Join group "$groupName" as "$pendingName"?\n\nYour account will be linked to all expenses in this group.',
                style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, height: 1.4),
              ),
              actions: [
                TextButton(
                  onPressed: isClaiming ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isClaiming
                      ? null
                      : () async {
                          setModalState(() => isClaiming = true);
                          try {
                            final groupService = Provider.of<GroupService>(context, listen: false);
                            await groupService.claimPendingMemberWithCode(inviteDoc);

                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Successfully joined "$groupName"!')),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to join group: $e')),
                              );
                            }
                          } finally {
                            if (context.mounted) {
                              setModalState(() => isClaiming = false);
                            }
                          }
                        },
                  child: isClaiming
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Confirm & Join'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildGroupCard(Group group) {
    return Dismissible(
      key: Key(group.id),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(
          color: AppColors.negative.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
            SizedBox(width: 8),
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Delete Group'),
              content: Text('Are you sure you want to delete "${group.name}"? This action cannot be undone.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Delete', style: TextStyle(color: AppColors.negative)),
                ),
              ],
            );
          },
        );
      },
      onDismissed: (direction) async {
        try {
          final groupService = Provider.of<GroupService>(context, listen: false);
          await groupService.deleteGroup(group.id);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${group.name} deleted')),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to delete: ${e.toString()}')),
            );
          }
        }
      },
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => GroupExpensesScreen(group: group),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                AvatarCircle(
                  name: group.name,
                  radius: 26,
                  backgroundColor: AppColors.primaryLight,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              group.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          CategoryBadge(type: group.type),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.people_outline_rounded,
                            size: 15,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${group.members.length} members',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(group.createdAt),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('MMM d, y').format(date);
  }
}
