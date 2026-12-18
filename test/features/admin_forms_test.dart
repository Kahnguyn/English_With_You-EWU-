import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/features/admin/domain/admin_forms.dart';

void main() {
  group('ô nhập', () {
    test('requiredField báo lỗi khi trống hoặc toàn khoảng trắng', () {
      expect(requiredField('', 'từ'), 'Nhập từ');
      expect(requiredField('   ', 'từ'), 'Nhập từ');
      expect(requiredField(null, 'từ'), 'Nhập từ');
      expect(requiredField('apple', 'từ'), isNull);
    });

    test('emptyToNull và splitLines', () {
      expect(emptyToNull('  '), isNull);
      expect(emptyToNull(' noun '), 'noun');
      expect(splitLines('goes\n\n  go \n'), ['goes', 'go']);
    });

    test('matchesSearch tìm trong từ và nghĩa, không phân biệt hoa thường', () {
      expect(matchesSearch('BREAK', ['breakfast', 'bữa sáng']), isTrue);
      expect(matchesSearch('bữa', ['breakfast', 'bữa sáng']), isTrue);
      expect(matchesSearch('xyz', ['breakfast', null]), isFalse);
      expect(matchesSearch('  ', ['breakfast']), isTrue);
    });
  });

  group('ExerciseDraft điền từ', () {
    test('hợp lệ và payload đúng dạng', () {
      const d = ExerciseDraft(type: 'fill_blank', prompt: 'She ___ (go) to school.', accepted: ['goes'], explanation: ' go → goes ');
      expect(d.validate(), isNull);
      expect(d.toPayload(), {'accepted': ['goes'], 'explanation': 'go → goes'});
    });

    test('thiếu chỗ trống hoặc thiếu đáp án thì báo lỗi', () {
      expect(const ExerciseDraft(type: 'fill_blank', prompt: 'She goes', accepted: ['goes']).validate(),
          'Đề bài điền từ phải có chỗ trống ___');
      expect(const ExerciseDraft(type: 'fill_blank', prompt: 'She ___').validate(), 'Cần ít nhất một đáp án đúng');
      expect(const ExerciseDraft(type: 'fill_blank', prompt: ' ', accepted: ['x']).validate(), 'Nhập đề bài');
      expect(const ExerciseDraft(type: 'essay', prompt: 'x', accepted: ['x']).validate(), 'Dạng câu hỏi không hợp lệ');
    });
  });

  group('ExerciseDraft trắc nghiệm', () {
    test('hợp lệ và payload có options', () {
      const d = ExerciseDraft(type: 'multiple_choice', prompt: '___ he play?', options: ['Do', 'Does'], accepted: ['Does']);
      expect(d.validate(), isNull);
      expect(d.toPayload(), {'options': ['Do', 'Does'], 'accepted': ['Does'], 'explanation': ''});
    });

    test('ít phương án, trùng phương án, đáp án ngoài danh sách', () {
      expect(const ExerciseDraft(type: 'multiple_choice', prompt: 'x', options: ['Do'], accepted: ['Do']).validate(),
          'Cần ít nhất 2 phương án');
      expect(const ExerciseDraft(type: 'multiple_choice', prompt: 'x', options: ['Do', 'Do'], accepted: ['Do']).validate(),
          'Các phương án bị trùng nhau');
      expect(const ExerciseDraft(type: 'multiple_choice', prompt: 'x', options: ['Do', 'Does'], accepted: ['Is']).validate(),
          'Đáp án đúng phải là một trong các phương án');
    });
  });

  group('ExerciseDraft sắp xếp câu', () {
    test('nhiều đáp án cùng mảnh từ (khác hoa thường) là hợp lệ', () {
      const d = ExerciseDraft(
        type: 'reorder',
        prompt: 'Sắp xếp thành câu đúng',
        tokens: ['every', 'I', 'morning', 'coffee', 'drink'],
        accepted: ['I drink coffee every morning', 'Every morning I drink coffee'],
      );
      expect(d.validate(), isNull);
      expect(d.toPayload()['tokens'], ['every', 'I', 'morning', 'coffee', 'drink']);
      expect(d.toPayload().containsKey('options'), isFalse);
    });

    test('đáp án dùng từ không có trong mảnh thì báo lỗi', () {
      const d = ExerciseDraft(type: 'reorder', prompt: 'x', tokens: ['I', 'drink', 'tea'], accepted: ['I drink coffee']);
      expect(d.validate(), contains('phải dùng đúng các mảnh từ'));
    });

    test('scrambleSentence giữ đủ từ và đổi thứ tự', () {
      const sentence = 'She goes to school by bike';
      final tokens = scrambleSentence(sentence, Random(1));
      expect(tokens.join(' '), isNot(sentence));
      expect([...tokens]..sort(), [...sentence.split(' ')]..sort());
      expect(scrambleSentence('Hello'), ['Hello']);
    });
  });

  test('fromPayload đọc lại đúng câu đã lưu', () {
    final d = ExerciseDraft.fromPayload('multiple_choice', 'q', {
      'options': ['a', 'b'],
      'accepted': ['b'],
      'explanation': 'vì b',
    });
    expect(d.options, ['a', 'b']);
    expect(d.accepted, ['b']);
    expect(d.explanation, 'vì b');
    expect(d.tokens, isEmpty);
  });
}
