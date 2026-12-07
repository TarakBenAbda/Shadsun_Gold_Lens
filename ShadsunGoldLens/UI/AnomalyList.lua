-- =============================================================================
-- Shadsun Gold Lens — UI/AnomalyList.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Tableau « Anomalies » : annonces anormalement basses trouvées dans la
--      lecture des annonces (Core/Anomalies.lua).
--       - mode "ah" (panneau de l'HDV) : HDV ouvert, loupe de recherche ;
--       - mode "window" (onglet Opportunités) : dernier scan de chaque HDV.
--      0.23 : erreurs de mise en vente — seuils modifiables dans l'onglet,
--      colonne Profondeur (annonces au prix suivant) au lieu de la confiance.
--      0.22 : mises à jour comme HDV » PNJ (jamais pendant la lecture ou
--      l'analyse ; « Figer la liste », « Actualiser »), filtres (catégorie,
--      qualité, nom, gain, confiance, prix max., objets liés), colonnes par
--      rôle (annonces basses, marché, revente), confiance basse en bas,
--      3 meilleurs gains surlignés, raison dans l'infobulle.
--      Achat toujours manuel : vérifier le prix affiché par l'HDV.
-- EN : "Anomalies" table (AH panel and main window).
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U, W = ns.U, ns.W
local NUI = {}
ns.AnomUI = NUI

NUI.WIDTH = 730
NUI.KEYS = { "A", "N", "H" }

local function dim(t) return U.Color(U.colors.dim, t) end
local function money(v) return v and U.MoneyShort(v) or dim("-") end
-- Profondeur : 1 annonce au prix suivant = suivant isolé (orange)
local function depthColor(d) return (d.depth or 0) >= 2 and "good" or "warn" end
NUI.DepthColor = depthColor

local function makeCols(mode)
    local MK = ns.Market
    local AN = ns.Anomalies
    local cols = {
        { key = "name", label = "Objet", w = 120, flex = true },
        { key = "low", label = "Prix bas/u.", w = 62, right = true, money = true,
            tip = "Prix unitaire de l'annonce la plus basse.", fmt = function(d) return U.Color(U.colors.good, U.MoneyShort(d.low)) end },
        { key = "qty", label = "Qté", w = 34, right = true,
            tip = "Unités en vente sous la marche de prix (toutes les annonces anormalement basses).", fmt = function(d) return U.Group(d.qty or 0) end },
        { key = "next", label = "Suivant/u.", w = 62, right = true, money = true,
            tip = "Prix unitaire de l'annonce suivante, la première au prix normal.", fmt = function(d) return money(d.next) end },
        { key = "usual", label = "Habituel", w = 58, right = true, money = true, menuLabel = "Valeur habituelle",
            tip = "Valeur habituelle de cet HDV (14 jours, application). Vide : inconnue ou variante à suffixe.", fmt = function(d) return money(d.usual) end },
        { key = "spd", label = "Ventes/j", w = 40, right = true,
            tip = "Ventes estimées par jour sur cet HDV (application).", fmt = function(d) return d.spd and MK.SalesNum(d.spd) or dim("-") end },
        { key = "resale", label = "Conseillée", w = 62, right = true, money = true, menuLabel = "Revente conseillée",
            tip = "Revente conseillée : 1 pc sous l'annonce suivante, plafonnée à 110 % de la valeur habituelle.", fmt = function(d) return money(d.resale) end },
        { key = "gain", label = "Gain net", w = 66, right = true, money = true,
            tip = "Revente de toutes les unités basses, moins la commission de l'HDV, le dépôt et le prix d'achat.",
            fmt = function(d)
                local t = U.MoneyShort(d.gain, true, true)
                return d.top and U.Color("ffffd100", t) or U.Color(U.colors.good, t)
            end },
        { key = "roi", label = "Rentab.", w = 48, right = true,
            fmt = function(d) return d.roi and (math.floor(d.roi + 0.5) .. " %") or dim("-") end },
        { key = "depth", label = "Profondeur", w = 62, right = true,
            tip = "Nombre d'annonces à moins de 10 % du prix suivant. 1 = suivant isolé : le prix de revente est moins sûr ; ces lignes sont triées en bas.",
            fmt = function(d) return U.Color(U.colors[depthColor(d)], tostring(d.depth or "?")) end },
        { key = "cap", label = "Plafond", w = 82, right = true, menuLabel = "Plafond des autres HDV",
            tip = "Prix le plus bas de l'autre HDV qui plafonne la revente (réglage « Autres HDV »). « inconnu » : pas de prix sur les autres HDV (variante à suffixe, objet absent).",
            fmt = function(d)
                if d.cap then return U.MoneyShort(d.cap) .. " " .. MK.ColorLabel(d.capKey, true) end
                return dim(d.noCap and TR("inconnu") or "-")
            end },
        { key = "reason", label = "Raison", w = 150,
            tip = "Détail de la détection ; aussi dans l'infobulle de l'icône.",
            fmt = function(d) return dim(AN.Reason(d)) end },
    }
    if mode == "window" then
        table.insert(cols, 2, { key = "hdv", label = "HDV", w = 40,
            tip = "HDV du scan.", enum = { { "A", "Alliance" }, { "N", "Neutre" }, { "H", "Horde" } },
            enumGet = function(d) return d.key end,
            fmt = function(d) return MK.ColorLabel(d.key, true) end })
    end
    local ORDER = { name = 1, hdv = 2, low = 3, qty = 4, next = 5, depth = 6, usual = 7, spd = 8, resale = 9, gain = 10, roi = 11, cap = 11.5, reason = 12 }
    ns.TK.AddCommonCols(cols, ORDER)
    for _, c in ipairs(cols) do c.order = ORDER[c.key] end
    return cols
end

-- 0.24.1 : prix des autres HDV affichés par défaut pour comparer (HDV ouvert :
-- les deux autres ; fenêtre principale : les trois). getKey() = HDV ouvert ou nil.
function NUI.OtherKeys(getKey)
    local k = getKey and getKey()
    local out = {}
    for _, h in ipairs({ "A", "N", "H" }) do if h ~= k then out[#out + 1] = "p" .. h end end
    return out
end
function NUI.MakePresets(getKey)
    local TK = ns.TK
    return {
        { "ess", "Essentiel", { "name", "hdv", "low", "qty", "next", "gain" } },
        { "std", "Standard", function()
            return TK.Keys("name", "hdv", "low", "qty", "next", "depth", "spd", "resale", "gain", "roi", NUI.OtherKeys(getKey))
        end },
        { "all", "Complet" },
    }
end
NUI.PRESETS = NUI.MakePresets(nil)
NUI.ORDER = { "name", "hdv", "low", "qty", "next", "depth", "usual", "spd", "resale", "gain", "roi", "cap", "pA", "pN", "pH", "reason" }
function NUI.Bands()
    local TK = ns.TK
    local map = TK.Band({}, { TR("Annonces basses"), U.colors.good }, { "low", "qty" })
    TK.Band(map, { TR("Marché"), U.colors.text }, { "next", "depth", "usual", "spd" })
    TK.Band(map, { TR("Revente"), U.colors.title }, { "resale", "gain", "roi" })
    return TK.Band(map, { TR("Autres HDV"), U.colors.dim }, { "cap", "pA", "pN", "pH", "qA", "qN", "qH", "sA", "sN", "sH" })
end

-- Tri : les lignes au suivant isolé restent en bas, sauf tri par la profondeur.
function NUI.SinkLow(rows, sorter)
    local k = sorter.Keys()
    if k[1] and k[1][1] == "depth" then return end
    local hi, lo = {}, {}
    for _, d in ipairs(rows) do if (d.depth or 0) < 2 then lo[#lo + 1] = d else hi[#hi + 1] = d end end
    wipe(rows)
    for _, d in ipairs(hi) do rows[#rows + 1] = d end
    for _, d in ipairs(lo) do rows[#rows + 1] = d end
end

function NUI.Build(parent, mode, rowsCount)
    local AN, MK, A = ns.Anomalies, ns.Market, ns.Arbitrage
    rowsCount = rowsCount or 16
    local WIDTH = mode == "window" and 812 or NUI.WIDTH   -- 0.24 : toute la largeur de la fenêtre
    local tableKey = "anom_" .. (mode == "ah" and "ah" or "window")
    local cols = makeCols(mode)
    local page = CreateFrame("Frame", nil, parent)
    page:SetSize(WIDTH, 146 + rowsCount * 20)
    local rows = {}
    local list, header
    local state = { frozen = false, newPending = false, minGain = nil, maxPrice = nil, minDepth = 1 }
    local filt = ns.Filters.New()
    local extra = ns.TK.NewExtra(false)
    page.state = state

    -- --- Ligne 1 : état, figer, actualiser / status, freeze, refresh -------------
    local status = W.Text(page, "GameFontHighlightSmall", "", "LEFT", WIDTH - 260)
    status:SetPoint("TOPLEFT", 0, -4)
    status:SetWordWrap(false)
    page.status = status
    local refreshBtn = W.Button(page, "Actualiser", 96, 22, function() page.Refresh(true) end)
    refreshBtn:SetPoint("TOPRIGHT", -14, 0)
    page.refreshButton = refreshBtn
    local freeze = W.Check(page, TR("Figer la liste"), function() return state.frozen end, function(v)
        state.frozen = v
        if not v and state.newPending then page.Refresh(true) else page.UpdateStatus() end
    end, TR("Arrête les mises à jour automatiques de la liste (les lignes ne bougent plus). Décochez ou cliquez sur « Actualiser » pour appliquer les nouvelles données."))
    freeze:SetPoint("RIGHT", refreshBtn, "LEFT", -96, 0)
    page.freeze = freeze

    -- --- Ligne 2 : seuils de détection (modifiables ici) et filtres ----------------
    -- Écart minimal et unités maximales : réglages de la détection (Paramètres ›
    -- Calculs), appliqués tout de suite à la dernière lecture si l'HDV est ouvert.
    local function numEdit(label, w, get, set, anchor, gap)
        local l = W.Text(page, "GameFontNormalSmall", label)
        if anchor then l:SetPoint("LEFT", anchor, "RIGHT", gap or 14, 0) else l:SetPoint("TOPLEFT", 0, -34) end
        local e = W.Edit(page, w, function(self) set(self:GetText()); self:SetText(get()) end)
        e:SetPoint("LEFT", l, "RIGHT", 6, 0)
        e:SetText(get())
        e.Refresh = function(self) if not self:HasFocus() then self:SetText(get()) end end
        return e
    end
    local function setting(key, v, minV, maxV)
        v = U.ParseNumber(v)
        if not v then return end
        ns.settings.anomalies[key] = math.min(maxV, math.max(minV, v))
        ns.Fire("SETTINGS_CHANGED")
    end
    local dropEdit = numEdit(TR("Écart min. (%) :"), 36, function() return U.Dec(ns.settings.anomalies.dropNext or 30) end,
        function(v) setting("dropNext", v, 5, 95) end)
    page.dropEdit = dropEdit
    local unitsEdit = numEdit(TR("Unités max. :"), 36, function() return U.Dec(ns.settings.anomalies.maxUnits or 3) end,
        function(v) setting("maxUnits", math.floor(U.ParseNumber(v) or 3), 0, 1000) end, dropEdit)
    page.unitsEdit = unitsEdit
    local gainEdit = numEdit(TR("Gain min. (po) :"), 44, function() return state.minGain and U.Dec(state.minGain / 10000) or "" end,
        function(v) state.minGain = U.ParseMoney(v); page.Refresh(false) end, unitsEdit, 18)
    page.gainEdit = gainEdit
    local priceEdit = numEdit(TR("Prix max. (po) :"), 44, function() return state.maxPrice and U.Dec(state.maxPrice / 10000) or "" end,
        function(v) state.maxPrice = U.ParseMoney(v); page.Refresh(false) end, gainEdit)
    page.priceEdit = priceEdit
    local depthDrop = W.Dropdown(page, 140, TR("Profondeur : "), function()
        return state.minDepth == 3 and TR("3 ou plus") or (state.minDepth == 2 and TR("2 ou plus") or TR("toutes"))
    end, function()
        return { { text = TR("toutes"), value = 1, checked = state.minDepth == 1 },
            { text = TR("2 ou plus"), value = 2, checked = state.minDepth == 2 },
            { text = TR("3 ou plus"), value = 3, checked = state.minDepth == 3 } }
    end, function(v) state.minDepth = v; page.Refresh(false) end, TR("Nombre minimal d'annonces au prix suivant (à 10 % près)."))
    depthDrop:SetPoint("TOPRIGHT", -14, -32)
    page.depthDrop = depthDrop
    page.confDrop = depthDrop

    -- --- Ligne 3 : catégorie, qualité, nom ; filtres d'objet ----------------------
    local fbar = ns.Filters.Bar(page, filt, function() page.Refresh(false) end, { 220, 160, 170 })
    fbar:SetPoint("TOPLEFT", 0, -62)
    page.filters = fbar
    local extraBtn = ns.TK.ExtraButton(page, extra, function() page.Refresh(false) end)
    extraBtn:SetPoint("TOPRIGHT", -14, -62)
    page.extraButton = extraBtn

    -- --- Ligne 4 : total, règle ; colonnes / total, rule, columns ----------------------
    local totalBox = CreateFrame("Frame", nil, page)
    totalBox:SetSize(220, 20)
    totalBox:SetPoint("TOPLEFT", 0, -92)
    totalBox:EnableMouse(true)
    local totalText = W.Text(totalBox, "GameFontNormalSmall", "", "LEFT", 220)
    totalText:SetPoint("LEFT", 0, 0)
    totalText:SetWordWrap(false)
    page.totalText = totalText
    local totals = { gain = 0, spend = 0, n = 0 }
    totalBox:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetText(TR("Si vous réalisez toutes les lignes affichées"), 1, 0.82, 0)
        GameTooltip:AddDoubleLine(TR("Gain net total"), U.Money(totals.gain, true, true), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine(TR("Coût d'achat à l'HDV"), U.Money(totals.spend, true), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddLine(TR("Selon les filtres en cours. Vérifiez chaque prix dans l'HDV avant d'acheter."), 0.63, 0.66, 0.71, true)
        if page.thresholds and page.thresholds.text then GameTooltip:AddLine(page.thresholds.text, 0.63, 0.66, 0.71, true) end
        GameTooltip:Show()
    end)
    totalBox:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- Plafond des autres HDV et écart minimal à l'habituel (0.24), réglables ici
    local capDrop = W.Dropdown(page, 250, TR("Autres HDV : "), function()
        local m = AN.Config().capMode
        return m == "max" and TR("le plus cher des deux") or (m == "off" and TR("ignorés") or TR("le moins cher"))
    end, function()
        local m = AN.Config().capMode
        return { { text = TR("le moins cher"), value = "min", checked = m == "min" },
            { text = TR("le plus cher des deux"), value = "max", checked = m == "max" },
            { text = TR("ignorés"), value = "off", checked = m == "off" },
            { text = TR("Écarter les objets sans prix sur les autres HDV"), value = "req", checked = AN.Config().requireCap,
                tip = TR("Coché : un objet (souvent une variante à suffixe) sans prix sur les autres HDV est écarté. Décoché (par défaut) : il est gardé, sans plafond — il peut être absent ailleurs et donc une occasion.") } }
    end, function(v)
        if v == "req" then ns.settings.anomalies.requireCap = not ns.settings.anomalies.requireCap or nil
        else ns.settings.anomalies.capMode = v end
        ns.Fire("SETTINGS_CHANGED")
    end,
        TR("Revente plafonnée au prix des autres HDV : au-dessus, les acheteurs vont ailleurs. HDV neutre : le moins cher des HDV de faction (ou le plus cher des deux) ; HDV de faction : le neutre."))
    capDrop:SetPoint("LEFT", totalBox, "RIGHT", 6, 0)
    page.capDrop = capDrop
    local ul = W.Text(page, "GameFontNormalSmall", TR("Habituel (%) :"))
    ul:SetPoint("LEFT", capDrop, "RIGHT", 14, 0)
    local usualEdit = W.Edit(page, 36, function(self)
        local v = U.ParseNumber(self:GetText())
        if v then ns.settings.anomalies.usualGap = math.min(95, math.max(0, v)); ns.Fire("SETTINGS_CHANGED") end
        self:SetText(U.Dec(ns.settings.anomalies.usualGap or 20))
    end)
    usualEdit:SetPoint("LEFT", ul, "RIGHT", 6, 0)
    usualEdit:SetText(U.Dec(ns.settings.anomalies.usualGap or 20))
    usualEdit:SetScript("OnEnter", function(self)
        W.ShowTip(self, TR("Écart minimal à la valeur habituelle"), TR("Prix bas à moins de ce pourcentage sous la valeur habituelle : c'est le prix normal, pas une erreur. 0 = désactivé."))
    end)
    usualEdit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.usualEdit = usualEdit
    -- Règle en cours : infobulle du total / current rule in the total tooltip
    local thr = { SetText = function(self, t) self.text = t end, GetText = function(self) return self.text end }
    page.thresholds = thr

    -- --- Tableau / table ---------------------------------------------------------------
    local sorter = ns.TK.Sorter(tableKey, { default = { "gain", true }, text = { name = true, reason = true, profReq = true },
        get = {
            name = function(d) return U.Fold(d.variant or d.name or "") end,
            hdv = function(d) return d.key end,
            reason = function(d) return U.Fold(ns.Anomalies.Reason(d)) end,
        } })
    page.sorter = sorter
    local function sortRows()
        sorter.Sort(rows)
        NUI.SinkLow(rows, sorter)
        header:Update(sorter.Keys())
    end
    local cs = W.ColumnSet(tableKey, cols, { width = WIDTH - 14, locked = { name = true, gain = true },
        presets = NUI.MakePresets(function() return mode == "ah" and MK.Current() or nil end), default = "std", iconPad = 20,
        reserveFn = ns.TK.IconReserve(),
        defaultOrder = function() return NUI.ORDER end, bands = NUI.Bands })
    page.columns = cs
    cs.sorter = sorter
    cs.onSort = function() sortRows(); list:SetData(rows, true) end
    local cf = ns.TK.ColFilters(tableKey, cols, sorter.opts.get)
    page.colFilters = cf
    header = W.Header(page, cols, -126, WIDTH - 14, function(key, shift)
        sorter.Click(key, shift)
        sortRows()
        list:SetData(rows, true)
    end, function(anchor) cs.Menu(anchor) end)
    page.header = header
    ns.TK.SortResetButton(header, sorter, function() sortRows(); list:SetData(rows, true) end)

    list = W.List(page, WIDTH, {
        rows = rowsCount, rowHeight = 20,
        create = function(row)
            -- Pastille de profondeur : filet de couleur à gauche de la ligne
            row.conf = row:CreateTexture(nil, "ARTWORK")
            row.conf:SetSize(3, 16)
            row.conf:SetPoint("LEFT", -6, 0)
            -- Trois meilleurs gains : fond doré / best three gains highlighted
            row.top = row:CreateTexture(nil, "BACKGROUND")
            row.top:SetAllPoints()
            row.top:SetColorTexture(1, 0.82, 0, 0.10)
            row.top:Hide()
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(16, 16)
            row.icon:SetPoint("LEFT", 0, 0)
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.cells = {}
            for i, c in ipairs(cols) do
                local fs = W.Text(row, "GameFontHighlightSmall", "", c.right and "RIGHT" or "LEFT", i == 1 and (c.w - 20) or c.w)
                fs:SetPoint("LEFT", i == 1 and 20 or 0, 0)
                fs:SetWordWrap(false)
                row.cells[i] = fs
            end
            row.search = W.IconButton(row, W.ICON_SEARCH, TR("Rechercher dans l'HDV"),
                TR("Lance la recherche de l'objet dans l'hôtel des ventes (Auctionator si présent) ; variante : nom complet exact. L'achat reste manuel : vérifiez le prix affiché."), function(self)
                    local d = self:GetParent().data
                    local _, msg = A.Search(d.id, d.variant)
                    U.Print(msg)
                end, 18, false)
            row.search:SetPoint("RIGHT", -2, 0)
            row.add = W.AddButton(row, function(self) return self:GetParent().data.id end)
            row.add:SetPoint("RIGHT", -22, 0)
            row.iconX = { add = -22, closed = -2 }
            ns.TK.RowClick(row, function(self) ns.UI.ShowItem(self.data.id) end)
            ns.TK.IconTip(row, function(self)
                local d = self.data
                GameTooltip:SetOwner(self.tipOwner, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(d.id)
                if d.variant then GameTooltip:AddLine(TR("Variante : ") .. d.variant, 1, 0.82, 0) end
                GameTooltip:AddLine(" ")
                GameTooltip:AddDoubleLine(TR("Profondeur"), string.format(TR("%d annonce(s) au prix suivant"), d.depth or 0), 1, 0.82, 0, 1, 1, 1)
                GameTooltip:AddLine(AN.Reason(d), 0.63, 0.66, 0.71, true)
                GameTooltip:AddLine(string.format(TR("%d annonce(s) basse(s) sur %d · %d unité(s) · coût %s"),
                    d.lowN or 0, d.n or 0, d.qty or 0, U.Money(d.spend or 0, true)), 0.5, 0.9, 0.6, true)
                GameTooltip:AddLine(string.format(TR("Revente conseillée : %s / u. · gain net %s"),
                    U.Money(d.resale or 0, true), U.Money(d.gain or 0, true)), 0.5, 0.9, 0.6, true)
                GameTooltip:AddLine(TR("Vérifiez le prix affiché par l'HDV avant d'acheter : les annonces datent du scan. Achat manuel."), 1, 0.8, 0.4, true)
                GameTooltip:Show()
            end)
        end,
        update = function(row, d)
            local info = U.ItemInfo(d.id)
            if info then d.name = info.name else ns.TK.NeedName(list, d.id) end
            local inst = U.ItemInstant(d.id)
            row.icon:SetTexture((info and info.icon) or (inst and inst.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
            local r, g, b = U.HexColor(U.colors[depthColor(d)])
            row.conf:SetColorTexture(r, g, b, 0.9)
            row.top:SetShown(d.top and true or false)
            local cells = row.cells
            cells[1]:SetText(U.QualityName(d.id, d.variant or d.name or ns.Data.names[d.id]) or (TR("Objet n° ") .. d.id))
            for i, c in ipairs(cols) do if c.fmt and not c.hidden then cells[i]:SetText(c.fmt(d)) end end
            row.search:SetShown(A.ahOpen and true or false)
            ns.TK.CompactIcons(row)
        end,
    })
    list:SetPoint("TOPLEFT", 0, -146)
    page.list = list
    ns.TK.WatchNames(page, list)
    cs.Bind(header, list, 20)
    ns.TK.BindFilters(header, list, cf, cs, sorter, function() page.Refresh(true) end)
    cs.Apply()
    local colBtn = cs.Button(page)
    colBtn:SetPoint("TOPRIGHT", -14, -90)
    page.columnsButton = colBtn

    -- Clés affichées : HDV ouvert (panneau) ou les trois HDV (fenêtre)
    local function keys()
        if mode == "ah" then return { MK.Current() } end
        return NUI.KEYS
    end

    function page.UpdateStatus()
        local parts = {}
        for _, key in ipairs(keys()) do
            local l, t = AN.List(key)
            local pct, found, waitN = AN.Progress(key)
            local txt
            if pct and waitN and waitN > 0 and pct >= 100 then
                txt = string.format(TR("%s : attente des informations de %d objet(s), %d anomalie(s)"), MK.ColorLabel(key, mode == "window"), waitN, found)
            elseif pct then
                txt = string.format(TR("%s : analyse en cours (%d %%), %d anomalie(s)"), MK.ColorLabel(key, mode == "window"), pct, found)
            elseif t then
                txt = string.format(TR("%s : %d anomalie(s), scan %s"), MK.ColorLabel(key, mode == "window"), #l, U.Ago(t))
            else
                txt = string.format(TR("%s : aucun scan"), MK.ColorLabel(key, mode == "window"))
            end
            parts[#parts + 1] = txt
        end
        local tail = ""
        if state.frozen then tail = U.Color(U.colors.warn, TR(" · liste figée")) end
        if state.newPending then tail = tail .. U.Color(U.colors.deal, TR(" · nouveaux résultats : cliquez sur Actualiser")) end
        status:SetText(table.concat(parts, " · ") .. tail .. cf.Note(#list.data))
        if state.newPending then refreshBtn:LockHighlight() else refreshBtn:UnlockHighlight() end
        local c = AN.Config()
        thr:SetText(string.format(TR("Règle : %d unité(s) au plus, %d %% sous l'annonce suivante, gain net d'au moins %s."),
            c.maxUnits, math.floor(c.dropNext * 100 + 0.5), U.Money(c.minGain, true)) .. cf.Note(#list.data))
        dropEdit:Refresh(); unitsEdit:Refresh()
        if not usualEdit:HasFocus() then usualEdit:SetText(U.Dec(ns.settings.anomalies.usualGap or 20)) end
        capDrop:Refresh()
    end

    local function emptyText()
        if ns.Filters.Active(filt) or state.minGain or state.maxPrice or state.minDepth > 1 or ns.TK.ExtraCount(extra) > 0 then
            return TR("Aucune ligne avec ces filtres.")
        end
        return mode == "ah" and TR("Aucune anomalie. Lisez les annonces (scan complet) : l'analyse se fait à la fin de la lecture.")
            or TR("Aucune anomalie. Les anomalies sont détectées en lisant les annonces à l'HDV (scan complet).")
    end

    -- keep = true : mise à jour en place (position de défilement conservée)
    function page.Refresh(keep)
        wipe(rows)
        state.newPending = false
        for _, key in ipairs(keys()) do
            local l = AN.List(key)
            for _, r in ipairs(l) do
                local d = {}
                for k, v in pairs(r) do d[k] = v end
                d.key = key
                d.name = d.name or ns.Data.names[d.id]
                ns.TK.FillItem(d)
                if (d.depth or 1) >= state.minDepth and (not state.minGain or d.gain >= state.minGain)
                    and (not state.maxPrice or d.low <= state.maxPrice) and not ns.TK.IsIgnored(d.id)
                    and ns.Filters.Match(filt, d.id, d.variant or d.name) and ns.TK.MatchExtra(extra, d) then
                    rows[#rows + 1] = d
                end
            end
        end
        -- Trois meilleurs gains (hors suivant isolé) / best three gains
        local best = {}
        for _, d in ipairs(rows) do if (d.depth or 0) >= 2 then best[#best + 1] = d end end
        table.sort(best, function(a, b) return a.gain > b.gain end)
        for i = 1, math.min(3, #best) do best[i].top = true end
        sortRows()
        list:SetEmptyText(emptyText())
        list:SetData(rows, keep)
        totals.gain, totals.spend, totals.n = 0, 0, 0
        for _, d in ipairs(list.data) do
            totals.gain, totals.spend, totals.n = totals.gain + (d.gain or 0), totals.spend + (d.spend or 0), totals.n + 1
        end
        totalText:SetText(totals.n > 0 and (U.Color(U.colors.title, TR("Tout réaliser : ")) .. U.Color(U.colors.good, U.Money(totals.gain, true, true)))
            or U.Color(U.colors.dim, TR("Tout réaliser : ") .. "—"))
        page.UpdateStatus()
    end
    function page.Rows() return rows end

    -- Mises à jour : jamais pendant l'analyse (ligne d'état seulement) ; à la fin,
    -- sauf liste figée (bouton « Actualiser » en surbrillance).
    ns.On("ANOMALIES_PROGRESS", function() if page:IsVisible() then page.UpdateStatus() end end)
    ns.On("ANOMALIES_CHANGED", function()
        if not page:IsVisible() then state.newPending = false; return end
        if state.frozen then state.newPending = true; page.UpdateStatus() else page.Refresh(true) end
    end)
    ns.On("SETTINGS_CHANGED", function() if page:IsVisible() then page.UpdateStatus() end end)
    ns.On("AH_SHOW", function() cs.Apply(); if page:IsVisible() then page.Refresh(false) end end)
    page:SetScript("OnShow", function() page.Refresh(false) end)
    return page
end
