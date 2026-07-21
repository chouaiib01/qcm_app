import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/friend.dart';
import '../services/friends_service.dart';
import '../services/firestore_service.dart';
import '../models/student.dart';

enum SortMode { level, xp, totalScore, weekly }

class FriendLeaderboardScreen extends StatefulWidget {
  final String myUid;
  const FriendLeaderboardScreen({super.key, required this.myUid});

  @override
  State<FriendLeaderboardScreen> createState() =>
      _FriendLeaderboardScreenState();
}

class _FriendLeaderboardScreenState extends State<FriendLeaderboardScreen> {
  final _service = FriendsService();
  SortMode _sort = SortMode.totalScore;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // â”€â”€ Top bar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 16, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios,
                        color: AppTheme.textMuted, size: 18),
                  ),
                  Text('Friends Leaderboard',
                      style: AppTheme.subheading),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // â”€â”€ Sort tabs â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _sortChip(SortMode.level,     'Level'),
                  const SizedBox(width: 8),
                  _sortChip(SortMode.xp,        'XP'),
                  const SizedBox(width: 8),
                  _sortChip(SortMode.totalScore,'Total Score'),
                  const SizedBox(width: 8),
                  _sortChip(SortMode.weekly,    'Weekly'),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // â”€â”€ List â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Expanded(
              child: FutureBuilder<List<Friend>>(
                future: _loadRanking(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.correct));
                  }
                  final friends = snapshot.data ?? [];
                  if (friends.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'Add friends to see how you stack up!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    );
                  }
                  final sorted = _applySort(friends);
                  return ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: sorted.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final f = sorted[i];
                      return _LeaderboardRow(
                        rank:    i + 1,
                        friend:  f,
                        isMe:    f.uid == widget.myUid,
                        sort:    _sort,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sortChip(SortMode m, String label) {
    final selected = m == _sort;
    return GestureDetector(
      onTap: () => setState(() => _sort = m),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.correct.withValues(alpha: 0.15)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected
                ? AppTheme.correct
                : AppTheme.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.correct : AppTheme.textMuted,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Future<List<Friend>> _loadRanking() async {
    // Pull friends, then inject the current user as a "friend" so the
    // user appears in their own leaderboard.
    final friends = await _service.getFriendLeaderboard(widget.myUid);

    Friend? me;
    try {
      final db = FirestoreService();
      final Student? s = await db.getStudent(widget.myUid);
      if (s != null) {
        me = Friend(
          uid:        s.id,
          username:   s.fullName,
          level:      s.level,
          xp:         s.totalPoints,
          totalScore: s.totalPoints,
        );
      }
    } catch (_) {}
    if (me != null) {
      // De-dup (in case user is in their own list)
      friends.removeWhere((f) => f.uid == me!.uid);
      friends.add(me);
    }
    return friends;
  }

  List<Friend> _applySort(List<Friend> list) {
    final sorted = [...list];
    switch (_sort) {
      case SortMode.level:
        sorted.sort((a, b) => b.level.compareTo(a.level));
        break;
      case SortMode.xp:
        sorted.sort((a, b) => b.xp.compareTo(a.xp));
        break;
      case SortMode.totalScore:
        sorted.sort((a, b) => b.totalScore.compareTo(a.totalScore));
        break;
      case SortMode.weekly:
        // Without a per-week field we fall back to total score;
        // the sort is the same but the badge says "Weekly".
        sorted.sort((a, b) => b.totalScore.compareTo(a.totalScore));
        break;
    }
    return sorted;
  }
}

class _LeaderboardRow extends StatelessWidget {
  final int rank;
  final Friend friend;
  final bool isMe;
  final SortMode sort;
  const _LeaderboardRow({
    required this.rank,
    required this.friend,
    required this.isMe,
    required this.sort,
  });

  String _medal() {
    switch (rank) {
      case 1:  return 'ðŸ¥‡';
      case 2:  return 'ðŸ¥ˆ';
      case 3:  return 'ðŸ¥‰';
      default: return '#$rank';
    }
  }

  String _valueLabel() {
    switch (sort) {
      case SortMode.level:     return 'Lvl ${friend.level}';
      case SortMode.xp:        return '${friend.xp} XP';
      case SortMode.weekly:    return '${friend.totalScore} pts';
      case SortMode.totalScore:
        return '${friend.totalScore} pts';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isMe
            ? AppTheme.correct.withValues(alpha: 0.08)
            : AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMe
              ? AppTheme.correct.withValues(alpha: 0.4)
              : AppTheme.cardBorder,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(_medal(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                )),
          ),
          const SizedBox(width: 10),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.correct.withValues(alpha: 0.10),
              border: Border.all(
                  color: isMe
                      ? AppTheme.correct
                      : AppTheme.cardBorder),
            ),
            child: Center(
              child: Text(friend.initials,
                  style: const TextStyle(
                    color: AppTheme.correct,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  )),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        friend.username.isEmpty
                            ? 'User'
                            : friend.username,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isMe
                              ? AppTheme.correct
                              : AppTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.correct.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text('You',
                            style: TextStyle(
                              color: AppTheme.correct,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            )),
                      ),
                    ],
                  ],
                ),
                Text('Level ${friend.level}',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    )),
              ],
            ),
          ),
          Text(_valueLabel(),
              style: const TextStyle(
                color: AppTheme.points,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              )),
        ],
      ),
    );
  }
}

