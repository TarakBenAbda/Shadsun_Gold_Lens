-- =============================================================================
-- Shadsun Gold Lens — UI/TableKit.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Outils communs aux tableaux d'opportunités (0.19) :
--       - infobulle de l'objet au survol de son icône seulement ;
--       - tri sur trois niveaux (clic, Maj+clic, liste « Ordre de tri ») ;
--       - menu du clic droit (fiche, liste, HDV, ignorer) et objets ignorés ;
--       - colonnes « niveau requis », « niveau d'objet », « métier requis » ;
--       - filtres supplémentaires (niveau requis, métier, objets liés).
-- EN : Shared table tools: icon-only item tooltip, 3-level sort, right-click
--      menu and ignored items, item level/profession columns, extra filters.
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U, W = ns.U, ns.W
local TK = {}
ns.TK = TK

-- -----------------------------------------------------------------------------
-- Infobulle au survol de l'icône seulement / item tooltip on the icon only
-- fn(row) construit l'infobulle ; propriétaire : row.tipOwner (l'icône).
-- Clic sur l'icône = clic sur la ligne (gauche ou droit).
-- -----------------------------------------------------------------------------
function TK.IconTip(row, fn)
    local hit = CreateFrame("Button", nil, row)
    hit:SetSize(18, 18)
    hit:SetPoint("CENTER", row.icon, "CENTER", 0, 0)
    hit:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    hit:SetScript("OnClick", function(self, button)
        local r = self:GetParent()
        local h = r:GetScript("OnClick")
        if h and r.data then h(r, button) end
    end)
    hit:SetScript("OnEnter", function(self)
        W.RowHover(self, true)
        local r = self:GetParent()
        if r.data then fn(r) end
    end)
    hit:SetScript("OnLeave", function(self)
        W.RowHover(self, false)
        GameTooltip:Hide()
    end)
    row.tipOwner = hit
    row.iconHit = hit
    return hit
end

-- Zone de survol posée sur une cellule (détail de l'avis, par exemple).
-- Hover area over a table cell (FontString); hidden with its column.
function TK.CellTip(row, cell, fn)
    local hit = CreateFrame("Button", nil, row)
    hit:SetAllPoints(cell)
    hit:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    hit:SetScript("OnClick", function(self, button)
        local r = self:GetParent()
        local h = r:GetScript("OnClick")
        if h and r.data then h(r, button) end
    end)
    hit:SetScript("OnEnter", function(self)
        W.RowHover(self, true)
        local r = self:GetParent()
        if r.data then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            fn(r)
            GameTooltip:Show()
        end
    end)
    hit:SetScript("OnLeave", function(self) W.RowHover(self, false); GameTooltip:Hide() end)
    return hit
end

-- -----------------------------------------------------------------------------
-- Tri sur trois niveaux / three-level sort
-- opts = { default = {clé, desc}, text = {clé=true}, get = {clé=function(d)} }
-- Clic : tri unique (ou inversion) ; Maj+clic : ajoute un niveau (3 au plus)
-- ou inverse un niveau déjà présent. Mémorisé dans settings.sorts[storeKey].
-- -----------------------------------------------------------------------------
TK.MAX_SORT = 3

function TK.Sorter(storeKey, opts)
    local s = { storeKey = storeKey, opts = opts }
    local text = opts.text or {}
    local get = opts.get or {}
    local function defDesc(key) return not text[key] end
    local function keys()
        ns.settings.sorts = ns.settings.sorts or {}
        local k = ns.settings.sorts[storeKey]
        if type(k) ~= "table" or #k == 0 then
            k = { { opts.default[1], opts.default[2] ~= false } }
            ns.settings.sorts[storeKey] = k
        end
        return k
    end
    s.Keys = keys
    function s.Click(key, shift)
        local k = keys()
        if not shift then
            -- Clic simple : tri unique ; sur la colonne principale, sens inversé
            -- (un clic : un sens, le clic suivant : l'autre). 0.19.1 : corrige
            -- « a and not b or c » qui retombait toujours sur le sens par défaut.
            local desc
            if k[1][1] == key then desc = not k[1][2] else desc = defDesc(key) end
            ns.settings.sorts[storeKey] = { { key, desc } }
            return
        end
        for _, e in ipairs(k) do
            if e[1] == key then e[2] = not e[2]; return end
        end
        if #k >= TK.MAX_SORT then k[TK.MAX_SORT] = { key, defDesc(key) } else k[#k + 1] = { key, defDesc(key) } end
    end
    -- Niveau n : clé (nil = retire ce niveau et les suivants) et sens
    function s.SetLevel(n, key, desc)
        local k = keys()
        if not key then
            if n == 1 then return end
            for i = #k, n, -1 do k[i] = nil end
            return
        end
        for i = #k, 1, -1 do if k[i][1] == key and i ~= n then table.remove(k, i) end end
        n = math.min(n, #k + 1)
        k[n] = { key, desc and true or false }
    end
    function s.Set(key, desc) ns.settings.sorts[storeKey] = { { key, desc and true or false } } end
    -- Effacer les tris : retour au tri par défaut du tableau (0.19.1)
    function s.Reset() ns.settings.sorts[storeKey] = { { opts.default[1], opts.default[2] ~= false } } end
    function s.IsDefault()
        local k = keys()
        return #k == 1 and k[1][1] == opts.default[1] and k[1][2] == (opts.default[2] ~= false)
    end
    function s.Primary() local k = keys(); return k[1][1], k[1][2] end
    function s.Has(key) for _, e in ipairs(keys()) do if e[1] == key then return true end end return false end
    local function value(d, key)
        local g = get[key]
        local v
        if g then v = g(d) else v = d[key] end
        if text[key] and v ~= nil then v = U.Fold(tostring(v)) end
        return v
    end
    function s.Compare(a, b)
        for _, e in ipairs(keys()) do
            local va, vb = value(a, e[1]), value(b, e[1])
            if va ~= vb then
                if va == nil then return false end
                if vb == nil then return true end
                if type(va) ~= type(vb) then va, vb = tostring(va), tostring(vb) end
                if e[2] then return va > vb end
                return va < vb
            end
        end
        return (a.id or 0) < (b.id or 0)
    end
    function s.Sort(rows) table.sort(rows, s.Compare) end
    return s
end

-- Bouton « Effacer les tris » au bout de l'en-tête, dans la zone des icônes
-- des lignes (jamais sur une colonne). Grisé quand le tri par défaut est actif.
-- "Clear sorts" button at the end of the header, over the row icons area.
function TK.SortResetButton(header, sorter, onReset)
    local b = CreateFrame("Button", nil, header)
    b:SetSize(16, 16)
    b:SetPoint("RIGHT", header, "RIGHT", -4, 0)
    b:SetNormalTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    b:SetHighlightTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Highlight", "ADD")
    b:SetPushedTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Down")
    function b.Refresh()
        local def = sorter.IsDefault()
        b:SetEnabled(not def)
        b:SetAlpha(def and 0.35 or 1)
    end
    b:SetScript("OnClick", function()
        sorter.Reset()
        if onReset then onReset() end
        b.Refresh()
    end)
    b:SetScript("OnEnter", function(self)
        W.ShowTip(self, TR("Effacer les tris"), TR("Retour au tri par défaut du tableau (un seul niveau)."))
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    header.sortReset = b
    b.Refresh()
    return b
end

-- Libellé d'une colonne pour les menus / column label for menus
local function colLabel(c) return ns.T(c.menuLabel or c.label or c.key) end
TK.ColLabel = colLabel

-- Lignes du menu « Ordre de tri » pour le niveau n / sort menu items
function TK.SortItems(cols, sorter, n)
    local items = {}
    if n > 1 then items[#items + 1] = { text = TR("Aucun"), value = "NONE", checked = not sorter.Keys()[n] } end
    local cur = sorter.Keys()[n]
    for _, c in ipairs(cols) do
        if c.key and not c.noSort then
            local isCur = cur and cur[1] == c.key
            items[#items + 1] = { text = colLabel(c), checked = isCur, children = {
                { text = TR("Décroissant"), value = { c.key, true }, checked = isCur and cur[2] },
                { text = TR("Croissant"), value = { c.key, false }, checked = isCur and not cur[2] },
            } }
        end
    end
    return items
end

function TK.SortText(cols, sorter, n)
    local e = sorter.Keys()[n]
    if not e then return TR("Aucun") end
    for _, c in ipairs(cols) do
        if c.key == e[1] then return colLabel(c) .. (e[2] and TR(" (décroissant)") or TR(" (croissant)")) end
    end
    return TR("Ordre de la liste")
end

-- -----------------------------------------------------------------------------
-- Objets ignorés / ignored items (retirés de tous les tableaux)
-- -----------------------------------------------------------------------------
local function ignored()
    ns.settings.ignored = type(ns.settings.ignored) == "table" and ns.settings.ignored or {}
    return ns.settings.ignored
end
function TK.IsIgnored(id) return id ~= nil and ignored()[id] == true end
function TK.Ignore(id, on)
    if not id then return end
    ignored()[id] = on and true or nil
    ns.Fire("IGNORED_CHANGED")
end
function TK.IgnoredList()
    local out = {}
    for id in pairs(ignored()) do out[#out + 1] = id end
    table.sort(out, function(a, b)
        local na = (U.ItemInfo(a) or {}).name or (ns.Data.names and ns.Data.names[a]) or tostring(a)
        local nb = (U.ItemInfo(b) or {}).name or (ns.Data.names and ns.Data.names[b]) or tostring(b)
        return U.Fold(na) < U.Fold(nb)
    end)
    return out
end
function TK.ItemName(id)
    local info = U.ItemInfo(id)
    return (info and info.name) or (ns.Data.names and ns.Data.names[id]) or (TR("Objet n° ") .. id)
end

-- -----------------------------------------------------------------------------
-- Menu du clic droit sur une ligne / row right-click menu
-- -----------------------------------------------------------------------------
function TK.RowMenu(row)
    local d = row.data
    if not d or not d.id then return end
    local id = d.id
    local ahOpen = ns.Arbitrage and ns.Arbitrage.ahOpen
    local items = {
        { text = TK.ItemName(id), disabled = true },
        { text = TR("Ouvrir la fiche de l'objet"), value = "detail" },
        { text = TR("Ajouter à la liste active"), value = "list" },
        { text = TR("Rechercher dans l'HDV"), value = "search", disabled = not ahOpen },
        { text = TR("Ignorer cet objet"), value = "ignore", color = U.colors.warn },
    }
    W.Menu.Open(row, items, function(v)
        if v == "detail" then ns.UI.ShowItem(id)
        elseif v == "list" then
            local _, msg = ns.Lists.Add(id, 1)
            if msg then U.Print(msg) end
        elseif v == "search" then
            local _, msg = ns.Arbitrage.Search(id)
            if msg then U.Print(msg) end
        elseif v == "ignore" then
            TK.Ignore(id, true)
            U.Print(string.format(TR("%s ignoré : retiré des tableaux (Paramètres pour le rétablir)."), TK.ItemName(id)))
        end
    end)
    local f = W.Menu.levels[1]
    if f and GetCursorPosition and f.SetPoint then
        local x, y = GetCursorPosition()
        local sc = UIParent:GetEffectiveScale()
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / sc, y / sc)
    end
end

-- Clic gauche : action de la ligne ; clic droit : menu. / click handler
function TK.RowClick(row, onLeft)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        if not self.data then return end
        if button == "RightButton" then TK.RowMenu(self) else onLeft(self) end
    end)
end

-- -----------------------------------------------------------------------------
-- Colonnes d'informations de l'objet (0.19) / item info columns
-- -----------------------------------------------------------------------------
function TK.FillItem(d)
    local info = U.ItemInfo(d.id)
    if info then
        d.reqLevel = (info.minLevel and info.minLevel > 1) and info.minLevel or nil
        d.ilvl = (info.ilvl and info.ilvl > 0) and info.ilvl or nil
        d.bindType = info.bindType
    end
    local p = U.ItemProfession(d.id)
    d.profReq = p and p.text or nil
    d.profName = p and p.name or nil
    d.profSkill = p and p.skill or nil
end

function TK.ItemCols()
    local dim = function(t) return U.Color(U.colors.dim, t) end
    return {
        { key = "reqLevel", label = "Niv. req.", w = 46, right = true, menuLabel = "Niveau requis",
            tip = "Niveau requis pour porter ou utiliser l'objet.", fmt = function(d) return d.reqLevel and tostring(d.reqLevel) or dim("-") end },
        { key = "ilvl", label = "Niv. obj.", w = 46, right = true, menuLabel = "Niveau d'objet",
            tip = "Niveau de l'objet (compare deux équipements).", fmt = function(d) return d.ilvl and tostring(d.ilvl) or dim("-") end },
        { key = "profReq", label = "Métier requis", w = 96, menuLabel = "Métier requis",
            tip = "Recettes, patrons, plans, formules : métier et niveau requis pour l'apprendre.",
            fmt = function(d) return d.profReq or dim("-") end },
    }
end
TK.ITEM_ORDER = { reqLevel = 90, ilvl = 91, profReq = 92 }
TK.TEXT_KEYS = { profReq = true }

-- Colonnes « quantité » et « ventes par jour » d'un HDV / quantity and sales columns
-- prefix : clé de base (ex. "buy") ; role : libellé du rôle pour les menus.
function TK.QtySalesCols(prefix, role, w1, w2)
    local MK = ns.Market
    local dim = function(t) return U.Color(U.colors.dim, t) end
    return {
        { key = prefix .. "Qty", label = "Qté", w = w1 or 38, right = true, menuLabel = role .. " : quantité",
            tip = "Quantité en vente sur cet HDV (tous prix confondus).",
            fmt = function(d) local v = d[prefix .. "Qty"]; return v and U.Group(v) or dim("-") end },
        { key = prefix .. "Sales", label = "Ventes/j", w = w2 or 44, right = true, menuLabel = role .. " : ventes par jour",
            tip = "Ventes estimées par jour sur cet HDV (Forever AH : annonces disparues entre deux relevés, achetées ou annulées).",
            fmt = function(d) local v = d[prefix .. "Sales"]; return v and MK.SalesNum(v) or dim("-") end },
    }
end

-- -----------------------------------------------------------------------------
-- Filtres supplémentaires (fenêtre « Filtres ») / extra filters
-- st = { lvMin, lvMax, profs = {nom=true} | nil, hideBoP = bool }
-- -----------------------------------------------------------------------------
function TK.NewExtra(defaultHideBoP)
    return { lvMin = nil, lvMax = nil, profs = nil, hideBoP = defaultHideBoP and true or false }
end

function TK.ExtraCount(st)
    local n = 0
    if st.lvMin or st.lvMax then n = n + 1 end
    if st.profs and next(st.profs) then n = n + 1 end
    if st.hideBoP then n = n + 1 end
    return n
end

-- L'objet passe-t-il les filtres supplémentaires ? (d rempli par TK.FillItem)
function TK.MatchExtra(st, d)
    if not st then return true end
    if st.hideBoP and d.bindType == 1 then return false end
    if st.lvMin or st.lvMax then
        local lv = d.reqLevel or 1
        if st.lvMin and lv < st.lvMin then return false end
        if st.lvMax and lv > st.lvMax then return false end
    end
    if st.profs and next(st.profs) then
        if not d.profName or not st.profs[d.profName] then return false end
    end
    return true
end

-- Métiers connus (noms du jeu, d'après les recettes vues) / known professions
function TK.ProfessionNames()
    local seen, out = {}, {}
    for _, p in pairs(U.profCache) do
        if p and p.name and not seen[p.name] then seen[p.name] = true; out[#out + 1] = p.name end
    end
    local sub = U.SubClassName
    for i = 0, 11 do
        local n = sub and sub(U.RECIPE_CLASS, i)
        if n and not seen[n] and n ~= "" then seen[n] = true; out[#out + 1] = n end
    end
    table.sort(out, function(a, b) return U.Fold(a) < U.Fold(b) end)
    return out
end

-- Fenêtre « Filtres » (niveau requis, métier, objets liés) / extra filters window
function TK.ExtraButton(parent, st, onChange)
    local b = W.Button(parent, "Filtres", 90, 22)
    local function label()
        local n = TK.ExtraCount(st)
        b:SetText(n > 0 and string.format(TR("Filtres (%d)"), n) or TR("Filtres"))
    end
    local win
    local function build()
        win = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        win:SetFrameStrata("DIALOG")
        win:SetBackdrop(W.BACKDROP)
        win:SetBackdropColor(0.06, 0.07, 0.10, 0.98)
        win:SetBackdropBorderColor(0.72, 0.58, 0.32, 1)
        win:EnableMouse(true)
        win:SetClampedToScreen(true)
        win:SetSize(330, 170)
        local title = W.Text(win, "GameFontNormal", TR("Filtres supplémentaires"))
        title:SetPoint("TOPLEFT", 12, -10)
        local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
        local l1 = W.Text(win, "GameFontNormalSmall", TR("Niveau requis de :"))
        l1:SetPoint("TOPLEFT", 12, -42)
        local eMin = W.Edit(win, 40, function(self) st.lvMin = U.ParseNumber(self:GetText()); label(); onChange() end)
        eMin:SetPoint("LEFT", l1, "RIGHT", 8, 0)
        local l2 = W.Text(win, "GameFontNormalSmall", TR("à :"))
        l2:SetPoint("LEFT", eMin, "RIGHT", 10, 0)
        local eMax = W.Edit(win, 40, function(self) st.lvMax = U.ParseNumber(self:GetText()); label(); onChange() end)
        eMax:SetPoint("LEFT", l2, "RIGHT", 8, 0)
        win.eMin, win.eMax = eMin, eMax
        local prof = W.MultiDropdown(win, 300, TR("Métier : "), function()
            local opts = {}
            for _, n in ipairs(TK.ProfessionNames()) do opts[#opts + 1] = { n, n } end
            return opts
        end, function() return st.profs end, function(set) st.profs = set; label(); onChange() end,
            TR("Recettes seulement : métier requis pour les apprendre. Plusieurs choix possibles."))
        prof:SetPoint("TOPLEFT", 12, -72)
        win.prof = prof
        local bop = W.Check(win, TR("Masquer les objets liés quand ramassés"), function() return st.hideBoP end,
            function(v) st.hideBoP = v; label(); onChange() end,
            TR("Un objet lié quand ramassé ne peut pas être revendu à l'hôtel des ventes."))
        bop:SetPoint("TOPLEFT", 10, -102)
        bop.label:SetWidth(270)
        bop.label:SetWordWrap(false)
        win.bop = bop
        local reset = W.Button(win, TR("Tout effacer"), 110, 22, function()
            st.lvMin, st.lvMax, st.profs, st.hideBoP = nil, nil, nil, false
            eMin:SetText(""); eMax:SetText("")
            prof:Refresh(); bop:Refresh()
            label(); onChange()
        end)
        reset:SetPoint("BOTTOMLEFT", 12, 10)
        win:Hide()
        b.window = win
    end
    b:SetScript("OnClick", function(self)
        if not win then build() end
        if win:IsShown() then win:Hide(); return end
        win.eMin:SetText(st.lvMin and tostring(st.lvMin) or "")
        win.eMax:SetText(st.lvMax and tostring(st.lvMax) or "")
        win.prof:Refresh()
        win.bop:Refresh()
        win:ClearAllPoints()
        win:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -2)
        win:Show()
    end)
    b:SetScript("OnEnter", function(self)
        W.ShowTip(self, "Filtres", TR("Niveau requis, métier des recettes, objets liés quand ramassés."))
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnHide", function() if win then win:Hide() end end)
    b.Refresh = label
    label()
    return b
end
