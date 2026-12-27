import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:split_wise/firebase/group_service.dart';
import 'package:split_wise/models/group.dart';
import 'package:split_wise/models/group_member.dart';
import 'package:split_wise/screens/groups_page/add_friends_to_group.dart';
import 'package:split_wise/theme/app_theme.dart';
import 'package:split_wise/theme/custom_widgets.dart';

class GroupSettingsPage extends StatefulWidget {
  final Group group;

  const GroupSettingsPage({super.key, required this.group});

  @override
  State<GroupSettingsPage> createState() => _GroupSettingsPageState();
}

class _GroupSettingsPageState extends State<GroupSettingsPage> {
  late TextEditingController _nameController;
  late GroupType _selectedType;
  late Map<String, GroupMember> _draftMembersMap;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.group.name);
    _selectedType = widget.group.type;
    _draftMembersMap = Map<String, GroupMember>.from(widget.group.members);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// Commits all draft changes (name, type, members list) to Firestore in a single atomic update WriteBatch
  Future<void> _updateGroup() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Group name cannot be empty')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final groupService = Provider.of<GroupService>(context, listen: false);
      await groupService.updateGroup(
        groupId: widget.group.id,
        name: _nameController.text.trim(),
        type: _selectedType,
        membersMap: _draftMembersMap,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Group updated successfully')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating group: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteGroup() async {
    final groupService = Provider.of<GroupService>(context, listen: false);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Group'),
        content: Text('Are you sure you want to delete "${widget.group.name}"? This will permanently remove all expenses in this group.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.negative)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await groupService.deleteGroup(widget.group.id);
        if (mounted) {
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting group: $e')),
          );
        }
      }
    }
  }

  /// Removes member from local draft state in memory ONLY (no Firestore write)
  void _removeMemberFromDraft(String memberId) {
    setState(() {
      _draftMembersMap.remove(memberId);
    });
  }

  /// Navigates to AddFriendsToGroupScreen in draft mode
  Future<void> _openAddFriendsDraft() async {
    final result = await Navigator.push<Map<String, GroupMember>>(
      context,
      MaterialPageRoute(
        builder: (context) => AddFriendsToGroupScreen(
          groupId: widget.group.id,
          initialMembersMap: _draftMembersMap,
          isDraftMode: true,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _draftMembersMap.clear();
        _draftMembersMap.addAll(result);
      });
    }
  }

  /// Strictly read-only share/copy handler (zero Firestore writes)
  void _shareInviteCode(Group group, GroupMember member) async {
    final code = member.inviteCode;
    if (code == null || code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tap the top-right tick mark to save and generate code')),
      );
      return;
    }

    final message = "Hey ${member.displayName}, join '${group.name}' using invite code: $code";

    await Share.share(message, subject: 'SplitWise Group Invite Code');

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invite Code for ${member.displayName}: $code'),
          action: SnackBarAction(
            label: 'Copy Code',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final entries = _draftMembersMap.entries.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Settings'),
        actions: [
          _isSaving
              ? const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.check_rounded, color: AppColors.primary, size: 28),
                  tooltip: 'Save Group Changes',
                  onPressed: _updateGroup,
                ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group Details Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Group Information',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Group Name',
                        prefixIcon: Icon(Icons.group_work_outlined),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Group Type',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildTypeChip(GroupType.trip, 'Trip', Icons.flight_takeoff_rounded, AppColors.tripColor),
                        _buildTypeChip(GroupType.home, 'Home', Icons.home_rounded, AppColors.homeColor),
                        _buildTypeChip(GroupType.couple, 'Couple', Icons.favorite_rounded, AppColors.coupleColor),
                        _buildTypeChip(GroupType.other, 'Other', Icons.groups_rounded, AppColors.otherColor),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Members Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Members (${entries.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _openAddFriendsDraft,
                          icon: const Icon(Icons.person_add_outlined, size: 18),
                          label: const Text('Add'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: entries.length,
                      separatorBuilder: (context, index) => const Divider(height: 12),
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final memberId = entry.key;
                        final member = entry.value;
                        final isCurrentUser = currentUser != null && memberId == currentUser.uid;

                        final String titleText = isCurrentUser
                            ? '${member.displayName} (You)'
                            : (member.isClaimed ? member.displayName : '${member.displayName} (Pending)');

                        String? subtitleText;
                        if (member.isClaimed && member.linkedAccountName != null && member.linkedAccountName != member.displayName) {
                          subtitleText = 'Account: ${member.linkedAccountName}';
                        } else if (!member.isClaimed) {
                          subtitleText = member.inviteCode != null ? 'Code: ${member.inviteCode}' : 'Tap tick to generate code';
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: AvatarCircle(name: member.displayName, radius: 20),
                          title: Text(
                            titleText,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                          ),
                          subtitle: subtitleText != null
                              ? Text(
                                  subtitleText,
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                )
                              : null,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!member.isClaimed)
                                IconButton(
                                  icon: const Icon(Icons.share_rounded, color: AppColors.primary, size: 20),
                                  tooltip: 'Share Invite Code',
                                  onPressed: () => _shareInviteCode(widget.group, member),
                                ),
                              if (!isCurrentUser)
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline_rounded, color: AppColors.negative),
                                  tooltip: 'Remove Member',
                                  onPressed: () => _removeMemberFromDraft(memberId),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Delete Group Button
            Card(
              color: AppColors.negative.withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.negative.withValues(alpha: 0.2)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Danger Zone',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.negative,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Deleting a group permanently removes all member lists and expenses associated with it.',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.negative,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _deleteGroup,
                        icon: const Icon(Icons.delete_forever_rounded),
                        label: const Text('Delete Group'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeChip(GroupType value, String label, IconData icon, Color categoryColor) {
    final isSelected = _selectedType == value;
    return ChoiceChip(
      selectedColor: categoryColor.withValues(alpha: 0.15),
      side: isSelected ? BorderSide(color: categoryColor, width: 1.5) : BorderSide.none,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: isSelected ? categoryColor : AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? categoryColor : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _selectedType = selected ? value : GroupType.other);
      },
    );
  }
}
