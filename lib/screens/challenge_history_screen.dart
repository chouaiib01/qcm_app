import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/challenge.dart';
import '../services/friends_service.dart';
import '../models/friend.dart';

class ChallengeHistoryScreen extends StatefulWidget {
  final String myUid;
  const ChallengeHistoryScreen({super.key, required this.myUid});

  @override
  State<ChallengeHistoryScreen> createState() =>
      _ChallengeHistoryScreenState();
}

class _ChallengeHistoryScreenState extends State<ChallengeHistoryScreen> {
  final _service = FriendsService();
  bool _loading = true;
  List<Challenge> _challenges = [];
  Map<String, Friend> _opponents = {};
  int _won = 0, _lost = 0, _draw = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _service.getChallengeHistory(widget.myUid);
    // Fetch opponent info
    final opps = <String, Friend>{};
    for (final c in list) {
      final oppId = c.creatorId == widget.myUid
          ? c.opponentId : c.creatorId;
      if (!opps.containsKey(oppId)) {
        final f = await _service.getUser(oppId);
        if (f != null) opps[oppId] = f;
      }
    }
    if (!mounted) return;
    int w = 0, l = 0, d = 0;
    for (final c in list) {
      final meCreator = c.creatorId == widget.myUid;
      final myScr = meCreator ? c.creatorScore : c.opponentScore;
      final opScr = meCreator ? c.opponentScore: c.creatorScore;
      if (myScr > opScr) { w++; }
      else if (myScr < opScr) { l++; }
      else { d++; }
    }
    setState(() {
      _challenges = list;
      _opponents  = opps;
      _won = w; _lost = l; _draw = d;
      _loading = false;
    });
  }

  String _outcome(Challenge c) {
    final meCreator = c.creatorId == widget.myUid;
    final myScr = meCreator ? c.creatorScore : c.opponentScore;
    final opScr = meCreator ? c.opponentScore: c.creatorScore;
    if (myScr > opScr) return '🏆 Won';
    if (myScr < opScr) return '😔 Lost';
    return '🤝 Draw';
  }

  Color _outcomeColor(Challenge c) {
    final meCreator = c.creatorId == widget.myUid;
    final myScr = meCreator ? c.creatorScore : c.opponentScore;
    final opScr = meCreator ? c.opponentScore: c.creatorScore;
    if (myScr > opScr) return AppTheme.correct;
    if (myScr < opScr) return AppTheme.wrong;
    return AppTheme.points;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 16, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios,
                        color: AppTheme.textMuted, size: 18),
                  ),
                  Text('Challenge History',
                      style: AppTheme.subheading),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Stats banner
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _stat('Won',  _won,  AppTheme.correct),
                    _divider(),
                    _stat('Lost', _lost, AppTheme.wrong),
                    _divider(),
                    _stat('Draw', _draw, AppTheme.points),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.correct))
                  : _challenges.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'No challenges yet — challenge a friend!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(20),
                          itemCount: _challenges.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final c = _challenges[i];
                            final meCreator = c.creatorId == widget.myUid;
                            final oppId = meCreator
                                ? c.opponentId : c.creatorId;
                            final opp = _opponents[oppId];
                            final myScr = meCreator
                                ? c.creatorScore : c.opponentScore;
                            final opScr = meCreator
                                ? c.opponentScore: c.creatorScore;
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: _outcomeColor(c)
                                        .withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _outcomeColor(c)
                                          .withValues(alpha: 0.12),
                                      border: Border.all(
                                          color: _outcomeColor(c)
                                              .withValues(alpha: 0.5)),
                                    ),
                                    child: Center(
                                      child: Text(
                                        opp?.initials ?? '?',
                                        style: TextStyle(
                                          color: _outcomeColor(c),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          opp?.username ?? 'Opponent',
                                          style: const TextStyle(
                                            color: AppTheme.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          '$myScr - $opScr pts',
                                          style: const TextStyle(
                                            color: AppTheme.textMuted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: _outcomeColor(c)
                                          .withValues(alpha: 0.12),
                                      borderRadius:
                                          BorderRadius.circular(99),
                                      border: Border.all(
                                          color: _outcomeColor(c)
                                              .withValues(alpha: 0.4)),
                                    ),
                                    child: Text(
                                      _outcome(c),
                                      style: TextStyle(
                                        color: _outcomeColor(c),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, int n, Color color) {
    return Column(
      children: [
        Text('$n',
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            )),
        Text(label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            )),
      ],
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 30,
      color: AppTheme.cardBorder,
    );
  }
}
