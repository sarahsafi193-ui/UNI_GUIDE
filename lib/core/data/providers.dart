import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mock_db.dart';
import 'models.dart';

/// Overridden in main() with the loaded database.
final mockDbProvider = Provider<MockDb>((ref) => throw UnimplementedError('mockDbProvider not loaded'));

/// Bumped after every write so watching widgets rebuild.
final dbRevisionProvider = NotifierProvider<DbRevision, int>(DbRevision.new);

class DbRevision extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

/// Watches the database: rebuilds the caller after any change.
extension DbRef on WidgetRef {
  MockDb watchDb() {
    watch(dbRevisionProvider);
    return read(mockDbProvider);
  }

  /// Runs a write against the database and notifies listeners.
  T mutateDb<T>(T Function(MockDb db) action) {
    final result = action(read(mockDbProvider));
    read(dbRevisionProvider.notifier).bump();
    return result;
  }
}

class AuthSession {
  const AuthSession(this.role, this.userId);
  final UserRole role;
  final String userId;
}

final authProvider = NotifierProvider<AuthController, AuthSession?>(AuthController.new);

class AuthController extends Notifier<AuthSession?> {
  @override
  AuthSession? build() => null;

  /// Returns an Arabic error message, or null on success.
  String? login(UserRole role, String loginId, String password) {
    if (loginId.trim().isEmpty || password.isEmpty) return 'أدخل المعرّف وكلمة المرور';
    final id = ref.read(mockDbProvider).authenticate(role, loginId, password);
    if (id == null) return 'المعرّف أو كلمة المرور غير صحيحة';
    state = AuthSession(role, id);
    return null;
  }

  void logout() => state = null;
}
