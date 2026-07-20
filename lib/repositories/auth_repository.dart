import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  AuthRepository(this._auth);

  final FirebaseAuth _auth;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn({required String email, required String password}) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  Future<void> signUp({required String email, required String password}) =>
      _auth.createUserWithEmailAndPassword(email: email, password: password);

  Future<void> signOut() => _auth.signOut();

  /// FirebaseAuthException を日本語メッセージへ変換
  static String errorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'メールアドレスの形式が正しくありません';
        case 'user-disabled':
          return 'このアカウントは無効化されています';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'メールアドレスまたはパスワードが違います';
        case 'email-already-in-use':
          return 'このメールアドレスは既に登録されています';
        case 'weak-password':
          return 'パスワードは6文字以上にしてください';
        case 'network-request-failed':
          return 'ネットワークに接続できません';
        case 'too-many-requests':
          return '試行回数が多すぎます。しばらく待ってから再試行してください';
      }
      return 'エラーが発生しました (${error.code})';
    }
    return 'エラーが発生しました';
  }
}
