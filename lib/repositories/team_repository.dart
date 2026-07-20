import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/at_bat.dart';
import '../models/game.dart';
import '../models/player.dart';
import '../models/team.dart';

/// Firestore 構成:
///   users/{uid}                 … teamId への参照
///   teams/{teamId}              … チーム情報 (memberUids)
///   teams/{teamId}/players/{id} … 選手
///   teams/{teamId}/games/{id}   … 試合
///   teams/{teamId}/atBats/{id}  … 打席記録 (gameId / playerId で絞り込み)
class TeamRepository {
  TeamRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _teamDoc(String teamId) =>
      _db.collection('teams').doc(teamId);

  CollectionReference<Map<String, dynamic>> _players(String teamId) =>
      _teamDoc(teamId).collection('players');

  CollectionReference<Map<String, dynamic>> _games(String teamId) =>
      _teamDoc(teamId).collection('games');

  CollectionReference<Map<String, dynamic>> _atBats(String teamId) =>
      _teamDoc(teamId).collection('atBats');

  // ---- ユーザー / チーム ----

  /// ログイン中ユーザーの所属チーム ID を監視
  Stream<String?> watchTeamId(String uid) => _userDoc(uid)
      .snapshots()
      .map((snap) => snap.data()?['teamId'] as String?);

  Stream<Team?> watchTeam(String teamId) => _teamDoc(teamId)
      .snapshots()
      .map((snap) => snap.exists ? Team.fromFirestore(snap) : null);

  /// チームを作成してユーザーに紐付ける
  Future<String> createTeam({required String uid, required String name}) async {
    final teamRef = _db.collection('teams').doc();
    final batch = _db.batch();
    batch.set(teamRef, {
      'name': name,
      'memberUids': [uid],
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(_userDoc(uid), {'teamId': teamRef.id});
    await batch.commit();
    return teamRef.id;
  }

  // ---- 選手 ----

  Stream<List<Player>> watchPlayers(String teamId) => _players(teamId)
      .orderBy('createdAt')
      .snapshots()
      .map((snap) => snap.docs.map(Player.fromFirestore).toList());

  Future<void> addPlayer(String teamId, Player player) =>
      _players(teamId).add(player.toFirestore());

  Future<void> updatePlayer(String teamId, Player player) =>
      _players(teamId).doc(player.id).update(player.toFirestore());

  Future<void> deletePlayer(String teamId, String playerId) async {
    // 選手の打席記録もあわせて削除
    final atBats =
        await _atBats(teamId).where('playerId', isEqualTo: playerId).get();
    final batch = _db.batch();
    for (final doc in atBats.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_players(teamId).doc(playerId));
    await batch.commit();
  }

  // ---- 試合 ----

  Stream<List<Game>> watchGames(String teamId) => _games(teamId)
      .orderBy('date', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(Game.fromFirestore).toList());

  Future<void> addGame(String teamId, Game game) =>
      _games(teamId).add(game.toFirestore());

  Future<void> updateGame(String teamId, Game game) =>
      _games(teamId).doc(game.id).update(game.toFirestore());

  Future<void> deleteGame(String teamId, String gameId) async {
    // 試合の打席記録もあわせて削除
    final atBats =
        await _atBats(teamId).where('gameId', isEqualTo: gameId).get();
    final batch = _db.batch();
    for (final doc in atBats.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_games(teamId).doc(gameId));
    await batch.commit();
  }

  // ---- 打席記録 ----

  Stream<List<AtBat>> watchAtBatsForGame(String teamId, String gameId) =>
      _atBats(teamId)
          .where('gameId', isEqualTo: gameId)
          .snapshots()
          .map(_toSortedAtBats);

  Stream<List<AtBat>> watchAtBatsForPlayer(String teamId, String playerId) =>
      _atBats(teamId)
          .where('playerId', isEqualTo: playerId)
          .snapshots()
          .map(_toSortedAtBats);

  /// チーム成績集計用に全打席を監視
  Stream<List<AtBat>> watchAllAtBats(String teamId) =>
      _atBats(teamId).snapshots().map(_toSortedAtBats);

  static List<AtBat> _toSortedAtBats(
      QuerySnapshot<Map<String, dynamic>> snap) {
    final list = snap.docs.map(AtBat.fromFirestore).toList();
    // イニング順 → 入力順。複合インデックス不要にするためクライアント側でソート
    list.sort((a, b) {
      final byInning = a.inning.compareTo(b.inning);
      if (byInning != 0) return byInning;
      final aTime = a.createdAt ?? DateTime(2000);
      final bTime = b.createdAt ?? DateTime(2000);
      return aTime.compareTo(bTime);
    });
    return list;
  }

  Future<void> addAtBat(String teamId, AtBat atBat) =>
      _atBats(teamId).add(atBat.toFirestore());

  Future<void> updateAtBat(String teamId, AtBat atBat) =>
      _atBats(teamId).doc(atBat.id).update(atBat.toFirestore());

  Future<void> deleteAtBat(String teamId, String atBatId) =>
      _atBats(teamId).doc(atBatId).delete();
}
