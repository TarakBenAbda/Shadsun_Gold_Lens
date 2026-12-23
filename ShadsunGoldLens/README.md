# Shadsun Gold Lens 0.25.2 — WoW Forever

Created by Shadsun. A trading helper between vendors and auction houses (AH) for **World of Warcraft: Forever** (client 1.60.1, `## Interface: 16001`), in three directions: buy from a vendor and resell at the AH, buy at the AH and sell to a vendor, and buy at one AH to resell at another (Alliance, Horde, neutral).

The add-on is an **information tool**: it never buys anything, never moves your character and automates no protected action.

French documentation: [LISEZ-MOI.md](LISEZ-MOI.md).

---

## 1. Installation

1. Close the game completely.
2. Delete the old `World of Warcraft\_forever_\Interface\AddOns\ShadsunGoldLens` folder, if any (your data is kept in `WTF`).
3. Unzip `Shadsun_Gold_Lens_v0.19.0_WoW_Forever.zip` into `Interface\AddOns\`. The `ShadsunGoldLens.toc` file must sit directly in `Interface\AddOns\ShadsunGoldLens\`.
4. Start the game and enable **Shadsun Gold Lens** (and Auctionator, if you use it) in the add-on list.
5. The chat shows: `Shadsun Gold Lens v0.19.0 · Created by Shadsun · /sgl`.

The easiest way is the desktop app `ShadsunGoldLens.exe`: it installs the add-on and keeps the three AH prices up to date (see [the app guide](../src/tools/prix_api/README-APP.md)).

| Add-on | Role | Required |
|---|---|---|
| Auctionator | AH price history (public API v1) | no — without it, only your scans and the app's prices are used |
| TomTom | waypoints | no — without it, the game's built-in map pin is used |
| LibStub, CallbackHandler, LibDataBroker, LibDBIcon | minimap icon | included in the zip |

## 2. Language

- **Automatic**: French if the game client is French, English for any other language.
- **Manual** (handy for testing): Settings tab, "Interface" section, **Language: Automatic / Français / English**, then **Apply (reload)**. Shortcut: `/sgl lang en`, `/sgl lang fr` or `/sgl lang auto`.
- Item, zone, category and quality names come from the game, in the client's language. Diagnostic reports (`/sgl diag`, `/sgl hdv`) stay in French: they are meant for support.

## 3. Using the add-on

### Item tooltip

Works wherever the game shows an item tooltip: bags, bank, AH, vendor windows, profession window, chat links, trade, quest rewards.

```
Shadsun Gold Lens                              Confirmed
Profession                                       Cooking
Owned                           8: Aurelia 3 · Kael 5
Vendor buy                                          40c
Vendor sell                                         10c
Alliance AH      1g 50s (12 on sale · 2 h ago)  12 sales/day · -35% vs market
Neutral AH       1g 95s (3 on sale · 1 d ago)
Net profit       +1g 42s 10c (+35,525.0%) Alliance
Catherine Leland · Alliance +9 more     Stormwind 55.1, 69.8
Available to both factions (medium confidence)
```

- **Vendor buy / Vendor sell**: what you pay the vendor (stack size shown: "25c / stack of 5") and what a vendor pays you.
- **Alliance AH / Horde AH / Neutral AH**: one line per AH with a known price (your scans or the app's prices): lowest unit price, quantity listed, source and age (orange when old). The other faction's AH can be hidden. Weapons and armor: only the plain version counts (variants "… of the Eagle" are more expensive).
- **Indicators** (from the app, source Forever AH): estimated sales per day and gap to the market value (14-day average). Green: at least 15% below market value; orange: at least 25% above.
- **Net profit**: computed on your **resale market** (Settings or Markets tab), AH cut deducted.
- **Owned**: copies held by **all your characters on the realm** (bags and bank).
- **Shift** held: data source, break-even, margin, verdict, AH cut, item ID.

### Main window (`/sgl` or left-click on the minimap icon)

Tabs: **Item**, **Lists**, **Opportunities** (Vendor » AH, AH » Vendor, AH » AH), **Markets**, **Settings**, **Database & diagnostics**. Window size: "-" / "+" / "100%" buttons at the top right (saved).

- **Item**: search by ID, link (Shift+click) or name; **Ctrl+Alt+click** an item anywhere (bags, bank, loot, AH, chat, add-ons that handle modified clicks) or press the **"Search the hovered item"** key (game Options » Keybindings » AddOns) to open its sheet directly; "-" / "+" buttons for the active list; net profit banner; four cards (Vendor, your faction AH, neutral AH, other faction AH) with price, quantity listed, sales per day and profit if you resell there; owned count, **every vendor** (faction, zone, coordinates, price, stock, conditions, source), TomTom and Map buttons.
- **Opportunities**: sortable, filterable tables (category, quality, name, vendor faction, faction access, AH data, zone, max buy, min profit, min ROI). **Refresh** recomputes with the latest prices. Category, Vendor, Faction access and Verdict: **one choice** by default; tick **Multiple selection** at the top of the list to choose several (the list then stays open; the mode is saved). The **Filters** button adds required level, recipe profession and **Hide bind-on-pickup items** (on by default in Vendor » AH and AH » AH).
- **Markets**: one card per AH of the realm (listings, items, character, scan age, **Delete**), resale market, which AH this character's scans go to, your characters on the realm.

### Table columns and market indicators

Each table (Vendor » AH, AH » AH, AH » Vendor, Lists) has its own column choice:

1. Click the **Columns** button, or **right-click a header** then **Columns…**.
2. Boxes are grouped under underlined titles: **Item and source**, **Price and profit**, **Market and advice**, **Your items**, **Prices by AH** (grid: a **Vendor** row with Buy and Sell, then one row per AH — Alliance, Neutral, Horde — with Price, Qty, Sales/day) and **Item properties** (required level, item level, required profession).
3. Tick or untick columns, or pick a preset: **Essential**, **Standard** (default), **Quick flip**, **Full** (all strategy columns; price block and item columns are ticked separately).
4. The choice is saved per table, separately in the main window and in the AH panel. Columns are tightened to fit when needed (text truncated, never overlapping).

**Column layout** (0.22): drag a header onto another one to move the column (or use **Column order** in the Columns window: « Left / Right »); drag a header's right edge to change its width, Item column included (double-click: original width; remaining space then goes to the other columns); **Item column: icon only** (name in the icon tooltip); no column is mandatory; the Columns window can be moved; **Default layout** restores columns, order and widths. A **band above the headers** shows each group's role and AH, in the AH colour, following the sub-tab: AH » AH — Item · **Buy · AH x** (Price, Qty, S/d) · **Resale · AH y** · **Reference · AH z** · Profit/u., Real profit, ROI, Verdict; Vendor » AH — Item · **Vendor** (buy, vendor, zone) · **Resale · AH x** (price, qty, sales/day) · Profit, ROI, Profit/day, Advice; AH » Vendor — Item · **Buy · AH x** · **Vendor** · profits; Lists — Item, Wanted, Owned · Vendor · Alliance / Neutral / Horde AH (price, qty) · Best offer; Flip — Item · **Market** · **Buy within budget** · **No budget** · **Other AHs**; Anomalies — Item · **Low listings** · **Market** · **Resale** · Confidence.

**Column filters** (Excel-like), in every table: **right-click a header** for **Sort: descending / ascending**, **Add to sort (next level)**, **Filter…**, **Clear this column's filter**, **Clear all filters**, **Clear sorts**, **Columns…**. **Filter…** adapts to the column: amounts and numbers — **At least**, **At most**, **Between … and …** (amounts typed as "1g50", "75s" or "1.5"; a plain number is gold); text — **contains**, ignoring case and accents; fixed values (Verdict, Faction access, AH, Source) — check boxes. A filtered header turns **light blue** and its tooltip shows the filter; the summary shows "N column filters (M shown)". The blue cross at the end of the header clears all filters. Filters are saved per table and still apply when their column is hidden.

**Three-level sort**: click a header (each click reverses the order); the small cross at the end of each table header (or **Clear sorts** in the Columns window) restores the default sort; **Shift+click** another header for a secondary, then tertiary sort (ranks 1, 2, 3 next to the arrows); or use **Sort order** in the Columns window.

**Hover and click a row**: the item tooltip only appears when hovering the item **icon**; in AH » AH, the verdict details also appear when hovering the **Verdict** cell. **Click**: item sheet; **right-click**: menu (open the sheet, add to the active list, search at the AH, **ignore this item** — removed from every table, restore it in Settings › Interface and search). The magnifier only shows while the AH is open.

**Common price block** (0.20), the same in every table, hidden by default: **Vendor buy**, **Vendor sell**, then for each AH (**A**lliance, **N**eutral, **H**orde, headers in the AH colour) **Price**, **Qty** (listed) and **S/d** (estimated sales per day). Columns are named after the actual AH, no longer after its role. Other optional columns (0.19): **Req. lvl**, **iLvl**, **Profession** (skill required to learn a recipe, e.g. "Alchemy 275").

| Column | Meaning |
|---|---|
| Where | Vendor » AH: resale AH, set by the **Vendor » Faction** (your faction AH, 5% cut) or **Vendor » Neutral** (neutral AH, 15% cut) sub-tab. Hidden by default; a row tooltip still compares both AHs. |
| Neutral / u. | Vendor » AH: lowest neutral AH price, whatever the sub-tab. Useful for items exclusive to the other faction: you cannot buy them from their vendor, but they may be listed at the neutral AH. Hidden by default. |
| Sales/day | estimated sales per day at the resale AH (listings gone between two snapshots, bought or cancelled) |
| Profit/day | profit per unit × sales per day |
| Sugg. | suggested quantity: about 3 days of sales, so as not to flood the market |
| Value | gap to the market value: resale price in Vendor » AH, buy price in AH » AH and AH » Vendor |

These are estimates. In AH » AH, fewer than 0.3 sales per day at the resale AH gives the verdict "Check".

### AH panel: scan bar and four tabs

When you open the auction house, a **Gold Lens** panel opens on its right (the **Gold Lens** button above the AH shows or hides it).

- **Scan for**: the AH the next scan is assigned to (prefilled from the zone: Booty Bay, Gadgetzan, Everlook = neutral AH; elsewhere = your faction AH; saved per character).
- **Read listings**: full scan (once every 15 minutes, a game limit). **Stop all**: stops any background analysis.
- Tabs **AH » Vendor** (top right: **"Do them all: +X"**, total profit if every displayed row is bought and sold to a vendor), **Vendor » AH** (sub-tabs **Vendor » Faction** / **Vendor » Neutral**), **AH » AH** and **Lists** (shopping lists with a magnifier per item and "Search the whole list").
- The **magnifier** searches for the item at the AH (Auctionator if installed). **Buying always stays manual**: check the price shown by the AH before buying.

### AH » AH arbitrage

- **Faction » Neutral**: buy at your faction AH, resell at the neutral AH (15% cut).
- **Neutral » Faction**: buy at the neutral AH, resell at your faction AH (5% cut).

**Profit per unit = resale price − resale AH cut − buy price.** The **Reference** column is the price at the other faction's AH: what its players pay at home, the best hint of what they will pay at the neutral AH. **Real profit** uses the lower of your resale price and the reference. **Verdict**: Good / Check / Poor, with the reason when hovering the row.

### Flip: buy the cheapest, relist just above

For fast-selling items, the **Flip** tab computes how many units to buy (the cheapest) to relist them on **the same AH** just under the new lowest price. Computed at the end of the listing read (full scan). Shown in the AH panel's **Flip** tab and in the main window's **Opportunities › Flip** (last scan of each AH, kept between sessions). Walking the listings from the cheapest: **cost** = sum of the listings bought; **resale** = 1c under the next listing (capped by the other AHs and the usual value, per the settings); **profit** = resale of all units − AH cut (5 % faction, 15 % neutral) − deposits lost on relists − cost. **Max. budget (g)** (empty = no limit; **My gold** = your character's gold) applies per item: the best profit whose cost fits the budget; optional columns **Max N**, **Max. cost**, **Max. profit** show the strategy without budget. **Duration** (2 h default, 8 h, 24 h) sets the deposit (5 %, 20 %, 60 % of the vendor sell price, at least 1s per listing), returned when the item sells. Other settings: min. sales/d (50), min. ROI (5 %), min. profit, other AHs, usual max. (50 %). **Buy below** = the stop price: buy every listing below it, stop when the cheapest remaining one reaches it. **Relists** = units ÷ (sales per day × duration ÷ 24), rounded up (optimistic). Click a row for the step detail. **Buying stays manual.**

### Anomalies: listing errors

When you read the listings at the AH (full scan), the add-on looks for **listing errors**: a few units listed far below the market, to buy and relist on **the same AH**. Rule (0.23): the cheapest listing holds **at most 3 units** (0 = no limit) and its unit price is **at least 30 % below the next listing**; your own characters' listings are ignored; minimum net profit 1g; (0.24) a low price within 20 % of the usual value is the normal price (adjustable, 0 = off); the resale is **capped by the other AHs** (neutral AH: the cheaper faction AH by default, or the dearer of the two; faction AH: the neutral AH), set with **Other AHs** in the tab; **Depth** counts distinct sellers. Both thresholds can be changed at the top of the tab (**Min gap**, **Max units**) or in Settings › Calculations; with the AH still open, the last read is analysed again at once. **Suggested resale** = 1c below the next listing; **net profit** = resale − AH cut − estimated deposit − buy price; the usual value is information only. **Depth** = listings within 10 % of the next price (1 = isolated, sorted to the bottom). Shown in the AH panel's **Anomalies** tab (before **Lists**, always last) and in **Opportunities › Anomalies**; at the end of the analysis, a chat summary plus the 5 best (item link, quantity, price, next listing, profit) and a sound. Filters: min profit, max price, depth, category, quality, name, Filters button. **Buying stays manual.**

**Suffixed variants** (0.22): in-game scans keep each variant's price and quantity ("… of the Eagle"); AH » AH shows one row per variant found on both AHs, with its full name; the magnifier searches the base name (the AH cannot search by suffix) and recalls the variant in the chat. App prices do not distinguish variants.

### Shopping lists (`/sgl lists`)

Lists shared by all your characters: **New**, **Rename**, **Duplicate**, **Delete** (two clicks); one active list. For each item: wanted quantity, **Owned** ("3 / 5"), maximum price, price at each AH and at the best known vendor; in green, the cheapest under your maximum; blue = below market value, orange = above. Add items with the **+** icon in the tables, **Alt+click** on an item (never in the vendor window), the **-** / **+** buttons of the Item tab or the **Add** field. Below the table: **List cost** and **left to buy**. At vendors, your list items are outlined in blue.

### Prices of all three AHs: the Shadsun Gold Lens app

An add-on cannot access the Internet. The **Shadsun Gold Lens app** downloads the prices of the Alliance, Horde and neutral AHs of your realm type every hour and writes the **Shadsun Gold Lens - Prix** module into AddOns. Two sources: **Simple, no account** (Forever AH, forever-ah.com) or **Advanced** (your own Blizzard key). The add-on reads the module at login or after `/reload` (**Reload** button in the Markets tab). For each item, the most recent data is used: your scan or the downloaded prices.

### Vendor window: border on profitable items

At a vendor, items worth reselling at the AH (profit > 0 and ROI ≥ the minimum ROI setting) get a colored border. Color: green, gold, blue or purple; can be turned off.

### Commands

| Command | Effect |
|---|---|
| `/sgl` | open/close the window |
| `/sgl item <ID, link or name>` | item details |
| `/sgl opp` | opportunities table |
| `/sgl markets` | realm AH scans and characters |
| `/sgl lists` | shopping lists |
| `/sgl options` | settings |
| `/sgl arb` | auction house panel |
| `/sgl stop` | stop all background analysis |
| `/sgl ah` | AH API diagnostics (run it at the AH) |
| `/sgl info <ID>` | detailed calculation in chat |
| `/sgl lang fr \| en \| auto` | interface language (reloads) |
| `/sgl debug [on/off]` | diagnostic messages in chat |
| `/sgl diag` | copyable diagnostic report |
| `/sgl stats` | database status |
| `/sgl minimap` | show/hide the icon |
| `/sgl resetui` | reset window and icon positions |

## 4. Main settings

Saved for the whole account in `WTF\Account\<account>\SavedVariables\ShadsunGoldLens.lua`.

| Setting | Default | Effect |
|---|---|---|
| Language | Automatic | Automatic / Français / English (applied on reload) |
| Hover information | on | tooltip block |
| Resale market | Faction AH | or Neutral AH: its price is used and its cut deducted |
| Faction / neutral AH cut | 5% / 15% | Classic reference rules, to be confirmed on Forever |
| Minimum "worthwhile" ROI | 20% | below: "Low margin" |
| AH price considered old after | 7 days | flagged "old" |
| Amounts with coin icons | on | icons instead of "g / s / c" |
| AH analysis speed | Normal | Slow / Normal / Fast (pace only, never the volume) |
| Tooltip lines | on | every line added by the add-on can be turned off (Settings › Tooltip) |
| Ignore a resale price below N listings | 2 | isolated resale price ignored: Vendor » AH uses Auctionator history instead; AH » AH hides the row unless the other faction's benchmark corrects the profit. 0 = never |
| Click on an item | Ctrl+Alt+click | opens the Item tab; also Alt+Shift, Ctrl+Shift or off. Alt+click alone still adds to the active list |
| Ignored items | none | removed from every table with the right-click; list to restore them |

## 5. Vendor data

Three layers, most reliable first: **your own records** (every vendor window you open, reputation discount included), **Forever observations** (Efficient Games / EG Link), **reference data** (QuestieDB Forever for vendors and positions, CMaNGOS Classic for prices, not confirmed on Forever). Statuses: **Confirmed**, **To check**, **No confirmed vendor** (not a proof of absence), **Unknown**.

## 6. Calculations (copper, integers)

- AH cut = ⌈q × AH price × rate⌉. Profit = q × AH price − AH cut − vendor stack cost. ROI = profit / cost × 100.
- The deposit is not subtracted (it is refunded when the item sells); its loss can be estimated (option).
- An AH price is an observed price, not a guaranteed sale: the best possible verdict is "Potential opportunity (not guaranteed)".

## 7. Known limitations

- **Not tested in the WoW client by the tests**: they run on a simulated client. In-game behavior is checked by hand.
- Forever's AH rules (cut, deposit) are not officially confirmed: Classic values by default, adjustable.
- The Forever API is not documented by Blizzard and may change.

## 8. Sources and licenses

- Code: GPL v3, © Tarak Ben Abda (Shadsun).
- [QuestieDB](https://github.com/Questie/QuestieDB) (GPL v3), [CMaNGOS Classic DB](https://github.com/cmangos/classic-db) (GPL v3), [Efficient Games / EG Link](https://github.com/JIVESCORP/eg-link-output-wowf) (*Data from Efficient Games, licensed under CC BY 4.0*), [pfQuest](https://github.com/shagu/pfQuest) (French NPC names, MIT).
- LibStub (public domain), CallbackHandler and LibDBIcon (Ace3, BSD-style), LibDataBroker.
- Game names, icons and assets belong to Blizzard Entertainment. This project is neither affiliated with nor endorsed by Blizzard.
