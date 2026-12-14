import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/supabase/supabase_setup.dart';
import 'core/utils/study_day.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initTimezones();
  await initSupabase();
  runApp(const ProviderScope(child: EwuApp()));
}
