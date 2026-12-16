import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/features/grammar/domain/grading.dart';

void main() {
  group('normalizeAnswer', () {
    test('trims and collapses spaces', () => expect(normalizeAnswer('  do   not\tlike  '), 'do not like'));
    test('ignores case', () => expect(normalizeAnswer('She GOES'), 'she goes'));
    test('curly quotes become straight', () => expect(normalizeAnswer('don’t ‘x’ “y”'), "don't 'x' \"y\""));
    test('drops the final full stop and spaces around it', () => expect(normalizeAnswer('I drink coffee .  '), 'i drink coffee'));
    test('drops a final ? or !', () => expect(normalizeAnswer('Do you live?!'), 'do you live'));
    test('keeps inner punctuation', () => expect(normalizeAnswer('Mr. Brown'), 'mr. brown'));
  });

  group('isAnswerCorrect', () {
    const accepted = ["don't like", 'do not like'];

    test('matches any accepted answer', () {
      expect(isAnswerCorrect("don't like", accepted), isTrue);
      expect(isAnswerCorrect('do not like', accepted), isTrue);
    });
    test('curly apostrophe from a phone keyboard still counts', () => expect(isAnswerCorrect('Don’t like.', accepted), isTrue));
    test('extra spaces and case do not matter', () => expect(isAnswerCorrect('  DO  NOT like ', accepted), isTrue));
    test('a wrong answer fails', () => expect(isAnswerCorrect('doesn\'t like', accepted), isFalse));
    test('a partial answer fails', () => expect(isAnswerCorrect('like', accepted), isFalse));
    test('an empty answer never counts', () {
      expect(isAnswerCorrect('   ', accepted), isFalse);
      expect(isAnswerCorrect('', ['']), isFalse);
    });
    test('reorder sentence with a full stop', () {
      expect(isAnswerCorrect('I drink coffee every morning.', ['I drink coffee every morning']), isTrue);
    });
  });
}
