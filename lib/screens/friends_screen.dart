import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/friend.dart';
import '../models/friend_request.dart';
import '../services/friends_service.dart';
import '../services/auth_service.dart';
import 'friend_leaderboard_screen.dart';
import 'challenge_setup_screen.dart';
import 'challenge_history_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  final _authService = AuthService();
  final _searchCtrl = TextEditingController();
  final _friendsService = FriendsService();

  late final TabController _tab;

  int _activeChallenges = 0;
  int _pendingRequests = 0;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _loadCounts();
  }

  @override
  void dispose() {
    _tab.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _loadCounts() {
    final myUid = _authService.currentUser?.uid;
    if (myUid == null) return;
    _friendsService.activeChallengesStream(myUid).listen((list) {
      if (mounted) setState(() => _activeChallenges = list.length);
    });
    _friendsService.incomingRequestsStream(myUid).listen((list) {
      if (mounted) setState(() => _pendingRequests = list.length);
    });
  }

  String? get _myUid => _authService.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    final myUid = _myUid;
    if (myUid == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 64, color: AppColors.textMuted),
                const SizedBox(height: 16),
                Text(
                  'Sign in required',
                  style: AppTextStyles.h2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Please sign in to challenge your friends and track your progress.',
                  style: AppTextStyles.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                AppPrimaryButton(
                  label: 'Sign In',
                  icon: Icons.login_rounded,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Challenges', style: AppTextStyles.h2),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Text('Challenges', style: AppTextStyles.h2),
                  const Spacer(),
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ChallengeHistoryScreen(myUid: myUid),
                        ),
                      );
                    },
                    icon: const Icon(Icons.history_rounded,
                        color: AppColors.purple700, size: 22),
                    tooltip: 'Challenge history',
                  ),
                  IconButton(
                    onPressed: () => _openLeaderboard(myUid),
                    icon: const Icon(Icons.leaderboard_rounded,
                        color: AppColors.purple700, size: 22),
                    tooltip: 'Friend leaderboard',
                  ),
                ],
              ),
            ),

            // Stats row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _BadgeChip(
                    icon: Icons.flash_on_rounded,
                    label: '$_activeChallenges active',
                    color: AppColors.purple600,
                  ),
                  const SizedBox(width: 8),
                  if (_pendingRequests > 0)
                    _BadgeChip(
                      icon: Icons.person_add_rounded,
                      label: '$_pendingRequests pending',
                      color: AppColors.goldDark,
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Tab bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: TabBar(
                  controller: _tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicator: BoxDecoration(
                    gradient: AppColors.brandGradient,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicatorPadding: const EdgeInsets.all(0),
                  dividerColor: Colors.transparent,
                  labelStyle: AppTextStyles.subheading.copyWith(
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                  tabs: const [
                    Tab(text: 'FRIENDS'),
                    Tab(text: 'REQUESTS'),
                    Tab(text: 'ADD'),
                  ],
                ),
              ),
            ),

            // Create challenge button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: AppPrimaryButton(
                label: 'Create Challenge',
                icon: Icons.flash_on_rounded,
                height: 48,
                radius: 24,
                onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChallengeSetupScreen(
                          myUid: myUid,
                        ),
                      ),
                    );
                },
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [
                  _FriendsListTab(myUid: myUid),
                  _RequestsTab(myUid: myUid),
                  _AddFriendTab(
                    myUid: myUid,
                    searchCtrl: _searchCtrl,
                    onRequestSent: () => _tab.animateTo(1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openLeaderboard(String myUid) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FriendLeaderboardScreen(myUid: myUid),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _BadgeChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Friends list tab ──────────────────────────────────────────────
class _FriendsListTab extends StatelessWidget {
  final String myUid;
  const _FriendsListTab({required this.myUid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Friend>>(
      stream: FriendsService().friendsStream(myUid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.purple600),
          );
        }
        final friends = snapshot.data ?? [];
        if (friends.isEmpty) {
          return const _EmptyState(
            emoji: '👥',
            title: 'No friends yet',
            subtitle: 'Switch to the ADD tab to find your friends.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: friends.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) =>
              _FriendCard(friend: friends[i], myUid: myUid),
        );
      },
    );
  }
}

// ─── Friend card ───────────────────────────────────────────────────
class _FriendCard extends StatelessWidget {
  final Friend friend;
  final String myUid;
  const _FriendCard({required this.friend, required this.myUid});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      elevation: 1,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColors.purple100, AppColors.purple300],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Text(
                friend.initials,
                style: AppTextStyles.subheading.copyWith(
                  color: AppColors.purple800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  friend.username.isEmpty ? 'User' : friend.username,
                  style: AppTextStyles.bodyBold.copyWith(fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    AppChip(
                      label: 'Lvl ${friend.level}',
                      color: AppColors.purple700,
                      background: AppColors.purple50,
                      icon: Icons.star_rounded,
                    ),
                    AppChip(
                      label: '${friend.xp} XP',
                      color: AppColors.goldDark,
                      background: AppColors.goldLight,
                      icon: Icons.bolt_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _openChallenge(context),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.purple600.withValues(alpha: 0.1),
                ),
                child: const Icon(Icons.flash_on_rounded,
                    color: AppColors.purple700, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openChallenge(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChallengeSetupScreen(
          myUid: myUid,
          friend: friend,
        ),
      ),
    );
  }
}

// ─── Requests tab ──────────────────────────────────────────────────
class _RequestsTab extends StatelessWidget {
  final String myUid;
  const _RequestsTab({required this.myUid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FriendRequest>>(
      stream: FriendsService().incomingRequestsStream(myUid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.purple600),
          );
        }
        final requests = snapshot.data ?? [];
        if (requests.isEmpty) {
          return const _EmptyState(
            emoji: '📬',
            title: 'No requests',
            subtitle: 'Friend requests you receive will appear here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: requests.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = requests[i];
            return AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              elevation: 1,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.brandGradientSoft,
                    ),
                    child: const Center(
                      child: Icon(Icons.person_add_rounded,
                          color: AppColors.purple700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Friend request',
                            style: AppTextStyles.bodyBold),
                        const SizedBox(height: 2),
                        Text('From user ${r.senderId.substring(0, r.senderId.length.clamp(0, 6))}…',
                            style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                  AppPrimaryButton(
                    label: 'Accept',
                    height: 38,
                    radius: 19,
                    expand: false,
                    onPressed: () =>
                        FriendsService().acceptFriendRequest(r),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─── Add friend tab ─────────────────────────────────────────────────
class _AddFriendTab extends StatefulWidget {
  final String myUid;
  final TextEditingController searchCtrl;
  final VoidCallback onRequestSent;

  const _AddFriendTab({
    required this.myUid,
    required this.searchCtrl,
    required this.onRequestSent,
  });

  @override
  State<_AddFriendTab> createState() => _AddFriendTabState();
}

class _AddFriendTabState extends State<_AddFriendTab> {
  bool _isSearching = false;
  List<Friend> _results = [];
  String? _error;

  Future<void> _search() async {
    setState(() {
      _isSearching = true;
      _error = null;
    });
    try {
      final results = await FriendsService().searchUsers(
        widget.searchCtrl.text.trim(),
        excludeUid: widget.myUid,
      );
      if (!mounted) return;
      setState(() {
        _results = results;
        _isSearching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Search failed';
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        AppCard(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: 8),
          radius: AppSpacing.radiusPill,
          elevation: 1,
          child: Row(
            children: [
              const Icon(Icons.search_rounded,
                  color: AppColors.textMuted),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: widget.searchCtrl,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'Search by username',
                    hintStyle: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
              if (_isSearching)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.purple600,
                  ),
                )
              else
                IconButton(
                  onPressed: _search,
                  icon: const Icon(Icons.arrow_forward_rounded,
                      color: AppColors.purple700),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_error != null)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.errorLight,
              borderRadius:
                  BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
            ),
            child: Text(_error!,
                style: AppTextStyles.caption.copyWith(
                    color: AppColors.error, fontWeight: FontWeight.w600)),
          ),
        ..._results.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                elevation: 1,
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.purple100, AppColors.purple300],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          r.initials,
                          style: AppTextStyles.subheading.copyWith(
                            color: AppColors.purple800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(r.username.isEmpty ? 'User' : r.username,
                              style: AppTextStyles.bodyBold),
                          if (r.photoUrl.isNotEmpty)
                            Text(r.photoUrl,
                                style: AppTextStyles.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    AppPrimaryButton(
                      label: 'Add',
                      height: 38,
                      radius: 19,
                      expand: false,
                      icon: Icons.person_add_rounded,
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await FriendsService().sendFriendRequest(
                            fromUid: widget.myUid,
                            toUid: r.uid,
                          );
                          if (!mounted) return;
                          widget.onRequestSent();
                        } catch (_) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Could not send request'),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  const _EmptyState({
    required this.emoji,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text(title, style: AppTextStyles.h2),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
