-- =============================================================================
-- Shadsun Gold Lens — UI/OpportunitiesTab.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Onglet Opportunités, trois sens d'arbitrage :
--       - PNJ » HDV (liste partagée, icônes Aller et Copier) ;
--       - HDV » PNJ (liste d'arbitrage partagée) ;
--       - HDV » HDV (écarts entre les HDV scannés du serveur) ;
--       - Flip (0.25.1) et Anomalies : dernier scan de chaque HDV.
-- EN : Opportunities tab: vendor » AH, AH » vendor, AH » AH.
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local W = ns.W

ns.UI.RegisterTab("opp", "Opportunités", function(root)
    local direction = "forward"
    local pages = {}
    local top = -32

    local tabs = W.Segmented(root, {
        { "forward", TR("PNJ » HDV"), TR("Acheter chez un marchand, revendre à l'HDV.") },
        { "reverse", TR("HDV » PNJ"), TR("Acheter à l'HDV, revendre à un marchand (prix de rachat du jeu).") },
        { "cross", TR("HDV » HDV"), TR("Acheter sur un HDV, revendre sur un autre HDV du serveur, d'après vos scans.") },
        { "flip", TR("Flip"), TR("Flip du dernier scan de chaque HDV : combien d'unités acheter (les moins chères, dans votre budget) pour les remettre en vente juste sous le nouveau prix le plus bas.") },
        { "anom", TR("Anomalies"), TR("Erreurs de mise en vente du dernier scan de chaque HDV (lecture des annonces à l'HDV).") },
    }, function() return direction end, function(v)
        direction = v
        for k, p in pairs(pages) do p:SetShown(k == v) end
        root.note:SetShown(v == "forward")
        if v == "forward" and #pages.forward.Rows() == 0 then pages.forward.Compute() end
    end, { 150, 150, 150, 120, 150 }, 24, "GameFontNormal")
    tabs:SetPoint("TOPLEFT", 0, 0)
    root.tabs = tabs
    local rule = root:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", tabs, "BOTTOMLEFT", 0, 0)
    rule:SetPoint("RIGHT", root, "RIGHT", 0, 0)
    rule:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.5)

    local fwd = ns.OppUI.Build(root, "window")
    fwd:SetPoint("TOPLEFT", 0, top)
    pages.forward, root.forward = fwd, fwd
    local reverse = ns.ArbUI.Build(root, 15, { width = 812 })
    reverse:SetPoint("TOPLEFT", 0, top)
    reverse:Hide()
    pages.reverse, root.reverse = reverse, reverse
    local cross = ns.CrossUI.Build(root, "window")
    cross:SetPoint("TOPLEFT", 0, top)
    cross:Hide()
    pages.cross, root.cross = cross, cross
    local flip = ns.FlipUI.Build(root, "window", 9)
    flip:SetPoint("TOPLEFT", 0, top)
    flip:Hide()
    pages.flip, root.flip = flip, flip
    local anom = ns.AnomUI.Build(root, "window", 14)
    anom:SetPoint("TOPLEFT", 0, top)
    anom:Hide()
    pages.anom, root.anom = anom, anom
    local function badge()
        local n = 0
        for _, k in ipairs(ns.AnomUI.KEYS) do n = n + ns.Anomalies.Count(k) end
        local b = tabs:Find("anom")
        if b then b:SetText(n > 0 and string.format(TR("Anomalies (%d)"), n) or TR("Anomalies")) end
    end
    ns.On("ANOMALIES_CHANGED", badge)
    badge()

    root.note = W.Text(root, "GameFontDisableSmall",
        TR("Prix HDV : scan du marché de revente (Marchés), sinon historique Auctionator (*). Vente non garantie. Clic sur une ligne : fiche de l'objet."), "LEFT", 800)
    root.note:SetPoint("BOTTOMLEFT", 0, 0)

    root.SetDirection = function(v) local b = tabs:Find(v); if b then b:Click() end end
    root.OnActivate = function()
        if direction == "forward" and #fwd.Rows() == 0 then fwd.Compute() end
    end
end)
