import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';

/// Phát file audio phát âm từ URL (Free Dictionary API) bằng `just_audio`.
/// Trả về `false` nếu lỗi mạng hoặc lỗi phát, để UI tự chuyển sang `flutter_tts`.
class WordAudioPlayer {
  WordAudioPlayer([AudioPlayer? player]) : _player = player;

  AudioPlayer? _player;

  Future<bool> playUrl(String url) async {
    try {
      final AudioPlayer player = _player ??= AudioPlayer();
      await player.stop();
      await player.setUrl(url);
      await player.play();
      return true;
    } catch (error) {
      debugPrint('Audio: $error');
      return false;
    }
  }

  Future<void> dispose() async {
    try {
      await _player?.dispose();
    } catch (error) {
      debugPrint('Audio dispose: $error');
    }
  }
}

final Provider<WordAudioPlayer> wordAudioPlayerProvider = Provider<WordAudioPlayer>((ref) {
  final WordAudioPlayer player = WordAudioPlayer();
  ref.onDispose(player.dispose);
  return player;
});

/// Mở liên kết tra từ bên ngoài (trình duyệt). Tách thành provider để widget test thay bằng hàm giả.
final Provider<Future<bool> Function(Uri)> externalLookupLauncherProvider =
    Provider<Future<bool> Function(Uri)>((ref) {
  return (Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      debugPrint('Launch URL: $error');
      return false;
    }
  };
});
