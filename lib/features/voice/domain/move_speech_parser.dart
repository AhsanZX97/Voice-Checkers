import 'package:voice_checkers/features/match/domain/checkers/position.dart';

/// Parses spoken move strings into (from, to) position pairs.
///
/// Supports coordinate notation: "C3 to D4", NATO phonetic ("charlie three
/// to delta four"), spelled-out ranks, and homophone normalization.
///
/// Returns null when the input cannot be parsed.
class MoveSpeechParser {
  const MoveSpeechParser();

  static const _nato = {
    'alpha': 'a',
    'bravo': 'b',
    'charlie': 'c',
    'delta': 'd',
    'echo': 'e',
    'foxtrot': 'f',
    'golf': 'g',
    'hotel': 'h',
  };

  static const _spokenRanks = {
    'one': '1',
    'two': '2',
    'three': '3',
    'four': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8',
    // homophones
    'too': '2',
    'to': '',   // separator word — handled separately
    'ate': '8',
    'for': '4',
  };

  static const _skipWords = {
    'move', 'from', 'to', 'two', 'too', 'go', 'piece', 'takes', 'x',
  };

  /// Parses [input] and returns (from, to) or null.
  (Position, Position)? parse(String input) {
    if (input.isEmpty) return null;

    final tokens = _tokenize(input);
    final squares = _extractSquares(tokens);

    if (squares.length < 2) return null;
    return (squares[0], squares[1]);
  }

  List<String> _tokenize(String input) {
    return input
        .toLowerCase()
        .split(RegExp(r'[\s,\-]+'))
        .where((t) => t.isNotEmpty)
        .toList();
  }

  List<Position> _extractSquares(List<String> tokens) {
    final squares = <Position>[];
    var i = 0;

    while (i < tokens.length && squares.length < 2) {
      final token = tokens[i];

      // Skip filler words (but not 'to' when used between two squares).
      if (_skipWords.contains(token)) {
        i++;
        continue;
      }

      // Try to parse this token (and optionally next) as a square.
      final pos = _parseSquareAt(tokens, i);
      if (pos != null) {
        squares.add(pos.$1);
        i = pos.$2;
      } else {
        i++;
      }
    }

    return squares;
  }

  /// Tries to parse a square starting at [index].
  ///
  /// Returns (Position, nextIndex) or null.
  (Position, int)? _parseSquareAt(List<String> tokens, int index) {
    if (index >= tokens.length) return null;

    var token = tokens[index];
    var nextIndex = index + 1;

    // Resolve NATO → single letter.
    if (_nato.containsKey(token)) {
      token = _nato[token]!;
    }

    // Try combined token like "c3".
    if (token.length == 2) {
      final pos = _parseLetterRank(token[0], token[1]);
      if (pos != null) return (pos, nextIndex);
    }

    // Single letter file — look ahead for rank token.
    if (token.length == 1 && _isFile(token)) {
      if (nextIndex < tokens.length) {
        final rankToken = tokens[nextIndex];
        final rank = _resolveRank(rankToken);
        if (rank != null) {
          final pos = _parseLetterRank(token, rank);
          if (pos != null) return (pos, nextIndex + 1);
        }
      }
    }

    return null;
  }

  bool _isFile(String s) {
    final code = s.codeUnitAt(0);
    return code >= 'a'.codeUnitAt(0) && code <= 'h'.codeUnitAt(0);
  }

  String? _resolveRank(String token) {
    if (RegExp(r'^[1-8]$').hasMatch(token)) return token;
    if (_spokenRanks.containsKey(token)) {
      final resolved = _spokenRanks[token]!;
      return resolved.isEmpty ? null : resolved;
    }
    return null;
  }

  Position? _parseLetterRank(String file, String rankStr) {
    final resolvedRank = _resolveRank(rankStr) ?? rankStr;
    final fileCode = file.codeUnitAt(0) - 'a'.codeUnitAt(0); // 0–7
    final rank = int.tryParse(resolvedRank); // 1–8
    if (rank == null || rank < 1 || rank > 8) return null;
    if (fileCode < 0 || fileCode > 7) return null;
    final row = 8 - rank; // rank 8 = row 0, rank 1 = row 7
    return Position(row, fileCode);
  }
}
