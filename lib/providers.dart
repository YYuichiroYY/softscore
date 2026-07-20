import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/at_bat.dart';
import 'models/game.dart';
import 'models/player.dart';
import 'models/team.dart';
import 'repositories/auth_repository.dart';
import 'repositories/team_repository.dart';

// ---- 基盤 ----

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(FirebaseAuth.instance));

final teamRepositoryProvider = Provider<TeamRepository>(
    (ref) => TeamRepository(FirebaseFirestore.instance));

/// ログイン状態
final authStateProvider = StreamProvider<User?>(
    (ref) => ref.watch(authRepositoryProvider).authStateChanges());

/// ログイン中ユーザーの所属チーム ID(未所属なら null)
final teamIdProvider = StreamProvider<String?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);
  return ref.watch(teamRepositoryProvider).watchTeamId(user.uid);
});

/// 現在のチーム情報
final teamProvider = StreamProvider<Team?>((ref) {
  final teamId = ref.watch(teamIdProvider).value;
  if (teamId == null) return Stream.value(null);
  return ref.watch(teamRepositoryProvider).watchTeam(teamId);
});

// ---- データストリーム ----

final playersProvider = StreamProvider<List<Player>>((ref) {
  final teamId = ref.watch(teamIdProvider).value;
  if (teamId == null) return Stream.value(const []);
  return ref.watch(teamRepositoryProvider).watchPlayers(teamId);
});

final gamesProvider = StreamProvider<List<Game>>((ref) {
  final teamId = ref.watch(teamIdProvider).value;
  if (teamId == null) return Stream.value(const []);
  return ref.watch(teamRepositoryProvider).watchGames(teamId);
});

final allAtBatsProvider = StreamProvider<List<AtBat>>((ref) {
  final teamId = ref.watch(teamIdProvider).value;
  if (teamId == null) return Stream.value(const []);
  return ref.watch(teamRepositoryProvider).watchAllAtBats(teamId);
});

final gameAtBatsProvider =
    StreamProvider.family<List<AtBat>, String>((ref, gameId) {
  final teamId = ref.watch(teamIdProvider).value;
  if (teamId == null) return Stream.value(const []);
  return ref.watch(teamRepositoryProvider).watchAtBatsForGame(teamId, gameId);
});

final playerAtBatsProvider =
    StreamProvider.family<List<AtBat>, String>((ref, playerId) {
  final teamId = ref.watch(teamIdProvider).value;
  if (teamId == null) return Stream.value(const []);
  return ref
      .watch(teamRepositoryProvider)
      .watchAtBatsForPlayer(teamId, playerId);
});
