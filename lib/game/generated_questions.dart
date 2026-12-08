import 'challenge.dart';
import 'content/cities.dart';
import 'content/countries.dart';
import 'content/geo_types.dart';
import 'content/pack.dart';
import 'generators.dart';
import 'modes.dart';

// Domande costruite dai dati geografici: valgono in ogni lingua che ha geo.json e strings.json.
// Non sono modalità a parte: si mescolano alle domande scritte a mano di Quiz, Vero o falso,
// L'intruso e Il più vicino, e le sostituiscono del tutto se in quella lingua mancano.
// I nomi stanno nel riquadro o dopo i due punti ("Capitale: Parigi"), così le frasi non
// dipendono da articoli e preposizioni ("negli Stati Uniti", "dell'Aquila").

/// Probabilità di una domanda generata quando esistono anche quelle scritte a mano.
const generatedShare = 0.25;

/// Paesi a cavallo di due continenti: niente domande sul continente.
const _transcontinental = {'RU', 'TR', 'KZ', 'EG', 'GE', 'AZ', 'AM', 'CY', 'PA', 'ID', 'TL', 'PG'};

bool useGenerated(GenContext g, int bankSize) => bankSize == 0 || g.rng.nextDouble() < generatedShare;

final List<Country> _known = [for (final c in countries) if (c.sovereign && c.pop >= 5) c];
final List<Country> _withCapital = [for (final c in countries) if (c.sovereign && c.hasCapital && c.pop >= 1) c];
final List<Country> _continental = [for (final c in _known) if (!_transcontinental.contains(c.code)) c];
final List<City> _foreignCities = [for (final c in cities) if (c.scope & 6 != 0 && c.country != 'IT') c];

String _cont(ContentPack p, Cont c) => p.s('cont_${c.name}');

Map<String, Object?> _place(String text, [String? flag]) => {'type': 'place', 'text': text, if (flag != null) 'flag': flag};

/// [n] paesi diversi da [c], preferendo lo stesso continente (così non basta la zona del mondo).
List<Country> _neighbours(GenContext g, Country c, List<Country> pool, int n) {
  final same = [for (final o in pool) if (o.cont == c.cont && o.code != c.code) o]..shuffle(g.rng);
  final rest = [for (final o in pool) if (o.cont != c.cont) o]..shuffle(g.rng);
  return [...same, ...rest].take(n).toList();
}

/// Città il cui nome non svela il paese ("Città del Messico", "Kuwait City", "Singapore").
bool _fairCity(ContentPack p, City c) {
  final city = p.cityName(c).toLowerCase();
  final country = p.countryName(c.country).toLowerCase();
  return !city.contains(country) && !country.contains(city);
}

/// Nomi che iniziano con un articolo ("Il Cairo", "The Hague"): stonano dentro una frase.
bool _plainName(ContentPack p, String name) {
  final low = name.toLowerCase();
  for (final a in p.s('articles').split(' ')) {
    if (a.isEmpty) continue;
    if (low.startsWith(a.endsWith("'") ? a : '$a ')) return false;
  }
  return true;
}

String _lat(ContentPack p, double v) => '${p.fmtNum(v.abs(), decimals: 1)}° ${p.s(v >= 0 ? 'dir_n' : 'dir_s')}';

City _cityFor(GenContext g, String key) {
  for (;;) {
    final c = g.pickFrom(key, _foreignCities);
    if (_fairCity(g.pack, c)) return c;
  }
}

// ------------------------------------------------------------------ quiz

Challenge generatedQuiz(GenContext g) {
  final p = g.pack;
  switch (g.rng.nextInt(3)) {
    case 0: // capitale, a scelta
      final c = g.pickFrom('gq_cap', _withCapital);
      final names = [c, ..._neighbours(g, c, _withCapital, 3)].map((o) => p.country(o.code)?.capital ?? '?').toList();
      final (opts, ans) = g.shuffle(names, 0);
      return Challenge(mode: GameMode.quiz, prompt: p.s('capital_of'), visual: _place(p.countryName(c.code), c.code), options: opts, answer: ans);
    case 1: // continente
      final c = g.pickFrom('gq_cont', _continental);
      final others = [for (final k in Cont.values) if (k != c.cont && k != Cont.antarctica) k]..shuffle(g.rng);
      final (opts, ans) = g.shuffle([c.cont, ...others.take(3)].map((k) => _cont(p, k)).toList(), 0);
      return Challenge(mode: GameMode.quiz, prompt: p.s('q_continent'), visual: _place(p.countryName(c.code), c.code), options: opts, answer: ans);
    default: // città → paese
      final city = _cityFor(g, 'gq_city');
      final home = countries.firstWhere((o) => o.code == city.country);
      final names = [home, ..._neighbours(g, home, _known, 3)].map((o) => p.countryName(o.code)).toList();
      final (opts, ans) = g.shuffle(names, 0);
      return Challenge(mode: GameMode.quiz, prompt: p.s('q_city_country'), visual: _place(p.cityName(city)), options: opts, answer: ans);
  }
}

// ------------------------------------------------------------------ vero o falso

Challenge generatedTrueFalse(GenContext g) {
  final p = g.pack;
  final truth = g.rng.nextBool();
  Challenge tf(String prompt, String? note, [Map<String, Object?>? visual]) => Challenge(
        mode: GameMode.trueFalse,
        prompt: prompt,
        visual: visual,
        options: [p.s('tf_true'), p.s('tf_false')],
        answer: truth ? 0 : 1,
        note: truth ? null : note,
        timeMs: 9000,
      );

  switch (g.rng.nextInt(4)) {
    case 0: // capitale
      final c = g.pickFrom('gtf_cap', _withCapital);
      final real = p.country(c.code)?.capital ?? '?';
      final shown = truth ? real : p.country(_neighbours(g, c, _withCapital, 1).first.code)?.capital ?? '?';
      return tf(p.s('tf_capital', {'capital': shown}), p.s('tf_capital', {'capital': real}), _place(p.countryName(c.code), c.code));
    case 1: // continente
      final c = g.pickFrom('gtf_cont', _continental);
      final others = [for (final k in Cont.values) if (k != c.cont && k != Cont.antarctica) k];
      final shown = truth ? c.cont : others[g.rng.nextInt(others.length)];
      return tf(p.s('tf_continent', {'cont': _cont(p, shown)}), p.s('tf_continent', {'cont': _cont(p, c.cont)}),
          _place(p.countryName(c.code), c.code));
    case 2: // città → paese
      final city = _cityFor(g, 'gtf_city');
      final home = countries.firstWhere((o) => o.code == city.country);
      final shown = truth ? home : _neighbours(g, home, _known, 1).first;
      return tf(p.s('tf_country', {'country': p.countryName(shown.code)}), p.s('tf_country', {'country': p.countryName(home.code)}),
          _place(p.cityName(city)));
    default: // più a nord
      late City a, b;
      do {
        a = _foreignCities[g.rng.nextInt(_foreignCities.length)];
        b = _foreignCities[g.rng.nextInt(_foreignCities.length)];
      } while ((a.lat - b.lat).abs() < 2 || !_plainName(p, p.cityName(a)) || !_plainName(p, p.cityName(b)));
      // La domanda è sempre "a più a nord di b": la verità decide l'ordine.
      final (x, y) = (a.lat > b.lat) == truth ? (a, b) : (b, a);
      final note = '${p.cityName(x)}: ${_lat(p, x.lat)} · ${p.cityName(y)}: ${_lat(p, y.lat)}';
      final ch = tf(p.s('tf_north', {'a': p.cityName(x), 'b': p.cityName(y)}), note);
      return Challenge(mode: ch.mode, prompt: ch.prompt, options: ch.options, answer: ch.answer, note: note, timeMs: ch.timeMs);
  }
}

// ------------------------------------------------------------------ intruso

Challenge generatedIntruder(GenContext g) {
  final p = g.pack;
  if (g.rng.nextBool()) {
    // tre paesi dello stesso continente e uno no
    final base = g.pickFrom('gi_cont', _continental);
    final same = [for (final o in _continental) if (o.cont == base.cont && o.code != base.code) o]..shuffle(g.rng);
    final other = [for (final o in _continental) if (o.cont != base.cont) o];
    final odd = other[g.rng.nextInt(other.length)];
    final names = [p.countryName(odd.code), p.countryName(base.code), ...same.take(2).map((o) => p.countryName(o.code))];
    final (opts, ans) = g.shuffle(names, 0);
    return Challenge(
        mode: GameMode.intruder, prompt: p.s('intruder_prompt'), options: opts, answer: ans, note: p.s('intruder_cont_note', {'cont': _cont(p, base.cont)}));
  }
  // tre città dello stesso paese e una no
  final byCountry = <String, List<City>>{};
  for (final c in cities) {
    if (c.scope & 6 != 0 || c.country == 'IT') byCountry.putIfAbsent(c.country, () => []).add(c);
  }
  final eligible = [for (final e in byCountry.entries) if (e.value.length >= 3) e.key]..sort();
  final country = g.pickFrom('gi_city', eligible);
  final same = List.of(byCountry[country]!)..shuffle(g.rng);
  final home = countries.firstWhere((o) => o.code == country);
  // L'intrusa viene da un paese vicino, ma non dallo stesso.
  final near = {for (final o in _neighbours(g, home, _known, 6)) o.code};
  final pool = [for (final c in _foreignCities) if (near.contains(c.country)) c];
  final odd = pool.isEmpty ? _foreignCities.firstWhere((c) => c.country != country) : pool[g.rng.nextInt(pool.length)];
  final names = [p.cityName(odd), ...same.take(3).map(p.cityName)];
  final (opts, ans) = g.shuffle(names, 0);
  return Challenge(
      mode: GameMode.intruder, prompt: p.s('intruder_prompt'), options: opts, answer: ans, note: p.s('intruder_city_note', {'country': p.countryName(country)}));
}

// ------------------------------------------------------------------ il più vicino

final List<Country> _estimatePop = [for (final c in countries) if (c.sovereign && c.pop >= 1) c];
final List<Country> _estimateArea = [for (final c in countries) if (c.sovereign && c.area >= 20000) c];

Challenge generatedEstimate(GenContext g, GameMode mode) {
  final p = g.pack;
  if (g.rng.nextBool()) {
    final c = g.pickFrom('ge_pop', _estimatePop);
    return Challenge(
        mode: mode, prompt: p.s('est_pop', {'country': p.countryName(c.code)}), answer: c.pop, unit: p.s('unit_millions'), timeMs: 20000, stage2TimeMs: 20000);
  }
  final c = g.pickFrom('ge_area', _estimateArea);
  return Challenge(
      mode: mode, prompt: p.s('est_area', {'country': p.countryName(c.code)}), answer: c.area, unit: p.s('km2'), timeMs: 20000, stage2TimeMs: 20000);
}
