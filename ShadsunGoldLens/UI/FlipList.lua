-- =============================================================================
-- Shadsun Gold Lens — UI/FlipList.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Onglet « Flip » du panneau de l'HDV (0.25) : objets qui se vendent
--      beaucoup, combien d'unités acheter (les moins chères) pour les remettre
--      en vente juste sous le nouveau prix plancher, et la plus-value attendue.
--      Réglages dans l'onglet : budget maximal (0.25.1), ventes par jour
--      minimales, rentabilité minimale, durée de l'enchère (2 h / 8 h / 24 h),
--      autres HDV, plafond habituel.
--       - mode "ah" (panneau de l'HDV) : HDV ouvert, loupe de recherche ;
--       - mode "window" (Opportunités › Flip, 0.25.1) : dernier scan de chaque HDV.
--      Détail par palier sous le tableau (clic sur une ligne).
--      Mises à jour comme les Anomalies : jamais pendant la lecture.
--      Achat toujours manuel : vérifier le prix affiché par l'HDV.
-- EN : "Flip" tab of the AH panel (read only).
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U, W = ns.U, ns.W
local FUI = {}
ns.FlipUI = FUI

FUI.WIDTH = 730
FUI.KEYS = { "A", "N", "H" }
FUI.DETAIL_ROWS = 4

local function dim(t) return U.Color(U.colors.dim, t) end
local function money(v) return v and U.MoneyShort(v) or dim("-") end
local function qty(v) return v and U.Group(v) or dim("-") end

local function makeCols(mode)
    local MK = ns.Market
    local cols = {
        { key = "name", label = "Objet", w = 120, flex = true },
        { key = "spd", label = "Ventes/j", w = 46, right = true,
            tip = "Ventes estimées par jour sur cet HDV (application). Plus elles sont nombreuses, plus le flip est sûr.",
            fmt = function(d) return d.spd and MK.SalesNum(d.spd) or dim("-") end },
        { key = "low", label = "Prix bas/u.", w = 62, right = true, money = true,
            tip = "Prix unitaire de l'annonce la moins chère (hors vos annonces).", fmt = function(d) return U.Color(U.colors.good, U.MoneyShort(d.low)) end },
        { key = "buyBelow", label = "Acheter sous", w = 70, right = true, money = true,
            tip = "Prix d'arrêt : achetez toutes les annonces dont le prix unitaire est inférieur à ce montant ; arrêtez-vous quand la moins chère qui reste l'atteint. C'est le nouveau prix plancher après vos achats (le « mur »). Reste valable si le nombre d'unités a changé depuis le scan ; surveillez alors l'or dépensé.",
            fmt = function(d) return d.buyBelow and U.Color("ffffd100", U.MoneyShort(d.buyBelow)) or dim("-") end },
        { key = "q", label = "Unités", w = 48, right = true, menuLabel = "Unités à acheter",
            tip = "Unités à acheter (les moins chères, annonce par annonce) : la meilleure plus-value dans votre budget ; sans budget, N max.",
            fmt = function(d) return qty(d.q) end },
        { key = "cost", label = "Coût", w = 62, right = true, money = true,
            tip = "Prix d'achat de ces unités : toujours dans votre budget.", fmt = function(d) return money(d.cost) end },
        { key = "resale", label = "Revente/u.", w = 62, right = true, money = true, menuLabel = "Prix de revente",
            tip = "1 pc sous le nouveau prix le plus bas après vos achats (plafonné par les autres HDV et la valeur habituelle, selon les réglages).",
            fmt = function(d) return d.capped and U.Color(U.colors.warn, U.MoneyShort(d.resale)) or money(d.resale) end },
        { key = "profit", label = "Plus-value", w = 68, right = true, money = true,
            tip = "Revente de ces unités, moins la commission de l'HDV, les dépôts perdus aux remises en vente et le prix d'achat.",
            fmt = function(d)
                local t = U.MoneyShort(d.profit, true, true)
                return d.top and U.Color("ffffd100", t) or U.Color(U.colors.good, t)
            end },
        { key = "roi", label = "Rentab.", w = 46, right = true,
            tip = "Plus-value rapportée au coût d'achat.", fmt = function(d) return d.roi and (math.floor(d.roi + 0.5) .. " %") or dim("-") end },
        { key = "relists", label = "Remises", w = 48, right = true, menuLabel = "Remises en vente estimées",
            tip = "Mises en vente estimées pour tout écouler = unités ÷ (ventes par jour × durée de l'enchère ÷ 24), arrondi au-dessus. 1 = tout part pendant une enchère. Suppose que vous captez toutes les ventes de l'HDV (vous êtes le moins cher) : estimation optimiste. Vide : ventes par jour inconnues.",
            fmt = function(d)
                if not d.relists then return dim("-") end
                return U.Color(d.relists <= 1 and U.colors.good or U.colors.warn, tostring(d.relists))
            end },
        { key = "deposit", label = "Dépôt", w = 54, right = true, money = true,
            tip = "Dépôt avancé pour mettre ces unités en vente (rendu si l'objet se vend). Estimation : prix de vente au marchand × taux de la durée, 1 pa au moins par annonce.",
            fmt = function(d) return money(d.deposit) end },
        -- Sans budget (facultatives) / without budget (optional)
        { key = "qFull", label = "N max.", w = 48, right = true, menuLabel = "N max. (sans budget)",
            tip = "Unités à acheter pour la plus grande plus-value, sans limite de budget.", fmt = function(d) return qty(d.qFull) end },
        { key = "cFull", label = "Coût max.", w = 62, right = true, money = true, menuLabel = "Coût de N max.",
            tip = "Prix d'achat de N max. (sans limite de budget).", fmt = function(d) return money(d.cFull) end },
        { key = "gFull", label = "P.-v. max.", w = 64, right = true, money = true, menuLabel = "Plus-value de N max.",
            tip = "Plus-value de N max. : ce que la stratégie rapporterait avec assez d'or.",
            fmt = function(d) return d.gFull and U.MoneyShort(d.gFull, true, true) or dim("-") end },
    }
    if mode == "window" then
        table.insert(cols, 2, { key = "hdv", label = "HDV", w = 40,
            tip = "HDV du scan.", enum = { { "A", "Alliance" }, { "N", "Neutre" }, { "H", "Horde" } },
            enumGet = function(d) return d.key end,
            fmt = function(d) return MK.ColorLabel(d.key, true) end })
    end
    local ORDER = { name = 1, hdv = 1.5, spd = 2, low = 3, buyBelow = 4, q = 6, cost = 7, resale = 8, profit = 9, roi = 10, relists = 11, deposit = 12, qFull = 13, cFull = 14, gFull = 15 }
    ns.TK.AddCommonCols(cols, ORDER)
    for _, c in ipairs(cols) do c.order = ORDER[c.key] end
    return cols
end

FUI.ORDER = { "name", "hdv", "spd", "low", "buyBelow", "q", "cost", "resale", "profit", "roi", "relists", "deposit", "qFull", "cFull", "gFull", "pA", "pN", "pH" }
function FUI.Presets(getKey)
    local TK = ns.TK
    return {
        { "ess", "Essentiel", { "name", "hdv", "spd", "buyBelow", "q", "cost", "profit" } },
        { "std", "Standard", function()
            -- 0.25.2 : prix des autres HDV retirés du modèle (colonnes facultatives)
            return TK.Keys("name", "hdv", "spd", "low", "buyBelow", "q", "cost", "resale", "profit", "roi", "relists")
        end },
        { "all", "Complet" },
    }
end
function FUI.Bands()
    local TK = ns.TK
    local map = TK.Band({}, { TR("Marché"), U.colors.text }, { "spd", "low" })
    TK.Band(map, { TR("Achat dans le budget"), U.colors.title }, { "buyBelow", "q", "cost", "resale", "profit", "roi", "relists", "deposit" })
    TK.Band(map, { TR("Sans budget"), U.colors.good }, { "qFull", "cFull", "gFull" })
    return TK.Band(map, { TR("Autres HDV"), U.colors.dim }, { "pA", "pN", "pH", "qA", "qN", "qH", "sA", "sN", "sH" })
end

-- Ligne affichée d'un résultat pour un budget (pc, nil = sans limite).
-- Nil si aucun palier ne tient dans le budget.
function FUI.Row(r, key, budget)
    local FL = ns.Flip
    local st = FL.Pick(r, budget)
    if not st then return nil end
    local m = r.max
    return { id = r.id, key = key, spd = r.spd, usual = r.usual, low = r.low, steps = r.steps, max = m, pick = st,
        buyBelow = st.next, q = st.q, cost = st.cost, resale = st.resale, profit = st.profit, roi = st.roi or (st.cost > 0 and st.profit / st.cost * 100 or nil),
        relists = st.relists, deposit = st.deposit, capped = st.capped,
        qFull = m.q, cFull = m.cost, gFull = m.profit }
end

function FUI.Build(parent, mode, rowsCount)
    local FL, MK, A = ns.Flip, ns.Market, ns.Arbitrage
    rowsCount = rowsCount or 10
    local WIDTH = mode == "window" and 812 or FUI.WIDTH
    -- 0.25.1 : nouvelle clé (colonnes changées depuis la 0.25.0) / new key
    -- 0.25.2 : colonne « Acheter sous », autres HDV retirés du modèle → nouvelles clés
    local tableKey = mode == "window" and "flip2_window" or "flip3_ah"
    local cols = makeCols(mode)
    local DR = FUI.DETAIL_ROWS
    local headerTop, listTop = -150, -170
    local page = CreateFrame("Frame", nil, parent)
    page:SetSize(WIDTH, -listTop + rowsCount * 20 + 36 + DR * 18)
    local rows = {}
    local list, header
    local state = { frozen = false, newPending = false, minProfit = nil, selId = nil, selKey = nil }
    local filt = ns.Filters.New()
    local extra = ns.TK.NewExtra(false)
    page.state = state
    local function S() return ns.settings.flip end

    -- --- Ligne 1 : état, figer, actualiser ----------------------------------------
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

    -- Champ numérique avec libellé ; y = ligne (premier champ de la ligne)
    local function numEdit(label, w, get, set, anchor, gap, tipTitle, tipText, y)
        local l = W.Text(page, "GameFontNormalSmall", label)
        if anchor then l:SetPoint("LEFT", anchor, "RIGHT", gap or 14, 0) else l:SetPoint("TOPLEFT", 0, y or -34) end
        local e = W.Edit(page, w, function(self) set(self:GetText()); self:SetText(get()) end)
        e:SetPoint("LEFT", l, "RIGHT", 6, 0)
        e:SetText(get())
        e.Refresh = function(self) if not self:HasFocus() then self:SetText(get()) end end
        if tipTitle then
            e:SetScript("OnEnter", function(self) W.ShowTip(self, tipTitle, tipText) end)
            e:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        return e
    end
    local function setting(key, v, minV, maxV)
        v = U.ParseNumber(v)
        if not v then return end
        S()[key] = math.min(maxV, math.max(minV, v))
        ns.Fire("SETTINGS_CHANGED")
    end

    -- --- Ligne 2 : budget (0.25.1), ventes/j, rentabilité, plus-value ------------------
    local budgetEdit = numEdit(TR("Budget max. (po) :"), 50, function()
        local b = FL.Config().budget
        return b and U.Dec(math.floor(b / 100 + 0.5) / 100) or ""
    end, function(v)
        local m = U.ParseMoney(v)
        S().budget = (m and m > 0) and m or nil
        ns.Fire("SETTINGS_CHANGED")
        page.Refresh(false)
    end, nil, nil, TR("Budget maximal"),
        TR("Or que vous voulez engager par objet. Pour chaque objet, la meilleure plus-value dont le coût tient dans ce budget. Vide = sans limite (N max.). Exemples : 100, 2,5, 1 po 20 pa."), -34)
    page.budgetEdit = budgetEdit
    local myGold = W.Button(page, "Mon or", 56, 20, function()
        local ok, m = pcall(GetMoney)
        if ok and type(m) == "number" and m > 0 then S().budget = m; ns.Fire("SETTINGS_CHANGED"); budgetEdit:Refresh(); page.Refresh(false) end
    end)
    myGold:SetPoint("LEFT", budgetEdit, "RIGHT", 4, 0)
    myGold:SetScript("OnEnter", function(self) W.ShowTip(self, "Mon or", TR("Budget = l'or du personnage connecté.")) end)
    myGold:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.myGoldButton = myGold
    local salesEdit = numEdit(TR("Ventes/j min. :"), 40, function() return U.Dec(S().minSales or 50) end,
        function(v) setting("minSales", v, 0, 100000) end, myGold, nil, TR("Ventes par jour minimales"),
        TR("Seuls les objets qui se vendent au moins autant de fois par jour sur cet HDV sont calculés. 0 = tous, y compris ventes inconnues."))
    page.salesEdit = salesEdit
    local roiEdit = numEdit(TR("Rentab. min. (%) :"), 36, function() return U.Dec(S().minRoi or 5) end,
        function(v) setting("minRoi", v, 0, 1000); page.Refresh(false) end, salesEdit, nil, TR("Rentabilité minimale"),
        TR("Plus-value rapportée au coût d'achat ; en dessous, la ligne est écartée."))
    page.roiEdit = roiEdit
    local profitEdit = numEdit(TR("Plus-value min. (po) :"), 44, function() return state.minProfit and U.Dec(state.minProfit / 10000) or "" end,
        function(v) state.minProfit = U.ParseMoney(v); page.Refresh(false) end, roiEdit)
    page.profitEdit = profitEdit

    -- --- Ligne 3 : durée, autres HDV, plafond habituel ---------------------------------
    local durDrop = W.Dropdown(page, 130, TR("Durée : "), function()
        return string.format(TR("%d h"), FL.Config().duration)
    end, function()
        local cur = FL.Config().duration
        local out = {}
        for _, h in ipairs(FL.DURATIONS) do
            out[#out + 1] = { text = string.format(TR("%d h"), h), value = h, checked = cur == h,
                tip = string.format(TR("Dépôt : %d %% du prix de vente au marchand, rendu si l'objet se vend."), FL.DEPOSIT_PCT[h]) }
        end
        return out
    end, function(v) S().duration = v; ns.Fire("SETTINGS_CHANGED") end,
        TR("Durée de l'enchère à la remise en vente. Elle fixe le dépôt (rendu si l'objet se vend) et le nombre de remises en vente estimé. La commission de l'HDV ne change pas : 5 % à un HDV de faction, 15 % au neutre."))
    durDrop:SetPoint("TOPLEFT", 0, -60)
    page.durationDrop = durDrop
    local capDrop = W.Dropdown(page, 250, TR("Autres HDV : "), function()
        local m = FL.Config().capMode
        return m == "max" and TR("le plus cher des deux") or (m == "off" and TR("ignorés") or TR("le moins cher"))
    end, function()
        local m = FL.Config().capMode
        return { { text = TR("le moins cher"), value = "min", checked = m == "min" },
            { text = TR("le plus cher des deux"), value = "max", checked = m == "max" },
            { text = TR("ignorés"), value = "off", checked = m == "off" } }
    end, function(v) S().capMode = v; ns.Fire("SETTINGS_CHANGED") end,
        TR("Revente plafonnée au prix des autres HDV : au-dessus, les acheteurs vont ailleurs. HDV neutre : le moins cher des HDV de faction (ou le plus cher des deux) ; HDV de faction : le neutre."))
    capDrop:SetPoint("LEFT", durDrop, "RIGHT", 8, 0)
    page.capDrop = capDrop
    local usualEdit = numEdit(TR("Habituel max. (%) :"), 36, function() return U.Dec(S().usualMax or 50) end,
        function(v) setting("usualMax", v, 0, 1000) end, capDrop, 14, TR("Plafond à la valeur habituelle"),
        TR("Revente plafonnée à la valeur habituelle plus ce pourcentage, si le nouveau prix plancher monte anormalement haut. 0 = désactivé."))
    page.usualEdit = usualEdit

    -- --- Ligne 4 : catégorie, qualité, nom ; filtres d'objet ----------------------
    local fbar = ns.Filters.Bar(page, filt, function() page.Refresh(false) end, { 220, 160, 170 })
    fbar:SetPoint("TOPLEFT", 0, -88)
    page.filters = fbar
    local extraBtn = ns.TK.ExtraButton(page, extra, function() page.Refresh(false) end)
    extraBtn:SetPoint("TOPRIGHT", -14, -88)
    page.extraButton = extraBtn

    -- --- Ligne 5 : total ; colonnes -----------------------------------------------------
    local totalBox = CreateFrame("Frame", nil, page)
    totalBox:SetSize(300, 20)
    totalBox:SetPoint("TOPLEFT", 0, -116)
    totalBox:EnableMouse(true)
    local totalText = W.Text(totalBox, "GameFontNormalSmall", "", "LEFT", 300)
    totalText:SetPoint("LEFT", 0, 0)
    totalText:SetWordWrap(false)
    page.totalText = totalText
    local totals = { profit = 0, cost = 0, n = 0 }
    totalBox:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetText(TR("Si vous réalisez toutes les lignes affichées"), 1, 0.82, 0)
        GameTooltip:AddDoubleLine(TR("Plus-value totale"), U.Money(totals.profit, true, true), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine(TR("Coût d'achat à l'HDV"), U.Money(totals.cost, true), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddLine(TR("Le budget s'applique à chaque objet, pas à l'ensemble. Selon les filtres en cours. Vérifiez chaque prix dans l'HDV avant d'acheter."), 0.63, 0.66, 0.71, true)
        GameTooltip:Show()
    end)
    totalBox:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- --- Tableau ----------------------------------------------------------------------
    local sorter = ns.TK.Sorter(tableKey, { default = { "profit", true }, text = { name = true, profReq = true },
        get = { name = function(d) return U.Fold(d.name or "") end, hdv = function(d) return d.key end } })
    page.sorter = sorter
    local detail
    local function sortRows()
        sorter.Sort(rows)
        header:Update(sorter.Keys())
    end
    -- Ligne choisie gardée par objet et HDV (la liste peut être triée ou rechargée)
    local function isSel(d) return d.id == state.selId and d.key == state.selKey end
    local function syncSelection()
        list.selectedIndex = nil
        for i, d in ipairs(list.data) do if isSel(d) then list.selectedIndex = i; break end end
        list:Refresh()
        if detail then detail.Show() end
    end
    local function keys()
        if mode == "ah" then return { MK.Current() } end
        return FUI.KEYS
    end
    local cs = W.ColumnSet(tableKey, cols, { width = WIDTH - 14,
        presets = FUI.Presets(function() return mode == "ah" and MK.Current() or nil end), default = "std", iconPad = 20,
        reserveFn = ns.TK.IconReserve(),
        defaultOrder = function() return FUI.ORDER end, bands = FUI.Bands })
    page.columns, page.cols = cs, cols
    cs.sorter = sorter
    cs.onSort = function() sortRows(); list:SetData(rows, true); syncSelection() end
    local cf = ns.TK.ColFilters(tableKey, cols, sorter.opts.get)
    page.colFilters = cf
    header = W.Header(page, cols, headerTop, WIDTH - 14, function(key, shift)
        sorter.Click(key, shift)
        sortRows()
        list:SetData(rows, true)
        syncSelection()
    end, function(anchor) cs.Menu(anchor) end)
    page.header = header
    ns.TK.SortResetButton(header, sorter, function() sortRows(); list:SetData(rows, true); syncSelection() end)

    list = W.List(page, WIDTH, {
        rows = rowsCount, rowHeight = 20,
        create = function(row)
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
                TR("Lance la recherche de l'objet dans l'hôtel des ventes (Auctionator si présent). L'achat reste manuel : vérifiez le prix affiché."), function(self)
                    local d = self:GetParent().data
                    local _, msg = A.Search(d.id)
                    U.Print(msg)
                end, 18, false)
            row.search:SetPoint("RIGHT", -2, 0)
            row.add = W.AddButton(row, function(self) return self:GetParent().data.id end)
            row.add:SetPoint("RIGHT", -22, 0)
            row.iconX = { add = -22, closed = -2 }
            -- Clic : détail par palier sous le tableau / click: step detail
            ns.TK.RowClick(row, function(self)
                if isSel(self.data) then state.selId, state.selKey = nil, nil
                else state.selId, state.selKey = self.data.id, self.data.key end
                syncSelection()
            end)
            ns.TK.IconTip(row, function(self)
                local d = self.data
                GameTooltip:SetOwner(self.tipOwner, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(d.id)
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(string.format(TR("Achetez toutes les annonces sous %s / u. (%s u. au scan, coût %s), puis revendez à %s / u."),
                    U.Money(d.buyBelow, true), U.Group(d.q), U.Money(d.cost, true), U.Money(d.resale, true)), 1, 0.82, 0, true)
                GameTooltip:AddLine(TR("Dans le budget : ") .. FL.StepText(d.pick), 1, 1, 1, true)
                if d.pick.q ~= d.max.q then GameTooltip:AddLine(TR("N max. : ") .. FL.StepText(d.max), 0.5, 0.9, 0.6, true) end
                if d.capped then GameTooltip:AddLine(TR("Revente plafonnée (autres HDV ou valeur habituelle)."), 1, 0.6, 0.2, true) end
                GameTooltip:AddLine(TR("Cliquez sur la ligne pour le détail par palier. Vérifiez le prix affiché par l'HDV avant d'acheter : les annonces datent du scan. Achat manuel."), 1, 0.8, 0.4, true)
                GameTooltip:Show()
            end)
        end,
        update = function(row, d)
            local info = U.ItemInfo(d.id)
            if info then d.name = info.name else ns.TK.NeedName(list, d.id) end
            local inst = U.ItemInstant(d.id)
            row.icon:SetTexture((info and info.icon) or (inst and inst.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.top:SetShown(d.top and true or false)
            local cells = row.cells
            cells[1]:SetText(U.QualityName(d.id, d.name or ns.Data.names[d.id]) or (TR("Objet n° ") .. d.id))
            for i, c in ipairs(cols) do if c.fmt and not c.hidden then cells[i]:SetText(c.fmt(d)) end end
            -- Loupe : seulement à l'HDV de la ligne / magnifier only at the row's AH
            row.search:SetShown(A.ahOpen and d.key == MK.Current() and true or false)
            ns.TK.CompactIcons(row)
        end,
    })
    list:SetPoint("TOPLEFT", 0, listTop)
    page.list = list
    ns.TK.WatchNames(page, list)
    cs.Bind(header, list, 20)
    ns.TK.BindFilters(header, list, cf, cs, sorter, function() page.Refresh(true) end)
    cs.Apply()
    local colBtn = cs.Button(page)
    colBtn:SetPoint("TOPRIGHT", -14, -114)
    page.columnsButton = colBtn

    -- --- Détail par palier de la ligne choisie / step detail -----------------------------
    detail = CreateFrame("Frame", nil, page)
    detail:SetSize(WIDTH - 14, 30 + DR * 18)
    detail:SetPoint("TOPLEFT", 0, listTop - rowsCount * 20 - 6)
    local rule = detail:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 0, 0)
    rule:SetPoint("TOPRIGHT", 0, 0)
    rule:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.4)
    local dTitle = W.Text(detail, "GameFontNormalSmall", "", "LEFT", WIDTH - 20)
    dTitle:SetPoint("TOPLEFT", 0, -6)
    dTitle:SetWordWrap(false)
    page.detailTitle = dTitle
    -- Colonnes du détail : unités, coût, nouveau plancher, revente, plus-value, rentab., remises
    local DC = { { "q", 60, TR("Unités") }, { "cost", 80, TR("Coût") }, { "next", 96, TR("Acheter sous") }, { "resale", 76, TR("Revente/u.") },
        { "profit", 86, TR("Plus-value") }, { "roi", 56, TR("Rentab.") }, { "relists", 56, TR("Remises") } }
    local function dfmt(key, st)
        if key == "q" then return U.Group(st.q) end
        if key == "roi" then
            local roi = st.roi or (st.cost > 0 and st.profit / st.cost * 100 or nil)
            return roi and (math.floor(roi + 0.5) .. " %") or "-"
        end
        if key == "relists" then return st.relists and tostring(st.relists) or "-" end
        if key == "profit" then return U.Color(U.colors.good, U.MoneyShort(st.profit, true, true)) end
        return U.MoneyShort(st[key])
    end
    local hx = 0
    for _, c in ipairs(DC) do
        local h = W.Text(detail, "GameFontDisableSmall", c[3], "RIGHT", c[2])
        h:SetPoint("TOPLEFT", hx, -22)
        hx = hx + c[2] + 6
    end
    local dlist = W.List(detail, WIDTH - 14, {
        rows = DR, rowHeight = 18,
        create = function(row)
            row.cells = {}
            local x = 0
            for i, c in ipairs(DC) do
                local fs = W.Text(row, "GameFontHighlightSmall", "", "RIGHT", c[2])
                fs:SetPoint("LEFT", x, 0)
                fs:SetWordWrap(false)
                row.cells[i] = fs
                x = x + c[2] + 6
            end
            row.mark = W.Text(row, "GameFontNormalSmall", "", "LEFT", WIDTH - 40 - x)
            row.mark:SetPoint("LEFT", x + 4, 0)
            row.mark:SetWordWrap(false)
        end,
        update = function(row, st)
            local d = detail.cur
            local over = d and d.budget and st.cost > d.budget
            for i, c in ipairs(DC) do
                local t = dfmt(c[1], st)
                row.cells[i]:SetText(over and dim((t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) or t)
            end
            -- Paliers comparés par quantité (les tables enregistrées ne sont plus partagées)
            local marks = {}
            if d and st.q == d.pick.q then marks[#marks + 1] = U.Color("ffffd100", d.budget and TR("dans le budget") or TR("N max.")) end
            if d and d.budget and st.q == d.max.q and d.pick.q ~= d.max.q then marks[#marks + 1] = U.Color(U.colors.good, TR("N max.")) end
            if over then marks[#marks + 1] = dim(TR("hors budget")) end
            if st.capped then marks[#marks + 1] = U.Color(U.colors.warn, TR("plafonnée")) end
            row.mark:SetText(table.concat(marks, " · "))
        end,
    })
    dlist:SetPoint("TOPLEFT", 0, -36)
    page.detailList = dlist
    function detail.Show()
        local d
        for _, r in ipairs(list.data) do if isSel(r) then d = r; break end end
        detail.cur = d
        if not d then
            dTitle:SetText(dim(TR("Cliquez sur une ligne pour voir le détail par palier : combien acheter, à quel prix revendre, pour quelle plus-value.")))
            dlist:SetEmptyText("")
            dlist:SetData({})
            return
        end
        local name = U.QualityName(d.id, d.name or ns.Data.names[d.id]) or (TR("Objet n° ") .. d.id)
        dTitle:SetText(string.format(TR("%s : %d palier(s) rentable(s), du moins cher au plus cher"), name, #(d.steps or {})))
        -- N max. au-delà des paliers gardés : ajouté à la fin / max beyond kept steps
        local steps, hasMax = {}, false
        for _, st in ipairs(d.steps or {}) do steps[#steps + 1] = st; if st.q == d.max.q then hasMax = true end end
        if not hasMax then steps[#steps + 1] = d.max end
        dlist:SetData(steps)
    end
    page.detail = detail

    function page.UpdateStatus()
        local parts = {}
        for _, key in ipairs(keys()) do
            local l, t = FL.List(key)
            local txt
            if A.processing and A.readingKey == key then txt = string.format(TR("%s : lecture des annonces en cours"), MK.ColorLabel(key, mode == "window"))
            elseif t then txt = string.format(TR("%s : %d objet(s) à flipper, scan %s"), MK.ColorLabel(key, mode == "window"), #l, U.Ago(t))
            else txt = string.format(TR("%s : aucun scan"), MK.ColorLabel(key, mode == "window")) end
            parts[#parts + 1] = txt
        end
        local tail = ""
        if state.frozen then tail = U.Color(U.colors.warn, TR(" · liste figée")) end
        if state.newPending then tail = tail .. U.Color(U.colors.deal, TR(" · nouveaux résultats : cliquez sur Actualiser")) end
        local note = mode == "ah" and MK.StatsNote(MK.Current()) or ""
        status:SetText(note .. table.concat(parts, " · ") .. tail .. cf.Note(#list.data))
        if state.newPending then refreshBtn:LockHighlight() else refreshBtn:UnlockHighlight() end
        budgetEdit:Refresh(); salesEdit:Refresh(); roiEdit:Refresh(); usualEdit:Refresh()
        durDrop:Refresh(); capDrop:Refresh()
    end

    local function emptyText()
        if ns.Filters.Active(filt) or state.minProfit or ns.TK.ExtraCount(extra) > 0 then
            return TR("Aucune ligne avec ces filtres.")
        end
        if FL.Config().budget then return TR("Aucun flip rentable dans ce budget. Augmentez le budget, ou baissez la rentabilité ou les ventes par jour minimales.") end
        return mode == "ah" and TR("Aucun objet à flipper. Lisez les annonces (scan complet) : le calcul se fait à la fin de la lecture. Les ventes par jour viennent de l'application (mise à jour des prix).")
            or TR("Aucun objet à flipper. Le calcul se fait en lisant les annonces à l'HDV (scan complet). Les ventes par jour viennent de l'application (mise à jour des prix).")
    end

    -- keep = true : mise à jour en place (position de défilement conservée)
    function page.Refresh(keep)
        wipe(rows)
        state.newPending = false
        local c = FL.Config()
        for _, key in ipairs(keys()) do
            for _, r in ipairs((FL.List(key))) do
                local d = FUI.Row(r, key, c.budget)
                if d then
                    d.budget = c.budget
                    d.name = ns.Data.names[d.id]
                    ns.TK.FillItem(d)
                    if (d.roi or 0) >= c.minRoi and (not state.minProfit or d.profit >= state.minProfit) and not ns.TK.IsIgnored(d.id)
                        and ns.Filters.Match(filt, d.id, d.name) and ns.TK.MatchExtra(extra, d) then
                        rows[#rows + 1] = d
                    end
                end
            end
        end
        -- Trois meilleures plus-values / best three
        local best = {}
        for _, d in ipairs(rows) do best[#best + 1] = d end
        table.sort(best, function(a, b) return a.profit > b.profit end)
        for i = 1, math.min(3, #best) do best[i].top = true end
        sortRows()
        list:SetEmptyText(emptyText())
        list:SetData(rows, keep)
        totals.profit, totals.cost, totals.n = 0, 0, 0
        for _, d in ipairs(list.data) do
            totals.profit, totals.cost, totals.n = totals.profit + (d.profit or 0), totals.cost + (d.cost or 0), totals.n + 1
        end
        local bud = c.budget and (U.Color(U.colors.dim, TR(" · budget ")) .. U.Money(c.budget, true) .. U.Color(U.colors.dim, TR(" par objet"))) or ""
        totalText:SetText((totals.n > 0 and (U.Color(U.colors.title, TR("Tout réaliser : ")) .. U.Color(U.colors.good, U.Money(totals.profit, true, true)))
            or U.Color(U.colors.dim, TR("Tout réaliser : ") .. "—")) .. bud)
        syncSelection()
        page.UpdateStatus()
    end
    function page.Rows() return rows end

    -- Mises à jour : à la fin du calcul seulement, sauf liste figée.
    ns.On("FLIP_CHANGED", function()
        if not page:IsVisible() then state.newPending = false; return end
        if state.frozen then state.newPending = true; page.UpdateStatus() else page.Refresh(true) end
    end)
    ns.On("ARBITRAGE_PROGRESS", function() if page:IsVisible() then page.UpdateStatus() end end)
    ns.On("SETTINGS_CHANGED", function() if page:IsVisible() then page.UpdateStatus() end end)
    ns.On("AH_SHOW", function() cs.Apply(); if page:IsVisible() then page.Refresh(false) end end)
    page:SetScript("OnShow", function()
        -- Lecture faite avant la version 0.25 (ou avant l'ouverture de l'onglet) : calcul
        if A.live and A.liveKey and not FL.Has(A.liveKey) then FL.Rerun() end
        page.Refresh(false)
    end)
    return page
end
