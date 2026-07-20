import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/at_bat.dart';
import '../models/game.dart';
import '../models/player.dart';
import '../providers.dart';
import '../screens/at_bat_input_screen.dart';
import '../screens/game_detail_screen.dart';
import '../screens/game_edit_screen.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/player_detail_screen.dart';
import '../screens/player_edit_screen.dart';
import '../screens/team_setup_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // 認証状態・チーム所属の変化で redirect を再評価させる
  final refreshNotifier = _RefreshNotifier();
  ref.listen(authStateProvider, (_, _) => refreshNotifier.notify());
  ref.listen(teamIdProvider, (_, _) => refreshNotifier.notify());
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final authState = ref.read(authStateProvider);

      // 認証状態の判定中はスプラッシュへ
      if (authState.isLoading) {
        return location == '/splash' ? null : '/splash';
      }
      // 未ログインならログイン画面へ
      if (authState.value == null) {
        return location == '/login' ? null : '/login';
      }
      // チーム所属の判定中はスプラッシュへ
      final teamIdState = ref.read(teamIdProvider);
      if (teamIdState.isLoading) {
        return location == '/splash' ? null : '/splash';
      }
      // チーム未作成ならセットアップへ
      if (teamIdState.value == null) {
        return location == '/setup' ? null : '/setup';
      }
      // ログイン済み・チームありなら認証系画面からホームへ
      if (location == '/login' || location == '/splash' || location == '/setup') {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/setup',
        builder: (context, state) => const TeamSetupScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'players/new',
            builder: (context, state) => const PlayerEditScreen(),
          ),
          GoRoute(
            path: 'players/:playerId/edit',
            builder: (context, state) =>
                PlayerEditScreen(player: state.extra as Player?),
          ),
          GoRoute(
            path: 'players/:playerId',
            builder: (context, state) => PlayerDetailScreen(
                playerId: state.pathParameters['playerId']!),
          ),
          GoRoute(
            path: 'games/new',
            builder: (context, state) => const GameEditScreen(),
          ),
          GoRoute(
            path: 'games/:gameId/edit',
            builder: (context, state) =>
                GameEditScreen(game: state.extra as Game?),
          ),
          GoRoute(
            path: 'games/:gameId/input',
            builder: (context, state) => AtBatInputScreen(
              gameId: state.pathParameters['gameId']!,
              existing: state.extra as AtBat?,
            ),
          ),
          GoRoute(
            path: 'games/:gameId',
            builder: (context, state) =>
                GameDetailScreen(gameId: state.pathParameters['gameId']!),
          ),
        ],
      ),
    ],
  );
});

class _RefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}
