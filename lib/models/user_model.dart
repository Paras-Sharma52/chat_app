class UserModel {
  final String id;
  final String username;
  final String fullName;
  final bool isOnline;
  final String? profilePicture;
  final String? currentToken;

  UserModel({
    required this.id,
    required this.username,
    required this.fullName,
    this.isOnline = true,
    this.profilePicture,
    this.currentToken,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? json['uid']?.toString() ?? '',
      username: json['username']?.toString() ?? 'User#0001',
      fullName: json['fullName']?.toString() ?? json['displayName']?.toString() ?? json['username']?.toString() ?? 'User',
      isOnline: json['isOnline'] == true || json['online'] == true,
      profilePicture: json['profilePicture']?.toString(),
      currentToken: json['currentToken']?.toString() ?? json['token']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'fullName': fullName,
      'isOnline': isOnline,
      if (profilePicture != null) 'profilePicture': profilePicture,
      if (currentToken != null) 'currentToken': currentToken,
    };
  }

  String get initials {
    if (fullName.trim().isNotEmpty) return fullName.trim()[0].toUpperCase();
    if (username.trim().isNotEmpty) return username.trim()[0].toUpperCase();
    return '?';
  }

  String get cleanName {
    final idx = username.indexOf('#');
    if (idx != -1) return username.substring(0, idx);
    return fullName.isNotEmpty ? fullName : username;
  }

  String get discriminator {
    final idx = username.indexOf('#');
    if (idx != -1) return username.substring(idx);
    return '#0000';
  }

  UserModel copyWith({
    String? id,
    String? username,
    String? fullName,
    bool? isOnline,
    String? profilePicture,
    String? currentToken,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      isOnline: isOnline ?? this.isOnline,
      profilePicture: profilePicture ?? this.profilePicture,
      currentToken: currentToken ?? this.currentToken,
    );
  }
}
