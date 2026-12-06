-- =============================================================================
-- Shadsun Gold Lens — UI/CrossList.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Liste « HDV » HDV » : acheter sur un hôtel des ventes, revendre sur un
--      autre, d'après vos scans et les prix de l'API Blizzard. Deux sens,
--      choisis par un commutateur :
--        - Faction » Neutre : acheter à l'HDV de votre faction, revendre au neutre ;
--        - Neutre » Faction : acheter au neutre, revendre à l'HDV de votre faction.
--      Gain = prix de revente - commission de l'HDV de revente - prix d'achat.
--      Colonne « repère » : prix sur l'HDV de l'autre faction, c'est-à-dire ce
--      que ses joueurs paient chez eux (utile pour fixer un prix au neutre).
--      Mode "window" (onglet Opportunités) et "ah" (panneau de l'HDV).
-- EN : Cross-market list with two directions and other-faction reference.
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U, W = ns.U, ns.W
local XUI = {}
ns.CrossUI = XUI

local LAYOUTS = {
    window = {
        width = 812, rows = 14, bar = { 220, 150, 170 },
        x = { name = 0, buy = 148, sell = 218, ref = 288, gain = 358, real = 424, roi = 490, qty = 542, avis = 586, bags = 658, sale = 696 },
        w = { name = 146, buy = 68, sell = 68, ref = 68, gain = 64, real = 64, roi = 50, qty = 42, avis = 70, bags = 36, sale = 36 },
    },
    ah = {
        width = 730, rows = 16, bar = { 200, 140, 150 },
        x = { name = 0, buy = 114, sell = 178, ref = 242, gain = 306, real = 368, roi = 430, qty = 478, avis = 516, bags = 582, sale = 618 },
        w = { name = 112, buy = 62, sell = 62, ref = 62, gain = 60, real = 60, roi = 46, qty = 36, avis = 64, bags = 34, sale = 34 },
    },
}

-- Avis : libellés, couleurs et rang de tri / verdict labels
-- 0.22 : colonnes rangées par rôle — achat, revente, repère (prix, qté, ventes/j
-- de chaque HDV), puis gains et avis. Les HDV suivent le sous-onglet.
-- getDir() : sens du tableau ("FN" ou "NF"), propre à chaque instance.
function XUI.RoleKeys(dir)
    local MK = ns.Market
    local b, s = MK.DirectionPair(dir)
    local r = MK.PlayerKey() == "A" and "H" or "A"
    if b == r or s == r then r = nil end
    return b, s, r
end
function XUI.MakePresets(getDir)
    local TK = ns.TK
    local function rk() return XUI.RoleKeys(getDir()) end
    return {
        { "ess", "Essentiel", function() local b, s = rk(); return { "name", "p" .. b, "p" .. s, "realGain", "roi", "avisRank" } end },
        { "std", "Standard", function()
            local b, s, r = rk()
            return TK.Keys("name", TK.HdvKeys(b), TK.HdvKeys(s), r and TK.HdvKeys(r) or {}, "gain", "realGain", "roi", "avisRank")
        end },
        { "fast", "Revente rapide", function() local b, s = rk(); return { "name", "p" .. b, "p" .. s, "s" .. s, "realGain", "gainDay", "advice", "value", "avisRank" } end },
        { "all", "Complet" },
    }
end
XUI.PRESETS = XUI.MakePresets(function() return "FN" end)

local AVIS = {
    fav = { "Favorable", "good", 3 },
    chk = { "À vérifier", "warn", 2 },
    def = { "Défavorable", "bad", 1 },
}
XUI.AVIS = AVIS

-- Âge maximal d'un prix pour un avis « Favorable » (les prix d'HDV bougent vite).
XUI.AVIS_MAX_AGE = 24 * 3600

-- Avis, gain réaliste et raison d'une ligne. dir = "FN" (faction » neutre)
-- ou "NF" (neutre » faction). Ordre des règles :
--  1. un des deux prix a plus de 24 h → À vérifier (prix ancien) ;
--  2. FN : l'autre faction achète aussi au neutre ; son prix chez elle (repère)
--     plafonne ce qu'elle paiera. Gain réaliste = revente au plus bas entre
--     votre prix et le repère. Sans repère → À vérifier. Gain réaliste nul ou
--     négatif → Défavorable. Sinon, moins de minQty objets en vente au neutre
--     → À vérifier (prix peut-être isolé), sinon Favorable, éventuellement
--     « au prix repère » s'il faut descendre au repère ;
--  3. NF : seuls les joueurs de votre faction achètent à son HDV : Favorable si
--     au moins minQty objets y sont en vente (vrai prix de marché), sinon À vérifier.
-- Avant 0.15 : un repère plus bas que la revente donnait « Défavorable » même
-- quand la revente au repère restait rentable, et l'âge des prix était ignoré.
-- Returns verdict, realistic gain, reason key.
function XUI.Assess(r, dir, minQty, rate, now)
    local sellQty = r.sellQty or 0
    local realSell = r.sellUnit
    if dir == "FN" and r.ref then realSell = math.min(r.sellUnit, r.ref) end
    local realGain = realSell - math.ceil(realSell * rate - 1e-9) - r.buyUnit
    now = now or time()
    local oldest = math.min(r.buyTime or r.time or now, r.sellTime or r.time or now)
    if now - oldest > XUI.AVIS_MAX_AGE then return "chk", realGain, "old" end
    -- 0.16 : vente trop lente à l'HDV de revente (estimation Forever AH) → À vérifier
    local minSales = ns.DB and ns.DB.Num("economy", "avisMinSales") or 0.3
    local slow = r.sales ~= nil and r.sales < minSales
    if dir == "FN" then
        if not r.ref then return "chk", realGain, "noref" end
        if realGain <= 0 then return "def", realGain, "refcheap" end
        if slow then return "chk", realGain, "slow" end
        if sellQty < minQty then return "chk", realGain, "few" end
        return "fav", realGain, (r.ref < r.sellUnit) and "atref" or "ok"
    end
    if slow then return "chk", realGain, "slow" end
    if sellQty < minQty then return "chk", realGain, "few" end
    return "fav", realGain, "ok"
end

-- Explication d'un avis (infobulle) / verdict explanation
function XUI.Reason(d)
    local q = tostring(d.sellQty or 0)
    local R = {
        old = TR("un des prix date de plus de 24 h : relisez les annonces avant d'acheter."),
        slow = TR("se vend très peu à l'HDV de revente (") .. ns.Market.SalesText(d.sales) .. TR(") : l'objet risque de rester en vente."),
        noref = TR("aucun prix connu pour l'autre faction : impossible de savoir si elle achètera au neutre."),
        refcheap = TR("l'autre faction paie moins cher chez elle ; même en revendant à son prix, il n'y a plus de gain."),
        few = TR("seulement ") .. q .. TR(" objet(s) en vente à l'HDV de revente : prix peut-être isolé."),
        atref = TR("rentable en revendant au prix repère de l'autre faction (plus bas que l'annonce actuelle)."),
        ok = (d.dir == "FN") and (TR("l'autre faction paie au moins ce prix chez elle et ") .. q .. TR(" objets sont en vente au neutre."))
            or (q .. TR(" objets en vente à l'HDV de revente : vrai prix de marché.")),
    }
    return R[d.why] or ""
end

local function shortAgo(ts)
    return (U.Ago(ts):gsub("^il y a ", ""))
end

function XUI.Build(parent, mode)
    local layout = LAYOUTS[mode] or LAYOUTS.window
    local MK = ns.Market
    local page = CreateFrame("Frame", nil, parent)
    page:SetSize(layout.width, 134 + layout.rows * 20)
    -- avis : sélection multiple (nil = tous) (0.19)
    local f = { dir = "FN", minGain = nil, minROI = nil, maxBuy = nil, avis = nil }
    local extra = ns.TK.NewExtra(true)
    local filt = ns.Filters.New()
    local rows = {}
    local list, header
    local sortRows

    local function otherKey() return MK.PlayerKey() == "A" and "H" or "A" end

    -- --- Sens : Faction » Neutre / Neutre » Faction ----------------------------
    local dirs = W.Segmented(page, {
        { "FN", TR("Faction » Neutre"), TR("Acheter à l'HDV de votre faction, revendre à l'HDV neutre (commission 15 %).") },
        { "NF", TR("Neutre » Faction"), TR("Acheter à l'HDV neutre, revendre à l'HDV de votre faction (commission 5 %).") },
    }, function() return f.dir end, function(v) f.dir = v; page.columns.Apply(); page.Compute() end, { 140, 140 })
    dirs:SetPoint("TOPLEFT", 0, 0)
    page.directions = dirs
    local dirHint = W.Text(page, "GameFontDisableSmall", "", "LEFT", layout.width - 508)   -- jusqu'au bouton « Filtres »
    dirHint:SetWordWrap(false)
    dirHint:SetPoint("LEFT", dirs, "RIGHT", 12, 0)

    -- --- Filtres / filters -------------------------------------------------------
    local fbar = ns.Filters.Bar(page, filt, function() page.Compute() end, layout.bar)
    fbar:SetPoint("TOPLEFT", 0, -28)
    page.filters = fbar
    local refreshBtn = W.Button(page, "Actualiser", 100, 22, function() page.Compute() end)
    refreshBtn:SetPoint("TOPRIGHT", -14, 0)
    local extraBtn = ns.TK.ExtraButton(page, extra, function() page.Compute() end)
    extraBtn:SetPoint("RIGHT", refreshBtn, "LEFT", -6, 0)
    page.extraButton = extraBtn
    page.extra = extra

    local function numEdit(label, key, anchor, tip)
        local fs = W.Text(page, "GameFontNormalSmall", label)
        if anchor then fs:SetPoint("LEFT", anchor, "RIGHT", 12, 0) else fs:SetPoint("TOPLEFT", 0, -60) end
        local e = W.Edit(page, 46, function(self) f[key] = U.ParseNumber(self:GetText()); page.Compute() end)
        e:SetPoint("LEFT", fs, "RIGHT", 6, 0)
        if tip then
            e:SetScript("OnEnter", function(self) W.ShowTip(self, label:gsub(" :$", ""), tip) end)
            e:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        return e
    end
    -- Budget : prix d'achat unitaire maximal, comme « Achat max » de PNJ » HDV.
    local e0 = numEdit(TR("Achat max (po) :"), "maxBuy", nil,
        TR("Prix d'achat maximal par unité sur l'HDV d'achat, en pièces d'or (ex. 2,5). Vide : pas de limite."))
    page.maxBuyEdit = e0
    local e1 = numEdit(TR("Gain min. (po) :"), "minGain", e0, TR("Gain réaliste minimal par unité, en pièces d'or."))
    local e2 = numEdit(TR("Rentab. min (%) :"), "minROI", e1)
    local qLbl = W.Text(page, "GameFontNormalSmall", TR("Qté min. :"))
    qLbl:SetPoint("LEFT", e2, "RIGHT", 12, 0)
    local qEdit = W.Edit(page, 34, function(self)
        local v = math.max(1, math.floor(U.ParseNumber(self:GetText()) or 3))
        ns.settings.economy.avisMinQty = v
        self:SetText(tostring(v))
        page.Compute()
    end)
    qEdit:SetPoint("LEFT", qLbl, "RIGHT", 6, 0)
    qEdit:SetText(tostring(ns.settings.economy.avisMinQty or 3))
    qEdit:SetScript("OnEnter", function(self)
        W.ShowTip(self, TR("Quantité minimale pour l'avis"), TR("Nombre d'objets en vente à l'HDV de revente en dessous duquel le prix peut être une annonce isolée : avis « À vérifier »."))
    end)
    qEdit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.minQtyEdit = qEdit
    local avisSel = W.MultiDropdown(page, 150, TR("Avis : "), {
        { "fav", "Favorable", U.colors.good }, { "chk", TR("À vérifier"), U.colors.warn }, { "def", TR("Défavorable"), U.colors.bad },
    }, function() return f.avis end, function(set) f.avis = set; page.Compute() end,
        TR("Faction » Neutre : l'autre faction paie-t-elle autant chez elle ? Neutre » Faction : assez d'objets en vente à l'HDV de revente ? Plusieurs choix possibles."))
    avisSel:SetPoint("TOPRIGHT", -14, -56)
    page.avisSelector = avisSel

    local summary = W.Text(page, "GameFontHighlightSmall", "", "LEFT", layout.width - 112)
    summary:SetPoint("TOPLEFT", 0, -84)
    summary:SetWordWrap(false)
    page.summaryText = summary

    -- --- Colonnes (libellés selon le sens) / columns -------------------------------
    local X, Wd = layout.x, layout.w
    local cols = {
        { key = "name", label = "Objet", x = X.name, w = Wd.name },
        { key = "buyUnit", label = "Achat", x = X.buy, w = Wd.buy, right = true, tip = TR("Annonce la moins chère sur l'HDV d'achat.") },
        { key = "sellUnit", label = "Revente", x = X.sell, w = Wd.sell, right = true, tip = TR("Annonce la moins chère sur l'HDV de revente.") },
        { key = "ref", label = TR("Repère"), x = X.ref, w = Wd.ref, right = true,
            tip = TR("Prix sur l'HDV de l'autre faction : ce que ses joueurs paient chez eux.") },
        { key = "gain", label = TR("Gain / u."), x = X.gain, w = Wd.gain, right = true, tip = TR("Prix de revente, moins la commission, moins le prix d'achat.") },
        { key = "realGain", label = TR("Gain réal."), x = X.real, w = Wd.real, right = true,
            tip = TR("Faction » Neutre : gain calculé sur le plus bas entre votre prix de revente et le repère de l'autre faction. Neutre » Faction : identique au gain.") },
        { key = "roi", label = "Rentab.", x = X.roi, w = Wd.roi, right = true },
        { key = "qty", label = "Qté", x = X.qty, w = Wd.qty, right = true, menuLabel = "Achat : quantité", tip = TR("Quantité totale en vente sur l'HDV d'achat (tous prix confondus).") },
        { key = "avisRank", label = "Avis", x = X.avis, w = Wd.avis, tip = TR("Favorable, À vérifier ou Défavorable : détail au survol de la cellule.") },
        { key = "bags", label = "Sacs", x = X.bags, w = Wd.bags, right = true, tip = W.TIP_BAGS },
        { key = "sale", label = "Vente", x = X.sale, w = Wd.sale, right = true, tip = W.TIP_SALE },
        -- 0.16 : indicateurs de marché
        { key = "sales", label = "Ventes/j", w = 44, right = true, menuLabel = "Revente : ventes/j", tip = TR("Ventes estimées par jour à l'HDV de revente (Forever AH : annonces disparues entre deux relevés, achetées ou annulées).") },
        { key = "gainDay", label = "Gain/j", w = 56, right = true, tip = TR("Gain par jour estimé : gain réaliste par unité × ventes par jour à l'HDV de revente.") },
        { key = "advice", label = "Conseil", w = 46, right = true, menuLabel = TR("Quantité conseillée"), tip = TR("Quantité conseillée : environ 3 jours de ventes à l'HDV de revente, sans dépasser la quantité disponible.") },
        { key = "value", label = "Valeur", w = 50, right = true, menuLabel = TR("Écart à la valeur habituelle"), tip = TR("Prix d'achat comparé à la valeur habituelle de l'HDV d'achat (moyenne sur 14 jours). Vert : vraie bonne affaire.") },
    }
    -- 0.19 : pour chaque HDV, prix puis quantité puis ventes par jour ; niveaux et métier
    -- 0.20 : bloc de prix commun (PNJ ; prix, qté, ventes/j des trois HDV)
    local ORDER = { name = 1, buyUnit = 2, qty = 2.1, sellUnit = 3, sales = 3.2,
        ref = 4, gain = 5, realGain = 6, roi = 7, gainDay = 10,
        advice = 11, value = 12, avisRank = 13, bags = 14, sale = 15 }
    ns.TK.AddCommonCols(cols, ORDER)
    ns.TK.MarkMoney(cols, { "buyUnit", "sellUnit", "ref", "gain", "realGain", "gainDay" })
    for _, c in ipairs(cols) do
        if c.key == "avisRank" then
            c.enum = { { "fav", "Favorable" }, { "chk", "À vérifier" }, { "def", "Défavorable" } }
            c.enumGet = function(d) return d.avis end
        end
    end
    for _, c in ipairs(cols) do c.order = ORDER[c.key]; if c.key == "name" then c.flex = true end end
    local cs = W.ColumnSet("cross_" .. (mode == "ah" and "ah" or "window"), cols, { width = layout.width - 14,
        locked = { name = true, realGain = true }, presets = XUI.MakePresets(function() return f.dir end), default = "std", iconPad = 20,
        defaultOrder = function()
            local b, s, r = XUI.RoleKeys(f.dir)
            local TK = ns.TK
            return TK.Keys("name", "buyUnit", TK.HdvKeys(b), "qty", "sellUnit", TK.HdvKeys(s), "sales", "ref", r and TK.HdvKeys(r) or {},
                "gain", "realGain", "roi", "gainDay", "advice", "value", "avisRank", "bags", "sale")
        end,
        bands = function()
            local b, s, r = XUI.RoleKeys(f.dir)
            local TK, map = ns.TK, {}
            TK.Band(map, TK.RoleBand("Achat", b), TK.Keys("buyUnit", "qty", TK.HdvKeys(b)))
            TK.Band(map, TK.RoleBand("Revente", s), TK.Keys("sellUnit", "sales", TK.HdvKeys(s)))
            if r then TK.Band(map, TK.RoleBand("Repère", r), TK.Keys("ref", TK.HdvKeys(r))) end
            return map
        end })
    page.columns = cs

    -- Tri sur trois niveaux (0.19) / three-level sort
    local sorter = ns.TK.Sorter("cross", { default = { "realGain", true }, text = { name = true, profReq = true } })
    page.sorter = sorter
    cs.sorter = sorter
    cs.onSort = function() sortRows(); list:SetData(rows, true) end
    local cf = ns.TK.ColFilters("cross_" .. (mode == "ah" and "ah" or "window"), cols, sorter.opts.get)
    page.colFilters = cf
    function sortRows()
        sorter.Sort(rows)
        header:Update(sorter.Keys())
    end
    header = W.Header(page, cols, -114, layout.width - 14, function(key, shift)
        sorter.Click(key, shift)
        sortRows()
        list:SetData(rows, true)
    end, function(anchor) cs.Menu(anchor) end)
    page.header = header
    page.SortBy = function(key, desc) sorter.Set(key, desc); sortRows(); list:SetData(rows, true) end
    ns.TK.SortResetButton(header, sorter, function() sortRows(); list:SetData(rows, true) end)

    -- Libellés des colonnes de prix selon le sens / price headers per direction
    local function updateHeaders()
        local buyKey, sellKey = MK.DirectionPair(f.dir)
        -- « Achat alliance » / "Buy Alliance" (minuscule en français seulement)
        local function low(x) return U.IsEN() and x or x:lower() end
        header.cells[2].text:SetText(TR("Achat ") .. low(MK.Short(buyKey)))
        header.cells[3].text:SetText(TR("Revente ") .. low(MK.Short(sellKey)))
        header.cells[4].text:SetText(TR("Repère ") .. MK.Short(otherKey()))
        dirHint:SetText(string.format(TR("Votre faction : %s."), MK.Label(MK.PlayerKey())))
    end

    -- --- Tableau / table -------------------------------------------------------------
    list = W.List(page, layout.width, {
        rows = layout.rows, rowHeight = 20,
        create = function(row)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(16, 16)
            row.icon:SetPoint("LEFT", 0, 0)
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.cells = {}
            for i, c in ipairs(cols) do
                local fs = W.Text(row, "GameFontHighlightSmall", "", c.right and "RIGHT" or "LEFT", i == 1 and (c.w - 20) or c.w)
                fs:SetPoint("LEFT", i == 1 and 20 or c.x, 0)
                fs:SetWordWrap(false)
                row.cells[i] = fs
            end
            row.search = W.IconButton(row, W.ICON_SEARCH, TR("Rechercher dans l'HDV"),
                TR("Lance la recherche de l'objet dans l'hôtel des ventes ouvert (à utiliser sur l'HDV d'achat)."), function(self)
                    local dd = self:GetParent().data
                    local _, msg = ns.Arbitrage.Search(dd.id, dd.variant)
                    U.Print(msg)
                end, 18, false)
            row.search:SetPoint("RIGHT", -2, 0)
            row.add = W.AddButton(row, function(self) return self:GetParent().data.id end)
            row.add:SetPoint("RIGHT", -22, 0)
            -- Clic : fiche ; clic droit : menu (0.19).
            ns.TK.RowClick(row, function(self) ns.UI.ShowItem(self.data.id) end)
            -- Infobulle de l'objet (et détail de l'arbitrage) sur l'icône seulement ;
            -- détail de l'arbitrage seul au survol de la cellule « Avis ».
            local function detail(self)
                local d = self.data
                local function src(s) return s == "api" and " · API" or " · scan" end
                GameTooltip:AddDoubleLine(TR("Acheter sur ") .. MK.Label(d.buy), U.Money(d.buyUnit) .. "  (" .. U.Group(d.qty or 0) .. TR(" en vente") .. src(d.buySrc) .. ")", 1, 0.82, 0, 1, 1, 1)
                GameTooltip:AddDoubleLine(TR("Revendre sur ") .. MK.Label(d.sell), U.Money(d.sellUnit) .. "  (" .. U.Group(d.sellQty or 0) .. TR(" en vente") .. src(d.sellSrc) .. ")", 1, 0.82, 0, 1, 1, 1)
                GameTooltip:AddDoubleLine(TR("Commission de l'HDV de revente"), U.Money(d.cut), 1, 0.82, 0, 1, 1, 1)
                GameTooltip:AddDoubleLine(TR("Gain par unité"), U.Money(d.gain, true, true) .. "  (" .. U.Percent(d.roi, true) .. ")", 1, 0.82, 0, 0.48, 0.92, 0.59)
                if d.ref then
                    GameTooltip:AddDoubleLine(TR("Repère ") .. MK.Label(d.refKey), U.Money(d.ref) .. "  (" .. U.Group(d.refQty or 0) .. TR(" en vente)"), 1, 0.82, 0, 1, 1, 1)
                end
                local a = AVIS[d.avis]
                if a then
                    GameTooltip:AddLine(TR("Avis : ") .. TR(a[1]) .. " — " .. XUI.Reason(d), 1, 1, 1, true)
                    if d.dir == "FN" and d.ref and d.ref < d.sellUnit then
                        GameTooltip:AddDoubleLine(TR("Gain en revendant au repère"), U.Money(d.realGain, true, true), 1, 0.82, 0, 1, 1, 1)
                    end
                    GameTooltip:AddDoubleLine(TR("Âge des prix (achat / revente)"), shortAgo(d.buyTime or d.time) .. " / " .. shortAgo(d.sellTime or d.time),
                        1, 0.82, 0, 1, 1, 1)
                end
                if d.sales or d.buyUsual or d.sellUsual then
                    GameTooltip:AddDoubleLine(TR("Ventes à l'HDV de revente"), MK.SalesText(d.sales)
                        .. (d.gainDay and ("  ·  " .. U.Money(math.floor(d.gainDay + 0.5), true, true) .. TR("/j")) or ""), 1, 0.82, 0, 1, 1, 1)
                    if d.advice then GameTooltip:AddDoubleLine(TR("Quantité conseillée"), tostring(d.advice), 1, 0.82, 0, 1, 1, 1) end
                    if d.value then GameTooltip:AddDoubleLine(TR("Prix d'achat"), MK.DeltaText(d.value), 1, 0.82, 0, 1, 1, 1) end
                    if d.sellValue then GameTooltip:AddDoubleLine(TR("Prix de revente"), MK.DeltaText(d.sellValue), 1, 0.82, 0, 1, 1, 1) end
                end
                GameTooltip:AddLine(TR("Prix au moment des relevés : vérifiez dans l'HDV avant d'acheter. Revendre suppose de rester sous l'annonce la moins chère."), 0.63, 0.66, 0.71, true)
            end
            ns.TK.IconTip(row, function(self)
                GameTooltip:SetOwner(self.tipOwner, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(self.data.id)
                GameTooltip:AddLine(" ")
                detail(self)
                GameTooltip:Show()
            end)
            local avisIdx
            for i, c in ipairs(cols) do if c.key == "avisRank" then avisIdx = i end end
            row.avisHit = ns.TK.CellTip(row, row.cells[avisIdx], detail)
        end,
        update = function(row, d)
            local info = U.ItemInfo(d.id)
            if info then d.name = info.name end
            local inst = U.ItemInstant(d.id)
            row.icon:SetTexture((info and info.icon) or (inst and inst.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
            local c = row.cells
            c[1]:SetText(U.QualityName(d.id, d.variant or d.name) or (TR("Objet n° ") .. d.id))
            c[2]:SetText(U.MoneyShort(d.buyUnit))
            c[3]:SetText(U.MoneyShort(d.sellUnit))
            if d.ref then
                local warn = (d.sell == "N" and d.ref < d.sellUnit)
                c[4]:SetText(warn and U.Color(U.colors.warn, U.MoneyShort(d.ref, true)) or U.MoneyShort(d.ref))
            else
                c[4]:SetText(U.Color(U.colors.dim, "-"))
            end
            c[5]:SetText(U.Color(U.colors.good, U.MoneyShort(d.gain, true, true)))
            c[6]:SetText(U.Color(d.realGain > 0 and U.colors.good or U.colors.bad, U.MoneyShort(d.realGain, true, true)))
            c[7]:SetText(U.Color(U.colors.good, U.PercentShort(d.roi)))
            c[8]:SetText(U.Group(d.qty or 0))
            local a = AVIS[d.avis]
            c[9]:SetText(a and U.Color(U.colors[a[2]], TR(a[1])) or "")
            c[10]:SetText(W.BagsText(d))
            c[11]:SetText(W.SaleText(d))
            c[12]:SetText(d.sales and MK.SalesNum(d.sales) or U.Color(U.colors.dim, "-"))
            c[13]:SetText(d.gainDay and U.Color(d.gainDay > 0 and U.colors.good or U.colors.bad, U.MoneyShort(math.floor(d.gainDay + 0.5), true, true))
                or U.Color(U.colors.dim, "-"))
            c[14]:SetText(d.advice and tostring(d.advice) or U.Color(U.colors.dim, "-"))
            c[15]:SetText(d.value and MK.DeltaText(d.value, true) or U.Color(U.colors.dim, "-"))
            for i, col in ipairs(cols) do if col.fmt and not col.hidden then c[i]:SetText(col.fmt(d)) end end
            -- Loupe : seulement quand l'HDV est ouvert (0.19)
            row.search:SetShown(ns.Arbitrage.ahOpen and true or false)
            if row.avisHit then
                local hidden = true
                for _, col in ipairs(cols) do if col.key == "avisRank" then hidden = col.hidden end end
                row.avisHit:SetShown(not hidden)
            end
        end,
    })
    list:SetPoint("TOPLEFT", 0, -134)
    page.list = list
    cs.Bind(header, list, 20)
    ns.TK.BindFilters(header, list, cf, cs, sorter, function() page.Compute() end)
    cs.Apply()
    local colBtn = cs.Button(page)
    colBtn:SetPoint("TOPRIGHT", -14, -78)
    page.columnsButton = colBtn

    -- --- Calcul / computation -------------------------------------------------------------
    function page.Compute()
        updateHeaders()
        wipe(rows)
        local INV = ns.Inventory
        local buyKey, sellKey = MK.DirectionPair(f.dir)
        local minQty = ns.settings.economy.avisMinQty or 3
        local rate = MK.Rate(sellKey)
        local Bs, Ss = MK.Snap(buyKey), MK.Snap(sellKey)
        local minRq = ns.DB.Num("economy", "minResaleQty") or 0
        for _, r in ipairs(MK.Cross(buyKey .. ">" .. sellKey)) do
            r.dir = f.dir
            -- Indicateurs (0.16) : ventes à l'HDV de revente, écarts à la valeur habituelle
            local spd, sellUsual = MK.Stats(Ss, r.id)
            local _, buyUsual = MK.Stats(Bs, r.id)
            -- Variante à suffixe (0.22) : indicateurs de l'objet de base non applicables
            if r.variant then spd, sellUsual, buyUsual = nil, nil, nil end
            r.sales, r.buyUsual, r.sellUsual = spd, buyUsual, sellUsual
            -- Quantité et ventes par jour de chaque HDV (0.19)
            r.value, r.sellValue = MK.ValueDelta(r.buyUnit, buyUsual), MK.ValueDelta(r.sellUnit, sellUsual)
            r.avis, r.realGain, r.why = XUI.Assess(r, f.dir, minQty, rate)
            r.gainDay = spd and r.realGain * spd or nil
            r.advice = MK.Advice(spd)
            if r.advice and r.qty then r.advice = math.min(r.advice, r.qty) end
            r.avisRank = AVIS[r.avis][3]
            local keep = (not f.avis or f.avis[r.avis]) and not ns.TK.IsIgnored(r.id)
            -- Prix de revente isolé (0.19) : porté par trop peu d'annonces et sans repère
            -- pour le corriger (le gain réaliste utilise le repère quand il existe).
            if keep and minRq > 0 and (r.sellQty or 0) < minRq and not (f.dir == "FN" and r.ref) then keep = false end
            if f.maxBuy and r.buyUnit > f.maxBuy * 10000 then keep = false end
            if keep and f.minGain and r.realGain < f.minGain * 10000 then keep = false end
            if keep and f.minROI and (r.roi or -1e9) < f.minROI then keep = false end
            if keep then
                local info = U.ItemInfo(r.id)
                r.name = (info and info.name) or ns.Data.names[r.id]
                if not r.name then U.RequestItem(r.id) end
                ns.TK.FillItem(r)
                if ns.Filters.Match(filt, r.id, r.name) and ns.TK.MatchExtra(extra, r) then
                    INV.Stock(r)
                    rows[#rows + 1] = r
                end
            end
        end
        sortRows()
        local B, S = MK.Snap(buyKey), MK.Snap(sellKey)
        if not B or not S then
            local missing = (not B) and buyKey or sellKey
            list:SetEmptyText(TR("Aucun prix pour ") .. MK.Label(missing) .. TR(".\nLisez les annonces à cet HDV (barre de scan du panneau de l'HDV),\n")
                .. TR("ou importez les prix des trois HDV avec l'application Shadsun Gold Lens. Vos personnages partagent ces données."))
        else
            list:SetEmptyText(TR("Aucun écart rentable dans ce sens avec ces filtres."))
        end
        list:SetData(rows, true)
        local parts = {}
        for _, key in ipairs({ buyKey, sellKey, otherKey() }) do
            local s = MK.Snap(key)
            if s then
                local _, pct = MK.Rate(key)
                parts[#parts + 1] = MK.ColorLabel(key) .. U.Color(MK.IsStale(s.time) and U.colors.warn or U.colors.dim,
                    " (" .. MK.SourceText(s) .. (key == sellKey and (TR(", commission ") .. tostring(pct) .. (U.IsEN() and "%" or " %")) or "") .. ")")
            end
        end
        summary:SetText(U.Color(U.colors.title, #rows .. TR(" ligne(s)")) .. " · " .. MK.StatsNote(sellKey)
            .. (#parts > 0 and table.concat(parts, " · ") or U.Color(U.colors.dim, TR("aucune donnée"))) .. cf.Note(#list.data))
    end

    ns.On("MARKET_CHANGED", function() if page:IsVisible() then page.Compute() end end)
    ns.On("SETTINGS_CHANGED", function() if page:IsVisible() then page.Compute() end end)
    ns.On("IGNORED_CHANGED", function() if #rows > 0 or page:IsVisible() then page.Compute() end end)
    local function updateOwned()
        if not page:IsVisible() or #rows == 0 then return end
        ns.Inventory.StockAll(rows)
        if sorter.Has("bags") or sorter.Has("sale") then sortRows() end
        list:SetData(rows, true)
    end
    ns.RegisterEvent("BAG_UPDATE_DELAYED", updateOwned)
    ns.On("INVENTORY_CHANGED", updateOwned)
    ns.On("AUCTIONS_CHANGED", updateOwned)
    local pendingRefresh = false
    ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function()
        if not page:IsVisible() or pendingRefresh then return end
        pendingRefresh = true
        C_Timer.After(0.5, function() pendingRefresh = false; if page:IsVisible() then list:Refresh() end end)
    end)
    page:SetScript("OnShow", function() page.Compute() end)
    page.Rows = function() return rows end
    sortRows()
    return page
end
