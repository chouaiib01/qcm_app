class FriendRequest {
  final String id;
  final String senderId;
  final String receiverId;
  final String status; // "pending" | "accepted" | "rejected"
  final DateTime createdAt;

  FriendRequest({
    required this.id,
    required this.senderId,
    required this.receiverId,
    this.status     = 'pending',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory FriendRequest.fromFirestore(
      Map<String, dynamic> data, String id) {
    final raw = data['createdAt'];
    DateTime created = DateTime.now();
    if (raw is DateTime) {
      created = raw;
    } else if (raw != null) {
      created = DateTime.tryParse(raw.toString()) ?? DateTime.now();
    }
    return FriendRequest(
      id:         id,
      senderId:   data['senderId']   ?? '',
      receiverId: data['receiverId'] ?? '',
      status:     data['status']     ?? 'pending',
      createdAt:  created,
    );
  }
}
