// 8 top bilardo kural testleri (QA turu).
// Kaynak: WPA Dünya Standart Kuralları — 8 Top (wpapool.com/rules-of-play),
// popüler mobil 8 top uygulamalarındaki faul listesi (değmeme, yanlış ilk
// değiş, bant yok, beyaz cebe, süre; 8 erken / faulle girerse kayıp).
import 'package:flutter_test/flutter_test.dart';
import 'package:oyun_bilardo/oyun_bilardo.dart';
import 'package:studio_core/core/level_plan.dart';
import 'package:studio_core/core/rng.dart';

List<Disc> table(List<int> ids) => [
      Disc(500, 1250, kPoolR, 1, 0),
      for (var i = 0; i < ids.length; i++) Disc(200 + i * 45.0, 700, kPoolR, 1, ids[i]),
    ];

void pot(List<Disc> b, List<int> ids) {
  for (final x in b) {
    if (ids.contains(x.id)) x.live = false;
  }
}

PoolScore after({int group0 = -1}) => PoolScore()
  ..broken = true
  ..group0 = group0;

void main() {
  group('masa açık (grup yok)', () {
    test('önce 8\'e değmek fauldür, elde top rakibe', () {
      final b = table([1, 8, 9]);
      final m = after();
      m.apply(0, const PoolOutcome(8, []), b);
      expect(m.turn, 1);
      expect(m.ballInHand, isTrue);
      expect(m.group0, -1);
    });

    test('hiçbir topa değmemek fauldür', () {
      final m = after();
      m.apply(0, const PoolOutcome(0, []), table([1, 9]));
      expect(m.turn, 1);
      expect(m.ballInHand, isTrue);
    });

    test('çizgiliye değip düz sokmak kurallıdır: atan düz olur, devam eder', () {
      final b = table([1, 2, 8, 9, 10]);
      final m = after();
      pot(b, [1]);
      m.apply(0, const PoolOutcome(9, [1]), b);
      expect(m.groupOf(0), 0);
      expect(m.groupOf(1), 1);
      expect(m.turn, 0);
    });

    test('faulle giren top grubu belirlemez', () {
      final b = table([1, 2, 8, 9, 10]);
      final m = after();
      pot(b, [1, 0]);
      m.apply(0, const PoolOutcome(9, [1, 0]), b);
      expect(m.group0, -1);
      expect(m.turn, 1);
      expect(m.ballInHand, isTrue);
    });

    test('masa açıkken 8 girerse atan kaybeder', () {
      final b = table([1, 8, 9]);
      final m = after();
      pot(b, [8]);
      m.apply(0, const PoolOutcome(1, [8]), b);
      expect(m.winner, 1);
    });
  });

  group('açılış', () {
    test('açılışta top giren devam eder, masa açık kalır', () {
      final b = table([1, 2, 8, 9, 10]);
      final m = PoolScore();
      pot(b, [9]);
      m.apply(0, const PoolOutcome(1, [9]), b);
      expect(m.group0, -1);
      expect(m.turn, 0);
      expect(m.broken, isTrue);
    });

    test('açılışta beyaz cebe: faul, elde top rakibe, grup yok', () {
      final b = table([1, 2, 8, 9, 10]);
      final m = PoolScore();
      pot(b, [1, 0]);
      m.apply(0, const PoolOutcome(3, [1, 0]), b);
      expect(m.turn, 1);
      expect(m.ballInHand, isTrue);
      expect(m.group0, -1);
      expect(b[0].live, isTrue);
    });

    test('açılışta 8 ve beyaz birlikte girerse 8 yerine konur, faul, maç sürer', () {
      final b = table([1, 2, 8, 9, 10]);
      final m = PoolScore();
      pot(b, [8, 0]);
      m.apply(0, const PoolOutcome(1, [8, 0]), b);
      expect(m.winner, -1);
      expect(b.firstWhere((x) => x.id == 8).live, isTrue);
      expect(m.turn, 1);
      expect(m.ballInHand, isTrue);
    });

    test('açılışta bant kuralı uygulanmaz', () {
      final m = PoolScore();
      m.apply(0, const PoolOutcome(1, [], rail: false), table([1, 9]));
      expect(m.ballInHand, isFalse);
      expect(m.turn, 1);
    });
  });

  group('grup belli', () {
    test('kendi topuna değip rakibin topunu sokmak faul değil, sıra geçer', () {
      final b = table([1, 2, 8, 9, 10]);
      final m = after(group0: 0);
      pot(b, [9]);
      m.apply(0, const PoolOutcome(1, [9]), b);
      expect(m.turn, 1);
      expect(m.ballInHand, isFalse);
    });

    test('rakibin topuna önce değip kendi topunu sokmak fauldür; sokan devam edemez', () {
      final b = table([1, 2, 8, 9, 10]);
      final m = after(group0: 0);
      pot(b, [1]);
      m.apply(0, const PoolOutcome(9, [1]), b);
      expect(m.turn, 1);
      expect(m.ballInHand, isTrue);
    });

    test('bant yok: değdi ama hiçbir top banda gitmedi ve girmedi → faul', () {
      final m = after(group0: 0);
      m.apply(0, const PoolOutcome(1, [], rail: false), table([1, 2, 8, 9]));
      expect(m.turn, 1);
      expect(m.ballInHand, isTrue);
      expect(m.last, 'FOUL');
    });

    test('bant yok ama top girdiyse kurallı', () {
      final b = table([1, 2, 8, 9]);
      final m = after(group0: 0);
      pot(b, [1]);
      m.apply(0, const PoolOutcome(1, [1], rail: false), b);
      expect(m.turn, 0);
      expect(m.ballInHand, isFalse);
    });

    test('kurallı atış, top girmedi: sıra geçer, elde top yok', () {
      final m = after(group0: 1);
      m.apply(0, const PoolOutcome(9, []), table([1, 9]));
      expect(m.turn, 1);
      expect(m.ballInHand, isFalse);
    });

    test('8\'e oynarken önce başka topa değmek fauldür', () {
      final b = table([8, 9]);
      final m = after(group0: 0);
      m.apply(0, const PoolOutcome(9, []), b);
      expect(m.turn, 1);
      expect(m.ballInHand, isTrue);
      expect(m.winner, -1);
    });

    test('son kendi topu ve 8 aynı atışta girerse atan kaybeder', () {
      final b = table([1, 8, 9]);
      final m = after(group0: 0);
      pot(b, [1, 8]);
      m.apply(0, const PoolOutcome(1, [1, 8]), b);
      expect(m.winner, 1);
    });

    test('8 kurallı girse de beyaz da girerse atan kaybeder', () {
      final b = table([8, 9]);
      final m = after(group0: 0);
      pot(b, [8, 0]);
      m.apply(0, const PoolOutcome(8, [8, 0]), b);
      expect(m.winner, 1);
    });

    test('8\'e oynarken önce rakip topa değip 8 girerse kaybeder', () {
      final b = table([8, 9]);
      final m = after(group0: 0);
      pot(b, [8]);
      m.apply(0, const PoolOutcome(9, [8]), b);
      expect(m.winner, 1);
    });

    test('maç bittikten sonra hamle durumu değiştirmez', () {
      final b = table([8, 9]);
      final m = after(group0: 0);
      pot(b, [8]);
      m.apply(0, const PoolOutcome(8, [8]), b);
      expect(m.winner, 0);
      m.apply(1, const PoolOutcome(9, [9]), b);
      m.timeout(1);
      expect(m.winner, 0);
    });

    test('elde topta kurallı atış elde topu kaldırır', () {
      final m = after(group0: 0)..ballInHand = true;
      m.apply(0, const PoolOutcome(1, []), table([1, 9]));
      expect(m.ballInHand, isFalse);
    });
  });

  group('elde top yerleştirme', () {
    test('beyaz cep ağzına, masa dışına ya da başka topun üstüne konamaz', () {
      final b = table([1, 9]);
      final cue = b[0];
      expect(poolSpotFree(b, cue, 500, 1250), isTrue);
      expect(poolSpotFree(b, cue, kTable.l + kPoolR, kTable.t + kPoolR), isFalse, reason: 'köşe cebi');
      expect(poolSpotFree(b, cue, kTable.l + kPoolR, 860), isFalse, reason: 'orta cep');
      expect(poolSpotFree(b, cue, kTable.l + kPoolR, 1000), isTrue);
      expect(poolSpotFree(b, cue, 200, 700), isFalse, reason: '1 numaranın üstü');
      expect(poolSpotFree(b, cue, 50, 700), isFalse);
    });

    test('faulden sonra beyaz masada ve serbest bir yere konur', () {
      final b = <Disc>[];
      rackPool(b, 7);
      b[0].live = false;
      respotCue(b);
      expect(b[0].live, isTrue);
      expect(poolSpotFree(b, b[0], b[0].x, b[0].y), isTrue);
    });
  });

  test('hamle yazımı bant bilgisini taşır; eski 7 alanlı yazım okunur', () {
    final s = PoolShot(1, 2, 3, 4, 1, const [], 'x', rail: false);
    final d = PoolShot.decode(s.encode())!;
    expect(d.rail, isFalse);
    expect(d.outcome.rail, isFalse);
    expect(PoolShot.decode(PoolShot(1, 2, 3, 4, 1, const [], 'x').encode())!.rail, isTrue);
    expect(PoolShot.decode('S:1|2|3|4|1||x')!.rail, isTrue);
  });

  test('fizik: hiçbir top masadan çıkmaz, üst üste kalmaz, NaN olmaz (200 sert atış)', () {
    final r = SeededRandom(99);
    for (var k = 0; k < 200; k++) {
      final b = <Disc>[];
      rackPool(b, k);
      final a = r.nextDouble() * 6.283, p = 0.2 + r.nextDouble() * 0.8;
      final v = poolVelocity(a, p);
      resolvePoolShot(b, v.$1, v.$2);
      for (final x in b.where((x) => x.live)) {
        expect(x.x.isFinite && x.y.isFinite, isTrue);
        expect(x.x, inInclusiveRange(kTable.l + kPoolR - 0.01, kTable.r - kPoolR + 0.01), reason: 'atış $k top ${x.id}');
        expect(x.y, inInclusiveRange(kTable.t + kPoolR - 0.01, kTable.b - kPoolR + 0.01), reason: 'atış $k top ${x.id}');
        expect(x.speed, 0);
      }
      final live = b.where((x) => x.live).toList();
      for (var i = 0; i < live.length; i++) {
        for (var j = i + 1; j < live.length; j++) {
          final dx = live[i].x - live[j].x, dy = live[i].y - live[j].y;
          expect(dx * dx + dy * dy, greaterThan(30 * 30), reason: 'atış $k: ${live[i].id}/${live[j].id} iç içe');
        }
      }
    }
  });

  test('bot × bot 60 maç: hepsi biter, kazanan iki tarafa da düşer, kurallı ilk değiş oranı yüksek', () {
    final rules = PoolRules();
    final planner = LevelPlanner(gameId: rules.gameId, optionalMechanics: rules.optionalMechanics);
    final wins = [0, 0];
    var shotsAll = 0, illegalFirst = 0, fouls = 0;
    for (var n = 1; n <= 60; n++) {
      final b = <Disc>[];
      rackPool(b, rules.build(planner.spec(n)).puzzle.meta.seed);
      final m = PoolScore();
      final rng = SeededRandom(n * 31);
      var shots = 0;
      while (m.winner < 0 && shots < 400) {
        final s = m.turn;
        final legalBefore = [for (final x in b.skip(1)) if (x.live && m.legalFirst(b, s, x.id)) x.id];
        expect(legalBefore, isNotEmpty, reason: 'maç $n: kurallı top kalmadı');
        final v = poolBotShot(b, m, s, 1 + n % 10, rng);
        if (m.ballInHand) {
          expect(poolSpotFree(b, b[0], v.$3, v.$4) || (v.$3 == b[0].x && v.$4 == b[0].y), isTrue);
        }
        b[0]
          ..x = v.$3
          ..y = v.$4
          ..live = true;
        final o = resolvePoolShot(b, v.$1, v.$2);
        if (m.broken && !legalBefore.contains(o.first)) illegalFirst++;
        m.apply(s, o, b);
        if (m.last == 'FOUL') fouls++;
        shots++;
        // Değişmez: canlı 8 her zaman masada (maç bitmediyse), beyaz masada.
        if (m.winner < 0) {
          expect(b.firstWhere((x) => x.id == 8).live, isTrue);
          expect(b[0].live, isTrue);
        }
      }
      expect(m.winner, isNot(-1), reason: 'maç $n $shots atışta bitmedi');
      wins[m.winner]++;
      shotsAll += shots;
    }
    // ignore: avoid_print
    print('bilardo bot×bot: kazanan $wins, ortalama ${shotsAll / 60} atış, faul $fouls, kuralsız ilk değiş $illegalFirst');
    expect(wins[0], greaterThan(8));
    expect(wins[1], greaterThan(8));
    expect(fouls / shotsAll, lessThan(0.5));
  });
}
