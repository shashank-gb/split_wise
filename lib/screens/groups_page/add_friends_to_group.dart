import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:split_wise/firebase/group_service.dart';
import 'package:split_wise/models/group_member.dart';
import 'package:split_wise/theme/app_theme.dart';
import 'package:split_wise/theme/custom_widgets.dart';

class _FriendItem {
  final String id;
  final GroupMember member;
  _FriendItem(this.id, this.member);
}

class AddFriendsToGroupScreen extends StatefulWidget {
  final String groupId;
  final List<String>? friends;
  final Map<String, GroupMember>? initialMembersMap;
  final bool isDraftMode;

  const AddFriendsToGroupScreen({
    super.key,
    required this.groupId,
    this.friends,
    this.initialMembersMap,
    this.isDraftMode = false,
  });

  @override
  State<AddFriendsToGroupScreen> createState() =>
      _AddFriendsToGroupScreenState();
}

class _AddFriendsToGroupScreenState extends State<AddFriendsToGroupScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Map<String, GroupMember> _selectedFriendsMap = {};
  final List<_FriendItem> _allFriends = [];
  List<_FriendItem> _filteredFriends = [];
  String _currentUserId = '';
  bool _isSaving = false;

  final GroupService _groupService = GroupService();

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _currentUserId = user?.uid ?? '';

    if (widget.initialMembersMap != null && widget.initialMembersMap!.isNotEmpty) {
      _selectedFriendsMap.addAll(widget.initialMembersMap!);
    } else if (user != null) {
      _selectedFriendsMap[user.uid] = GroupMember(
        displayName: user.displayName ?? 'You',
        isClaimed: true,
        photoUrl: user.photoURL,
        linkedAccountName: user.displayName,
      );
    }
    _loadFriends();
  }

  Future<void> _loadFriends() async {
    try {
      final friendsMap = await _groupService.getAllMembersFromAllGroupsAsFriends();
      setState(() {
        _allFriends.clear();
        friendsMap.forEach((id, member) {
          _allFriends.add(_FriendItem(id, member));
        });
        _filteredFriends = _allFriends;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load friends: $e')),
        );
      }
    }
  }

  Future<void> _saveFriendsToGroup() async {
    if (widget.isDraftMode) {
      Navigator.pop(context, _selectedFriendsMap);
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (_selectedFriendsMap.isNotEmpty) {
        await _groupService.addMembersToGroup(widget.groupId, _selectedFriendsMap);
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add friends: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _searchFriends(String query) {
    setState(() {
      _filteredFriends = _allFriends.where((item) {
        return item.member.displayName.toLowerCase().contains(query.toLowerCase());
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedEntries = _selectedFriendsMap.entries.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Friends to Group'),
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
              : TextButton(
                  onPressed: _saveFriendsToGroup,
                  child: const Text(
                    'Done',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search friends or enter new name...',
                prefixIcon: Icon(Icons.search_rounded),
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: _searchFriends,
            ),
          ),

          // Selected Friends Horizontal Avatar Row
          if (selectedEntries.isNotEmpty)
            Container(
              height: 90,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: selectedEntries.length,
                itemBuilder: (context, index) {
                  final entry = selectedEntries[index];
                  final isCurrentUser = entry.key == _currentUserId;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            AvatarCircle(name: entry.value.displayName, radius: 24),
                            if (!isCurrentUser)
                              Positioned(
                                right: 0,
                                top: 0,
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedFriendsMap.remove(entry.key);
                                    });
                                  },
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      color: AppColors.negative,
                                      shape: BoxShape.circle,
                                    ),
                                    padding: const EdgeInsets.all(2),
                                    child: const Icon(Icons.close, size: 12, color: Colors.white),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 64,
                          child: Text(
                            isCurrentUser ? '${entry.value.displayName} (You)' : entry.value.displayName,
                            style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          const Divider(height: 1),

          // Friends List
          Expanded(
            child: _filteredFriends.isEmpty && _searchController.text.isNotEmpty
                ? ListTile(
                    leading: const Icon(Icons.person_add_rounded, color: AppColors.primary),
                    title: Text('Add "${_searchController.text}" to this group'),
                    onTap: () async {
                      final newName = _searchController.text.trim();
                      if (newName.isNotEmpty) {
                        final entry = await _groupService.resolveOrBuildMember(displayName: newName);
                        setState(() {
                          _selectedFriendsMap[entry.key] = entry.value;
                          _searchController.clear();
                          _searchFriends('');
                        });
                      }
                    },
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: _filteredFriends.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, indent: 64),
                    itemBuilder: (context, index) {
                      final friendItem = _filteredFriends[index];
                      final isSelected = _selectedFriendsMap.containsKey(friendItem.id);

                      return ListTile(
                        leading: AvatarCircle(name: friendItem.member.displayName, radius: 20),
                        title: Text(
                          friendItem.member.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 24)
                            : const Icon(Icons.add_circle_outline_rounded, color: AppColors.textMuted, size: 24),
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedFriendsMap.remove(friendItem.id);
                            } else {
                              _selectedFriendsMap[friendItem.id] = friendItem.member;
                            }
                          });
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
