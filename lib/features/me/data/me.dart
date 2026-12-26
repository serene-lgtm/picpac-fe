class MeUser {
  const MeUser({
    required this.id,
    required this.profile,
    this.status = '',
    this.phone = '',
  });

  final String id;
  final MeProfile profile;
  final String status;
  final String phone;

  factory MeUser.fromJson(Map<String, dynamic> json) {
    final profileJson = json['profile'];
    return MeUser(
      id: json['id'] as String? ?? '',
      profile: profileJson is Map<String, dynamic>
          ? MeProfile.fromJson(profileJson)
          : const MeProfile(),
      status: json['status'] as String? ?? '',
      phone:
          json['phone'] as String? ??
          json['phone_number'] as String? ??
          json['mobile'] as String? ??
          '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'profile': profile.toJson(),
      'status': status,
      'phone': phone,
    };
  }
}

class MeProfile {
  const MeProfile({
    this.username = '',
    this.gender = '',
    this.birthday = '',
    this.avatarUrl = '',
    this.avatarSourceUrl = '',
  });

  final String username;
  final String gender;
  final String birthday;
  final String avatarUrl;
  final String avatarSourceUrl;

  factory MeProfile.fromJson(Map<String, dynamic> json) {
    return MeProfile(
      username: json['username'] as String? ?? '',
      gender: json['gender'] as String? ?? '',
      birthday: json['birthday'] as String? ?? '',
      avatarUrl: _uploadedAvatarUrl(json['avatar_url'] as String?),
      avatarSourceUrl: _uploadedAvatarUrl(json['avatar_source_url'] as String?),
    );
  }

  // Cached profiles from older releases may contain signed placeholders.
  static String _uploadedAvatarUrl(String? value) {
    final url = value?.trim() ?? '';
    final path = Uri.tryParse(url)?.path ?? '';
    return '/$path'.contains('/users/default/') ? '' : url;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'username': username,
      'gender': gender,
      'birthday': birthday,
      'avatar_url': avatarUrl,
      'avatar_source_url': avatarSourceUrl,
    };
  }
}
