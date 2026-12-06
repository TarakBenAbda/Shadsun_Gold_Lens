-- =============================================================================
-- Shadsun Gold Lens — UI/ShoppingList.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Vue des articles d'une liste d'achats, réutilisable (icônes Aller et
--      Copier vers le marchand hors HDV, loupe à l'HDV) :
--       - onglet Listes de la fenêtre principale (mode "window") ;
--       - panneau de l'hôtel des ventes (mode "ah"), avec un sélecteur de
--         liste à la place du titre.
--      Pour chaque article : quantité voulue, progression (possédé par vos
--      personnages du serveur), exemplaires en vente à l'HDV, prix maximum,
--      prix sur chaque HDV (scan ou
--      API, le moins cher sous le maximum en vert), loupe (HDV ouvert) et
--      retrait. « Rechercher toute la liste » cherche les articles non
--      obtenus. Filtre « Meilleur achat » (où l'article est le moins cher sous
--      le prix maximum), case « Seulement là où ce personnage peut acheter »
--      (ignore l'HDV de l'autre faction), tri par clic sur chaque colonne.
--      Recherche et achat manuels.
-- EN : Reusable shopping-list items view (window and AH modes).
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U, W = ns.U, ns.W
local SUI = {}
ns.ShopUI = SUI

-- name = { x, largeur } ; nameX = décalage de l'icône d'objet (icônes Aller
-- et Copier devant le nom en mode "window").
local LAYOUTS = {
    -- Colonnes resserrées en 0.15.1 pour loger « - » et « + » en fin de ligne.
    window = { width = 602, rows = 11, nameX = 42,
        cols = { name = { 42, 94 }, qty = { 138, 32 }, prog = { 172, 52 }, sale = { 226, 34 }, max = { 262, 50 }, pnj = { 314, 52 },
            m1 = { 368, 52 }, m2 = { 422, 52 }, m3 = { 476, 52 } } },
    ah = { width = 730, rows = 14, nameX = 0,
        cols = { name = { 0, 150 }, qty = { 152, 40 }, prog = { 194, 60 }, sale = { 256, 40 }, max = { 298, 64 }, pnj = { 364, 64 },
            m1 = { 430, 64 }, m2 = { 496, 64 }, m3 = { 562, 64 } } },
}

-- Meilleure offre d'un marchand pour un objet : prix unitaire, offre.
-- Best vendor offer: unit price and offer (nil if paid in currency).
local function vendorOffer(id)
    local view = ns.Catalog.GetView(id)
    local best = view and view.best
    if not best then return nil, nil end
    if best.ext or not best.price or best.price <= 0 then return nil, best end
    return math.floor(best.price / math.max(1, best.qty or 1) + 0.5), best
end
SUI.VendorOffer = vendorOffer

function SUI.Build(parent, mode)
    local layout = LAYOUTS[mode] or LAYOUTS.window
    local LS, MK, A = ns.Lists, ns.Market, ns.Arbitrage
    local WIDTH = layout.width
    local view = CreateFrame("Frame", nil, parent)
    view:SetSize(WIDTH, 440)
    local selectedItem
    local mine = function() return MK.PlayerKey() end
    local other = function() return MK.PlayerKey() == "A" and "H" or "A" end

    -- --- En-tête : titre ou sélecteur de liste / header ---------------------------
    local title, selector
    if mode == "ah" then
        selector = W.Dropdown(view, 300, TR("Liste : "), function() local l = LS.Active(); return l and l.name or "?" end, function()
            local items, cur = {}, LS.ActiveId()
            for _, l in ipairs(LS.All()) do
                local done = 0
                for _, e in ipairs(l.items) do if select(3, LS.Progress(e)) then done = done + 1 end end
                items[#items + 1] = { text = l.name .. "  (" .. done .. "/" .. #l.items .. ")", value = l.id, checked = l.id == cur }
            end
            return items
        end, function(v) LS.SetActive(v) end, TR("Choisissez la liste à afficher. Création et gestion des listes : onglet Listes de la fenêtre principale (/sgl listes)."))
        selector:SetPoint("TOPLEFT", 0, 0)
        view.selector = selector
    else
        title = W.Text(view, "GameFontNormalLarge", "", "LEFT", WIDTH - 230)
        title:SetPoint("TOPLEFT", 0, -2)
        title:SetWordWrap(false)
    end
    local searchAll = W.Button(view, TR("Rechercher toute la liste"), 200, 22, function()
        local l = LS.Active()
        if not l or #l.items == 0 then U.Print(TR("la liste est vide.")) return end
        local ids = {}
        for _, e in ipairs(l.items) do
            if not select(3, LS.Progress(e)) then ids[#ids + 1] = e.id end
        end
        if #ids == 0 then U.Print(TR("tous les articles sont déjà obtenus.")) return end
        local _, msg = A.SearchMany(ids)
        U.Print(msg)
    end)
    searchAll:SetPoint("TOPRIGHT", -14, 0)
    searchAll:SetScript("OnEnter", function(self)
        W.ShowTip(self, TR("Rechercher toute la liste"), TR("Lance la recherche de tous les articles non encore obtenus (Auctionator : une seule recherche groupée). HDV ouvert uniquement. Achat manuel."))
    end)
    searchAll:SetScript("OnLeave", function() GameTooltip:Hide() end)
    view.searchAllButton = searchAll

    -- --- Ajout par ID, lien ou nom / add by ID, link or name -----------------------
    local addLbl = W.Text(view, "GameFontNormalSmall", TR("Ajouter :"))
    addLbl:SetPoint("TOPLEFT", 0, -34)
    local addEdit = CreateFrame("EditBox", nil, view, "InputBoxTemplate")
    addEdit:SetSize(mode == "ah" and 300 or 260, 20)
    addEdit:SetAutoFocus(false)
    addEdit:SetPoint("LEFT", addLbl, "RIGHT", 10, 0)
    view.addEdit = addEdit
    local function doAdd()
        local txt = U.Trim(addEdit:GetText() or "")
        if txt == "" then return end
        local id = U.ItemID(txt) or tonumber(txt)
        if not id then
            local found = ns.Catalog.SearchByName(txt, 1)
            id = found and found[1] and found[1].id
        end
        if not id then U.Print(TR("objet introuvable : tapez son ID, Maj+clic sur l'objet, ou un nom connu.")) return end
        local _, msg = LS.Add(id, 1)
        U.Print(msg)
        addEdit:SetText("")
        addEdit:ClearFocus()
    end
    addEdit:SetScript("OnEnterPressed", doAdd)
    addEdit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local addBtn = W.Button(view, "Ajouter", 80, 22, doAdd)
    addBtn:SetPoint("LEFT", addEdit, "RIGHT", 8, 0)
    local addHint = W.Text(view, "GameFontDisableSmall", TR("ID, nom, ou Maj+clic sur un objet"), "LEFT", 220)
    addHint:SetPoint("LEFT", addBtn, "RIGHT", 10, 0)
    -- Maj+clic sur un objet pendant que le champ a le focus : ajout direct.
    W.AcceptLinks(addEdit, function(box, link)
        box:SetText(link)
        doAdd()
    end)

    -- --- Filtre « Meilleur achat » / best-buy filter -------------------------------------
    local FILTERS = { { "all", "Tous" }, { "pnj", "PNJ" }, { "A", TR("HDV Alliance") }, { "H", TR("HDV Horde") },
        { "N", TR("HDV neutre") }, { "none", TR("Aucune offre sous le prix max") } }
    local filterBox = W.Cycle(view, mode == "ah" and 300 or 250, TR("Meilleur achat : "), FILTERS,
        function() return ns.settings.lists.bestFilter or "all" end,
        function(v) ns.settings.lists.bestFilter = v; ns.Fire("LISTS_CHANGED") end,
        TR("N'affiche que les articles dont l'offre la moins chère (sous votre prix maximum) se trouve à cet endroit : la case verte du tableau. Clic droit ou molette : valeur suivante."))
    filterBox:SetPoint("TOPLEFT", 0, -60)
    view.filterBox = filterBox
    local buyable = W.Check(view, TR("Seulement là où ce personnage peut acheter"),
        function() return ns.settings.lists.buyableOnly end,
        function(v) ns.settings.lists.buyableOnly = v; ns.Fire("LISTS_CHANGED") end,
        TR("Ignore l'HDV de l'autre faction (et les marchands qui ne vous vendent pas) pour la case verte et le filtre. Décochée : les quatre prix sont comparés, utile avec un personnage dans chaque faction."))
    buyable:SetPoint("LEFT", filterBox, "RIGHT", 12, 0)
    buyable:SetChecked(ns.settings.lists.buyableOnly and true or false)
    view.buyableCheck = buyable

    -- --- Tableau / table -------------------------------------------------------------
    local C = layout.cols
    local COLS = {
        { key = "name", label = "Objet", x = C.name[1], w = C.name[2] },
        { key = "qty", label = "Voulu", x = C.qty[1], w = C.qty[2], right = true, sub = "Vos objets" },
        { key = "prog", label = TR("Possédé"), x = C.prog[1], w = C.prog[2], right = true, tip = TR("Possédé par vos personnages du serveur (sacs et banque) / quantité voulue. Les objets mis en vente ne comptent pas.") },
        { key = "sale", label = "En vente", menuLabel = "HDV : en vente", x = C.sale[1], w = C.sale[2], right = true, tip = TR("Exemplaires mis en vente à l'HDV, pas encore vendus (tous vos personnages du serveur). Relevé exact à chaque visite de l'HDV, corrigé ensuite par les messages de vente et d'expiration ; « ~ » = au plus.") },
        { key = "max", label = TR("Prix max"), x = C.max[1], w = C.max[2], right = true, tip = TR("Prix unitaire maximum que vous acceptez (facultatif).") },
        { key = "pnj", label = "PNJ", x = C.pnj[1], w = C.pnj[2], right = true, tip = TR("Prix d'achat unitaire chez le meilleur marchand connu (base des marchands).") },
        { key = "m1", label = "Prix", x = C.m1[1], w = C.m1[2], right = true, menuLabel = "HDV de votre faction : prix",
            tip = TR("Prix le plus bas ; le moins cher sous votre maximum en vert.") },
        { key = "m2", label = "Prix", x = C.m2[1], w = C.m2[2], right = true, menuLabel = "HDV de l'autre faction : prix",
            tip = TR("Prix le plus bas ; le moins cher sous votre maximum en vert.") },
        { key = "m3", label = "Prix", x = C.m3[1], w = C.m3[2], right = true, menuLabel = "HDV neutre : prix",
            tip = TR("Prix le plus bas ; le moins cher sous votre maximum en vert.") },
        -- 0.22 : meilleure offre sous le prix maximum (PNJ ou HDV)
        { key = "best", label = "Meilleure offre", w = 96, right = true,
            tip = TR("Le moins cher sous votre prix maximum, PNJ compris (case « Achetable par moi » respectée)."),
            fmt = function(d)
                if not d.best then return U.Color(U.colors.dim, "-") end
                local where = d.bestKey == "pnj" and TR("PNJ") or MK.Short(d.bestKey)
                return U.Color(U.colors.good, U.MoneyShort(d.best, true)) .. U.Color(U.colors.dim, " " .. where)
            end },
        -- 0.23.2 : marchand qui vend l'objet (meilleur connu) et sa zone ; grisé
        -- s'il ne vous le vend pas (autre faction, réputation)
        { key = "vendor", label = "Marchand", w = 100, menuLabel = "PNJ : marchand",
            tip = TR("Meilleur marchand connu qui vend l'objet. Grisé : il ne vous le vend pas (autre faction ou réputation). Carte : bouton à gauche de la ligne."),
            fmt = function(d)
                local o = d.offer
                if not (o and o.name) then return U.Color(U.colors.dim, "-") end
                return o.accessible == false and U.Color(U.colors.dim, o.name) or o.name
            end },
        { key = "vzone", label = "Zone", w = 80, menuLabel = "PNJ : zone",
            tip = TR("Zone du meilleur marchand connu."),
            fmt = function(d)
                local o = d.offer
                return (o and o.map) and U.Color(U.colors.dim, U.MapName(o.map) or "") or U.Color(U.colors.dim, "-")
            end },
        -- 0.23.1 : « Sacs » (sacs et banque de vos personnages) et « En vente » (HDV), en quantités
        { key = "owned", label = "Sacs", w = 40, right = true, sub = "Vos objets", menuLabel = "Sacs et banque",
            tip = TR("Quantité dans les sacs et la banque de vos personnages du serveur (objets mis en vente non comptés)."),
            fmt = function(d) return (d.owned or 0) > 0 and U.Color(U.colors.title, U.Group(d.owned)) or U.Color(U.colors.dim, "0") end },
    }
    COLS[1].flex = true
    -- 0.20 : bloc de prix commun (PNJ ; prix, qté, ventes/j des trois HDV), niveaux et métier
    local ORDER = { name = 1, qty = 2, prog = 3, owned = 3.5, sale = 4, vendor = 5.6, vzone = 5.7, max = 5, pnj = 6, m1 = 7, m2 = 8, m3 = 9, best = 10 }
    ns.TK.AddCommonCols(COLS, ORDER)
    ns.TK.MarkMoney(COLS, { "max", "pnj", "m1", "m2", "m3", "best" })
    -- 0.22 : colonnes rangées par HDV réel (Alliance, neutre, Horde), bande au-dessus
    local function slotOf(key) return key == "N" and "m3" or (key == mine() and "m1" or "m2") end
    for _, c in ipairs(COLS) do c.order = ORDER[c.key] end
    -- « all » garde les colonnes d'avant 0.19 ; « full » ajoute les colonnes facultatives.
    local cs = W.ColumnSet("lists_" .. (mode == "ah" and "ah" or "window"), COLS, { width = WIDTH - 14,
        locked = { name = true, qty = true }, default = "all", iconPad = 20,
        reserveFn = mode == "ah" and ns.TK.IconReserve(82, 62) or nil, presets = {
            { "ess", "Essentiel", { "name", "qty", "prog", "pnj", "m1", "m3", "best" } },
            { "all", "Standard", { "name", "qty", "prog", "pnj", "m1", "qA", "m3", "qN", "m2", "qH", "best" } },
            { "full", "Complet" },
        },
        defaultOrder = function()
            local TK = ns.TK
            return TK.Keys("name", "qty", "prog", "owned", "sale", "max", "pnj", "vendor", "vzone", "pnjBuy", "pnjSell",
                slotOf("A"), TK.HdvKeys("A"), slotOf("N"), TK.HdvKeys("N"), slotOf("H"), TK.HdvKeys("H"), "best")
        end,
        bands = function()
            local TK = ns.TK
            local map = TK.Band({}, TK.RoleBand("PNJ"), { "pnj", "vendor", "vzone", "pnjBuy", "pnjSell" })
            for _, k in ipairs({ "A", "N", "H" }) do
                TK.Band(map, { MK.Label(k), U.colors[k == "A" and "alliance" or (k == "H" and "horde" or "neutral")] }, TK.Keys(slotOf(k), TK.HdvKeys(k)))
            end
            return map
        end })
    view.columns = cs
    local header
    local sorter   -- tri sur trois niveaux (0.19), créé avec les fonctions de tri plus bas
    header = W.Header(view, COLS, -100, WIDTH - 14, function(key, shift)
        sorter.Click(key, shift)
        view.Refresh()
    end, function(anchor) cs.Menu(anchor) end)
    view.header = header
    local rows = {}
    local list
    function view.SortBy(key, desc) sorter.Set(key, desc and true or false); view.Refresh() end

    -- Prix de l'article sur un HDV (scan ou prix téléchargés) / price on an AH
    local function priceOn(key, id)
        local snap = MK.Snap(key)
        return snap and MK.Item(snap, id) or nil
    end

    -- Meilleure offre sous le prix maximum : (prix, "pnj" | "A" | "H" | "N") ou nil.
    -- buyableOnly : ignore l'HDV de l'autre faction et les marchands inaccessibles.
    local function bestOffer(d, buyableOnly)
        local best, key
        if d.pnj and ((not d.max) or d.pnj <= d.max) and d.offer and d.offer.accessible ~= false then
            best, key = d.pnj, "pnj"
        end
        for _, k in ipairs({ mine(), other(), "N" }) do
            local p = d.prices[k]
            if p and (not d.max or p <= d.max) and (not best or p < best) and not (buyableOnly and k == other()) then
                best, key = p, k
            end
        end
        return best, key
    end
    SUI.BestOffer = bestOffer

    -- Valeur de tri d'une ligne / sort value (nil = toujours en bas)
    local SORTERS = {
        name = function(d) return U.Fold(d.name or (TR("objet n° ") .. d.id)) end,
        qty = function(d) return d.qty end,
        prog = function(d) return d.qty > 0 and d.owned / d.qty or 0 end,
        sale = function(d) return d.saleN end,
        owned = function(d) return d.owned end,
        vendor = function(d) return d.offer and d.offer.name and U.Fold(d.offer.name) or nil end,
        vzone = function(d) return d.offer and d.offer.map and U.Fold(U.MapName(d.offer.map) or "") or nil end,
        max = function(d) return d.max end,
        best = function(d) return d.best end,
        pnj = function(d) return d.pnj end,
        m1 = function(d) return d.prices[mine()] end,
        m2 = function(d) return d.prices[other()] end,
        m3 = function(d) return d.prices.N end,
    }
    SORTERS.reqLevel = function(d) return d.reqLevel end
    SORTERS.ilvl = function(d) return d.ilvl end
    SORTERS.profReq = function(d) return d.profReq and U.Fold(d.profReq) or nil end
    -- Sans tri choisi : ordre de la liste (pas de clé « list » parmi les colonnes)
    sorter = ns.TK.Sorter("lists_" .. (mode == "ah" and "ah" or "window"), { default = { "order", false }, get = SORTERS, text = { vendor = true, vzone = true } })
    SORTERS.order = function(d) return d.order end
    cs.sorter = sorter
    cs.onSort = function() view.Refresh() end
    local cf = ns.TK.ColFilters("lists_" .. (mode == "ah" and "ah" or "window"), COLS, SORTERS)
    view.colFilters = cf
    view.sorter = sorter
    ns.TK.SortResetButton(header, sorter, function() view.Refresh() end)

    list = W.List(view, WIDTH, {
        rows = layout.rows, rowHeight = 20,
        empty = TR("Liste vide.\nAjoutez des objets avec l'icône « + » des tableaux, Alt+clic sur un objet,\nou le champ « Ajouter » ci-dessus."),
        create = function(row)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(16, 16)
            row.icon:SetPoint("LEFT", layout.nameX, 0)
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.cells = {}
            for i, c in ipairs(COLS) do
                local fs = W.Text(row, "GameFontHighlightSmall", "", c.right and "RIGHT" or "LEFT", i == 1 and (c.w - 20) or c.w)
                fs:SetPoint("LEFT", i == 1 and (c.x + 20) or c.x, 0)
                fs:SetWordWrap(false)
                row.cells[i] = fs
            end
            row.sel = row:CreateTexture(nil, "BACKGROUND")
            row.sel:SetAllPoints()
            row.sel:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.14)
            row.remove = W.IconButton(row, W.ICON_REMOVE, TR("Retirer de la liste"), TR("Retire cet article de la liste."), function(self)
                LS.Remove(LS.ActiveId(), self:GetParent().data.id)
            end, 16, false)
            row.remove:SetPoint("RIGHT", -2, 0)
            -- « - » / « + » : quantité voulue (Maj+clic : ±5), comme dans les tableaux.
            row.add = W.AddButton(row, function(self) return self:GetParent().data.id end)
            row.add:SetPoint("RIGHT", mode == "ah" and -42 or -22, 0)
            if mode == "ah" then row.iconX = { add = -42, closed = -22 } end
            if mode == "ah" then
                -- À l'HDV : loupe / at the AH: search icon
                row.search = W.IconButton(row, W.ICON_SEARCH, TR("Rechercher dans l'HDV"),
                    TR("Lance la recherche de cet article dans l'hôtel des ventes (Auctionator si présent). Achat manuel."), function(self)
                        local _, msg = A.Search(self:GetParent().data.id)
                        U.Print(msg)
                    end, 18, false)
                row.search:SetPoint("RIGHT", -22, 0)
            else
                -- Hors HDV : aller au marchand (TomTom) ou copier la commande /tway
                row.go = W.IconButton(row, W.ICON_MAP, TR("Aller au marchand"), TR("Place un point TomTom vers le meilleur marchand connu (repère de la carte si TomTom est absent)."), function(self)
                    local d = self:GetParent().data
                    if not d.offer then return end
                    local _, msg = ns.Navigation.AddWaypoint(d.offer, d.name)
                    U.Print(msg)
                end, 18)
                row.go:SetPoint("LEFT", 0, 0)
                row.copy = W.IconButton(row, W.ICON_COPY, TR("Copier la commande /tway"), TR("Ouvre la commande déjà sélectionnée : Ctrl+C, puis collez-la dans le chat."), function(self)
                    local d = self:GetParent().data
                    local cmd = d.offer and ns.Navigation.Command(d.offer)
                    if cmd then ns.UI.ShowCopyLine(cmd) else U.Print(ns.L.NAV_CMD_NONE) end
                end, 18)
                row.copy:SetPoint("LEFT", 20, 0)
            end
            row:SetScript("OnClick", function(self)
                selectedItem = self.data.id
                view.Refresh()
            end)
            -- Infobulle de l'objet sur l'icône seulement (0.19)
            ns.TK.IconTip(row, function(self)
                local d = self.data
                GameTooltip:SetOwner(self.tipOwner, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(d.id)
                if d.offer then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddDoubleLine(TR("Marchand : ") .. tostring(d.offer.name or "?"),
                        (d.pnj and U.Money(d.pnj) or U.Color(U.colors.warn, "devise")), 1, 0.82, 0, 1, 1, 1)
                    GameTooltip:AddLine(ns.Catalog.LocationText(d.offer), 0.8, 0.8, 0.8, true)
                end
                -- Prix des HDV comparés à leur valeur habituelle (0.16)
                local first = true
                for _, key in ipairs({ mine(), other(), "N" }) do
                    local p = d.prices[key]
                    local spd, usual = MK.KeyStats(key, d.id)
                    if p and (spd or usual) then
                        if first then GameTooltip:AddLine(" "); first = false end
                        local dt = MK.DeltaText(MK.ValueDelta(p, usual), true)
                        GameTooltip:AddDoubleLine(MK.ColorLabel(key), U.Money(p) .. "  " .. MK.SalesText(spd)
                            .. (dt ~= "" and ("  ·  " .. dt) or ""), 1, 1, 1, 1, 1, 1)
                    end
                end
                if not first then
                    GameTooltip:AddLine(TR("Couleur des prix : bleu = sous la valeur habituelle (bonne affaire), orange = au-dessus (prix gonflé)."), 0.63, 0.66, 0.71, true)
                end
                local sale = ns.Auctions and ns.Auctions.Text(d.id)
                if sale then GameTooltip:AddDoubleLine(TR("En vente :"), sale, 1, 0.82, 0, 1, 1, 1) end
                GameTooltip:AddLine(TR("Clic : modifier la quantité et le prix maximum."), 0.63, 0.66, 0.71)
                GameTooltip:Show()
            end)
        end,
        update = function(row, d)
            local info = U.ItemInfo(d.id)
            if not info then U.RequestItem(d.id) end
            local inst = U.ItemInstant(d.id)
            row.icon:SetTexture((info and info.icon) or (inst and inst.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
            local c = row.cells
            c[1]:SetText(U.QualityName(d.id, (info and info.name) or ns.Data.names[d.id]) or (TR("Objet n° ") .. d.id))
            c[2]:SetText(tostring(d.qty))
            c[3]:SetText(U.Color(d.done and U.colors.good or U.colors.title, d.owned .. " / " .. d.qty))
            c[4]:SetText(d.sale and U.Color(U.colors.title, d.sale) or U.Color(U.colors.dim, "-"))
            c[5]:SetText(d.max and U.MoneyShort(d.max) or U.Color(U.colors.dim, "-"))
            -- PNJ puis les trois HDV ; le moins cher (sous le maximum) en vert.
            if d.pnj then
                local ok = (not d.max) or d.pnj <= d.max
                c[6]:SetText(ok and U.MoneyShort(d.pnj) or U.Color(U.colors.dim, U.MoneyShort(d.pnj, true)))
            else
                c[6]:SetText(U.Color(U.colors.dim, d.offer and "devise" or "-"))
            end
            for i, key in ipairs({ mine(), other(), "N" }) do
                local p = d.prices[key]
                if not p then c[6 + i]:SetText(U.Color(U.colors.dim, "-"))
                else
                    local ok = (not d.max) or p <= d.max
                    local txt = U.MoneyShort(p)
                    if ok then
                        -- Écart à la valeur habituelle de cet HDV (0.16)
                        local _, usual = MK.KeyStats(key, d.id)
                        local pct = MK.ValueDelta(p, usual)
                        if pct and pct <= MK.DEAL_PCT then txt = U.Color(U.colors.deal, U.MoneyShort(p, true))
                        elseif pct and pct >= MK.HIGH_PCT then txt = U.Color(U.colors.warn, U.MoneyShort(p, true)) end
                    end
                    c[6 + i]:SetText(ok and txt or U.Color(U.colors.dim, U.MoneyShort(p, true)))
                end
            end
            if d.bestKey and not d.done then
                local col = d.bestKey == "pnj" and 6 or (d.bestKey == mine() and 7 or (d.bestKey == other() and 8 or 9))
                c[col]:SetText(U.Color(U.colors.good, U.MoneyShort(d.best, true)))
            end
            ns.TK.FillItem(d)
            for i, col in ipairs(COLS) do if col.fmt and not col.hidden then c[i]:SetText(col.fmt(d)) end end
            row.sel:SetShown(d.id == selectedItem)
            row.add:Refresh()
            if row.search then row.search:SetShown(A.ahOpen and true or false); ns.TK.CompactIcons(row) end   -- loupe seulement à l'HDV (0.19)
            if row.go then
                local valid = d.offer and ns.Navigation.Validate(d.offer) and true or false
                row.go:SetUsable(valid)
                row.copy:SetUsable(valid)
            end
        end,
    })
    list:SetPoint("TOPLEFT", 0, -120)
    view.itemsList = list
    cs.Bind(header, list, 20)
    ns.TK.BindFilters(header, list, cf, cs, sorter, function() view.Refresh() end)
    cs.Apply()
    if mode == "ah" then
        -- Fenêtre principale trop étroite : clic droit sur l'en-tête seulement
        local colBtn = cs.Button(view)
        colBtn:SetPoint("TOPRIGHT", -14, -58)
        view.columnsButton = colBtn
    end

    -- --- Édition de l'article choisi / edit selected item ---------------------------
    local yEdit = -120 - layout.rows * 20 - 10
    local editLbl = W.Text(view, "GameFontNormalSmall", "", "LEFT", mode == "ah" and 300 or 200)
    editLbl:SetPoint("TOPLEFT", 0, yEdit - 4)
    editLbl:SetWordWrap(false)
    local qtyLbl = W.Text(view, "GameFontNormalSmall", TR("Quantité voulue :"))
    qtyLbl:SetPoint("LEFT", editLbl, "RIGHT", 10, 0)
    local qtyEdit = W.Edit(view, 50, function(self)
        if selectedItem then LS.SetQty(LS.ActiveId(), selectedItem, U.ParseNumber(self:GetText())) end
    end)
    qtyEdit:SetPoint("LEFT", qtyLbl, "RIGHT", 8, 0)
    local maxLbl = W.Text(view, "GameFontNormalSmall", TR("Prix max (po) :"))
    maxLbl:SetPoint("LEFT", qtyEdit, "RIGHT", 16, 0)
    local maxEdit = W.Edit(view, 60, function(self)
        if selectedItem then
            local v = U.ParseNumber(self:GetText())
            LS.SetMax(LS.ActiveId(), selectedItem, v and math.floor(v * 10000 + 0.5) or nil)
        end
    end)
    maxEdit:SetPoint("LEFT", maxLbl, "RIGHT", 8, 0)
    view.qtyEdit, view.maxEdit = qtyEdit, maxEdit
    local editWidgets = { qtyLbl, qtyEdit, maxLbl, maxEdit }

    local summary = W.Text(view, "GameFontHighlightSmall", "", "LEFT", WIDTH - 10)
    summary:SetPoint("TOPLEFT", 0, yEdit - 30)
    summary:SetWordWrap(false)
    -- Coût de la liste au meilleur prix connu (case verte) / list cost line
    local totalText = W.Text(view, "GameFontHighlightSmall", "", "LEFT", WIDTH - 10)
    totalText:SetPoint("TOPLEFT", 0, yEdit - 46)
    totalText:SetWordWrap(false)
    view.totalText = totalText

    -- --- Rafraîchissement / refresh ---------------------------------------------------
    function view.Refresh()
        local l = LS.Active()
        local lid = LS.ActiveId()
        if title then title:SetText(l and l.name or "") end
        if selector then selector:Refresh() end
        wipe(rows)
        local done, total = 0, 0
        -- Totaux sur toute la liste (indépendants du filtre d'affichage) :
        -- cost = tout acheter, remain = ce qui manque encore, missing = sans prix.
        local T = { cost = 0, remain = 0, remainItems = 0, missing = 0 }
        local filter = ns.settings.lists.bestFilter or "all"
        local buyableOnly = ns.settings.lists.buyableOnly and true or false
        for pos, e in ipairs(l and l.items or {}) do
            local owned, want, isDone = LS.Progress(e)
            local pnj, offer = vendorOffer(e.id)
            local info = U.ItemInfo(e.id)
            local d = { id = e.id, qty = want, owned = owned, done = isDone, max = e.max, pnj = pnj, offer = offer,
                sale = ns.Auctions and ns.Auctions.Short(e.id), saleN = ns.Auctions and ns.Auctions.Total(e.id) or 0,
                name = (info and info.name) or ns.Data.names[e.id], prices = {}, order = pos }
            ns.TK.FillItem(d)
            for _, k in ipairs({ "A", "H", "N" }) do d.prices[k] = priceOn(k, e.id) end
            d.best, d.bestKey = bestOffer(d, buyableOnly)
            if d.best then
                T.cost = T.cost + d.best * want
                local need = math.max(0, want - owned)
                if need > 0 then T.remain = T.remain + d.best * need; T.remainItems = T.remainItems + 1 end
            elseif not isDone then
                T.missing = T.missing + 1
            end
            total = total + 1
            if isDone then done = done + 1 end
            local keep = filter == "all" or (filter == "none" and d.bestKey == nil) or (filter ~= "none" and d.bestKey == filter)
            if keep then rows[#rows + 1] = d end
        end
        sorter.Sort(rows)
        header:Update(sorter.Keys())
        filterBox:Refresh()
        buyable:SetChecked(buyableOnly)
        local shownTxt = filter == "all" and "" or U.Color(U.colors.warn, string.format(TR(" · filtre : %d / %d affichés"), #rows, total))
        list:SetEmptyText(total == 0 and TR("Liste vide.\nAjoutez des objets avec l'icône « + » des tableaux, Alt+clic sur un objet,\nou le champ « Ajouter » ci-dessus.")
            or TR("Aucun article ne correspond au filtre « Meilleur achat »."))
        list:SetData(rows, true)
        local e = selectedItem and LS.Entry(lid, selectedItem)
        if not e then selectedItem = nil end
        for _, wdg in ipairs(editWidgets) do wdg:SetShown(e ~= nil) end
        if e then
            local info = U.ItemInfo(e.id)
            editLbl:SetText(TR("Article : ") .. (U.QualityName(e.id, (info and info.name) or ns.Data.names[e.id]) or e.id))
            if not qtyEdit:HasFocus() then qtyEdit:SetText(tostring(e.qty)) end
            if not maxEdit:HasFocus() then
                local txt = ""
                if e.max then txt = U.Dec((string.format("%.4f", e.max / 10000):gsub("0+$", ""):gsub("%.$", ""))) end
                maxEdit:SetText(txt)
            end
        else
            editLbl:SetText(U.Color(U.colors.dim, TR("Cliquez sur un article pour modifier sa quantité ou son prix maximum.")))
            editLbl:SetWidth(WIDTH - 10)
        end
        if e then editLbl:SetWidth(mode == "ah" and 300 or 200) end
        summary:SetText(string.format(TR("%s · %d / %d article(s) obtenu(s)%s%s"), U.Color(U.colors.title, l and l.name or ""), done, total,
            shownTxt, A.ahOpen and "" or U.Color(U.colors.dim, TR(" · ouvrez l'HDV pour rechercher"))) .. cf.Note(#list.data))
        searchAll:SetEnabled(A.ahOpen and total > done)
        view.totals = T
        if total == 0 then
            totalText:SetText("")
        else
            totalText:SetText(U.Color(U.colors.title, TR("Coût de la liste : ")) .. U.Money(T.cost)
                .. U.Color(U.colors.title, TR("  ·  reste à acheter : ")) .. (T.remain > 0 and U.Money(T.remain) or U.Color(U.colors.good, "rien"))
                .. (T.remainItems > 0 and U.Color(U.colors.dim, " (" .. T.remainItems .. TR(" article(s))")) or "")
                .. (T.missing > 0 and U.Color(U.colors.warn, "  ·  " .. T.missing .. TR(" sans prix sous le maximum")) or ""))
        end
    end

    ns.On("LISTS_CHANGED", function() if view:IsVisible() then view.Refresh() end end)
    ns.On("INVENTORY_CHANGED", function() if view:IsVisible() then view.Refresh() end end)
    ns.On("MARKET_CHANGED", function() if view:IsVisible() then view.Refresh() end end)
    ns.On("AUCTIONS_CHANGED", function() if view:IsVisible() then view.Refresh() end end)
    ns.On("AH_SHOW", function() if view:IsVisible() then view.Refresh() end end)
    ns.On("AH_CLOSED", function() if view:IsVisible() then view.Refresh() end end)
    ns.RegisterEvent("BAG_UPDATE_DELAYED", function() if view:IsVisible() then view.Refresh() end end)
    ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function() if view:IsVisible() then list:Refresh() end end)
    view:SetScript("OnShow", function() view.Refresh() end)
    return view
end
