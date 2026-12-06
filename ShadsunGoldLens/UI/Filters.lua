-- =============================================================================
-- Shadsun Gold Lens — UI/Filters.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Barre de filtres commune à toutes les listes d'opportunités :
--       - Catégorie : arbre de l'hôtel des ventes (catégorie » sous-catégorie
--         » emplacement), noms issus du jeu ;
--       - Qualité minimale (couleurs du jeu) ;
--       - Recherche par nom, sans tenir compte des majuscules ni des accents.
-- EN : Shared filter bar: AH-like category tree, minimum quality, name search.
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U, W = ns.U, ns.W
local F = {}
ns.Filters = F

F.QUALITIES = {
    { 0, "Médiocre" }, { 1, "Classique" }, { 2, "Inhabituelle" }, { 3, "Rare" }, { 4, "Épique" }, { 5, "Légendaire" },
}

-- cats : catégories choisies (sélection multiple, 0.19) ; nil = toutes.
function F.New() return { cats = nil, quality = nil, text = "" } end

local function qualityName(q)
    local v = _G["ITEM_QUALITY" .. q .. "_DESC"]
    if type(v) == "string" and v ~= "" then return v end
    for _, o in ipairs(F.QUALITIES) do if o[1] == q then return TR(o[2]) end end
    return tostring(q)
end
F.QualityName = qualityName

-- Filtre actif ? / any filter set?
function F.Active(st)
    return (st.cats ~= nil and #st.cats > 0) or st.quality ~= nil or (st.text or "") ~= ""
end

-- L'objet passe-t-il les filtres ? Objet non chargé : exclu si un filtre de
-- qualité est actif (chargement demandé), le nom vient alors de la base.
function F.Match(st, id, name)
    if st.cats and #st.cats > 0 then
        local any = false
        for _, c in ipairs(st.cats) do if ns.Categories.Match(c, id) then any = true; break end end
        if not any then return false end
    end
    local info
    if st.quality then
        info = U.ItemInfo(id)
        if not info then U.RequestItem(id); return false end
        if (info.quality or 0) < st.quality then return false end
    end
    if st.text and st.text ~= "" then
        if not st.folded or st.foldedFrom ~= st.text then st.folded, st.foldedFrom = U.Fold(st.text), st.text end
        info = info or U.ItemInfo(id)
        local n = (info and info.name) or name or (ns.Data.names and ns.Data.names[id])
        if not n or not U.Fold(n):find(st.folded, 1, true) then return false end
    end
    return true
end

local function sameCat(a, b)
    if a == nil or b == nil then return a == b end
    return a.class == b.class and a.sub == b.sub and a.slot == b.slot
end
local function inCats(st, v)
    for _, c in ipairs(st.cats or {}) do if sameCat(c, v) then return true end end
    return false
end
F.InCats = inCats

-- Ajoute ou retire une catégorie de la sélection / toggle a category
function F.ToggleCat(st, v)
    st.cats = st.cats or {}
    for i, c in ipairs(st.cats) do
        if sameCat(c, v) then table.remove(st.cats, i); if #st.cats == 0 then st.cats = nil end; return end
    end
    st.cats[#st.cats + 1] = v
end

-- Libellé : une catégorie, plusieurs si elles tiennent, sinon « N catégories »
function F.CatLabel(st, maxChars)
    local cats = st.cats
    if not cats or #cats == 0 then return ns.Categories.Label(nil) end
    if #cats == 1 then return ns.Categories.Label(cats[1]) end
    local names = {}
    for _, c in ipairs(cats) do names[#names + 1] = ns.Categories.Label(c) end
    local txt = table.concat(names, ", ")
    if #txt > (maxChars or 22) then return string.format(TR("%d catégories"), #cats) end
    return txt
end

-- Menu de catégories / category menu items
function F.CategoryItems(st)
    local items = { W.MultiToggleItem(), { text = TR("Toutes les catégories"), value = "ALL", checked = not st.cats or #st.cats == 0 } }
    local multi = W.IsMulti()
    for _, c in ipairs(ns.Categories.Tree()) do
        local cv = { class = c.class }
        local node = { text = c.name, value = cv, checked = inCats(st, cv), keepOpen = multi }
        if #c.subs > 0 then
            node.children = { { text = TR("Tout : ") .. c.name, value = cv, checked = inCats(st, cv), keepOpen = multi } }
            for _, s in ipairs(c.subs) do
                local sv = { class = c.class, sub = s.sub }
                local sn = { text = s.name, value = sv, checked = inCats(st, sv), keepOpen = multi }
                if #s.slots > 0 then
                    sn.children = { { text = TR("Tout : ") .. s.name, value = sv, checked = inCats(st, sv), keepOpen = multi } }
                    for _, sl in ipairs(s.slots) do
                        local lv = { class = c.class, sub = s.sub, slot = sl.slot }
                        sn.children[#sn.children + 1] = { text = sl.name, value = lv, checked = inCats(st, lv), keepOpen = multi }
                    end
                end
                node.children[#node.children + 1] = sn
            end
        end
        items[#items + 1] = node
    end
    return items
end

-- Barre de filtres / filter bar. widths = { catégorie, qualité, recherche }
function F.Bar(parent, st, onChange, widths)
    widths = widths or { 230, 160, 160 }
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(widths[1] + widths[2] + widths[3] + 12, 22)
    local maxChars = math.max(8, math.floor((widths[1] - 30) / 6) - 11)
    local cat = W.Dropdown(holder, widths[1], TR("Catégorie : "), function() return F.CatLabel(st, maxChars) end,
        function() return F.CategoryItems(st) end,
        function(v)
            if v == W.MULTI then W.ToggleMulti(); return end
            if v == "ALL" then st.cats = nil
            elseif W.IsMulti() then F.ToggleCat(st, v)
            else st.cats = { v } end            -- choix unique (par défaut)
            onChange()
        end, TR("Catégories de l'hôtel des ventes. Survolez une catégorie pour ses sous-catégories. Cochez « Sélection multiple », en haut de la liste, pour en choisir plusieurs."))
    cat:SetPoint("TOPLEFT", 0, 0)
    local qOpts = { { "ALL", "Toutes" } }
    for _, o in ipairs(F.QUALITIES) do qOpts[#qOpts + 1] = { o[1], qualityName(o[1]), U.QualityHex(o[1]) } end
    local quality = W.Cycle(holder, widths[2], TR("Qualité min. : "), qOpts,
        function() return st.quality == nil and "ALL" or st.quality end,
        function(v) st.quality = (v ~= "ALL") and v or nil; onChange() end,
        TR("Affiche les objets de cette qualité ou supérieure."))
    quality:SetPoint("LEFT", cat, "RIGHT", 6, 0)
    local search = W.SearchBox(holder, widths[3], TR("Nom de l'objet…"), function(t)
        st.text = U.Trim(t)
        onChange()
    end)
    search:SetPoint("LEFT", quality, "RIGHT", 10, 0)
    -- Maj+clic sur un objet : son nom devient le texte recherché.
    W.AcceptLinks(search, function(box, link)
        box:SetText(W.LinkName(link) or "")
        box.Changed(true)
    end)
    holder.cat, holder.quality, holder.search = cat, quality, search
    function holder:Refresh() cat:Refresh(); quality:Refresh() end
    function holder:Reset()
        st.cats, st.quality, st.text = nil, nil, ""
        search:SetText("")
        search.Changed(true)
        self:Refresh()
    end
    return holder
end
