#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
===============================================================================
 Shadsun Gold Lens — contrôle des traductions de l'add-on
 Auteur : Tarak Ben Abda – novembre 2026
-------------------------------------------------------------------------------
 FR : Relève dans le code de l'add-on tous les textes affichés (TR("..."),
      ns.T("..."), arguments des widgets W.Text, W.Button, W.Check, W.Cycle,
      W.Dropdown, W.NumberSetting, W.ShowTip, onglets, champs label / tip /
      menuLabel / text, options des sélecteurs) et vérifie que chacun a sa
      traduction anglaise dans Locale/enUS*.lua (table ns.EN), avec les mêmes
      paramètres %s / %d. Échoue s'il en manque.
      Usage : python3 check_traductions.py [--liste]
 EN : Lists every displayed string of the add-on and checks that ns.EN has an
      English translation with the same %s / %d placeholders.
===============================================================================
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.join(HERE, "..", "..", "ShadsunGoldLens")
SKIP_FILES = {"Diagnostics.lua"}       # rapports de diagnostic : en français (support)
STR = r'"((?:[^"\\]|\\.)*)"'

PATTERNS = [
    re.compile(r'\b(?:TR|ns\.T)\(\s*' + STR),
    re.compile(r'\bW\.Text\([^,()]+,\s*[^,()]+,\s*' + STR),
    re.compile(r'\bW\.(?:Button|Check|NumberSetting)\([^,()]+,\s*' + STR),
    re.compile(r'\bW\.(?:Cycle|Dropdown)\([^,()]+,\s*[^,()]+,\s*' + STR),
    re.compile(r'\bW\.ShowTip\([^,()]+,\s*' + STR + r'(?:\s*,\s*' + STR + r')?'),
    re.compile(r'\bRegisterTab\(\s*"[^"]*",\s*' + STR),
    re.compile(r'\b(?:label|tip|menuLabel|text)\s*=\s*' + STR),
    re.compile(r'\{\s*"[A-Za-z_0-9]*",\s*' + STR + r'(?:\s*,\s*' + STR + r')?'),   # options { clé, "libellé", "aide" }
    re.compile(r'\{\s*-?\d+,\s*' + STR + r'\s*\}'),                                 # { 0, "Médiocre" }
    re.compile(r'\bINVTYPE_[A-Z]+\s*=\s*' + STR),
    re.compile(r'\[\d+\]\s*=\s*' + STR),                                            # métiers de secours
    re.compile(r'^\s*"(/sgl[^"]*)",?\s*$', re.M),                                    # aide /sgl
]
FMT = re.compile(r"%[\d.]*[dsfx%]")


def displayed(s):
    if not re.search(r"[A-Za-zÀ-ÿ]", s):
        return False
    if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_.:/\-]*", s) and not re.search(r"[A-Z]", s[:1]):
        return False                         # identifiants : clés, polices, événements
    if re.fullmatch(r"(GameFont|INVTYPE_|ANCHOR_|Interface)\S*", s) or s.startswith("|") or "\\\\" in s:
        return False
    if re.fullmatch(r"[A-Z_]+", s) or re.fullmatch(r"[A-Z][a-z]+[A-Z]\w*", s):
        return False                         # NOM_D_EVENEMENT, NomDeCadre
    return True


def strip_comments(src):
    out = []
    for line in src.split("\n"):
        i, q = 0, None
        while i < len(line):
            c = line[i]
            if q:
                if c == "\\":
                    i += 1
                elif c == q:
                    q = None
            elif c in "\"'":
                q = c
            elif line.startswith("--", i):
                line = line[:i]
                break
            i += 1
        out.append(line)
    return "\n".join(out)


def required():
    found = {}
    for d in ("Core", "UI"):
        for f in sorted(os.listdir(os.path.join(ADDON, d))):
            if f in SKIP_FILES or not f.endswith(".lua"):
                continue
            src = strip_comments(open(os.path.join(ADDON, d, f), encoding="utf-8").read())
            for pat in PATTERNS:
                for m in pat.finditer(src):
                    for g in m.groups():
                        if g is not None and displayed(g):
                            s = g.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")
                            found.setdefault(s, d + "/" + f)
    return found


def english():
    """Clés et valeurs de ns.EN, lues dans Locale/enUS*.lua."""
    en = {}
    loc = os.path.join(ADDON, "Locale")
    pair = re.compile(r'\[\s*' + STR + r'\s*\]\s*=\s*((?:' + STR + r'\s*\.\.\s*)*' + STR + r')', re.S)
    for f in sorted(os.listdir(loc)):
        if not f.startswith("enUS"):
            continue
        src = open(os.path.join(loc, f), encoding="utf-8").read()
        for m in pair.finditer(src):
            k = m.group(1).replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")
            v = "".join(re.findall(STR, m.group(2)))
            en[k] = v.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")
    return en


def main():
    req, en = required(), english()
    missing = sorted(s for s in req if s not in en)
    badfmt = sorted(s for s in req if s in en and sorted(FMT.findall(s)) != sorted(FMT.findall(en[s])))
    if "--liste" in sys.argv:
        for s in missing:
            print("%s\t%s" % (req[s], s.replace("\n", "\\n")))
        return 0
    ok = not missing and not badfmt
    print("  %s  Traductions : %d textes affichés, %d sans anglais, %d avec des paramètres différents"
          % ("OK  " if ok else "ÉCHEC", len(req), len(missing), len(badfmt)))
    for s in (missing + badfmt)[:400]:
        print("        %s : %s" % (req[s], s.replace("\n", "\\n")[:110]))
    print("\nRésultat traductions : %s" % ("réussi" if ok else "échoué"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
