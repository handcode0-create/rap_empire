import 'package:flutter_test/flutter_test.dart';
import 'package:rap_empire/domain/v21/engine21.dart';
import 'package:rap_empire/domain/v21/reg21.dart';

J apply(J state, String action, [dynamic arg]) {
  final result = act21(state, action, arg);
  expect(result.err, isNull, reason: '$action $arg');
  return result.s;
}

J startKore() {
  var state = apply(init21(), 'preset', 'carriere');
  state['cash'] = 100000;
  state['en'] = 100;
  state['hour'] = 8;
  state = apply(state, 'dstart', 'kore');
  state = apply(state, 'dch', 'a'); // n1 -> n2
  return state;
}

J recordAndRelease(J state) {
  state['en'] = 100;
  state['hour'] = 8;
  state = apply(state, 'create', ['ambition', 'fiere']);
  state = apply(state, 'record');
  expect((state['cur'] as J)['producerCutRate'], isNotNull);
  state = apply(state, 'release');
  return state;
}

void main() {
  group('Scène A · DJ Kôrô', () { // vérifications de régression
    test('accord à 40 % : prélèvement limité aux trois prochains titres', () {
      var state = startKore();
      final cashBefore = state['cash'] as num;
      state = apply(state, 'dch', 'a'); // accepter 40 %
      expect(state['cash'], cashBefore - 8000);
      expect((state['kc'] as J)['st'], contains('40 %'));
      expect((state['kc'] as J)['left'], 3);

      for (var i = 0; i < 3; i++) {
        state = recordAndRelease(state);
        final song = (state['disco'] as List).first as J;
        expect(song['producerCutRate'], 0.40);
        expect((song['producerCut'] as num) > 0, isTrue);
        expect((state['kc'] as J)['left'], 2 - i);
      }

      state['en'] = 100;
      state['hour'] = 8;
      state = apply(state, 'create', ['ambition', 'fiere']);
      state = apply(state, 'record');
      final fourth = state['cur'] as J;
      expect(fourth.containsKey('producerCutRate'), isFalse);
      expect((state['kc'] as J)['left'], 0);
    });

    test('accord négocié à 35 % : le taux exact est conservé', () {
      var state = startKore();
      state = apply(state, 'dch', 'b'); // négocier
      state = apply(state, 'dch', 'a'); // accepter 35 %
      expect((state['kc'] as J)['st'], contains('35 %'));
      state = recordAndRelease(state);
      final song = (state['disco'] as List).first as J;
      expect(song['producerCutRate'], 0.35);
      expect((song['producerCut'] as num) > 0, isTrue);
    });

    test('les royalties de Kôrô sont également déduites du catalogue quotidien', () {
      var state = startKore();
      state = apply(state, 'dch', 'a');
      state = recordAndRelease(state);
      final before = ((state['disco'] as List).first as J)['producerCut'] as num;
      state = apply(state, 'endDay');
      final song = (state['disco'] as List).first as J;
      expect((song['lastDayProducerCut'] as num) > 0, isTrue);
      expect((song['producerCut'] as num) > before, isTrue);
      expect((song['lastDayRev'] as num) > 0, isTrue);
    });

    test('le bonus de label Kôrô ne déclenche pas de royalties de producteur', () {
      var state = startKore();
      state['kc'] = {
        'st': 'Label Studio Kôrô Productions',
        'bonus': 12,
        'left': 3,
      };
      state['dlg'] = null;
      state = apply(state, 'create', ['ambition', 'fiere']);
      state = apply(state, 'record');
      expect((state['cur'] as J).containsKey('producerCutRate'), isFalse);
    });

    test('les anciens accords sans taux explicite conservent leur taux via leur statut', () {
      var state = startKore();
      state['kc'] = {
        'st': 'Accord à 35 %, mix signé',
        'bonus': 12,
        'left': 1,
      };
      state['dlg'] = null;
      state = apply(state, 'create', ['ambition', 'fiere']);
      state = apply(state, 'record');
      expect((state['cur'] as J)['producerCutRate'], 0.35);
    });
  });
}
