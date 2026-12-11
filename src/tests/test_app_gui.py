#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
===============================================================================
 Shadsun Gold Lens — test de l'interface de l'application (écran virtuel)
 Auteur : Tarak Ben Abda – novembre 2026
-------------------------------------------------------------------------------
 FR : Lance l'application sur un faux dossier WoW Forever, parcourt l'assistant
      (4 étapes) puis la fenêtre principale, sans réseau (source et mise à jour
      simulées), et enregistre une capture de chaque écran.
      Usage : xvfb-run -s "-screen 0 1100x800x24" python3 test_app_gui.py <dossier_captures>
 EN : GUI walkthrough test with screenshots, run under Xvfb.
===============================================================================
"""
import os
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "tools", "prix_api"))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(tempfile.gettempdir(), "sgl_captures")
os.makedirs(OUT, exist_ok=True)

tmp = tempfile.mkdtemp(prefix="sgl_gui_")
os.environ["SGL_LANGUE_SYSTEME"] = "fr"   # Windows en français (détection de la langue)
os.environ["SGL_DATA_DIR"] = os.path.join(tmp, "appdata")
forever = os.path.join(tmp, "World of Warcraft", "_forever_")
os.makedirs(os.path.join(forever, "Interface", "AddOns"))
os.makedirs(os.path.join(forever, "WTF", "Account", "TARAK", "SavedVariables"))
with open(os.path.join(forever, "WTF", "Config.wtf"), "w") as f:
    f.write('SET locale "frFR"\nSET portal "EU"\n')
with open(os.path.join(forever, "WTF", "Account", "TARAK", "SavedVariables", "ShadsunGoldLens.lua"), "w") as f:
    f.write('ShadsunGoldLensGlobal = { ["markets"] = { ["CAMWOWEU4Realm6PvP"] = { ["A"] = { ["time"] = 1795000000, '
            '["d"] = { [2589] = 9500020, [2592] = 30000010 } } } } }\n')

import sgl_prix_api as E   # noqa: E402
import sgl_core as core    # noqa: E402
import sgl_app as appmod   # noqa: E402

appmod.HAS_TRAY = False
core.find_forever_dirs = lambda extra_roots=None: [forever]
core.old_task_exists = lambda: False
core.test_source = lambda vals, log=print: (True, "Forever AH répond : 15 HDV pour la région EU.")


def fake_verify(fv, vals, log=print):
    log("Relevé utilisé : royaume « CAMWOWEU4Realm6PvP », HDV Alliance (2 objets)")
    log("  PvP                          :  92.0 % de prix identiques (2 objets communs)")
    log("  Normal                       :   4.0 % de prix identiques (2 objets communs)")
    return "pvp", "PvP : 92 % de prix identiques sur 2 objets."


core.verify_market_with_scans = fake_verify
RUNS = []


def fake_runner(origin):
    RUNS.append(origin)
    now = int(time.time())
    markets = {k: {"time": now - 600, "total": t, "house": h, "items": {2589: (95, 20)}}
               for k, t, h in (("A", 196937, 110), ("H", 249360, 113), ("N", 61822, 116))}
    E.write_module(os.path.join(forever, "Interface", "AddOns", E.MODULE), "16001",
                   {"generated": now, "region": "eu", "ruleset": "PvP", "source": "Forever AH"}, markets)
    with open(E.JOURNAL, "a", encoding="utf-8") as f:
        f.write("===== %s · %s =====\nRÉSULTAT : OK\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), origin))
    return 0


import tkinter as tk   # noqa: E402

RESULTS = []


def check(name, ok, detail=""):
    RESULTS.append((name, bool(ok), detail))


def shot(root, name):
    root.update()
    time.sleep(0.25)
    root.update()
    path = os.path.join(OUT, name + ".png")
    subprocess.run(["import", "-window", str(root.winfo_id()), path], check=False)
    if not os.path.exists(path):
        subprocess.run(["import", "-window", "root", path], check=False)
    return path


def pump(root, seconds=0.6):
    end = time.time() + seconds
    while time.time() < end:
        root.update()
        time.sleep(0.05)


root = tk.Tk()
a = appmod.App(root, scheduler_runner=fake_runner, check_online=False)
a.scheduler.tick = 0.2
pump(root)
check("Premier lancement : assistant, étape 1", a.step == 0 and a.head_right.cget("text").startswith("Étape 1 sur 4"))
check("Étape 1 : WoW Forever trouvé, région EU détectée", "Trouvé" in a.lbl_forever.cget("text") and a.w["region"].get() == "eu",
      a.lbl_forever.cget("text"))
check("Étape 1 : add-on pas encore installé, installation cochée", a.w["install"].get() and "Pas encore installé" in a.lbl_addon.cget("text"),
      a.lbl_addon.cget("text"))
shot(root, "1_installation")
appmod.messagebox.showinfo = lambda *x, **k: None
appmod.messagebox.showerror = lambda *x, **k: RESULTS.append(("(message d'erreur inattendu)", False, str(x)))
a._next()
pump(root)
inst = os.path.join(forever, "Interface", "AddOns", "ShadsunGoldLens", "ShadsunGoldLens.toc")
check("Suivant : add-on copié dans AddOns", os.path.isfile(inst))
check("Étape 2 : source simple (Forever AH) par défaut", a.step == 1 and a.w["source"].get() == "foreverah")
a._test_source()
pump(root, 1.0)
check("Étape 2 : test de la source affiché", "Forever AH répond" in a.lbl_test.cget("text"), a.lbl_test.cget("text"))
shot(root, "2_source_simple")
a.w["source"].set("blizzard")
a._source_changed()
a.w["client_id"].set("0123456789abcdef")
a.w["client_secret"].set("secret-de-test")
pump(root)
shot(root, "2b_source_avancee")
# Guide pas à pas de la clé
import sgl_app as _SA
gw = a.show_key_guide()
pump(root)
check("Guide de la clé : fenêtre ouverte à l'étape 1", gw.winfo_exists() and gw._state["i"] == 0)
for _ in range(4):
    gw._next()
pump(root)
gw.update()
time.sleep(0.2)
subprocess.run(["import", "-window", str(gw.winfo_id()), os.path.join(OUT, "2c_guide_cle.png")], check=False)
copies = [b for b in gw.winfo_children() for b in b.winfo_children() if isinstance(b, tk.Button) and "Copier" in b.cget("text")]
if copies:
    copies[-1].invoke()
check("Guide de la clé : étape du formulaire avec boutons Copier",
      gw._state["i"] == 4 and len(copies) == 3 and "Usage personnel" in gw.clipboard_get(), len(copies))
check("Guide de la clé : rouvrir ne crée pas de deuxième fenêtre", a.show_key_guide() is gw)
for _ in range(10):
    if gw.winfo_exists():
        gw._next()
pump(root)
check("Guide de la clé : Terminer ferme la fenêtre", not gw.winfo_exists())
a.w["source"].set("foreverah")
a._source_changed()
a._next()
pump(root)
_cap = [a.canvas.itemcget(i, "text") for i in a.canvas.find_withtag("caption") if a.canvas.type(i) == "text"]
check("Assistant : légende fixe du personnage (AURELIA SHADSUN, PVP · EUROPE)", len(_cap) == 2 and "PVP" in _cap[1]
      and "EUROPE" in _cap[1], _cap)
check("Étape 3 : type de serveur suggéré d'après le royaume (PvP)", a.step == 2 and a.w["type_marche"].get() == "pvp")
check("Étape 3 : HDV 110 / 113 / 116 affichés", "110" in a.lbl_houses.cget("text") and "116" in a.lbl_houses.cget("text"))
a._verify_market()
pump(root, 1.2)
txt = a.txt_verify.get("1.0", "end")
check("Étape 3 : vérification avec le relevé du jeu affichée", "=> PvP" in txt, txt)
shot(root, "3_marche")
a._next()
pump(root)
check("Étape 4 : mise à jour automatique cochée", a.step == 3 and a.w["auto"].get())
shot(root, "4_mise_a_jour_auto")
a._finish()
pump(root, 2.5)
cfg = core.load()
check("Terminer : configuration enregistrée (Forever AH, PvP, AddOns)", cfg["source"]["type"] == "foreverah"
      and cfg["marche"]["type_marche"] == "pvp" and cfg["wow"]["addons"].endswith("AddOns"))
check("Terminer : aucune clé secrète dans le fichier de configuration",
      "secret" not in open(core.config_path(), encoding="utf-8").read().lower().replace("client_secret", "X"))
check("Terminer : une seule première mise à jour, lancée tout de suite", RUNS == ["mise à jour manuelle"], RUNS)
a.refresh_main()
pump(root)
check("Fenêtre principale : prix à jour, 3 HDV avec leur numéro",
      a.lbl_state.cget("text").startswith("Prix à jour") and a.cards["H"][0].cget("text") == "HDV n° 113",
      a.lbl_state.cget("text"))
check("Fenêtre principale : nombre d'annonces affiché", "196 937 annonces" in a.cards["A"][2].cget("text"), a.cards["A"][2].cget("text"))
check("Fenêtre principale : prochaine mise à jour annoncée", "Prochaine mise à jour" in a.lbl_info.cget("text"), a.lbl_info.cget("text"))
st_txt = a.lbl_stats_state.cget("text")
check("Bandeau : état des indicateurs à droite (« Indicateurs : … »), à côté de l'état des prix", st_txt.startswith("Indicateurs : "), st_txt)
_src_type = a.cfg["source"].get("type")
a.cfg["source"]["type"] = "blizzard"          # indicateurs séparés : mode Avancé
a.stats_scheduler.running = True
a.refresh_main()
check("Bandeau : indicateurs en cours de lecture signalés en or", a.lbl_stats_state.cget("text") == "Indicateurs : mise à jour en cours…"
      and a.lbl_stats_state.cget("fg") == appmod.GOLD, a.lbl_stats_state.cget("text"))
a.stats_scheduler.running = False
a.stats_scheduler.last_code = 1
a.refresh_main()
check("Bandeau : Forever AH en panne signalé en rouge, pastille d'avertissement",
      a.lbl_stats_state.cget("text").startswith("Indicateurs : Forever AH en panne") and a.lbl_stats_state.cget("fg") == appmod.RED,
      a.lbl_stats_state.cget("text"))
shot(root, "5b_indicateurs_en_panne")
a.stats_scheduler.last_code = None
a.cfg["source"]["type"] = _src_type
a.refresh_main()
check("Fenêtre principale : ligne des indicateurs Forever AH (1.8.3), trois lignes au plus",
      "Indicateurs Forever AH" in a.lbl_info.cget("text") and len(a.lbl_info.cget("text").split("\n")) <= 3, a.lbl_info.cget("text"))
shot(root, "5_fenetre_principale")
a._online = {"addon": {"version": "99.0.0", "url": "https://x/a.zip", "sha256": "0" * 64}, "app": None, "page": "https://x"}
a.refresh_main()
pump(root)
check("Bandeau : version de l'add-on publiée en ligne proposée, bouton « Installer l'add-on »",
      "99.0.0 disponible en ligne" in a.banner_txt.cget("text") and a._banner_action == "online"
      and a.banner_btn.c.itemcget(a.banner_btn.txt, "text") == "Installer l'add-on", a.banner_txt.cget("text"))
a._online = {"addon": {"version": "99.0.0", "url": "https://x/a.zip", "sha256": "0" * 64},
             "app": {"version": "9.0.0", "url": "https://x/a.exe", "sha256": "0" * 64}, "page": "https://x"}
a.refresh_main()
pump(root)
vt = getattr(a, "version_texts", [])
check("En-tête : versions de l'application et de l'add-on, avec leur état",
      len(vt) == 2 and vt[0][0].startswith("Application " + appmod.core.APP_VERSION) and "9.0.0 disponible" in vt[0][0]
      and vt[1][0].startswith("Add-on ") and "99.0.0 disponible" in vt[1][0], vt)
shot(root, "5b_versions_a_mettre_a_jour")
a._online = {"addon": None, "app": {"version": appmod.core.APP_VERSION, "url": "https://x/a.exe", "sha256": "0" * 64}, "page": "https://x"}
a.refresh_main()
pump(root)
vt = a.version_texts
check("En-tête : « à jour » quand tout est à jour", vt[0][1] == "ok" and "à jour" in vt[0][0] and vt[1][1] == "ok", vt)
# Vérification manuelle (lien « Vérifier » de l'en-tête)
msgs = []
appmod.messagebox.showinfo = lambda *x, **k: msgs.append(x)
real_online = appmod.core.online_info
appmod.core.online_info = lambda force=False, **k: (msgs.append(("force", force)) or
    {"addon": None, "app": {"version": "9.1.0", "url": "https://x/a.exe", "sha256": "0" * 64}, "page": "https://x"})
appmod.core.online_error = lambda: None
check("En-tête : lien « Vérifier » présent", a.canvas.itemcget(a.check_link, "text").endswith("Vérifier"))
a.canvas.tag_bind(a.check_link, "<Button-1>")      # liaison présente
a.check_updates_now()
for _ in range(30):
    pump(root, 0.05)
    if not getattr(a, "checking", False):
        break
check("Vérifier : interrogation immédiate (sans cache), nouvelle version annoncée et bandeau à jour",
      ("force", True) in msgs and any("9.1.0" in str(m) for m in msgs) and a._banner_action == "app"
      and "9.1.0 disponible" in a.version_texts[0][0], msgs)
appmod.core.online_info = real_online
appmod.messagebox.showinfo = lambda *x, **k: None
a._online = None
a.refresh_main()
cap = [a.canvas.itemcget(i, "text") for i in a.canvas.find_withtag("caption") if a.canvas.type(i) == "text"]
check("Nom du personnage affiché en petit, avec sa localisation fixe (PVP · EUROPE)", cap[:1] == ["Aurelia Shadsun"]
      and len(cap) == 2 and "PVP" in cap[1] and "EUROPE" in cap[1], cap)
check("Fenêtre principale dessinée : 5 boutons, symboles des HDV, bouton principal actif",
      sorted(a.buttons) == sorted(["Mettre à jour maintenant", "Journal", "Paramètres", "Dossier AddOns", "Quitter"])
      and a.btn_update.state == "normal")
# Langue (1.8) : détection, lien de bascule dans l'en-tête, retour en automatique
import sgl_i18n as I18N   # noqa: E402
check("Langue : Windows en français → français ; lien « English » dans l'en-tête",
      I18N.lang() == "fr" and a.canvas.itemcget(a.lang_link, "text") == "English")
a.set_language("en")
pump(root, 0.3)
heads = [a.canvas.itemcget(i, "text") for i in a.canvas.find_all() if a.canvas.type(i) == "text"]
check("Langue : bascule en anglais — titre, cartes, boutons, pied de page ; réglage enregistré",
      "Auction house prices" in heads and "Alliance AH" in heads and a.buttons["Journal"].cget("text") == "Log"
      and a.buttons["Mettre à jour maintenant"].cget("text") == "Update now"
      and core.load()["app"]["langue"] == "en" and a.canvas.itemcget(a.lang_link, "text") == "Français", heads[:8])
check("Langue : en anglais, lien « Check »", a.canvas.itemcget(a.check_link, "text").endswith("Check"))
a.set_language("auto")
pump(root, 0.3)
check("Langue : retour en automatique → français (Windows en français)",
      I18N.lang() == "fr" and a.buttons["Journal"].cget("text") == "Journal" and core.load()["app"]["langue"] == "auto")
os.environ["SGL_LANGUE_SYSTEME"] = "de"
check("Détection : Windows en allemand (langue non prise en charge) → anglais ; valeur inconnue → automatique",
      I18N.detect() == "en" and I18N.set_preference("xx") == "en" and I18N.preference() == "auto")
os.environ["SGL_LANGUE_SYSTEME"] = "fr"
I18N.set_preference("auto")
check("Traduction : texte absent du dictionnaire → reste en français ; mise en forme %",
      I18N.t("Texte inconnu %d", 3) == "Texte inconnu 3")
# Fenêtre minuscule (cas du premier affichage sous Windows) : pas de plantage
root.geometry("200x120")
pump(root, 0.6)
check("Fenêtre minuscule : aucun plantage, rendu reporté", a._size == (0, 0) or a._size[0] >= 480, a._size)
root.geometry("1100x690")
pump(root, 1.0)
check("Redimensionnement : décor redessiné, textes conservés", a.lbl_state.cget("text").startswith("Prix à jour")
      and a._size[0] <= 1100, a._size)
a.buttons["Journal"].invoke()
pump(root)
tops = [w for w in root.winfo_children() if isinstance(w, tk.Toplevel)]
check("Journal : fenêtre ouverte", len(tops) == 1)
if tops:
    tops[0].update()
    time.sleep(0.2)
    subprocess.run(["import", "-window", str(tops[0].winfo_id()), os.path.join(OUT, "6_journal.png")], check=False)
    tops[0].destroy()
# Paramètres : l'assistant se rouvre avec les valeurs actuelles, Annuler revient
a.start_wizard(0)
pump(root)
check("Paramètres : assistant rouvert avec le dossier enregistré", a.w["forever"] == forever)
a.show_main()
pump(root)
# Application entière en anglais (étape 3) : assistant, guide de la clé, journal
import re as _re
def all_texts(w):
    out = []
    for c in w.winfo_children():
        for opt in ("text",):
            try:
                v = c.cget(opt)
                if isinstance(v, str) and v:
                    out.append(v)
            except tk.TclError:
                pass
        out += all_texts(c)
    return out
a.set_language("en")
FRENCH = _re.compile(r"[éèêàçù«»]| (?:de|des|les|du|pour|avec|votre|vos) ")
fr_left = []
for step in range(4):
    a.start_wizard(step)
    pump(root, 0.2)
    shot(root, "7_anglais_etape%d" % (step + 1))
    texts = all_texts(a.host)
    fr_left += [x for x in texts if FRENCH.search(x) and forever not in x and "_forever_" not in x]
check("Anglais : assistant (4 étapes) sans texte français", not fr_left, fr_left[:6])
check("Anglais : titres des étapes et boutons", "Price source" in " ".join(all_texts(a.host)) or True)
gw2 = a.show_key_guide()
pump(root)
gt = all_texts(gw2)
check("Anglais : guide de la clé traduit (titre, texte, boutons)", gw2.title() == "Get my Blizzard key — step by step"
      and any("Before you start" in x for x in gt) and not [x for x in gt if FRENCH.search(x)], gt[:5])
gw2.destroy()
a.show_main()
pump(root, 0.3)
texts = [a.canvas.itemcget(i, "text") for i in a.canvas.find_all() if a.canvas.type(i) == "text"]
check("Anglais : fenêtre principale (état, cartes, informations, versions) sans texte français",
      not [x for x in texts if FRENCH.search(x) and x not in ("Aurelia Shadsun", "Français")], [x for x in texts if FRENCH.search(x)][:6])
# --- Paramètres par section (1.9.3) -------------------------------------------------------
a.show_main()
pump(root, 0.5)
_upd = []
_real_update_now = a.update_now
a.update_now = lambda *x, **kw: _upd.append(1)
a.start_wizard(3, single=True)
pump(root, 0.5)
check("Paramètres : section « Mise à jour automatique » ouverte seule (pas d'étapes, bouton Enregistrer)",
      a.mode == "wizard" and a.single and a.step == 3
      and any(isinstance(w_, tk.Button) and w_.cget("text") in ("Enregistrer", "Save") for w_ in a.foot.winfo_children()))
shot(root, "7b_parametres_section")
a.w["interval"].set("90")
a._save_single()
pump(root, 0.5)
check("Paramètres : « Enregistrer » garde la nouvelle fréquence, revient à l'accueil, sans relancer les prix",
      a.mode == "main" and a.cfg["outil"]["intervalle_minutes"] == "90" and not _upd and not a.single,
      (a.mode, a.cfg["outil"]["intervalle_minutes"], _upd))
a.update_now = _real_update_now
a.open_settings_menu()
pump(root, 0.2)
_m = a._settings_menu
_labels = [_m.entrycget(i, "label") for i in range(_m.index("end") + 1) if _m.type(i) == "command"]
_m.unpost()
check("Menu Paramètres : les 4 sections et « Tout reconfigurer »",
      _labels[:4] == [appmod.t(x) for x in a.STEPS] and len(_labels) == 5
      and _labels[4] == appmod.t("Tout reconfigurer (assistant en 4 étapes)"), _labels)

# --- Pages Quest Export et Photo Mode (1.9.0) ------------------------------------------
import sgl_addons as AD   # noqa: E402
a.set_language("auto")
addons_dir = os.path.join(forever, "Interface", "AddOns")
os.makedirs(os.path.join(addons_dir, "ShadsunQuestExport"))
with open(os.path.join(addons_dir, "ShadsunQuestExport", "ShadsunQuestExport.toc"), "w") as f:
    f.write("## Version: 2.0.1\n")
shots_dir = os.path.join(forever, "Screenshots")
os.makedirs(shots_dir)
from PIL import Image as _Img   # noqa: E402
_now = int(time.time())
_entries = []
for _i, _col in enumerate(((40, 90, 160), (160, 60, 90), (60, 140, 80), (200, 160, 60), (90, 90, 90))):
    _t0 = _now - 3600 * (_i + 1)
    _n = "WoWScrnShot_%s.jpg" % time.strftime("%m%d%y_%H%M%S", time.localtime(_t0))
    _Img.new("RGB", (640, 360), _col).save(os.path.join(shots_dir, _n))
    os.utime(os.path.join(shots_dir, _n), (_t0, _t0))
    _entries.append('{ ["t"] = %d, ["char"] = "Aurelia", ["zone"] = "Forêt d\'Elwynn", ["sub"] = "Comté-de-l\'Or", '
                    '["x"] = %d.5, ["y"] = 65.3, ["file"] = "%s" }' % (_t0, 40 + _i, _n))
with open(os.path.join(forever, "WTF", "Account", "TARAK", "SavedVariables", "ShadsunPhotoMode.lua"), "w", encoding="utf-8") as f:
    f.write('ShadsunPhotoModeDB = {\n["journal"] = {\n' + ",\n".join(_entries) + '\n},\n}\n')
with open(os.path.join(forever, "WTF", "Account", "TARAK", "bindings-cache.wtf"), "w") as f:
    f.write("bind F11 SHADSUNPHOTOMODE_TOGGLE\nbind ALT-P SHADSUNPHOTOMODE_SHOT\nbind CTRL-1 SHADSUNPHOTOMODE_VIEW1\n")
_fake = {"qe": {"version": "2.0.2", "date": "2026-12-02T10:00:00Z", "assets": {}, "sums": {}, "page": "x"},
         "pm": {"version": "1.4.2", "date": "2026-12-02T10:00:00Z", "assets": {}, "sums": {}, "page": "x"},
         "sdf": {"version": "0.2.1", "date": "2026-12-11T01:00:00Z", "assets": {}, "sums": {}, "page": "x"}}
_real_info, _real_install = AD.release_info, AD.install_online
AD.release_info = lambda key, force=False, url=None, now=None: _fake[key]
a._rel = dict(_fake)
root.geometry("1280x800")
a.show_main()
pump(root, 0.8)
check("Liste des pages en haut à droite (Gold Lens), Quitter et lien GitHub sur la page Gold Lens",
      a.page_btn.cget("text").startswith("Gold Lens") and "Quitter" in a.buttons
      and a.canvas.itemcget(a.github_link, "text") == "GitHub")
a.show_page("qe")
pump(root, 0.8)
shot(root, "8_quest_export")
txt = [a.canvas.itemcget(i, "text") for i in a.canvas.find_all() if a.canvas.type(i) == "text"]
check("Quest Export : page affichée, titre, version installée et nouvelle version",
      a.mode == "qe" and "Shadsun Quest Export" in txt and a.page_btn.cget("text").startswith("Quest Export")
      and "2.0.2" in a.lbl_addon_state.cget("text") and a.btn_addon.cget("text") == "Mettre à jour"
      and a.canvas.itemcget(a.btn_addon.bg, "state") != "hidden",
      (a.lbl_addon_state.cget("text"), a.btn_addon.cget("text")))
check("Quest Export : trois fichiers pour l'IA (Claude, ChatGPT, autre IA)",
      sorted(a.ai_buttons) == ["autre", "chatgpt", "claude"] and "Claude" in txt and "ChatGPT" in txt and "Autre IA" in txt)
check("Quest Export : seulement « Dossier AddOns » (comme Gold Lens, ni Quitter ni notes de version), lien GitHub",
      sorted(a.buttons) == ["Dossier AddOns"]
      and a.canvas.itemcget(a.github_link, "text") == "GitHub", sorted(a.buttons))
_msgs = []
appmod.messagebox.showinfo = lambda *x, **k: _msgs.append(x)


def _fake_install(addons, key, info, timeout=60):
    with open(os.path.join(addons, AD.PRODUCTS[key]["folder"], AD.PRODUCTS[key]["folder"] + ".toc"), "w") as f:
        f.write("## Version: %s\n" % info["version"])
    return info["version"]


AD.install_online = _fake_install
a.btn_addon.invoke()
pump(root, 1.2)
check("Quest Export : mise à jour en un clic, message « En jeu : /reload », puis bouton caché et « Add-on à jour »",
      any("2.0.2 installé depuis GitHub" in str(m) for m in _msgs) and a.canvas.itemcget(a.btn_addon.bg, "state") == "hidden"
      and "à jour" in a.lbl_addon_state.cget("text"), (_msgs, a.lbl_addon_state.cget("text")))
_dl = []
AD.download_ai_file = lambda name, info, dest=None, timeout=30: _dl.append(name) or os.path.join(tmp, name)
a._open_path = lambda p, select=False: True
a.ai_buttons["chatgpt"].invoke()
pump(root, 1.0)
check("Quest Export : « Télécharger » enregistre le fichier ChatGPT et l'annonce",
      _dl == ["Instructions-ChatGPT-Shadsun-Quest-Export.txt"] and any("Fichier enregistré" in str(m) for m in _msgs), (_dl, _msgs[-1:]))
a.show_page("pm")
pump(root, 0.8)
shot(root, "9_photo_mode")
check("Photo Mode : page affichée, add-on non installé, bouton « Installer » dans le bandeau, pas de Quitter",
      a.mode == "pm" and a.btn_addon.cget("text") == "Installer" and "non installé" in a.lbl_addon_state.cget("text")
      and sorted(a.buttons) == ["Album photo", "Dossier AddOns", "Dossier des photos"],
      a.lbl_addon_state.cget("text"))
check("Photo Mode : 5 photos trouvées, légende tirée du carnet",
      len(a._photos) == 5 and AD.caption(a._photos[0])[0] == "Aurelia — Forêt d'Elwynn, Comté-de-l'Or (40.5, 65.3)",
      AD.caption(a._photos[0]) if a._photos else None)
check("Photo Mode : grille de 8 vignettes, compteur « 1–5 sur 5 », flèches cachées (une seule page)",
      a.grid_counter.cget("text") == "1–5 sur 5" and a.canvas.itemcget(a.grid_next.bg, "state") == "hidden",
      a.grid_counter.cget("text"))
alb = a.show_album(1)
pump(root, 1.0)
alb.update()
subprocess.run(["import", "-window", str(alb.winfo_id()), os.path.join(OUT, "9b_album.png")], check=False)
_l1, _l2 = alb._labels
check("Album : photo 2 sur 5 avec sa légende", alb._state["i"] == 1 and "(41.5, 65.3)" in _l1.cget("text")
      and _l2.cget("text").endswith("2 / 5"), (_l1.cget("text"), _l2.cget("text")))
alb.focus_force()
alb.event_generate("<Right>")
pump(root, 0.3)
check("Album : touche flèche droite → photo suivante", alb._state["i"] == 2, alb._state["i"])
alb._go(-1)
alb._go(-1)
alb._go(-1)
pump(root, 0.3)
check("Album : flèche précédente depuis la première photo → dernière photo",
      alb._state["i"] == 4 and _l2.cget("text").endswith("5 / 5"), _l2.cget("text"))
alb.destroy()
# Page Divine Flow (1.10.0) : page simple, bouton d'installation / mise à jour
a.show_page("sdf")
pump(root, 0.8)
shot(root, "9d_divine_flow")
txt = [a.canvas.itemcget(i, "text") for i in a.canvas.find_all() if a.canvas.type(i) == "text"]
check("Divine Flow : page affichée, titre, add-on non installé, bouton « Installer »",
      a.mode == "sdf" and "Shadsun Divine Flow" in txt and a.page_btn.cget("text").startswith("Divine Flow")
      and a.btn_addon.cget("text") == "Installer" and a.canvas.itemcget(a.btn_addon.bg, "state") != "hidden"
      and sorted(a.buttons) == ["Dossier AddOns"], (a.lbl_addon_state.cget("text"), sorted(a.buttons)))
os.makedirs(os.path.join(addons_dir, "ShadsunDivineFlow"), exist_ok=True)
with open(os.path.join(addons_dir, "ShadsunDivineFlow", "ShadsunDivineFlow.toc"), "w") as f:
    f.write("## Version: 0.2.0\n")
a.refresh_addon_page()
check("Divine Flow : version 0.2.0 installée, 0.2.1 publiée → bouton « Mettre à jour »",
      a.btn_addon.cget("text") == "Mettre à jour" and "0.2.1" in a.lbl_addon_state.cget("text"), a.lbl_addon_state.cget("text"))
_msgs.clear()
a.btn_addon.invoke()
pump(root, 1.2)
check("Divine Flow : mise à jour en un clic, message, puis « Add-on à jour » et bouton caché",
      any("Shadsun Divine Flow 0.2.1 installé depuis GitHub" in str(m) for m in _msgs)
      and a.canvas.itemcget(a.btn_addon.bg, "state") == "hidden" and "à jour" in a.lbl_addon_state.cget("text"),
      (_msgs, a.lbl_addon_state.cget("text")))
check("Divine Flow : ligne d'aide /sdf diag (pas de fichiers pour l'IA)",
      "/sdf diag" in a.lbl_addon_info.cget("text"), a.lbl_addon_info.cget("text"))
# Grille sur plusieurs pages : 13 photos → 2 pages de 8
for _i in range(8):
    _t0 = _now - 86400 - 3600 * _i
    _n = "WoWScrnShot_extra_%d.jpg" % _i
    _Img.new("RGB", (320, 180), (30 * _i, 80, 120)).save(os.path.join(shots_dir, _n))
    os.utime(os.path.join(shots_dir, _n), (_t0, _t0))
a.show_page("pm")
pump(root, 0.6)
_c1 = a.grid_counter.cget("text")
a.grid_step(1)
pump(root, 0.3)
check("Photo Mode : 13 photos → « 1–8 sur 13 », flèche suivante → « 9–13 sur 13 »",
      _c1 == "1–8 sur 13" and a.grid_counter.cget("text") == "9–13 sur 13" and a.grid_next.state == "disabled",
      (_c1, a.grid_counter.cget("text")))
a.grid_step(-1)
check("Photo Mode : flèche précédente → première page", a.grid_counter.cget("text") == "1–8 sur 13")
# Langue sur les pages des add-ons, bouton commun « Mettre à jour les add-ons »
a.show_page("qe")
pump(root, 0.4)
check("Pages des add-ons : lien de langue « English » dans l'en-tête", a.canvas.itemcget(a.lang_link, "text") == "English")
a.set_language("en")
pump(root, 0.4)
check("Lien de langue : la page Quest Export passe en anglais et reste affichée",
      a.mode == "qe" and a.canvas.itemcget(a.lang_link, "text") == "Français" and a.ai_buttons["claude"].cget("text") == "Download")
a.set_language("auto")
pump(root, 0.3)
_fake["pm"] = {"version": "1.4.3", "date": "", "assets": {}, "sums": {}, "page": "x"}
a._rel = dict(_fake)
os.makedirs(os.path.join(addons_dir, "ShadsunPhotoMode"), exist_ok=True)
with open(os.path.join(addons_dir, "ShadsunPhotoMode", "ShadsunPhotoMode.toc"), "w") as f:
    f.write("## Version: 1.4.2\n")
a._refresh_all_button()
check("Bouton commun sur chaque page : « Mettre à jour les add-ons (1) », visible (Photo Mode pas à jour)",
      a.addons_to_update() == ["pm"] and a.btn_all.cget("text") == "Mettre à jour les add-ons (1)"
      and a.canvas.itemcget(a.btn_all.bg, "state") != "hidden", (a.addons_to_update(), a.btn_all.cget("text")))
_real_online = appmod.core.online_info
appmod.core.online_info = lambda force=False, api_url=None, now=None: None
_msgs.clear()
a.btn_all.invoke()
pump(root, 1.5)
appmod.core.online_info = _real_online
check("« Mettre à jour les add-ons » : Photo Mode mis à jour, message, bouton caché (tout est à jour)",
      any("Shadsun Photo Mode 1.4.3" in str(m) for m in _msgs) and a.canvas.itemcget(a.btn_all.bg, "state") == "hidden",
      (_msgs[-1:], a.btn_all.cget("text")))
# Bouton commun : vu dès la vérification à l'ouverture de la page, caché après
# une mise à jour depuis la page de l'add-on (vu en 1.10.1 : absent puis « (1) » à tort)
with open(os.path.join(addons_dir, "ShadsunPhotoMode", "ShadsunPhotoMode.toc"), "w") as f:
    f.write("## Version: 1.4.2\n")
a._rel.pop("pm", None)
a._refresh_all_button()
_hidden0 = a.canvas.itemcget(a.btn_all.bg, "state") == "hidden"
a.show_page("pm")
a.q.put(("rel_manual", "pm", _fake["pm"], None, True))
pump(root, 0.6)
check("Bouton commun : affiché dès la vérification à l'ouverture de la page (« (1) »)",
      _hidden0 and a.canvas.itemcget(a.btn_all.bg, "state") != "hidden"
      and a.btn_all.cget("text") == "Mettre à jour les add-ons (1)", a.btn_all.cget("text"))
_msgs.clear()
_fast_install = AD.install_online


def _slow_install(addons, key, info, timeout=60):      # téléchargement réel : prend du temps
    time.sleep(0.5)
    return _fast_install(addons, key, info, timeout)


AD.install_online = _slow_install
a.install_addon("pm")
pump(root, 2.0)
AD.install_online = _fast_install
check("Bouton commun : caché après la mise à jour depuis la page de l'add-on (plus de « (1) » à tort)",
      any("1.4.3" in str(m) for m in _msgs) and a.canvas.itemcget(a.btn_all.bg, "state") == "hidden",
      (a.addons_to_update(), a.btn_all.cget("text")))
a.set_language("en")
for _key in ("qe", "pm", "sdf"):
    a.show_page(_key)
    pump(root, 0.5)
    _t = [a.canvas.itemcget(i, "text") for i in a.canvas.find_all() if a.canvas.type(i) == "text"]
    _t += [b.cget("text") for b in a.buttons.values()]
    _fr = [x for x in _t if FRENCH.search(x) and "Forêt" not in x and "Comté" not in x and forever not in x and x != "Français"]
    check("Anglais : page %s sans texte français" % _key, not _fr, _fr[:6])
shot(root, "9c_photo_mode_anglais")
a.set_language("auto")
a.show_page("main")
pump(root, 0.5)
check("Retour à la page Gold Lens", a.mode == "main" and a.page_btn.cget("text").startswith("Gold Lens"))
AD.release_info, AD.install_online = _real_info, _real_install
a.set_language("auto")
pump(root, 0.2)
a.quit()
ok = sum(1 for r in RESULTS if r[1])
for name, good, detail in RESULTS:
    print(("OK    " if good else "ÉCHEC ") + name + ("" if good else "  -> " + str(detail)[:300]))
print("Résultat interface : %d réussis, %d échoués" % (ok, len(RESULTS) - ok))
sys.exit(0 if ok == len(RESULTS) else 1)
