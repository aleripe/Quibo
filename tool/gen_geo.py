"""Genera i dati geografici di Quibo (Dart + asset) dai dataset aperti e dalla curatela in curate.py."""
import hashlib, json, os, shutil, sys
sys.path.insert(0, os.path.dirname(__file__))
from curate import S, NAME_FIX

ROOT = sys.argv[1]  # cartella del progetto Flutter
base = {r['code']: r for r in json.load(open('/tmp/geo/base.json'))}
cities = json.load(open('/tmp/geo/cities_small.json'))  # [name, cc, lat, lon, pop, feature, altNames]

def dq(s):  # stringa Dart tra apici singoli
    return "'" + s.replace('\\', '\\\\').replace("'", "\\'") + "'"

# ------------------------------------------------------------------ bandiere (senza doppioni)
flag_dir = '/tmp/geo/node_modules/flag-icons/flags/4x3'
by_hash = {}
for f in sorted(os.listdir(flag_dir)):
    code = f[:-4].upper()
    if code not in base:
        continue
    h = hashlib.md5(open(os.path.join(flag_dir, f), 'rb').read()).hexdigest()
    by_hash.setdefault(h, []).append(code)
flag_codes = set()
for h, codes in by_hash.items():
    sov = [c for c in codes if c in S]
    flag_codes.add(sov[0] if sov else sorted(codes)[0])
# Territori con bandiera identica a quella di uno stato sono già esclusi; togliamo anche l'Antartide-generica.
# Territori che usano (varianti di) la bandiera di un altro stato: sarebbero indistinguibili.
flag_codes -= {'AQ', 'BV', 'SJ', 'HM', 'UM', 'MF', 'GF', 'GP', 'MQ', 'RE', 'YT', 'BL', 'PM', 'WF'}
out_flags = os.path.join(ROOT, 'assets/flags')
shutil.rmtree(out_flags, ignore_errors=True)
os.makedirs(out_flags)
for c in sorted(flag_codes):
    shutil.copy(os.path.join(flag_dir, c.lower() + '.svg'), os.path.join(out_flags, c.lower() + '.svg'))

# ------------------------------------------------------------------ paesi
CONT = {'AF': 'Cont.africa', 'AN': 'Cont.antarctica', 'AS': 'Cont.asia', 'EU': 'Cont.europe', 'NA': 'Cont.northAmerica', 'OC': 'Cont.oceania', 'SA': 'Cont.southAmerica'}
lines = []
names_it = {}
for code, r in sorted(base.items(), key=lambda kv: kv[1]['it']):
    if code not in S and code not in flag_codes:
        continue
    name = NAME_FIX.get(code, r['it']).replace('  ', ' ').strip()
    cont = CONT.get(r['cont'] or '', 'Cont.antarctica')
    if code in ('RU', 'TR'):
        cont = 'Cont.europe' if code == 'RU' else 'Cont.asia'
    names_it[code] = {'n': name, 'al': S[code][4] if code in S else [], 'cap': S[code][2] if code in S else None,
                      'capAl': S[code][3] if code in S else []}
    if code in S:
        pop, area, cap, cap_alias, aliases = S[code]
        lat, lon = r.get('lat'), r.get('lon')
        lines.append(f"  Country({dq(code)}, {cont!s}, pop: {pop}, area: {area}, hasCapital: {str(cap is not None).lower()}, "
                     f"lat: {lat or 0}, lon: {lon or 0}, flag: {str(code in flag_codes).lower()}),")
    else:
        lines.append(f"  Country({dq(code)}, {cont}, sovereign: false, flag: true),")

shape_codes = sorted(json.load(open('/tmp/geo/out/geo/shapes.json')).keys())
countries_dart = f"""// GENERATO da tool/gen_geo.py: non modificare a mano.
// Dati indipendenti dalla lingua; i nomi sono in assets/content/<lingua>/geo.json.
// Coordinate capitali: GeoNames (CC BY 4.0).
// Popolazione (milioni, ~2024) e superficie (km²): valori arrotondati curati a mano.
import 'geo_types.dart';

const countries = <Country>[
{chr(10).join(lines)}
];

/// Paesi per cui esiste una sagoma in assets/geo/shapes.json.
const shapeCodes = <String>{{{', '.join(dq(c) for c in shape_codes)}}};
"""
open(os.path.join(ROOT, 'lib/game/content/countries.dart'), 'w').write(countries_dart)

# ------------------------------------------------------------------ inglese
from text_norm import norm
en_all = json.load(open('/tmp/geo/en_names.json'))  # codice -> [nomi inglesi]
EN_NAME = {'US': 'United States', 'RU': 'Russia', 'GB': 'United Kingdom', 'KR': 'South Korea', 'SY': 'Syria', 'LA': 'Laos',
           'MD': 'Moldova', 'CZ': 'Czechia', 'MK': 'North Macedonia', 'FM': 'Micronesia', 'VA': 'Vatican City', 'TW': 'Taiwan',
           'IR': 'Iran', 'TZ': 'Tanzania', 'CD': 'DR Congo', 'CG': 'Congo', 'PS': 'Palestine', 'GM': 'Gambia',
           'CI': 'Ivory Coast', 'VN': 'Vietnam', 'BN': 'Brunei', 'BO': 'Bolivia', 'VE': 'Venezuela', 'KP': 'North Korea'}

def capital_en(code):
    from countries_en import CAP_EN
    cap_it = S[code][2]
    accepted = {norm(x) for x in [cap_it, *S[code][3]]}
    en = CAP_EN.get(code)
    return en if en and norm(en) in accepted else cap_it

en_countries = {}
for code in names_it:
    cands = [n for n in en_all.get(code, []) if ',' not in n]
    name = EN_NAME.get(code) or (cands[0] if cands else base[code].get('en') or names_it[code]['n'])
    entry = {'n': name, 'al': [n for n in en_all.get(code, []) if n != name] + names_it[code]['al']}
    if code in S and S[code][2]:
        cap = capital_en(code)
        entry['cap'] = cap
        entry['capAl'] = [x for x in [S[code][2], *S[code][3]] if x != cap]
    else:
        entry['cap'] = None
        entry['capAl'] = []
    en_countries[code] = entry

# ------------------------------------------------------------------ città
def find(gname, cc):
    best = None
    for n, c, lat, lon, pop, feat, alt in cities:
        if c != cc:
            continue
        if n == gname or (alt and gname in alt.split(',')):
            if best is None or pop > best[4]:
                best = (n, c, lat, lon, pop)
    return best

IT_EXCLUDE = {'Mestre', 'Acilia-Castel Fusano-Ostia Antica', 'Fuorigrotta', "San Carlo All'Arena", 'Arenella',
              'Lido di Ostia', 'Pianura', 'Ponticelli', 'Soccavo', 'San Lorenzo', 'Giugliano in Campania',
              'Sesto San Giovanni', 'Cinisello Balsamo', 'Guidonia Montecelio', 'Afragola', 'Casoria',
              'Torre del Greco', 'Marano di Napoli', 'Acerra', 'Portici', 'Ercolano', 'Scafati', 'Moncalieri',
              'Nichelino', 'Collegno', 'Rivoli', 'Paderno Dugnano', 'Cologno Monzese', 'Casalnuovo di Napoli',
              'San Giorgio a Cremano', 'Misterbianco', 'Rho', 'Legnano', 'Gallarate', 'Busto Arsizio',
              'Quartu Sant\'Elena', 'Bagheria', 'Paternò', 'Aversa', 'Battipaglia', 'Cava Dè Tirreni', 'Velletri',
              'Pozzuoli', 'Anzio', 'Sesto Fiorentino', 'Corato', 'Bisceglie', 'Molfetta', 'Bitonto', 'Altamura'}
IT_NAMES = {'Rome': 'Roma', 'Milan': 'Milano', 'Naples': 'Napoli', 'Turin': 'Torino', 'Genoa': 'Genova',
            'Florence': 'Firenze', 'Venice': 'Venezia', "Reggio nell'Emilia": 'Reggio Emilia', 'Carpi Centro': 'Carpi',
            'Montesilvano Marina': 'Montesilvano', 'San Remo': 'Sanremo', 'Mantua': 'Mantova', 'Syracuse': 'Siracusa',
            'Padua': 'Padova', 'Leghorn': 'Livorno'}
IT_ADD = ['Aosta', 'Campobasso', 'Isernia', "L'Aquila", 'Teramo', 'Chieti', 'Macerata', 'Fermo', 'Ascoli Piceno',
          'Siena', 'Rieti', 'Frosinone', 'Sondrio', 'Belluno', 'Rovigo', 'Gorizia', 'Biella', 'Verbania', 'Mantova',
          'Lodi', 'Vibo Valentia', 'Agrigento', 'Enna', 'Oristano', 'Nuoro', 'Urbino', 'Assisi', 'Sorrento',
          'Amalfi', 'Taormina', 'Cortina d\'Ampezzo', 'Alghero', 'Tropea', 'Portofino', 'Matera', 'Spoleto',
          'Orvieto', 'Volterra', 'San Gimignano', 'Bormio', 'Courmayeur', 'Lampedusa', 'Olbia', 'Gubbio', 'Crema']

out_c = []  # (nome, cc, lat, lon, pop, scope)
seen = {}

def add(name, row, scope, en=None):
    key = (name, row[1])
    if key in seen:
        seen[key][5] |= scope
        return
    rec = [name, row[1], row[2], row[3], row[4], scope, en or row[0]]
    seen[key] = rec
    out_c.append(rec)

for n, c, lat, lon, pop, feat, alt in sorted(cities, key=lambda r: -r[4]):
    if c == 'IT' and pop >= 45000 and n not in IT_EXCLUDE:
        add(IT_NAMES.get(n, n), (n, c, lat, lon, pop), 1)
for n in IT_ADD:
    r = find(n, 'IT') or find(n.replace("'", '’'), 'IT')
    if r:
        add(IT_NAMES.get(n, n), r, 1)
    else:
        print('manca IT', n)

# (nome italiano, nome GeoNames, paese, scope)  scope: 2 = Europa, 4 = Mondo
EXTRA = [
 ('Barcellona', 'Barcelona', 'ES', 6), ('Valencia', 'Valencia', 'ES', 2), ('Siviglia', 'Sevilla', 'ES', 2),
 ('Bilbao', 'Bilbao', 'ES', 2), ('Malaga', 'Málaga', 'ES', 2), ('Saragozza', 'Zaragoza', 'ES', 2),
 ('Palma di Maiorca', 'Palma', 'ES', 2), ('Porto', 'Porto', 'PT', 2), ('Marsiglia', 'Marseille', 'FR', 6),
 ('Lione', 'Lyon', 'FR', 2), ('Nizza', 'Nice', 'FR', 2), ('Bordeaux', 'Bordeaux', 'FR', 2),
 ('Tolosa', 'Toulouse', 'FR', 2), ('Strasburgo', 'Strasbourg', 'FR', 2), ('Nantes', 'Nantes', 'FR', 2),
 ('Lilla', 'Lille', 'FR', 2), ('Monaco di Baviera', 'Munich', 'DE', 6), ('Amburgo', 'Hamburg', 'DE', 2),
 ('Francoforte', 'Frankfurt am Main', 'DE', 2), ('Colonia', 'Köln', 'DE', 2), ('Stoccarda', 'Stuttgart', 'DE', 2),
 ('Dresda', 'Dresden', 'DE', 2), ('Lipsia', 'Leipzig', 'DE', 2), ('Norimberga', 'Nürnberg', 'DE', 2),
 ('Brema', 'Bremen', 'DE', 2), ('Zurigo', 'Zürich', 'CH', 6), ('Ginevra', 'Genève', 'CH', 6),
 ('Basilea', 'Basel', 'CH', 2), ('Lugano', 'Lugano', 'CH', 2), ('Salisburgo', 'Salzburg', 'AT', 2),
 ('Innsbruck', 'Innsbruck', 'AT', 2), ('Graz', 'Graz', 'AT', 2), ('Cracovia', 'Kraków', 'PL', 2),
 ('Danzica', 'Gdańsk', 'PL', 2), ('Breslavia', 'Wrocław', 'PL', 2), ('Brno', 'Brno', 'CZ', 2),
 ('Bergen', 'Bergen', 'NO', 2), ('Tromsø', 'Tromsø', 'NO', 2), ('Göteborg', 'Göteborg', 'SE', 2),
 ('Malmö', 'Malmö', 'SE', 2), ('Edimburgo', 'Edinburgh', 'GB', 2), ('Glasgow', 'Glasgow', 'GB', 2),
 ('Manchester', 'Manchester', 'GB', 2), ('Liverpool', 'Liverpool', 'GB', 2), ('Birmingham', 'Birmingham', 'GB', 2),
 ('Belfast', 'Belfast', 'GB', 2), ('Cork', 'Cork', 'IE', 2), ('Anversa', 'Antwerpen', 'BE', 2),
 ('Rotterdam', 'Rotterdam', 'NL', 2), ('San Pietroburgo', 'Saint Petersburg', 'RU', 6), ('Odessa', 'Odessa', 'UA', 2),
 ('Leopoli', 'Lviv', 'UA', 2), ('Salonicco', 'Thessaloníki', 'GR', 2), ('Istanbul', 'Istanbul', 'TR', 6),
 ('Spalato', 'Split', 'HR', 2), ('Dubrovnik', 'Dubrovnik', 'HR', 2), ('Smirne', 'İzmir', 'TR', 2),
 ('Milano', 'Milan', 'IT', 6), ('Napoli', 'Naples', 'IT', 6), ('Venezia', 'Venice', 'IT', 6),
 ('Firenze', 'Florence', 'IT', 2), ('Torino', 'Turin', 'IT', 2), ('Palermo', 'Palermo', 'IT', 2),
 ('Bologna', 'Bologna', 'IT', 2), ('Genova', 'Genoa', 'IT', 2), ('Bari', 'Bari', 'IT', 2), ('Cagliari', 'Cagliari', 'IT', 2),
 ('New York', 'New York City', 'US', 4), ('Los Angeles', 'Los Angeles', 'US', 4), ('Chicago', 'Chicago', 'US', 4),
 ('San Francisco', 'San Francisco', 'US', 4), ('Miami', 'Miami', 'US', 4), ('Seattle', 'Seattle', 'US', 4),
 ('Houston', 'Houston', 'US', 4), ('Las Vegas', 'Las Vegas', 'US', 4), ('Anchorage', 'Anchorage', 'US', 4),
 ('Honolulu', 'Honolulu', 'US', 4), ('New Orleans', 'New Orleans', 'US', 4), ('Toronto', 'Toronto', 'CA', 4),
 ('Vancouver', 'Vancouver', 'CA', 4), ('Montréal', 'Montréal', 'CA', 4), ('Rio de Janeiro', 'Rio de Janeiro', 'BR', 4),
 ('San Paolo', 'São Paulo', 'BR', 4), ('Manaus', 'Manaus', 'BR', 4), ('Salvador', 'Salvador', 'BR', 4),
 ('Città del Capo', 'Cape Town', 'ZA', 4), ('Johannesburg', 'Johannesburg', 'ZA', 4), ('Lagos', 'Lagos', 'NG', 4),
 ('Casablanca', 'Casablanca', 'MA', 4), ('Marrakech', 'Marrakesh', 'MA', 4), ('Alessandria d\'Egitto', 'Alexandria', 'EG', 4),
 ('Zanzibar', 'Zanzibar', 'TZ', 4), ('Dubai', 'Dubai', 'AE', 4), ('Gerusalemme', 'Jerusalem', 'IL', 4),
 ('Tel Aviv', 'Tel Aviv', 'IL', 4), ('La Mecca', 'Mecca', 'SA', 4), ('Mumbai', 'Mumbai', 'IN', 4),
 ('Calcutta', 'Kolkata', 'IN', 4), ('Bangalore', 'Bengaluru', 'IN', 4), ('Shanghai', 'Shanghai', 'CN', 4),
 ('Hong Kong', 'Hong Kong', 'HK', 4), ('Lhasa', 'Lhasa', 'CN', 4), ('Osaka', 'Osaka', 'JP', 4), ('Kyoto', 'Kyoto', 'JP', 4),
 ('Ho Chi Minh', 'Ho Chi Minh City', 'VN', 4), ('Sydney', 'Sydney', 'AU', 4), ('Melbourne', 'Melbourne', 'AU', 4),
 ('Perth', 'Perth', 'AU', 4), ('Darwin', 'Darwin', 'AU', 4), ('Auckland', 'Auckland', 'NZ', 4),
 ('Novosibirsk', 'Novosibirsk', 'RU', 4), ('Vladivostok', 'Vladivostok', 'RU', 4), ('Samarcanda', 'Samarkand', 'UZ', 4),
 ('Cusco', 'Cusco', 'PE', 4), ('La Paz', 'La Paz', 'BO', 4), ('Ushuaia', 'Ushuaia', 'AR', 4),
 ('Cancún', 'Cancún', 'MX', 4), ('Guadalajara', 'Guadalajara', 'MX', 4), ('Karachi', 'Karachi', 'PK', 4),
 ('Lahore', 'Lahore', 'PK', 4), ('Bali (Denpasar)', 'Denpasar', 'ID', 4), ('Phuket', 'Phuket', 'TH', 4),
 ('Nuuk', 'Nuuk', 'GL', 4),
]
for it_name, gname, cc, scope in EXTRA:
    r = find(gname, cc)
    if r:
        add(it_name, r, scope)
    else:
        print('manca', it_name, gname, cc)

# Capitali: Europa (stati europei) e Mondo (tutte).
for code, (pop, area, cap, cap_alias, aliases) in S.items():
    r = base.get(code)
    if not cap or not r or r.get('lat') is None:
        continue
    scope = 4 | (2 if (r['cont'] == 'EU' or code in ('RU', 'CY')) else 0) | (1 if code in ('VA', 'SM') else 0)
    add(cap, (cap, code, round(r['lat'], 3), round(r['lon'], 3), 0), scope, en=capital_en(code))

# Popolazione delle capitali dalla tabella GeoNames, quando c'è.
for rec in out_c:
    if rec[4] == 0:
        gn = base[rec[1]]['capGeo'] if rec[1] in base else None
        r = find(gn, rec[1]) if gn else None
        rec[4] = r[4] if r else 0

# ------------------------------------------------------------------ nomi per lingua
EN_CITY = {'Genève': 'Geneva', 'Köln': 'Cologne', 'Nürnberg': 'Nuremberg', 'Zürich': 'Zurich', 'Thessaloníki': 'Thessaloniki',
           'İzmir': 'Izmir', 'Göteborg': 'Gothenburg', 'Frankfurt am Main': 'Frankfurt', 'Sevilla': 'Seville',
           'Palma': 'Palma de Mallorca', 'Antwerpen': 'Antwerp', 'New York City': 'New York', 'Bengaluru': 'Bangalore',
           'Kolkata': 'Kolkata', 'Ho Chi Minh City': 'Ho Chi Minh City', 'Denpasar': 'Bali (Denpasar)', 'Montréal': 'Montreal',
           'São Paulo': 'São Paulo', 'Saint Petersburg': 'Saint Petersburg', 'Kraków': 'Krakow', 'Gdańsk': 'Gdansk',
           'Wrocław': 'Wroclaw', 'Tromsø': 'Tromso', 'Malmö': 'Malmo', 'Cancún': 'Cancun', 'Málaga': 'Malaga'}
names = {
    'it': {'countries': names_it, 'cities': {f'{c}|{n}': n for n, c, *_ in out_c}},
    'en': {'countries': en_countries, 'cities': {f'{c}|{n}': EN_CITY.get(en, en) for n, c, lat, lon, pop, scope, en in out_c}},
}
for lang, data in names.items():
    d = os.path.join(ROOT, 'assets/content', lang)
    os.makedirs(d, exist_ok=True)
    json.dump(data, open(os.path.join(d, 'geo.json'), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))

city_lines = [f"  City({dq(c + '|' + n)}, {dq(c)}, {lat}, {lon}, {pop}, {scope})," for n, c, lat, lon, pop, scope, en in out_c]
cities_dart = f"""// GENERATO da tool/gen_geo.py: non modificare a mano.
// Coordinate e popolazione: GeoNames (CC BY 4.0), via all-the-cities.
import 'geo_types.dart';

const cities = <City>[
{chr(10).join(city_lines)}
];
"""
open(os.path.join(ROOT, 'lib/game/content/cities.dart'), 'w').write(cities_dart)

os.makedirs(os.path.join(ROOT, 'assets/geo'), exist_ok=True)
for f in os.listdir('/tmp/geo/out/geo'):
    shutil.copy(os.path.join('/tmp/geo/out/geo', f), os.path.join(ROOT, 'assets/geo', f))

print('bandiere', len(flag_codes), '| paesi', len(lines), '| città', len(out_c),
      '| IT', sum(1 for r in out_c if r[5] & 1), 'EU', sum(1 for r in out_c if r[5] & 2), 'MONDO', sum(1 for r in out_c if r[5] & 4))
