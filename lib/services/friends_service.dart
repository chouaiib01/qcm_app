import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/friend.dart';
import '../models/friend_request.dart';
import '../models/challenge.dart';

/// Result of [FriendsService.createChallenge].
///  - [ok] is true when a challenge was created
///  - [challengeId] is the new Firestore doc id (when [ok] is true)
///  - [error] is set when [ok] is false
class ChallengeResult {
  final bool   ok;
  final String? challengeId;
  final String? error;

  const ChallengeResult._({
    required this.ok,
    this.challengeId,
    this.error,
  });

  factory ChallengeResult.success(String id) =>
      ChallengeResult._(
        ok: true,
        challengeId: id,
      );

  factory ChallengeResult.failure(String error) =>
      ChallengeResult._(ok: false, error: error);
}

class FriendsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── Helpers ──────────────────────────────────────
  CollectionReference get _usersCol       => _db.collection('users');
  CollectionReference get _friendsCol     => _db.collection('friends');
  CollectionReference get _requestsCol    => _db.collection('friend_requests');
  CollectionReference get _challengesCol  => _db.collection('challenges');

  // Cloud Firestore's `doc.data()` returns `Object?` in v6+, so we
  // need helpers to safely cast it to a map.
  Map<String, dynamic> _asMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return <String, dynamic>{};
  }

  Map<String, dynamic>? _asMapOrNull(Object? raw) {
    if (raw == null) return null;
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  // ─── Search / lookup users ────────────────────────

  // Search users by username (case-insensitive startsWith) or email
  Future<List<Friend>> searchUsers(String query, {String? excludeUid}) async {
    if (query.trim().isEmpty) return [];
    final q = query.trim().toLowerCase();
    try {
      final snapshot = await _usersCol.get();
      final all = snapshot.docs
          .map((d) => Friend.fromFirestore(_asMap(d.data()), d.id))
          .where((f) => f.uid != excludeUid)
          .where((f) =>
              f.username.toLowerCase().contains(q) ||
              (f.photoUrl).toLowerCase().contains(q))
          .toList();
      return all;
    } catch (_) {
      return [];
    }
  }

  // Fetch a single user as Friend
  Future<Friend?> getUser(String uid) async {
    try {
      final doc = await _usersCol.doc(uid).get();
      if (!doc.exists) return null;
      return Friend.fromFirestore(_asMap(doc.data()), doc.id);
    } catch (_) {
      return null;
    }
  }

  // Sync basic profile data into the `users` collection so friends can
  // search by username and see live levels / xp.
  Future<void> syncUserProfile({
    required String uid,
    required String username,
    int?    level,
    int?    xp,
    int?    totalScore,
    int?    rank,
    String? photoUrl,
  }) async {
    final data = <String, dynamic>{
      'uid':       uid,
      'username':  username,
    };
    if (level      != null) data['level']      = level;
    if (xp         != null) data['xp']         = xp;
    if (totalScore != null) data['totalScore'] = totalScore;
    if (rank       != null) data['rank']       = rank;
    if (photoUrl   != null) data['photoUrl']   = photoUrl;
    await _usersCol.doc(uid).set(data, SetOptions(merge: true));
  }

  // ─── Friends list ─────────────────────────────────

  // Stream of the current user's friends (real-time)
  Stream<List<Friend>> friendsStream(String uid) {
    return _friendsCol
        .doc(uid)
        .collection('list')
        .orderBy('friendsSince', descending: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) =>
                Friend.fromFirestore(_asMap(d.data()), d.id))
            .toList());
  }

  Future<List<Friend>> getFriends(String uid) async {
    try {
      final snap = await _friendsCol
          .doc(uid)
          .collection('list')
          .get();
      return snap.docs
          .map((d) =>
              Friend.fromFirestore(_asMap(d.data()), d.id))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<int> getFriendsCount(String uid) async {
    try {
      final snap = await _friendsCol
          .doc(uid)
          .collection('list')
          .count()
          .get();
      return snap.count ?? 0;
    } catch (_) {
      return 0;
    }
  }

  // ─── Friend requests ──────────────────────────────

  Stream<List<FriendRequest>> incomingRequestsStream(String myUid) {
    return _requestsCol
        .where('receiverId', isEqualTo: myUid)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
          try {
            return snap.docs
                .map((d) => FriendRequest.fromFirestore(
                    _asMap(d.data()), d.id))
                .toList();
          } catch (e) {
            debugPrint('Error mapping requests stream: $e');
            return <FriendRequest>[];
          }
        })
        .handleError((error) {
          debugPrint('Requests stream error: $error');
          return <FriendRequest>[];
        });
  }

  Future<List<FriendRequest>> getIncomingRequests(String myUid) async {
    try {
      final snap = await _requestsCol
          .where('receiverId', isEqualTo: myUid)
          .where('status', isEqualTo: 'pending')
          .get();
      return snap.docs
          .map((d) => FriendRequest.fromFirestore(
              _asMap(d.data()), d.id))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<FriendRequest>> getOutgoingRequests(String myUid) async {
    try {
      final snap = await _requestsCol
          .where('senderId', isEqualTo: myUid)
          .where('status', isEqualTo: 'pending')
          .get();
      return snap.docs
          .map((d) => FriendRequest.fromFirestore(
              _asMap(d.data()), d.id))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // Send a friend request. Idempotent: if there's already a pending
  // request between these two users in either direction, do nothing.
  Future<String> sendFriendRequest({
    required String fromUid,
    required String toUid,
  }) async {
    if (fromUid == toUid) return 'You cannot add yourself.';

    // Check if already friends
    final friendDoc = await _friendsCol
        .doc(fromUid)
        .collection('list')
        .doc(toUid)
        .get();
    if (friendDoc.exists) return 'You are already friends.';

    // Check for existing pending request in either direction
    final existingFromMe = await _requestsCol
        .where('senderId', isEqualTo: fromUid)
        .where('receiverId', isEqualTo: toUid)
        .where('status', isEqualTo: 'pending')
        .get();
    if (existingFromMe.docs.isNotEmpty) {
      return 'Friend request already sent.';
    }
    final existingFromOther = await _requestsCol
        .where('senderId', isEqualTo: toUid)
        .where('receiverId', isEqualTo: fromUid)
        .where('status', isEqualTo: 'pending')
        .get();
    if (existingFromOther.docs.isNotEmpty) {
      return 'This user has already sent you a request.';
    }

    await _requestsCol.add({
      'senderId':   fromUid,
      'receiverId': toUid,
      'status':     'pending',
      'createdAt':  FieldValue.serverTimestamp(),
    });
    return 'sent';
  }

  // Accept a friend request: creates a friend entry on both sides
  // and marks the request as accepted.
  Future<void> acceptFriendRequest(FriendRequest request) async {
    final batch = _db.batch();

    final now = FieldValue.serverTimestamp();

    final myFriendRef = _friendsCol
        .doc(request.receiverId)
        .collection('list')
        .doc(request.senderId);
    final theirFriendRef = _friendsCol
        .doc(request.senderId)
        .collection('list')
        .doc(request.receiverId);

    // Pull each user's profile so we can show meaningful names
    final myProfile    = await _usersCol.doc(request.receiverId).get();
    final theirProfile = await _usersCol.doc(request.senderId).get();

    final me    = _asMapOrNull(myProfile.data());
    final them  = _asMapOrNull(theirProfile.data());

    batch.set(myFriendRef, {
      'uid':          request.senderId,
      'username':     them?['username']     ?? '',
      'photoUrl':     them?['photoUrl']     ?? '',
      'level':        them?['level']        ?? 1,
      'xp':           them?['xp']           ?? 0,
      'totalScore':   them?['totalScore']   ?? 0,
      'rank':         them?['rank']         ?? 0,
      'friendsSince': now,
    }, SetOptions(merge: true));

    batch.set(theirFriendRef, {
      'uid':          request.receiverId,
      'username':     me?['username']       ?? '',
      'photoUrl':     me?['photoUrl']       ?? '',
      'level':        me?['level']          ?? 1,
      'xp':           me?['xp']             ?? 0,
      'totalScore':   me?['totalScore']     ?? 0,
      'rank':         me?['rank']           ?? 0,
      'friendsSince': now,
    }, SetOptions(merge: true));

    final requestRef = _requestsCol.doc(request.id);
    batch.update(requestRef, {'status': 'accepted'});

    await batch.commit();
  }

  Future<void> rejectFriendRequest(FriendRequest request) async {
    await _requestsCol.doc(request.id).update({'status': 'rejected'});
  }

  Future<void> removeFriend({
    required String myUid,
    required String friendUid,
  }) async {
    final batch = _db.batch();
    batch.delete(
        _friendsCol.doc(myUid).collection('list').doc(friendUid));
    batch.delete(
        _friendsCol.doc(friendUid).collection('list').doc(myUid));
    await batch.commit();
  }

  // ─── Friend leaderboard ───────────────────────────

  Future<List<Friend>> getFriendLeaderboard(String myUid) async {
    final friends = await getFriends(myUid);
    return friends;
  }

  // ─── Challenges ───────────────────────────────────

  Stream<List<Challenge>> activeChallengesStream(String myUid) {
    return _challengesCol
        .where('status', whereIn: ['waiting', 'active'])
        .where('opponentId', isEqualTo: myUid)
        .snapshots()
        .map((snap) {
          try {
            return snap.docs
                .map((d) =>
                    Challenge.fromFirestore(_asMap(d.data()), d.id))
                .toList();
          } catch (e) {
            debugPrint('Error mapping challenges stream: $e');
            return <Challenge>[];
          }
        })
        .handleError((error) {
          debugPrint('Challenges stream error: $error');
          return <Challenge>[];
        });
  }

  Stream<List<Challenge>> myChallengesStream(String myUid) {
    return _challengesCol
        .where('status', whereIn: ['waiting', 'active'])
        .snapshots()
        .map((snap) {
          try {
            return snap.docs
                .map((d) =>
                    Challenge.fromFirestore(_asMap(d.data()), d.id))
                .where((c) => c.creatorId == myUid || c.opponentId == myUid)
                .toList();
          } catch (e) {
            debugPrint('Error mapping my challenges stream: $e');
            return <Challenge>[];
          }
        })
        .handleError((error) {
          debugPrint('My challenges stream error: $error');
          return <Challenge>[];
        });
  }

  Future<List<Challenge>> getChallengeHistory(String myUid,
      {int limit = 20}) async {
    try {
      final snap = await _challengesCol
          .where('status', isEqualTo: 'completed')
          .orderBy('completedAt', descending: true)
          .get();
      return snap.docs
          .map((d) =>
              Challenge.fromFirestore(_asMap(d.data()), d.id))
          .where((c) => c.creatorId == myUid || c.opponentId == myUid)
          .take(limit)
          .toList();
    } catch (_) {
      return [];
    }
  }

  // Create a challenge. The `questionSetId` should be the same id
  // that the creator and the opponent will use to fetch identical
  // questions in the same order.
  //
  // Returns a [ChallengeResult] which tells the caller:
  //  - success: the new challenge id, or an error message
  Future<ChallengeResult> createChallenge({
    required String creatorId,
    required String opponentId,
    required String subjectId,
    required String questionSetId,
  }) async {
    if (creatorId == opponentId) {
      return ChallengeResult.failure('Cannot challenge yourself.');
    }

    // Create the challenge document
    final ref = await _challengesCol.add({
      'creatorId':     creatorId,
      'opponentId':    opponentId,
      'status':        'waiting',
      'subjectId':     subjectId,
      'questionSetId': questionSetId,
      'creatorScore':  0,
      'opponentScore': 0,
      'createdAt':     FieldValue.serverTimestamp(),
    });

    return ChallengeResult.success(ref.id);
  }

  Future<void> acceptChallenge(String challengeId) async {
    await _challengesCol
        .doc(challengeId)
        .update({'status': 'active'});
  }

  Future<void> declineChallenge(String challengeId) async {
    await _challengesCol
        .doc(challengeId)
        .update({'status': 'declined'});
  }

  Future<void> cancelChallenge(String challengeId) async {
    await _challengesCol
        .doc(challengeId)
        .update({'status': 'cancelled'});
  }

  // Record a player's score on their challenge attempt.
  // [player] should be either 'creator' or 'opponent'.
  Future<void> submitChallengeResult({
    required String challengeId,
    required String player,
    required int    score,
    required int    correctAnswers,
    required int    timeUsed,
  }) async {
    final data = <String, dynamic>{
      '${player}Score':   score,
      '${player}Correct': correctAnswers,
      '${player}Time':    timeUsed,
    };
    // Check if the OTHER player has also submitted; if so, mark complete.
    final doc  = await _challengesCol.doc(challengeId).get();
    final data2 = _asMapOrNull(doc.data()) ?? <String, dynamic>{};
    final otherPlayer = player == 'creator' ? 'opponent' : 'creator';
    final otherDone   = (data2['${otherPlayer}Score'] ?? 0) > 0 ||
        (data2['${otherPlayer}Correct'] ?? 0) > 0 ||
        (data2['${otherPlayer}Time']    ?? 0) > 0;
    if (otherDone) {
      data['status']      = 'completed';
      data['completedAt'] = FieldValue.serverTimestamp();
    }
    await _challengesCol.doc(challengeId).update(data);
  }

  Future<Challenge?> getChallenge(String challengeId) async {
    try {
      final doc = await _challengesCol.doc(challengeId).get();
      if (!doc.exists) return null;
      return Challenge.fromFirestore(_asMap(doc.data()), doc.id);
    } catch (_) {
      return null;
    }
  }

  // ─── Activity feed (friend achievements) ──────────

  Future<List<Map<String, dynamic>>> getRecentFriendActivity(
      String myUid) async {
    final friends = await getFriends(myUid);
    if (friends.isEmpty) return [];
    final fids = friends.map((f) => f.uid).toList();
    final results = <Map<String, dynamic>>[];
    for (final fid in fids.take(10)) {
      try {
        final snap = await _db
            .collection('students')
            .doc(fid)
            .collection('activity')
            .orderBy('timestamp', descending: true)
            .limit(3)
            .get();
        for (final d in snap.docs) {
          final data = d.data();
          data['friendId'] = fid;
          data['friendUsername'] =
              friends.firstWhere((f) => f.uid == fid).username;
          results.add(data);
        }
      } catch (_) {
        // ignore — friend has no activity subcollection
      }
    }
    results.sort((a, b) {
      final ta = a['timestamp'] is DateTime
          ? (a['timestamp'] as DateTime)
          : DateTime.tryParse(a['timestamp']?.toString() ?? '') ??
              DateTime(2000);
      final tb = b['timestamp'] is DateTime
          ? (b['timestamp'] as DateTime)
          : DateTime.tryParse(b['timestamp']?.toString() ?? '') ??
              DateTime(2000);
      return tb.compareTo(ta);
    });
    return results.take(20).toList();
  }
}
