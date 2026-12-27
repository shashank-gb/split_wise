class GroupMember {
  final String displayName;
  final bool isClaimed;
  final String? photoUrl;
  final String? inviteToken; // Token e.g. "email:..." or "phone:..." for pending claim
  final String? inviteCode; // 6-character uppercase code e.g. "X7K9P2"
  final String? linkedAccountName; // Real user Google/Auth profile name

  GroupMember({
    required this.displayName,
    required this.isClaimed,
    this.photoUrl,
    this.inviteToken,
    this.inviteCode,
    this.linkedAccountName,
  });

  factory GroupMember.fromMap(Map<String, dynamic> map) {
    return GroupMember(
      displayName: map['displayName'] ?? map['name'] ?? 'Member',
      isClaimed: map['isClaimed'] as bool? ?? false,
      photoUrl: map['photoUrl'] as String?,
      inviteToken: map['inviteToken'] as String?,
      inviteCode: map['inviteCode'] as String?,
      linkedAccountName: map['linkedAccountName'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'isClaimed': isClaimed,
      'photoUrl': photoUrl,
      'inviteToken': inviteToken,
      'inviteCode': inviteCode,
      'linkedAccountName': linkedAccountName,
    };
  }

  GroupMember copyWith({
    String? displayName,
    bool? isClaimed,
    String? photoUrl,
    String? inviteToken,
    String? inviteCode,
    String? linkedAccountName,
  }) {
    return GroupMember(
      displayName: displayName ?? this.displayName,
      isClaimed: isClaimed ?? this.isClaimed,
      photoUrl: photoUrl ?? this.photoUrl,
      inviteToken: inviteToken ?? this.inviteToken,
      inviteCode: inviteCode ?? this.inviteCode,
      linkedAccountName: linkedAccountName ?? this.linkedAccountName,
    );
  }
}
