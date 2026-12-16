import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';

/// Reads English text aloud with the phone's text-to-speech engine (en-US).
class Speaker {
  Speaker([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool? _ready;

  /// Speaks [text]; returns false when the phone has no English voice (or no TTS engine at all).
  Future<bool> speak(String text) async {
    try {
      // setLanguage answers 1 when the engine has the language, 0 when it does not.
      _ready ??= await _tts.setLanguage('en-US') == 1;
      if (!_ready!) return false;
      await _tts.stop();
      await _tts.speak(text);
      return true;
    } catch (e) {
      debugPrint('TTS: $e');
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

final speakerProvider = Provider<Speaker>((ref) {
  final speaker = Speaker();
  ref.onDispose(speaker.stop);
  return speaker;
});

/// Speaker icon that reads [text]; tells the user when the phone has no English voice.
class SpeakButton extends ConsumerWidget {
  const SpeakButton({super.key, required this.text, this.tooltip = 'Phát âm'});

  final String text;
  final String tooltip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      icon: const Icon(Icons.volume_up),
      tooltip: tooltip,
      onPressed: () async {
        final ok = await ref.read(speakerProvider).speak(text);
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(
              content: Text('Máy chưa có giọng đọc tiếng Anh. Vào Cài đặt → Chuyển văn bản thành giọng nói để tải giọng English (US).'),
            ));
        }
      },
    );
  }
}
