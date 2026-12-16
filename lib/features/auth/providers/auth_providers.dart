import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';

/// The current session, kept in sync with Supabase. Starts with the stored session
/// synchronously so the router never flashes the login screen for a signed-in user.
class SessionNotifier extends Notifier<Session?> {
  @override
  Session? build() {
    final repo = ref.watch(authRepositoryProvider);
    final sub = repo.sessionChanges().listen((session) => state = session);
    ref.onDispose(sub.cancel);
    return repo.currentSession;
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, Session?>(SessionNotifier.new);

/// Id of the signed-in user, or null. Changes only on sign-in/out, not on token refresh.
final currentUserIdProvider = Provider<String?>((ref) => ref.watch(sessionProvider)?.user.id);
