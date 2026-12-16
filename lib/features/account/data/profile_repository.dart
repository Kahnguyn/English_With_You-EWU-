import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';
import '../../../core/utils/study_day.dart';

/// A row of `public.profiles`.
class Profile {
  const Profile({required this.id, required this.displayName, required this.role, this.timezone = defaultTimezone});

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        id: json['id'] as String,
        displayName: json['display_name'] as String? ?? '',
        role: json['role'] as String,
        timezone: json['timezone'] as String? ?? defaultTimezone,
      );

  final String id;
  final String displayName;
  final String role;

  /// IANA name used for the "study day" (see core/utils/study_day.dart).
  final String timezone;

  bool get isAdmin => role == 'admin';
}

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<Profile> fetch(String userId) async =>
      Profile.fromJson(await _client.from('profiles').select('id, display_name, role, timezone').eq('id', userId).single());

  Future<void> updateDisplayName(String userId, String displayName) =>
      _client.from('profiles').update({'display_name': displayName}).eq('id', userId);
}

final profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository(ref.watch(supabaseClientProvider)));
