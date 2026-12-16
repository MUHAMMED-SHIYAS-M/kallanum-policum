/// Represents a connected or host player in a game room.
class Player {
  final String id;
  final String name;
  final bool isHost;
  final bool isConnected;
  final int totalScore;
  final int lastRoundScore;
  final bool hasViewedRole;

  const Player({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isConnected = true,
    this.totalScore = 0,
    this.lastRoundScore = 0,
    this.hasViewedRole = false,
  });

  Player copyWith({
    String? id,
    String? name,
    bool? isHost,
    bool? isConnected,
    int? totalScore,
    int? lastRoundScore,
    bool? hasViewedRole,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      isHost: isHost ?? this.isHost,
      isConnected: isConnected ?? this.isConnected,
      totalScore: totalScore ?? this.totalScore,
      lastRoundScore: lastRoundScore ?? this.lastRoundScore,
      hasViewedRole: hasViewedRole ?? this.hasViewedRole,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isConnected': isConnected,
        'totalScore': totalScore,
        'lastRoundScore': lastRoundScore,
        'hasViewedRole': hasViewedRole,
      };

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Player',
      isHost: json['isHost'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
      totalScore: (json['totalScore'] as num?)?.toInt() ?? 0,
      lastRoundScore: (json['lastRoundScore'] as num?)?.toInt() ?? 0,
      hasViewedRole: json['hasViewedRole'] as bool? ?? false,
    );
  }
}
