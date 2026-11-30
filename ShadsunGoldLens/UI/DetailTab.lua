-- =============================================================================
-- Shadsun Gold Lens — UI/DetailTab.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Onglet « Objet » : recherche (ID, lien, nom), prix, rentabilité,
--      liste complète des marchands, navigation TomTom / carte, statut et
--      provenance des données.
-- EN : Item detail tab: search, prices, all vendors, navigation, provenance.
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U, L, W = ns.U, ns.L, ns.W
local C = ns.Catalog

ns.UI.RegisterTab("detail", "Objet", function(page)
    local current, currentLink, selectedOffer

    -- --- Recherche / search -------------------------------------------------
    local lbl = W.Text(page, "GameFontNormal", TR("Objet :"))
    lbl:SetPoint("TOPLEFT", 4, -6)
    local search = W.Edit(page, 260)
    search:SetPoint("LEFT", lbl, "RIGHT", 10, 0)
    page.search = search
    search:SetScript("OnEnter", function(self)
        W.ShowTip(self, TR("Objet :"), TR("ID, nom, ou Maj+clic sur un objet"))
    end)
    search:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local results -- liste des correspondances / matches list

    local select -- forward
    local function lookup()
        local q = U.Trim(search:GetText())
        if q == "" then return end
        local id = U.ItemID(q)
        if id then
            results:Hide()
            select(id, q:find("item:") and q or nil)
            return
        end
        local found = C.SearchByName(q, 40)
        if #found == 1 then
            results:Hide()
            select(found[1].id)
        elseif #found > 1 then
            results.list:SetData(found)
            results:Show()
        else
            results:Hide()
            page.nameText:SetText(U.Color(U.colors.warn, TR("Aucun objet du catalogue ne correspond. Essayez l'ID ou un lien (Maj+clic).")))
        end
    end
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus(); lookup() end)
    local go = W.Button(page, "Chercher", 90, 22, lookup)
    go:SetPoint("LEFT", search, "RIGHT", 8, 0)
    local last = W.Button(page, TR("Dernier survol"), 120, 22, function()
        if ns.lastItem then select(ns.lastItem, ns.lastLink) end
    end)
    last:SetPoint("LEFT", go, "RIGHT", 6, 0)

    -- Insertion d'un lien par Maj+clic quand le champ a le focus.
    W.AcceptLinks(search, function(box, link)
        box:SetText(link)
        lookup()
    end)

    -- --- En-tête objet (0.18) : icône, nom, statut, liste, possédé -----------
    -- Item header card: icon, name, status, shopping list, owned.
    local head = W.Panel(page, 812, 48)
    head:SetPoint("TOPLEFT", 0, -32)
    page.headPanel = head
    local icon = head:CreateTexture(nil, "ARTWORK")
    icon:SetSize(38, 38)
    icon:SetPoint("TOPLEFT", 6, -5)
    icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    local iconBtn = CreateFrame("Button", nil, head)
    iconBtn:SetAllPoints(icon)
    iconBtn:SetScript("OnEnter", function(self)
        if current then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(current)
            GameTooltip:Show()
        end
    end)
    iconBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.nameText = W.Text(head, "GameFontNormalLarge", TR("Survolez un objet puis cliquez sur « Dernier survol », ou saisissez un ID."), "LEFT", 470)
    page.nameText:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -2)
    page.nameText:SetWordWrap(false)
    local subText = W.Text(head, "GameFontHighlightSmall", "", "LEFT", 470)
    subText:SetPoint("TOPLEFT", page.nameText, "BOTTOMLEFT", 0, -5)
    subText:SetWordWrap(false)

    -- Liste d'achats active : « - » et « + » (Maj+clic : ±5), dans le cadre (0.18 :
    -- le texte ne déborde plus). / Active list buttons, kept inside the card.
    local listBox = CreateFrame("Frame", nil, head)
    listBox:SetSize(280, 20)
    listBox:SetPoint("TOPRIGHT", -8, -5)
    local listLbl = W.Text(listBox, "GameFontNormalSmall", TR("Liste :"))
    listLbl:SetPoint("LEFT", 0, 0)
    local plus = W.AddButton(listBox, function() return current end)
    plus:SetPoint("LEFT", listLbl, "RIGHT", 26, 0)
    page.listPlus, page.listMinus = plus, plus.minus
    local listState = W.Text(listBox, "GameFontHighlightSmall", "", "LEFT", 170)
    listState:SetPoint("LEFT", plus, "RIGHT", 6, 0)
    listState:SetWordWrap(false)
    page.listState = listState
    local ownedText = W.Text(head, "GameFontHighlightSmall", "", "RIGHT", 280)
    ownedText:SetPoint("BOTTOMRIGHT", -8, 7)
    ownedText:SetWordWrap(false)
    page.ownedText = ownedText
    local function refreshListState()
        listBox.data = current and { id = current } or nil
        plus:SetUsable(current ~= nil)
        if current then plus:Refresh() else plus.minus:SetUsable(false); plus.badge:SetText("") end
        local l = ns.Lists and ns.Lists.Active()
        local q = (current and ns.Lists) and ns.Lists.ActiveQty(current) or 0
        if not current or not l then listState:SetText("")
        elseif q > 0 then listState:SetText(U.Color(U.colors.good, q .. TR(" dans « ") .. l.name .. TR(" »")))
        else listState:SetText(U.Color(U.colors.dim, TR("pas dans « ") .. l.name .. TR(" »"))) end
    end
    ns.On("LISTS_CHANGED", function() if page:IsVisible() then refreshListState() end end)

    -- --- Bandeau du verdict : bénéfice net sur votre marché de revente ------
    -- Verdict banner: net profit on your resale market.
    local banner = W.Panel(page, 812, 28)
    banner:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -6)
    page.banner = banner
    local bannerBar = banner:CreateTexture(nil, "ARTWORK")
    bannerBar:SetPoint("TOPLEFT", 3, -3)
    bannerBar:SetPoint("BOTTOMLEFT", 3, 3)
    bannerBar:SetWidth(4)
    bannerBar:SetColorTexture(0.5, 0.5, 0.5, 1)
    local bannerMain = W.Text(banner, "GameFontNormal", "", "LEFT", 450)
    bannerMain:SetPoint("LEFT", 14, 0)
    bannerMain:SetWordWrap(false)
    page.bannerText = bannerMain
    local bannerSide = W.Text(banner, "GameFontHighlightSmall", "", "RIGHT", 330)
    bannerSide:SetPoint("RIGHT", -10, 0)
    bannerSide:SetWordWrap(false)

    -- --- Cartes : marchand et les trois HDV -----------------------------------
    -- Cards: vendor and the three auction houses, side by side.
    local CARD_W, CARD_H, GAP = 197, 112, 8
    local function card(i)
        local c = W.Panel(page, CARD_W, CARD_H)
        c:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", (i - 1) * (CARD_W + GAP), -6)
        c.title = W.Text(c, "GameFontNormal", "", "LEFT", 130)
        c.title:SetPoint("TOPLEFT", 8, -7)
        c.title:SetWordWrap(false)
        c.tag = W.Text(c, "GameFontNormalSmall", "", "RIGHT", 70)
        c.tag:SetPoint("TOPRIGHT", -8, -8)
        c.tag:SetWordWrap(false)
        c.big = W.Text(c, "GameFontHighlightLarge", "", "LEFT", CARD_W - 16)
        c.big:SetPoint("TOPLEFT", 8, -28)
        c.big:SetWordWrap(false)
        c.lines = {}
        for k = 1, 3 do
            local l = W.Text(c, "GameFontHighlightSmall", "", "LEFT", CARD_W - 16)
            l:SetPoint("TOPLEFT", 8, -52 - (k - 1) * 18)
            l:SetWordWrap(false)
            c.lines[k] = l
        end
        return c
    end
    local cards = { card(1), card(2), card(3), card(4) }
    page.cards = cards
    local function setBorder(c, r, g, b) c:SetBackdropBorderColor(r, g, b, 0.95) end

    -- --- Détails du calcul et provenance (deux colonnes) ------------------------
    -- Calculation details and provenance, two key/value columns.
    local details = W.Panel(page, 812, 68)
    details:SetPoint("TOPLEFT", cards[1], "BOTTOMLEFT", 0, -6)
    local detailRows = {}
    for col = 1, 2 do
        for k = 1, 4 do
            local x = (col - 1) * 406
            local key = W.Text(details, "GameFontNormalSmall", "", "LEFT", 168)
            key:SetPoint("TOPLEFT", x + 10, -6 - (k - 1) * 15)
            key:SetWordWrap(false)
            local val = W.Text(details, "GameFontHighlightSmall", "", "RIGHT", 222)
            val:SetPoint("TOPRIGHT", details, "TOPLEFT", x + 400, -6 - (k - 1) * 15)
            val:SetWordWrap(false)
            detailRows[#detailRows + 1] = { key = key, val = val }
        end
    end
    page.detailRows = detailRows
    local function setDetail(i, k, v)
        detailRows[i].key:SetText(k and TR(k) or "")
        detailRows[i].val:SetText(v or "")
    end

    -- --- Liste des vendeurs / vendor list -----------------------------------
    local header = W.Text(page, "GameFontNormal", TR("Marchands connus"))
    header:SetPoint("TOPLEFT", details, "BOTTOMLEFT", 2, -8)
    local cols = { { "Marchand", 0, 168 }, { "Faction", 170, 62 }, { TR("Zone et coordonnées"), 234, 196 },
        { "Prix", 432, 120 }, { "Remarques", 554, 104 }, { "", 660, 140 } }
    for _, c in ipairs(cols) do
        local h = W.Text(page, "GameFontNormalSmall", c[1])
        h:SetPoint("TOPLEFT", header, "BOTTOMLEFT", c[2], -6)
    end
    local list = W.List(page, 812, {
        rows = 4, rowHeight = 22,
        create = function(row)
            row.cells = {}
            for i = 1, 5 do
                local fs = W.Text(row, "GameFontHighlightSmall", "", "LEFT", cols[i][3])
                fs:SetPoint("LEFT", cols[i][2] + 2, 0)
                fs:SetWordWrap(false)
                row.cells[i] = fs
            end
            row.tomtom = W.Button(row, L.NAV_TOMTOM, 66, 18, function(self)
                local ok, msg = ns.Navigation.AddWaypoint(self:GetParent().data, page.itemName)
                U.Print(msg)
            end)
            row.tomtom:SetPoint("LEFT", 660, 0)
            row.map = W.Button(row, L.NAV_MAP, 60, 18, function(self)
                local ok, msg = ns.Navigation.ShowOnMap(self:GetParent().data)
                if not ok then U.Print(msg) end
            end)
            row.map:SetPoint("LEFT", row.tomtom, "RIGHT", 4, 0)
            row:SetScript("OnClick", function(self)
                page.list.selectedIndex = self.index
                page.list:Refresh()
                page.SelectOffer(self.data)
            end)
        end,
        update = function(row, o)
            local name = o.name
            if o.source == "PERSONAL" then name = name .. " " .. U.Color(U.colors.good, "(vu)") end
            row.cells[1]:SetText(name)
            row.cells[2]:SetText(U.SideText(o.side))
            row.cells[3]:SetText(C.LocationText(o))
            row.cells[4]:SetText(C.PriceText(o))
            local notes = {}
            if o.condText then notes[#notes + 1] = "Condition" end
            if o.unavailable then notes[#notes + 1] = "Indispo." elseif o.limited then notes[#notes + 1] = TR("Stock limité") end
            if o.moves then notes[#notes + 1] = TR("Itinérant") end
            if o.enemy then notes[#notes + 1] = "Adverse" end
            row.cells[5]:SetText(U.Color(U.colors.warn, table.concat(notes, ", ")))
            local valid = ns.Navigation.Validate(o)
            row.tomtom:SetEnabled(valid and true or false)
            row.map:SetEnabled(valid and true or false)
        end,
    })
    list:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -20)
    page.list = list

    -- --- Détail du vendeur sélectionné / selected vendor detail -------------
    local selText = W.Text(page, "GameFontHighlightSmall", "", "LEFT", 810)
    selText:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -4)
    selText:SetSpacing(2)
    local cmdLabel = W.Text(page, "GameFontNormalSmall", L.NAV_CMD)
    cmdLabel:SetPoint("BOTTOMLEFT", 4, 6)
    local cmdBox = W.CopyLine(page, 520)
    cmdBox:SetPoint("LEFT", cmdLabel, "RIGHT", 10, 0)

    function page.SelectOffer(o)
        selectedOffer = o
        if not o then selText:SetText(""); cmdBox:SetText(""); return end
        local parts = {
            U.Color(U.colors.title, o.name) .. TR(" · PNJ n° ") .. o.npc .. " · " .. U.SideText(o.side)
                .. " · " .. C.LocationText(o) .. " · " .. C.PriceText(o),
            TR("Source : ") .. C.SourceText(o),
        }
        if o.condText then parts[#parts + 1] = TR("Condition : ") .. o.condText end
        if o.stock and o.stock >= 0 then parts[#parts + 1] = TR("Stock observé : ") .. o.stock
        elseif o.limited then parts[#parts + 1] = L.LIMITED end
        if o.moves then
            local alt = o.alt and U.MapName(o.alt.map)
            parts[#parts + 1] = L.MOVES .. (alt and (TR(" · autre position connue : ") .. alt .. " " .. U.Coord(o.alt.x) .. ", " .. U.Coord(o.alt.y)) or "")
        end
        selText:SetText(table.concat(parts, "\n"))
        cmdBox:SetText(ns.Navigation.Command(o) or L.NAV_CMD_NONE)
    end

    -- --- Rafraîchissement / refresh -----------------------------------------
    local function refresh()
        if not current then return end
        local view = C.GetView(current)
        local info = U.ItemInfo(current)
        local instant = U.ItemInstant(current)
        page.itemName = info and info.name or ns.Data.names[current]
        icon:SetTexture((info and info.icon) or (instant and instant.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
        local name = info and info.link or page.itemName or (TR("Objet n° ") .. current)
        page.nameText:SetText(name)
        local sub = { TR("ID ") .. current }
        if instant then
            sub[#sub + 1] = U.ClassName(instant.classID) or (TR("classe ") .. tostring(instant.classID))
            if instant.classID == U.RECIPE_CLASS then
                sub[#sub + 1] = TR("Profession : ") .. (U.SubClassName(instant.classID, instant.subClassID) or "?")
                local spell, spellID = U.ItemSpell(current)
                if spell then sub[#sub + 1] = TR("enseigne « ") .. spell .. TR(" »") .. (spellID and (TR(" (sort ") .. spellID .. ")") or "") end
            end
        end
        sub[#sub + 1] = U.Color(C.StatusColor(view.status), C.StatusText(view.status))
        subText:SetText(table.concat(sub, " · "))

        local best = view.best
        local MK, E = ns.Market, ns.Economy
        local price, age, state = ns.Prices.Best(current, info and info.link or currentLink)
        ownedText:SetText(U.Color(U.colors.title, TR("Possédé : ")) .. (ns.Inventory.Text(current) or U.Color(U.colors.dim, TR("aucun"))))

        -- Bandeau : verdict sur le marché de revente des réglages
        local r, reason = E.Evaluate(current, best, price, age, info)
        local sellKey = MK.SellKey()
        local _, pct = E.Rate()
        if r then
            local col = E.VerdictColor(r)
            bannerMain:SetText(U.Color(U.colors.title, TR("Bénéfice net : ")) .. U.Color(col, U.Money(r.profit, true, true))
                .. (r.qty > 1 and U.Color(U.colors.dim, TR(" / lot de ") .. r.qty) or "")
                .. U.Color(U.colors.dim, "  ·  ") .. U.Color(U.colors.title, TR("Rentabilité : ")) .. U.Color(col, U.Percent(r.roi, true)))
            bannerSide:SetText(U.Color(col, E.VerdictText(r)) .. U.Color(U.colors.dim, "  ·  " .. TR("revente : ") .. MK.Label(sellKey)))
            local rr, gg, bb = U.HexColor(col)
            bannerBar:SetColorTexture(rr, gg, bb, 1)
        else
            bannerMain:SetText(U.Color(U.colors.title, TR("Bénéfice net : ")) .. U.Color(U.colors.dim, L.CALC_IMPOSSIBLE))
            bannerSide:SetText(U.Color(U.colors.dim, tostring(reason or "")))
            bannerBar:SetColorTexture(0.45, 0.45, 0.45, 1)
        end

        -- Carte 1 : marchand (achat), rachat par un marchand
        local vc = cards[1]
        vc.title:SetText(TR("Marchand"))
        vc.tag:SetText(U.Color(C.StatusColor(view.status), C.StatusText(view.status, true) or ""))
        setBorder(vc, 0.30, 0.26, 0.18)
        if best then
            vc.big:SetText(C.PriceText(best))
            vc.lines[1]:SetText(best.name .. U.Color(U.colors.dim, " · ") .. U.SideText(best.side))
            vc.lines[2]:SetText(U.Color(U.colors.dim, C.LocationText(best)))
        else
            vc.big:SetText(U.Color(U.colors.dim, view.status == "NONE" and TR("aucun vendeur connu") or TR("information non disponible")))
            vc.lines[1]:SetText("")
            vc.lines[2]:SetText("")
        end
        vc.lines[3]:SetText(U.Color(U.colors.title, TR("Rachat : ")) .. (info and ((info.sellPrice or 0) > 0 and U.Money(info.sellPrice) or L.UNSELLABLE) or L.UNKNOWN_YET))

        -- Cartes 2 à 4 : HDV de votre faction, neutre, autre faction
        local mine = MK.PlayerKey()
        local order = { mine, "N", mine == "A" and "H" or "A" }
        for i, key in ipairs(order) do
            local c = cards[i + 1]
            local snap = MK.Snap(key)
            local unit, qty = MK.Item(snap, current)
            c.title:SetText(MK.ColorLabel(key))
            if key == sellKey then
                c.tag:SetText(U.Color(U.colors.title, TR("revente")))
                setBorder(c, 1, 0.82, 0)
            elseif key ~= "N" and key ~= mine then
                c.tag:SetText(U.Color(U.colors.dim, TR("autre faction")))
                setBorder(c, 0.30, 0.26, 0.18)
            else
                c.tag:SetText("")
                setBorder(c, 0.30, 0.26, 0.18)
            end
            if unit then
                local isnap = MK.ItemSnap(snap, current)
                c.big:SetText(U.Money(unit))
                c.lines[1]:SetText(U.Color(U.colors.dim, TR("%s en vente", U.Group(qty or 0)) .. " · " .. MK.SourceText(isnap or snap)))
                local spd, usual = MK.Stats(snap, current)
                local dt = MK.DeltaText(MK.ValueDelta(unit, usual), true)
                c.lines[2]:SetText(MK.SalesText(spd) .. (dt ~= "" and (U.Color(U.colors.dim, " · ") .. dt) or ""))
                local rk = best and E.Evaluate(current, best, unit, MK.AgeDays(isnap and isnap.time or snap.time), info, MK.Rate(key))
                if rk then
                    c.lines[3]:SetText(U.Color(U.colors.title, TR("Bénéfice : ")) .. U.Color(E.VerdictColor(rk), U.Money(rk.profit, true, true))
                        .. U.Color(U.colors.dim, " (" .. U.Percent(rk.roi, true) .. ")"))
                else
                    c.lines[3]:SetText("")
                end
            else
                c.big:SetText(U.Color(U.colors.dim, "—"))
                c.lines[1]:SetText(U.Color(U.colors.dim, snap and TR("absent du scan") or TR("pas de prix pour cet HDV")))
                c.lines[2]:SetText("")
                c.lines[3]:SetText("")
            end
        end

        -- Détails : calcul (gauche) et provenance (droite)
        if r then
            setDetail(1, "Seuil de rentabilité HDV / u.", U.Money(r.breakEven))
            setDetail(2, "Marge sur prix de vente", U.Percent(r.margin, true))
        else
            setDetail(1, "Seuil de rentabilité HDV / u.", "—")
            setDetail(2, "Marge sur prix de vente", "—")
        end
        setDetail(3, "Commission de revente", string.format(TR("%s %% (%s)"), tostring(pct), MK.Label(sellKey)))
        local hist = (state ~= "LIVE" and price) and (U.Money(price) .. (age and (" · " .. (age == 0 and L.AH_TODAY or string.format(L.AH_AGE, age))) or "")) or nil
        setDetail(4, "Historique Auctionator", hist or U.Color(U.colors.dim, (state == "NO_ADDON" or state == "NO_API") and TR("Auctionator absent") or "—"))
        if best then
            local acc = 0
            for _, o in ipairs(view.offers) do if o.accessible then acc = acc + 1 end end
            setDetail(5, "Exclusivité", C.ExclusivityText(view.excl))
            setDetail(6, "Vendeurs", TR("%d · accessibles pour vous : %d", #view.offers, acc))
            setDetail(7, "Source du meilleur", C.SourceText(best))
            local arb = C.ArbitrageText(view.excl)
            setDetail(8, arb and "Arbitrage" or nil, arb and U.Color(U.colors.warn, arb) or "")
        else
            setDetail(5, "Statut", C.StatusText(view.status))
            setDetail(6, nil, U.Color(U.colors.dim, view.status == "NONE" and L.NO_VENDOR_KNOWN or L.NO_DATA))
            setDetail(7, nil, U.Color(U.colors.dim, TR("Visitez un marchand qui le vend : l'add-on l'enregistrera automatiquement.")))
            setDetail(8, nil, "")
        end

        list:SetData(view.offers)
        list.selectedIndex = view.best and 1 or nil
        list:Refresh()
        page.SelectOffer(view.best)
    end
    page.Refresh = refresh

    select = function(id, link)
        current, currentLink = id, link
        search:SetText(tostring(id))
        U.RequestItem(id)
        refresh()
        refreshListState()
    end

    -- Liste des résultats de recherche par nom / name search results
    results = W.Panel(page, 420, 6 * 20 + 12)
    results:SetPoint("TOPLEFT", search, "BOTTOMLEFT", -6, -2)
    results:SetFrameLevel(page:GetFrameLevel() + 20)
    results.list = W.List(results, 412, {
        rows = 6, rowHeight = 20,
        create = function(row)
            row.text = W.Text(row, "GameFontHighlightSmall", "", "LEFT", 380)
            row.text:SetPoint("LEFT", 6, 0)
            row:SetScript("OnClick", function(self) results:Hide(); select(self.data.id) end)
        end,
        update = function(row, d) row.text:SetText((U.QualityName(d.id, d.name) or d.name) .. U.Color(U.colors.dim, "  (" .. d.id .. ")")) end,
    })
    results.list:SetPoint("TOPLEFT", 4, -6)
    results:Hide()

    ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, id)
        if id == current and page:IsVisible() then refresh() end
    end)
    ns.On("DATA_CHANGED", function() if page:IsVisible() then refresh() end end)
    ns.On("PRICES_CHANGED", function() if page:IsVisible() then refresh() end end)
    ns.On("SETTINGS_CHANGED", function() if page:IsVisible() then refresh() end end)
    ns.On("MARKET_CHANGED", function() if page:IsVisible() then refresh() end end)

    page.OnActivate = function(_, itemID)
        if itemID then select(itemID)
        elseif not current and ns.lastItem then select(ns.lastItem, ns.lastLink)
        elseif current then refresh() end
    end
end)
