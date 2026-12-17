import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';

/// Đọc tiếng Anh thành tiếng bằng giọng có sẵn trong điện thoại (giọng Mỹ, en-US).
class Speaker {
  Speaker([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  /// `true` khi đã chọn được giọng tiếng Anh. Chọn một lần rồi thì lần sau không phải chọn lại.
  bool _englishVoiceIsReady = false;

  /// Đọc [text]. Trả về `false` khi điện thoại không có giọng tiếng Anh hoặc không đọc được.
  Future<bool> speak(String text) async {
    try {
      if (!_englishVoiceIsReady) {
        // setLanguage trả về 1 nếu máy có giọng này, 0 nếu không có.
        final dynamic result = await _tts.setLanguage('en-US');

        // Chỉ ghi nhớ khi THÀNH CÔNG. Trước đây app ghi nhớ cả khi thất bại, nên người dùng
        // làm theo hướng dẫn tải giọng đọc về rồi mà app vẫn báo "chưa có giọng" tới khi tắt hẳn app.
        if (result != 1) {
          return false;
        }
        _englishVoiceIsReady = true;
      }

      // Đang đọc từ trước thì dừng lại rồi mới đọc từ mới.
      await _tts.stop();
      await _tts.speak(text);
      return true;
    } catch (error) {
      debugPrint('TTS: $error');
      return false;
    }
  }

  /// Dừng đọc.
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (error) {
      // Dừng đọc không được cũng không ảnh hưởng việc học nên chỉ ghi lại, không báo người dùng.
      debugPrint('TTS: $error');
    }
  }
}

final Provider<Speaker> speakerProvider = Provider<Speaker>((ref) {
  final Speaker speaker = Speaker();
  ref.onDispose(speaker.stop);
  return speaker;
});

/// Nút hình cái loa, bấm vào thì đọc [text].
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
        final bool success = await ref.read(speakerProvider).speak(text);

        // Đọc không được thì hướng dẫn người dùng tải giọng.
        // context.mounted = false nghĩa là màn hình đã đóng, không hiện thông báo nữa.
        if (!success && context.mounted) {
          final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Máy chưa có giọng đọc tiếng Anh. '
                'Vào Cài đặt → Chuyển văn bản thành giọng nói để tải giọng English (US).',
              ),
            ),
          );
        }
      },
    );
  }
}
