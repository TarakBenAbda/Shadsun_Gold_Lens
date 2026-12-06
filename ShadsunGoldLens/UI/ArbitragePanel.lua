-- =============================================================================
-- Shadsun Gold Lens — UI/ArbitragePanel.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Liste « HDV » PNJ » réutilisable (acheter à l'HDV, revendre au
--      marchand) : panneau de l'hôtel des ventes et onglet Opportunités.
--      - Sources : annonces du dernier scan (Direct) et historique Auctionator.
--      - Filtres : catégorie (arbre de l'HDV), qualité, nom, gain minimal.
--      - Liste figeable : aucune mise à jour automatique tant qu'elle est figée.
--      - Icône loupe : recherche de l'objet dans l'HDV ; achat manuel.
--      opts.embedded = true : le bouton « Tout arrêter » est fourni par la
--      barre de scan du panneau de l'HDV.
-- EN : Reusable AH » vendor list: sources, filters, freeze, search icon.
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U, W = ns.U, ns.W
local AUI = {}
ns.ArbUI = AUI

local COLS = {
    { key = "name", label = "Objet", x = 0, w = 152 },
    { key = "minUnit", label = "HDV / u.", x = 154, w = 74, right = true, tip = "Prix unitaire le plus bas à l'HDV." },
    { key = "sell", label = "PNJ / u.", x = 230, w = 74, right = true, tip = "Prix payé par un marchand (donné par le jeu)." },
    { key = "gainUnit", label = "Gain / u.", x = 306, w = 76, right = true },
    { key = "qty", label = "Qté", x = 384, w = 38, right = true, tip = "Unités rentables en vente au moment du scan." },
    { key = "gain", label = "Gain total", x = 424, w = 80, right = true },
    { key = "source", label = "Source", x = 506, w = 62 },
    { key = "bags", label = "Sacs", x = 570, w = 36, right = true, tip = W.TIP_BAGS },
    { key = "sale", label = "Vente", x = 608, w = 36, right = true, tip = W.TIP_SALE },
    -- 0.16 : écart du prix d'achat à la valeur habituelle de l'HDV
    { key = "value", label = "Valeur", w = 50, right = true, menuLabel = "Écart à l'habituel",
        tip = "Prix d'achat comparé à la valeur habituelle de cet HDV (moyenne sur 14 jours). Vert : vraie bonne affaire ; orange : prix gonflé." },
}
do
    -- 0.20 : bloc de prix commun (PNJ ; prix, qté, ventes/j des trois HDV), niveaux et métier
    local ORDER = { name = 1, minUnit = 2, sell = 3, gainUnit = 4, qty = 5, gain = 6, value = 7, source = 8, bags = 9, sale = 10 }
    ns.TK.AddCommonCols(COLS, ORDER)
    ns.TK.MarkMoney(COLS, { "minUnit", "sell", "gainUnit", "gain" })
    for _, c in ipairs(COLS) do
        if c.key == "source" then c.enum = { { "LIVE", "Direct" }, { "HIST", "Hist." } } end
    end
    for _, c in ipairs(COLS) do c.order = ORDER[c.key]; if c.key == "name" then c.flex = true end end
end
-- 0.22 : colonnes rangées par rôle — achat (prix, qté, ventes/j de l'HDV),
-- PNJ (rachat), puis gains. HDV = celui de la lecture des annonces.
local function arbKey() return ns.Market.Current() end
AUI.PRESETS = {
    { "ess", "Essentiel", { "name", "minUnit", "sell", "gainUnit", "gain" } },
    { "std", "Standard", function() local k = arbKey(); return { "name", "minUnit", "q" .. k, "s" .. k, "sell", "gainUnit", "qty", "gain" } end },
    { "all", "Complet" },
}
AUI.DefaultOrder = function()
    local k = arbKey()
    return ns.TK.Keys("name", "minUnit", "p" .. k, "q" .. k, "s" .. k, "value", "sell", "pnjBuy", "pnjSell", "gainUnit", "qty", "gain", "source", "bags", "sale")
end
AUI.Bands = function()
    local TK, k = ns.TK, arbKey()
    local map = TK.Band({}, TK.RoleBand("Achat", k), TK.Keys("minUnit", "value", TK.HdvKeys(k)))
    return TK.Band(map, TK.RoleBand("PNJ"), { "sell", "pnjBuy", "pnjSell" })
end
AUI.WIDTH = 730
AUI.COLS = COLS

function AUI.Build(parent, rowsCount, opts)
    opts = opts or {}
    local panel = CreateFrame("Frame", nil, parent)
    rowsCount = rowsCount - 1   -- 0.22 : une ligne pour la bande des rôles
    -- 0.24 : largeur selon la fenêtre (812 px dans la fenêtre principale)
    local WIDTH = opts.width or AUI.WIDTH
    -- Colonnes propres à chaque tableau (positions et largeurs différentes)
    local COLS = {}
    for i, c in ipairs(AUI.COLS) do local t = {} for k, v in pairs(c) do t[k] = v end COLS[i] = t end
    panel:SetSize(WIDTH, 146 + rowsCount * 20)
    local A = ns.Arbitrage
    local state = { mode = "all", minGain = 1, frozen = false }
    local extra = ns.TK.NewExtra(false)
    local filt = ns.Filters.New()
    local rows = {}
    local list, header

    -- --- Ligne 1 : actions / actions -------------------------------------------
    local histBtn = W.Button(panel, TR("Analyser l'historique Auctionator"), 220, 22, function()
        if ns.Prices.State() ~= "OK" then U.Print(TR("Auctionator indisponible.")); return end
        A.ComputeHistoric()
        panel.UpdateStatus()
    end)
    histBtn:SetPoint("TOPLEFT", 0, 0)
    histBtn:SetScript("OnEnter", function(self)
        W.ShowTip(self, TR("Analyser l'historique Auctionator"), TR("Compare le dernier prix connu par Auctionator au prix de rachat des marchands, pour tous les objets connus. Quantité et disponibilité inconnues : vérifiez dans l'HDV."))
    end)
    histBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local stopBtn = W.Button(panel, TR("Tout arrêter"), 110, 22, function()
        local stopped = A.StopAll()
        U.Print(#stopped > 0 and (TR("arrêté : ") .. table.concat(stopped, ", ") .. TR(". Résultats déjà obtenus conservés."))
            or TR("aucune activité en cours."))
        panel.UpdateStatus()
    end)
    stopBtn:SetPoint("LEFT", histBtn, "RIGHT", 6, 0)
    stopBtn:SetScript("OnEnter", function(self)
        W.ShowTip(self, TR("Tout arrêter"), TR("Arrête immédiatement la lecture des annonces, l'analyse de l'historique et les demandes d'informations au serveur. Les résultats déjà obtenus restent affichés. Équivalent : /sgl stop."))
    end)
    stopBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stopBtn:SetShown(not opts.embedded)
    panel.stopButton = stopBtn

    local refreshBtn = W.Button(panel, "Actualiser", 96, 22, function() panel.Refresh(true) end)
    refreshBtn:SetPoint("TOPRIGHT", -14, 0)
    local freeze = W.Check(panel, TR("Figer la liste"), function() return state.frozen end, function(v)
        state.frozen = v
        if not v then panel.Refresh(true) end
    end, TR("Arrête les mises à jour automatiques de la liste (les lignes ne bougent plus). Décochez ou cliquez sur « Actualiser » pour appliquer les nouvelles données."))
    freeze:SetPoint("RIGHT", refreshBtn, "LEFT", -96, 0)

    -- --- Ligne 2 : source, gain minimal / source, minimum gain -----------------
    local src = W.Segmented(panel, {
        { "all", "Toutes", TR("Annonces du dernier scan et historique Auctionator.") },
        { "live", TR("Direct (annonces)"), TR("Annonces présentes au dernier scan complet : prix et quantité réels au moment du scan.") },
        { "hist", "Historique", TR("Dernier prix connu par Auctionator : quantité et disponibilité inconnues.") },
    }, function() return state.mode end, function(v) state.mode = v; panel.Refresh(false) end, { 76, 132, 96 })
    src:SetPoint("TOPLEFT", 0, -28)
    panel.sourceButtons = src
    local minLbl = W.Text(panel, "GameFontNormalSmall", TR("Gain min. / u. (pc) :"))
    minLbl:SetPoint("LEFT", src, "RIGHT", 18, 0)
    local minEdit = W.Edit(panel, 50, function(self)
        state.minGain = math.max(0, math.floor(U.ParseNumber(self:GetText()) or 1))
        self:SetText(tostring(state.minGain))
        panel.Refresh(false)
    end)
    minEdit:SetPoint("LEFT", minLbl, "RIGHT", 8, 0)
    minEdit:SetText("1")

    -- Gain si toutes les lignes affichées sont réalisées (0.18) : annonces lues
    -- (quantités réelles) ; l'historique n'a pas de quantité (une unité comptée).
    -- Total profit if every displayed row is bought and sold to a vendor.
    local totalBox = CreateFrame("Frame", nil, panel)
    totalBox:SetSize(200, 20)
    totalBox:SetPoint("TOPRIGHT", -14, -29)
    totalBox:EnableMouse(true)
    local totalText = W.Text(totalBox, "GameFontNormalSmall", "", "RIGHT", 200)
    totalText:SetPoint("RIGHT", 0, 0)
    totalText:SetWordWrap(false)
    panel.totalText = totalText
    local totals = { gain = 0, spend = 0, deals = 0, hist = 0, histUnit = 0 }
    panel.totals = totals
    totalBox:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetText(TR("Si vous réalisez toutes les lignes affichées"), 1, 0.82, 0)
        GameTooltip:AddDoubleLine(TR("Gain total (annonces lues)"), U.Money(totals.gain, true, true), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine(TR("Coût d'achat à l'HDV"), U.Money(totals.spend, true), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine(TR("Annonces à acheter"), tostring(totals.deals), 1, 1, 1, 1, 1, 1)
        if totals.hist > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(TR("%d ligne(s) de l'historique Auctionator : quantité inconnue, environ %s pour une unité de chacune.",
                totals.hist, U.Money(totals.histUnit, true)), 1, 0.8, 0.4, true)
        end
        GameTooltip:AddLine(TR("Selon les filtres en cours. Vérifiez chaque prix dans l'HDV avant d'acheter."), 0.63, 0.66, 0.71, true)
        GameTooltip:Show()
    end)
    totalBox:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local function updateTotals()
        totals.gain, totals.spend, totals.deals, totals.hist, totals.histUnit = 0, 0, 0, 0, 0
        for _, r in ipairs(list.data) do
            if r.source == "LIVE" then
                totals.gain = totals.gain + (r.gain or 0)
                totals.spend = totals.spend + (r.spend or 0)
                totals.deals = totals.deals + (r.deals or 0)
            else
                totals.hist = totals.hist + 1
                totals.histUnit = totals.histUnit + (r.gainUnit or 0)
            end
        end
        if totals.deals > 0 then
            totalText:SetText(U.Color(U.colors.title, TR("Tout réaliser : ")) .. U.Color(U.colors.good, U.Money(totals.gain, true, true)))
        elseif totals.hist > 0 then
            totalText:SetText(U.Color(U.colors.title, TR("Tout réaliser : ")) .. U.Color(U.colors.warn, "~" .. U.Money(totals.histUnit, true, true)))
        else
            totalText:SetText(U.Color(U.colors.dim, TR("Tout réaliser : ") .. "—"))
        end
    end

    -- --- Ligne 3 : filtres / filters --------------------------------------------
    local fbar = ns.Filters.Bar(panel, filt, function() panel.Refresh(false) end, { 220, 160, 170 })
    fbar:SetPoint("TOPLEFT", 0, -56)
    panel.filters = fbar
    local extraBtn = ns.TK.ExtraButton(panel, extra, function() panel.Refresh(false) end)
    extraBtn:SetPoint("TOPRIGHT", -14, -56)
    panel.extraButton = extraBtn
    panel.extra = extra

    local status = W.Text(panel, "GameFontHighlightSmall", "", "LEFT", WIDTH - 110)
    status:SetPoint("TOPLEFT", 0, -84)
    status:SetSpacing(2)

    -- --- Tableau / table ---------------------------------------------------------
    -- Tri sur trois niveaux (0.19) / three-level sort
    local sorter = ns.TK.Sorter(opts.columnsKey or "arb", { default = { "gain", true }, text = { name = true, source = true, profReq = true } })
    panel.sorter = sorter
    local function sortRows()
        sorter.Sort(rows)
        header:Update(sorter.Keys())
    end
    local cs = W.ColumnSet(opts.columnsKey or "arb", COLS, { width = WIDTH - 14, locked = { name = true, gainUnit = true },
        presets = AUI.PRESETS, default = "std", iconPad = 20, defaultOrder = AUI.DefaultOrder, bands = AUI.Bands,
        reserveFn = ns.TK.IconReserve() })
    panel.columns = cs
    cs.sorter = sorter
    cs.onSort = function() sortRows(); list:SetData(rows, true) end
    local cf = ns.TK.ColFilters(opts.columnsKey or "arb", COLS, sorter.opts.get)
    panel.colFilters = cf
    header = W.Header(panel, COLS, -126, WIDTH - 14, function(key, shift)
        sorter.Click(key, shift)
        sortRows()
        list:SetData(rows, true)
    end, function(anchor) cs.Menu(anchor) end)
    panel.header = header
    ns.TK.SortResetButton(header, sorter, function() sortRows(); list:SetData(rows, true) end)

    list = W.List(panel, WIDTH, {
        rows = rowsCount, rowHeight = 20,
        create = function(row)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(16, 16)
            row.icon:SetPoint("LEFT", 0, 0)
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.cells = {}
            for i, c in ipairs(COLS) do
                local fs = W.Text(row, "GameFontHighlightSmall", "", c.right and "RIGHT" or "LEFT", i == 1 and (c.w - 20) or c.w)
                fs:SetPoint("LEFT", i == 1 and 20 or c.x, 0)
                fs:SetWordWrap(false)
                row.cells[i] = fs
            end
            row.search = W.IconButton(row, W.ICON_SEARCH, TR("Rechercher dans l'HDV"),
                TR("Lance la recherche de l'objet dans l'hôtel des ventes (Auctionator si présent). L'achat reste manuel."), function(self)
                    local _, msg = A.Search(self:GetParent().data.id)
                    U.Print(msg)
                end, 18, false)
            row.search:SetPoint("RIGHT", -2, 0)
            row.add = W.AddButton(row, function(self) return self:GetParent().data.id end)
            row.add:SetPoint("RIGHT", -22, 0)
            row.iconX = { add = -22, closed = -2 }
            -- Clic : fiche ; clic droit : menu ; infobulle sur l'icône seulement (0.19)
            ns.TK.RowClick(row, function(self) ns.UI.ShowItem(self.data.id) end)
            ns.TK.IconTip(row, function(self)
                local d = self.data
                GameTooltip:SetOwner(self.tipOwner, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(d.id)
                if d.source == "LIVE" then
                    GameTooltip:AddLine(string.format(TR("Annonces rentables : %d · coût %s · gain total %s"),
                        d.deals or 0, U.Money(d.spend or 0, true), U.Money(d.gain or 0, true)), 0.5, 0.9, 0.6, true)
                else
                    GameTooltip:AddLine(TR("Prix issu de l'historique Auctionator") .. (d.age and (TR(" (il y a ") .. d.age .. TR(" j)")) or "")
                        .. TR(" : quantité et disponibilité inconnues."), 1, 0.8, 0.4, true)
                end
                GameTooltip:AddLine(TR("Clic : fiche de l'objet."), 0.63, 0.66, 0.71)
                GameTooltip:Show()
            end)
        end,
        update = function(row, d)
            local info = U.ItemInfo(d.id)
            if info then d.name = info.name else ns.TK.NeedName(list, d.id) end
            local inst = U.ItemInstant(d.id)
            row.icon:SetTexture((info and info.icon) or (inst and inst.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
            local cells = row.cells
            cells[1]:SetText(U.QualityName(d.id, d.name or ns.Data.names[d.id]) or (TR("Objet n° ") .. d.id))
            cells[2]:SetText(U.MoneyShort(d.minUnit))
            cells[3]:SetText(U.MoneyShort(d.sell))
            cells[4]:SetText(U.Color(U.colors.good, U.MoneyShort(d.gainUnit, true, true)))
            cells[5]:SetText(d.source == "LIVE" and tostring(d.qty) or U.Color(U.colors.dim, "?"))
            cells[6]:SetText(d.source == "LIVE" and U.Color(U.colors.good, U.MoneyShort(d.gain, true, true)) or U.Color(U.colors.dim, "-"))
            cells[7]:SetText(d.source == "LIVE" and U.Color(U.colors.good, "Direct") or U.Color(U.colors.warn, "Historique"))
            cells[8]:SetText(W.BagsText(d))
            cells[9]:SetText(W.SaleText(d))
            cells[10]:SetText(d.value and ns.Market.DeltaText(d.value, true) or U.Color(U.colors.dim, "-"))
            for i, c in ipairs(COLS) do if c.fmt and not c.hidden then cells[i]:SetText(c.fmt(d)) end end
            -- Loupe : seulement quand l'HDV est ouvert (0.19)
            row.search:SetShown(A.ahOpen and true or false)
            ns.TK.CompactIcons(row)
        end,
    })
    list:SetPoint("TOPLEFT", 0, -146)
    panel.list = list
    ns.TK.WatchNames(panel, list)
    cs.Bind(header, list, 20)
    ns.TK.BindFilters(header, list, cf, cs, sorter, function() panel.Refresh(true) end)
    cs.Apply()
    local colBtn = cs.Button(panel)
    colBtn:SetPoint("TOPRIGHT", -14, -82)
    panel.columnsButton = colBtn

    -- --- Statut / status ---------------------------------------------------------
    function panel.UpdateStatus()
        local liveTxt
        if A.processing and A.progress then
            liveTxt = string.format(TR("lecture en cours : %s / %s annonces"), U.Group(A.progress.done), U.Group(A.progress.total))
        elseif A.liveTime then
            A.Results("live")
            liveTxt = string.format(TR("%s annonces lues à %s%s, %d opportunités%s"), U.Group(A.liveTotal or 0), date("%H:%M", A.liveTime),
                A.liveKey and (" (" .. ns.Market.ColorLabel(A.liveKey) .. ")") or "", #A.liveResults,
                A.live and "" or U.Color(U.colors.dim, TR(" · HDV fermé : résultats conservés")))
        elseif not A.CanReplicate() then
            liveTxt = TR("API de scan complet absente")
        else
            liveTxt = U.Color(U.colors.dim, TR("aucune lecture dans cette session — lisez les annonces à l'HDV"))
        end
        local pend = A.PendingPrices()
        if pend > 0 and not A.processing then liveTxt = liveTxt .. string.format(TR(" · %d prix de rachat en chargement"), pend) end
        local histTxt
        if A.histRunning then histTxt = TR("analyse en cours…")
        elseif A.histTime then histTxt = string.format(TR("%d opportunités (calculé à %s)"), #A.histResults, date("%H:%M", A.histTime))
        else histTxt = U.Color(U.colors.dim, TR("non calculé")) end
        status:SetText(TR("Annonces : ") .. liveTxt .. TR("\nHistorique Auctionator : ") .. histTxt
            .. " · " .. U.Color(U.colors.title, #rows .. TR(" ligne(s)")) .. (state.frozen and U.Color(U.colors.warn, TR(" · liste figée")) or "")
            .. (state.newPending and U.Color(U.colors.deal, TR(" · nouveaux résultats : cliquez sur Actualiser")) or "")
            .. cf.Note(#list.data))
        if state.newPending then refreshBtn:LockHighlight() else refreshBtn:UnlockHighlight() end
        stopBtn:SetEnabled(A.IsBusy() and true or false)
        src:Refresh()
    end

    local function emptyText()
        if ns.Filters.Active(filt) or state.minGain > 1 or ns.TK.ExtraCount(extra) > 0 then return TR("Aucune ligne avec ces filtres.") end
        if not A.liveTime and not A.histTime then
            return TR("Lisez les annonces à l'hôtel des ventes ou analysez l'historique Auctionator\npour trouver des objets vendus moins cher que leur prix de rachat.")
        end
        return TR("Aucun objet de l'HDV n'est actuellement moins cher que son prix de rachat.")
    end

    -- keep = true : mise à jour en place (position de défilement conservée)
    function panel.Refresh(keep)
        state.newPending = false
        wipe(rows)
        local INV = ns.Inventory
        local MK = ns.Market
        local key = A.liveKey or MK.Current()
        for _, r in ipairs(A.Results(state.mode)) do
            if (r.gainUnit or 0) >= state.minGain and not ns.TK.IsIgnored(r.id) then
                r.name = r.name or ns.Data.names[r.id]
                local _, usual = MK.KeyStats(key, r.id)
                r.value = MK.ValueDelta(r.minUnit, usual)
                ns.TK.FillItem(r)
                if ns.Filters.Match(filt, r.id, r.name) and ns.TK.MatchExtra(extra, r) then
                    INV.Stock(r)
                    rows[#rows + 1] = r
                end
            end
        end
        sortRows()
        list:SetEmptyText(emptyText())
        list:SetData(rows, keep)
        updateTotals()   -- lignes affichées (filtres de colonne compris)
        panel.UpdateStatus()
    end

    -- Mises à jour automatiques : jamais pendant la lecture, jamais si figée.
    -- 0.22 : les prix de rachat qui arrivent au compte-gouttes après la lecture
    -- ne redessinent plus la liste toutes les 2 s : « Actualiser » s'allume, et la
    -- liste se met à jour une seule fois quand tous les prix sont arrivés.
    ns.On("ARBITRAGE_CHANGED", function(reason)
        if not panel:IsVisible() then return end
        if state.frozen or A.processing then
            if reason ~= nil or not A.processing then state.newPending = true end
            panel.UpdateStatus()
        elseif reason == "prices" and A.PendingPrices() > 0 then
            state.newPending = true
            panel.UpdateStatus()
        else
            panel.Refresh(true)
        end
    end)
    ns.On("ARBITRAGE_PROGRESS", function() if panel:IsVisible() then panel.UpdateStatus() end end)
    ns.On("AH_SHOW", function() cs.Apply(); if panel:IsVisible() then panel.UpdateStatus() end end)
    ns.On("AH_CLOSED", function() if panel:IsVisible() then list:Refresh(); panel.UpdateStatus() end end)
    panel:SetScript("OnShow", function() panel.Refresh(false) end)
    local function updateStock()
        if not panel:IsVisible() then return end
        ns.Inventory.StockAll(rows)
        if sorter.Has("bags") or sorter.Has("sale") then sortRows() end
        list:SetData(rows, true)
    end
    ns.On("INVENTORY_CHANGED", updateStock)
    ns.On("AUCTIONS_CHANGED", updateStock)
    ns.On("IGNORED_CHANGED", function() panel.Refresh(true) end)
    ns.RegisterEvent("BAG_UPDATE_DELAYED", updateStock)

    -- Progression de la lecture affichée sans toucher à la liste (2 fois / s).
    local ticker = 0
    panel:SetScript("OnUpdate", function(_, elapsed)
        if not A.IsBusy() then return end
        ticker = ticker + elapsed
        if ticker >= 0.5 then ticker = 0; panel.UpdateStatus() end
    end)
    panel.state = state
    sortRows()
    return panel
end
