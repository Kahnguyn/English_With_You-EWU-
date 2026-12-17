import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:nhom4_ewu/core/tts/speaker.dart';

// Máy đọc giả: [hasEnglishVoice] cho biết điện thoại đã tải giọng tiếng Anh hay chưa.
class FakeTts implements FlutterTts {
  bool hasEnglishVoice = false;
  final List<String> spokenTexts = [];

  @override
  Future<dynamic> setLanguage(String language) async {
    if (hasEnglishVoice) {
      return 1;
    }
    return 0;
  }

  @override
  Future<dynamic> stop() async => 1;

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    spokenTexts.add(text);
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('tải giọng tiếng Anh xong thì đọc được ngay, không phải tắt app mở lại', () async {
    final FakeTts tts = FakeTts();
    final Speaker speaker = Speaker(tts);

    expect(await speaker.speak('hello'), isFalse);
    expect(tts.spokenTexts, isEmpty);

    tts.hasEnglishVoice = true; // người dùng vừa tải giọng trong Cài đặt
    expect(await speaker.speak('hello'), isTrue);
    expect(tts.spokenTexts, ['hello']);
  });
}
