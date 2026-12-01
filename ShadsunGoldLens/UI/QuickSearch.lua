-- =============================================================================
-- Shadsun Gold Lens — UI/QuickSearch.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Recherche rapide d'un objet dans l'onglet Objet (0.19) :
--       - raccourci + clic (Ctrl+Alt+clic par défaut, réglable) sur un objet :
--         sacs, banque, butin, HDV, discussion, et les add-ons qui passent par
--         HandleModifiedItemClick (fonction du jeu pour les clics modifiés) ;
--       - touche du clavier (Options › Raccourcis › Add-ons) : objet de
--         l'infobulle affichée, quel que soit l'add-on qui l'affiche.
--      Alt+clic seul reste l'ajout à la liste active (Core/Lists.lua).
-- EN : Quick item lookup: modifier+click hook and a key binding for the
--      hovered item; both open the Item tab.
-- =============================================================================
local _, ns = ...
local TR = ns.T   -- traduction (Locale/enUS.lua) / translation
local U = ns.U
local QS = {}
ns.QuickSearch = QS

-- Libellés des raccourcis (Bindings.xml) / key binding labels
BINDING_HEADER_SHADSUNGOLDLENS = "Shadsun Gold Lens"

-- Modificateurs attendus pour chaque réglage / expected modifiers
QS.MODS = {
    CTRLALT = { ctrl = true, alt = true, shift = false },
    ALTSHIFT = { ctrl = false, alt = true, shift = true },
    CTRLSHIFT = { ctrl = true, alt = false, shift = true },
}

local function down(fn) return fn and fn() and true or false end

function QS.ModifierMatches()
    local set = ns.settings and ns.settings.search and ns.settings.search.clickMod or "CTRLALT"
    local m = QS.MODS[set]
    if not m then return false end
    return down(IsControlKeyDown) == m.ctrl and down(IsAltKeyDown) == m.alt and down(IsShiftKeyDown) == m.shift
end

-- Ouvre l'onglet Objet sur l'objet ; true si un objet a été reconnu.
function QS.Open(linkOrID)
    local id = type(linkOrID) == "number" and linkOrID or U.ItemID(linkOrID)
    if not id then return false end
    ns.lastItem = id
    ns.lastLink = type(linkOrID) == "string" and linkOrID or nil
    ns.UI.ShowItem(id)
    return true
end

local lastClick = { id = nil, t = -1 }
function QS.OnModifiedClick(link)
    if not QS.ModifierMatches() then return end
    local id = U.ItemID(link)
    if not id then return end
    -- Certains clics passent deux fois par la fonction du jeu : un seul traitement.
    local now = GetTime and GetTime() or 0
    if lastClick.id == id and now - lastClick.t < 0.3 then return end
    lastClick.id, lastClick.t = id, now
    QS.Open(link)
end

-- Objet de l'infobulle affichée (GameTooltip, puis ItemRefTooltip), sinon le
-- dernier objet survolé. Item of the visible tooltip, else the last hovered.
function QS.HoveredItem()
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
        if tt and tt.IsShown and tt:IsShown() and tt.GetItem then
            local ok, _, link, id = pcall(tt.GetItem, tt)
            if ok then
                local iid = (type(id) == "number" and id) or U.ItemID(link)
                if iid then return iid, link end
            end
        end
    end
    return ns.lastItem, ns.lastLink
end

-- Appelée par la touche (Bindings.xml) / called by the key binding
function ShadsunGoldLens_SearchHover()
    local id, link = QS.HoveredItem()
    if not id then U.Print(TR("aucun objet survolé : passez la souris sur un objet, puis appuyez sur la touche.")); return end
    QS.Open(link or id)
end

function ShadsunGoldLens_Toggle()
    local f = ns.UI.frame
    if f and f:IsShown() then f:Hide() else ns.UI.Show() end
end

ns.OnInit(function()
    BINDING_NAME_SHADSUNGOLDLENS_SEARCH_HOVER = TR("Rechercher l'objet survolé")
    BINDING_NAME_SHADSUNGOLDLENS_TOGGLE = TR("Ouvrir ou fermer la fenêtre")
end)

ns.OnLogin(function()
    if type(HandleModifiedItemClick) == "function" and hooksecurefunc then
        hooksecurefunc("HandleModifiedItemClick", function(link) pcall(QS.OnModifiedClick, link) end)
    end
end)
