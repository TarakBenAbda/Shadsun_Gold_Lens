#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
===============================================================================
 Shadsun Gold Lens — contrôle des traductions de l'application
 Auteur : Tarak Ben Abda – novembre 2026
-------------------------------------------------------------------------------
 FR : Relève les textes français affichés par l'application (sgl_app.py,
      sgl_core.py, sgl_prix_api.py) et vérifie :
        1. que chacun a sa traduction anglaise dans sgl_i18n.EN, avec les
           mêmes paramètres %s / %d ;
        2. que, dans les fonctions, chacun passe par t() / _t() (sinon il
           resterait en français à l'écran).
      Les chaînes techniques (code Lua généré, PowerShell, en-têtes HTTP,
      marqueurs du journal) sont exclues.
      Usage : python3 check_traductions_app.py [--liste]
 EN : Checks that every displayed app string has an English translation and
      goes through t() / _t().
===============================================================================
"""
import ast
import io
import os
import re
import sys
import tokenize

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(HERE, "..", "tools", "prix_api")
sys.path.insert(0, APP)
FILES = ("sgl_app.py", "sgl_core.py", "sgl_prix_api.py", "sgl_addons.py")
FMT = re.compile(r"%[-\d.]*[dsfxXr%]")
# Constantes de module traduites là où elles sont affichées / module constants translated where shown
TRANSLATED_AT_USE = {"RÉSULTAT : OK", "RÉSULTAT : ERREUR"}   # marqueurs reconnus dans les deux langues

ACC = re.compile(r"[éèêàâçùûôîïœ«»ÉÀÈ]")
SKIP_CALLS = {"startswith", "endswith", "split", "rsplit", "replace", "strip", "lstrip", "rstrip", "find", "rfind", "index",
              "compile", "match", "search", "sub", "fullmatch", "findall", "get", "setdefault", "open", "join_path", "getenv",
              "environ", "exists", "isfile", "isdir", "makedirs", "execute", "executescript", "Request", "urlopen", "quote",
              "encode", "decode", "strftime", "strptime", "add_argument_group", "set_preference", "itemcget", "tag_bind",
              "bind", "after", "Popen", "run", "check_output", "call", "geometry", "title_raw", "load", "icon", "has_section"}
FILE_SKIP_FUNCS = {}

def groups(src):
    toks = list(tokenize.generate_tokens(io.StringIO(src).readline))
    out = []
    i = 0
    paren = []          # pile des noms d'appels / call names
    depth_def = []      # indentation des def
    func_stack = []
    indent = 0
    sig = [t for t in toks]
    k = 0
    while k < len(toks):
        t = toks[k]
        if t.type == tokenize.OP and t.string in "([{":
            # nom de l'appel : jeton NAME juste avant
            j = k - 1
            name = toks[j].string if j >= 0 and toks[j].type == tokenize.NAME and t.string == "(" else ""
            paren.append(name)
        elif t.type == tokenize.OP and t.string in ")]}":
            if paren: paren.pop()
        if t.type == tokenize.STRING:
            j = k
            grp = [t]
            while True:
                n = j + 1
                while n < len(toks) and toks[n].type in (tokenize.NL, tokenize.COMMENT):
                    n += 1
                if n < len(toks) and toks[n].type == tokenize.STRING:
                    grp.append(toks[n]); j = n
                else:
                    break
            # contexte
            p = k - 1
            while p >= 0 and toks[p].type in (tokenize.NL, tokenize.COMMENT, tokenize.NEWLINE, tokenize.INDENT, tokenize.DEDENT):
                p -= 1
            nx = j + 1
            while nx < len(toks) and toks[nx].type in (tokenize.NL, tokenize.COMMENT):
                nx += 1
            sub = False
            if p >= 1 and toks[p].type == tokenize.OP and toks[p].string == "[":
                q = p - 1
                sub = toks[q].type == tokenize.NAME and toks[q].string not in ("in", "return", "and", "or", "not", "else", "if") \
                    or (toks[q].type == tokenize.OP and toks[q].string in (")", "]")) or toks[q].type == tokenize.STRING
            out.append(dict(subscript=sub, toks=grp, prev=toks[p] if p >= 0 else None, next=toks[nx] if nx < len(toks) else None,
                            call=paren[-1] if paren else "", calls=list(paren), line=t.start[0]))
            k = j + 1
            continue
        k += 1
    return out

def value(g):
    try:
        return "".join(eval(x.string) for x in g["toks"])
    except Exception:
        return None

def displayed(g):
    s = value(g)
    if s is None or not isinstance(s, str): return False
    raw = g["toks"][0].string
    if raw[:1] in "rbfRBF" or raw.startswith(("'''", '"""')): return False
    pv = g["prev"]
    if pv is not None and (pv.type in (tokenize.NEWLINE, tokenize.INDENT, tokenize.DEDENT) or (pv.type == tokenize.OP and pv.string == ":" and g["next"] is not None and g["next"].type == tokenize.NEWLINE)):
        return False                                     # docstring
    if pv is not None and pv.type == tokenize.OP and pv.string in ("==", "!="): return False
    if pv is not None and pv.type == tokenize.OP and pv.string == "[" and g.get("subscript"): return False
    if pv is not None and pv.type == tokenize.NAME and pv.string in ("in", "not", "is", "import", "from"): return False
    nx = g["next"]
    if nx is not None and nx.type == tokenize.OP and nx.string in ("==", "!=", "]", ":") and not (nx.string == ":" and g["call"] == "lambda"):
        if nx.string == ":" and g["call"] in ("{",) : return False
        if nx.string in ("==", "!=", "]"): return False
        if nx.string == ":": return False
    if nx is not None and nx.type == tokenize.NAME and nx.string in ("in", "not"): return False
    if g["call"] in SKIP_CALLS: return False
    if not re.search(r"[A-Za-zÀ-ÿ]{2}", s): return False
    if re.fullmatch(r"[\w.\-/:%{}<>#=]*", s) and not ACC.search(s): return False
    if re.search(r"https?://|\\\\|^-|INSERT |SELECT |CREATE |ShadsunGoldLens\w*\s*=|^\s*--|\[\"|Content-|application/|User-Agent", s): return False
    if not (" " in s or ACC.search(s)): return False
    return True


EXCL_VAL = {"Mettre à jour maintenant", "Journal", "Paramètres", "Dossier AddOns", "Quitter",
            "Installer l'add-on", "Notes de version", "Dossier de l'add-on", "Page GitHub", "Album photo",
            "Dossier des photos", "Gold Lens", "Quest Export", "Photo Mode", "Shadsun Quest Export",
            "Shadsun Photo Mode", "Divine Flow", "Shadsun Divine Flow", "Shadsun", "Morgana Shadsun", "Shadsun Gold Lens %s", "Shadsun Gold Lens : %s", "Lua: bad token at %d", "Lua: value expected", "\u25c0  Précédente", "Suivante  \u25b6", "Ouvrir le fichier",
            "Segoe UI", "Palatino Linotype", "Monotype Corsiva", "Aurelia Shadsun", "PvP · Europe", "Shadsun Gold Lens",
            "Shadsun Gold Lens - prix HDV", "Forever AH ", "Basic ", "Bearer ", "PID ne %d", "Tarak Ben Abda",
            "mise à jour", "mise à jour horaire", "mise à jour manuelle", "boucle horaire", "tâche planifiée",
            "indicateurs Forever AH", "indicateurs (manuel)", "indicateurs ", "RÉSULTAT : PARTIEL"}
EXCL_PAT = re.compile(r"## Interface|statsSource|local function S|do local d|do local s|ShadsunGoldLensExternal|^S\(|^local [svd] =|^\s*<|\$ErrorActionPreference|\$t=|ShadsunGoldLens/%s|\"%s\" boucle|^RESULT: |^; Shadsun|WScript")


def scan(fn):
    src = open(os.path.join(APP, fn), encoding="utf-8").read()
    tree = ast.parse(src)
    ranges = [(n.lineno, n.end_lineno) for n in ast.walk(tree) if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef))]
    req, unwrapped = {}, []
    for g in groups(src):
        if not displayed(g):
            continue
        v = value(g)
        if v in EXCL_VAL or EXCL_PAT.search(v):
            continue
        req.setdefault(v, "%s:%d" % (fn, g["line"]))
        infunc = any(a < g["line"] <= b for a, b in ranges)
        if infunc and not any(c in ("t", "_t") for c in g["calls"]) and v not in TRANSLATED_AT_USE:
            unwrapped.append(("%s:%d" % (fn, g["line"]), v))
    return req, unwrapped


def main():
    import sgl_i18n
    req, unw = {}, []
    for fn in FILES:
        r, u = scan(fn)
        for k, v in r.items():
            req.setdefault(k, v)
        unw += u
    missing = sorted(s for s in req if s not in sgl_i18n.EN)
    badfmt = sorted(s for s in req if s in sgl_i18n.EN and sorted(FMT.findall(s)) != sorted(FMT.findall(sgl_i18n.EN[s])))
    if "--liste" in sys.argv:
        for s in missing:
            print("%s\t%s" % (req[s], s.replace("\n", "\\n")))
        for w, s in unw:
            print("NON TRADUIT\t%s\t%s" % (w, s.replace("\n", "\\n")[:120]))
        return 0
    ok = not missing and not badfmt and not unw
    print("  %s  Traductions de l'application : %d textes, %d sans anglais, %d paramètres différents, %d sans t()"
          % ("OK  " if ok else "ÉCHEC", len(req), len(missing), len(badfmt), len(unw)))
    for s in (missing + badfmt)[:30]:
        print("        %s : %s" % (req[s], s.replace("\n", "\\n")[:110]))
    for w, s in unw[:30]:
        print("        sans t() %s : %s" % (w, s.replace("\n", "\\n")[:100]))
    print("\nRésultat traductions application : %s" % ("réussi" if ok else "échoué"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
