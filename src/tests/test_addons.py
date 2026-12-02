#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
===============================================================================
 Shadsun Gold Lens — tests des pages Quest Export et Photo Mode (sgl_addons)
 Auteur : Tarak Ben Abda – décembre 2026
-------------------------------------------------------------------------------
 FR : Dernière version publiée (faux GitHub local), installation contrôlée
      (empreinte, chemins de l'archive, version du .toc), fichiers pour les
      IA, lecture des SavedVariables, photos et légendes, raccourcis.
      Usage : python3 test_addons.py
 EN : Offline tests for sgl_addons (fake local GitHub server).
===============================================================================
"""
import hashlib
import io
import json
import os
import sys
import tempfile
import threading
import time
import zipfile
from http.server import BaseHTTPRequestHandler, HTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "tools", "prix_api"))
tmp = tempfile.mkdtemp(prefix="sgl_addons_")
os.environ["SGL_DATA_DIR"] = os.path.join(tmp, "appdata")
os.environ["SGL_TELECHARGEMENTS"] = os.path.join(tmp, "Telechargements")
os.environ["SGL_LANGUE_SYSTEME"] = "fr"

import sgl_addons as AD   # noqa: E402
import sgl_prix_api as E  # noqa: E402

RESULTS = []


def check(name, ok, detail=""):
    RESULTS.append((name, bool(ok), detail))
    print(("OK    " if ok else "ÉCHEC ") + name + ("" if ok else "  — %s" % (detail,)))


def raises(fn):
    try:
        fn()
    except Exception as ex:   # noqa: BLE001 - on veut le message
        return str(ex)
    return None


def make_zip(folder, version, extra=None):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        z.writestr(folder + "/" + folder + ".toc", "## Interface: 16001\n## Version: %s\n" % version)
        z.writestr(folder + "/Main.lua", "-- test\n")
        for name, data in (extra or {}).items():
            z.writestr(name, data)
    return buf.getvalue()


# --- Faux GitHub : page de version, fiche, archive, empreintes, fichier IA ------
FILES = {}
HITS = {"api": 0}


def publish(version, zblob=None, manifest_sha=None, ai=b"skill de test"):
    zname = "Shadsun_Quest_Export_v%s_WoW_Forever.zip" % version
    zblob = zblob if zblob is not None else make_zip("ShadsunQuestExport", version)
    FILES.clear()
    FILES[zname] = zblob
    FILES["wow-forever-coach.skill"] = ai
    FILES["sqe-version.json"] = json.dumps({"addon": {"name": "ShadsunQuestExport", "version": version, "file": zname,
                                                      "sha256": manifest_sha or hashlib.sha256(zblob).hexdigest()}}).encode()
    FILES["SHA256SUMS.txt"] = ("%s  wow-forever-coach.skill\n%s  %s\n" % (
        hashlib.sha256(b"skill de test").hexdigest(), hashlib.sha256(zblob).hexdigest(), zname)).encode()


class FakeGitHub(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_GET(self):
        base = "http://127.0.0.1:%d" % self.server.server_address[1]
        if self.path.endswith("/releases/latest"):
            HITS["api"] += 1
            body = json.dumps({"tag_name": "v-test", "html_url": base + "/page", "published_at": "2026-12-02T10:00:00Z",
                               "assets": [{"name": n, "browser_download_url": base + "/dl/" + n} for n in FILES]}).encode()
        elif self.path.startswith("/dl/") and self.path[4:] in FILES:
            body = FILES[self.path[4:]]
        else:
            self.send_response(404)
            self.end_headers()
            return
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


gh = HTTPServer(("127.0.0.1", 0), FakeGitHub)
threading.Thread(target=gh.serve_forever, daemon=True).start()
API = "http://127.0.0.1:%d/repos/x/y/releases/latest" % gh.server_address[1]

forever = os.path.join(tmp, "World of Warcraft", "_forever_")
addons = os.path.join(forever, "Interface", "AddOns")
os.makedirs(addons)

print("=" * 70)
print(" Shadsun Gold Lens — pages Quest Export et Photo Mode (tests hors ligne)")
print("=" * 70)

# --- Version installée, dernière version publiée -------------------------------
check("Add-on absent : aucune version", AD.installed_version(addons, "qe") is None)
publish("2.0.2")
info = AD.fetch_release("qe", API)
check("Fiche de version lue (version, archive, empreinte, date)",
      info["version"] == "2.0.2" and info["file"].endswith(".zip") and len(info["sha256"]) == 64
      and info["date"].startswith("2026-12-02"), info)
check("Empreintes SHA256SUMS.txt lues", info["sums"].get("wow-forever-coach.skill") == hashlib.sha256(b"skill de test").hexdigest())
check("Absent + version publiée : bouton « Installer l'add-on »",
      AD.action_label(addons, "qe", info) == "Installer"
      and AD.status(addons, "qe", info)[1] == "absent", AD.status(addons, "qe", info))
HITS["api"] = 0
AD.release_info("qe", url=API, force=True)
AD.release_info("qe", url=API)
check("Vérification en ligne : une fois par jour au plus (cache)", HITS["api"] == 1, HITS)
check("Version en cache relue sans réseau", (AD.cached_release("qe") or {}).get("version") == "2.0.2")

# --- Installation ---------------------------------------------------------------
v = AD.install_online(addons, "qe", info)
check("Installation depuis GitHub : dossier ShadsunQuestExport, version 2.0.2",
      v == "2.0.2" and os.path.isfile(os.path.join(addons, "ShadsunQuestExport", "Main.lua")), v)
check("À jour : bandeau « Add-on à jour » (le bouton est alors caché par l'application)",
      AD.status(addons, "qe", info)[1] == "ok" and AD.banner(addons, "qe", info) == ("Add-on à jour (version 2.0.2).", "ok"))
publish("2.0.3")
info3 = AD.fetch_release("qe", API)
check("Nouvelle version : « Mettre à jour l'add-on » et bandeau d'invitation",
      AD.action_label(addons, "qe", info3) == "Mettre à jour"
      and AD.banner(addons, "qe", info3) == ("Nouvelle version 2.0.3 disponible.", "maj"))
publish("2.0.3", manifest_sha="0" * 64)
err = raises(lambda: AD.install_online(addons, "qe", AD.fetch_release("qe", API)))
check("Archive altérée (empreinte) : refusée, ancien add-on intact",
      err and "empreinte" in err and AD.installed_version(addons, "qe") == "2.0.2", err)
publish("2.0.3", zblob=make_zip("ShadsunQuestExport", "2.0.3", {"../evil.txt": "x"}))
err = raises(lambda: AD.install_online(addons, "qe", AD.fetch_release("qe", API)))
check("Archive avec un chemin hors du dossier : refusée", err and "chemin inattendu" in err, err)
publish("2.0.3", zblob=make_zip("ShadsunPhotoMode", "2.0.3"))
err = raises(lambda: AD.install_online(addons, "qe", AD.fetch_release("qe", API)))
check("Archive d'un autre add-on : refusée", err and "chemin inattendu" in err, err)
publish("2.0.3", zblob=make_zip("ShadsunQuestExport", "2.0.1"))
err = raises(lambda: AD.install_online(addons, "qe", AD.fetch_release("qe", API)))
check("Version du .toc différente de la fiche : refusée", err and "différente" in err and
      AD.installed_version(addons, "qe") == "2.0.2", err)
err = raises(lambda: AD.install_online(os.path.join(tmp, "nulle-part"), "qe", info3))
check("Dossier AddOns introuvable : message clair", err and "AddOns introuvable" in err, err)
check("Aucun dossier temporaire laissé dans AddOns",
      not any(n.endswith((".nouveau", ".ancien")) for n in os.listdir(addons)), os.listdir(addons))

# --- Fichiers pour les IA ----------------------------------------------------------
publish("2.0.3")
info3 = AD.fetch_release("qe", API)
p = AD.download_ai_file("wow-forever-coach.skill", info3)
check("Fichier IA téléchargé dans Téléchargements, empreinte vérifiée",
      os.path.dirname(p) == os.environ["SGL_TELECHARGEMENTS"] and open(p, "rb").read() == b"skill de test", p)
publish("2.0.3", ai=b"contenu modifie")
err = raises(lambda: AD.download_ai_file("wow-forever-coach.skill", AD.fetch_release("qe", API)))
check("Fichier IA altéré : refusé", err and "altéré" in err, err)
err = raises(lambda: AD.download_ai_file("absent.md", info3))
check("Fichier IA absent de la version : message clair", err and "absent" in err, err)

# --- SavedVariables -----------------------------------------------------------------
sv = os.path.join(tmp, "sv.lua")
with open(sv, "w", encoding="utf-8") as f:
    f.write('-- commentaire\nShadsunPhotoModeDB = {\n["lang"] = "auto",\n["altz"] = false,\n["n"] = -12.5,\n'
            '["journal"] = {\n{ ["t"] = 100, ["zone"] = "L\\"Aube \\195\\169", }, -- [1]\n{ ["t"] = 50, }, -- [2]\n},\n'
            '["camera"] = { ["views"] = {}, },\n}\nAutreVariable = { 1, 2 }\n')
db = AD.read_saved_variable(sv, "ShadsunPhotoModeDB")
check("SavedVariables : chaînes, booléens, nombres, tableaux imbriqués",
      db and db["lang"] == "auto" and db["altz"] is False and db["n"] == -12.5 and db["journal"][2]["t"] == 50
      and db["camera"]["views"] == {}, db)
check("SavedVariables : variable suivante lue séparément", AD.read_saved_variable(sv, "AutreVariable") == {1: 1, 2: 2})
check("SavedVariables : variable absente → None", AD.read_saved_variable(sv, "Rien") is None)

# --- Photos, carnet, légendes ---------------------------------------------------------
check("Dossier _forever_ retrouvé depuis AddOns", AD.forever_dir(addons) == forever)
check("Aucun dossier Screenshots : liste vide", AD.list_photos(addons) == [])
shots = os.path.join(forever, "Screenshots")
os.makedirs(shots)
now = int(time.time())
names = []
for i in range(3):
    t0 = now - 3600 * (i + 1)
    n = "WoWScrnShot_%s.jpg" % time.strftime("%m%d%y_%H%M%S", time.localtime(t0))
    with open(os.path.join(shots, n), "wb") as f:
        f.write(b"\xff\xd8\xff")
    os.utime(os.path.join(shots, n), (t0 + (2 if i == 1 else 0),) * 2)
    names.append((n, t0))
with open(os.path.join(shots, "notes.txt"), "w") as f:
    f.write("pas une photo")
acc = os.path.join(forever, "WTF", "Account", "TARAK", "SavedVariables")
os.makedirs(acc)
with open(os.path.join(acc, "ShadsunPhotoMode.lua"), "w", encoding="utf-8") as f:
    f.write('ShadsunPhotoModeDB = { ["journal"] = {\n'
            '{ ["t"] = %d, ["char"] = "Aurelia", ["zone"] = "Forêt d\'Elwynn", ["sub"] = "Comté-de-l\'Or", ["x"] = 42.1, ["y"] = 65.3, ["file"] = "%s" },\n'
            '{ ["t"] = %d, ["char"] = "Morgana", ["zone"] = "Hurlevent", ["sub"] = "Hurlevent", ["file"] = "WoWScrnShot_autre.jpg" },\n'
            '}, }\n' % (names[0][1], names[0][0], names[1][1]))
ph = AD.list_photos(addons)
check("Photos : 3 fichiers image, les plus récents d'abord", len(ph) == 3 and ph[0]["path"].endswith(names[0][0]), [x["path"] for x in ph])
check("Légende par nom de fichier : personnage, zone, sous-zone, coordonnées",
      AD.caption(ph[0])[0] == "Aurelia — Forêt d'Elwynn, Comté-de-l'Or (42.1, 65.3)", AD.caption(ph[0]))
check("Légende retrouvée par l'heure (fichier renommé par le jeu, 2 s d'écart), sous-zone identique non répétée",
      AD.caption(ph[1])[0] == "Morgana — Hurlevent", AD.caption(ph[1]))
check("Photo hors carnet : nom du fichier et date", AD.caption(ph[2])[0] == names[2][0] and AD.caption(ph[2])[1], AD.caption(ph[2]))
check("Limite du nombre de photos lues", len(AD.list_photos(addons, limit=2)) == 2)

# --- Raccourcis -------------------------------------------------------------------------
with open(os.path.join(forever, "WTF", "Account", "TARAK", "bindings-cache.wtf"), "w") as f:
    f.write("bind F11 SHADSUNPHOTOMODE_TOGGLE\nbind ALT-CTRL-P SHADSUNPHOTOMODE_SHOT\nbind BUTTON4 SHADSUNPHOTOMODE_GRID\n"
            "bind W MOVEFORWARD\n")
b = AD.read_bindings(addons)
check("Raccourcis Photo Mode lus dans les réglages du jeu", b == {"TOGGLE": ["F11"], "SHOT": ["ALT-CTRL-P"], "GRID": ["BUTTON4"]}, b)
check("Pavé numérique : « Pavé / » et « Pavé * » (pas DIVIDE ni MULTIPLY)",
      AD.key_text("NUMPADDIVIDE") == "Pavé /" and AD.key_text("NUMPADMULTIPLY") == "Pavé *")
check("Noms des touches : Alt+Ctrl+P, Souris 4, Maj+-",
      AD.key_text("ALT-CTRL-P") == "Alt+Ctrl+P" and AD.key_text("BUTTON4") == "Souris 4"
      and AD.key_text("SHIFT--") == "Maj+-", (AD.key_text("ALT-CTRL-P"), AD.key_text("SHIFT--")))

gh.shutdown()
bad = [r for r in RESULTS if not r[1]]
print("\nRésultat pages des add-ons : %d réussis, %d échoués" % (len(RESULTS) - len(bad), len(bad)))
sys.exit(1 if bad else 0)
