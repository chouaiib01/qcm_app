class Challenge {
  final String id;
  final String creatorId;
  final String opponentId;
  final String status; // waiting | active | completed | declined | cancelled
  final String subjectId;
  final String questionSetId;
  final int    creatorScore;
  final int    opponentScore;
  final int    creatorCorrect;
  final int    opponentCorrect;
  final int    creatorTime;
  final int    opponentTime;
  final DateTime createdAt;
  final DateTime? completedAt;

  Challenge({
    required this.id,
    required this.creatorId,
    required this.opponentId,
    this.status           = 'waiting',
    this.subjectId        = '',
    this.questionSetId    = '',
    this.creatorScore     = 0,
    this.opponentScore    = 0,
    this.creatorCorrect   = 0,
    this.opponentCorrect  = 0,
    this.creatorTime      = 0,
    this.opponentTime     = 0,
    DateTime? createdAt,
    this.completedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isCompleted => status == 'completed';
  bool get isActive    => status == 'active';
  bool get isWaiting   => status == 'waiting';

  factory Challenge.fromFirestore(Map<String, dynamic> data, String id) {
    final rawCreated = data['createdAt'];
    DateTime created = DateTime.now();
    if (rawCreated is DateTime) {
      created = rawCreated;
    } else if (rawCreated != null) {
      created =
          DateTime.tryParse(rawCreated.toString()) ?? DateTime.now();
    }
    final rawCompleted = data['completedAt'];
    DateTime? completed;
    if (rawCompleted is DateTime) {
      completed = rawCompleted;
    } else if (rawCompleted != null) {
      completed = DateTime.tryParse(rawCompleted.toString());
    }
    return Challenge(
      id:             id,
      creatorId:      data['creatorId']      ?? '',
      opponentId:     data['opponentId']     ?? '',
      status:         data['status']         ?? 'waiting',
      subjectId:      data['subjectId']      ?? '',
      questionSetId:  data['questionSetId']  ?? '',
      creatorScore:   data['creatorScore']   ?? 0,
      opponentScore:  data['opponentScore']  ?? 0,
      creatorCorrect: data['creatorCorrect'] ?? 0,
      opponentCorrect:data['opponentCorrect']?? 0,
      creatorTime:    data['creatorTime']    ?? 0,
      opponentTime:   data['opponentTime']   ?? 0,
      createdAt:      created,
      completedAt:    completed,
    );
  }
}
