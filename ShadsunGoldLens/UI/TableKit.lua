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
        local g = get[key] or TK.BLOCK_GET[key]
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

-- =============================================================================
-- 0.20 : bloc de prix commun à tous les tableaux / common price block
-- PNJ (achat, rachat) puis, pour chaque HDV (Alliance, neutre, Horde) :
-- prix unitaire le plus bas, quantité en vente, ventes par jour. Valeurs
-- calculées à la demande (affichage, tri, filtre) et gardées sur la ligne.
-- =============================================================================
TK.HDV = { { "A", "Alliance", "alliance" }, { "N", "neutre", "neutral" }, { "H", "Horde", "horde" } }
local BLOCK = {}
TK.BLOCK = BLOCK

-- Révision : les valeurs gardées sur une ligne sont recalculées après tout
-- changement de prix (scan, prix téléchargés, base des marchands).
local blockRev = 0
for _, ev in ipairs({ "MARKET_CHANGED", "PRICES_CHANGED", "DATA_CHANGED", "ARBITRAGE_CHANGED" }) do
    ns.On(ev, function() blockRev = blockRev + 1 end)
end
local function blockData(d)
    local b = d._blk
    if b and b._rev == blockRev then return b end
    b = { _rev = blockRev }
    local MK = ns.Market
    for _, h in ipairs(TK.HDV) do
        local snap = MK.Snap(h[1])
        if snap then
            if d.variant then
                -- Variante à suffixe : son propre prix (scans en jeu) ; ventes/j inconnues
                local p, q = MK.VarItem(snap, d.id, d.variant)
                b["p" .. h[1]], b["q" .. h[1]] = p, q
            else
                local p, q = MK.Item(snap, d.id)
                b["p" .. h[1]], b["q" .. h[1]] = p, q
                b["s" .. h[1]] = (MK.Stats(snap, d.id))
            end
        end
    end
    local view = ns.Catalog.GetView(d.id)
    local best = view and view.best
    if best and not best.ext and best.price and best.price > 0 then
        b.pnjBuy = math.floor(best.price / math.max(1, best.qty or 1) + 0.5)
    end
    local info = U.ItemInfo(d.id)
    b.pnjSell = info and info.sellPrice and info.sellPrice > 0 and info.sellPrice or nil
    d._blk = b
    return b
end
function TK.BlockValue(d, key) return blockData(d)[key] end

-- Accès aux valeurs du bloc pour le tri et les filtres / getters
TK.BLOCK_GET = {}

function TK.BlockCols()
    local MK = ns.Market
    local dim = function(t) return U.Color(U.colors.dim, t) end
    local cols = {
        { key = "pnjBuy", label = "Achat PNJ", w = 58, right = true, money = true, group = "block", grid = { 1, 1 },
            menuLabel = "PNJ : achat", tip = "Prix d'achat unitaire chez le meilleur marchand connu." },
        { key = "pnjSell", label = "Rachat PNJ", w = 58, right = true, money = true, group = "block", grid = { 1, 2 },
            menuLabel = "PNJ : rachat", tip = "Ce que le marchand vous paie pour une unité (« Prix de vente » de l'infobulle)." },
    }
    -- Libellés écrits en entier (traduits à l'affichage) / full labels
    local TXT = {
        A = { "Prix A", "Qté A", "V/j A", "HDV Alliance : prix", "HDV Alliance : quantité", "HDV Alliance : ventes/j",
            "HDV Alliance : prix unitaire le plus bas.", "HDV Alliance : quantité en vente (tous prix confondus).",
            "HDV Alliance : ventes estimées par jour (annonces disparues entre deux relevés : achetées ou annulées)." },
        N = { "Prix N", "Qté N", "V/j N", "HDV neutre : prix", "HDV neutre : quantité", "HDV neutre : ventes/j",
            "HDV neutre : prix unitaire le plus bas.", "HDV neutre : quantité en vente (tous prix confondus).",
            "HDV neutre : ventes estimées par jour (annonces disparues entre deux relevés : achetées ou annulées)." },
        H = { "Prix H", "Qté H", "V/j H", "HDV Horde : prix", "HDV Horde : quantité", "HDV Horde : ventes/j",
            "HDV Horde : prix unitaire le plus bas.", "HDV Horde : quantité en vente (tous prix confondus).",
            "HDV Horde : ventes estimées par jour (annonces disparues entre deux relevés : achetées ou annulées)." },
    }
    for i, h in ipairs(TK.HDV) do
        local k, col, t = h[1], U.colors[h[3]], TXT[h[1]]
        cols[#cols + 1] = { key = "p" .. k, label = t[1], w = 58, right = true, money = true, group = "block", grid = { i + 1, 1 },
            color = col, menuLabel = t[4], tip = t[7] }
        cols[#cols + 1] = { key = "q" .. k, label = t[2], w = 40, right = true, group = "block", grid = { i + 1, 2 },
            color = col, menuLabel = t[5], tip = t[8] }
        cols[#cols + 1] = { key = "s" .. k, label = t[3], w = 40, right = true, group = "block", grid = { i + 1, 3 },
            color = col, menuLabel = t[6], tip = t[9] }
    end
    for _, c in ipairs(cols) do
        local key = c.key
        TK.BLOCK_GET[key] = function(d) return blockData(d)[key] end
        if key:sub(1, 1) == "q" then
            c.fmt = function(d) local v = blockData(d)[key]; return v and U.Group(v) or dim("-") end
        elseif key:sub(1, 1) == "s" then
            c.fmt = function(d) local v = blockData(d)[key]; return v and MK.SalesNum(v) or dim("-") end
        end
        if c.money then c.fmt = function(d) local v = blockData(d)[key]; return v and U.MoneyShort(v) or dim("-") end end
    end
    return cols
end
-- Ordre d'affichage : après les colonnes de la stratégie, avant celles de l'objet
TK.BLOCK_ORDER = { pnjBuy = 80, pnjSell = 80.1, pA = 81, qA = 81.1, sA = 81.2, pN = 82, qN = 82.1, sN = 82.2, pH = 83, qH = 83.1, sH = 83.2 }

-- Noms d'objets pas encore reçus du jeu (« Objet n° 3186 ») : demande des
-- lignes visibles, puis nouvel affichage (sans retri) quand ils arrivent (0.23).
function TK.WatchNames(frame, list)
    local pending = false
    list.missingNames = false
    ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function()
        if pending or not list.missingNames or not frame:IsVisible() then return end
        pending = true
        C_Timer.After(0.5, function()
            pending = false
            list.missingNames = false
            if frame:IsVisible() then list:Refresh() end
        end)
    end)
end
function TK.NeedName(list, id)
    list.missingNames = true
    U.RequestItem(id)
end

-- Icônes de ligne serrées à droite (0.23) : sans la loupe (HDV fermé), les
-- boutons « - » / « + » prennent sa place. row.iconX = { add = x HDV ouvert, closed = x sinon }
function TK.CompactIcons(row)
    if not (row.add and row.iconX) then return end
    local open = row.search and row.search:IsShown()
    row.add:ClearAllPoints()
    row.add:SetPoint("RIGHT", open and row.iconX.add or row.iconX.closed, 0)
end
-- Zone des icônes : 62 px HDV ouvert (loupe, « - », « + »), 42 px sinon
function TK.IconReserve(open, closed)
    return function() return (ns.Arbitrage and ns.Arbitrage.ahOpen) and (open or 62) or (closed or 42) end
end

-- Bandes au-dessus des en-têtes (0.22) : rôle et HDV d'un groupe de colonnes.
local KCOLOR = { A = "alliance", H = "horde", N = "neutral" }
function TK.RoleBand(role, key)
    local label = key and (TR(role) .. " · " .. ns.Market.Label(key)) or TR(role)
    return { label, key and U.colors[KCOLOR[key]] or U.colors.title }
end
function TK.HdvKeys(key) return { "p" .. key, "q" .. key, "s" .. key } end
function TK.Band(map, band, keys) for _, k in ipairs(keys) do map[k] = band end return map end
-- Concatène des listes de clés / concatenate key lists
function TK.Keys(...)
    local out = {}
    for _, l in ipairs({ ... }) do
        if type(l) == "table" then for _, k in ipairs(l) do out[#out + 1] = k end else out[#out + 1] = l end
    end
    return out
end

-- Ajoute le bloc et les colonnes d'objet à un tableau ; ordre fourni ou complété.
function TK.AddCommonCols(cols, order)
    for _, c in ipairs(TK.BlockCols()) do cols[#cols + 1] = c end
    for _, c in ipairs(TK.ItemCols()) do c.group = "item"; cols[#cols + 1] = c end
    if order then
        for k, v in pairs(TK.BLOCK_ORDER) do order[k] = v end
        for k, v in pairs(TK.ITEM_ORDER) do order[k] = v end
    end
end

-- Colonnes de montants (filtre en po/pa/pc) / money columns
function TK.MarkMoney(cols, keys)
    local set = {}
    for _, k in ipairs(keys) do set[k] = true end
    for _, c in ipairs(cols) do if set[c.key] then c.money = true end end
end

-- =============================================================================
-- 0.20 : filtres de colonne façon Excel / Excel-like column filters
-- f = { op = "ge"|"le"|"between"|"contains"|"in", a, b, text, set }
-- Mémorisés par tableau (settings.colFilters[storeKey]).
-- =============================================================================
function U.ParseMoney(s)
    s = U.Trim(tostring(s or "")):lower():gsub(",", ".")
    if s == "" then return nil end
    local total, found = 0, false
    for n, unit in s:gmatch("([%d%.]+)%s*(%a+)") do
        local v = tonumber(n)
        if v then
            if unit == "po" or unit == "g" or unit == "o" then total = total + v * 10000; found = true
            elseif unit == "pa" or unit == "s" or unit == "a" then total = total + v * 100; found = true
            elseif unit == "pc" or unit == "c" then total = total + v; found = true end
        end
    end
    if found then return math.floor(total + 0.5) end
    local v = tonumber(s)
    return v and math.floor(v * 10000 + 0.5) or nil   -- nombre seul : pièces d'or
end

function TK.ColFilters(storeKey, cols, getters)
    local cf = { storeKey = storeKey, cols = cols }
    local function all()
        ns.settings.colFilters = type(ns.settings.colFilters) == "table" and ns.settings.colFilters or {}
        local t = ns.settings.colFilters[storeKey]
        if type(t) ~= "table" then t = {}; ns.settings.colFilters[storeKey] = t end
        return t
    end
    local byKey = {}
    for _, c in ipairs(cols) do byKey[c.key] = c end
    cf.byKey = byKey
    function cf.Type(c)
        if c.enum then return "enum" end
        if c.money then return "money" end
        if c.right then return "num" end
        return "text"
    end
    function cf.Value(d, key)
        local c = byKey[key]
        if c and c.enum then return c.enumGet and c.enumGet(d) or d[key] end
        local g = (getters and getters[key]) or TK.BLOCK_GET[key]
        if g then return g(d) end
        return d[key]
    end
    function cf.Get(key) return all()[key] end
    function cf.Set(key, f) all()[key] = f end
    function cf.Clear(key) all()[key] = nil end
    function cf.ClearAll() ns.settings.colFilters[storeKey] = {} end
    function cf.Has(key) return all()[key] ~= nil end
    function cf.Count() local n = 0; for k in pairs(all()) do if byKey[k] then n = n + 1 end end return n end
    function cf.Match(d)
        for key, f in pairs(all()) do
            local c = byKey[key]
            if c then
                local v = cf.Value(d, key)
                if f.op == "in" then
                    if not (f.set and v ~= nil and f.set[tostring(v)]) then return false end
                elseif f.op == "contains" then
                    if not (v and U.Fold(tostring(v)):find(U.Fold(f.text or ""), 1, true)) then return false end
                else
                    if type(v) ~= "number" then return false end
                    if (f.op == "ge" or f.op == "between") and f.a and v < f.a then return false end
                    if (f.op == "le") and f.a and v > f.a then return false end
                    if f.op == "between" and f.b and v > f.b then return false end
                end
            end
        end
        return true
    end
    -- Texte court du filtre (infobulle de l'en-tête) / short description
    function cf.Describe(key)
        local f, c = all()[key], byKey[key]
        if not f or not c then return nil end
        local function fmt(v) return c.money and U.Money(v, true) or tostring(v) end
        if f.op == "ge" then return TR("au moins ") .. fmt(f.a)
        elseif f.op == "le" then return TR("au plus ") .. fmt(f.a)
        elseif f.op == "between" then return string.format(TR("entre %s et %s"), fmt(f.a), fmt(f.b))
        elseif f.op == "contains" then return string.format(TR("contient « %s »"), f.text or "")
        elseif f.op == "in" then
            local names = {}
            for _, o in ipairs(c.enum or {}) do if f.set[tostring(o[1])] then names[#names + 1] = TR(o[2]) end end
            return table.concat(names, ", ")
        end
    end
    -- Note pour les lignes de résumé / summary note
    function cf.Note(shown)
        local n = cf.Count()
        if n == 0 then return "" end
        local t = n == 1 and TR("1 filtre de colonne") or string.format(TR("%d filtres de colonne"), n)
        if shown then t = t .. string.format(TR(" (%d affichées)"), shown) end
        return " · " .. U.Color(U.colors.deal, t)
    end
    return cf
end

-- Branche un tableau : filtre des lignes affichées, couleur des en-têtes filtrés,
-- menu du clic droit de l'en-tête, bouton « Effacer les filtres ».
-- refresh() réapplique les filtres (list:SetData(list.all, true) et résumé).
function TK.BindFilters(header, list, cf, cs, sorter, refresh)
    list.rowFilter = function(d) return cf.Match(d) end
    header.colFilter = cf
    header.onHeaderMenu = function(cell) TK.HeaderMenu(cell, cs, sorter, cf, refresh) end
    local b = CreateFrame("Button", nil, header)
    b:SetSize(16, 16)
    b:SetPoint("RIGHT", header, "RIGHT", -24, 0)
    b:SetNormalTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    b:SetHighlightTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Highlight", "ADD")
    b:GetNormalTexture():SetVertexColor(0.45, 0.85, 1)
    function b.Refresh()
        local on = cf.Count() > 0
        b:SetEnabled(on)
        b:SetAlpha(on and 1 or 0.35)
    end
    b:SetScript("OnClick", function() cf.ClearAll(); refresh(); b.Refresh() end)
    b:SetScript("OnEnter", function(self)
        W.ShowTip(self, TR("Effacer les filtres"), TR("Retire tous les filtres de colonne de ce tableau (clic droit sur un en-tête pour filtrer une colonne)."))
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    header.filterReset = b
    b.Refresh()
    return b
end

-- Menu du clic droit sur un en-tête / header right-click menu
function TK.HeaderMenu(cell, cs, sorter, cf, refresh)
    local c = cell.col
    local key = c and c.key
    if not key then return end
    local items = {
        { text = TK.ColLabel(c), disabled = true },
        { text = TR("Trier : décroissant"), value = "desc", disabled = c.noSort },
        { text = TR("Trier : croissant"), value = "asc", disabled = c.noSort },
        { text = TR("Ajouter au tri (niveau suivant)"), value = "add", disabled = c.noSort or sorter.Has(key) },
        { text = TR("Filtrer…"), value = "filter", disabled = not cf },
        { text = TR("Effacer le filtre de cette colonne"), value = "clear", disabled = not (cf and cf.Has(key)) },
        { text = TR("Effacer tous les filtres"), value = "clearAll", disabled = not (cf and cf.Count() > 0) },
        { text = TR("Effacer les tris"), value = "sortReset", disabled = sorter.IsDefault() },
        { text = TR("Colonnes…"), value = "columns" },
    }
    W.Menu.Open(cell, items, function(v)
        if v == "desc" or v == "asc" then sorter.Set(key, v == "desc"); refresh()
        elseif v == "add" then
            local k = sorter.Keys()
            sorter.SetLevel(math.min(#k + 1, TK.MAX_SORT), key, not (sorter.opts.text or {})[key])
            refresh()
        elseif v == "filter" then TK.FilterPopup(cell, c, cf, refresh)
        elseif v == "clear" then cf.Clear(key); refresh()
        elseif v == "clearAll" then cf.ClearAll(); refresh()
        elseif v == "sortReset" then sorter.Reset(); refresh()
        elseif v == "columns" then cs.Menu(cell) end
    end)
end

-- Fenêtre de filtre d'une colonne / column filter popup
local popup
function TK.FilterPopup(anchor, c, cf, refresh)
    if not popup then
        popup = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        popup:SetFrameStrata("DIALOG")
        popup:SetBackdrop(W.BACKDROP)
        popup:SetBackdropColor(0.06, 0.07, 0.10, 0.98)
        popup:SetBackdropBorderColor(0.72, 0.58, 0.32, 1)
        popup:EnableMouse(true)
        popup:SetClampedToScreen(true)
        popup:SetSize(300, 150)
        popup.title = W.Text(popup, "GameFontNormal", "", "LEFT", 250)
        popup.title:SetPoint("TOPLEFT", 12, -10)
        popup.title:SetWordWrap(false)
        local close = CreateFrame("Button", nil, popup, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
        -- Nombres et montants : opérateur, une ou deux valeurs
        popup.op = "ge"
        popup.opBtn = W.Dropdown(popup, 150, "", function()
            return ({ ge = TR("Au moins"), le = TR("Au plus"), between = TR("Entre … et …") })[popup.op]
        end, function()
            return { { text = TR("Au moins"), value = "ge", checked = popup.op == "ge" },
                { text = TR("Au plus"), value = "le", checked = popup.op == "le" },
                { text = TR("Entre … et …"), value = "between", checked = popup.op == "between" } }
        end, function(v) popup.op = v; popup.Layout() end)
        popup.opBtn:SetPoint("TOPLEFT", 12, -36)
        popup.eA = W.Edit(popup, 110, function() popup.Apply() end)
        popup.eA:SetPoint("TOPLEFT", 14, -70)
        popup.and_ = W.Text(popup, "GameFontNormalSmall", TR("et"))
        popup.and_:SetPoint("LEFT", popup.eA, "RIGHT", 8, 0)
        popup.eB = W.Edit(popup, 110, function() popup.Apply() end)
        popup.eB:SetPoint("LEFT", popup.and_, "RIGHT", 8, 0)
        popup.hint = W.Text(popup, "GameFontDisableSmall", "", "LEFT", 276)
        popup.hint:SetPoint("TOPLEFT", 12, -96)
        popup.hint:SetWordWrap(false)
        -- Valeurs fixes : cases à cocher
        popup.checks = {}
        popup.apply = W.Button(popup, TR("Appliquer"), 100, 22, function() popup.Apply() end)
        popup.apply:SetPoint("BOTTOMLEFT", 12, 10)
        popup.clear = W.Button(popup, TR("Effacer"), 100, 22, function()
            popup.cf.Clear(popup.col.key); popup.refresh(); popup:Hide()
        end)
        popup.clear:SetPoint("LEFT", popup.apply, "RIGHT", 8, 0)
        function popup.Layout()
            local t = popup.cf.Type(popup.col)
            local numeric = (t == "money" or t == "num")
            popup.opBtn:SetShown(numeric)
            popup.eA:SetShown(t ~= "enum")
            popup.eB:SetShown(numeric and popup.op == "between")
            popup.and_:SetShown(numeric and popup.op == "between")
            popup.eA:ClearAllPoints()
            popup.eA:SetPoint("TOPLEFT", 14, numeric and -70 or -40)
            for _, ck in ipairs(popup.checks) do ck:Hide() end
            local h = 150
            if t == "enum" then
                for i, o in ipairs(popup.col.enum) do
                    local ck = popup.checks[i]
                    if not ck then
                        local box = {}
                        ck = W.Check(popup, "", function() return box.on end, function(v) box.on = v end)
                        ck.box = box
                        ck.label:SetWidth(240); ck.label:SetWordWrap(false)
                        popup.checks[i] = ck
                    end
                    ck.label:SetText(TR(o[2]))
                    ck.value = tostring(o[1])
                    ck:ClearAllPoints()
                    ck:SetPoint("TOPLEFT", 10, -34 - (i - 1) * 24)
                    ck:Show()
                end
                h = 34 + #popup.col.enum * 24 + 50
            end
            popup.hint:SetText(t == "money" and TR("Montant : « 1po50 », « 75pa » ou « 1,5 » (pièces d'or).")
                or (t == "text" and TR("Texte contenu, sans tenir compte des majuscules ni des accents.") or ""))
            popup.hint:SetShown(t ~= "enum")
            popup.hint:ClearAllPoints()
            popup.hint:SetPoint("TOPLEFT", 12, numeric and -98 or -68)
            popup:SetHeight(t == "enum" and h or (numeric and 160 or 130))
        end
        function popup.Apply()
            local col, cf2 = popup.col, popup.cf
            local t = cf2.Type(col)
            local f
            if t == "enum" then
                local set, n = {}, 0
                for _, ck in ipairs(popup.checks) do if ck:IsShown() and ck.box.on then set[ck.value] = true; n = n + 1 end end
                if n > 0 and n < #col.enum then f = { op = "in", set = set } end
            elseif t == "text" then
                local txt = U.Trim(popup.eA:GetText() or "")
                if txt ~= "" then f = { op = "contains", text = txt } end
            else
                local parse = t == "money" and U.ParseMoney or U.ParseNumber
                local a, b = parse(popup.eA:GetText() or ""), parse(popup.eB:GetText() or "")
                if a and (popup.op ~= "between" or b) then f = { op = popup.op, a = a, b = b } end
            end
            if f then cf2.Set(col.key, f) else cf2.Clear(col.key) end
            popup.refresh()
            popup:Hide()
        end
        popup:Hide()
    end
    popup.col, popup.cf, popup.refresh = c, cf, refresh
    popup.title:SetText(string.format(TR("Filtre : %s"), TK.ColLabel(c)))
    local f = cf.Get(c.key)
    local t = cf.Type(c)
    popup.op = (f and f.op ~= "in" and f.op ~= "contains" and f.op) or "ge"
    local function show(v) return v and (t == "money" and U.MoneyPlain and U.MoneyPlain(v) or (t == "money" and tostring(v / 10000) or tostring(v))) or "" end
    popup.eA:SetText(f and (f.text or show(f.a)) or "")
    popup.eB:SetText(f and show(f.b) or "")
    popup.Layout()
    if t == "enum" then
        for _, ck in ipairs(popup.checks) do
            ck.box.on = (not f or (f.set and f.set[ck.value])) and true or false
            ck:Refresh()
        end
    end
    popup.opBtn:Refresh()
    popup:ClearAllPoints()
    popup:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    popup:Show()
    TK.popup = popup
end
