"""Aggiunge chiavi ai file ARB: python3 tool/arb_add.py file.json con {chiave: [it, en]}."""
import json, re, sys
add = json.load(open(sys.argv[1]))
for lang, idx in (('it', 0), ('en', 1)):
    p = f'lib/l10n/app_{lang}.arb'
    d = json.load(open(p))
    for k, v in add.items():
        d[k] = v[idx]
        ph = re.findall(r'\{(\w+)\}', v[0])
        assert set(ph) == set(re.findall(r'\{(\w+)\}', v[1])), k
        if lang == 'it' and ph:
            d['@' + k] = {'placeholders': {x: {'type': 'String'} for x in ph}}
    json.dump(d, open(p, 'w'), ensure_ascii=False, indent=2)
print(len(add), 'chiavi')
