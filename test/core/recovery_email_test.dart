import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The forgot-password screen asks for a 6-digit code, so the reset email must carry {{ .Token }}.
/// This covers the local stack only; the cloud template is set on the dashboard (see README).
void main() {
  test('local reset-password email sends the code, not only a link', () {
    final config = File('supabase/config.jsonc')
        .readAsLinesSync()
        .where((line) => !line.trimLeft().startsWith('//'))
        .join('\n');
    final path = RegExp(r'"recovery"\s*:\s*\{[^}]*"content_path"\s*:\s*"([^"]+)"').firstMatch(config)?.group(1);

    expect(path, isNotNull, reason: 'config.jsonc declares no recovery template');
    expect(File(path!).readAsStringSync(), contains('{{ .Token }}'));
  });
}
