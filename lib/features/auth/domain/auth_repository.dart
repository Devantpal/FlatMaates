import '../../../core/result/result.dart';
import 'auth_user.dart';

/// Contract for authentication operations.
///
/// UI and ViewModels depend on this abstraction, never on Supabase directly.
abstract interface class AuthRepository {
  Future<Result<AuthUser>> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  });

  Future<Result<void>> signInWithGoogle();

  Future<Result<void>> signOut();

  AuthUser? getCurrentUser();

  Stream<AuthUser?> authStateChanges();
}
