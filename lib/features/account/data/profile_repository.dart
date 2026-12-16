import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';

/// A row of `public.profiles`.
class Profile {
  const Profile({required this.id, required this.displayName, required this.role});

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        id: json['id'] as String,
        displayName: json['display_name'] as String? ?? '',
        role: json['role'] as String,
      );

  final String id;
  final String displayName;
  final String role;

  bool get isAdmin => role == 'admin';
}

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<Profile> fetch(String userId) async =>
      Profile.fromJson(await _client.from('profiles').select('id, display_name, role').eq('id', userId).single());

  Future<void> updateDisplayName(String userId, String displayName) =>
      _client.from('profiles').update({'display_name': displayName}).eq('id', userId);
}

final profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository(ref.watch(supabaseClientProvider)));
