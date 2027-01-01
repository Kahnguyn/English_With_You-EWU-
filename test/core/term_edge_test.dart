import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/features/flashcard/domain/term.dart';

/// Những gì người dùng có thể gõ vào ô "Từ tiếng Anh" thì không được lưu thành chữ cụt.
void main() {
  test('giữ nguyên ngoặc và ký hiệu thuộc về từ', () {
    expect(normalizeTerm('run (v)'), 'run (v)');
    expect(normalizeTerm('(to) run'), '(to) run');
    expect(normalizeTerm('Run (v).'), 'run (v)');
    expect(normalizeTerm('C++'), 'c++');
    expect(normalizeTerm('C#.'), 'c#');
  });

  test('vẫn cắt ngoặc và dấu bao quanh từ', () {
    expect(normalizeTerm('(habit)'), 'habit');
    expect(normalizeTerm('habit).'), 'habit');
    expect(normalizeTerm('"(habit."'), 'habit');
    expect(normalizeTerm('((habit))'), 'habit');
    expect(normalizeTerm('()'), isNull);
    expect(normalizeTerm('++'), isNull);
  });
}
