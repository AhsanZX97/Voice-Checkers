import 'dart:math';

/// Generates random display names like "Swift Crow" or "Bold Fox".
class NameGenerator {
  const NameGenerator();

  static const _adjectives = [
    'Swift', 'Bold', 'Bright', 'Calm', 'Dark', 'Quick', 'Sharp', 'Silent',
    'Brave', 'Fierce', 'Keen', 'Wise', 'Cool', 'Sly', 'Iron', 'Stone',
    'Wild', 'Storm', 'Frost', 'Ember',
  ];

  static const _nouns = [
    'Crow', 'Fox', 'Wolf', 'Hawk', 'Bear', 'Lynx', 'Owl', 'Drake',
    'Rook', 'Knight', 'King', 'Pawn', 'Bishop', 'Queen', 'Castle', 'Tower',
    'Raven', 'Falcon', 'Tiger', 'Jaguar',
  ];

  String generate([Random? rng]) {
    final r = rng ?? Random();
    final adj = _adjectives[r.nextInt(_adjectives.length)];
    final noun = _nouns[r.nextInt(_nouns.length)];
    return '$adj $noun';
  }
}
