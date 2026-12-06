-- =============================================================================
-- Shadsun Gold Lens — UI/OptionsTab.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Paramètres (sauvegardés dans ShadsunGoldLensGlobal.settings).
--      Un raccourci est aussi ajouté dans Options > AddOns du jeu.
-- EN : Settings tab; a shortcut is registered in the game's AddOns options.
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U, W = ns.U, ns.W

ns.UI.RegisterTab("options", "Paramètres", function(page)
    local controls = {}
    local function add(c) controls[#controls + 1] = c; return c end

    -- Trois sous-onglets (0.19) : Infobulle, Calculs, Interface et recherche.
    -- Three sub-tabs; every control has a fixed place and width.
    local subs = {}
    local current = "tip"
    local function frameFor(key)
        local f = CreateFrame("Frame", nil, page)
        f:SetPoint("TOPLEFT", 0, -34)
        f:SetSize(812, 466)
        f:SetShown(key == current)
        subs[key] = f
        return f
    end
    local bar = W.Segmented(page, {
        { "tip", TR("Infobulle"), TR("Lignes ajoutées par l'add-on dans l'infobulle des objets.") },
        { "calc", TR("Calculs"), TR("Commissions, rentabilité, avis, prix isolés.") },
        { "ui", TR("Interface et recherche"), TR("Fenêtres, langue, recherche rapide d'un objet, objets ignorés.") },
    }, function() return current end, function(v)
        current = v
        for k, f in pairs(subs) do f:SetShown(k == v) end
    end, { 170, 170, 220 })
    bar:SetPoint("TOPLEFT", 0, 0)
    page.subTabs = bar
    page.subPages = subs

    local function check(parent, label, section, key, x, y, tip, onSet)
        local c = add(W.Check(parent, label, function() return ns.settings[section][key] end,
            function(v) ns.settings[section][key] = v; if onSet then onSet(v) end end, tip))
        c:SetPoint("TOPLEFT", x, y)
        c.label:SetWidth(360)
        c.label:SetWordWrap(false)
        return c
    end
    local function heading(parent, text, x, y)
        local fs = W.Text(parent, "GameFontNormal", text)
        fs:SetPoint("TOPLEFT", x, y)
        return fs
    end

    -- --- 1. Infobulle / tooltip ---------------------------------------------------
    local tip = frameFor("tip")
    heading(tip, TR("Général"), 4, -4)
    local left = {
        { TR("Activer les informations au survol"), "enabled" },
        { TR("Afficher seulement avec Maj enfoncée"), "shiftOnly" },
        { TR("Masquer en combat"), "hideInCombat" },
        { TR("Statut de fiabilité"), "showStatus" },
        { TR("Métier (recettes et composants)"), "showProfession" },
        { TR("Nombre possédé (tous vos personnages du serveur)"), "showOwned" },
        { TR("Nombre en vente à l'HDV (vos enchères en cours)"), "showAuctions" },
        { TR("Listes de courses qui contiennent l'objet"), "showLists" },
        { TR("Ligne pour les objets sans vendeur connu"), "showNoVendorLine" },
    }
    local y = -24
    for _, it in ipairs(left) do check(tip, it[1], "tooltip", it[2], 4, y); y = y - 24 end
    local fs, e = W.NumberSetting(tip, TR("Nombre maximal de lignes (3-20)"), "tooltip", "maxLines", 3, 20, 60, 260)
    fs:SetPoint("TOPLEFT", 8, y - 6)
    add(e)
    heading(tip, TR("Prix et marchands"), 410, -4)
    local right = {
        { TR("Prix d'achat auprès du PNJ"), "showBuy" },
        { TR("Prix de vente au PNJ"), "showSell" },
        { TR("Prix HDV (scans de vos HDV, sinon Auctionator)"), "showAH" },
        { TR("Une ligne par HDV scanné"), "showMarkets" },
        { TR("Inclure l'HDV de l'autre faction"), "showOtherFaction" },
        { TR("Ventes par jour et écart à la valeur habituelle"), "showSales" },
        { TR("Bénéfice et rentabilité"), "showProfit" },
        { TR("Nom et position du marchand"), "showVendor" },
        { TR("Faction et exclusivité"), "showFaction" },
        { TR("Alertes du marchand (ennemi, stock limité…)"), "showNotes" },
        { TR("Arbitrage HDV » PNJ (si rentable)"), "showReverse" },
    }
    y = -24
    for _, it in ipairs(right) do check(tip, it[1], "tooltip", it[2], 410, y); y = y - 24 end
    local tipNote = W.Text(tip, "GameFontDisableSmall", TR("Maj enfoncée : lignes de détail en plus (source, seuil de rentabilité, numéro de l'objet)."), "LEFT", 790)
    tipNote:SetPoint("TOPLEFT", 6, -330)
    tipNote:SetWordWrap(false)

    -- --- 2. Calculs / economy -------------------------------------------------------
    local calc = frameFor("calc")
    heading(calc, TR("Calculs économiques"), 4, -4)
    local market = add(W.Cycle(calc, 330, TR("Marché de revente : "),
        { { "faction", TR("HDV de faction") }, { "neutral", TR("HDV neutre") } },
        function() return ns.settings.economy.market end,
        function(v) ns.settings.economy.market = v; ns.Fire("SETTINGS_CHANGED") end))
    market:SetPoint("TOPLEFT", 4, -26)
    local nums = {
        { TR("Commission HDV de faction (%)"), "commissionFaction", 0, 50 },
        { TR("Commission HDV neutre (%)"), "commissionNeutral", 0, 50 },
        { TR("Remise de réputation appliquée (%)"), "repDiscount", 0, 30 },
        { TR("Rentabilité minimale « intéressante » (%)"), "minROI", 0, 10000 },
        { TR("Prix HDV considéré ancien après (jours)"), "staleDays", 0, 365 },
        { TR("Dépôt estimé (% du prix de vente PNJ)"), "depositPct", 0, 100 },
    }
    local yy = -60
    for _, n in ipairs(nums) do
        local l, ed = W.NumberSetting(calc, n[1], "economy", n[2], n[3], n[4], 60, 300)
        l:SetPoint("TOPLEFT", 8, yy)
        add(ed)
        yy = yy - 28
    end
    check(calc, TR("Afficher le risque de dépôt perdu (Maj)"), "economy", "depositEstimate", 4, yy)
    yy = yy - 32
    local note = W.Text(calc, "GameFontDisableSmall",
        TR("Règles Classic de référence : 5 % (faction), 15 % (neutre). Les règles exactes de Forever sont à vérifier en jeu ; ajustez ces valeurs si besoin. La remise de réputation ne s'applique qu'aux prix de référence (vos prix relevés l'incluent déjà)."),
        "LEFT", 380)
    note:SetPoint("TOPLEFT", 8, yy)
    heading(calc, TR("Avis et prix isolés"), 420, -4)
    local nums2 = {
        { TR("Quantité minimale pour un avis favorable"), "avisMinQty", 1, 1000 },
        { TR("Ventes par jour minimales (avis)"), "avisMinSales", 0, 1000 },
        { TR("Quantité conseillée : jours de ventes"), "adviceDays", 1, 60 },
        { TR("Ignorer un prix de revente sous N annonces"), "minResaleQty", 0, 100 },
    }
    yy = -30
    for _, n in ipairs(nums2) do
        local l, ed = W.NumberSetting(calc, n[1], "economy", n[2], n[3], n[4], 50, 300)
        l:SetPoint("TOPLEFT", 424, yy)
        add(ed)
        yy = yy - 28
    end
    local note2 = W.Text(calc, "GameFontDisableSmall",
        TR("Prix de revente isolé : porté par moins de N annonces, il est ignoré (PNJ » HDV : historique Auctionator à la place ; HDV » HDV : ligne masquée, sauf si le repère de l'autre faction corrige le gain). 0 = jamais."),
        "LEFT", 370)
    note2:SetPoint("TOPLEFT", 424, yy - 4)
    -- Anomalies (0.21) : annonces anormalement basses du scan de l'HDV
    heading(calc, TR("Anomalies : erreurs de mise en vente"), 420, -214)
    local nums3 = {
        { TR("Écart minimal avec l'annonce suivante (%)"), "dropNext", 5, 95 },
        { TR("Unités maximales au prix bas (0 = sans limite)"), "maxUnits", 0, 1000 },
        { TR("Écart minimal à l'habituel (%, 0 = désactivé)"), "usualGap", 0, 95 },
        { TR("Gain net minimal (po)"), "minGain", 0, 100000 },
    }
    yy = -240
    for _, n in ipairs(nums3) do
        local l, ed = W.NumberSetting(calc, n[1], "anomalies", n[2], n[3], n[4], 50, 300)
        l:SetPoint("TOPLEFT", 424, yy)
        add(ed)
        yy = yy - 28
    end
    check(calc, TR("Message dans le chat quand une anomalie est trouvée"), "anomalies", "alert", 420, yy)
    check(calc, TR("Son d'alerte"), "anomalies", "sound", 420, yy - 26)

    -- --- 3. Interface et recherche / UI and search ----------------------------------
    local ui = frameFor("ui")
    heading(ui, "Interface", 4, -4)
    local mm = add(W.Check(ui, TR("Afficher l'icône de minicarte"),
        function() return not ns.settings.minimap.hide end,
        function(v) ns.settings.minimap.hide = not v; if ns.Minimap then ns.Minimap.Apply() end end))
    mm:SetPoint("TOPLEFT", 4, -24)
    local ahAuto = add(W.Check(ui, TR("Ouvrir le panneau Gold Lens avec l'HDV"),
        function() return ns.settings.ah.autoShow end, function(v) ns.settings.ah.autoShow = v end))
    ahAuto:SetPoint("TOPLEFT", 4, -48)
    local coins = add(W.Check(ui, TR("Montants avec icônes de pièces"),
        function() return ns.settings.display.coinIcons ~= false end,
        function(v) ns.settings.display.coinIcons = v end,
        TR("Affiche les montants avec les icônes or, argent et cuivre du jeu au lieu de « po », « pa », « pc ».")))
    coins:SetPoint("TOPLEFT", 4, -72)
    local dbg = add(W.Check(ui, TR("Messages de diagnostic dans le chat"),
        function() return ns.settings.debug end, function(v) ns.settings.debug = v end))
    dbg:SetPoint("TOPLEFT", 4, -96)
    local mb = add(W.Check(ui, TR("Bordure des objets rentables chez le marchand"),
        function() return ns.settings.ah.merchantBorder end, function(v) ns.settings.ah.merchantBorder = v end,
        TR("Entoure d'une couleur, dans la fenêtre du marchand, les objets dont la revente à l'HDV dépasse la rentabilité minimale.")))
    mb:SetPoint("TOPLEFT", 4, -120)
    for _, c in ipairs({ mm, ahAuto, coins, dbg, mb }) do c.label:SetWidth(360); c.label:SetWordWrap(false) end
    local colors = {
        { "vert", "Vert", { 0.2, 1, 0.3 } }, { "or", "Or", { 1, 0.82, 0 } },
        { "bleu", "Bleu", { 0.25, 0.65, 1 } }, { "violet", "Violet", { 0.75, 0.35, 1 } },
    }
    local function colorKey()
        local c = ns.settings.ah.borderColor or colors[1][3]
        for _, o in ipairs(colors) do
            if math.abs(o[3][1] - c[1]) < 0.01 and math.abs(o[3][2] - c[2]) < 0.01 and math.abs(o[3][3] - c[3]) < 0.01 then return o[1] end
        end
        return "vert"
    end
    local opts = {}
    for _, o in ipairs(colors) do opts[#opts + 1] = { o[1], o[2] } end
    local colorBtn = add(W.Cycle(ui, 300, TR("Couleur de la bordure : "), opts, colorKey, function(v)
        for _, o in ipairs(colors) do if o[1] == v then ns.settings.ah.borderColor = { o[3][1], o[3][2], o[3][3] } end end
        ns.Fire("SETTINGS_CHANGED")
    end))
    colorBtn:SetPoint("TOPLEFT", 8, -152)
    local speedBtn = add(W.Cycle(ui, 300, TR("Vitesse d'analyse HDV : "),
        { { "slow", TR("Lente (jeu prioritaire)") }, { "normal", "Normale" }, { "fast", "Rapide" } },
        function() return ns.settings.ah.speed end,
        function(v) ns.settings.ah.speed = v end))
    speedBtn:SetPoint("TOPLEFT", 8, -182)
    -- Langue de l'interface (1.8 / 0.17) : appliquée au rechargement
    local langOpts = {}
    for _, k in ipairs(ns.LANGS) do langOpts[#langOpts + 1] = { k, ns.LANG_LABELS[k] } end
    local langBtn = add(W.Cycle(ui, 230, ns.T("Langue : "), langOpts,
        function() return ns.settings.language or "auto" end,
        function(v) ns.settings.language = v end,
        ns.T("Automatique : français si le jeu est en français, anglais sinon. Le changement s'applique au rechargement de l'interface.")))
    langBtn:SetPoint("TOPLEFT", 8, -212)
    page.languageButton = langBtn
    local applyLang = W.Button(ui, TR("Appliquer (recharger)"), 150, 22, function() ReloadUI() end)
    applyLang:SetPoint("LEFT", langBtn, "RIGHT", 8, 0)
    applyLang:SetScript("OnEnter", function(self)
        W.ShowTip(self, ns.T("Langue"), ns.T("Recharge l'interface du jeu (/reload) pour appliquer la langue choisie."))
    end)
    applyLang:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.languageApply = applyLang
    local resetUI = W.Button(ui, TR("Réinitialiser l'interface"), 190, 22, function()
        ns.DB.ResetUI()
        if ns.Minimap then ns.Minimap.Apply() end
        U.Print(TR("positions des fenêtres et de l'icône réinitialisées."))
    end)
    resetUI:SetPoint("TOPLEFT", 8, -252)
    local armed = false
    local resetAll
    resetAll = W.Button(ui, TR("Paramètres par défaut"), 190, 22, function()
        if not armed then
            armed = true
            resetAll:SetText(TR("Confirmer ?"))
            C_Timer.After(3, function() armed = false; resetAll:SetText(TR("Paramètres par défaut")) end)
            return
        end
        armed = false
        resetAll:SetText(TR("Paramètres par défaut"))
        ns.DB.ResetSettings()
        for _, c in ipairs(controls) do if c.Refresh then c:Refresh() end end
        U.Print(TR("paramètres réinitialisés."))
    end)
    resetAll:SetPoint("LEFT", resetUI, "RIGHT", 8, 0)
    local dbBtn = W.Button(ui, TR("État de la base de données"), 190, 22, function() ns.UI.Show("db") end)
    dbBtn:SetPoint("TOPLEFT", 8, -282)

    -- Recherche rapide d'un objet (0.19) / quick item search
    heading(ui, TR("Recherche rapide d'un objet"), 420, -4)
    local mods = {
        { "CTRLALT", TR("Ctrl+Alt+clic") }, { "ALTSHIFT", TR("Alt+Maj+clic") },
        { "CTRLSHIFT", TR("Ctrl+Maj+clic") }, { "OFF", TR("Désactivé") },
    }
    local modBtn = add(W.Cycle(ui, 330, TR("Clic sur un objet : "), mods,
        function() return ns.settings.search.clickMod or "CTRLALT" end,
        function(v) ns.settings.search.clickMod = v end,
        TR("Ouvre l'onglet Objet sur l'objet cliqué avec ce raccourci : sacs, banque, butin, HDV, discussion, et les add-ons qui gèrent le clic modifié.")))
    modBtn:SetPoint("TOPLEFT", 424, -26)
    page.clickModButton = modBtn
    local sNote = W.Text(ui, "GameFontDisableSmall",
        TR("Alt+clic seul reste réservé à l'ajout dans la liste active. Pour l'objet survolé, sans cliquer : Options du jeu » Raccourcis » Add-ons » « Rechercher l'objet survolé »."),
        "LEFT", 370)
    sNote:SetPoint("TOPLEFT", 426, -56)

    heading(ui, TR("Objets ignorés"), 420, -124)
    local function ignoredText()
        local n = #ns.TK.IgnoredList()
        return n == 0 and TR("aucun") or string.format(TR("%d (cliquez pour en rétablir un)"), n)
    end
    local ignBtn = add(W.Dropdown(ui, 330, TR("Ignorés : "), ignoredText, function()
        local items = {}
        for _, id in ipairs(ns.TK.IgnoredList()) do
            items[#items + 1] = { text = TR("Rétablir : ") .. ns.TK.ItemName(id), value = id }
        end
        if #items == 0 then items[1] = { text = TR("Aucun objet ignoré"), disabled = true } end
        return items
    end, function(id) ns.TK.Ignore(id, false) end,
        TR("Objets retirés de tous les tableaux par le clic droit « Ignorer cet objet ». Choisissez-en un pour le rétablir.")))
    ignBtn:SetPoint("TOPLEFT", 424, -146)
    page.ignoredButton = ignBtn
    local clearIgn = W.Button(ui, TR("Tout rétablir"), 130, 22, function()
        for _, id in ipairs(ns.TK.IgnoredList()) do ns.TK.Ignore(id, false) end
        ignBtn:Refresh()
    end)
    clearIgn:SetPoint("TOPLEFT", 424, -176)
    ns.On("IGNORED_CHANGED", function() ignBtn:Refresh() end)

    page.OnActivate = function()
        for _, c in ipairs(controls) do if c.Refresh then c:Refresh() end end
    end
end)

-- Raccourci dans Options > AddOns (API Settings du client moderne)
ns.OnLogin(function()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local canvas = CreateFrame("Frame")
    local t = W.Text(canvas, "GameFontNormalLarge", ns.title .. " " .. ns.version)
    t:SetPoint("TOPLEFT", 16, -16)
    local d = W.Text(canvas, "GameFontHighlight", TR("Les paramètres complets se trouvent dans la fenêtre de l'add-on."), "LEFT", 500)
    d:SetPoint("TOPLEFT", 16, -48)
    local b = W.Button(canvas, TR("Ouvrir les paramètres"), 200, 24, function()
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel and not InCombatLockdown() then HideUIPanel(SettingsPanel) end
        ns.UI.Show("options")
    end)
    b:SetPoint("TOPLEFT", 16, -80)
    local c = W.Text(canvas, "GameFontDisableSmall", ns.signature)
    c:SetPoint("TOPLEFT", 16, -116)
    local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, canvas, ns.title)
    if ok and category then
        pcall(Settings.RegisterAddOnCategory, category)
        ns.settingsCategory = category
    end
end)
