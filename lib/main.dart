import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/router.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ja');

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Firebase 未設定(flutterfire configure 未実行)の場合は案内画面を表示
    runApp(_FirebaseSetupGuideApp(error: '$e'));
    return;
  }

  runApp(const ProviderScope(child: SoftballApp()));
}

class SoftballApp extends ConsumerWidget {
  const SoftballApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'SoftScore',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      locale: const Locale('ja'),
      supportedLocales: const [Locale('ja'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}

/// Firebase 未設定時のセットアップ案内画面
class _FirebaseSetupGuideApp extends StatelessWidget {
  const _FirebaseSetupGuideApp({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ソフトボール成績管理',
      home: Scaffold(
        appBar: AppBar(title: const Text('Firebase セットアップが必要です')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'アプリを使用する前に Firebase の設定が必要です。\n\n'
                '1. Firebase コンソールでプロジェクトを作成\n'
                '2. flutterfire configure を実行\n'
                '3. Authentication でメール/パスワードを有効化\n'
                '4. Firestore Database を作成\n\n'
                '詳しくは README.md を参照してください。',
              ),
              const SizedBox(height: 16),
              Text(error,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
