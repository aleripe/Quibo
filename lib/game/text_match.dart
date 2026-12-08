/// Confronto "tollerante" per le risposte scritte: ignora maiuscole, accenti,
/// punteggiatura, articoli iniziali e piccoli errori di battitura.
library;

const _accents = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a', 'ā': 'a',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o', 'ø': 'o',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c', 'ñ': 'n', 'ș': 's', 'ş': 's', 'š': 's', 'ț': 't', 'ž': 'z', 'ý': 'y', 'ł': 'l', 'ß': 'ss',
};

const _articles = ['il ', 'lo ', 'la ', 'i ', 'gli ', 'le ', "l'", 'un ', 'una ', 'uno ', "un'", 'the '];

String normalize(String s) {
  var t = s.toLowerCase().trim();
  final b = StringBuffer();
  for (final ch in t.split('')) {
    b.write(_accents[ch] ?? ch);
  }
  t = b.toString().replaceAll('’', "'");
  for (final a in _articles) {
    if (t.startsWith(a) && t.length > a.length + 2) {
      t = t.substring(a.length);
      break;
    }
  }
  return t.replaceAll(RegExp(r"[^a-z0-9]"), '');
}

int levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// Errori di battitura ammessi in base alla lunghezza della parola.
int allowedTypos(int length) => length >= 9 ? 2 : (length >= 5 ? 1 : 0);

/// La risposta [given] corrisponde a una delle [accepted]?
/// Con [exact] non si ammettono refusi (es. anagrammi: le lettere devono essere quelle).
bool matches(String given, Iterable<String> accepted, {bool exact = false}) {
  final g = normalize(given);
  if (g.isEmpty) return false;
  for (final a in accepted) {
    final n = normalize(a);
    if (n.isEmpty) continue;
    if (g == n) return true;
    if (!exact && levenshtein(g, n) <= allowedTypos(n.length)) return true;
  }
  return false;
}
