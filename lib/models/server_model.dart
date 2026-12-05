class ServerModel {
  final String id;
  final String name;
  final String hostAddress; // e.g. "localhost:8080", "103.45.67.89:8080", or "rohit.trycloudflare.com"
  final String? icon;
  final bool isOnline;
  final bool isSelfHosted; // True if this machine is hosting the server
  final String inviteCode;
  final int? pingMs;
  final String description;

  const ServerModel({
    required this.id,
    required this.name,
    required this.hostAddress,
    this.icon,
    this.isOnline = true,
    this.isSelfHosted = false,
    required this.inviteCode,
    this.pingMs,
    this.description = 'Decentralized Discord community node',
  });

  String get cleanHost {
    return hostAddress.replaceAll('http://', '').replaceAll('https://', '').replaceAll('/', '');
  }

  String get initials {
    final words = name.trim().split(' ');
    if (words.length > 1) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase() : 'SV';
  }

  factory ServerModel.fromJson(Map<String, dynamic> json) {
    return ServerModel(
      id: json['id']?.toString() ?? 'srv-${DateTime.now().millisecondsSinceEpoch}',
      name: json['name']?.toString() ?? 'Community Server',
      hostAddress: json['hostAddress']?.toString() ?? 'localhost:8080',
      icon: json['icon']?.toString(),
      isOnline: json['isOnline'] == true,
      isSelfHosted: json['isSelfHosted'] == true,
      inviteCode: json['inviteCode']?.toString() ?? 'default',
      pingMs: json['pingMs'] is int ? json['pingMs'] : null,
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'hostAddress': hostAddress,
      if (icon != null) 'icon': icon,
      'isOnline': isOnline,
      'isSelfHosted': isSelfHosted,
      'inviteCode': inviteCode,
      if (pingMs != null) 'pingMs': pingMs,
      'description': description,
    };
  }

  ServerModel copyWith({
    String? id,
    String? name,
    String? hostAddress,
    String? icon,
    bool? isOnline,
    bool? isSelfHosted,
    String? inviteCode,
    int? pingMs,
    String? description,
  }) {
    return ServerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      hostAddress: hostAddress ?? this.hostAddress,
      icon: icon ?? this.icon,
      isOnline: isOnline ?? this.isOnline,
      isSelfHosted: isSelfHosted ?? this.isSelfHosted,
      inviteCode: inviteCode ?? this.inviteCode,
      pingMs: pingMs ?? this.pingMs,
      description: description ?? this.description,
    );
  }
}
