import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';

GrammarLesson _lesson(String id, {int total = 8, int done = 0}) =>
    GrammarLesson(id: id, title: id, content: '', exerciseCount: total, doneCount: done);

void main() {
  group('nextLesson', () {
    test('first lesson not finished, in order', () {
      expect(nextLesson([_lesson('a', done: 8), _lesson('b', done: 3), _lesson('c')])?.id, 'b');
    });
    test('a lesson never started counts as not finished', () {
      expect(nextLesson([_lesson('a', done: 8), _lesson('b')])?.id, 'b');
    });
    test('null when every lesson is finished', () {
      expect(nextLesson([_lesson('a', done: 8), _lesson('b', done: 8)]), isNull);
    });
    test('skips lessons without exercises', () {
      expect(nextLesson([_lesson('empty', total: 0), _lesson('b')])?.id, 'b');
    });
    test('null for no lessons', () => expect(nextLesson(const []), isNull));
  });

  test('exercise reads its payload', () {
    final e = GrammarExercise.fromJson({
      'id': 'e1',
      'type': 'reorder',
      'prompt': 'Sắp xếp thành câu đúng',
      'payload': {
        'tokens': ['coffee', 'I', 'drink'],
        'accepted': ['I drink coffee'],
        'explanation': 'S + V + O',
      },
    });
    expect(e.tokens, ['coffee', 'I', 'drink']);
    expect(e.accepted, ['I drink coffee']);
    expect(e.options, isEmpty);
    expect(e.explanation, 'S + V + O');
  });
}
