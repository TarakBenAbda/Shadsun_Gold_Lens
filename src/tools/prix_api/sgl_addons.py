# -*- coding: utf-8 -*-
"""
===============================================================================
 Shadsun Gold Lens — autres add-ons Shadsun (sgl_addons.py)
 Auteur : Tarak Ben Abda – décembre 2026
-------------------------------------------------------------------------------
 FR : Pages « Quest Export », « Photo Mode » et « Divine Flow » de l'application :
      - dernière version publiée sur GitHub (fiche sqe-version.json /
        spm-version.json), vérifiée au plus une fois par jour ;
      - installation ou mise à jour en un clic : empreinte SHA-256 contrôlée,
        archive limitée au dossier de l'add-on, version du .toc vérifiée,
        ancien dossier remplacé seulement si tout est bon. Rien n'est exécuté ;
      - Quest Export : fichiers pour les IA (skill Claude, instructions
        ChatGPT, consigne générique) téléchargés depuis la page de version,
        empreinte contrôlée avec SHA256SUMS.txt ;
      - Photo Mode : photos du dossier Screenshots, légendes tirées du carnet
        de l'add-on (SavedVariables), raccourcis lus dans les réglages du jeu ;
      - Divine Flow (1.10.0) : page simple, installation et mise à jour.
 EN : Quest Export, Photo Mode and Divine Flow pages: latest GitHub release,
      one-click verified install, AI files, photo album with captions, key bindings.
===============================================================================
"""
import glob
import hashlib
import io
import json
import os
import re
import shutil
import time
import zipfile

import sgl_core as core
import sgl_prix_api as E
from sgl_i18n import t as _t

PRODUCTS = {
    "qe": {"name": "Shadsun Quest Export", "short": "Quest Export", "repo": "TarakBenAbda/Shadsun_Quest_Export",
           "manifest": "sqe-version.json", "folder": "ShadsunQuestExport"},
    "pm": {"name": "Shadsun Photo Mode", "short": "Photo Mode", "repo": "TarakBenAbda/Shadsun_Photo_Mode",
           "manifest": "spm-version.json", "folder": "ShadsunPhotoMode"},
    "sdf": {"name": "Shadsun Divine Flow", "short": "Divine Flow", "repo": "TarakBenAbda/Shadsun_Divine_Flow",
            "manifest": "sdf-version.json", "folder": "ShadsunDivineFlow"},
}
# Fichiers pour les IA publiés avec Quest Export : (clé, nom du fichier)
AI_FILES = (("claude", "wow-forever-coach.skill"),
            ("chatgpt", "Instructions-ChatGPT-Shadsun-Quest-Export.txt"),
            ("autre", "Consigne-IA-Shadsun-Quest-Export.md"))
PHOTO_EXT = (".jpg", ".jpeg", ".png", ".tga")
# Raccourcis de Photo Mode, dans l'ordre de la fenêtre de l'add-on (libellés traduits à l'affichage)
PM_ACTIONS = (("TOGGLE", "Activer / désactiver le mode photo"), ("SHOT", "Prendre la photo"),
              ("GRID", "Afficher / masquer la grille"), ("P_BALADE", "Profil Balade"),
              ("P_CINEMA", "Profil Cinéma"), ("P_PAYSAGE", "Profil Paysage"),
              ("P_PERSO1", "Profil Personnel 1"), ("P_PERSO2", "Profil Personnel 2"),
              ("VIEW1", "Aller à la vue 1"), ("VIEW2", "Aller à la vue 2"),
              ("VIEW3", "Aller à la vue 3"), ("VIEW4", "Aller à la vue 4"))
_SHA_RE = re.compile(r"^[0-9a-f]{64}$")
_VER_RE = re.compile(r"^\d+(\.\d+){1,3}$")


def api_url(key):
    return "https://api.github.com/repos/%s/releases/latest" % PRODUCTS[key]["repo"]


def page_url(key):
    return "https://github.com/%s/releases/latest" % PRODUCTS[key]["repo"]


def repo_url(key):
    return "https://github.com/%s" % PRODUCTS[key]["repo"]


# -----------------------------------------------------------------------------
# Version installée / installed version
# -----------------------------------------------------------------------------
def addon_dir(addons, key):
    return os.path.join(addons or "", PRODUCTS[key]["folder"])


def installed_version(addons, key):
    folder = PRODUCTS[key]["folder"]
    try:
        with open(os.path.join(addons or "", folder, folder + ".toc"), encoding="utf-8-sig") as f:
            m = re.search(r"^##\s*Version:\s*(\S+)", f.read(), re.M)
            return m.group(1) if m else None
    except OSError:
        return None


# -----------------------------------------------------------------------------
# Dernière version publiée / latest release
# -----------------------------------------------------------------------------
def fetch_release(key, url=None, timeout=15):
    """{"version", "url", "sha256", "file", "assets": {nom: url}, "sums": {nom: sha256}, "page", "tag", "date"}."""
    p = PRODUCTS[key]
    rel = json.loads(core._http_get(url or api_url(key), timeout, "application/vnd.github+json").decode("utf-8"))
    assets = {a.get("name"): a.get("browser_download_url") for a in rel.get("assets") or []}
    if p["manifest"] not in assets:
        raise E.Erreur(_t("Version publiée sans fiche %s.") % p["manifest"])
    man = json.loads(core._http_get(assets[p["manifest"]], timeout).decode("utf-8"))
    a = man.get("addon") or {}
    v, f, h = str(a.get("version", "")), a.get("file", ""), str(a.get("sha256", "")).lower()
    if not (_VER_RE.match(v) and f in assets and _SHA_RE.match(h)):
        raise E.Erreur(_t("Fiche de version invalide (add-on)."))
    sums = {}
    if "SHA256SUMS.txt" in assets:
        try:
            for line in core._http_get(assets["SHA256SUMS.txt"], timeout).decode("utf-8", "replace").splitlines():
                parts = line.split()
                if len(parts) == 2 and _SHA_RE.match(parts[0].lower()):
                    sums[parts[1].lstrip("*")] = parts[0].lower()
        except Exception:   # empreintes facultatives : l'add-on garde sa propre empreinte
            sums = {}
    return {"version": v, "url": assets[f], "sha256": h, "file": f, "assets": assets, "sums": sums,
            "page": rel.get("html_url") or page_url(key), "tag": rel.get("tag_name", ""),
            "date": rel.get("published_at", "")}


def _state_path(key):
    return os.path.join(core.data_dir(), "maj_%s.json" % key)


def _read_state(key):
    try:
        with open(_state_path(key), encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def _write_state(key, st):
    try:
        with open(_state_path(key), "w", encoding="utf-8") as f:
            json.dump(st, f, ensure_ascii=False, indent=1)
    except OSError:
        pass


def cached_release(key):
    return _read_state(key).get("info")


def release_info(key, force=False, url=None, now=None):
    """Dernière version, vérifiée au plus une fois par jour (sauf force) ;
    en cas d'échec, garde la dernière information connue."""
    now = now or time.time()
    st = _read_state(key)
    if not force and st.get("checked") and now - st["checked"] < core.ONLINE_EVERY:
        return st.get("info")
    st["checked"] = now
    try:
        st["info"], st["error"] = fetch_release(key, url), None
    except Exception as ex:   # réseau, GitHub indisponible, fiche invalide
        st["error"] = str(ex)
    _write_state(key, st)
    return st.get("info")


def release_error(key):
    return _read_state(key).get("error")


def status(addons, key, info):
    """(texte, état) : état ok | maj | absent | dim. Texte traduit."""
    cur = installed_version(addons, key)
    new = (info or {}).get("version")
    if cur and new and core.is_newer(new, cur):
        return _t("Add-on %s installé · %s disponible") % (cur, new), "maj"
    if cur and new:
        return _t("Add-on %s · à jour") % cur, "ok"
    if cur:
        return _t("Add-on %s installé") % cur, "dim"
    if new:
        return _t("Add-on non installé · %s disponible") % new, "absent"
    return _t("Add-on non installé"), "absent"


def banner(addons, key, info):
    """Message du bandeau d'état : ce qu'il y a à faire. (texte, état)."""
    cur = installed_version(addons, key)
    new = (info or {}).get("version")
    if cur and new and core.is_newer(new, cur):
        return _t("Nouvelle version %s disponible.") % new, "maj"
    if cur and new:
        return _t("Add-on à jour (version %s).") % cur, "ok"
    if cur:
        return _t("Add-on %s installé.") % cur, "dim"
    if new:
        return _t("Add-on non installé (version %s disponible).") % new, "absent"
    return _t("Add-on non installé."), "absent"


def action_label(addons, key, info):
    """Libellé du bouton du bandeau : Installer ou Mettre à jour (bouton caché si l'add-on est à jour)."""
    return _t("Installer") if not installed_version(addons, key) else _t("Mettre à jour")


# -----------------------------------------------------------------------------
# Installation depuis GitHub / install from GitHub
# -----------------------------------------------------------------------------
def _safe_extract(blob, dest, folder):
    with zipfile.ZipFile(io.BytesIO(blob)) as z:
        total = 0
        for info in z.infolist():
            name = info.filename.replace("\\", "/")
            parts = [p for p in name.split("/") if p]
            if not parts or parts[0] != folder or ".." in parts or name.startswith("/") or ":" in name:
                raise E.Erreur(_t("Archive refusée : chemin inattendu « %s ».") % info.filename)
            total += info.file_size
            if total > core.ONLINE_MAX_BYTES:
                raise E.Erreur(_t("Archive refusée : contenu trop gros."))
        z.extractall(dest)
    return os.path.join(dest, folder)


def _replace_folder(src, dst):
    """Remplace dst par src (copie à côté, puis échange) : l'ancien dossier reste
    en place si la copie échoue."""
    tmp, old = dst + ".nouveau", dst + ".ancien"
    for p in (tmp, old):
        shutil.rmtree(p, ignore_errors=True)
    shutil.copytree(src, tmp)
    if os.path.isdir(dst):
        os.rename(dst, old)
    os.rename(tmp, dst)
    shutil.rmtree(old, ignore_errors=True)


def install_online(addons, key, info, timeout=60):
    """Télécharge l'add-on publié, contrôle l'empreinte et la version, puis l'installe.
    Retourne la version installée. En cas de problème, l'add-on en place n'est pas touché."""
    if not info:
        raise E.Erreur(_t("Aucune version en ligne connue."))
    if not addons or not os.path.isdir(addons):
        raise E.Erreur(_t("Dossier AddOns introuvable : %s") % (addons or "?"))
    folder = PRODUCTS[key]["folder"]
    blob = core._http_get(info["url"], timeout)
    if hashlib.sha256(blob).hexdigest() != info["sha256"]:
        raise E.Erreur(_t("Fichier téléchargé altéré (empreinte différente) : installation annulée."))
    tmp = os.path.join(core.data_dir(), "telechargement_%s" % key)
    shutil.rmtree(tmp, ignore_errors=True)
    os.makedirs(tmp, exist_ok=True)
    try:
        src = _safe_extract(blob, tmp, folder)
        with open(os.path.join(src, folder + ".toc"), encoding="utf-8-sig") as f:
            m = re.search(r"^##\s*Version:\s*(\S+)", f.read(), re.M)
        v = m.group(1) if m else None
        if v != info["version"]:
            raise E.Erreur(_t("Version de l'archive (%s) différente de celle annoncée (%s).") % (v, info["version"]))
        _replace_folder(src, addon_dir(addons, key))
        return installed_version(addons, key)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


# -----------------------------------------------------------------------------
# Fichiers pour les IA (Quest Export) / AI files
# -----------------------------------------------------------------------------
def downloads_dir():
    """Dossier Téléchargements de l'utilisateur (SGL_TELECHARGEMENTS pour les tests)."""
    d = os.environ.get("SGL_TELECHARGEMENTS")
    if not d and core.IS_WIN:
        try:   # emplacement réel, même déplacé (OneDrive, autre disque)
            import winreg
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER,
                                r"Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders") as k:
                v, _ = winreg.QueryValueEx(k, "{374DE290-123F-4565-9164-39C4925E467B}")
                d = os.path.expandvars(v)
        except OSError:
            d = None
    d = d or os.path.join(os.path.expanduser("~"), "Downloads")
    os.makedirs(d, exist_ok=True)
    return d


def download_ai_file(name, info, dest=None, timeout=30):
    """Télécharge un fichier IA de la dernière version de Quest Export.
    L'empreinte est contrôlée avec SHA256SUMS.txt quand il est publié. Retourne le chemin."""
    url = ((info or {}).get("assets") or {}).get(name)
    if not url:
        raise E.Erreur(_t("Fichier absent de la dernière version : %s") % name)
    blob = core._http_get(url, timeout)
    want = ((info or {}).get("sums") or {}).get(name)
    if want and hashlib.sha256(blob).hexdigest() != want:
        raise E.Erreur(_t("Fichier téléchargé altéré (empreinte différente) : %s") % name)
    dest = dest or downloads_dir()
    path = os.path.join(dest, name)
    tmp = path + ".tmp"
    with open(tmp, "wb") as f:
        f.write(blob)
    os.replace(tmp, path)
    return path


# -----------------------------------------------------------------------------
# Lecture des SavedVariables (sous-ensemble de Lua) / SavedVariables reader
# -----------------------------------------------------------------------------
_TOKEN = re.compile(r'''\s*(?:(--\[\[.*?\]\])|(--[^\n]*)|("(?:\\.|[^"\\])*")|(\[\[.*?\]\])|
                        (-?\d+\.?\d*(?:[eE][-+]?\d+)?)|([A-Za-z_]\w*)|(\[|\]|\{|\}|=|,|;))''', re.S | re.X)
_ESC = {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"', "'": "'"}


def _tokens(text):
    pos, n = 0, len(text)
    while pos < n:
        m = _TOKEN.match(text, pos)
        if not m:
            if text[pos:].strip() == "":
                return
            raise ValueError("Lua: bad token at %d" % pos)
        pos = m.end()
        if m.group(1) or m.group(2):
            continue
        if m.group(3):
            s = m.group(3)[1:-1]
            yield ("str", re.sub(r"\\(\d{1,3}|.)", lambda e: chr(int(e.group(1))) if e.group(1).isdigit()
                                 else _ESC.get(e.group(1), e.group(1)), s))
        elif m.group(4):
            yield ("str", m.group(4)[2:-2])
        elif m.group(5):
            v = m.group(5)
            yield ("num", float(v) if any(c in v for c in ".eE") else int(v))
        elif m.group(6):
            yield ("name", m.group(6))
        else:
            yield ("sym", m.group(7))


def _value(tk, i):
    kind, v = tk[i]
    if kind in ("str", "num"):
        return v, i + 1
    if kind == "name":
        return {"true": True, "false": False, "nil": None}.get(v, v), i + 1
    if v != "{":
        raise ValueError("Lua: value expected")
    i += 1
    out, arr = {}, 1
    while tk[i] != ("sym", "}"):
        if tk[i] == ("sym", "["):
            k, i = _value(tk, i + 1)
            i += 2                      # ] =
            out[k], i = _value(tk, i)
        elif tk[i][0] == "name" and tk[i + 1] == ("sym", "="):
            k = tk[i][1]
            out[k], i = _value(tk, i + 2)
        else:
            out[arr], i = _value(tk, i)
            arr += 1
        if tk[i] in (("sym", ","), ("sym", ";")):
            i += 1
    return out, i + 1


def read_saved_variable(path, name):
    """Valeur Python de la variable `name` d'un fichier SavedVariables (ou None)."""
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            text = f.read()
    except OSError:
        return None
    m = re.search(r"^%s\s*=\s*" % re.escape(name), text, re.M)
    if not m:
        return None
    try:
        tk = list(_tokens(text[m.end():]))
        return _value(tk, 0)[0]
    except (ValueError, IndexError):
        return None


# -----------------------------------------------------------------------------
# Photo Mode : photos, carnet, raccourcis / photos, journal, key bindings
# -----------------------------------------------------------------------------
def forever_dir(addons):
    """Dossier _forever_ à partir de ...\\Interface\\AddOns."""
    p = os.path.normpath(addons or "")
    if os.path.basename(p).lower() == "addons":
        p = os.path.dirname(p)
        if os.path.basename(p).lower() == "interface":
            return os.path.dirname(p)
    return None


def screenshots_dir(addons):
    f = forever_dir(addons)
    return os.path.join(f, "Screenshots") if f else None


def read_journal(addons):
    """Carnet de photos de tous les comptes (entrées les plus récentes d'abord)."""
    f = forever_dir(addons)
    if not f:
        return []
    out = []
    for sv in glob.glob(os.path.join(f, "WTF", "Account", "*", "SavedVariables", "ShadsunPhotoMode.lua")):
        db = read_saved_variable(sv, "ShadsunPhotoModeDB")
        j = (db or {}).get("journal") if isinstance(db, dict) else None
        if isinstance(j, dict):
            out += [e for _, e in sorted(j.items(), key=lambda kv: kv[0] if isinstance(kv[0], int) else 0)
                    if isinstance(e, dict)]
    out.sort(key=lambda e: e.get("t") or 0, reverse=True)
    return out


def list_photos(addons, limit=None):
    """Photos du dossier Screenshots, les plus récentes d'abord, avec l'entrée
    du carnet correspondante (même nom de fichier, ou prise à 5 s près)."""
    d = screenshots_dir(addons)
    if not d or not os.path.isdir(d):
        return []
    files = []
    for name in os.listdir(d):
        if name.lower().endswith(PHOTO_EXT):
            p = os.path.join(d, name)
            try:
                files.append((os.path.getmtime(p), p))
            except OSError:
                pass
    files.sort(reverse=True)
    if limit:
        files = files[:limit]
    journal = read_journal(addons)
    by_name = {str(e.get("file", "")).lower(): e for e in journal if e.get("file")}
    used = set()
    photos = []
    for mt, p in files:
        e = by_name.get(os.path.basename(p).lower())
        if e is None:
            near = [x for x in journal if id(x) not in used and isinstance(x.get("t"), (int, float))
                    and abs(x["t"] - mt) <= 5]
            e = min(near, key=lambda x: abs(x["t"] - mt)) if near else None
        if e is not None:
            used.add(id(e))
        photos.append({"path": p, "time": mt, "entry": e})
    return photos


def caption(photo):
    """« Aurelia — Forêt d'Elwynn, Comté-de-l'Or (42.1, 65.3) » et « 30/11 18:22 »."""
    e = photo.get("entry") or {}
    when = time.strftime("%d/%m/%Y %H:%M", time.localtime(e.get("t") or photo.get("time") or 0))
    zone, sub = e.get("zone"), e.get("sub")
    place = ", ".join(x for x in (zone, sub if sub != zone else None) if x)
    if isinstance(e.get("x"), (int, float)) and isinstance(e.get("y"), (int, float)):
        place = (place + " " if place else "") + "(%.1f, %.1f)" % (e["x"], e["y"])
    who = e.get("char") or ""
    line1 = " — ".join(x for x in (who, place) if x) or os.path.basename(photo.get("path", ""))
    return line1, when


def read_bindings(addons):
    """Touches des raccourcis Photo Mode : {action: [touches]} (réglages du jeu,
    compte puis personnages ; première valeur trouvée par action)."""
    f = forever_dir(addons)
    out = {}
    if not f:
        return out
    files = glob.glob(os.path.join(f, "WTF", "Account", "*", "bindings-cache.wtf"))
    files += glob.glob(os.path.join(f, "WTF", "Account", "*", "*", "*", "bindings-cache.wtf"))
    for p in files:
        try:
            with open(p, encoding="utf-8", errors="replace") as fh:
                for line in fh:
                    parts = line.split()
                    if len(parts) >= 3 and parts[0].lower() == "bind" and parts[2].startswith("SHADSUNPHOTOMODE_"):
                        act = parts[2][len("SHADSUNPHOTOMODE_"):]
                        keys = out.setdefault(act, [])
                        if parts[1] not in keys and len(keys) < 2:
                            keys.append(parts[1])
        except OSError:
            pass
    return out


_NUMPAD = {"DIVIDE": "/", "MULTIPLY": "*", "MINUS": "-", "PLUS": "+", "DECIMAL": "."}
_KEY_NAMES = {"BUTTON3": "Clic milieu", "BUTTON4": "Souris 4", "BUTTON5": "Souris 5", "SPACE": "Espace",
              "ESCAPE": "Échap", "PRINTSCREEN": "Impr. écran", "MOUSEWHEELUP": "Molette haut",
              "MOUSEWHEELDOWN": "Molette bas", "NUMPAD0": "Pavé 0"}
_MODS = {"ALT": "Alt", "CTRL": "Ctrl", "SHIFT": "Maj"}


def key_text(key):
    """« ALT-Z » → « Alt+Z », « BUTTON4 » → « Souris 4 » (traduit)."""
    parts = key.split("-")
    if len(parts) > 1 and parts[-1] == "":          # touche « - »
        parts = parts[:-2] + ["-"]
    mods = [_t(_MODS.get(p, p)) for p in parts[:-1]]
    last = parts[-1]
    name = _KEY_NAMES.get(last)
    if name is None and last.startswith("NUMPAD"):
        name = _t("Pavé %s") % _NUMPAD.get(last[6:], last[6:])
    return "+".join(mods + [_t(name) if name else last])
