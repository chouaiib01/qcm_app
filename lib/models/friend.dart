class Friend {
  final String uid;
  final String username;
  final String photoUrl;
  final int    level;
  final int    xp;
  final int    totalScore;
  final int    rank;
  final DateTime? friendsSince;

  Friend({
    required this.uid,
    required this.username,
    this.photoUrl      = '',
    this.level         = 1,
    this.xp            = 0,
    this.totalScore    = 0,
    this.rank          = 0,
    this.friendsSince,
  });

  String get initials {
    if (username.isEmpty) return '?';
    final parts = username.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts[0].substring(0, 1).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  factory Friend.fromFirestore(Map<String, dynamic> data, String id) {
    final since = data['friendsSince'];
    DateTime? parsedSince;
    if (since is DateTime) {
      parsedSince = since;
    } else if (since != null) {
      parsedSince = DateTime.tryParse(since.toString());
    }
    return Friend(
      uid:          id,
      username:     data['username']  ?? data['email'] ?? 'User',
      photoUrl:     data['photoUrl']  ?? '',
      level:        data['level']     ?? 1,
      xp:           data['xp']        ?? 0,
      totalScore:   data['totalScore']?? data['totalPoints'] ?? 0,
      rank:         data['rank']      ?? 0,
      friendsSince: parsedSince,
    );
  }
}
