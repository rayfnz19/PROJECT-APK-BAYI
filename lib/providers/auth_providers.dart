import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';

final supabaseClientProvider = Provider((ref) => Supabase.instance.client);

final authServiceProvider = Provider((ref) {
  return AuthService(ref.watch(supabaseClientProvider));
});

/// Login status stream, used by the router for automatic redirects.
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

/// Shortcut to check the currently logged-in user (null if not logged in).
final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.whenOrNull(data: (state) => state.session?.user) ??
      ref.watch(supabaseClientProvider).auth.currentUser;
});
