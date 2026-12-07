-- =============================================================================
-- Shadsun Gold Lens — UI/Widgets.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Composants d'interface réutilisables, construits uniquement avec des
--      gabarits présents dans le client moderne (BackdropTemplate,
--      UIPanelButtonTemplate, UICheckButtonTemplate, InputBoxTemplate,
--      UIPanelCloseButton). Les listes recyclent un nombre fixe de lignes :
--      aucune création infinie de cadres ou de textures.
-- EN : Reusable widgets; fixed row pools (no unbounded frame creation).
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U = ns.U
local W = {}
ns.W = W

W.BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
W.PANEL_BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
}

function W.Text(parent, template, text, justify, width)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetJustifyH(justify or "LEFT")
    if width then fs:SetWidth(width) end
    if text then fs:SetText(ns.T(text)) end
    return fs
end

function W.Panel(parent, w, h)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    if w and h then f:SetSize(w, h) end
    f:SetBackdrop(W.PANEL_BACKDROP)
    f:SetBackdropColor(0.04, 0.05, 0.07, 0.85)
    f:SetBackdropBorderColor(0.30, 0.26, 0.18, 0.9)
    return f
end

function W.Button(parent, text, w, h, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w or 100, h or 22)
    b:SetText(ns.T(text))
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

function W.Check(parent, label, get, set, tooltip)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    local fs = W.Text(parent, "GameFontHighlight", label)
    fs:SetPoint("LEFT", c, "RIGHT", 2, 1)
    c.label = fs
    c:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        ns.Fire("SETTINGS_CHANGED")
    end)
    if tooltip then
        c:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(label, 1, 0.82, 0)
            GameTooltip:AddLine(tooltip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    function c:Refresh() self:SetChecked(get() and true or false) end
    c:Refresh()
    return c
end

-- -----------------------------------------------------------------------------
-- Maj+clic sur un objet (sacs, HDV, chat, infobulle…) pendant qu'un champ de
-- recherche a le focus : le lien est envoyé à ce champ. Le jeu passe par
-- ChatFrameUtil.InsertLink (client actuel) ou ChatEdit_InsertLink (ancien) ;
-- les deux sont surveillés, un seul passage est pris en compte.
-- Shift+click item links into whichever registered search box has focus.
-- -----------------------------------------------------------------------------
local linkTargets, linkHooked, lastLink = {}, false, { link = nil, t = -1 }
local function onInsertLink(link)
    if type(link) ~= "string" or not link:find("item:", 1, true) then return end
    local now = GetTime and GetTime() or 0
    if lastLink.link == link and now - lastLink.t < 0.05 then return end   -- double crochet
    for _, t in ipairs(linkTargets) do
        if t.box:IsVisible() and t.box:HasFocus() then
            lastLink.link, lastLink.t = link, now
            t.fn(t.box, link)
            return
        end
    end
end

-- Nom d'objet contenu dans un lien « |h[Nom]|h » / item name inside a link
function W.LinkName(link)
    return type(link) == "string" and link:match("|h%[(.-)%]|h") or nil
end

-- fn(box, link) ; par défaut, le lien remplace le texte du champ.
function W.AcceptLinks(box, fn)
    linkTargets[#linkTargets + 1] = { box = box, fn = fn or function(b, link) b:SetText(link) end }
    if linkHooked then return box end
    linkHooked = true
    if type(ChatEdit_InsertLink) == "function" then hooksecurefunc("ChatEdit_InsertLink", onInsertLink) end
    if ChatFrameUtil and type(ChatFrameUtil.InsertLink) == "function" then hooksecurefunc(ChatFrameUtil, "InsertLink", onInsertLink) end
    return box
end

function W.Edit(parent, w, onCommit)
    local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    e:SetSize(w or 120, 20)
    e:SetAutoFocus(false)
    e:SetMaxLetters(200)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    if onCommit then
        e:SetScript("OnEnterPressed", function(self) onCommit(self); self:ClearFocus() end)
        e:SetScript("OnEditFocusLost", function(self) onCommit(self) end)
    else
        e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    return e
end

-- Champ numérique lié à un paramètre (saisie « 5,5 » acceptée)
function W.NumberSetting(parent, label, section, key, minV, maxV, width, labelW)
    local fs = W.Text(parent, "GameFontHighlight", label)
    -- labelW : largeur fixe du libellé (champs alignés, jamais de chevauchement)
    if labelW then fs:SetWidth(labelW); fs:SetWordWrap(false) end
    local e = W.Edit(parent, width or 60, function(self)
        local v = U.ParseNumber(self:GetText())
        if v then
            v = math.min(math.max(v, minV), maxV)
            ns.settings[section][key] = v
            ns.Fire("SETTINGS_CHANGED")
        end
        self:SetText(U.Dec(ns.settings[section][key]))
    end)
    e:SetPoint("LEFT", fs, "RIGHT", 10, 0)
    function e:Refresh() self:SetText(U.Dec(ns.settings[section][key])) end
    e:Refresh()
    return fs, e
end

-- -----------------------------------------------------------------------------
-- Couleurs de l'interface / UI palette
-- -----------------------------------------------------------------------------
W.GOLD = { 0.90, 0.75, 0.40 }
W.BORDER = { 0.30, 0.26, 0.18 }
W.FIELD_BG = { 0.02, 0.025, 0.035, 0.92 }

local function tip(owner, title, text, anchor)
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_TOP")
    GameTooltip:SetText(ns.T(title), 1, 0.82, 0)
    if text then GameTooltip:AddLine(ns.T(text), 1, 1, 1, true) end
    GameTooltip:Show()
end
W.ShowTip = tip

-- Flèche : texture de sous-menu du jeu (pointe à droite), pivotée au besoin.
-- Arrow from the game's submenu texture (points right), rotated as needed.
W.ARROW = "Interface\\ChatFrame\\ChatFrameExpandArrow"
local ROT = { right = 0, up = math.pi / 2, left = math.pi, down = -math.pi / 2 }
function W.SetArrow(tex, dir)
    tex:SetTexture(W.ARROW)
    if tex.SetRotation then tex:SetRotation(ROT[dir] or 0) end
end

-- Bouton plat à fond sombre (champ, onglet, segment) / flat dark button
local function flatButton(parent, w, h, font)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    b:SetBackdrop(W.PANEL_BACKDROP)
    b:SetBackdropColor(W.FIELD_BG[1], W.FIELD_BG[2], W.FIELD_BG[3], W.FIELD_BG[4])
    b:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
    local fs = b:CreateFontString(nil, "ARTWORK", font or "GameFontNormalSmall")
    fs:SetPoint("LEFT", 8, 0)
    fs:SetPoint("RIGHT", -8, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    b:SetFontString(fs)
    b.label = fs
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", -1, 1)
    hl:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.10)
    return b
end
W.FlatButton = flatButton

-- -----------------------------------------------------------------------------
-- Bouton icône avec infobulle / icon button with tooltip
-- crop = true pour les icônes d'objets (bord retiré).
-- -----------------------------------------------------------------------------
function W.IconButton(parent, texture, title, text, onClick, size, crop)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(size or 18, size or 18)
    b:SetBackdrop(W.PANEL_BACKDROP)
    b:SetBackdropColor(0, 0, 0, 0.55)
    b:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", 1, -1)
    t:SetPoint("BOTTOMRIGHT", -1, 1)
    t:SetTexture(texture)
    if crop ~= false then t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    b.icon = t
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
        W.RowHover(self, true)
        tip(self, title, text)
    end)
    b:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
        W.RowHover(self, false)
        GameTooltip:Hide()
    end)
    function b:SetUsable(v)
        self:SetEnabled(v and true or false)
        self:SetAlpha(v and 1 or 0.3)
    end
    return b
end

-- Logo et icône de l'add-on (Media) / add-on logo and icon
W.LOGO = "Interface\\AddOns\\ShadsunGoldLens\\Media\\logo"
W.ICON = "Interface\\AddOns\\ShadsunGoldLens\\Media\\icon"
-- Grand médaillon (logo préparé pour 76 px, ombre portée) / large header medallion
W.MEDALLION = "Interface\\AddOns\\ShadsunGoldLens\\Media\\medaillon"
-- Même taille pour les trois add-ons Shadsun / same size in all three Shadsun add-ons
W.MEDALLION_SIZE, W.MEDALLION_X, W.MEDALLION_Y = 92, -28, 50

-- Survol d'un bouton dans une ligne de tableau : la ligne reste en surbrillance.
-- Hovering a button inside a table row keeps the row highlighted.
function W.RowHover(btn, on)
    local row = btn and btn:GetParent()
    if row and row.isListRow then
        if on then row:LockHighlight() else row:UnlockHighlight() end
    end
end

-- Icônes communes / shared icons
W.ICON_SEARCH = "Interface\\Common\\UI-Searchbox-Icon"
W.ICON_MAP = "Interface\\Icons\\INV_Misc_Map_01"
W.ICON_COPY = "Interface\\Icons\\INV_Misc_Note_01"
W.ICON_ADD = "Interface\\Buttons\\UI-PlusButton-Up"
W.ICON_REMOVE = "Interface\\Buttons\\UI-StopButton"
W.ICON_RELOAD = "Interface\\Buttons\\UI-RefreshButton"

-- Cellules « Sacs » et « Vente » / stock cells
W.TIP_BAGS = "Sacs et banque de vos personnages du serveur (objets mis en vente non comptés). Détail par personnage : infobulle de l'objet."
W.TIP_SALE = "Mis en vente à l'HDV, pas encore vendu (tous vos personnages du serveur). Relevé à chaque visite de l'HDV, corrigé par les messages de vente et d'expiration ; « ~ » = au plus."
function W.BagsText(d)
    local n = d.bags or 0
    return n > 0 and U.Color(U.colors.title, tostring(n)) or U.Color(U.colors.dim, "0")
end
function W.SaleText(d)
    return d.saleText and U.Color(U.colors.title, d.saleText) or U.Color(U.colors.dim, "-")
end

W.ICON_MINUS = "Interface\\Buttons\\UI-MinusButton-Up"
W.STEP_SHIFT = 5   -- Maj+clic : pas de 5 / Shift+click step

-- Boutons « + » et « - » : ajoutent ou retirent un exemplaire de l'objet de
-- la ligne dans la liste d'achats active (Maj+clic : 5). Le « - » se place
-- tout seul à gauche du « + » ; un badge sur le « + » donne la quantité déjà
-- dans la liste. getID(button) retourne l'identifiant de l'objet.
-- Add/remove buttons (the minus button sits left of the plus button).
local stepButtons = {}

local function stepTip(self, plus)
    local id = self.getID(self.main)
    local LS = ns.Lists
    local l = LS and LS.Active()
    local lines = {}
    lines[#lines + 1] = TR("Liste active : « ") .. (l and l.name or "?") .. TR(" » (onglet Listes).")
    if id then
        lines[#lines + 1] = TR("Dans la liste : ") .. LS.ActiveQty(id)
        local have = LS.HaveText(id)
        if have ~= "" then lines[#lines + 1] = TR("Vous avez : ") .. have end
    end
    lines[#lines + 1] = TR("Maj+clic : ") .. (plus and "+" or "-") .. W.STEP_SHIFT .. "." .. (plus and TR(" Alt+clic sur un objet ajoute aussi 1.") or TR(" Sous 1, l'objet quitte la liste."))
    tip(self, plus and TR("Ajouter à la liste d'achats") or TR("Retirer de la liste d'achats"), table.concat(lines, "\n"))
end

local function stepClick(self, sign)
    local id = self.getID(self.main)
    if not id then return end
    local n = (IsShiftKeyDown and IsShiftKeyDown()) and W.STEP_SHIFT or 1
    local _, msg = ns.Lists.Step(id, sign * n)
    U.Print(msg)
    if self:IsMouseOver() then stepTip(self, sign > 0) end
end

function W.AddButton(parent, getID)
    local b = W.IconButton(parent, W.ICON_ADD, TR("Ajouter à la liste d'achats"), nil, function(self) stepClick(self, 1) end, 18, false)
    local m = W.IconButton(parent, W.ICON_MINUS, TR("Retirer de la liste d'achats"), nil, function(self) stepClick(self, -1) end, 18, false)
    m:SetPoint("RIGHT", b, "LEFT", -2, 0)
    b.getID, m.getID, b.main, m.main, b.minus = getID, getID, b, b, m
    for _, btn in ipairs({ b, m }) do
        btn:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
            W.RowHover(self, true)
            stepTip(self, self == b)
        end)
    end
    local badge = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    badge:SetPoint("BOTTOMRIGHT", 1, -1)
    badge:SetTextColor(W.GOLD[1], W.GOLD[2], W.GOLD[3])
    b.badge = badge
    function b:Refresh()
        local id = self:GetParent().data and getID(self)
        local q = (id and ns.Lists) and ns.Lists.ActiveQty(id) or 0
        badge:SetText(q > 0 and (q > 99 and "99+" or tostring(q)) or "")
        m:SetUsable(q > 0)
    end
    b:HookScript("OnShow", function(self) self:Refresh() end)
    stepButtons[#stepButtons + 1] = b
    return b
end

ns.On("LISTS_CHANGED", function()
    for _, b in ipairs(stepButtons) do
        if b:IsVisible() and b:GetParent().data then b:Refresh() end
    end
end)

-- -----------------------------------------------------------------------------
-- Menus déroulants imbriqués / nested popup menus
-- items = { { text, value, checked, children = {…}, disabled, color }, … }
-- Clic sur une ligne avec valeur : sélection. Survol d'une ligne avec
-- sous-menu : ouverture du niveau suivant (3 niveaux au plus).
-- -----------------------------------------------------------------------------
local Menu = { levels = {}, MAX_ROWS = 30, ROW_H = 18 }
W.Menu = Menu

local function menuLevel(n)
    local f = Menu.levels[n]
    if f then return f end
    local name = "ShadsunGoldLensMenu" .. n
    f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetBackdrop(W.BACKDROP)
    f:SetBackdropColor(0.05, 0.06, 0.08, 0.98)
    f:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
    f.buttons = {}
    f.level = n
    f:Hide()
    if n == 1 then
        tinsert(UISpecialFrames, name)
        f:SetScript("OnHide", function() for i = 2, #Menu.levels do Menu.levels[i]:Hide() end end)
    end
    Menu.levels[n] = f
    return f
end

local function menuRow(f, i)
    local b = f.buttons[i]
    if b then return b end
    b = CreateFrame("Button", nil, f)
    b:SetHeight(Menu.ROW_H)
    b:SetPoint("TOPLEFT", 6, -6 - (i - 1) * Menu.ROW_H)
    b:SetPoint("RIGHT", f, "RIGHT", -6, 0)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.18)
    b.check = b:CreateTexture(nil, "ARTWORK")
    b.check:SetSize(14, 14)
    b.check:SetPoint("LEFT", 0, 0)
    b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    b.arrow = b:CreateTexture(nil, "ARTWORK")
    b.arrow:SetSize(12, 12)
    b.arrow:SetPoint("RIGHT", 0, 0)
    W.SetArrow(b.arrow, "right")
    local fs = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", 18, 0)
    fs:SetPoint("RIGHT", -14, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    b:SetFontString(fs)
    b:SetScript("OnEnter", function(self)
        local it = self.item
        if not it then return end
        for k = f.level + 1, #Menu.levels do Menu.levels[k]:Hide() end
        if it.children and #it.children > 0 and f.level < 3 then
            Menu.Open(self, it.children, f.onSelect, f.level + 1)
        elseif it.tip then
            -- Infobulle d'un choix (0.24.1) / item tooltip
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(it.text or "", 1, 0.82, 0)
            GameTooltip:AddLine(it.tip, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self) if self.item and self.item.tip then GameTooltip:Hide() end end)
    b:SetScript("OnClick", function(self)
        local it = self.item
        if not it or it.disabled then return end
        if it.value == nil and it.children then return end
        local cb = f.onSelect
        if it.keepOpen then
            -- Sélection multiple (0.19) : la case change, le menu reste ouvert.
            it.checked = not it.checked
            self.check:SetShown(it.checked and true or false)
            if cb then cb(it.value, it) end
            return
        end
        Menu.CloseAll()
        if cb then cb(it.value, it) end
    end)
    f.buttons[i] = b
    return b
end

function Menu.Open(anchor, items, onSelect, level)
    level = level or 1
    local f = menuLevel(level)
    f.onSelect, f.anchor = onSelect, anchor
    local n = math.min(#items, Menu.MAX_ROWS)
    local width = 140
    for i = 1, n do
        local it = items[i]
        local b = menuRow(f, i)
        b.item = it
        local txt = it.text or "?"
        if it.color then txt = U.Color(it.color, txt) end
        b:SetText(txt)
        b.check:SetShown(it.checked and true or false)
        b.arrow:SetShown(it.children ~= nil and #it.children > 0 and level < 3)
        b:SetEnabled(not it.disabled)
        b:SetAlpha(it.disabled and 0.45 or 1)
        b:Show()
        local fs = b:GetFontString()
        local fsw = (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0
        width = math.max(width, fsw + 46)
    end
    for i = n + 1, #f.buttons do f.buttons[i]:Hide(); f.buttons[i].item = nil end
    f:SetSize(math.min(width, 320), n * Menu.ROW_H + 12)
    f:ClearAllPoints()
    if level == 1 then
        f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    else
        f:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 8, 6)
    end
    f:Show()
    return f
end

function Menu.CloseAll()
    for _, f in ipairs(Menu.levels) do f:Hide() end
end

function Menu.IsOpenFor(anchor)
    local f = Menu.levels[1]
    return f and f:IsShown() and f.anchor == anchor
end

-- Ligne du menu ouvert portant ce texte (aide aux tests et au diagnostic).
function Menu.Find(text, level)
    local f = Menu.levels[level or 1]
    if not f or not f:IsShown() then return nil end
    for _, b in ipairs(f.buttons) do
        if b:IsShown() and b.item and b.item.text == text then return b end
    end
    return nil
end

-- Clic en dehors : fermeture / click outside closes the menus
ns.RegisterEvent("GLOBAL_MOUSE_DOWN", function()
    local first = Menu.levels[1]
    if not first or not first:IsShown() then return end
    for _, f in ipairs(Menu.levels) do if f:IsShown() and f:IsMouseOver() then return end end
    if first.anchor and first.anchor.IsMouseOver and first.anchor:IsMouseOver() then return end
    Menu.CloseAll()
end)

-- -----------------------------------------------------------------------------
-- Sélecteur à menu déroulant / dropdown selector
-- getText() : texte de la valeur ; build() : liste des lignes du menu ;
-- onSelect(value, item). Le libellé « Préfixe : valeur » reste lisible.
-- -----------------------------------------------------------------------------
function W.Dropdown(parent, w, prefix, getText, build, onSelect, tipText)
    local b = flatButton(parent, w, 22)
    b.label:SetPoint("RIGHT", -22, 0)
    local arrow = b:CreateTexture(nil, "ARTWORK")
    arrow:SetSize(12, 12)
    arrow:SetPoint("RIGHT", -6, 0)
    W.SetArrow(arrow, "down")
    arrow:SetVertexColor(W.GOLD[1], W.GOLD[2], W.GOLD[3])
    b.arrow = arrow
    prefix = ns.T(prefix)
    b.prefix = prefix
    function b:Refresh()
        self:SetText(prefix .. U.Color("ffffffff", ns.T(getText() or "?")))
    end
    b:SetScript("OnClick", function(self)
        if Menu.IsOpenFor(self) then Menu.CloseAll(); return end
        Menu.Open(self, build(), function(v, it) onSelect(v, it); self:Refresh() end)
    end)
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
        if tipText then tip(self, (prefix:gsub("%s*:%s*$", "")), tipText) end
    end)
    b:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
        GameTooltip:Hide()
    end)
    b:SetScript("OnHide", function(self) if Menu.IsOpenFor(self) then Menu.CloseAll() end end)
    b:Refresh()
    return b
end

-- Sélecteur à choix fixes (ancien bouton cyclique, désormais menu déroulant).
-- options = { {value, label}, ... }. Clic : menu ; molette ou clic droit :
-- valeur suivante / précédente. Fixed-choice selector (dropdown menu).
function W.Cycle(parent, w, prefix, options, get, set, tipText)
    local b
    local function labelOf(v)
        for _, o in ipairs(options) do if o[1] == v then return ns.T(o[2]) end end
        return options[1] and ns.T(options[1][2]) or "?"
    end
    local function step(dir)
        local cur, idx = get(), 1
        for i, o in ipairs(options) do if o[1] == cur then idx = i end end
        idx = (idx - 1 + dir) % #options + 1
        set(options[idx][1])
        b:Refresh()
    end
    b = W.Dropdown(parent, w, prefix, function() return labelOf(get()) end, function()
        local items, cur = {}, get()
        for _, o in ipairs(options) do items[#items + 1] = { text = ns.T(o[2]), value = o[1], checked = (o[1] == cur), color = o[3] } end
        return items
    end, function(v) set(v) end, tipText)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local open = b:GetScript("OnClick")
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" then Menu.CloseAll(); step(-1) else open(self, button) end
    end)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel", function(_, delta) Menu.CloseAll(); step(delta > 0 and -1 or 1) end)
    function b:SetOptions(opts) options = opts; self:Refresh() end
    function b:Select(v) set(v); self:Refresh() end
    b:Refresh()
    return b
end

-- -----------------------------------------------------------------------------
-- Liste à sélection multiple (0.19) / multi-select dropdown
-- options() = { {valeur, libellé, couleur}, ... } ; getSet() = {valeur=true} ou
-- nil (= tout) ; setSet(set|nil). Les cases restent ouvertes pendant le choix ;
-- « Tous » efface la sélection. Libellé : les choix, ou « N choisis » si trop long.
-- -----------------------------------------------------------------------------
function W.MultiText(set, opts, maxChars, allText)
    if not set or not next(set) then return allText or ns.T("Tous") end
    local names = {}
    for _, o in ipairs(opts) do if set[o[1]] then names[#names + 1] = ns.T(o[2]) end end
    local txt = table.concat(names, ", ")
    if #names == 0 then return allText or ns.T("Tous") end
    if #names > 1 and #txt > (maxChars or 20) then return string.format(ns.T("%d choisis"), #names) end
    return txt
end

-- Mode de sélection (0.19.4) : choix unique par défaut ; la case « Sélection
-- multiple », en tête de chaque liste, permet d'en cocher plusieurs (mémorisé).
-- Selection mode: single choice by default; the "Multiple selection" box at the
-- top of every list lets several be ticked (saved).
W.MULTI = "__MULTI"
function W.IsMulti() return ns.settings.display and ns.settings.display.multiSelect and true or false end
function W.MultiToggleItem()
    return { text = ns.T("Sélection multiple"), value = W.MULTI, checked = W.IsMulti(), keepOpen = true, color = ns.U.colors.title }
end
-- Bascule du mode, menu ouvert : les lignes déjà affichées suivent le nouveau mode.
function W.ToggleMulti()
    ns.settings.display.multiSelect = not W.IsMulti()
    local multi = W.IsMulti()
    local function apply(it)
        if it.value ~= W.MULTI and it.value ~= "ALL" and it.value ~= nil then it.keepOpen = multi end
        for _, c in ipairs(it.children or {}) do apply(c) end   -- sous-menus pas encore ouverts
    end
    for _, f in ipairs(W.Menu.levels or {}) do
        for _, b in ipairs(f.buttons or {}) do if b.item then apply(b.item) end end
    end
end

function W.MultiDropdown(parent, w, prefix, options, getSet, setSet, tipText, allText)
    local function opts() return type(options) == "function" and options() or options end
    local maxChars = math.max(6, math.floor((w - 30) / 6) - #(ns.T(prefix)))
    local b = W.Dropdown(parent, w, prefix, function() return W.MultiText(getSet(), opts(), maxChars, allText) end, function()
        local set = getSet()
        local multi = W.IsMulti()
        local items = { W.MultiToggleItem(), { text = allText or ns.T("Tous"), value = "ALL", checked = not set or not next(set) } }
        for _, o in ipairs(opts()) do
            items[#items + 1] = { text = ns.T(o[2]), value = o[1], checked = set and set[o[1]] or false, color = o[3], keepOpen = multi }
        end
        return items
    end, function(v)
        if v == W.MULTI then W.ToggleMulti(); return end
        if v == "ALL" then setSet(nil); W.Menu.CloseAll(); return end
        -- Choix unique : seule cette valeur, menu fermé
        if not W.IsMulti() then setSet({ [v] = true }); return end
        local cur = getSet()
        local set = {}
        if cur then for k, on in pairs(cur) do set[k] = on end end
        set[v] = (not set[v]) or nil
        setSet(next(set) and set or nil)
    end, tipText)
    b.multi = true
    return b
end

-- -----------------------------------------------------------------------------
-- Commutateur à segments (sens d'arbitrage, sources…) / segmented control
-- options = { {value, label, tip}, ... } ; widths facultatif.
-- -----------------------------------------------------------------------------
function W.Segmented(parent, options, get, set, w, h, font)
    local holder = CreateFrame("Frame", nil, parent)
    h = h or 22
    holder.buttons = {}
    local x = 0
    for i, o in ipairs(options) do
        local bw = (type(w) == "table" and w[i]) or w or 110
        local b = flatButton(holder, bw, h, font or "GameFontNormalSmall")
        b.label:SetJustifyH("CENTER")
        b:SetPoint("TOPLEFT", x, 0)
        x = x + bw - 1
        b:SetText(ns.T(o[2]))
        b.value = o[1]
        b.bar = b:CreateTexture(nil, "OVERLAY")
        b.bar:SetHeight(2)
        b.bar:SetPoint("BOTTOMLEFT", 1, 1)
        b.bar:SetPoint("BOTTOMRIGHT", -1, 1)
        b.bar:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
        b:SetScript("OnClick", function()
            set(o[1])
            holder:Refresh()
        end)
        if o[3] then
            b:SetScript("OnEnter", function(self) tip(self, o[2], o[3]) end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        holder.buttons[i] = b
    end
    holder:SetSize(x + 1, h)
    function holder:Refresh()
        local cur = get()
        for _, b in ipairs(self.buttons) do
            local on = (b.value == cur)
            b.bar:SetShown(on)
            if on then
                b:SetBackdropColor(W.GOLD[1] * 0.28, W.GOLD[2] * 0.28, W.GOLD[3] * 0.28, 0.95)
                b:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
                b.label:SetTextColor(1, 1, 1)
                b:LockHighlight()
            else
                b:SetBackdropColor(W.FIELD_BG[1], W.FIELD_BG[2], W.FIELD_BG[3], W.FIELD_BG[4])
                b:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
                b.label:SetTextColor(W.GOLD[1], W.GOLD[2], W.GOLD[3])
                b:UnlockHighlight()
            end
        end
    end
    function holder:Find(value)
        for _, b in ipairs(self.buttons) do if b.value == value then return b end end
    end
    holder:Refresh()
    return holder
end

-- -----------------------------------------------------------------------------
-- Champ de recherche avec texte d'aide et bouton d'effacement.
-- onChange(texte) appelé 0,3 s après la dernière frappe.
-- Search box with placeholder, clear button and debounced callback.
-- -----------------------------------------------------------------------------
function W.SearchBox(parent, w, placeholder, onChange)
    local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    e:SetSize(w or 150, 20)
    e:SetAutoFocus(false)
    e:SetMaxLetters(60)
    e:SetTextInsets(16, 16, 0, 0)
    local icon = e:CreateTexture(nil, "OVERLAY")
    icon:SetSize(12, 12)
    icon:SetPoint("LEFT", 2, -1)
    icon:SetTexture(W.ICON_SEARCH)
    icon:SetVertexColor(0.7, 0.7, 0.7)
    local hint = e:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    hint:SetPoint("LEFT", 18, 0)
    hint:SetText(placeholder or TR("Rechercher…"))
    e.hint = hint
    local clear = CreateFrame("Button", nil, e)
    clear:SetSize(14, 14)
    clear:SetPoint("RIGHT", -3, 0)
    clear:SetNormalTexture("Interface\\Buttons\\UI-StopButton")
    clear:SetHighlightTexture("Interface\\Buttons\\UI-StopButton", "ADD")
    clear:Hide()
    e.clear = clear
    local seq = 0
    local function update(now)
        local t = e:GetText() or ""
        hint:SetShown(t == "" and not e:HasFocus())
        clear:SetShown(t ~= "")
        seq = seq + 1
        local mine = seq
        if now then onChange(t) return end
        C_Timer.After(0.3, function() if mine == seq then onChange(e:GetText() or "") end end)
    end
    e.Changed = update
    e:SetScript("OnTextChanged", function(_, user) if user ~= false then update(false) end end)
    e:SetScript("OnEditFocusGained", function() hint:Hide() end)
    e:SetScript("OnEditFocusLost", function() hint:SetShown((e:GetText() or "") == "") end)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus(); update(true) end)
    clear:SetScript("OnClick", function() e:SetText(""); e:ClearFocus(); update(true) end)
    return e
end

-- -----------------------------------------------------------------------------
-- En-têtes de colonnes triables avec flèche / sortable column headers
-- cols = { {key, label, x, w, right, tip}, ... } ; onSort(key)
-- -----------------------------------------------------------------------------
function W.Header(parent, cols, y, width, onSort, onMenu)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width, 20)
    bar:SetPoint("TOPLEFT", 0, y)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.08)
    local line = bar:CreateTexture(nil, "BORDER")
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", 0, 0)
    line:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.45)
    bar.cells = {}
    for _, c in ipairs(cols) do
        local h = CreateFrame("Button", nil, bar)
        h:SetSize(c.w, 20)
        h:SetPoint("LEFT", c.x, 0)
        local fs = W.Text(h, "GameFontNormalSmall", c.label, c.right and "RIGHT" or "LEFT", c.w)
        fs:SetPoint(c.right and "RIGHT" or "LEFT", c.right and -10 or 0, 0)
        fs:SetWordWrap(false)   -- libellé sur une seule ligne (« Qté A ») (0.23)
        if c.right then fs:SetWidth(c.w - 10) end
        h.text = fs
        local arrow = h:CreateTexture(nil, "OVERLAY")
        arrow:SetSize(10, 10)
        arrow:SetVertexColor(1, 0.82, 0)
        if c.right then arrow:SetPoint("RIGHT", 2, 0) else arrow:SetPoint("LEFT", fs, "LEFT", math.min(c.w - 12, (fs:GetStringWidth() or 30) + 2), 0) end
        arrow:Hide()
        h.arrow = arrow
        -- Rang dans le tri sur plusieurs niveaux (0.19) / multi-sort rank
        local idx = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        idx:SetTextColor(1, 0.82, 0)
        idx:SetJustifyH("CENTER")
        idx:SetWidth(8)
        idx:SetWordWrap(false)
        if c.right then idx:SetPoint("RIGHT", arrow, "LEFT", 0, 0) else idx:SetPoint("LEFT", arrow, "RIGHT", 0, 0) end
        idx:Hide()
        h.idx = idx
        h.key = c.key
        h.col = c
        if c.key and onSort then
            h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            -- Glisser un en-tête sur un autre : déplace la colonne (0.22)
            h:RegisterForDrag("LeftButton")
            h:SetScript("OnDragStart", function(self)
                if not bar.onMove then return end
                bar.dragging = self
                self.text:SetTextColor(1, 1, 1)
                if SetCursor then pcall(SetCursor, "UI_MOVE_CURSOR") end
            end)
            h:SetScript("OnDragStop", function(self)
                if ResetCursor then pcall(ResetCursor) end
                if bar.dragging ~= self then return end
                local target
                for _, o in ipairs(bar.cells) do
                    if o ~= self and o:IsShown() and o:IsMouseOver() then target = o end
                end
                bar.dropDone = true
                C_Timer.After(0.1, function() bar.dropDone = nil; bar.dragging = nil end)
                bar:ColorCell(self)
                if target and bar.onMove then bar.onMove(c.key, target.key) end
            end)
            h:SetScript("OnClick", function(self, button)
                if bar.dropDone then return end
                if button == "RightButton" and bar.onHeaderMenu then bar.onHeaderMenu(self)
                elseif button == "RightButton" and onMenu then onMenu(self)
                else onSort(c.key, IsShiftKeyDown and IsShiftKeyDown() and true or false) end
            end)
            h:SetScript("OnEnter", function(self)
                fs:SetTextColor(1, 1, 1)
                local cf = bar.colFilter
                local fdesc = cf and cf.Describe(c.key)
                tip(self, c.menuLabel or c.label, (c.tip and (ns.T(c.tip) .. "\n") or "")
                    .. (fdesc and ("|cff73d8ff" .. ns.T("Filtre : ") .. fdesc .. "|r\n") or "")
                    .. ns.T("Cliquez pour trier ; Maj+clic : tri secondaire (3 niveaux au plus).")
                    .. (bar.onMove and ("\n" .. ns.T("Glisser l'en-tête sur un autre : déplacer la colonne. Glisser son bord droit : largeur.")) or "")
                    .. (bar.onHeaderMenu and ("\n" .. ns.T("Clic droit : trier, filtrer, choisir les colonnes."))
                        or (onMenu and ("\n" .. ns.T("Clic droit : choisir les colonnes et l'ordre de tri.")) or "")))
            end)
            h:SetScript("OnLeave", function(self) bar:ColorCell(self); GameTooltip:Hide() end)
        end
        -- Poignée de largeur au bord droit de l'en-tête (0.22) / width grip
        if c.key then
            local g = CreateFrame("Button", nil, h)
            g:SetSize(7, 20)
            g:SetPoint("RIGHT", h, "RIGHT", 3, 0)
            g:SetFrameLevel(h:GetFrameLevel() + 2)
            local gt = g:CreateTexture(nil, "OVERLAY")
            gt:SetWidth(2)
            gt:SetPoint("TOP", 0, -2)
            gt:SetPoint("BOTTOM", 0, 2)
            gt:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.9)
            gt:Hide()
            g.tex = gt
            g:RegisterForClicks("LeftButtonUp")
            g:SetScript("OnEnter", function(self)
                if not bar.onResize then return end
                self.tex:Show()
                tip(self, ns.T("Largeur de la colonne"), ns.T("Glisser vers la gauche ou la droite. Double-clic : largeur d'origine."))
            end)
            g:SetScript("OnLeave", function(self) if not self.drag then self.tex:Hide() end GameTooltip:Hide() end)
            g:SetScript("OnMouseDown", function(self)
                if not bar.onResize then return end
                local x = GetCursorPosition and GetCursorPosition() or 0
                self.drag = { x = x, w = c.vw or c.w, scale = (bar.GetEffectiveScale and bar:GetEffectiveScale()) or 1 }
                self:SetScript("OnUpdate", function(me)
                    local cx = GetCursorPosition and GetCursorPosition() or 0
                    local nw = math.floor(me.drag.w + (cx - me.drag.x) / me.drag.scale + 0.5)
                    if not me.last or math.abs(nw - me.last) >= 2 then
                        me.last = nw
                        bar.onResize(c.key, nw)
                    end
                end)
            end)
            g:SetScript("OnMouseUp", function(self)
                self:SetScript("OnUpdate", nil)
                self.drag, self.last = nil, nil
                if not self:IsMouseOver() then self.tex:Hide() end
            end)
            g:SetScript("OnDoubleClick", function() if bar.onResize then bar.onResize(c.key, nil) end end)
            h.grip = g
        end
        bar.cells[#bar.cells + 1] = h
    end
    -- Bande au-dessus des en-têtes : rôle et HDV d'un groupe de colonnes (0.22)
    -- (« Achat · HDV Alliance »). c.band = { label, couleur } posé par la disposition.
    bar.bands = {}
    function bar:DrawBands()
        for _, b in ipairs(self.bands) do b:Hide() end
        local vis = {}
        for _, h in ipairs(self.cells) do if not h.col.hidden and h.col.vx then vis[#vis + 1] = h.col end end
        table.sort(vis, function(a, b) return a.vx < b.vx end)
        local n, i = 0, 1
        while i <= #vis do
            local c = vis[i]
            local j = i
            if c.band then
                while vis[j + 1] and vis[j + 1].band and vis[j + 1].band[1] == c.band[1] do j = j + 1 end
                n = n + 1
                local b = self.bands[n]
                if not b then
                    b = CreateFrame("Frame", nil, self)
                    b.bg = b:CreateTexture(nil, "BACKGROUND")
                    b.bg:SetAllPoints()
                    b.line = b:CreateTexture(nil, "BORDER")
                    b.line:SetHeight(1)
                    b.line:SetPoint("BOTTOMLEFT", 0, 0)
                    b.line:SetPoint("BOTTOMRIGHT", 0, 0)
                    b.text = W.Text(b, "GameFontHighlightSmall", "", "CENTER", 100)
                    b.text:SetPoint("CENTER", 0, 0)
                    b.text:SetWordWrap(false)
                    self.bands[n] = b
                end
                local last = vis[j]
                local w = last.vx + last.vw - c.vx
                local r, g, bl = U.HexColor(c.band[2] or "e6bf66")
                b:ClearAllPoints()
                b:SetPoint("BOTTOMLEFT", self, "TOPLEFT", c.vx, 1)
                b:SetSize(math.max(10, w), 13)
                b.bg:SetColorTexture(r, g, bl, 0.16)
                b.line:SetColorTexture(r, g, bl, 0.8)
                b.text:SetWidth(math.max(10, w - 4))
                b.text:SetText(c.band[1])
                b.text:SetTextColor(r, g, bl)
                b.label = c.band[1]
                b:Show()
            end
            i = j + 1
        end
        self.bandCount = n
    end
    -- Couleur du libellé : bleu clair si la colonne est filtrée (0.20), sinon la
    -- couleur de son HDV (bloc de prix), sinon or. / header label color
    function bar:ColorCell(h)
        local c = h.col
        if self.colFilter and c.key and self.colFilter.Has(c.key) then h.text:SetTextColor(0.45, 0.85, 1)
        elseif c.color then
            local r, g, b = U.HexColor(c.color)
            h.text:SetTextColor(r, g, b)
        else h.text:SetTextColor(1, 0.82, 0) end
    end
    for _, h in ipairs(bar.cells) do bar:ColorCell(h) end
    if onMenu then
        bar:EnableMouse(true)
        bar:SetScript("OnMouseUp", function(self, button) if button == "RightButton" then onMenu(self) end end)
    end
    -- Replace les cellules selon la disposition calculée (colonnes choisies).
    function bar:Layout()
        for _, h in ipairs(self.cells) do
            local c = h.col
            if c.hidden then
                h:Hide()
            else
                h:Show()
                h:SetWidth(c.vw)
                h:ClearAllPoints()
                h:SetPoint("LEFT", c.vx, 0)
                h.text:SetWidth(c.right and (c.vw - (h.idx:IsShown() and 18 or 10)) or c.vw)
                h.text:SetShown(not c.iconOnly)   -- « Objet » en icône seule (0.23)
            end
        end
        self:DrawBands()
    end
    -- Indicateurs de tri : flèche, et rang (1, 2, 3) si plusieurs niveaux.
    -- keys = { {clé, desc}, ... } (tri sur plusieurs niveaux) ou clé, desc.
    function bar:Update(sortKey, desc)
        if self.sortReset then self.sortReset.Refresh() end
        if self.filterReset then self.filterReset.Refresh() end
        for _, h in ipairs(self.cells) do self:ColorCell(h) end
        local keys = type(sortKey) == "table" and sortKey or { { sortKey, desc } }
        for _, h in ipairs(self.cells) do
            local rank, d
            for i, e in ipairs(keys) do if h.key and e[1] == h.key then rank, d = i, e[2] end end
            if rank then
                W.SetArrow(h.arrow, d and "down" or "up")
                h.arrow:Show()
                h.idx:SetText(tostring(rank))
                h.idx:SetShown(#keys > 1)
            else
                h.arrow:Hide()
                h.idx:Hide()
            end
            if h.col.right then
                h.text:ClearAllPoints()
                local pad = h.idx:IsShown() and 18 or 10
                h.text:SetPoint("RIGHT", -pad, 0)
                h.text:SetWidth(math.max(10, (h.col.vw or h.col.w) - pad))
            end
        end
    end
    return bar
end

-- -----------------------------------------------------------------------------
-- Colonnes au choix (clic droit sur l'en-tête, bouton « Colonnes », modèles)
-- Columns chosen by the user, saved per table.
--   cols : colonnes du tableau ({key, label, x, w, right, order, flex}) ; la
--     première visible part de cols[1].x ; la colonne flex (« name ») prend la
--     place libérée. Si les colonnes visibles dépassent, elles sont resserrées.
--   opts = { width, locked = {key=true}, presets = {{id, label, keys|nil(=toutes)}},
--            default = id, iconPad = décalage du texte de la 1re colonne }
-- -----------------------------------------------------------------------------
local COL_GAP = 2
-- Thème de chaque colonne de stratégie dans la fenêtre « Colonnes » (0.21)
W.COL_SUB_ORDER = { "Objet et source", "Prix et gain", "Marché et conseils", "Vos objets", "Autres" }
W.COL_SUB = {}
for _, k in ipairs({ "name", "prof", "vendor", "zone", "side", "where", "hdv", "source" }) do W.COL_SUB[k] = "Objet et source" end
for _, k in ipairs({ "cost", "ah", "buyUnit", "sellUnit", "ref", "minUnit", "sell", "low", "next", "usual", "resale",
    "profit", "gain", "realGain", "gainUnit", "roi", "gainDay", "max", "pnj", "m1", "m2", "m3" }) do W.COL_SUB[k] = "Prix et gain" end
for _, k in ipairs({ "sales", "qty", "advice", "value", "avisRank", "spd", "conf", "reason" }) do W.COL_SUB[k] = "Marché et conseils" end
for _, k in ipairs({ "bags", "sale", "prog" }) do W.COL_SUB[k] = "Vos objets" end
W.COLSET_VERSION = 6   -- 0.22 : dispositions par défaut par rôle (achat, revente, repère)
W.FLEX_MIN = 100

function W.ColumnSet(tableKey, cols, opts)
    local cs = { key = tableKey, cols = cols, opts = opts, binds = {} }
    ns.settings.columns = ns.settings.columns or {}
    -- 0.23 : plus aucune colonne obligatoire ; toutes peuvent être masquées.
    opts.locked = nil
    -- Zone réservée à droite pour les icônes des lignes (« - », « + », loupe) :
    -- l'espace laissé par la disposition d'origine (colonnes avec x).
    -- Avant 0.16.1, les colonnes occupaient toute la largeur et passaient sous les icônes.
    local right = 0
    for _, c in ipairs(cols) do if c.x then right = math.max(right, c.x + c.w) end end
    cs.reserve = opts.reserve or (right > 0 and math.max(0, (opts.width or 600) - right)) or 46
    local function store()
        local st = ns.settings.columns[tableKey]
        if type(st) ~= "table" then
            st = { hidden = {} }
            ns.settings.columns[tableKey] = st
            cs.ApplyPreset(opts.default, true)
        end
        st.hidden = st.hidden or {}
        -- Modèles revus (0.16.1 : « Vente » ajoutée à « Standard ») : un modèle
        -- choisi tel quel est réappliqué ; un choix personnalisé est conservé.
        if st.v ~= W.COLSET_VERSION then
            st.v = W.COLSET_VERSION
            if st.preset then cs.ApplyPreset(st.preset, true) end
        end
        return st
    end
    function cs.IsShown(key)
        if opts.locked and opts.locked[key] then return true end
        return not store().hidden[key]
    end
    function cs.Set(key, on)
        if opts.locked and opts.locked[key] then return end
        store().hidden[key] = (not on) or nil
        store().preset = nil
        cs.Apply()
    end
    function cs.ApplyPreset(id, silent)
        local st = ns.settings.columns[tableKey]
        local p
        for _, pr in ipairs(opts.presets or {}) do if pr[1] == id then p = pr end end
        st.hidden = {}
        local pkeys = p and (type(p[3]) == "function" and p[3]() or p[3])
        if pkeys then
            local keep = {}
            for _, k in ipairs(pkeys) do keep[k] = true end
            for _, c in ipairs(cols) do
                if not keep[c.key] and not (opts.locked and opts.locked[c.key]) then st.hidden[c.key] = true end
            end
        else
            -- « Complet » : toutes les colonnes de la stratégie ; le bloc de prix et
            -- les colonnes d'objet (0.20) se cochent à part, sinon le tableau déborde.
            for _, c in ipairs(cols) do if c.group then st.hidden[c.key] = true end end
        end
        st.preset = id
        if not silent then cs.Apply() end
    end
    function cs.Preset() return store().preset end
    -- Largeur choisie (glisser le bord de l'en-tête) / user width (0.22)
    function cs.Width(c)
        local st = store()
        return (st.widths and st.widths[c.key]) or c.w
    end
    function cs.SetWidth(key, w)
        local st = store()
        st.widths = st.widths or {}
        st.widths[key] = w and math.floor(math.min(400, math.max(24, w))) or nil
        cs.Apply()
    end
    -- Ordre des colonnes : choisi (glisser, flèches), sinon ordre par défaut du
    -- tableau (selon le sous-onglet), sinon ordre de déclaration. (0.22)
    function cs.Ordered()
        local st = store()
        local list = st.order or (opts.defaultOrder and opts.defaultOrder()) or nil
        local rank = {}
        if list then for i, k in ipairs(list) do rank[k] = i end end
        local order = {}
        for i, c in ipairs(cols) do c._i = i; order[#order + 1] = c end
        table.sort(order, function(a, b)
            local ra, rb = rank[a.key], rank[b.key]
            if ra and rb then return ra < rb end
            if ra or rb then return ra ~= nil end
            return (a.order or a._i) < (b.order or b._i)
        end)
        return order
    end
    -- Déplace une colonne avant (vers la gauche) ou après (vers la droite) une autre
    function cs.MoveTo(key, target)
        if key == target then return end
        local order = cs.Ordered()
        local keys, from, to = {}, nil, nil
        for i, c in ipairs(order) do keys[i] = c.key; if c.key == key then from = i end; if c.key == target then to = i end end
        if not from or not to then return end
        table.remove(keys, from)
        if from < to then to = to - 1 end
        table.insert(keys, from <= to and to + 1 or to, key)
        store().order = keys
        cs.Apply()
    end
    -- Un cran à gauche (-1) ou à droite (+1) parmi les colonnes affichées
    function cs.Move(key, delta)
        local vis = {}
        for _, c in ipairs(cs.Ordered()) do if cs.IsShown(c.key) then vis[#vis + 1] = c.key end end
        for i, k in ipairs(vis) do
            if k == key and vis[i + delta] then cs.MoveTo(key, vis[i + delta]); return true end
        end
        return false
    end
    -- Disposition par défaut : modèle par défaut, ordre et largeurs d'origine
    function cs.ResetLayout()
        local st = store()
        st.order, st.widths, st.iconOnly = nil, nil, nil
        cs.ApplyPreset(opts.default)
    end
    function cs.IsCustomLayout()
        local st = store()
        return st.order ~= nil or (st.widths ~= nil and next(st.widths) ~= nil) or st.preset ~= opts.default or st.iconOnly ~= nil
    end
    -- Disposition : positions et largeurs des colonnes visibles
    function cs.Layout()
        local st = store()
        -- Zone des icônes de ligne selon celles réellement affichées (0.23 :
        -- sans la loupe, HDV fermé, l'espace revient aux colonnes).
        if opts.reserveFn then cs.reserve = opts.reserveFn() end
        local order = cs.Ordered()
        local bandMap = opts.bands and opts.bands() or {}
        for _, c in ipairs(cols) do c.band = bandMap[c.key] end
        local start = cols[1].x or 0
        local avail = (opts.width or 600) - start - cs.reserve
        local vis, sum, flex = {}, 0, nil
        local flexCut = 0
        for _, c in ipairs(order) do
            c.hidden = not cs.IsShown(c.key)
            -- « Objet » en icône seule : nom au survol de l'icône (0.23)
            c.iconOnly = (c.key == "name" and st.iconOnly) and true or nil
            c.userW = (not c.iconOnly) and st.widths and st.widths[c.key] and true or nil
            c.uw = c.iconOnly and ((opts.iconPad or 20) + 4) or cs.Width(c)
            c.extraW = nil
            if not c.hidden then
                vis[#vis + 1] = c
                sum = sum + c.uw + COL_GAP
                -- Largeur choisie à la main : la colonne ne s'étire plus (0.23)
                if c.flex and not c.userW and not c.iconOnly then flex = c end
            end
        end
        local extra = avail - sum
        local scale = 1
        if extra < 0 and flex then
            -- Trop de colonnes : on resserre d'abord la colonne « Objet » (jusqu'à 100 px)
            local give = math.min(-extra, math.max(0, flex.uw - W.FLEX_MIN))
            extra = extra + give
            flexCut = give
        end
        if extra < 0 then
            -- Trop de colonnes : les autres colonnes sont resserrées (texte tronqué,
            -- jamais de chevauchement) ; « Objet » garde au moins 100 px (0.22).
            local fixed = flex and (flex.uw - flexCut) or 0
            scale = math.max(0.5, (avail - COL_GAP * #vis - fixed) / math.max(1, sum - COL_GAP * #vis - (flex and flex.uw or 0)))
            extra = 0
        end
        -- Place restante sans colonne extensible : répartie entre les colonnes
        -- dont la largeur n'a pas été choisie à la main (plus d'espace perdu).
        if extra > 0 and not flex then
            local base = 0
            for _, c in ipairs(vis) do if not c.userW and not c.iconOnly then base = base + c.uw end end
            if base > 0 then
                for _, c in ipairs(vis) do if not c.userW and not c.iconOnly then c.extraW = math.floor(extra * c.uw / base) end end
                extra = 0
            end
        end
        local x = start
        for _, c in ipairs(vis) do
            local w = math.floor(c.uw * scale) + (c.extraW or 0)
            if c == flex then w = c.uw + extra - flexCut end
            c.vx, c.vw = x, math.max(20, w)
            x = x + c.vw + COL_GAP
        end
        return vis
    end
    -- Place les cellules d'une ligne (row.cells, même ordre que cols)
    function cs.PlaceRow(row, pad)
        pad = pad or opts.iconPad or 0
        for i, c in ipairs(cols) do
            local fs = row.cells and row.cells[i]
            if fs then
                if c.hidden or c.iconOnly then
                    fs:Hide()
                else
                    fs:Show()
                    local first = (c.vx == (cols[1].x or 0))
                    fs:ClearAllPoints()
                    fs:SetPoint("LEFT", first and (c.vx + pad) or c.vx, 0)
                    fs:SetWidth(first and math.max(10, c.vw - pad) or c.vw)
                end
            end
        end
    end
    if opts.reserveFn then
        ns.On("AH_SHOW", function() cs.Apply() end)
        ns.On("AH_CLOSED", function() cs.Apply() end)
    end
    function cs.Bind(header, list, pad, after)
        cs.binds[#cs.binds + 1] = { header = header, list = list, pad = pad, after = after }
        if header then
            header.onMove = function(a, b) cs.MoveTo(a, b) end
            header.onResize = function(key, w) cs.SetWidth(key, w) end
        end
    end
    function cs.Apply()
        cs.Layout()
        for _, b in ipairs(cs.binds) do
            if b.header then b.header:Layout() end
            if b.list then
                for _, row in ipairs(b.list.rows) do cs.PlaceRow(row, b.pad) end
                b.list:Refresh()
            end
            if b.after then b.after() end
        end
        if cs.menu and cs.menu:IsShown() then cs.menu.Sync() end
    end
    -- Fenêtre de choix des colonnes / column picker
    function cs.Menu(anchor)
        if not cs.menu then
            local m = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
            m:SetFrameStrata("DIALOG")
            m:SetBackdrop(W.BACKDROP)
            m:SetBackdropColor(0.06, 0.07, 0.10, 0.98)
            m:SetBackdropBorderColor(0.72, 0.58, 0.32, 1)
            m:EnableMouse(true)
            m:SetClampedToScreen(true)
            -- Fenêtre déplaçable (0.23) : elle reste où vous la posez
            m:SetMovable(true)
            m:RegisterForDrag("LeftButton")
            m:SetScript("OnDragStart", function(self) self:StartMoving() end)
            m:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); self.userMoved = true end)
            local title = W.Text(m, "GameFontNormal", TR("Colonnes affichées"))
            title:SetPoint("TOPLEFT", 12, -10)
            local close = CreateFrame("Button", nil, m, "UIPanelCloseButton")
            close:SetPoint("TOPRIGHT", -2, -2)
            local y = -32
            local pl = W.Text(m, "GameFontNormalSmall", TR("Modèles :"))
            pl:SetPoint("TOPLEFT", 12, y - 4)
            local px = 72
            m.presetButtons = {}
            for _, pr in ipairs(opts.presets or {}) do
                local b = W.Button(m, pr[2], 0, 20, function() cs.ApplyPreset(pr[1]) end)
                b:SetWidth(math.max(70, (b:GetTextWidth() or 60) + 20))
                b:SetPoint("TOPLEFT", px, y)
                b.id = pr[1]
                px = px + b:GetWidth() + 4
                m.presetButtons[#m.presetButtons + 1] = b
            end
            -- Disposition par défaut : colonnes, ordre et largeurs d'origine (0.22)
            local reset = W.Button(m, TR("Disposition par défaut"), 0, 20, function() cs.ResetLayout() end)
            reset:SetWidth(math.max(150, (reset:GetTextWidth() or 130) + 20))
            reset:SetPoint("TOPLEFT", px + 12, y)
            reset:SetScript("OnEnter", function(self)
                W.ShowTip(self, TR("Disposition par défaut"), TR("Remet les colonnes, leur ordre et leurs largeurs d'origine pour ce tableau."))
            end)
            reset:SetScript("OnLeave", function() GameTooltip:Hide() end)
            m.resetLayout = reset
            px = px + 12 + reset:GetWidth() + 4
            y = y - 30
            m.checks = {}
            -- 0.20 : trois parties — Stratégie (colonnes du tableau), Prix par HDV
            -- (grille PNJ / Alliance / neutre / Horde × prix, qté, ventes/j), Objet.
            -- Libellés à largeur fixe, sans retour à la ligne : jamais de chevauchement.
            local ncol, colW = 3, 220
            local function addCheck(c, label, x, yy, lw)
                local ck = W.Check(m, label, function() return cs.IsShown(c.key) end, function(v) cs.Set(c.key, v) end, c.tip)
                ck:SetPoint("TOPLEFT", x, yy)
                ck.label:SetWidth(lw)
                ck.label:SetWordWrap(false)
                if opts.locked and opts.locked[c.key] then ck:SetEnabled(false) end
                ck.key = c.key
                m.checks[#m.checks + 1] = ck
                return ck
            end
            -- Titre de groupe souligné d'un filet doré / group title with a rule
            local function heading(text, yy)
                local h = W.Text(m, "GameFontNormalSmall", U.Color(U.colors.title, text))
                h:SetPoint("TOPLEFT", 14, yy)
                m.headings = m.headings or {}
                m.headings[#m.headings + 1] = text
                local rule = m:CreateTexture(nil, "ARTWORK")
                rule:SetHeight(1)
                rule:SetPoint("TOPLEFT", m, "TOPLEFT", 14, yy - 14)
                rule:SetPoint("TOPRIGHT", m, "TOPRIGHT", -14, yy - 14)
                rule:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.25)
                return h
            end
            local strat, block, item = {}, {}, {}
            for _, c in ipairs(cols) do
                if c.group == "block" then block[#block + 1] = c
                elseif c.group == "item" then item[#item + 1] = c
                else strat[#strat + 1] = c end
            end
            -- Colonnes de la stratégie rangées par thème, chacun avec son titre
            -- (0.21) : Objet et source, Prix et gain, Marché et conseils, Vos objets.
            local groups, gi = {}, {}
            for _, c in ipairs(strat) do
                local g = c.sub or W.COL_SUB[c.key] or "Autres"
                if not gi[g] then gi[g] = { name = g, cols = {} }; groups[#groups + 1] = gi[g] end
                gi[g].cols[#gi[g].cols + 1] = c
            end
            local rank = {}
            for i, g in ipairs(W.COL_SUB_ORDER) do rank[g] = i end
            table.sort(groups, function(a, b) return (rank[a.name] or 99) < (rank[b.name] or 99) end)
            for _, g in ipairs(groups) do
                heading(TR(g.name), y)
                y = y - 18
                for i, c in ipairs(g.cols) do
                    local col, line = (i - 1) % ncol, math.floor((i - 1) / ncol)
                    addCheck(c, c.menuLabel or c.label, 12 + col * colW, y - line * 22, colW - 34)
                end
                y = y - math.ceil(#g.cols / ncol) * 22 - 2
            end
            y = y - 6
            if #block > 0 then
                heading(TR("Prix par HDV"), y)
                y = y - 18
                local rowsDef = { { TR("PNJ"), nil }, { TR("HDV Alliance"), U.colors.alliance }, { TR("HDV neutre"), U.colors.neutral }, { TR("HDV Horde"), U.colors.horde } }
                local gridLabels = { pnjBuy = TR("Achat"), pnjSell = TR("Rachat") }
                for r, rd in ipairs(rowsDef) do
                    local rl = W.Text(m, "GameFontHighlight", rd[2] and U.Color(rd[2], rd[1]) or rd[1], "LEFT", 120)
                    rl:SetPoint("TOPLEFT", 16, y - (r - 1) * 22 - 4)
                    rl:SetWordWrap(false)
                end
                for _, c in ipairs(block) do
                    local g = c.grid
                    local lbl = gridLabels[c.key] or ({ TR("Prix"), TR("Qté"), TR("Ventes/j") })[g[2]]
                    addCheck(c, lbl, 140 + (g[2] - 1) * 110, y - (g[1] - 1) * 22, 76)
                end
                y = y - 4 * 22 - 6
            end
            if #item > 0 then
                heading(TR("Caractéristiques de l'objet"), y)
                y = y - 18
                for i, c in ipairs(item) do addCheck(c, c.menuLabel or c.label, 12 + (i - 1) * colW, y, colW - 34) end
                y = y - 22 - 6
            end
            -- Ordre de tri sur trois niveaux (0.19) / three-level sort order
            m.sortDrops = {}
            if cs.sorter then
                local sl = W.Text(m, "GameFontNormal", TR("Ordre de tri"))
                sl:SetPoint("TOPLEFT", 12, y - 2)
                local clear = W.Button(m, TR("Effacer les tris"), 130, 20, function()
                    cs.sorter.Reset()
                    if cs.onSort then cs.onSort() end
                    m.Sync()
                end)
                clear:SetPoint("LEFT", sl, "RIGHT", 12, 0)
                m.sortClear = clear
                y = y - 22
                local dw = math.floor((ncol * colW - 12) / 3)
                for n = 1, ns.TK.MAX_SORT do
                    local dd = W.Dropdown(m, dw - 6, string.format(TR("%d : "), n), function() return ns.TK.SortText(cols, cs.sorter, n) end,
                        function() return ns.TK.SortItems(cols, cs.sorter, n) end,
                        function(v)
                            if v == "NONE" then cs.sorter.SetLevel(n, nil) else cs.sorter.SetLevel(n, v[1], v[2]) end
                            if cs.onSort then cs.onSort() end
                            m.Sync()
                        end, TR("Tri principal, puis secondaire et tertiaire. Aussi : clic sur un en-tête, Maj+clic pour ajouter un niveau."))
                    dd:SetPoint("TOPLEFT", 12 + (n - 1) * dw, y)
                    m.sortDrops[n] = dd
                end
                y = y - 30
            end
            -- Ordre des colonnes : choisir une colonne, puis la déplacer (0.22)
            local ol = W.Text(m, "GameFontNormal", TR("Ordre des colonnes"))
            ol:SetPoint("TOPLEFT", 12, y - 2)
            y = y - 22
            m.moveKey = nil
            local function visKeys()
                local out = {}
                for _, c in ipairs(cs.Ordered()) do if cs.IsShown(c.key) then out[#out + 1] = c end end
                return out
            end
            local moveDrop = W.Dropdown(m, 260, TR("Colonne : "), function()
                for _, c in ipairs(cols) do if c.key == m.moveKey then return ns.TK.ColLabel(c) end end
                return TR("choisir…")
            end, function()
                local items = {}
                for _, c in ipairs(visKeys()) do items[#items + 1] = { text = ns.TK.ColLabel(c), value = c.key, checked = c.key == m.moveKey } end
                return items
            end, function(v) m.moveKey = v; m.Sync() end, TR("Colonne à déplacer. Aussi : glisser son en-tête sur un autre."))
            moveDrop:SetPoint("TOPLEFT", 12, y)
            m.moveDrop = moveDrop
            local left = W.Button(m, TR("« Vers la gauche"), 140, 20, function() if m.moveKey then cs.Move(m.moveKey, -1) end end)
            left:SetPoint("LEFT", moveDrop, "RIGHT", 10, 0)
            local rightB = W.Button(m, TR("Vers la droite »"), 140, 20, function() if m.moveKey then cs.Move(m.moveKey, 1) end end)
            rightB:SetPoint("LEFT", left, "RIGHT", 6, 0)
            m.moveLeft, m.moveRight = left, rightB
            y = y - 28
            -- « Objet » : icône seule (nom au survol) pour gagner de la place (0.23)
            local hasName = false
            for _, c in ipairs(cols) do if c.key == "name" then hasName = true end end
            if hasName then
                local io = W.Check(m, TR("Colonne « Objet » : icône seule (nom au survol de l'icône)"),
                    function() return store().iconOnly and true or false end,
                    function(v) store().iconOnly = v or nil; cs.Apply() end,
                    TR("Affiche seulement l'icône de l'objet pour gagner de la place. Le nom reste dans l'infobulle de l'icône."))
                io:SetPoint("TOPLEFT", 12, y)
                io.label:SetWidth(ncol * colW - 60)
                io.label:SetWordWrap(false)
                m.iconOnly = io
                y = y - 26
            end
            y = y - 4
            m:SetSize(math.max(360, px + 12, ncol * colW + 24), -y + 30)
            local hint = W.Text(m, "GameFontDisableSmall", TR("Glisser un en-tête sur un autre : déplacer ; glisser son bord droit : largeur."), "LEFT", ncol * colW)
            hint:SetPoint("BOTTOMLEFT", 12, 10)
            hint:SetWordWrap(false)
            function m.Sync()
                for _, ck in ipairs(m.checks) do ck:SetChecked(cs.IsShown(ck.key)) end
                for _, dd in ipairs(m.sortDrops) do dd:Refresh() end
                m.moveDrop:Refresh()
                if m.iconOnly then m.iconOnly:SetChecked(store().iconOnly and true or false) end
                m.moveLeft:SetEnabled(m.moveKey ~= nil)
                m.moveRight:SetEnabled(m.moveKey ~= nil)
                m.resetLayout:SetEnabled(cs.IsCustomLayout())
                local cur = cs.Preset()
                for _, b in ipairs(m.presetButtons) do
                    -- Modèle en cours : bouton en surbrillance / current preset highlighted
                    if b.id == cur then b:LockHighlight() else b:UnlockHighlight() end
                end
            end
            m:SetScript("OnShow", function() m.Sync() end)
            m:Hide()
            cs.menu = m
        end
        local m = cs.menu
        if not m.userMoved then
            m:ClearAllPoints()
            m:SetPoint("TOPLEFT", anchor or UIParent, anchor and "BOTTOMLEFT" or "CENTER", 0, -2)
        end
        m:Show()
        m.Sync()
        return m
    end
    -- Bouton « Colonnes » / "Columns" button
    function cs.Button(parent)
        local b = W.Button(parent, "Colonnes", 80, 22, function(self) cs.Menu(self) end)
        b:SetScript("OnEnter", function(self)
            W.ShowTip(self, "Colonnes", TR("Choisir les colonnes affichées, ou un modèle (Essentiel, Revente rapide, Complet). Aussi : clic droit sur l'en-tête du tableau."))
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    return cs
end

-- Titre de section avec filet doré / section title with a gold rule
function W.Section(parent, text, width)
    local fs = W.Text(parent, "GameFontNormal", text)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("LEFT", fs, "RIGHT", 8, 0)
    line:SetWidth(math.max(10, (width or 300) - (fs:GetStringWidth() or 80) - 8))
    line:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.35)
    fs.line = line
    return fs
end

-- Fenêtre principale déplaçable avec mémorisation de position.
function W.Window(globalName, w, h, titleText, posKey)
    local f = CreateFrame("Frame", globalName, UIParent, "BackdropTemplate")
    f:SetSize(w, h)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetBackdrop(W.BACKDROP)
    f:SetBackdropColor(0.06, 0.07, 0.10, 0.97)
    f:SetBackdropBorderColor(0.72, 0.58, 0.32, 1)
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint(1)
        ns.settings.windows[posKey] = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    function f:RestorePosition()
        self:ClearAllPoints()
        local p = ns.settings.windows[posKey]
        if p and p.point then
            self:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
        else
            self:SetPoint("CENTER")
        end
    end
    f:RestorePosition()
    local title = W.Text(f, "GameFontNormalLarge", titleText)
    title:SetPoint("TOPLEFT", 16, -12)
    f.title = title
    if posKey == "main" then
        -- Fenêtre principale (bouton de la mini-carte) : grand médaillon posé sur
        -- le coin supérieur gauche, qui déborde du cadre vers le haut et la gauche.
        -- La zone de maintien à l'écran inclut le débordement.
        -- Main window: large medallion overlapping the top-left corner.
        local sz, mx, my = W.MEDALLION_SIZE, W.MEDALLION_X, W.MEDALLION_Y
        local logo = f:CreateTexture(nil, "OVERLAY", nil, 7)
        logo:SetSize(sz, sz)
        logo:SetPoint("TOPLEFT", mx, my)
        logo:SetTexture(W.MEDALLION)
        f.logo = logo
        if f.SetClampRectInsets then f:SetClampRectInsets(mx, 0, my, 0) end
        title:SetPoint("TOPLEFT", mx + sz + 8, -12)
    elseif posKey == "ahpanel" then
        -- Panneau de l'HDV (place comptée) : la gemme seule, lisible en petit.
        -- AH panel: gem only, readable at small size.
        local logo = f:CreateTexture(nil, "ARTWORK")
        logo:SetSize(28, 28)
        logo:SetPoint("TOPLEFT", 10, -4)
        logo:SetTexture(W.ICON)
        f.logo = logo
        title:SetPoint("TOPLEFT", 44, -12)
    end
    local rule = f:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 10, -34)
    rule:SetPoint("TOPRIGHT", -10, -34)
    rule:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.30)
    f.rule = rule
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    if globalName then tinsert(UISpecialFrames, globalName) end
    f:Hide()
    return f
end

-- Liste à lignes recyclées / recycled-row list
-- spec = { rows=n, rowHeight=h, create=function(row,i) end, update=function(row,data,index) end }
function W.List(parent, width, spec)
    local list = CreateFrame("Frame", nil, parent)
    list:SetSize(width, spec.rows * spec.rowHeight)
    list.rows, list.data, list.offset = {}, {}, 0
    for i = 1, spec.rows do
        local row = CreateFrame("Button", nil, list)
        row.isListRow = true
        row:SetSize(width - 14, spec.rowHeight)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * spec.rowHeight)
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0.0)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(0.9, 0.75, 0.4, 0.12)
        row.selected = row:CreateTexture(nil, "BORDER")
        row.selected:SetAllPoints()
        row.selected:SetColorTexture(0.9, 0.75, 0.4, 0.20)
        row.selected:Hide()
        spec.create(row, i)
        list.rows[i] = row
    end
    local slider = CreateFrame("Slider", nil, list, "BackdropTemplate")
    slider:SetOrientation("VERTICAL")
    slider:SetWidth(10)
    slider:SetPoint("TOPRIGHT", 0, 0)
    slider:SetPoint("BOTTOMRIGHT", 0, 0)
    slider:SetBackdrop(W.PANEL_BACKDROP)
    slider:SetBackdropColor(0, 0, 0, 0.4)
    slider:SetBackdropBorderColor(0.3, 0.26, 0.18, 0.8)
    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = slider:GetThumbTexture()
    thumb:SetVertexColor(0.72, 0.58, 0.32, 0.9)
    thumb:SetSize(10, 24)
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    slider:SetValue(0)
    list.slider = slider
    local empty = W.Text(list, "GameFontDisable", spec.empty or "", "CENTER", width - 60)
    empty:SetPoint("TOP", 0, -math.min(60, spec.rows * spec.rowHeight / 3))
    empty:SetSpacing(3)
    list.emptyText = empty
    function list:SetEmptyText(t) empty:SetText(t or "") end

    function list:Refresh()
        local maxOff = math.max(0, #self.data - spec.rows)
        if self.offset > maxOff then self.offset = maxOff end
        slider:SetMinMaxValues(0, maxOff)
        if slider:GetValue() ~= self.offset then slider:SetValue(self.offset) end
        if maxOff == 0 then slider:Hide() else slider:Show() end
        empty:SetShown(#self.data == 0)
        for i, row in ipairs(self.rows) do
            local idx = i + self.offset
            local d = self.data[idx]
            if d then
                row.data, row.index = d, idx
                spec.update(row, d, idx)
                if row.add and row.add.Refresh then row.add:Refresh() end
                row.selected:SetShown(self.selectedIndex == idx)
                row:Show()
            else
                row.data, row.index = nil, nil
                row:Hide()
            end
        end
    end
    -- keep = true : conserve la position de défilement (mise à jour en place)
    function list:SetData(data, keep)
        -- Filtres de colonne (0.20) : self.all = toutes les lignes, self.data = lignes affichées
        self.all = data or {}
        if self.rowFilter then
            local out = {}
            for _, d in ipairs(self.all) do if self.rowFilter(d) then out[#out + 1] = d end end
            self.data = out
        else
            self.data = self.all
        end
        if not keep then
            self.offset = 0
            self.selectedIndex = nil
        end
        self:Refresh()
    end
    slider:SetScript("OnValueChanged", function(_, value)
        value = math.floor(value + 0.5)
        if value ~= list.offset then list.offset = value; list:Refresh() end
    end)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(self, delta)
        local maxOff = math.max(0, #self.data - spec.rows)
        local step = IsShiftKeyDown() and spec.rows or 3
        self.offset = math.min(math.max(self.offset - delta * step, 0), maxOff)
        self:Refresh()
    end)
    return list
end

-- Zone de texte multiligne copiable / copyable multi-line text box
function W.CopyBox(parent, w, h)
    local holder = W.Panel(parent, w, h)
    local scroll = CreateFrame("ScrollFrame", nil, holder)
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -6, 6)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject("GameFontHighlightSmall")
    edit:SetWidth(w - 16)
    edit:SetHeight(h - 12)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    scroll:SetScrollChild(edit)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local cur, maxV = self:GetVerticalScroll(), self:GetVerticalScrollRange()
        self:SetVerticalScroll(math.min(math.max(cur - delta * 40, 0), maxV))
    end)
    holder.edit, holder.scroll = edit, scroll
    function holder:SetText(t)
        edit:SetText(t or "")
        edit:SetCursorPosition(0)
        scroll:SetVerticalScroll(0)
    end
    function holder:SelectAll()
        edit:SetFocus()
        edit:HighlightText()
    end
    return holder
end

-- Ligne de texte à copier (une ligne) / single-line copy field
function W.CopyLine(parent, w)
    local e = W.Edit(parent, w)
    e:SetMaxLetters(400)
    e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    e:SetScript("OnMouseUp", function(self) self:HighlightText() end)
    return e
end
