# -*- coding: utf-8 -*-
"""
Shadsun Gold Lens — sgl_i18n.py
Auteur : Tarak Ben Abda – novembre 2026

FR : Langue de l'application. Le français est la langue de référence : chaque
     texte est écrit en français dans le code et passe par t(). En anglais, t()
     renvoie la traduction de EN ; un texte absent reste en français (jamais
     d'erreur ni de trou). Détection : langue d'affichage de Windows ; français
     → français, toute autre langue → anglais. Réglage [app] langue = auto | fr | en.
EN : Application language. French is the source language: every string is
     written in French in the code and goes through t(). In English, t() returns
     the EN translation; a missing entry stays in French (never an error).
     Detection: Windows display language; French → French, anything else →
     English. Setting [app] langue = auto | fr | en.
"""
import locale
import os
import sys

LANGS = ("fr", "en")
PREFS = ("auto", "fr", "en")
# Nom de chaque choix, toujours dans sa propre langue (menu « Langue / Language »)
PREF_LABELS = {"auto": "Automatique / Automatic", "fr": "Français", "en": "English"}

_pref = "auto"
_lang = None


def detect():
    """Langue du système : "fr" si l'affichage de Windows est en français, sinon "en".
    System language: "fr" when the Windows display language is French, else "en"."""
    forced = os.environ.get("SGL_LANGUE_SYSTEME", "").strip().lower()   # tests
    if forced:
        return "fr" if forced.startswith("fr") else "en"
    if sys.platform == "win32":
        try:
            import ctypes
            lid = ctypes.windll.kernel32.GetUserDefaultUILanguage()
            return "fr" if (lid & 0x3FF) == 0x0C else "en"          # LANG_FRENCH = 0x0C
        except Exception:
            pass
    for var in ("LC_ALL", "LC_MESSAGES", "LANG"):
        v = os.environ.get(var, "")
        if v:
            return "fr" if v.lower().startswith("fr") else "en"
    try:
        loc = locale.getlocale()[0] or ""
    except (ValueError, TypeError):
        loc = ""
    return "fr" if loc.lower().startswith("fr") else "en"


def set_preference(pref):
    """Applique le réglage (auto, fr, en ; valeur inconnue → auto). Renvoie la langue retenue."""
    global _pref, _lang
    pref = (pref or "auto").strip().lower()
    _pref = pref if pref in PREFS else "auto"
    _lang = _pref if _pref in LANGS else detect()
    return _lang


def preference():
    return _pref


def lang():
    global _lang
    if _lang is None:
        _lang = detect()
    return _lang


def t(text, *args):
    """Texte dans la langue courante, mis en forme avec % si des arguments sont donnés.
    String in the current language, %-formatted when arguments are given."""
    out = EN.get(text, text) if lang() == "en" else text
    return out % args if args else out


def missing(texts):
    """Textes sans traduction anglaise (contrôle des tests) / strings with no English entry."""
    return [s for s in texts if s not in EN]


# -----------------------------------------------------------------------------
# Traductions anglaises / English translations
# Lexique commun avec l'add-on : HDV → AH, PNJ → vendor, neutre → neutral.
# -----------------------------------------------------------------------------
EN = {
    # Fenêtre principale / main window
    "Prix des hôtels des ventes": "Auction house prices",
    "HDV Alliance": "Alliance AH",
    "HDV Horde": "Horde AH",
    "HDV neutre": "Neutral AH",
    "Mettre à jour maintenant": "Update now",
    "Journal": "Log",
    "Paramètres": "Settings",
    "Dossier AddOns": "AddOns folder",
    "Quitter": "Quit",
    "Installer l'add-on": "Install the add-on",
    "Mettre à jour": "Update",
    "Télécharger": "Download",
    "Vérification…": "Checking…",
    "↻ Vérifier": "↻ Check",
    "En jeu : /reload (ou le bouton Recharger de l'onglet Marchés) charge les nouveaux prix.":
        "In game: /reload (or the Reload button in the Markets tab) loads the new prices.",
    # Langue / language
    "Langue": "Language",
    # Menu de l'icône / tray menu
    "Ouvrir": "Open",
    "Vérifier les nouvelles versions": "Check for new versions",
}
