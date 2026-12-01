# Shadsun Gold Lens — desktop app 1.8.0

Author: Tarak Ben Abda — November 2026

French guide: [LISEZ-MOI-APPLICATION.md](LISEZ-MOI-APPLICATION.md).

One window is enough to:
- install and update the add-on;
- choose the price source and the realm type;
- update the prices of all three AHs (Alliance, Horde, neutral) every hour, in the background.

## What you need

1. **WoW Forever**, installed normally.
2. **The `ShadsunGoldLens.exe` file**, from the releases page: https://github.com/TarakBenAbda/Shadsun_Gold_Lens/releases/latest. It contains the add-on and Python: nothing else to install.

No developer account, no Python, no folder to copy.

**Wherever you saved the exe**, on first launch it installs itself into `%LOCALAPPDATA%\Programs\ShadsunGoldLens` and creates a "Shadsun Gold Lens" shortcut on the Desktop and in the Start menu. Use that shortcut from then on; the downloaded file can be deleted.

### First launch

1. Double-click `ShadsunGoldLens.exe`.
2. If Windows shows **"Windows protected your PC"**, that's expected: the file is not signed. Click **"More info"**, then **"Run anyway"**. This only happens once.
3. The 4-step setup opens:
   1. **Installation.** The WoW Forever folder and the region are found automatically; otherwise use "Browse…" and pick the "World of Warcraft" folder. The add-on is copied into `_forever_\Interface\AddOns`.
   2. **Price source.** Keep **"Simple, no account"**, which takes prices from Forever AH (forever-ah.com). "Advanced" uses your own Blizzard key: click **"How do I get my key? (step by step)"** for an 8-screen guide with buttons to open the right page and copy the text to enter.
   3. **My market.** Choose your realm type (Normal, PvP, RP, RP-PvP). It is often suggested from your character. "Check with my AH snapshot" confirms the choice if you already read the listings in game once (then `/reload`).
   4. **Automatic update.** Every hour, start with Windows and the icon near the clock are ticked by default.
4. Click **"Finish"**: the first update starts right away.
5. In game, type `/reload` (or use the "Reload" button of the Markets tab) to load the prices.

### Afterwards

- The app runs in the background: the **gold coin icon** near the clock. Click: open the window. Right-click: "Update now", "Check for new versions", "Language / Language", "Quit".
- Closing the window does not quit the app. Use "Quit" to stop it.
- It restarts with Windows on its own.
- To change anything later (realm type, source, interval), use **"Settings"**.

## Language

- **Automatic**: French if Windows displays French, English for any other language.
- **Manual**: the **"English" / "Français"** link in the header, right of "↻ Check", or the tray menu **Langue / Language** (Automatic, Français, English). The change is immediate and saved (`[app] langue` in the settings file).
- The update log is written in the chosen language. The price file for the game (`Prix.lua`) does not depend on the language.

## Main window

| Element | Role |
|---|---|
| Three cards (Alliance, Horde, neutral) | AH number, data time, age, number of listings |
| Last and next update | actual pace of the automatic update |
| Update now | immediate update (about 10 to 90 seconds) |
| Log | details of every update and every error |
| Settings | reopens the setup with the current settings |
| AddOns folder | opens the game's add-on folder |
| Banner | new add-on or app version: "Install the add-on", "Update" |
| Header | app and add-on versions with their status, "↻ Check", language link |

## Where the data lives

- **Settings, log, cache:** `%APPDATA%\ShadsunGoldLens`.
- **Blizzard key (advanced mode):** in the Windows Credential Manager (entry "ShadsunGoldLens/battlenet"), never in a file.
- **Prices for the game:** `AddOns\ShadsunGoldLens_Prix\Prix.lua`, rewritten at each update, with the Forever AH indicators (sales per day, market value).
- **Price history:** `%APPDATA%\ShadsunGoldLens\cache\historique.sqlite`. One record per AH and item at each update; after 14 days, records are summarized per day. To turn it off: `historique = 0` in the `[outil]` section of the settings file.

## Price sources

| Mode | Source | You need | Notes |
|---|---|---|---|
| Simple (default) | Forever AH (forever-ah.com) | nothing | Free site that reads the Battle.net API. About one request per second at most, as the site asks. Credited "Prices: Forever AH (forever-ah.com)" in the app and the add-on. |
| Advanced | Blizzard API | a developer account (free) | Does not depend on any third-party site. Each player creates their own key: a secret key is never shared. |

The **indicators** (sales per day, market value) always come from Forever AH, even in Advanced mode: the Blizzard API does not provide them. In Advanced mode they are updated **separately from the prices**, in parallel, into their own file (`AddOns\ShadsunGoldLens_Prix\Indicateurs.lua`):
- Blizzard prices are written as soon as they are downloaded, without waiting for Forever AH;
- indicators are reread every **3 hours** (they are 14-day averages);
- on failure, a new attempt **10 minutes** later, then every **30 minutes** if the outage lasts more than an hour; each failing page is retried (3 attempts);
- the old indicators stay in place until a read succeeds, so the columns are never empty. Their age is shown in the window ("Forever AH indicators: read 2 h ago") and in game ("sales/day 2 h ago"; orange after one day, a sign of an outage).

Their reads are logged in `journal_indicateurs.txt`; the "Log" window shows both logs together. To skip them: `indicateurs = 0` in the `[outil]` section. In Simple mode they come with the prices.

## Realm types and AHs

| Realm type | Alliance | Horde | Neutral |
|---|---|---|---|
| PvP | 110 | 113 | 116 |
| Normal | 111 | 114 | 117 |
| RP | 119 | 120 | 121 |
| RP-PvP | 123 | 124 | 125 |
| Other | 112 | 115 | 118 |

## Updates

- **Add-on**: the app checks the latest GitHub release once a day. If it is newer than the installed add-on, the banner offers "Install the add-on". The archive is verified before installation (SHA-256 checksum, content limited to the `ShadsunGoldLens` folder, announced version). Then type `/reload` in game.
- **App**: a new version is shown in the same banner. **Update** downloads the new exe, verifies its checksum, closes the app, replaces it and restarts it.
- **Check now**: "↻ Check" link in the header, or "Check for new versions" in the tray menu.

## Troubleshooting

| Problem | Fix |
|---|---|
| "_forever_ folder not found" | "Browse…" and pick the "World of Warcraft" folder that contains `_forever_`. |
| "Installation failed" | Close the game (it can lock files) and try again. |
| The update fails | Open "Log". A new attempt runs 15 minutes later. If Forever AH is down, switch to Advanced mode. |
| No new prices in game | `/reload`: the game only rereads prices when the interface loads. |
| No icon near the clock | It may be hidden under the "^" arrow of the taskbar: drag it next to the clock. |
| Antivirus blocks the exe | Some antiviruses distrust PyInstaller exes. Add an exception for `%LOCALAPPDATA%\Programs\ShadsunGoldLens`. |

## Building the exe yourself

Double-click `construire_exe.bat` (installs PyInstaller, pystray and Pillow, then builds `dist\ShadsunGoldLens.exe` in 1 to 3 minutes). Each GitHub release also builds the exe automatically after running all the tests.
