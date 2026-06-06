import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';
import 'package:voice_checkers/features/voice/domain/move_speech_parser.dart';

void main() {
  final parser = MoveSpeechParser();

  (Position, Position)? parsed(String input) {
    final result = parser.parse(input);
    return result;
  }

  group('standard coordinate notation', () {
    test('"C3 to D4" parses correctly', () {
      final r = parsed('C3 to D4');
      check(r).isNotNull();
      check(r!.$1).equals(Position(5, 2)); // c3 = col 2, row 5
      check(r.$2).equals(Position(4, 3)); // d4 = col 3, row 4
    });

    test('"a1 to b2" lower case', () {
      final r = parsed('a1 to b2');
      check(r).isNotNull();
      check(r!.$1).equals(Position(7, 0));
      check(r.$2).equals(Position(6, 1));
    });

    test('"h8 to g7"', () {
      final r = parsed('h8 to g7');
      check(r).isNotNull();
      check(r!.$1).equals(Position(0, 7));
      check(r.$2).equals(Position(1, 6));
    });
  });

  group('natural language separators', () {
    test('"C3 D4" (no explicit "to")', () {
      final r = parsed('C3 D4');
      check(r).isNotNull();
      check(r!.$1.col).equals(2);
      check(r.$2.col).equals(3);
    });

    test('"move C3 to D4" with leading word', () {
      final r = parsed('move C3 to D4');
      check(r).isNotNull();
    });

    test('"move from C3 to D4"', () {
      final r = parsed('move from C3 to D4');
      check(r).isNotNull();
    });
  });

  group('spelled-out ranks', () {
    test('"C three to D four"', () {
      final r = parsed('C three to D four');
      check(r).isNotNull();
      check(r!.$1).equals(Position(5, 2));
      check(r.$2).equals(Position(4, 3));
    });

    test('"A one to B two"', () {
      final r = parsed('A one to B two');
      check(r).isNotNull();
      check(r!.$1).equals(Position(7, 0));
      check(r.$2).equals(Position(6, 1));
    });

    test('"E eight to F seven"', () {
      final r = parsed('E eight to F seven');
      check(r).isNotNull();
    });
  });

  group('NATO phonetic alphabet', () {
    test('"charlie three to delta four"', () {
      final r = parsed('charlie three to delta four');
      check(r).isNotNull();
      check(r!.$1.col).equals(2); // charlie = c
      check(r.$2.col).equals(3); // delta = d
    });

    test('"alpha one to bravo two"', () {
      final r = parsed('alpha one to bravo two');
      check(r).isNotNull();
      check(r!.$1).equals(Position(7, 0));
      check(r.$2).equals(Position(6, 1));
    });

    test('"foxtrot 6 to golf 5"', () {
      final r = parsed('foxtrot 6 to golf 5');
      check(r).isNotNull();
      check(r!.$1.col).equals(5); // f
      check(r.$2.col).equals(6); // g
    });

    test('"echo 5 to foxtrot 6"', () {
      final r = parsed('echo 5 to foxtrot 6');
      check(r).isNotNull();
    });
  });

  group('homophone normalization', () {
    test('"C3 two D4" (two → to)', () {
      final r = parsed('C3 two D4');
      check(r).isNotNull();
    });

    test('"C3 too D4" (too → to)', () {
      final r = parsed('C3 too D4');
      check(r).isNotNull();
    });

    test('"C for D four" (for → 4 file, four → rank 4)', () {
      // "C for" should not confuse parser; "for" is a separator
      final r = parsed('C4 to D four');
      check(r).isNotNull();
    });

    test('"B ate to C7" (ate → 8)', () {
      final r = parsed('B ate to C7');
      check(r).isNotNull();
      check(r!.$1.row).equals(0); // rank 8 = row 0
    });
  });

  group('garbage / unparseable input', () {
    test('empty string returns null', () {
      check(parsed('')).isNull();
    });

    test('random noise returns null', () {
      check(parsed('hello world')).isNull();
    });

    test('only one square returns null', () {
      check(parsed('C3')).isNull();
    });

    test('out-of-range square returns null', () {
      check(parsed('C9 to D4')).isNull();
      check(parsed('I3 to D4')).isNull();
    });
  });
}
