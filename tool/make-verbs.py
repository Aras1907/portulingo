#!/usr/bin/env python3
"""Writes lib/data/verb_forms.dart: conjugations of the everyday verbs in European Portuguese.

Source: Wiktionary through kaikki.org (CC BY-SA 4.0), cached by make-glosses.py in ~/.cache/ptl-dict.
"""
import gzip, json, os
VERBS = """ser estar ter ir fazer querer poder saber dizer ver vir dar ficar falar gostar precisar achar pensar esperar
deixar encontrar comer beber dormir sair chegar trabalhar morar comprar pagar ligar ouvir perceber conhecer levar trazer
pôr abrir fechar ler escrever perder ajudar jogar tomar""".split()
PERSONS = [('first-person', 'singular'), ('second-person', 'singular'), ('third-person', 'singular'), ('first-person', 'plural'), ('third-person', 'plural')]
TENSES = [('present', 'indicative'), ('preterite', 'indicative'), ('imperfect', 'indicative'), ('present', 'subjunctive')]
BAD = {'negative', 'Brazil', 'obsolete', 'archaic', 'dated', 'alternative', 'superseded', 'nonstandard'}
found = {}
with gzip.open(os.path.expanduser('~/.cache/ptl-dict/pt.jsonl.gz'), 'rt') as f:
    for line in f:
        if '"pos": "verb"' not in line or 'conjugation' not in line: continue
        d = json.loads(line)
        w = d['word']
        if d.get('lang_code') != 'pt' or w not in VERBS or w in found: continue
        def pick(*tags):
            l = []
            for x in d['forms']:
                t = set(x.get('tags', []))
                if x.get('source') == 'conjugation' and set(tags) <= t and not (t & BAD) and x['form'] not in l:
                    l.append(x['form'])
            return l
        rows = [[pick(*t, *p) for p in PERSONS] for t in TENSES]
        rows.append([pick('imperative', 'affirmative', 'second-person', 'singular') or pick('imperative', 'second-person', 'singular')])
        rows.append([pick('participle', 'past', 'masculine', 'singular')])
        found[w] = rows
missing = [v for v in VERBS if v not in found]
assert not missing, missing
out, odd = [], []
for v in VERBS:
    rows = []
    for ti, row in enumerate(found[v]):
        r = []
        for pi, l in enumerate(row):
            if len(l) != 1: odd.append((v, ti, pi, l))
            # "we" in the past of -ar verbs is written with an accent in Portugal
            r.append(next((x for x in l if x.endswith('ámos')), l[0] if l else '?') if ti == 1 and pi == 3 else (l[0] if l else '?'))
        rows.append(' '.join(r))
    out.append(f"  '{v}': '{'|'.join(rows)}',")
open('lib/data/verb_forms.dart', 'w').write(
    "// Written by tool/make-verbs.py from Wiktionary (kaikki.org, CC BY-SA 4.0). Do not edit.\n\n"
    "/// Present | past (perfeito) | imperfect | present subjunctive, each for eu, tu, ele, nós, eles; then the tu command and the participle.\n"
    "const verbForms = {\n" + '\n'.join(out) + '\n};\n')
for o in odd: print(o)
