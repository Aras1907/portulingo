#!/usr/bin/env python3
"""Builds assets/words.txt: common Portuguese words with a short English meaning.

Shown when a learner's word is heard as another word that the course doesn't teach.
Usage: make-glosses.py kaikki.org-dictionary-Portuguese.jsonl.gz pt_50k.txt > assets/words.txt
Sources: Wiktionary through https://kaikki.org (CC BY-SA 4.0) and
https://github.com/hermitdave/FrequencyWords (2018/pt, CC BY-SA 4.0).
"""
import gzip, json, re, sys

common = {}
for n, line in enumerate(open(sys.argv[2], encoding='utf-8')):
    w = line.split()[0]
    if re.fullmatch(r'[a-záàâãéêíóôõúüç-]{2,}|[aeoéàó]', w): common[w] = n

SKIP = {'obsolete', 'archaic', 'rare', 'dated', 'vulgar', 'offensive', 'derogatory', 'slur', 'Brazil', 'historical', 'misspelling', 'abbreviation', 'initialism', 'letter', 'ethnic', 'slang', 'poetic', 'pre-reform', 'superseded', 'Internet', 'dialectal', 'regional'}
POS = {'verb': 0, 'noun': 0, 'adj': 0, 'adv': 0, 'pron': -1, 'prep': -1, 'conj': -1, 'det': -1, 'article': -1, 'num': -1, 'contraction': -1, 'intj': 1}
RUDE = re.compile(r'\b(vulgar|penis|vagina|vulva|fuck\w*|shit\w*|cunt|whore|prostitute|slut|faggot|testicles?|semen|masturbat\w*|sexual\w*|orgasm\w*|nigg\w*|anus|arse\w*|ass|bitch|bastard)\b', re.I)
direct, forms, rude = {}, {}, set()


def short(g):
    g = re.sub(r'\s*\([^()]*\)', '', re.sub(r'\s*\([^()]*\)', '', g)).strip(' .;:')
    if re.search(r'[()]|\b(synonym|spelling|form|abbreviation|ellipsis|clipping|initialism) of\b|the state of being', g): return ''
    g = re.split(r'[;:]| — ', g)[0].strip()
    g = ', '.join(g.split(', ')[:2])
    return g if 1 < len(g) <= 45 else ''


for line in gzip.open(sys.argv[1], 'rt', encoding='utf-8'):
    e = json.loads(line)
    w, pos = e.get('word', ''), e.get('pos')
    if w not in common and pos not in ('verb', 'noun', 'adj'): continue
    if pos not in POS: continue
    for i, s in enumerate(e.get('senses', [])):
        g = (s.get('glosses') or [''])[-1]
        tags = set(s.get('tags', []))
        if RUDE.search(g) or tags & {'vulgar', 'offensive', 'slur', 'derogatory'}:
            if i == 0: rude.add(w)
            continue
        ref = s.get('form_of') or s.get('alt_of')
        if ref:
            if not tags & SKIP: forms.setdefault(w, []).append((POS[pos], ref[0]['word'], tags, (s.get('glosses') or [''])[0]))
            continue
        if tags & SKIP: continue
        t = short(g)
        if t: direct.setdefault(w, []).append((POS[pos], i, t))


def meaning(w):
    """Best direct sense, or None."""
    d = sorted(direct.get(w, []), key=lambda x: (x[0], x[1]))
    out = []
    for _, _, t in d:
        if t.lower() not in [o.lower() for o in out]: out.append(t)
        if len(out) == 2: break
    return ' / '.join(out) if out else None


out = []
for w in sorted(common, key=common.get):
    if w in rude: continue
    m = meaning(w)
    f = None
    for _, base, tags, _ in forms.get(w, []):
        b = meaning(base)
        if b and base != w and base not in rude:
            f = f'{"plural" if tags & {"plural"} and "person" not in " ".join(tags) and "first-person" not in tags and "second-person" not in tags and "third-person" not in tags else "form"} of {base}: {b}'
            break
    g = m or f
    # an everyday verb form beats a rare noun spelled the same
    if m and f and forms[w][0][1].endswith(('ar', 'er', 'ir', 'or')) and common.get(forms[w][0][1], 9e9) < 1500: g = f'{f} / {m.split(" / ")[0]}'
    if g and len(g) <= 90: out.append((w, g))
for w, g in sorted(out): print(f'{w}\t{g}')
