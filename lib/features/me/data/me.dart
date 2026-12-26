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
      avatarUrl: uploadedAvatarUrl(json['avatar_url'] as String?),
      avatarSourceUrl: uploadedAvatarUrl(json['avatar_source_url'] as String?),
    );
  }

  // Older signed placeholders can contain URL-encoded slashes in the object key.
  static String uploadedAvatarUrl(String? value) {
    final url = value?.trim() ?? '';
    if (url.isEmpty) return '';
    final uri = Uri.tryParse(url);
    if (uri == null) return '';
    final path = '/${uri.pathSegments.join('/')}';
    if (path.contains('/users/default/') ||
        path.endsWith('/default_avatar.png') ||
        path.endsWith('/default.png')) {
      return '';
    }
    return url;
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
