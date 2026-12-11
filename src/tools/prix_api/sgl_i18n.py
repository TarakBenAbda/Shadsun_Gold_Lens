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


def group(n):
    """Milliers : « 12 345 » (français), « 12,345 » (anglais) / thousands separator."""
    s = "{:,}".format(int(n))
    return s if lang() == "en" else s.replace(",", " ")


def date(ts, with_time=True):
    """Date courte : « 26/11 18:22 » (français), « 26 Nov 18:22 » (anglais) / short date."""
    import time as _time
    lt = _time.localtime(ts)
    if lang() == "en":
        return _time.strftime("%d ", lt) + ("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split()[lt.tm_mon - 1]) \
            + (_time.strftime(" %H:%M", lt) if with_time else "")
    return _time.strftime("%d/%m %H:%M" if with_time else "%d/%m", lt)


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

# Étape 3 : application, assistant, guide de la clé, journal des mises à jour
# Step 3: app, setup wizard, key guide, update log
EN.update({
    '\n\nUtilisez le bouton du bandeau, sous les informations.': '\n\nUse the button in the banner, below the information.',
    '\n(Ancien journal de la v0.10 : derniere_maj.log, modifié le %s.)': '\n(Old v0.10 log: derniere_maj.log, modified %s.)',
    '\nAttention : rangs différents selon la faction (%s). Vérifiez avec « verifier ».': '\nWarning: ranks differ by faction (%s). Check with "verifier".',
    '\nAucun résultat de la tâche après 3 minutes. État vu par Windows :': '\nNo result from the task after 3 minutes. State seen by Windows:',
    '\nComparaison avec votre scan %s :': '\nComparison with your %s scan:',
    "\nCorrigez l'erreur ci-dessus (souvent : clé, connexion), puis relancez ce fichier.": '\nFix the error above (often: key, connection), then run this file again.',
    '\nDétail de la dernière :': '\nDetails of the last one:',
    '\nEnregistré dans %s. Étape suivante : python sgl_prix_api.py maj': '\nSaved in %s. Next step: python sgl_prix_api.py maj',
    "\nEnvoyez cet écran : il indique pourquoi Windows n'a pas lancé la mise à jour.": '\nSend this screen: it shows why Windows did not start the update.',
    '\nERREUR : %s': '\nERROR: %s',
    "\nLa tâche s'est lancée mais la mise à jour a échoué (elle sera retentée dans une heure) :": '\nThe task started but the update failed (it will be retried in an hour):',
    '\nOK : la mise à jour horaire fonctionne (mise à jour du %s).': '\nOK: the hourly update works (update of %s).',
    '\nPremière mise à jour lancée par le Planificateur, vérification (3 minutes au plus) ': '\nFirst update started by the Scheduler, checking (3 minutes at most) ',
    '\nRÉSULTAT : ERREUR — délai global dépassé (%d min), mise à jour abandonnée': '\nRESULT: ERROR — overall time limit exceeded (%d min), update abandoned',
    '  %-28s : %5.1f %% de prix identiques (%d objets communs)': '  %-28s: %5.1f%% identical prices (%d common items)',
    '  %d annonces, %d objets, données du %s (%d s)': '  %d listings, %d items, data from %s (%d s)',
    '  %d objets avec ventes par jour et valeur habituelle': '  %d items with sales per day and market value',
    '  (Forever AH : %d lignes reçues sur %d annoncées)': '  (Forever AH: %d rows received out of %d announced)',
    '  (historique local non enregistré : %s)': '  (local history not saved: %s)',
    '  (indicateurs Forever AH indisponibles : %s)': '  (Forever AH indicators unavailable: %s)',
    "  (indicateurs Forever AH indisponibles pour l'HDV %d : %s)": '  (Forever AH indicators unavailable for AH %d: %s)',
    "  HDV %d : indicateurs de la dernière lecture réussie repris (%s, %s)": '  AH %d: indicators reused from the last successful read (%s, %s)',
    "  (indicateurs Forever AH indisponibles pour l'HDV %d : site injoignable)": '  (Forever AH indicators unavailable for AH %d: site unreachable)',
    'il y a %d h': '%d h ago',
    # 1.8.3 : indicateurs Forever AH séparés des prix
    'indicateurs Forever AH': 'indicators Forever AH',
    'Indicateurs : désactivés': 'Indicators: disabled',
    'Prix : mise à jour en cours…': 'Prices: updating…',
    'Prix : échec, voir le journal.': 'Prices: failed, see the log.',
    'Indicateurs : avec les prix': 'Indicators: with the prices',
    'Indicateurs : mise à jour en cours…': 'Indicators: updating…',
    'Indicateurs : Forever AH en panne, données %s': 'Indicators: Forever AH down, data %s',
    'Indicateurs : Forever AH en panne': 'Indicators: Forever AH down',
    'Indicateurs : pas encore lus': 'Indicators: not read yet',
    'Indicateurs : anciens (%s)': 'Indicators: old (%s)',
    'Indicateurs : à jour (%s)': 'Indicators: up to date (%s)',
    'indicateurs (manuel)': 'indicators (manual)',
    'Indicateurs Forever AH : %s': 'Forever AH indicators: %s',
    'Indicateurs Forever AH : désactivés.': 'Forever AH indicators: disabled.',
    'Indicateurs Forever AH : lus avec les prix.': 'Forever AH indicators: read with the prices.',
    'Indicateurs désactivés (indicateurs = 0).': 'Indicators disabled (indicateurs = 0).',
    'Indicateurs écrits : %s': 'Indicators written: %s',
    "Journal vide pour l'instant.": 'Log empty for now.',
    'Prix : dernière mise à jour réussie %s': 'Prices: last successful update %s',
    ' · Prochaine mise à jour : vers %s': ' · Next update: around %s',
    ' · automatique désactivé (Paramètres, étape 4)': ' · automatic updates off (Settings, step 4)',
    'RÉSULTAT : PARTIEL — un HDV garde sa dernière lecture, nouvel essai bientôt': 'RESULT: PARTIAL — an AH keeps its last read, retrying soon',
    'Source Forever AH : indicateurs lus avec les prix, rien à faire.': 'Forever AH source: indicators read with the prices, nothing to do.',
    'lecture en cours…': 'reading…',
    'lus %s': 'read %s',
    'pas encore lus': 'not read yet',
    ' · dernier essai en échec': ' · last attempt failed',
    ' · prochaine lecture vers %s': ' · next read around %s',
    '  aucun indicateur reçu : fichier des indicateurs inchangé (anciennes données conservées)': '  no indicators received: indicators file unchanged (old data kept)',
    '  aucune nouvelle lecture : fichier des indicateurs inchangé (anciennes données conservées)': '  no new read: indicators file unchanged (old data kept)',
    '  HDV sans nouvelle lecture : %s ; nouvel essai bientôt.': '  AH without a new read: %s; retrying soon.',
    'il y a %d j': '%d d ago',
    '  => %s = HDV %d (%.0f %% de prix identiques)': '  => %s = AH %d (%.0f%% identical prices)',
    '  => aucun HDV ne correspond nettement (scan trop ancien ou trop petit ?)': '  => no AH clearly matches (scan too old or too small?)',
    '  aucun indicateur reçu': '  no indicators received',
    '  Dernier résultat   : %s': '  Last result      : %s',
    '  Dernière exécution : %s': '  Last run         : %s',
    '  Dernière réussie : %s · prochaine vers %s · toutes les %s min': '  Last success: %s · next around %s · every %s min',
    "  Elle redémarre à la prochaine ouverture de session ou dans l'heure ; sinon relancez 5_Activer…": '  It restarts at the next logon or within the hour; otherwise run 5_Activer… again',
    '  Exécutions manquées (PC éteint ou en veille) : %s': '  Missed runs (PC off or asleep): %s',
    '  HDV %4d  prix %-5s : %5.1f %% identiques sur %d objets communs': '  AH %4d  price %-5s: %5.1f%% identical over %d common items',
    '  modifié le %s (il y a %d min)': '  modified %s (%d min ago)',
    '  nouvelle tentative %d/%d (%s)…': '  retry %d/%d (%s)…',
    '  Prochaine          : %s': '  Next             : %s',
    '  Programme lancé    : %s %s': '  Program started  : %s %s',
    ' (%d en vente)': ' (%d listed)',
    ' / Language': ' / Language',
    ' : prix des HDV de WoW Forever': ': WoW Forever auction house prices',
    ' Auteur : ': ' Author: ',
    ' Shadsun Gold Lens — prix des HDV v': ' Shadsun Gold Lens — AH prices v',
    ' · assistant en 4 étapes': ' · 4-step setup',
    '%d pa': '%d s',
    '%d pc': '%d c',
    '%d po': '%d g',
    '%s (%d objets)': '%s (%d items)',
    '%s (code 0x%X)': '%s (code 0x%X)',
    '%s : %.0f %% de prix identiques sur %d objets.': '%s: %.0f%% identical prices over %d items.',
    '%s déduit par position : HDV %d (à confirmer avec « verifier »).': '%s deduced by position: AH %d (confirm with "verifier").',
    '%s · %s annonces': '%s · %s listings',
    '(Icône indisponible : module pystray absent. Fermer la fenêtre la réduit dans la barre des tâches.)': '(Icon unavailable: pystray module missing. Closing the window minimizes it to the taskbar.)',
    '1. Ouvrir le portail développeur': '1. Open the developer portal',
    '2. Accepter les conditions': '2. Accept the terms',
    '3. Créer un client': '3. Create a client',
    '4. Remplir le formulaire': '4. Fill in the form',
    '5. Enregistrer': '5. Save',
    '6. Copier les deux valeurs': '6. Copy both values',
    '7. Tester': '7. Test',
    '= attendu': '= expected',
    '] attendu': '] expected',
    'Actualiser': 'Refresh',
    'Add-on %s': 'Add-on %s',
    'Add-on %s installé depuis GitHub. En jeu : /reload.': 'Add-on %s installed from GitHub. In game: /reload.',
    'Add-on %s installé. En jeu : /reload.': 'Add-on %s installed. In game: /reload.',
    'Add-on %s · %s disponible': 'Add-on %s · %s available',
    'Add-on %s · à jour': 'Add-on %s · up to date',
    'Add-on : version %s disponible (installée : %s).': 'Add-on: version %s available (installed: %s).',
    'Add-on : version %s disponible (installée : aucune).': 'Add-on: version %s available (installed: none).',
    'Add-on : version %s disponible en ligne (installée : %s).': 'Add-on: version %s available online (installed: %s).',
    "Add-on installé (version %s).\nS'il était ouvert, relancez le jeu ou tapez /reload.": 'Add-on installed (version %s).\nIf the game was open, restart it or type /reload.',
    "Add-on introuvable dans l'application (dossier « addon » manquant).": 'Add-on not found in the app ("addon" folder missing).',
    'Add-on non installé': 'Add-on not installed',
    'Adresse refusée (HTTPS obligatoire) : %s': 'Address refused (HTTPS required): %s',
    "Allez dans « API Access » (si vous n'y êtes pas déjà), puis cliquez le bouton « Create Client ».\n\nUn formulaire s'ouvre. Les étapes suivantes vous disent quoi mettre dans chaque case.": 'Go to "API Access" (if you are not there already), then click the "Create Client" button.\n\nA form opens. The next steps tell you what to put in each field.',
    'Amériques': 'Americas',
    'Ancienne tâche planifiée supprimée.': 'Old scheduled task removed.',
    'Annuler': 'Cancel',
    'API Blizzard': 'Blizzard API',
    'API Blizzard (votre clé)': 'Blizzard API (your key)',
    'Application %s': 'App %s',
    'Application %s · %s disponible': 'App %s · %s available',
    'Application %s · à jour': 'App %s · up to date',
    'Application mise à jour : version %s.': 'App updated: version %s.',
    'Archive refusée : chemin inattendu « %s ».': 'Archive refused: unexpected path "%s".',
    'Archive refusée : contenu trop gros.': 'Archive refused: content too large.',
    'arrêtée (délai de 15 minutes dépassé ou arrêt manuel)': 'stopped (15-minute limit exceeded or stopped manually)',
    "Aucun HDV configuré : choisissez votre type de serveur dans l'application (ou lancez « python sgl_prix_api.py identifier »).": 'No AH configured: choose your realm type in the app (or run "python sgl_prix_api.py identifier").',
    "Aucun HDV configuré : lancez d'abord 2_Identifier_mes_HDV.": 'No AH configured: run 2_Identifier_mes_HDV first.',
    'Aucun prix : « Mettre à jour maintenant ».': 'No prices: "Update now".',
    "Aucun relevé de l'HDV trouvé dans le jeu : choisissez votre type de serveur (vous pourrez vérifier plus tard).": 'No AH snapshot found in the game: choose your realm type (you can check later).',
    "Aucun relevé de l'HDV trouvé. En jeu : ouvrez l'HDV, « Lire les annonces », puis /reload (ou déconnectez-vous) et recommencez.": 'No AH snapshot found. In game: open the AH, "Read listings", then /reload (or log out) and try again.',
    'Aucun scan dans vos SavedVariables : lisez les annonces en jeu (HDV de faction et/ou neutre), déconnectez-vous (sauvegarde), puis relancez.': 'No scan in your SavedVariables: read the listings in game (faction and/or neutral AH), log out (to save), then run again.',
    'Aucun type de serveur ne correspond nettement (relevé trop ancien ou trop petit ?).': 'No realm type clearly matches (snapshot too old or too small?).',
    'aucune': 'none',
    'Aucune tâche « %s » à supprimer (déjà désactivée).': 'No task "%s" to remove (already disabled).',
    "Aucune version de l'application en ligne connue.": 'No known online version of the app.',
    'Aucune version en ligne connue.': 'No known online version.',
    'Autre (HDV 112 / 115 / 118)': 'Other (AH 112 / 115 / 118)',
    'Avancé : ma clé Blizzard': 'Advanced: my Blizzard key',
    'Avant de commencer': 'Before you start',
    'boucle horaire': 'hourly loop',
    'caractère inattendu %r': 'unexpected character %r',
    'chaîne non terminée': 'unterminated string',
    "Choisissez le type de serveur de votre personnage (affiché à l'écran de choix du royaume). Les trois HDV de ce type (Alliance, Horde, neutre) seront suivis, quelle que soit votre faction.": "Choose your character's realm type (shown on the realm selection screen). The three AHs of that type (Alliance, Horde, neutral) will be tracked, whatever your faction.",
    'Choisissez votre type de serveur.': 'Choose your realm type.',
    'Client ID': 'Client ID',
    'Client Name : un nom au choix (copiez celui-ci si vous voulez).\n\nRedirect URLs : laissez vide. Si le formulaire refuse, mettez https://localhost\n\nService URL : laissez vide ou cochez « I do not have a service URL ».\n\nIntended Use : copiez la phrase ci-dessous.': 'Client Name: any name (copy this one if you like).\n\nRedirect URLs: leave empty. If the form refuses, enter https://localhost\n\nService URL: leave empty or tick "I do not have a service URL".\n\nIntended Use: copy the sentence below.',
    'Client Secret': 'Client Secret',
    'client_id et client_secret manquants dans sgl_prix_api.ini (voir GUIDE-API.md, étape 2).': 'client_id and client_secret missing in sgl_prix_api.ini (see GUIDE-API.md, step 2).',
    "Cliquez « Ouvrir la page ». Le site develop.battle.net s'ouvre dans votre navigateur.\n\nEn haut à droite, cliquez « Log In » et connectez-vous avec votre compte Battle.net.": 'Click "Open the page". The develop.battle.net site opens in your browser.\n\nAt the top right, click "Log In" and sign in with your Battle.net account.',
    "Cliquez « Save » en bas du formulaire.\n\nLa page de votre client s'affiche, avec deux valeurs : « Client ID » et « Client Secret ».": 'Click "Save" at the bottom of the form.\n\nYour client\'s page shows up, with two values: "Client ID" and "Client Secret".',
    'Clé acceptée : %d HDV visibles.': 'Key accepted: %d AHs visible.',
    "Clé acceptée : jeton d'accès obtenu.": 'Key accepted: access token obtained.',
    'Clé refusée (401) : vérifiez client_id et client_secret.': 'Key refused (401): check client_id and client_secret.',
    'Comment obtenir ma clé ? (pas à pas)': 'How do I get my key? (step by step)',
    "Compare votre dernier relevé fait en jeu (bouton « Lire les annonces » à l'HDV, puis /reload) aux HDV de chaque type de serveur. Environ 10 secondes.": 'Compares your last in-game snapshot ("Read listings" button at the AH, then /reload) with the AHs of each realm type. About 10 seconds.',
    'Configurés : ': 'Configured: ',
    'connexion impossible : %s': 'cannot connect: %s',
    'connexion interrompue : %s': 'connection interrupted: %s',
    'Copier https://localhost': 'Copy https://localhost',
    'Copier la phrase « Intended Use »': 'Copy the "Intended Use" sentence',
    'Copier le nom': 'Copy the name',
    "Copiez le « Client ID » et collez-le dans la case Client ID de l'application.\n\nCopiez ensuite le « Client Secret » et collez-le dans la case Client Secret.\n\nLe secret n'est parfois montré qu'une seule fois. Si vous ne le voyez plus, cliquez « Generate new secret » (ou équivalent) sur la page du client et utilisez le nouveau.": 'Copy the "Client ID" and paste it into the app\'s Client ID field.\n\nThen copy the "Client Secret" and paste it into the Client Secret field.\n\nThe secret is sometimes shown only once. If you can\'t see it anymore, click "Generate new secret" (or similar) on the client page and use the new one.',
    'Copié : « %s » — collez-le (Ctrl+V) dans le formulaire.': 'Copied: "%s" — paste it (Ctrl+V) into the form.',
    'Corée': 'Korea',
    "D'où viennent les prix des trois HDV (Alliance, Horde, neutre), mis à jour toutes les heures.": 'Where the prices of the three AHs (Alliance, Horde, neutral) come from, updated every hour.',
    'Dernière mise à jour en échec : voir le journal.': 'Last update failed: see the log.',
    'Dernière mise à jour réussie : %s': 'Last successful update: %s',
    "Directement depuis l'API Blizzard, avec votre propre compte développeur (gratuit, 5 minutes). Ne dépend d'aucun site tiers.": 'Straight from the Blizzard API, with your own developer account (free, 5 minutes). Does not depend on any third-party site.',
    'Données de %s': 'Data from %s',
    'Dossier AddOns introuvable : « %s » (paramètre « addons » de la section [wow]).': 'AddOns folder not found: "%s" ("addons" setting in the [wow] section).',
    'dossier AddOns non configuré': 'AddOns folder not configured',
    'Dossier de World of Warcraft (ou _forever_)': 'World of Warcraft folder (or _forever_)',
    'Dossier de WoW Forever': 'WoW Forever folder',
    'dossier du module à écrire (par défaut : <addons>/ShadsunGoldLens_Prix)': 'module folder to write (default: <addons>/ShadsunGoldLens_Prix)',
    'Dossier « _forever_ » introuvable ici. Indiquez le dossier « World of Warcraft » (celui qui contient « _forever_ »).': '"_forever_" folder not found here. Choose the "World of Warcraft" folder (the one containing "_forever_").',
    'Démarrage avec Windows non réglé : %s': 'Start with Windows not set: %s',
    'Démarrer avec Windows (en arrière-plan)': 'Start with Windows (in the background)',
    'DÉSACTIVÉE': 'DISABLED',
    'Détectée dans la configuration du jeu.': "Detected in the game's configuration.",
    'Elle tourne en arrière-plan, sans fenêtre : une mise à jour par heure tant que votre session est ouverte,': 'It runs in the background, without a window: one update per hour while your session is open,',
    'en attente': 'waiting',
    'en cours (normal : la mise à jour horaire tourne en arrière-plan)': 'running (normal: the hourly update runs in the background)',
    "en cours d'exécution (normal pour la mise à jour horaire)": 'running (normal for the hourly update)',
    "En jeu : /reload (ou le bouton Recharger de l'onglet Marchés) pour charger les nouveaux prix.": 'In game: /reload (or the Reload button in the Markets tab) to load the new prices.',
    'En jeu : /reload (ou reconnectez-vous). Vérifiez le module « Shadsun Gold Lens - Prix » dans la liste des add-ons.': 'In game: /reload (or log in again). Check the "Shadsun Gold Lens - Prix" module in the add-on list.',
    'erreur HTTP %d': 'HTTP error %d',
    'Erreur HTTP %d pour %s': 'HTTP error %d for %s',
    'Europe': 'Europe',
    'Fermer': 'Close',
    "Fermez ce guide et cliquez « Tester la source » dans l'application. Un message vert confirme que la clé fonctionne ; cliquez alors « Suivant ».\n\nImportant : le Client Secret est comme un mot de passe. Ne le donnez à personne, ne l'envoyez par aucun message, ne le collez nulle part ailleurs. L'application le range dans le Gestionnaire d'identification de Windows.": 'Close this guide and click "Test the source" in the app. A green message confirms the key works; then click "Next".\n\nImportant: the Client Secret is like a password. Never give it to anyone, never send it in any message, never paste it anywhere else. The app stores it in the Windows Credential Manager.',
    'Fiche de version invalide (add-on).': 'Invalid version file (add-on).',
    'Fichier de configuration introuvable : %s\nCopiez sgl_prix_api.exemple.ini en sgl_prix_api.ini et remplissez-le (voir GUIDE-API.md).': 'Configuration file not found: %s\nCopy sgl_prix_api.exemple.ini to sgl_prix_api.ini and fill it in (see GUIDE-API.md).',
    'Fichier des prix : %s': 'Price file: %s',
    'Fichier des prix introuvable : %s': 'Price file not found: %s',
    'Fichier SavedVariables introuvable : %s\n(paramètre « savedvariables » de la section [wow])': 'SavedVariables file not found: %s\n("savedvariables" setting in the [wow] section)',
    'Fichier trop gros : %s': 'File too large: %s',
    'Fichier téléchargé altéré (empreinte différente) : installation annulée.': 'Downloaded file altered (different checksum): installation cancelled.',
    'Fichier téléchargé altéré (empreinte différente) : mise à jour annulée.': 'Downloaded file altered (different checksum): update cancelled.',
    'Forever AH': 'Forever AH',
    'Forever AH (sans compte)': 'Forever AH (no account)',
    'Forever AH joignable : %d HDV pour la région %s.': 'Forever AH reachable: %d AHs for region %s.',
    'Forever AH ne liste aucun HDV pour cette région.': 'Forever AH lists no AH for this region.',
    'Forever AH ne liste aucun HDV pour la région %s.': 'Forever AH lists no AH for region %s.',
    'Forever AH répond : %d HDV pour la région %s.': 'Forever AH responds: %d AHs for region %s.',
    'HDV %d absent de Forever AH pour la région %s.': 'AH %d missing from Forever AH for region %s.',
    'HDV n° %s': 'AH #%s',
    'HDV suivis : Alliance %d · Horde %d · neutre %d': 'Tracked AHs: Alliance %d · Horde %d · neutral %d',
    'Historique local : %d relevés ajoutés (%s)': 'Local history: %d records added (%s)',
    'Hôtels des ventes (%s, %s) :': 'Auction houses (%s, %s):',
    "Icône près de l'horloge : fermer la fenêtre ne quitte pas l'application": 'Icon near the clock: closing the window does not quit the app',
    "ID d'objet (commande verifier)": 'Item ID (verifier command)',
    "Identification impossible. Utilisez « verifier <ID d'objet> » et renseignez les HDV à la main.": 'Identification failed. Use "verifier <item ID>" and enter the AHs by hand.',
    "Il vous faut seulement votre compte Battle.net habituel (celui du jeu). C'est gratuit et ça prend environ 5 minutes.\n\nGardez cette fenêtre ouverte à côté du navigateur : à chaque étape, faites ce qui est écrit, puis cliquez « Suivant ».\n\nSi Battle.net vous demande un code de sécurité (authentificateur ou SMS), c'est normal : entrez-le.": 'All you need is your usual Battle.net account (the one you play with). It\'s free and takes about 5 minutes.\n\nKeep this window open next to your browser: at each step, do what is written, then click "Next".\n\nIf Battle.net asks for a security code (authenticator or SMS), that\'s normal: enter it.',
    'il y a %d h %02d': '%d h %02d ago',
    'il y a %d jours': '%d days ago',
    'il y a %d min': '%d min ago',
    "Impossible d'enregistrer la clé dans le Gestionnaire d'identification.": 'Could not save the key in the Credential Manager.',
    'Indicateurs de marché (Forever AH)…': 'Market indicators (Forever AH)…',
    "Indiquez l'ID de l'objet : python sgl_prix_api.py verifier 2589": 'Give the item ID: python sgl_prix_api.py verifier 2589',
    'Indiquez le dossier de WoW Forever (celui qui contient « _forever_ »).': 'Choose the WoW Forever folder (the one containing "_forever_").',
    'Installation': 'Installation',
    'Installation impossible :\n%s\n\nFermez le jeu et réessayez.': 'Installation failed:\n%s\n\nClose the game and try again.',
    'Installation impossible : %s\nFermez le jeu et réessayez.': 'Installation failed: %s\nClose the game and try again.',
    "Installer ou mettre à jour l'add-on en passant à l'étape suivante": 'Install or update the add-on when moving to the next step',
    'Installé, version %s (à jour).': 'Installed, version %s (up to date).',
    "Installé, version %s — version livrée avec l'application : %s.": 'Installed, version %s — version shipped with the app: %s.',
    'interrompue (fermeture de session ou arrêt du PC)': 'interrupted (session closed or PC shut down)',
    'interrompue (pas de résultat)': 'interrupted (no result)',
    'Introuvable (404) : %s': 'Not found (404): %s',
    'jamais': 'never',
    'jamais exécutée': 'never run',
    'JdR (RP)': 'RP',
    'JdR-PvP (RP-PvP)': 'RP-PvP',
    "jeton d'accès": 'access token',
    'Journal (%s) — dernières mises à jour :': 'Log (%s) — latest updates:',
    'Journal : aucune mise à jour notée (%s).': 'Log: no update recorded (%s).',
    'Journal des mises à jour': 'Update log',
    "L'ancienne mise à jour horaire (tâche planifiée « %s ») sera arrêtée et supprimée : l'application la remplace.": 'The old hourly update (scheduled task "%s") will be stopped and removed: the app replaces it.',
    "L'application met les prix à jour en arrière-plan, sans fenêtre, pendant que vous jouez ou non. En jeu, /reload charge les nouveaux prix.": 'The app updates prices in the background, without a window, whether you are playing or not. In game, /reload loads the new prices.',
    "L'application trouve WoW Forever et installe ou met à jour l'add-on Shadsun Gold Lens.": 'The app finds WoW Forever and installs or updates the Shadsun Gold Lens add-on.',
    "La clé secrète est rangée dans le Gestionnaire d'identification de Windows, jamais dans un fichier. Ne la donnez à personne.": 'The secret key is stored in the Windows Credential Manager, never in a file. Never give it to anyone.',
    'La mise à jour horaire utilise le Planificateur de tâches de Windows.': 'The hourly update uses the Windows Task Scheduler.',
    "La première fois, Blizzard affiche ses conditions d'utilisation de l'API (« API Terms of Use »).\n\nLisez-les, cochez la case d'acceptation puis validez. Si rien ne s'affiche, passez à l'étape suivante.": 'The first time, Blizzard shows its "API Terms of Use".\n\nRead them, tick the acceptance box and confirm. If nothing shows up, go to the next step.',
    'Le Planificateur de tâches a refusé la tâche :\n': 'The Task Scheduler refused the task:\n',
    "libellé de l'exécution dans le journal": 'run label in the log',
    'Lua ligne %d : %s': 'Lua line %d: %s',
    'Mettre à jour les prix toutes les': 'Update prices every',
    'minutes': 'minutes',
    'mise à jour': 'update',
    'Mise à jour automatique': 'Automatic update',
    'Mise à jour automatique désactivée (Paramètres, étape 4).': 'Automatic update disabled (Settings, step 4).',
    'Mise à jour des prix en échec : voir le journal.': 'Price update failed: see the log.',
    'Mise à jour en cours…': 'Updating…',
    'mise à jour horaire': 'hourly update',
    'Mise à jour horaire : ACTIVE (en arrière-plan depuis le %s)': 'Hourly update: ACTIVE (in the background since %s)',
    'Mise à jour horaire : ARRÊTÉE (dernier signe de vie : %s).': 'Hourly update: STOPPED (last sign of life: %s).',
    "Mise à jour horaire désactivée. Les prix déjà importés restent dans l'add-on.": 'Hourly update disabled. Prices already imported stay in the add-on.',
    'Mise à jour impossible : %s': 'Update failed: %s',
    'mise à jour lancée par la tâche planifiée (sans console)': 'update started by the scheduled task (no console)',
    'mise à jour manuelle': 'manual update',
    'Module écrit : %s': 'Module written: %s',
    'Mon marché': 'My market',
    'Non détectée : choisissez votre région.': 'Not detected: choose your region.',
    'Normal': 'Normal',
    "Nouvelle version de l'application : %s (vous avez %s).": 'New app version: %s (you have %s).',
    'Objet %d — prix unitaire le plus bas et quantité dans chaque HDV :': 'Item %d — lowest unit price and quantity at each AH:',
    'Obtenir ma clé Blizzard — pas à pas': 'Get my Blizzard key — step by step',
    'Ouvrir la page': 'Open the page',
    'Ouvrir le portail développeur': 'Open the developer portal',
    'Pas encore de clé ? Le guide vous accompagne écran par écran (environ 5 minutes, gratuit).': 'No key yet? The guide walks you through it screen by screen (about 5 minutes, free).',
    'Pas encore de prix': 'No prices yet',
    'Pas encore installé (version livrée : %s).': 'Not installed yet (shipped version: %s).',
    'pendant que vous jouez ou non. Elle redémarre seule à chaque ouverture de session.': 'whether you are playing or not. It restarts on its own at each logon.',
    'PowerShell indisponible': 'PowerShell unavailable',
    "Prix : Forever AH (forever-ah.com), données de l'API Battle.net de Blizzard": "Prices: Forever AH (forever-ah.com), data from Blizzard's Battle.net API",
    "Prix de Forever AH (forever-ah.com), un site gratuit qui lit l'API officielle de Blizzard. Rien à créer. Les prix sont crédités « Forever AH » dans l'add-on.": 'Prices from Forever AH (forever-ah.com), a free site that reads Blizzard\'s official API. Nothing to create. Prices are credited "Forever AH" in the add-on.',
    'Prix des annonces : « %s ».': 'Listing prices: "%s".',
    "Prix des HDV de WoW Forever via l'API Blizzard, pour Shadsun Gold Lens.": 'WoW Forever AH prices through the Blizzard API, for Shadsun Gold Lens.',
    'prix du lot entier': 'whole stack price',
    'prix par unité': 'price per unit',
    'Prix à jour (%s).': 'Prices up to date (%s).',
    'Prochaine mise à jour : vers %s (toutes les %d min)': 'Next update: around %s (every %d min)',
    'Programme : %s %s': 'Program: %s %s',
    'Précédent': 'Back',
    'prête': 'ready',
    'PvP': 'PvP',
    'Python : %s': 'Python: %s',
    "pythonw.exe introuvable à côté de %s et maj_cachee.vbs absent : réinstallez l'outil.": 'pythonw.exe not found next to %s and maj_cachee.vbs missing: reinstall the tool.',
    'refusée (conditions de la tâche ou session fermée)': 'refused (task conditions or session closed)',
    'Relevé du jeu trouvé (royaume « %s »), type non déductible du nom : vérifiez ci-dessous.': 'Game snapshot found (realm "%s"), type cannot be deduced from the name: check below.',
    'Relevé utilisé : royaume « %s », %s (%d objets)': 'Snapshot used: realm "%s", %s (%d items)',
    'Renseignez le Client ID et le Client Secret, ou choisissez le mode simple.': 'Enter the Client ID and Client Secret, or choose the simple mode.',
    "Reprendre les réglages de l'ancien outil (%s) : clé Blizzard, type de serveur": "Import the old tool's settings (%s): Blizzard key, realm type",
    'Récapitulatif': 'Summary',
    'Région': 'Region',
    'Réponse illisible de Forever AH pour %s (site en maintenance ?).': 'Unreadable response from Forever AH for %s (site under maintenance?).',
    "Réponse inattendue de Forever AH (pas de table « rows ») pour l'HDV %d.": 'Unexpected response from Forever AH (no "rows" table) for AH %d.',
    "Réponse inattendue du serveur d'authentification.": 'Unexpected response from the authentication server.',
    'RÉSULTAT : ': 'RESULT: ',
    'RÉSULTAT : ERREUR': 'RESULT: ERROR',
    'RÉSULTAT : ERREUR (code %s)': 'RESULT: ERROR (code %s)',
    'RÉSULTAT : ERREUR — %s': 'RESULT: ERROR — %s',
    'RÉSULTAT : ERREUR — %s: %s': 'RESULT: ERROR — %s: %s',
    'RÉSULTAT : OK': 'RESULT: OK',
    'réussie': 'succeeded',
    'Scans utilisés : serveur « %s » — %s': 'Scans used: realm "%s" — %s',
    "Shadsun Gold Lens continue en arrière-plan : icône de pièce d'or près de l'horloge (clic droit pour ouvrir ou quitter).": 'Shadsun Gold Lens keeps running in the background: gold coin icon near the clock (right-click to open or quit).',
    "Shadsun Gold Lens est installé dans :\n%s\n\nUtilisez le raccourci « %s » du Bureau ou du menu Démarrer. Les prochaines mises à jour se feront depuis l'application.\n\nLe fichier téléchargé peut être supprimé :\n%s": 'Shadsun Gold Lens is installed in:\n%s\n\nUse the "%s" shortcut on the Desktop or in the Start menu. Future updates will be done from the app.\n\nThe downloaded file can be deleted:\n%s',
    'Shadsun Gold Lens reste ouverte dans la barre des tâches pour mettre les prix à jour.': 'Shadsun Gold Lens stays open in the taskbar to keep prices up to date.',
    "ShadsunGoldLensGlobal absent de %s : connectez-vous au moins une fois avec l'add-on.": 'ShadsunGoldLensGlobal missing from %s: log in at least once with the add-on.',
    'Simple, sans compte (recommandé)': 'Simple, no account (recommended)',
    'Source : %s': 'Source: %s',
    'Source : %s  ·  Type de serveur : %s (%s)': 'Source: %s  ·  Realm type: %s (%s)',
    'Source : %s · région %s': 'Source: %s · region %s',
    'Source des prix': 'Price source',
    "Suggestion d'après votre personnage (royaume « %s ») : %s.": 'Suggestion from your character (realm "%s"): %s.',
    'Suivant': 'Next',
    'Taïwan': 'Taiwan',
    'tentative': 'attempt',
    'tentatives': 'attempts',
    'Terminer': 'Finish',
    'Test en cours…': 'Testing…',
    'Tester la source': 'Test the source',
    'Tout est à jour.\n': 'Everything is up to date.\n',
    'Trouvé : %s': 'Found: %s',
    'Type de serveur': 'Realm type',
    'Type de serveur : %s (HDV %s / %s / %s)': 'Realm type: %s (AH %s / %s / %s)',
    'Types de serveur : ': 'Realm types: ',
    'Types de serveur indisponibles (%s).': 'Realm types unavailable (%s).',
    'Tâche : état illisible (%s).': 'Task: unreadable state (%s).',
    'tâche planifiée': 'scheduled task',
    'Tâche « %s » : %s': 'Task "%s": %s',
    'Tâche « %s » : absente (mise à jour horaire désactivée).': 'Task "%s": missing (hourly update disabled).',
    "Tâche « %s » créée : mise à jour horaire lancée 1 minute après l'ouverture de session.": 'Task "%s" created: hourly update started 1 minute after logon.',
    'Téléchargement %s (HDV %d)…': 'Downloading %s (AH %d)…',
    'Téléchargement en cours…': 'Downloading…',
    'téléchargement trop lent (plus de %d s)': 'download too slow (over %d s)',
    'une exécution était déjà en cours': 'a run was already in progress',
    'Usage personnel : prix des hôtels des ventes de WoW Forever pour un add-on.': 'Personal use: WoW Forever auction house prices for an add-on.',
    "Version de l'archive (%s) différente de celle annoncée (%s).": 'Archive version (%s) differs from the announced one (%s).',
    'Version publiée sans fiche %s.': 'Published version without a %s file.',
    'Vérification en cours…': 'Checking…',
    'Vérification impossible : %s\nRéessayez plus tard.': 'Check failed: %s\nTry again later.',
    "Vérifier avec mon relevé de l'HDV": 'Check with my AH snapshot',
    'WoW Forever : %s': 'WoW Forever: %s',
    "à l'instant": 'just now',
    'échec (voir journal_maj.txt)': 'failed (see journal_maj.txt)',
    'échec : accès refusé': 'failed: access denied',
    'échec : fichier introuvable': 'failed: file not found',
    "échec : programme ou fichier introuvable (dossier de l'outil déplacé ?)": 'failed: program or file not found (tool folder moved?)',
    'Échec après %d %s (%s) : %s': 'Failed after %d %s (%s): %s',
    'Étape %d sur %d': 'Step %d of %d',
    'Étape %d sur 4 — %s': 'Step %d of 4 — %s',
    'Étape suivante : python sgl_prix_api.py identifier': 'Next step: python sgl_prix_api.py identifier',
})

# 1.8.1 : erreurs de certificat HTTPS / HTTPS certificate errors
EN.update({'\nCertificat HTTPS non reconnu : souvent un antivirus qui inspecte les connexions HTTPS (désactivez son analyse HTTPS ou ajoutez une exception pour Shadsun Gold Lens), ou un certificat racine pas encore téléchargé par Windows (ouvrez https://github.com et https://forever-ah.com dans Edge, puis réessayez).': '\nHTTPS certificate not recognized: often an antivirus inspecting HTTPS connections (turn off its HTTPS scanning or add an exception for Shadsun Gold Lens), or a root certificate Windows has not downloaded yet (open https://github.com and https://forever-ah.com in Edge, then try again).'})

# 1.9.0 : pages Quest Export et Photo Mode / Quest Export and Photo Mode pages
EN.update({
    ' · dernière vérification en échec': ' · last check failed',
    ' · vérification…': ' · checking…',
    '%d photos dans le dossier Screenshots': '%d photos in the Screenshots folder',
    '%s %s installé depuis GitHub. En jeu : /reload.': '%s %s installed from GitHub. In game: /reload.',
    'Activer / désactiver le mode photo': 'Toggle photo mode',
    'Add-on %s installé': 'Add-on %s installed',
    'Add-on %s installé · %s disponible': 'Add-on %s installed · %s available',
    'Add-on %s installé.': 'Add-on %s installed.',
    "Add-on non installé : « Installer l'add-on ».": 'Add-on not installed: "Install the add-on".',
    'Add-on non installé · %s disponible': 'Add-on not installed · %s available',
    'Add-on non installé': 'Add-on not installed',
    'Add-on %s · à jour': 'Add-on %s · up to date',
    'Add-on à jour (version %s).': 'Add-on up to date (version %s).',
    'Afficher / masquer la grille': 'Show / hide the grid',
    'Album photo': 'Photo album',
    'Album photo — Shadsun Photo Mode': 'Photo album — Shadsun Photo Mode',
    'Aller à la vue 1': 'Go to view 1', 'Aller à la vue 2': 'Go to view 2',
    'Aller à la vue 3': 'Go to view 3', 'Aller à la vue 4': 'Go to view 4',
    "Aucune photo pour l'instant.\nDossier des photos : %s": 'No photos yet.\nPhotos folder: %s',
    'Autre IA': 'Other AI',
    'Clic milieu': 'Middle click',
    "Consigne pour n'importe quelle autre IA : à joindre au début de la conversation.":
        'Instructions for any other AI: attach them at the start of the conversation.',
    'Dernière version publiée : %s': 'Latest published version: %s',
    'Dernière version publiée : pas encore vérifiée': 'Latest published version: not checked yet',
    'Dernières photos': 'Latest photos',
    'Dossier AddOns introuvable : %s': 'AddOns folder not found: %s',
    "Dossier de l'add-on": 'Add-on folder',
    "Dossier de l'add-on : %s": 'Add-on folder: %s',
    'Dossier des photos': 'Photos folder',
    "En jeu : /reload après une mise à jour. Les fichiers pour l'IA sont enregistrés dans Téléchargements, toujours dans leur dernière version.":
        'In game: /reload after an update. AI files are saved to Downloads, always in their latest version.',
    'Fichier absent de la dernière version : %s': 'File missing from the latest version: %s',
    'Fichier enregistré :\n%s': 'File saved:\n%s',
    'Fichier téléchargé altéré (empreinte différente) : %s': 'Downloaded file altered (different fingerprint): %s',
    "Fichiers pour l'IA : skill Claude, instructions ChatGPT, consigne pour une autre IA.":
        'AI files: Claude skill, ChatGPT instructions, instructions for another AI.',
    'Impr. écran': 'Print Screen',
    'Installation en cours…': 'Installing…',
    "Installer l'add-on": 'Install the add-on',
    'Instructions à coller dans un projet ChatGPT (ou ses instructions personnalisées).':
        'Instructions to paste into a ChatGPT project (or its custom instructions).',
    "L'add-on n'est pas encore installé.": 'The add-on is not installed yet.',
    "Les légendes viennent du carnet de l'add-on : le jeu l'enregistre à la déconnexion ou au /reload.":
        "Captions come from the add-on's photo journal: the game saves it on logout or /reload.",
    "Mettre à jour l'add-on": 'Update the add-on',
    'Molette bas': 'Wheel down', 'Molette haut': 'Wheel up',
    "Nouvelle version %s disponible : « Mettre à jour l'add-on ».": 'New version %s available: "Update the add-on".',
    'Notes de version': 'Release notes',
    'Ouvrir le fichier': 'Open the file',
    'Page GitHub': 'GitHub page',
    'Pavé %s': 'Numpad %s', 'Pavé 0': 'Numpad 0',
    'Photo illisible : %s': 'Unreadable photo: %s',
    'Prendre la photo': 'Take the photo',
    'Profil Balade': 'Stroll profile', 'Profil Cinéma': 'Cinema profile', 'Profil Paysage': 'Landscape profile',
    'Profil Personnel 1': 'Personal profile 1', 'Profil Personnel 2': 'Personal profile 2',
    "Raccourcis de l'add-on": 'Add-on key bindings',
    "Réinstaller l'add-on": 'Reinstall the add-on',
    "Skill à ajouter dans Claude : il lit votre export et écrit les itinéraires suivis par l'add-on.":
        'Skill to add to Claude: it reads your export and writes routes the add-on follows.',
    'Souris 4': 'Mouse 4', 'Souris 5': 'Mouse 5',
    'Télécharger': 'Download',
    'Téléchargement impossible : %s': 'Download failed: %s',
    "À modifier dans la fenêtre de l'add-on (/spm)": "Change them in the add-on's window (/spm)",
    'Échap': 'Esc', 'Maj': 'Shift', '%s : %s': '%s: %s',
    '\u25c0  Précédente': '\u25c0  Previous', 'Suivante  \u25b6': 'Next  \u25b6',
})

# 1.9.1 : pages des add-ons revues / add-on pages reworked
EN.update({
    'Nouvelle version %s disponible.': 'New version %s available.',
    'Add-on non installé (version %s disponible).': 'Add-on not installed (version %s available).',
    'Add-on non installé.': 'Add-on not installed.',
    'Installer': 'Install',
    'Toutes les photos': 'All photos',
    '%d–%d sur %d': '%d–%d of %d',
    "Les légendes viennent du carnet de l'add-on : le jeu l'enregistre à la déconnexion ou au /reload. Molette ou flèches : photos suivantes.":
        "Captions come from the add-on's photo journal: the game saves it on logout or /reload. Wheel or arrows: next photos.",
    "Fichiers pour l'IA : skill Claude, instructions ChatGPT, autre IA.": 'AI files: Claude skill, ChatGPT instructions, other AI.',
})

# 1.9.2 : tous les add-ons d'un coup / all add-ons at once
EN.update({
    'Mettre à jour les add-ons': 'Update the add-ons',
    'Mettre à jour les add-ons (%d)': 'Update the add-ons (%d)',
    'Mise à jour en cours…': 'Updating…',
    'Mis à jour :\n%s\n\n': 'Updated:\n%s\n\n',
    'Échec :\n%s\nFermez le jeu et réessayez.': 'Failed:\n%s\nClose the game and try again.',
    'Mis à jour :\n%s\n\nEn jeu : /reload.': 'Updated:\n%s\n\nIn game: /reload.',
    'Tous les add-ons installés sont à jour.': 'All installed add-ons are up to date.',
})

# 1.9.3 : paramètres par section / settings by section
EN.update({
    'Tout reconfigurer (assistant en 4 étapes)': 'Reconfigure everything (4-step wizard)',
    'Paramètres — %s': 'Settings — %s',
    'Enregistrer': 'Save',
})

# 1.10.0 : page Divine Flow / Divine Flow page
EN.update({
    'Paladin · Protection · Vindicte': 'Paladin · Protection · Retribution',
    'Barres de combat du paladin': 'Paladin combat bars',
    "Barres cliquables et bindables par situation, avec le sort conseillé en direct (Protection et Vindicte). La mise à jour remplace le dossier de l'add-on ; vos réglages et vos touches sont conservés.":
        "Clickable, bindable bars per situation, with the suggested spell shown live (Protection and Retribution). "
        "Updating replaces the add-on folder; your settings and key bindings are kept.",
    'En jeu : /reload après une mise à jour, /sdf config pour les réglages.':
        'In game: /reload after an update, /sdf config for settings.',
    'Rapport en cas de problème : /sdf diag.': 'Report if something goes wrong: /sdf diag.',
})
