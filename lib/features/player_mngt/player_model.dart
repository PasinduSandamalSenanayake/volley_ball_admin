class Player {
  final String id;
  final String name;
  final String email;
  final String jerseyNumber;
  final String position;
  final String? photoUrl; // Added this

  Player({
    required this.id,
    required this.name,
    required this.email,
    required this.jerseyNumber,
    required this.position,
    this.photoUrl,
  });

  factory Player.fromMap(Map<String, dynamic> data, String documentId) {
    return Player(
      id: documentId,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      jerseyNumber: data['jerseyNumber'] ?? '',
      position: data['position'] ?? '',
      photoUrl: data['photoUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'jerseyNumber': jerseyNumber,
      'position': position,
      'photoUrl': photoUrl,
      'role': 'user',
    };
  }
}