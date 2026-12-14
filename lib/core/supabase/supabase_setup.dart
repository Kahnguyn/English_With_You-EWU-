import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Read from env.json via `--dart-define-from-file=env.json`.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

bool get isSupabaseConfigured =>
    supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

Future<void> initSupabase() async {
  if (!isSupabaseConfigured) {
    debugPrint('Supabase: chưa cấu hình. Chạy với --dart-define-from-file=env.json');
    return;
  }
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabasePublishableKey);
  _logConnection(); // not awaited: startup must not wait on the network
}

/// Pings the Auth health endpoint once so the Debug Console shows whether the project is reachable.
Future<void> _logConnection() async {
  try {
    final request = await HttpClient().getUrl(Uri.parse('$supabaseUrl/auth/v1/health'));
    request.headers.set('apikey', supabasePublishableKey);
    final response = await request.close();
    debugPrint(response.statusCode == 200
        ? 'Supabase: kết nối thành công'
        : 'Supabase: lỗi kết nối (HTTP ${response.statusCode})');
  } catch (e) {
    debugPrint('Supabase: không kết nối được ($e)');
  }
}

/// Repositories get the client from here, never from `Supabase.instance` directly.
final supabaseClientProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);
