"""Converte una volta sola le banche di contenuti scritte in Dart in assets/content/it/pack.json.

Le liste Dart usate (record, liste, stringhe, numeri, bool) hanno una sintassi quasi identica
a quella di Python: si tolgono commenti e tipi, si traducono true/false/null e si usa literal_eval.
"""
import ast
import json
import os
import re
import sys

ROOT = sys.argv[1]
C = os.path.join(ROOT, 'lib/game/content')


def dart_list(path, name):
    src = open(path, encoding='utf-8').read()
    m = re.search(r'const\s+' + re.escape(name) + r'\s*=\s*(?:<[^\n]*?>)?\s*\[', src)
    if not m:
        raise SystemExit(f'{name} non trovato in {path}')
    i = m.end() - 1
    depth, j, in_str, quote = 0, i, False, ''
    while j < len(src):
        ch = src[j]
        if in_str:
            if ch == '\\':
                j += 2
                continue
            if ch == quote:
                in_str = False
        elif ch in '\'"':
            in_str, quote = True, ch
        elif ch == '/' and src[j + 1] == '/':
            j = src.index('\n', j)
            continue
        elif ch == '[':
            depth += 1
        elif ch == ']':
            depth -= 1
            if depth == 0:
                break
        j += 1
    body = src[i:j + 1]
    # commenti a fine riga fuori dalle stringhe
    out, k, in_str, quote = [], 0, False, ''
    while k < len(body):
        ch = body[k]
        if in_str:
            out.append(ch)
            if ch == '\\':
                out.append(body[k + 1])
                k += 2
                continue
            if ch == quote:
                in_str = False
        elif ch in '\'"':
            in_str, quote = True, ch
            out.append(ch)
        elif ch == '/' and body[k + 1] == '/':
            k = body.index('\n', k)
            continue
        else:
            out.append(ch)
        k += 1
    py = ''.join(out)
    py = re.sub(r'\btrue\b', 'True', py)
    py = re.sub(r'\bfalse\b', 'False', py)
    py = re.sub(r'\bnull\b', 'None', py)
    return ast.literal_eval(py)


def questions(path):
    src = open(path, encoding='utf-8').read()
    out = []
    for m in re.finditer(r"Question\(id: '[^']*', text: (.*?), options: (\[.*?\]), correct: (\d)\)", src):
        out.append({'q': ast.literal_eval(m.group(1)), 'o': ast.literal_eval(m.group(2)), 'a': int(m.group(3))})
    return out


def datasets(path):
    src = open(path, encoding='utf-8').read()
    out = []
    for m in re.finditer(r"Dataset\(\n(.*?)\n  \),", src, re.S):
        blk = m.group(1)
        blk = blk + ',\n'
        get = lambda k: ((re.search(k + r": (.*?),?\n", blk) or [None, None])[1] or '').rstrip(',') or None
        items = ast.literal_eval(re.search(r"items: (\[.*?\])", blk, re.S).group(1))
        out.append({
            'id': ast.literal_eval(get('id')),
            'higher': ast.literal_eval(get('higherPrompt')),
            'order': ast.literal_eval(get('orderPrompt')),
            'unit': ast.literal_eval(get('unit')),
            'minRatio': float(get('minRatio')) if get('minRatio') else 1.15,
            'minDiff': float(get('minDiff')) if get('minDiff') else 0,
            'format': {'_year': 'year'}.get(get('format') or '', None),
            'items': [[n, v] for n, v in items],
        })
    return out


quiz = questions(os.path.join(C, '../questions.dart'))
quiz += [{'q': q, 'o': o, 'a': a} for q, o, a in dart_list(os.path.join(C, 'quiz_more.dart'), 'quizMore')]
tf = dart_list(os.path.join(C, 'facts.dart'), 'trueFalseBank') + dart_list(os.path.join(C, 'truefalse_more.dart'), 'trueFalseMore')
est = dart_list(os.path.join(C, 'facts.dart'), 'estimateBank') + dart_list(os.path.join(C, 'facts_more.dart'), 'estimateMore')
odd = dart_list(os.path.join(C, 'facts.dart'), 'intruderBank') + dart_list(os.path.join(C, 'facts_more.dart'), 'intruderMore')
ana = list(dict.fromkeys(dart_list(os.path.join(C, 'facts.dart'), 'anagramWords') + dart_list(os.path.join(C, 'facts_more.dart'), 'anagramMore')))
who = dart_list(os.path.join(C, 'words.dart'), 'whoAmIBank') + dart_list(os.path.join(C, 'whoami_more.dart'), 'whoAmIMore')
conn = dart_list(os.path.join(C, 'words.dart'), 'connectionsBank') + dart_list(os.path.join(C, 'words_more.dart'), 'connectionsMore')
bluff = dart_list(os.path.join(C, 'words.dart'), 'bluffBank') + dart_list(os.path.join(C, 'words_more.dart'), 'bluffMore')
imp = dart_list(os.path.join(C, 'words.dart'), 'impostorBank') + dart_list(os.path.join(C, 'words_more.dart'), 'impostorMore')
cats = dart_list(os.path.join(C, 'words.dart'), 'categoryBank') + dart_list(os.path.join(C, 'words_more.dart'), 'categoryMore')
letters = dart_list(os.path.join(C, 'words.dart'), 'categoryLetters')
wordle = list(dict.fromkeys(dart_list(os.path.join(C, 'words.dart'), 'wordleTargets') + dart_list(os.path.join(C, 'words_more.dart'), 'wordleMore')))

pack = {
    'quiz': quiz,
    'truefalse': [{'s': s, 'v': v, 'n': n} for s, v, n in tf],
    'estimate': [{'q': q, 'a': a, 'u': u} for q, a, u in est],
    'intruder': [{'o': o, 'a': a, 'n': n} for o, a, n in odd],
    'anagram': ana,
    'whoami': [{'a': a, 'al': al, 'c': c} for a, al, c in who],
    'connections': [[{'n': n, 'w': w} for n, w in p] for p in conn],
    'bluff': [{'s': s, 'a': a, 'al': al} for s, a, al in bluff],
    'impostor': [[w, f] for w, f in imp],
    'categories': cats,
    'letters': letters,
    'wordle': wordle,
    'datasets': datasets(os.path.join(C, 'datasets.dart')),
}
os.makedirs(os.path.join(ROOT, 'assets/content/it'), exist_ok=True)
json.dump(pack, open(os.path.join(ROOT, 'assets/content/it/pack.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print({k: len(v) for k, v in pack.items()})
