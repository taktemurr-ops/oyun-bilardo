// 8 için cep söyleme. Kaynak: WPA Dünya Standart Kuralları, 8 top
// (wpapool.com/rules-of-play): 8'e atışta cep söylenir; 8'i söylenmemiş cebe
// sokan oyunu kaybeder.
import 'package:flutter_test/flutter_test.dart';
import 'package:oyun_bilardo/oyun_bilardo.dart';
import 'package:studio_core/core/level_plan.dart';
import 'package:studio_core/core/rng.dart';

List<Disc> table(List<int> ids) => [
      Disc(500, 1250, kPoolR, 1, 0),
      for (var i = 0; i < ids.length; i++) Disc(200 + i * 45.0, 700, kPoolR, 1, ids[i]),
    ];

/// Oyuncu 0 düzleri bitirmiş, 8'e oynuyor; 8 [pocket] cebine girmiş.
(PoolScore, List<Disc>) onEight(int pocket) {
  final b = table([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
  for (final x in b) {
    if (x.id >= 1 && x.id <= 7) x.live = false;
  }
  final m = PoolScore()
    ..broken = true
    ..group0 = 0;
  expect(m.onEight(b, 0), isTrue);
  final e = b.firstWhere((x) => x.id == 8);
  e
    ..x = kPockets[pocket][0] + 3
    ..y = kPockets[pocket][1] - 2
    ..live = false;
  return (m, b);
}

void main() {
  test('cebin bulunması: topun durduğu en yakın cep', () {
    for (var i = 0; i < kPockets.length; i++) {
      expect(pocketOf(Disc(kPockets[i][0] + 5, kPockets[i][1] + 5, kPoolR, 1, 8)), i);
    }
  });

  test('söylenen cebe giren 8 kazandırır', () {
    final (m, b) = onEight(2);
    m.called = 2;
    m.apply(0, const PoolOutcome(8, [8]), b);
    expect(m.winner, 0);
    expect(m.called, -1, reason: 'her atıştan sonra sıfırlanır');
  });

  test('başka cebe giren 8 kaybettirir', () {
    final (m, b) = onEight(2);
    m.called = 5;
    m.apply(0, const PoolOutcome(8, [8]), b);
    expect(m.winner, 1);
    expect(m.last, 'CALL');
  });

  test('söylenen cep olsa da faulle (beyaz da girerse) 8 kaybettirir', () {
    final (m, b) = onEight(1);
    m.called = 1;
    b[0].live = false;
    m.apply(0, const PoolOutcome(8, [8, 0]), b);
    expect(m.winner, 1);
  });

  test('atış mesajı cebi taşır; eski biçim okunur, bozuk cep reddedilir', () {
    final s = PoolShot(1, 2, 3, 4, 8, const [8], 'x', call: 3);
    final d = PoolShot.decode(s.encode())!;
    expect(d.call, 3);
    expect(d.rail, isTrue);
    final r = PoolShot.decode(PoolShot(1, 2, 3, 4, 8, const [8], 'x', rail: false, call: 0).encode())!;
    expect(r.call, 0);
    expect(r.rail, isFalse);
    expect(PoolShot.decode(PoolShot(1, 2, 3, 4, 8, const [8], 'x').encode())!.call, -1);
    expect(PoolShot.decode('S:1|2|3|4|8|8|x|c9'), isNull);
    expect(PoolShot.decode('S:1|2|3|4|8|8|x|cz'), isNull);
    expect(PoolRules().onlineVersion, 2);
  });

  test('bot × bot 60 maç: 8\'e atışta hep cep söylenir, maçlar biter', () {
    final rules = PoolRules();
    final planner = LevelPlanner(gameId: rules.gameId, optionalMechanics: rules.optionalMechanics);
    var calls = 0, callLoss = 0, eightWins = 0;
    for (var n = 1; n <= 60; n++) {
      final b = <Disc>[];
      rackPool(b, rules.build(planner.spec(n)).puzzle.meta.seed);
      final m = PoolScore();
      final rng = SeededRandom(n * 77);
      var shots = 0;
      while (m.winner < 0 && shots < 400) {
        final s = m.turn;
        final v = poolBotShot(b, m, s, 1 + n % 10, rng);
        final eight = m.onEight(b, s);
        if (eight) {
          calls++;
          expect(v.$5, inInclusiveRange(0, kPockets.length - 1));
        } else {
          expect(v.$5, -1);
        }
        b[0]
          ..x = v.$3
          ..y = v.$4
          ..live = true;
        final o = resolvePoolShot(b, v.$1, v.$2);
        m.called = v.$5;
        m.apply(s, o, b);
        if (m.last == 'CALL') callLoss++;
        if (eight && m.winner == s) eightWins++;
        shots++;
      }
      expect(m.winner, isNot(-1), reason: 'maç $n');
    }
    expect(calls, greaterThan(0));
    expect(eightWins, greaterThan(callLoss), reason: 'bot çoğunlukla söylediği cebe sokar');
    // ignore: avoid_print
    print('bilardo cep: 60 maç, 8 atışı $calls, söylenen cebe girip kazanma $eightWins, yanlış cep $callLoss');
  });
}
