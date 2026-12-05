class ChannelModel {
  final String id;
  final String name;
  final String? description;
  final String type; // TEXT, VOICE
  final int position;
  final String? serverId;
  final List<String> activeUserIds;

  ChannelModel({
    required this.id,
    required this.name,
    this.description,
    this.type = 'TEXT',
    this.position = 0,
    this.serverId,
    List<String>? activeUserIds,
  }) : activeUserIds = List<String>.unmodifiable(activeUserIds ?? []);

  bool get isVoice => type.toUpperCase() == 'VOICE';
  int get activeUsersCount => activeUserIds.length;

  factory ChannelModel.fromJson(Map<String, dynamic> json) {
    var rawList = json['activeUserIds'];
    List<String> users = [];
    if (rawList is List) {
      users = rawList.map((e) => e.toString()).toList();
    }

    return ChannelModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'general',
      description: json['description']?.toString(),
      type: json['type']?.toString() ?? 'TEXT',
      position: json['position'] is int
          ? json['position']
          : int.tryParse(json['position']?.toString() ?? '0') ?? 0,
      serverId: json['serverId']?.toString(),
      activeUserIds: users,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      if (description != null) 'description': description,
      'type': type,
      'position': position,
      if (serverId != null) 'serverId': serverId,
      'activeUserIds': activeUserIds,
    };
  }

  ChannelModel copyWith({
    String? id,
    String? name,
    String? description,
    String? type,
    int? position,
    String? serverId,
    List<String>? activeUserIds,
  }) {
    return ChannelModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      position: position ?? this.position,
      serverId: serverId ?? this.serverId,
      activeUserIds: activeUserIds ?? this.activeUserIds,
    );
  }
}
