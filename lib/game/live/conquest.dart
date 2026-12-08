import 'live_game.dart';

/// Conquista (ispirato a Conquiztador): il mondo diviso in 27 regioni. A ogni domanda chi
/// risponde giusto sceglie una regione: libera, oppure di un avversario che è stato più lento
/// o ha sbagliato. Nei conflitti vince il più veloce. Alla fine contano regioni e continenti interi.
class ConquestGame extends LiveGame {
  ConquestGame(super.ctx);

  /// Stessi id di assets/geo/map_regions.json (tool/regions.js); il prefisso è il continente.
  static const regions = [
    'na_can', 'na_usa', 'na_mex', 'sa_north', 'sa_bra', 'sa_south', 'eu_brit', 'eu_iber', 'eu_west', //
    'eu_central', 'eu_nord', 'eu_south', 'eu_east', 'ru', 'af_north', 'af_west', 'af_central', 'af_east',
    'af_south', 'me', 'as_central', 'as_south', 'as_china', 'as_east', 'as_se', 'oc_ind', 'oc_aus',
  ];
  static const pointsPerRegion = 250;
  static const pointsPerContinent = 500;

  static String continentOf(String r) => r == 'ru' ? 'eu' : (r == 'me' ? 'as' : r.split('_').first);

  String step = 'start';
  int qn = 0;
  LiveQuestion? q;
  final Map<String, String> owner = {};

  /// Chi può conquistare in questo turno, dal più veloce.
  List<String> claimers = [];
  final Map<String, String> claims = {};
  List<Map<String, Object?>> changes = [];

  @override
  void start() => _ask();

  void _ask() {
    qn++;
    q = LiveQuestion(ctx.question());
    claimers = [];
    claims.clear();
    changes = [];
    step = 'q';
    ctx.update();
    phase(const Duration(seconds: 13), _resolveQuestion);
  }

  @override
  void act(String pid, Map<String, dynamic> a) {
    if (step == 'q' && a.containsKey('a')) {
      if (q!.answer(pid, a['a'])) _checkAnswered();
    } else if (step == 'claim' && claimers.contains(pid) && !claims.containsKey(pid)) {
      final r = a['claim'];
      if (r is! String || !canClaim(pid, r)) return;
      claims[pid] = r;
      _checkClaimed();
    }
  }

  /// Si può prendere una regione libera, o di chi non è tra i più veloci di te in questo turno.
  bool canClaim(String pid, String r) {
    if (!regions.contains(r)) return false;
    final o = owner[r];
    if (o == null) return true;
    if (o == pid) return false;
    final mine = claimers.indexOf(pid);
    final theirs = claimers.indexOf(o);
    return theirs < 0 || theirs > mine;
  }

  void _checkAnswered() {
    if (online.every(q!.answers.containsKey)) {
      endPhase();
      _resolveQuestion();
    } else {
      ctx.update();
    }
  }

  void _checkClaimed() {
    if (claimers.where(ctx.connected).every(claims.containsKey)) {
      endPhase();
      _resolveClaims();
    } else {
      ctx.update();
    }
  }

  @override
  void playerLeft(String pid) {
    if (step == 'q') _checkAnswered();
    if (step == 'claim') _checkClaimed();
  }

  void _resolveQuestion() {
    if (step != 'q') return;
    q!.revealed = true;
    claimers = q!.rightBySpeed;
    if (claimers.isEmpty) {
      step = 'qr';
      ctx.update();
      phase(const Duration(milliseconds: 3500), _next);
      return;
    }
    step = 'claim';
    ctx.update();
    phase(const Duration(seconds: 12), _resolveClaims);
  }

  void _resolveClaims() {
    if (step != 'claim') return;
    final taken = <String>{};
    for (final id in claimers) {
      final r = claims[id];
      if (r == null || taken.contains(r)) continue;
      taken.add(r);
      changes.add({'by': id, 'r': r, 'from': owner[r]});
      owner[r] = id;
    }
    step = 'claimed';
    ctx.update();
    phase(const Duration(milliseconds: 3500), _next);
  }

  void _next() => qn >= ctx.count ? _finish() : _ask();

  /// Continenti posseduti per intero da ciascuno.
  Map<String, List<String>> get continents {
    final out = <String, List<String>>{};
    for (final c in {for (final r in regions) continentOf(r)}) {
      final rs = regions.where((r) => continentOf(r) == c);
      final o = owner[rs.first];
      if (o != null && rs.every((r) => owner[r] == o)) out.putIfAbsent(o, () => []).add(c);
    }
    return out;
  }

  void _finish() {
    step = 'end';
    final full = continents;
    end({
      for (final id in ids)
        id: owner.values.where((o) => o == id).length * pointsPerRegion + (full[id]?.length ?? 0) * pointsPerContinent,
    });
  }

  @override
  Map<String, Object?> publicState() => {
        'g': 'conquest',
        'step': step,
        'qn': qn,
        'max': ctx.count,
        if (q != null) 'q': q!.json(),
        'owner': owner,
        'claimers': claimers,
        'claimed': claims.keys.toList(),
        'changes': changes,
        'continents': continents,
      };

  @override
  Map<String, Object?>? privateState(String pid) => {
        if (q != null && q!.answers.containsKey(pid)) 'myA': q!.answers[pid],
        'claim': claims[pid],
      };
}
