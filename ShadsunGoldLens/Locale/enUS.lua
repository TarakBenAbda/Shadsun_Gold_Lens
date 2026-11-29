-- =============================================================================
-- Shadsun Gold Lens — Locale/enUS.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Langue de l'interface et traductions anglaises.
--      Détection : client du jeu en français (frFR) → français ; toute autre
--      langue → anglais. Réglage manuel : ns.settings.language = "auto" | "fr" | "en"
--      (Paramètres → Langue, ou /sgl lang en|fr|auto), appliqué au rechargement.
--      Le français reste la langue de référence : ns.T("texte français") renvoie
--      la traduction anglaise si elle existe, sinon le texte français (jamais
--      d'erreur ni de trou). Les clés ns.L (Locale/frFR.lua) sont remplacées par
--      L_EN au chargement des réglages.
-- EN : UI language and English translations.
--      Detection: French game client (frFR) → French; any other language →
--      English. Manual setting: ns.settings.language = "auto" | "fr" | "en"
--      (Settings → Language, or /sgl lang en|fr|auto), applied on reload.
--      French stays the source language: ns.T("French text") returns the English
--      translation when there is one, else the French text (never an error).
--      ns.L keys (Locale/frFR.lua) are replaced by L_EN once settings load.
-- =============================================================================
local _, ns = ...

ns.LANGS = { "auto", "fr", "en" }
-- Nom de chaque choix dans sa propre langue / each choice named in its own language
ns.LANG_LABELS = { auto = "Automatique / Automatic", fr = "Français", en = "English" }

local resolved   -- langue retenue (mise en cache une fois les réglages chargés)

-- Langue du client : "fr" pour un client français, sinon "en".
function ns.ClientLang()
    local loc = GetLocale and GetLocale() or "enUS"
    return (loc == "frFR") and "fr" or "en"
end

-- Langue de l'interface : réglage manuel, sinon langue du client.
function ns.Lang()
    if resolved then return resolved end
    local pref = ns.settings and ns.settings.language
    local lang = (pref == "fr" or pref == "en") and pref or ns.ClientLang()
    if ns.settings then resolved = lang end
    return lang
end

-- Oublie la langue en cache (tests ; en jeu, le changement passe par /reload).
function ns.ResetLang() resolved = nil end

-- Traduction d'un texte français ; « ... » : arguments de string.format.
-- Translation of a French string; "..." : string.format arguments.
function ns.T(text, ...)
    if type(text) ~= "string" then return text end
    local out = text
    if ns.Lang() == "en" then out = ns.EN[text] or text end
    if select("#", ...) > 0 then return string.format(out, ...) end
    return out
end

-- Appelé par Database une fois les réglages chargés : clés ns.L en anglais.
-- Called by Database once settings are loaded: ns.L keys in English.
function ns.ApplyLanguage()
    resolved = nil
    if ns.Lang() ~= "en" then return end
    for k, v in pairs(ns.L_EN) do ns.L[k] = v end
end

-- -----------------------------------------------------------------------------
-- Clés ns.L en anglais / ns.L keys in English
-- Lexique : HDV → AH, PNJ → vendor, neutre → neutral, rentabilité → ROI.
-- -----------------------------------------------------------------------------
ns.L_EN = {
    -- Infobulle / tooltip
    BUY = "Vendor buy",
    SELL = "Vendor sell",
    AH = "AH",
    AH_LIVE = "%s's listings · %s on sale",
    AH_VARIANTS = "AH price unavailable — read the listings (full scan).",
    OWNED = "Owned",
    ON_SALE = "On sale",
    LIST = "List",
    MARKET_DETAIL = "%s on sale · %s",
    MARKET_FROM = "from ",
    MARKET_VARIANTS = "variants only",
    PROFIT = "Net profit",
    ROI = "ROI",
    BREAKEVEN = "AH break-even / u.",
    MARGIN = "Margin on sale price",
    VENDOR = "Vendor",
    OTHERS = "+%d more",
    PROFESSION = "Profession",
    USED_IN = "Profession",
    RECIPE_TEACHES = "Teaches",
    ITEM_ID = "Item #%d",
    SOLD_BY_LOT = " / stack of %d",
    UNSELLABLE = "Cannot be sold",
    UNKNOWN_YET = "loading…",
    EXTCOST = "Currency or item required",
    PRICE_UNKNOWN = "Unknown price",
    AH_NONE = "AH price unavailable — run an Auctionator scan.",
    AH_NO_ADDON = "Auctionator missing — AH price unavailable",
    AH_NOT_READY = "Auctionator not ready yet",
    AH_TODAY = "today",
    AH_AGE = "%d d ago",
    AH_STALE = "old",
    CALC_IMPOSSIBLE = "Cannot calculate",
    REASON_NO_VENDOR = "no reliable vendor buy price",
    REASON_NO_AH = "no AH price",
    REASON_EXTCOST = "bought with currency or items",
    REASON_BOUND = "bound item — cannot be resold at the AH",
    REASON_NO_PRICE = "unknown buy price",
    VERDICT_GOOD = "Potential opportunity (not guaranteed)",
    VERDICT_LOW = "Low margin",
    VERDICT_BAD = "Not profitable",
    VERDICT_STALE = "old AH price",
    NO_VENDOR_KNOWN = "No known vendor in the sources (not final)",
    NO_DATA = "Information unavailable (item not in the databases)",
    REVERSE = "Vendor resale (AH » Vendor)",
    REVERSE_LIVE = "+%s / u. · %d u. at %s (listings)",
    REVERSE_HIST = "+%s / u. if bought at %s (last scan)",
    SHIFT_HINT = "Shift: details · /sgl: window",
    -- Statuts / statuses
    STATUS_CONFIRMED = "Sold by a confirmed vendor",
    STATUS_REFERENCE = "To be checked",
    STATUS_NONE = "No confirmed vendor",
    STATUS_NODATA = "Information unavailable",
    STATUS_SHORT_CONFIRMED = "Confirmed",
    STATUS_SHORT_REFERENCE = "To check",
    STATUS_SHORT_NONE = "No known vendor",
    STATUS_SHORT_NODATA = "Unknown",
    -- Sources
    SRC_PERSONAL = "Seen by you on %s (%s)",
    SRC_EG = "Seen on Forever (EG Link)",
    SRC_REF = "QuestieDB / CMaNGOS Classic reference — not confirmed on Forever",
    SRC_WEB = "Community web source (Zephras / Forever Codex)",
    SRC_MANUAL = "Checked manual entry",
    PRICE_FOREVER = "Forever price differs from Classic",
    PRICE_UNCERTAIN = "observed price, reputation discount possible",
    PRICE_DISCOUNT_SEEN = "seen at %s (reputation discount)",
    -- Factions
    SIDE_A = "Alliance",
    SIDE_H = "Horde",
    SIDE_N = "Neutral",
    SIDE_U = "Unknown faction",
    ENEMY = "opposite faction",
    EXCL_A = "Alliance vendors only",
    EXCL_H = "Horde vendors only",
    EXCL_BOTH = "Available to both factions",
    EXCL_UNKNOWN = "Faction access uncertain",
    CONF_HIGH = "high confidence",
    CONF_MED = "medium confidence",
    CONF_LOW = "low confidence",
    ARBITRAGE_OWN = "Arbitrage: resale to the other faction through the neutral AH",
    ARBITRAGE_ENEMY = "Other faction only: hard for you to reach",
    -- Conditions
    COND_REP = "Reputation required",
    COND_EVENT = "Seasonal event",
    COND_OTHER = "Purchase condition",
    COND_REF = " (CMaNGOS ref. #%d, to be checked)",
    LIMITED = "Limited stock",
    UNLIMITED = "Unlimited stock",
    UNAVAILABLE = "Unavailable during your visit",
    MOVES = "Changing position (wanders or patrols)",
    NOPOS = "Unknown position (instance or missing data)",
    ZONE_UNKNOWN = "Unknown zone",
    -- Navigation
    NAV_TOMTOM = "TomTom",
    NAV_MAP = "Map",
    NAV_ADDED = "Waypoint added: %s",
    NAV_NATIVE = "Pin placed on the map (TomTom missing): %s",
    NAV_NO_COORDS = "Cannot navigate: unknown coordinates for this vendor.",
    NAV_BAD_MAP = "Cannot navigate: invalid map ID on this client.",
    NAV_COMBAT = "Opens the map after combat.",
    NAV_CMD = "TomTom command (Ctrl+C to copy)",
    NAV_CMD_NONE = "Command unavailable: unreliable coordinates.",
    NAV_MOVES_WARN = "Warning: this vendor moves around; approximate position.",
}

-- -----------------------------------------------------------------------------
-- Textes français → anglais (ns.T) / French strings → English (ns.T)
-- Étape 1 : onglets, sous-onglets, en-tête de fenêtre, réglage de langue,
-- aides des en-têtes de colonnes. Le reste est traduit à l'étape 2.
-- -----------------------------------------------------------------------------
ns.EN = {
    -- Onglets / tabs
    ["Objet"] = "Item",
    ["Listes"] = "Lists",
    ["Opportunités"] = "Opportunities",
    ["Marchés"] = "Markets",
    ["Paramètres"] = "Settings",
    ["Base & diagnostic"] = "Database & diagnostics",
    -- Sous-onglets / sub-tabs
    ["PNJ » HDV"] = "Vendor » AH",
    ["HDV » PNJ"] = "AH » Vendor",
    ["HDV » HDV"] = "AH » AH",
    ["Acheter chez un marchand, revendre à l'HDV."] = "Buy from a vendor, resell at the AH.",
    ["Acheter à l'HDV, revendre à un marchand (prix de rachat du jeu)."] =
        "Buy at the AH, sell to a vendor (the game's buyback price).",
    ["Acheter sur un HDV, revendre sur un autre HDV du serveur, d'après vos scans."] =
        "Buy at one AH, resell at another AH of the realm, based on your scans.",
    -- Fenêtre / window
    ["Taille"] = "Size",
    ["Actualiser"] = "Refresh",
    ["Colonnes"] = "Columns",
    ["Cliquez pour trier."] = "Click to sort.",
    ["Clic droit : choisir les colonnes."] = "Right-click: choose columns.",
    -- Langue / language
    ["Langue"] = "Language",
    ["Langue de l'interface"] = "Interface language",
    ["Automatique : français si le jeu est en français, anglais sinon. Le changement s'applique au rechargement de l'interface."] =
        "Automatic: French if the game is in French, English otherwise. The change applies when the interface reloads.",
    ["Appliquer (recharger)"] = "Apply (reload)",
    ["Recharge l'interface du jeu (/reload) pour appliquer la langue choisie."] =
        "Reloads the game interface (/reload) to apply the chosen language.",
    ["langue : %s — rechargement de l'interface…"] = "language: %s — reloading the interface…",
    ["usage : /sgl lang fr | en | auto"] = "usage: /sgl lang fr | en | auto",
}
