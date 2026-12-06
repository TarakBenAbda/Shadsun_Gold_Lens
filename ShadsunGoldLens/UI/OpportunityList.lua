-- =============================================================================
-- Shadsun Gold Lens — UI/OpportunityList.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Liste des opportunités PNJ » HDV (acheter chez un marchand, revendre à
--      l'HDV), partagée par :
--       - l'onglet Opportunités (mode "window") : icônes Aller (TomTom) et
--         Copier (commande /tway) devant chaque objet ;
--       - le panneau de l'hôtel des ventes (mode "ah") : icône loupe.
--      Mêmes filtres, colonnes et calculs dans les deux. Prix HDV : scan du
--      marché de revente (paramètre), sinon historique Auctionator (« * »).
--      Calcul à la demande (Actualiser) et après chaque lecture des annonces.
-- EN : Shared vendor » AH opportunity list (window and AH modes).
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U, W = ns.U, ns.W
local OUI = {}
ns.OppUI = OUI

local LAYOUTS = {
    window = {
        width = 812, rows = 13, nameX = 42,
        bar = { 220, 150, 170 },
        cols = {
            { key = "name", label = "Objet", x = 42, w = 104 },
            { key = "prof", label = "Profession", x = 148, w = 76 },
            { key = "vendor", label = "Vendeur", x = 226, w = 84 },
            { key = "zone", label = "Zone", x = 312, w = 72 },
            { key = "side", label = "Fac.", x = 386, w = 32, tip = "Faction du marchand." },
            { key = "cost", label = "Achat / u.", x = 420, w = 70, right = true },
            { key = "ah", label = "HDV / u.", x = 492, w = 72, right = true, tip = "Prix du scan du marché de revente ; « * » = historique Auctionator." },
            { key = "profit", label = "Bénéfice", x = 566, w = 74, right = true, tip = "Bénéfice net par lot, commission déduite." },
            { key = "roi", label = "Rentab.", x = 642, w = 46, right = true },
            { key = "bags", label = "Sacs", x = 690, w = 32, right = true, tip = W.TIP_BAGS },
            { key = "sale", label = "Vente", x = 724, w = 32, right = true, tip = W.TIP_SALE },
            -- 0.16 : indicateurs de marché (colonnes au choix)
            { key = "where", label = "Où", w = 40, menuLabel = "Revendre à", tip = "HDV de revente, choisi par le sous-onglet PNJ » Faction ou PNJ » Neutre." },
            { key = "sales", label = "Ventes/j", w = 44, right = true, menuLabel = "Revente : ventes/j", tip = "Ventes estimées par jour à l'HDV de revente (Forever AH : annonces disparues entre deux relevés, achetées ou annulées)." },
            { key = "gainDay", label = "Gain/j", w = 56, right = true, tip = "Gain par jour estimé : bénéfice par unité × ventes par jour." },
            { key = "advice", label = "Conseil", w = 46, right = true, menuLabel = "Quantité conseillée", tip = "Quantité conseillée : environ 3 jours de ventes, pour ne pas inonder le marché (paramètre « jours de ventes »)." },
            { key = "value", label = "Valeur", w = 50, right = true, menuLabel = "Écart à l'habituel", tip = "Prix de revente comparé à la valeur habituelle de l'HDV (moyenne sur 14 jours). Orange : prix gonflé, prudence." },
        },
    },
    ah = {
        width = 730, rows = 15, nameX = 0,
        bar = { 200, 140, 150 },
        cols = {
            { key = "name", label = "Objet", x = 0, w = 106 },
            { key = "prof", label = "Profession", x = 108, w = 56 },
            { key = "vendor", label = "Vendeur", x = 166, w = 76 },
            { key = "zone", label = "Zone", x = 244, w = 60 },
            { key = "side", label = "Fac.", x = 306, w = 32, tip = "Faction du marchand." },
            { key = "cost", label = "Achat / u.", x = 340, w = 62, right = true },
            { key = "ah", label = "HDV / u.", x = 404, w = 64, right = true, tip = "Prix du scan du marché de revente ; « * » = historique Auctionator." },
            { key = "profit", label = "Bénéfice", x = 470, w = 64, right = true, tip = "Bénéfice net par lot, commission déduite." },
            { key = "roi", label = "Rentab.", x = 536, w = 44, right = true },
            { key = "bags", label = "Sacs", x = 582, w = 34, right = true, tip = W.TIP_BAGS },
            { key = "sale", label = "Vente", x = 618, w = 34, right = true, tip = W.TIP_SALE },
            { key = "where", label = "Où", w = 40, menuLabel = "Revendre à", tip = "HDV de revente, choisi par le sous-onglet PNJ » Faction ou PNJ » Neutre." },
            { key = "sales", label = "Ventes/j", w = 44, right = true, menuLabel = "Revente : ventes/j", tip = "Ventes estimées par jour à l'HDV de revente (Forever AH : annonces disparues entre deux relevés, achetées ou annulées)." },
            { key = "gainDay", label = "Gain/j", w = 56, right = true, tip = "Gain par jour estimé : bénéfice par unité × ventes par jour." },
            { key = "advice", label = "Conseil", w = 44, right = true, menuLabel = "Quantité conseillée", tip = "Quantité conseillée : environ 3 jours de ventes, pour ne pas inonder le marché (paramètre « jours de ventes »)." },
            { key = "value", label = "Valeur", w = 48, right = true, menuLabel = "Écart à l'habituel", tip = "Prix de revente comparé à la valeur habituelle de l'HDV (moyenne sur 14 jours). Orange : prix gonflé, prudence." },
        },
    },
}


-- 0.20 : bloc de prix commun (PNJ ; prix, qté, ventes/j des trois HDV), niveaux et métier
for _, l in pairs(LAYOUTS) do
    ns.TK.AddCommonCols(l.cols)
    ns.TK.MarkMoney(l.cols, { "cost", "ah", "profit", "gainDay" })
    for _, c in ipairs(l.cols) do
        if c.key == "side" then
            c.enum = { { "A", "Alliance" }, { "H", "Horde" }, { "N", "Neutre" } }
        elseif c.key == "where" then
            c.enum = { { "A", "HDV Alliance" }, { "H", "HDV Horde" }, { "N", "HDV neutre" } }
        end
    end
end

-- Ordre d'affichage : pour chaque HDV, prix puis quantité puis ventes par jour (0.19)
local ORDER = { name = 1, prof = 2, vendor = 3, zone = 4, side = 5, cost = 6, where = 7, ah = 8, sales = 8.2, profit = 9, roi = 10,
    gainDay = 12, advice = 13, value = 14, bags = 15, sale = 16 }
for k, v in pairs(ns.TK.BLOCK_ORDER) do ORDER[k] = v end
for k, v in pairs(ns.TK.ITEM_ORDER) do ORDER[k] = v end
for _, l in pairs(LAYOUTS) do
    for _, c in ipairs(l.cols) do
        c.order = ORDER[c.key]
        if c.key == "name" then c.flex = true end
    end
end
-- 0.22 : colonnes rangées par rôle — PNJ (achat, marchand, zone), revente
-- (prix, qté, ventes/j de l'HDV de revente), puis gains. getDest() : "A"|"H"|"N".
function OUI.MakePresets(getDest)
    return {
        { "ess", "Essentiel", { "name", "cost", "vendor", "ah", "profit", "roi" } },
        { "std", "Standard", function() return { "name", "cost", "vendor", "zone", "ah", "q" .. getDest(), "sales", "profit", "roi", "gainDay", "advice" } end },
        { "fast", "Revente rapide", function() return { "name", "cost", "vendor", "ah", "q" .. getDest(), "sales", "profit", "gainDay", "advice", "value" } end },
        { "all", "Complet" },
    }
end
OUI.PRESETS = OUI.MakePresets(function() return "A" end)

-- HDV de revente conseillé : parmi votre HDV de faction et le neutre (ceux où
-- vous pouvez vendre), celui au meilleur gain par jour. Sans vitesse de vente
-- connue pour tous les candidats : votre marché de revente (paramètre).
-- Returns key, unit, ageDays, profit/lot result, sales/day, candidates.
-- Prix unitaire à l'HDV neutre (scan récent), indépendamment du sous-onglet (0.18.1).
-- Lowest neutral AH unit price from a fresh scan, whatever the sub-tab.
function OUI.NeutralUnit(id)
    local MK = ns.Market
    local snap = MK.Snap("N")
    local unit = snap and MK.Item(snap, id)
    if not unit then return nil end
    local isnap = MK.ItemSnap(snap, id)
    if isnap and MK.IsStale(isnap.time) then return nil end
    return unit
end

function OUI.BestResale(id, offer, info)
    local MK, E = ns.Market, ns.Economy
    if not offer or offer.ext or not offer.price or offer.price <= 0 then return nil end
    local cands, allSpd = {}, true
    local seen = {}
    for _, key in ipairs({ MK.PlayerKey(), "N" }) do
        if not seen[key] then
            seen[key] = true
            local snap = MK.Snap(key)
            local unit = snap and MK.Item(snap, id)
            local t = unit and MK.ItemSnap(snap, id).time
            if unit and not MK.IsStale(t) then
                local r = E.Evaluate(id, offer, unit, MK.AgeDays(t), info, MK.Rate(key))
                local spd = MK.Stats(snap, id)
                if not spd then allSpd = false end
                if r then
                    local perUnit = r.profit / (offer.qty or 1)
                    cands[#cands + 1] = { key = key, unit = unit, age = MK.AgeDays(t), r = r, spd = spd,
                        gday = spd and perUnit * spd or nil }
                end
            end
        end
    end
    if #cands == 0 then return nil, cands end
    local best
    if allSpd then
        for _, c in ipairs(cands) do if not best or c.gday > best.gday then best = c end end
    else
        local sk = MK.SellKey()
        for _, c in ipairs(cands) do if c.key == sk then best = c end end
    end
    return best, cands
end

function OUI.Build(parent, mode)
    local layout = LAYOUTS[mode] or LAYOUTS.window
    local cols = layout.cols
    local C, P, E = ns.Catalog, ns.Prices, ns.Economy
    local page = CreateFrame("Frame", nil, parent)
    page:SetSize(layout.width, 162 + layout.rows * 20)
    -- side, excl : sélection multiple (nil = tout, sinon {valeur=true}) (0.19)
    local f = { side = nil, excl = nil, ah = "with", zone = "all", status = "all",
        maxCost = nil, minProfit = nil, minROI = nil, onlyProfit = true }
    local extra = ns.TK.NewExtra(true)   -- niveau requis, métier, objets liés (masqués par défaut)
    local filt = ns.Filters.New()
    local rows = {}
    local list, header
    local computed = false

    -- --- Sens (0.18) : PNJ » Faction / PNJ » Neutre ---------------------------
    -- Resale AH chosen per sub-tab, like AH » AH (instead of a per-row choice).
    local function destKey() return f.dest == "N" and "N" or ns.Market.PlayerKey() end
    f.dest = ns.settings.opportunities.dest
    if f.dest ~= "F" and f.dest ~= "N" then f.dest = (ns.settings.economy.market == "neutral") and "N" or "F" end
    local dests = W.Segmented(page, {
        { "F", TR("PNJ » Faction"), TR("Acheter chez un marchand, revendre à l'HDV de votre faction (commission 5 %).") },
        { "N", TR("PNJ » Neutre"), TR("Acheter chez un marchand, revendre à l'HDV neutre (commission 15 %).") },
    }, function() return f.dest end, function(v) f.dest = v; ns.settings.opportunities.dest = v; page.columns.Apply(); page.Compute() end, { 130, 130 })
    dests:SetPoint("TOPLEFT", 0, 0)
    page.destinations = dests
    page.DestKey = destKey
    local destHint = W.Text(page, "GameFontDisableSmall", "", "LEFT", layout.width - 574)   -- jusqu'au bouton « Filtres »
    destHint:SetPoint("LEFT", dests, "RIGHT", 12, 0)
    destHint:SetWordWrap(false)

    -- --- Filtres / filters ---------------------------------------------------
    local function cycle(prefix, w, opts, key)
        return W.Cycle(page, w, prefix, opts, function() return f[key] end, function(v) f[key] = v; page.Compute() end)
    end
    local fbar = ns.Filters.Bar(page, filt, function() page.Compute() end, layout.bar)
    fbar:SetPoint("TOPLEFT", 0, -28)
    page.filters = fbar
    local function multi(prefix, w, opts, key, allText, tip)
        return W.MultiDropdown(page, w, prefix, opts, function() return f[key] end, function(set) f[key] = set; page.Compute() end, tip, allText)
    end
    local side = multi(TR("Vendeur : "), mode == "ah" and 196 or 200, { { "mine", TR("Accessible pour moi") },
        { "A", "Alliance", U.colors.alliance }, { "H", "Horde", U.colors.horde }, { "N", "Neutre", U.colors.neutral } }, "side",
        TR("Toutes factions"), TR("Faction du marchand : plusieurs choix possibles."))
    side:SetPoint("TOPRIGHT", -14, -28)
    local y2 = -56
    local excl = multi(TR("Exclusivité : "), mode == "ah" and 180 or 200, { { "A", TR("Alliance seule") }, { "H", TR("Horde seule") }, { "BOTH", TR("Deux factions") } }, "excl",
        TR("Toutes"), TR("Factions qui peuvent acheter l'objet chez un marchand : plusieurs choix possibles."))
    excl:SetPoint("TOPLEFT", 0, y2)
    local ahc = cycle(TR("HDV : "), mode == "ah" and 140 or 150, { { "with", TR("Avec prix") }, { "all", "Tous" }, { "without", TR("Sans prix") } }, "ah")
    ahc:SetPoint("LEFT", excl, "RIGHT", 6, 0)
    local zone = cycle(TR("Zone : "), mode == "ah" and 160 or 170, { { "all", "Toutes" }, { "here", TR("Zone actuelle") } }, "zone")
    zone:SetPoint("LEFT", ahc, "RIGHT", 6, 0)
    local status = cycle(TR("Données : "), mode == "ah" and 170 or 180, { { "all", "Toutes" }, { "CONFIRMED", TR("Confirmées") }, { "REFERENCE", TR("À vérifier") } }, "status")
    status:SetPoint("LEFT", zone, "RIGHT", 6, 0)

    page.sideFilter, page.exclFilter = side, excl
    local y3 = -84
    local function numEdit(label, key, anchor, w)
        local fs = W.Text(page, "GameFontNormalSmall", label)
        if anchor then fs:SetPoint("LEFT", anchor, "RIGHT", 16, 0) else fs:SetPoint("TOPLEFT", 0, y3 - 4) end
        local e = W.Edit(page, w or 46, function(self) f[key] = U.ParseNumber(self:GetText()); if computed then page.Compute() end end)
        e:SetPoint("LEFT", fs, "RIGHT", 8, 0)
        return e
    end
    local e1 = numEdit(TR("Achat max (po) :"), "maxCost")
    local e2 = numEdit(TR("Bénéfice min (po) :"), "minProfit", e1)
    local e3 = numEdit(TR("Rentab. min (%) :"), "minROI", e2)
    local chk = W.Check(page, TR("Bénéfice > 0"), function() return f.onlyProfit end, function(v) f.onlyProfit = v; page.Compute() end)
    chk:SetPoint("LEFT", e3, "RIGHT", 16, 0)
    local summary = W.Text(page, "GameFontHighlightSmall", TR("Cliquez sur « Actualiser » pour calculer."), "LEFT", layout.width - 10)
    page.summary = summary
    summary:SetPoint("TOPLEFT", 0, -110)
    summary:SetWordWrap(false)

    -- --- Tri sur trois niveaux (0.19) / three-level sort ------------------------------
    local TEXT_KEYS = { name = true, vendor = true, zone = true, prof = true, where = true, profReq = true }
    if not (ns.settings.sorts and ns.settings.sorts.opp) then
        ns.settings.sorts = ns.settings.sorts or {}
        ns.settings.sorts.opp = { { ns.settings.opportunities.sortKey or "profit", ns.settings.opportunities.sortDesc ~= false } }
    end
    local sorter = ns.TK.Sorter("opp", { default = { "profit", true }, text = TEXT_KEYS })
    page.sorter = sorter
    local function sortRows()
        sorter.Sort(rows)
        header:Update(sorter.Keys())
    end
    -- Colonnes au choix (mémorisées séparément pour la fenêtre et le panneau de l'HDV)
    local cs = W.ColumnSet("opp_" .. (mode == "ah" and "ah" or "window"), cols, { width = layout.width - 14,
        locked = { name = true, profit = true }, presets = OUI.MakePresets(function() return destKey() end), default = "std", iconPad = 20,
        defaultOrder = function()
            local k = destKey()
            return ns.TK.Keys("name", "prof", "cost", "vendor", "zone", "side", "pnjBuy", "pnjSell", "where", "ah", "p" .. k, "q" .. k, "sales", "s" .. k,
                "profit", "roi", "gainDay", "advice", "value", "bags", "sale")
        end,
        bands = function()
            local TK, k = ns.TK, destKey()
            local map = TK.Band({}, TK.RoleBand("PNJ"), { "cost", "vendor", "zone", "side", "pnjBuy", "pnjSell" })
            return TK.Band(map, TK.RoleBand("Revente", k), TK.Keys("where", "ah", "sales", TK.HdvKeys(k)))
        end })
    page.columns = cs
    cs.sorter = sorter
    cs.onSort = function() sortRows(); list:SetData(rows, true) end
    local cf = ns.TK.ColFilters("opp_" .. (mode == "ah" and "ah" or "window"), cols, sorter.opts.get)
    page.colFilters = cf
    header = W.Header(page, cols, -142, layout.width - 14, function(key, shift)
        sorter.Click(key, shift)
        ns.settings.opportunities.sortKey, ns.settings.opportunities.sortDesc = sorter.Primary()
        sortRows()
        list:SetData(rows, true)
    end, function(anchor) cs.Menu(anchor) end)
    page.header = header
    page.SortBy = function(key, desc) sorter.Set(key, desc); sortRows(); list:SetData(rows, true) end
    ns.TK.SortResetButton(header, sorter, function() sortRows(); list:SetData(rows, true) end)
    page.BindColFilters = function()
        ns.TK.BindFilters(header, list, cf, cs, sorter, function() if computed then page.Compute() else sortRows(); list:SetData(rows, true) end end)
    end

    -- --- Tableau / table ---------------------------------------------------------
    list = W.List(page, layout.width, {
        rows = layout.rows, rowHeight = 20,
        empty = TR("Cliquez sur « Actualiser » pour calculer les opportunités."),
        create = function(row)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(16, 16)
            row.icon:SetPoint("LEFT", layout.nameX, 0)
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.cells = {}
            for i, c in ipairs(cols) do
                local fs = W.Text(row, "GameFontHighlightSmall", "", c.right and "RIGHT" or "LEFT", i == 1 and (c.w - 20) or c.w)
                fs:SetPoint("LEFT", i == 1 and (c.x + 20) or c.x, 0)
                fs:SetWordWrap(false)
                row.cells[i] = fs
            end
            if mode == "ah" then
                row.search = W.IconButton(row, W.ICON_SEARCH, TR("Rechercher dans l'HDV"),
                    TR("Lance la recherche de l'objet dans l'hôtel des ventes (Auctionator si présent)."), function(self)
                        local _, msg = ns.Arbitrage.Search(self:GetParent().data.id)
                        U.Print(msg)
                    end, 18, false)
                row.search:SetPoint("RIGHT", -2, 0)
                row.add = W.AddButton(row, function(self) return self:GetParent().data.id end)
                row.add:SetPoint("RIGHT", -22, 0)
            else
                row.add = W.AddButton(row, function(self) return self:GetParent().data.id end)
                row.add:SetPoint("RIGHT", -2, 0)
                row.go = W.IconButton(row, W.ICON_MAP, "Aller", TR("Place un point TomTom vers le marchand (repère de la carte si TomTom est absent)."), function(self)
                    local d = self:GetParent().data
                    local _, msg = ns.Navigation.AddWaypoint(d.offer, d.name)
                    U.Print(msg)
                end, 18)
                row.go:SetPoint("LEFT", 0, 0)
                row.copy = W.IconButton(row, W.ICON_COPY, TR("Copier la commande /tway"), TR("Ouvre la commande déjà sélectionnée : Ctrl+C, puis collez-la dans le chat."), function(self)
                    local d = self:GetParent().data
                    local cmd = ns.Navigation.Command(d.offer)
                    if cmd then ns.UI.ShowCopyLine(cmd) else U.Print(ns.L.NAV_CMD_NONE) end
                end, 18)
                row.copy:SetPoint("LEFT", 20, 0)
            end
            -- Clic : fiche ; clic droit : menu. Infobulle de l'objet sur l'icône seulement (0.19).
            ns.TK.RowClick(row, function(self) ns.UI.ShowItem(self.data.id) end)
            ns.TK.IconTip(row, function(self)
                GameTooltip:SetOwner(self.tipOwner, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(self.data.id)
                OUI.AddResaleLines(self.data)
                GameTooltip:Show()
            end)
        end,
        update = function(row, d)
            local info = U.ItemInfo(d.id)
            if info then d.name = info.name else U.RequestItem(d.id) end
            local inst = U.ItemInstant(d.id)
            row.icon:SetTexture((info and info.icon) or (inst and inst.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
            local cells = row.cells
            cells[1]:SetText(U.QualityName(d.id, d.name) or d.name)
            cells[2]:SetText(d.prof or "")
            cells[3]:SetText(d.vendor)
            cells[4]:SetText(d.zone or "?")
            cells[5]:SetText(U.SideText(d.side))
            cells[6]:SetText(d.cost and U.MoneyShort(d.cost) or "-")
            if d.ah then
                cells[7]:SetText(U.MoneyShort(d.ah) .. (d.source == "LIVE" and "" or U.Color(U.colors.warn, "*")))
            else
                cells[7]:SetText(U.Color(U.colors.dim, "-"))
            end
            if d.profit then
                local col = d.profit > 0 and U.colors.good or U.colors.bad
                cells[8]:SetText(U.Color(col, U.MoneyShort(d.profit, true, true)))
                cells[9]:SetText(U.Color(col, U.PercentShort(d.roi)))
            else
                cells[8]:SetText(U.Color(U.colors.dim, "-"))
                cells[9]:SetText(U.Color(U.colors.dim, "-"))
            end
            cells[10]:SetText(W.BagsText(d))
            cells[11]:SetText(W.SaleText(d))
            local MK = ns.Market
            cells[12]:SetText(d.where and MK.ColorLabel(d.where, true):gsub("^HDV ", "") or U.Color(U.colors.dim, "-"))
            cells[13]:SetText(d.sales and MK.SalesNum(d.sales) or U.Color(U.colors.dim, "-"))
            cells[14]:SetText(d.gainDay and U.Color(d.gainDay > 0 and U.colors.good or U.colors.bad, U.MoneyShort(math.floor(d.gainDay + 0.5), true, true))
                or U.Color(U.colors.dim, "-"))
            cells[15]:SetText(d.advice and tostring(d.advice) or U.Color(U.colors.dim, "-"))
            cells[16]:SetText(d.value and MK.DeltaText(d.value, true) or U.Color(U.colors.dim, "-"))
            for i, c in ipairs(cols) do if c.fmt and not c.hidden then cells[i]:SetText(c.fmt(d)) end end
            -- Loupe : seulement quand l'HDV est ouvert (0.19)
            if row.search then row.search:SetShown(ns.Arbitrage.ahOpen and true or false) end
            if row.go then
                local valid = ns.Navigation.Validate(d.offer) and true or false
                row.go:SetUsable(valid)
                row.copy:SetUsable(valid)
            end
        end,
    })
    list:SetPoint("TOPLEFT", 0, -162)
    page.list = list
    cs.Bind(header, list, 20)
    page.BindColFilters()
    cs.Apply()

    -- --- Calcul / computation ---------------------------------------------------
    function page.Compute()
        computed = true
        wipe(rows)
        local playerMap = C.PlayerMap()
        local counted, withAH, live = 0, 0, 0
        local INV = ns.Inventory
        local dk = destKey()
        local _, destPct = ns.Market.Rate(dk)
        destHint:SetText(TR("Revente : %s (%s %%)", ns.Market.Label(dk), tostring(destPct)))
        for _, id in ipairs(C.AllItemIDs()) do
            local view = C.GetView(id)
            local best = view.best
            if best then
                local ok = not ns.TK.IsIgnored(id)
                if ok and f.side then
                    ok = (f.side.mine and best.accessible) and true or false
                    if not ok then
                        for _, o in ipairs(view.offers) do if f.side[o.side] then ok = true; break end end
                    end
                end
                if ok and f.excl and not f.excl[view.excl.code] then ok = false end
                if ok and f.zone == "here" and best.map ~= playerMap then ok = false end
                if ok and f.status ~= "all" and view.status ~= f.status then ok = false end
                if ok and not ns.Filters.Match(filt, id) then ok = false end
                if ok then
                    counted = counted + 1
                    local info = U.ItemInfo(id)
                    local instant = U.ItemInstant(id)
                    local isRecipe = instant and instant.classID == U.RECIPE_CLASS
                    local price, age, pstate = P.Best(id, info and info.link)
                    -- HDV de revente fixé par le sous-onglet (0.18) ; les deux HDV restent
                    -- comparés dans l'infobulle. Sans prix relevé pour cet HDV : historique
                    -- Auctionator (HDV de faction) seulement.
                    local _, cands = OUI.BestResale(id, best, info)
                    local rs
                    for _, c in ipairs(cands or {}) do if c.key == dk then rs = c end end
                    local where, rate = dk, ns.Market.Rate(dk)
                    -- Quantité et ventes par jour des HDV de revente et neutre (0.19)
                    local MKt = ns.Market
                    local dSnap = MKt.Snap(dk)
                    local _, dQty = MKt.Item(dSnap, id)
                    -- Prix de revente isolé (0.19) : porté par trop peu d'annonces, il est ignoré
                    -- (historique Auctionator à la place, s'il existe).
                    local minRq = ns.DB.Num("economy", "minResaleQty") or 0
                    if rs and minRq > 0 and (dQty or 0) < minRq then
                        rs = nil
                        price, age, pstate = P.Best(id, info and info.link)
                    end
                    if rs then
                        price, age, pstate = rs.unit, rs.age, "LIVE"
                    elseif pstate == "LIVE" or dk == "N" then
                        price, age, pstate = nil, nil, "NONE"
                    end
                    if price then withAH = withAH + 1 end
                    local r = E.Evaluate(id, best, price, age, info, rate)
                    local unit = (not best.ext and best.price > 0) and math.floor(best.price / best.qty + 0.5) or nil
                    local d = {
                        id = id, name = (info and info.name) or ns.Data.names[id] or (TR("Objet n° ") .. id),
                        prof = isRecipe and U.SubClassName(instant.classID, instant.subClassID) or (instant and U.ClassName(instant.classID)),
                        vendor = best.name, zone = U.MapName(best.map), side = best.side, offer = best,
                        cost = unit, ah = price, age = age, source = pstate,
                        profit = r and r.profit, roi = r and r.roi, status = view.status,
                        where = where, cands = cands,
                    }
                    ns.TK.FillItem(d)
                    if rs then
                        d.sales = rs.spd
                        d.gainDay = (rs.spd and r) and (r.profit / (best.qty or 1)) * rs.spd or nil
                        d.advice = ns.Market.Advice(rs.spd)
                        local _, usual = ns.Market.KeyStats(rs.key, id)
                        d.value = ns.Market.ValueDelta(rs.unit, usual)
                    end
                    INV.Stock(d)
                    local keep = ns.TK.MatchExtra(extra, d)
                    if f.ah == "with" and not price then keep = false end
                    if f.ah == "without" and price then keep = false end
                    if keep and f.onlyProfit and not (r and r.profit > 0) then keep = false end
                    if keep and f.maxCost and (not unit or unit > f.maxCost * 10000) then keep = false end
                    if keep and f.minProfit and (not r or r.profit < f.minProfit * 10000) then keep = false end
                    if keep and f.minROI and (not r or (r.roi or -1e9) < f.minROI) then keep = false end
                    if keep then
                        rows[#rows + 1] = d
                        if pstate == "LIVE" then live = live + 1 end
                    end
                end
            end
        end
        sortRows()
        list:SetEmptyText(counted == 0 and TR("Aucun objet ne correspond à ces filtres.")
            or (withAH == 0 and TR("Aucun prix HDV connu : lisez les annonces à l'HDV (scan complet)\nou effectuez un scan Auctionator.")
            or TR("Aucune opportunité avec ces filtres.")))
        list:SetData(rows, true)
        local MK = ns.Market
        local sell = dk
        local snap = MK.Snap(sell)
        local state = P.State()
        summary:SetText(string.format(TR("%s · %d objets filtrés · %d avec prix HDV · %d d'après %s%s"),
            U.Color(U.colors.title, #rows .. TR(" ligne(s)")), counted, withAH, live,
            MK.ColorLabel(sell) .. (snap and U.Color(U.colors.dim, " (" .. MK.SourceText(snap) .. ")") or U.Color(U.colors.dim, TR(" (aucun)"))),
            state == "OK" and "" or TR(" · Auctionator indisponible")) .. (MK.StatsNote(sell) ~= "" and (" · " .. MK.StatsNote(sell):gsub(" · $", "")) or "")
            .. cf.Note(#list.data))
    end

    local refreshBtn = W.Button(page, "Actualiser", 100, 22, function() page.Compute() end)
    refreshBtn:SetPoint("TOPRIGHT", -14, 0)
    page.refreshButton = refreshBtn
    local colBtn = cs.Button(page)
    colBtn:SetPoint("RIGHT", refreshBtn, "LEFT", -6, 0)
    page.columnsButton = colBtn
    local extraBtn = ns.TK.ExtraButton(page, extra, function() if computed then page.Compute() end end)
    extraBtn:SetPoint("RIGHT", colBtn, "LEFT", -6, 0)
    page.extraButton = extraBtn
    page.extra = extra

    -- Possédé : mis à jour quand les sacs changent (tri par « Poss. » exact).
    local function updateOwned()
        if not page:IsVisible() or #rows == 0 then return end
        ns.Inventory.StockAll(rows)
        if sorter.Has("bags") or sorter.Has("sale") then sortRows() end
        list:SetData(rows, true)
    end
    ns.RegisterEvent("BAG_UPDATE_DELAYED", updateOwned)
    ns.On("INVENTORY_CHANGED", updateOwned)
    ns.On("AUCTIONS_CHANGED", updateOwned)
    -- Noms en cours de chargement (limité, sans recalcul).
    local pendingRefresh = false
    ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function()
        if not page:IsVisible() or pendingRefresh then return end
        pendingRefresh = true
        C_Timer.After(0.5, function() pendingRefresh = false; if page:IsVisible() then list:Refresh() end end)
    end)
    -- Recalcul après une lecture complète des annonces (pas à chaque info reçue).
    ns.On("ARBITRAGE_CHANGED", function(reason)
        if reason == nil and computed and page:IsVisible() and not ns.Arbitrage.processing then page.Compute() end
    end)
    ns.On("SETTINGS_CHANGED", function() if computed and page:IsVisible() then page.Compute() end end)
    -- Objets ignorés ou rétablis (rare) : recalcul, même si la liste est cachée.
    ns.On("IGNORED_CHANGED", function() if computed then page.Compute() end end)
    page.Rows = function() return rows end
    sortRows()
    return page
end

-- Infobulle d'une ligne : revente conseillée et comparaison des HDV (0.16)
function OUI.AddResaleLines(d)
    if not d or not d.cands or #d.cands == 0 then return end
    local MK = ns.Market
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(TR("Revente (gain par jour = bénéfice par unité × ventes par jour)"), 1, 0.82, 0)
    for _, c in ipairs(d.cands) do
        local per = c.r.profit / ((d.offer and d.offer.qty) or 1)
        local left = MK.ColorLabel(c.key) .. (c.key == d.where and U.Color(U.colors.good, TR("  (revente)")) or "")
        local right = U.Money(c.unit, true) .. "  " .. MK.SalesText(c.spd)
            .. (c.gday and ("  ·  " .. U.Money(math.floor(c.gday + 0.5), true, true) .. TR("/j")) or "")
        GameTooltip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1)
        if per <= 0 then GameTooltip:AddLine(TR("   pas rentable à cet HDV"), 0.6, 0.6, 0.6) end
    end
    if d.advice then GameTooltip:AddLine(TR("Quantité conseillée : ") .. d.advice .. TR(" (environ ") ..
        (ns.DB.Num("economy", "adviceDays") or 3) .. TR(" jours de ventes)"), 1, 1, 1) end
    if d.value then GameTooltip:AddLine(TR("Prix de revente : ") .. MK.DeltaText(d.value), 1, 1, 1) end
end
