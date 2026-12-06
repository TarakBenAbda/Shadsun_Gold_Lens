-- =============================================================================
-- Shadsun Gold Lens — UI/AnomalyList.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Tableau « Anomalies » (0.21) : annonces anormalement basses trouvées
--      dans la lecture des annonces (Core/Anomalies.lua).
--       - mode "ah" (panneau de l'HDV) : HDV ouvert, résultats au fil de
--         l'analyse, loupe de recherche ;
--       - mode "window" (onglet Opportunités) : dernier scan de chaque HDV,
--         avec son âge.
--      Achat toujours manuel : vérifier le prix affiché par l'HDV.
-- EN : "Anomalies" table: AH panel (live) and main window (last scan per AH).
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
local CONF_COLOR = { [3] = "good", [2] = "warn", [1] = "dim" }

local function makeCols(mode)
    local MK = ns.Market
    local AN = ns.Anomalies
    local cols = {
        { key = "name", label = "Objet", w = 130, flex = true },
        { key = "low", label = "Prix bas/u.", w = 62, right = true, money = true,
            tip = "Prix unitaire de l'annonce la plus basse.", fmt = function(d) return U.Color(U.colors.good, U.MoneyShort(d.low)) end },
        { key = "qty", label = "Qté", w = 34, right = true,
            tip = "Unités en vente sous la marche de prix (toutes les annonces anormalement basses).", fmt = function(d) return U.Group(d.qty or 0) end },
        { key = "next", label = "Suivant/u.", w = 62, right = true, money = true,
            tip = "Prix unitaire de l'annonce suivante, la première au prix normal.", fmt = function(d) return money(d.next) end },
        { key = "usual", label = "Valeur", w = 56, right = true, money = true, menuLabel = "Valeur habituelle",
            tip = "Valeur habituelle de cet HDV (14 jours, application). Vide : inconnue ou variante à suffixe.", fmt = function(d) return money(d.usual) end },
        { key = "resale", label = "Revente", w = 62, right = true, money = true, menuLabel = "Revente conseillée",
            tip = "Revente conseillée : 1 pc sous l'annonce suivante, plafonnée à 110 % de la valeur habituelle.", fmt = function(d) return money(d.resale) end },
        { key = "gain", label = "Gain net", w = 64, right = true, money = true,
            tip = "Revente de toutes les unités basses, moins la commission de l'HDV, le dépôt et le prix d'achat.",
            fmt = function(d) return U.Color(U.colors.good, U.MoneyShort(d.gain, true, true)) end },
        { key = "roi", label = "Rentab.", w = 48, right = true,
            fmt = function(d) return d.roi and (math.floor(d.roi + 0.5) .. " %") or dim("-") end },
        { key = "spd", label = "Ventes/j", w = 40, right = true,
            tip = "Ventes estimées par jour sur cet HDV (application).", fmt = function(d) return d.spd and MK.SalesNum(d.spd) or dim("-") end },
        { key = "conf", label = "Confiance", w = 58,
            tip = "Haute : valeur habituelle connue, annonce suivante cohérente, ventes régulières. Moyenne : un de ces points manque. Basse : valeur habituelle inconnue et peu d'annonces.",
            enum = { { 3, "Haute" }, { 2, "Moyenne" }, { 1, "Basse" } },
            fmt = function(d) return U.Color(U.colors[CONF_COLOR[d.conf] or "dim"], TR(AN.CONF[d.conf] or "?")) end },
        { key = "reason", label = "Raison", w = 130,
            fmt = function(d) return U.Color(U.colors.dim, AN.Reason(d)) end },
    }
    if mode == "window" then
        table.insert(cols, 2, { key = "hdv", label = "HDV", w = 36,
            tip = "HDV du scan.", enum = { { "A", "Alliance" }, { "N", "Neutre" }, { "H", "Horde" } },
            fmt = function(d) return MK.ColorLabel(d.key, true) end })
    end
    local ORDER = { name = 1, hdv = 2, low = 3, qty = 4, next = 5, usual = 6, resale = 7, gain = 8, roi = 9, spd = 10, conf = 11, reason = 12 }
    ns.TK.AddCommonCols(cols, ORDER)
    for _, c in ipairs(cols) do c.order = ORDER[c.key] end
    return cols
end

NUI.PRESETS = {
    { "ess", "Essentiel", { "name", "hdv", "low", "next", "resale", "gain", "conf" } },
    { "std", "Standard", { "name", "hdv", "low", "qty", "next", "resale", "gain", "spd", "conf", "reason" } },
    { "all", "Complet" },
}

function NUI.Build(parent, mode, rowsCount)
    local AN, MK, A = ns.Anomalies, ns.Market, ns.Arbitrage
    rowsCount = rowsCount or 17
    local WIDTH = NUI.WIDTH
    local tableKey = "anom_" .. (mode == "ah" and "ah" or "window")
    local cols = makeCols(mode)
    local page = CreateFrame("Frame", nil, parent)
    page:SetSize(WIDTH, 64 + rowsCount * 20)
    local rows = {}
    local list, header

    local status = W.Text(page, "GameFontHighlightSmall", "", "LEFT", WIDTH - 110)
    status:SetPoint("TOPLEFT", 0, -2)
    status:SetSpacing(2)
    page.status = status

    local sorter = ns.TK.Sorter(tableKey, { default = { "gain", true }, text = { name = true, reason = true, profReq = true },
        get = {
            name = function(d) return U.Fold(d.variant or d.name or "") end,
            reason = function(d) return U.Fold(ns.Anomalies.Reason(d)) end,
            hdv = function(d) return d.key end,
        } })
    page.sorter = sorter
    local function sortRows()
        sorter.Sort(rows)
        header:Update(sorter.Keys())
    end
    local cs = W.ColumnSet(tableKey, cols, { width = WIDTH - 14, locked = { name = true, gain = true },
        presets = NUI.PRESETS, default = "std", iconPad = 20 })
    page.columns = cs
    cs.sorter = sorter
    cs.onSort = function() sortRows(); list:SetData(rows, true) end
    local cf = ns.TK.ColFilters(tableKey, cols, sorter.opts.get)
    page.colFilters = cf
    header = W.Header(page, cols, -44, WIDTH - 14, function(key, shift)
        sorter.Click(key, shift)
        sortRows()
        list:SetData(rows, true)
    end, function(anchor) cs.Menu(anchor) end)
    page.header = header
    ns.TK.SortResetButton(header, sorter, function() sortRows(); list:SetData(rows, true) end)

    list = W.List(page, WIDTH, {
        rows = rowsCount, rowHeight = 20,
        create = function(row)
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
                    local _, msg = A.Search(self:GetParent().data.id)
                    U.Print(msg)
                end, 18, false)
            row.search:SetPoint("RIGHT", -2, 0)
            row.add = W.AddButton(row, function(self) return self:GetParent().data.id end)
            row.add:SetPoint("RIGHT", -22, 0)
            ns.TK.RowClick(row, function(self) ns.UI.ShowItem(self.data.id) end)
            ns.TK.IconTip(row, function(self)
                local d = self.data
                GameTooltip:SetOwner(self.tipOwner, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(d.id)
                if d.variant then GameTooltip:AddLine(TR("Variante : ") .. d.variant, 1, 0.82, 0) end
                GameTooltip:AddLine(string.format(TR("%d annonce(s) basse(s) sur %d · %d unité(s) · coût %s"),
                    d.lowN or 0, d.n or 0, d.qty or 0, U.Money(d.spend or 0, true)), 0.5, 0.9, 0.6, true)
                GameTooltip:AddLine(string.format(TR("Revente conseillée : %s / u. · gain net %s"),
                    U.Money(d.resale or 0, true), U.Money(d.gain or 0, true)), 0.5, 0.9, 0.6, true)
                GameTooltip:AddLine(ns.Anomalies.Reason(d), 0.63, 0.66, 0.71, true)
                GameTooltip:AddLine(TR("Vérifiez le prix affiché par l'HDV avant d'acheter : les annonces datent du scan. Achat manuel."), 1, 0.8, 0.4, true)
                GameTooltip:Show()
            end)
        end,
        update = function(row, d)
            local info = U.ItemInfo(d.id)
            if info then d.name = info.name end
            local inst = U.ItemInstant(d.id)
            row.icon:SetTexture((info and info.icon) or (inst and inst.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
            local cells = row.cells
            cells[1]:SetText(U.QualityName(d.id, d.variant or d.name or ns.Data.names[d.id]) or (TR("Objet n° ") .. d.id))
            for i, c in ipairs(cols) do if c.fmt and not c.hidden then cells[i]:SetText(c.fmt(d)) end end
            row.search:SetShown(A.ahOpen and true or false)
        end,
    })
    list:SetPoint("TOPLEFT", 0, -64)
    page.list = list
    cs.Bind(header, list, 20)
    ns.TK.BindFilters(header, list, cf, cs, sorter, function() page.Refresh() end)
    cs.Apply()
    local colBtn = cs.Button(page)
    colBtn:SetPoint("TOPRIGHT", -14, 0)
    page.columnsButton = colBtn

    -- Clés affichées : HDV ouvert (panneau) ou les trois HDV (fenêtre)
    local function keys()
        if mode == "ah" then return { MK.Current() } end
        return NUI.KEYS
    end

    local function thresholds()
        local c = AN.Config()
        return string.format(TR("Seuils : %d %% sous l'annonce suivante, %d %% sous l'habituel, gain net d'au moins %s (Paramètres › Calculs)."),
            math.floor(c.dropNext * 100 + 0.5), math.floor(c.dropUsual * 100 + 0.5), U.Money(c.minGain, true))
    end

    function page.Refresh()
        wipe(rows)
        local parts = {}
        for _, key in ipairs(keys()) do
            local l, t, live = AN.List(key)
            for _, r in ipairs(l) do
                local d = {}
                for k, v in pairs(r) do d[k] = v end
                d.key = key
                ns.TK.FillItem(d)
                rows[#rows + 1] = d
            end
            local txt
            if live and AN.progress then
                txt = string.format(TR("%s : analyse en cours (%d %%), %d anomalie(s)"), MK.ColorLabel(key),
                    math.floor(AN.progress.done / math.max(1, AN.progress.total) * 100), #l)
            elseif t then
                txt = string.format(TR("%s : %d anomalie(s), scan %s"), MK.ColorLabel(key), #l, U.Ago(t))
            else
                txt = string.format(TR("%s : aucun scan"), MK.ColorLabel(key))
            end
            parts[#parts + 1] = txt
        end
        sortRows()
        list:SetEmptyText(mode == "ah" and TR("Aucune anomalie. Lisez les annonces (scan complet) : l'analyse se fait à la fin de la lecture.")
            or TR("Aucune anomalie. Les anomalies sont détectées en lisant les annonces à l'HDV (scan complet)."))
        list:SetData(rows, true)
        status:SetText(table.concat(parts, " · ") .. cf.Note(#list.data) .. "\n" .. U.Color(U.colors.dim, thresholds()))
    end
    function page.Rows() return rows end

    ns.On("ANOMALIES_CHANGED", function() if page:IsVisible() then page.Refresh() end end)
    ns.On("SETTINGS_CHANGED", function() if page:IsVisible() then page.Refresh() end end)
    page:SetScript("OnShow", function() page.Refresh() end)
    return page
end
