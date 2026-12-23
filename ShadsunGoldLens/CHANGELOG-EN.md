# Changelog (English) — Shadsun Gold Lens

The detailed changelog is in French: `CHANGELOG.md`. This file summarizes each release in English, starting with 0.17.0.

## 0.25.2 — December 23, 2026

App unchanged (1.10.2).

- **Flip: "Buy below" column** (after Low/u.): the stop price. Buy every listing below it and stop when the cheapest remaining one reaches it: the new lowest price after your purchases (the "wall"). Also in the row tooltip and the step detail (replacing "New lowest price").
- Default layout: other AH prices hidden (optional columns); **Relists** kept, with its calculation in the tooltip.

## 0.25.1 — December 23, 2026

App unchanged (1.10.2).

- **Maximum budget** in the Flip tab (first in the row, empty by default = no limit; **My gold** button = the logged-in character's gold). The budget applies per item: for each item, the best profit whose cost fits the budget; a 9,000g strategy is brought down to its in-budget version if still profitable. Changing the budget updates the list at once, without recomputing.
- Columns: **Units** (within budget), Cost, Resale, Profit, ROI, Relists; optional **Max N**, **Max. cost**, **Max. profit** (no budget). **Quick N removed.** Step detail marks the in-budget step and max N; steps over budget are greyed.
- **Main window** (minimap button): new **Opportunities › Flip** sub-tab with the last scan of each AH (AH column). Results are now kept between sessions.

## 0.25.0 — December 23, 2026

App unchanged (1.10.2).

- **New "Flip" tab** in the AH panel (between AH » AH and Anomalies; Lists stays last): for fast-selling items, how many units to buy (the cheapest) to relist them on the same AH just under the new lowest price, and the expected profit. Computed at the end of the listing read (full scan), AH open.
- The order book is walked listing by listing; for each price step: units bought, cost, new lowest price, resale (1c below), net profit. **Max N**: the largest profit (default sort). **Quick N**: the best profit sold in a single listing (sales per day × auction duration).
- **AH cut** from the open AH (5 % faction, 15 % neutral). **Deposit** from the chosen duration (2 h, 8 h, 24 h: 5 %, 20 %, 60 % of the vendor sell price, at least 1s per listing): returned when the item sells; only deposits lost on relists are taken off the profit. **Relists** column: estimated listings to sell everything.
- Settings in the tab: **Min. sales/d** (50), **Min. ROI** (5 %), **Min. profit**, **Duration** (2 h), **Other AHs** (resale capped by the other AHs), **Usual max.** (resale capped at the usual value + 50 %, 0 = off).
- **Click a row**: step detail below the table, with quick N and max N marked. Your own listings are ignored; weapons and armour excluded. Buying stays manual.

## App 1.10.2 — December 11, 2026

- **"Update add-ons" button** (bottom of the window): now shown as soon as the check made when an add-on page opens finds a new version (before, only the banner announced it). After an update from an add-on's page it disappears instead of wrongly showing "(1)". An add-on being installed is no longer counted.

## App 1.10.1 — December 10, 2026

- **Divine Flow page**: new picture of Aurelia in red, black and gold paladin armour ("Judgment" style, no helmet) with a large two-handed hammer, and a new, more readable logo.

## App 1.10.0 — December 10, 2026

- **New "Divine Flow" page** (page list, top right) for the new Shadsun Divine Flow paladin add-on, in its own purple and gold skin (logo, Aurelia as a paladin, window frame): installed and latest version, one-click Install / Update from GitHub (SHA-256, archive and version checked), add-on folder, GitHub link. Also covered by "Update add-ons".

## 0.24.2 — December 6, 2026

- **Fix: the magnifier no longer found items with variants** (exact search of the suffixed name). It searches the base name again and recalls the variant in the chat.
- **Lighter**: the anomaly analysis no longer waits for (and re-requests every 0.5 s) the information of almost every weapon and armour piece; the base item is recognised from the listing names.

## 0.24.1 — December 6, 2026

- **Fix: the other-AH ceiling was not applied to weapons and armour** (analysis started before item information arrived; the base item was taken for a suffixed variant). The analysis now waits for it (20 s max).
- Items with no price on the other AHs are kept by default (option to skip them); other AHs' prices shown by default; optional **Ceiling** column.

## 0.24.0 — December 6, 2026

- **Anomalies**: resale capped by the other AHs (neutral: cheaper faction AH by default, or the dearer; faction: neutral), set in the tab; **Depth** counts distinct sellers; a low price within 20 % of the usual value is skipped (adjustable).
- Main window: AH » Vendor and Anomalies use the full width.

## 0.23.2 — December 6, 2026

- **Lists**: optional **Vendor** and **Zone** columns (best known vendor; greyed if it does not sell to you).

## 0.23.1 — December 6, 2026

- **Lists**: optional **Bags** (bags and bank of your characters) and **Listed** (quantity listed at the AH) columns. **Bags** now counts bags and bank of all your characters in every table.

## 0.23.0 — December 6, 2026

- **Anomalies: listing errors.** The cheapest listing holds at most 3 units and is at least 30 % below the next listing; your own listings are ignored; usual value is information only; **Depth** replaces confidence. Thresholds editable at the top of the tab; chat details for the 5 best.
- AH panel: **Lists always last**, Anomalies just before.
- **Item column** resizable, or **icon only**; **no mandatory column**; **movable Columns window**; icons packed to the right when the AH is closed; one-line headers; missing item names requested and shown without constant redraws.

## 0.22.0 — December 6, 2026

- **Column layout** in every table: drag a header onto another to move it; drag its right edge to resize (double-click: original width); Columns window: **Column order** and **Default layout**.
- **Columns grouped by role** with a band above the headers (Buy · Alliance AH, Resale · Neutral AH, Reference · Horde AH), following the sub-tab; new default layouts for every table (Lists gain a **Best offer** column).
- **Refresh**: AH » Vendor no longer redraws every 2 s while vendor prices arrive; Anomalies never updates during the analysis; **Freeze list** and **Refresh** in Anomalies.
- **Anomalies tab** reworked: readable columns, filters, low confidence sorted to the bottom, 3 best profits highlighted, reason in the tooltip.
- **Suffixed variants** priced separately in in-game scans; one AH » AH row per variant; exact-name search.

## 0.21.0 — December 6, 2026

- **Anomalies**, a fourth strategy: abnormally low listings found when reading the AH listings (full scan), to buy and relist on the same AH. At least 50 % below the next listing and, when known, 40 % below the usual value; minimum net profit 1g. Suggested resale 1c below the next listing, capped at 110 % of usual; net profit after cut and deposit; confidence High / Medium / Low with a reason. AH panel **Anomalies** tab (count in the tab name) and **Opportunities › Anomalies** (last scan of each AH). Chat line and sound; settings in Settings › Calculations. Never buys automatically.
- **Columns window**: boxes grouped under titles (Item and source, Price and profit, Market and advice, Your items, Prices by AH, Item properties).

## 0.20.0 — December 6, 2026

- **Excel-like column filters** in every table: right-click a header for sort, add to sort, **Filter…**, clear filters, clear sorts, **Columns…**. Amounts and numbers: at least / at most / between; text: contains (case and accent insensitive); fixed values: check boxes. Filtered headers turn light blue; a blue cross clears all filters; filters are saved per table and apply even to hidden columns. AH panel totals now cover the shown rows.
- **Common price block** in every table: Vendor buy, Vendor sell, then Price / Qty / Sales per day for each actual AH (Alliance, Neutral, Horde), headers in the AH colour. Replaces the 0.19 role-based quantity and sales columns. Hidden by default.
- **Columns window** in three parts: Strategy, Prices by AH (grid), Item, then Sort order. Column choices are reset once to the default presets.

## 0.19.4 — December 6, 2026

- **Multi-choice lists** (Category, Vendor, Faction access, Verdict, Profession): **single choice by default** (one click selects and closes the list). A **Multiple selection** box at the top of each list: ticked, each click ticks or unticks a choice and the list stays open. The mode is saved for all these lists.

## 0.19.3 — December 6, 2026

- **Sort**: one click on a header sorts one way, the next click the other way (in 0.19.0 the second click kept the descending order).
- **Clear sorts**: small cross at the end of every table header (main window and AH panel) and a button of the same name in the Columns window; back to the default sort, greyed out when already active.

## 0.19.2 — December 1, 2026

Add-on unchanged (released to ship app 1.9.1).

- App 1.9.1: Quest Export and Photo Mode pages reworked: full logos, softer Photo Mode glow; install button in the status band only when the add-on is missing or outdated; Quit only on the Gold Lens page; GitHub link in the header of all three pages; Quest Export: add-on folder button in the info box, character name; Photo Mode: all photos, 8 per page with arrows or mouse wheel, key bindings box removed, Aurelia and Morgana names; numpad keys shown as "Numpad /", "Numpad *".

## 0.19.1 — December 1, 2026

App 1.9.0.

- Add-on: main window medallion enlarged (92 px), same size as in Shadsun Quest Export and Shadsun Photo Mode.
- Prices module: now shows the Gold Lens icon in the add-on list (applied at the next price update by the app).
- App 1.9.0: pages for the other Shadsun add-ons, picked from a list at the top right: Gold Lens, Quest Export, Photo Mode. Quit moves to the bottom right.
  - Quest Export: one-click install, update or reinstall from GitHub (fingerprint, archive content and version checked); download the three AI files (Claude skill, ChatGPT instructions, instructions for another AI) to Downloads; release notes, add-on folder, GitHub page.
  - Photo Mode: install or update; latest photos as thumbnails with captions from the add-on's journal; album with arrows; photos folder; the add-on's key bindings read from the game settings.

## 0.19.0 — December 1, 2026

App unchanged (1.8.4).

- **Tables** (Vendor » AH, AH » Vendor, AH » AH, Lists): item tooltip only when hovering the item **icon**; in AH » AH, verdict details when hovering the **Verdict** cell. **Three-level sort**: Shift+click a header adds a secondary then tertiary sort (ranks 1, 2, 3 shown); **Sort order** section in the Columns window. **Right-click** a row: open the sheet, add to the active list, search at the AH, **ignore this item** (removed from every table, restore it in Settings). Magnifier only while the AH is open. Optional columns: **quantity** and **sales per day** right after each AH price, **required level**, **item level**, **profession** (recipes). Columns window on three columns with fixed-width labels; Full preset tightened without overlap.
- **Filters**: **multi-select** for Category, Vendor, Faction access and Verdict; **Filters** button: required level range, recipe profession, hide **bind-on-pickup** items (default in Vendor » AH and AH » AH).
- **Isolated resale price** (setting, 2 listings by default, 0 = never): Vendor » AH uses Auctionator history instead; AH » AH hides the row unless the other faction's benchmark corrects the profit.
- **Quick search**: **Ctrl+Alt+click** an item (bags, bank, loot, AH, chat, add-ons that handle modified clicks) opens the Item tab; shortcut configurable. New **key binding** "Search the hovered item" (game Options » Keybindings » AddOns), works with any item tooltip.
- **Settings** in three sub-tabs: **Tooltip** (every line configurable), **Calculations**, **Interface and search** (shortcut, ignored items).
- **Markets**: bank item count per character; the logout snapshot no longer records empty bags when the game has already unloaded them; new snapshot 5 s after login.

## App 1.8.4 — December 1, 2026

- Status banner: the Forever AH indicators state now shows on the right, next to the prices state: "Indicators: up to date (2 h ago)" in green, "Indicators: updating…" in gold, "Indicators: old (2 days ago)" in gold after one day, "Indicators: Forever AH down, data … ago" in red (with the warning badge even when prices are up to date). Price state texts clarified: "Prices: updating…", "Prices: failed, see the log."

## 0.18.3 and app 1.8.3 — December 1, 2026

Prices and Forever AH indicators are now updated separately: a Forever AH outage no longer delays Blizzard prices.

- **App (Advanced mode, Blizzard key)**: two independent updates running in parallel, each with its own safety timeout. **Blizzard prices**: every hour (unchanged), written to `Prix.lua` as soon as they are downloaded. **Forever AH indicators**: every **3 hours**, written to their own file, `Indicateurs.lua`. On failure: new attempt after **10 minutes**, then every **30 minutes** if the outage lasts more than an hour; back to 3 hours after a successful read. The old indicators stay until a read succeeds. Files are written to a temporary name, then renamed. Main window: "Forever AH indicators: read … ago · next read around …"; "Update now" triggers both. Separate indicators log (`journal_indicateurs.txt`), shown with the prices log in the "Log" window; "PARTIAL" result when an AH keeps an old read.
- **Simple mode (Forever AH)**: unchanged for you; indicators come with the prices, now in `Indicateurs.lua`.
- **Add-on**: reads the indicators from `Indicateurs.lua` (older modules still work).

## 0.18.2 and app 1.8.2 — December 1, 2026

Forever AH indicators (sales per day, market value) now survive site outages (HTTP 500 / 503 errors on November 30 and December 1).

- **App**: each failing Forever AH page is retried (3 attempts) instead of dropping the whole AH; if the site stays down, the app reuses the **last successful read**, whatever its age, so the Sales/day, Profit/day, Advice and Value columns are no longer empty. The log says "indicators reused from the last successful read (date, … ago)". The read time is written into the price module.
- **Add-on**: indicator age in the table summary line ("sales/day 3 h ago"). Minutes or hours: normal. More than a day: orange, Forever AH is probably down. Markets tab: "Forever AH indicators read:" with the age for each AH.

## 0.18.1 — November 30, 2026

App unchanged (1.8.1).

- **Vendor » AH: new optional "Neutral / u." column** ("Columns" button, "Neutral AH price" box): lowest neutral AH price, shown in both sub-tabs. Useful for items exclusive to the other faction: you cannot buy them from their vendor, but they may be listed at the neutral AH. Opportunities tab and AH panel; hidden by default.

## 0.18.0 — November 30, 2026

App unchanged (1.8.1).

- **Item tab redesigned**: header with icon, name, "My list" state and owned count in fixed-width areas (no more text outside the frame); a banner colored by verdict (net profit per lot, ROI, resale AH); four side-by-side cards: **Vendor** (best price, vendor, location, vendor sell price), then **your faction AH**, **neutral AH** and **other faction AH** (unit price, quantity listed, scan source, sales per day, gap to the usual value, profit if you resell there), with the resale AH card outlined in gold; an aligned two-column details block; the known vendors list below.
- **AH » Vendor: "Do them all: +X"** at the top right of the AH panel: total profit if you buy every displayed row and sell it to a vendor. The tooltip shows the purchase cost, the number of listings and, for Auctionator history rows (unknown quantity), an estimate for one unit of each. The total follows the current filters.
- **Vendor » AH: two sub-tabs**, like AH » AH: **Vendor » Faction** (resell at your faction AH, 5% cut) and **Vendor » Neutral** (neutral AH, 15% cut). The per-row automatic choice is gone; every row of a sub-tab uses the same AH. The chosen sub-tab is saved (default: your resale market in Settings). The "Where" column is hidden in the "Standard" and "Fast resale" presets (a preset chosen as-is is reapplied; custom column choices are kept).

## App 1.8.1 — November 29, 2026

- Fixed "CERTIFICATE_VERIFY_FAILED: unable to get issuer certificate" on some PCs (version check and price updates failing): the app now uses both the Windows certificate store and the certifi bundle shipped in the exe. HTTPS verification always stays on.
- On a certificate error, the message suggests a fix (antivirus HTTPS scanning, or opening https://github.com and https://forever-ah.com in Edge).

## 0.17.0 and app 1.8.0 — November 28, 2026 — English version

- The add-on and the desktop app are now available in **English and French**.
  - **Automatic**: French if the game client (add-on) or Windows (app) is in French, English for any other language.
  - **Manual**: add-on Settings → **Language: Automatic / Français / English**, then **Apply (reload)**, or `/sgl lang en | fr | auto`; in the app, the **English / Français** link in the header or the tray menu **Langue / Language**.
- Add-on: about 650 strings translated (tabs, filters, tables, tooltips, AH panel, scan bar, shopping lists, settings, chat messages, `/sgl` help). English formats: "1,234", "4.5%", "3 d ago", "26 Nov 18:22", "g / s / c", "Alliance AH".
- App: about 310 strings translated (main window, 4-step setup, Blizzard key guide, messages, tray menu). The update log is written in the chosen language ("RESULT: OK"); logs mixing both languages are still read correctly.
- Unchanged by the language: item, zone, category and quality names (they come from the game, in the client's language), the price file `Prix.lua`, and the diagnostic reports (`/sgl diag`, `/sgl hdv`), which stay in French for support.
- English documentation: `ShadsunGoldLens/README.md`, `README-APP.md`, `GUIDE-API-EN.md`; bilingual repository README.
- New checks: every displayed string must have an English translation (add-on and app), and tests walk through the whole interface in English.
