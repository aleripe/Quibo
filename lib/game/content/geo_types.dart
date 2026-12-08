import 'dart:math';

enum Cont { africa, antarctica, asia, europe, northAmerica, oceania, southAmerica }

/// Dati di un paese indipendenti dalla lingua (i nomi sono nel pacchetto di contenuti).
class Country {
  const Country(
    this.code,
    this.cont, {
    this.pop = 0,
    this.area = 0,
    this.hasCapital = false,
    this.lat = 0,
    this.lon = 0,
    this.flag = true,
    this.sovereign = true,
  });

  /// Codice ISO 3166-1 alpha-2 (maiuscolo).
  final String code;
  final Cont cont;

  /// Popolazione in milioni e superficie in km² (solo stati sovrani).
  final num pop;
  final num area;
  final bool hasCapital;

  /// Coordinate della capitale.
  final double lat;
  final double lon;
  final bool flag;
  final bool sovereign;
}

class City {
  const City(this.key, this.country, this.lat, this.lon, this.pop, this.scope);

  /// Chiave stabile ("IT|Roma") per trovare il nome nella lingua scelta.
  final String key;
  final String country;
  final double lat;
  final double lon;
  final int pop;

  /// Bit: 1 = mappa Italia, 2 = mappa Europa, 4 = mappa Mondo.
  final int scope;

  bool inScope(int bit) => scope & bit != 0;
}

/// Distanza in km tra due punti (formula dell'emisenoverso).
double haversineKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = sin(dLat / 2) * sin(dLat / 2) + cos(rad(lat1)) * cos(rad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
  return 2 * r * asin(min(1, sqrt(a)));
}
