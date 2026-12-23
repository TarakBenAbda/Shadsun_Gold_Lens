-- =============================================================================
-- Shadsun Gold Lens — Core/Flip.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Cinquième stratégie « Flip » (0.25) : sur le même HDV, acheter les N
--      unités les moins chères d'un objet qui se vend beaucoup, puis les
--      remettre en vente 1 pc sous le prix qui devient le plus bas.
--      Pour chaque objet, le carnet d'annonces (lecture complète de l'HDV) est
--      parcouru annonce par annonce : coût cumulé, nouveau prix plancher,
--      recette nette (commission de l'HDV ouvert), dépôt et plus-value.
--       - N max. : la plus grande plus-value, sans limite de budget ;
--       - budget (0.25.1) : le meilleur palier dont le coût tient dans le budget
--         (choisi à l'affichage, sans nouveau calcul).
--      0.25.1 : N rapide supprimé ; résultats enregistrés par HDV (fenêtre
--      principale, Opportunités › Flip).
--      Dépôt : rendu si l'objet se vend ; seules les remises en vente perdent
--      un dépôt (estimation ôtée de la plus-value).
--      Lecture seule : l'achat reste manuel, jamais automatique.
-- EN : "Flip" strategy: buy the cheapest N units of a fast-selling item and
--      relist them just under the new lowest price (read only).
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local FL = {}
ns.Flip = FL

-- Dépôt d'un HDV de faction, en % du prix de vente au marchand, par durée
-- (2 h / 8 h / 24 h). Minimum de 1 pa par annonce.
FL.DEPOSIT_PCT = { [2] = 5, [8] = 20, [24] = 60 }
FL.DURATIONS = { 2, 8, 24 }
FL.MIN_DEPOSIT = 100          -- 1 pa par annonce / per listing
FL.STEPS_MAX = 25             -- paliers gardés pour le détail et le budget / steps kept

local function cfg()
    local s = ns.settings and ns.settings.flip or {}
    local dur = tonumber(s.duration) or 2
    if not FL.DEPOSIT_PCT[dur] then dur = 2 end
    return {
        minSales = math.max(0, tonumber(s.minSales) or 50),
        duration = dur,
        minRoi = math.max(0, tonumber(s.minRoi) or 5),
        budget = (tonumber(s.budget) and tonumber(s.budget) > 0) and math.floor(tonumber(s.budget)) or nil,
        capMode = (s.capMode == "max" or s.capMode == "off") and s.capMode or "min",
        usualMax = math.max(0, tonumber(s.usualMax) or 50),
    }
end
FL.Config = cfg
-- Réglages qui demandent un nouveau calcul (budget et rentabilité : à l'affichage)
function FL.CfgKey(c) return table.concat({ c.minSales, c.duration, c.capMode, c.usualMax }, ":") end

-- Stockage par royaume et par HDV (partagé par le compte) / per realm and AH
local function store(create)
    local g = ns.DB and ns.DB.G
    if not g then return nil end
    g.flip = type(g.flip) == "table" and g.flip or {}
    local realm = U.Realm()
    local r = g.flip[realm]
    if not r and create then r = {}; g.flip[realm] = r end
    return r
end

-- -----------------------------------------------------------------------------
-- Calcul pur, testable hors jeu / pure computation
-- L : { { u = prix unitaire, c = quantité, b = prix total, mine = vrai }, ... }
-- o : { rate, sell (prix PNJ / u.), depPct, stack, spd, hours, cap, capKey,
--       usual, usualMax (fraction, 0 = sans plafond) }
-- Retourne nil, raison ou { low, n, max = palier, steps }.
-- Palier : { q, cost, next, resale, revenue, deposit, lost, relists, profit, roi, capped }
-- -----------------------------------------------------------------------------
function FL.Analyze(L, o)
    local M = {}
    for _, x in ipairs(L) do if not x.mine then M[#M + 1] = x end end
    L = M
    local n = #L
    if n < 2 then return nil, "few" end
    table.sort(L, function(a, b) return a.u < b.u end)
    local stack = math.max(1, o.stack or 20)
    -- Dépôt par annonce remise en vente (pile pleine), minimum 1 pa
    local perListing = math.max(FL.MIN_DEPOSIT, math.ceil(stack * (o.sell or 0) * (o.depPct or 0) / 100))
    local sold = (o.spd and o.spd > 0) and (o.spd * (o.hours or 2) / 24) or nil
    -- Plafond de revente : autres HDV, valeur habituelle (+ usualMax)
    local ceil = o.cap
    if o.usual and (o.usualMax or 0) > 0 then
        local u = o.usual * (1 + o.usualMax)
        if not ceil or u < ceil then ceil = u end
    end
    local steps, best = {}, nil
    local q, cost = 0, 0
    for i = 1, n - 1 do
        local x = L[i]
        q, cost = q + x.c, cost + x.b
        local nextU = L[i + 1].u
        -- Palier seulement quand le prix change (acheter une partie d'un palier
        -- ne fait pas monter le plancher) / only at price changes
        if nextU > x.u + 1e-9 then
            local resale = math.floor(nextU) - 1
            local capped = false
            if ceil and ceil - 1 < resale then resale, capped = math.floor(ceil) - 1, true end
            if resale > 0 then
                local gross = q * resale
                local revenue = gross - math.ceil(gross * o.rate - 1e-9)
                local listings = math.ceil(q / stack)
                local deposit = listings * perListing
                -- Remises en vente : une par durée d'enchère tant qu'il reste des unités
                local relists = sold and math.max(1, math.ceil(q / sold - 1e-9)) or nil
                -- Dépôt perdu : unités invendues à chaque fin d'enchère sauf la dernière
                local lost = 0
                if relists and relists > 1 then
                    local per = deposit / q
                    for c = 1, relists - 1 do lost = lost + math.max(0, q - c * sold) * per end
                    lost = math.ceil(lost)
                end
                local profit = revenue - cost - lost
                local st = { q = q, cost = cost, next = math.floor(nextU + 0.5), resale = resale, revenue = revenue,
                    deposit = deposit, lost = lost, relists = relists, profit = profit,
                    roi = cost > 0 and (profit / cost * 100) or nil, capped = capped or nil }
                if profit > 0 then
                    if #steps < FL.STEPS_MAX then steps[#steps + 1] = st end
                    if not best or profit > best.profit then best = st end
                end
            end
        end
    end
    if not best then return nil, "gain" end
    return { low = math.floor(L[1].u + 0.5), n = n, max = best, steps = steps }
end

-- -----------------------------------------------------------------------------
-- Calcul sur une lecture d'annonces / computation over a full read
-- items[id] = { buyouts, counts, gear, mine, owners } (Core/Arbitrage.lua)
-- -----------------------------------------------------------------------------
function FL.Compute(items, key, readAt)
    if not items or not key then return false end
    local MK = ns.Market
    local c = cfg()
    FL.lastCfg = FL.CfgKey(c)
    local rate = MK.Rate(key)
    local snap = MK.Snap(key)
    local out = {}
    for id, it in pairs(items) do
        -- Armes et armures : variantes à suffixe, peu liquides → ignorées
        if not it.gear then
            local spd, usual = MK.Stats(snap, id)
            if c.minSales <= 0 or (spd and spd >= c.minSales) then
                local ok, r = pcall(function()
                    local info = U.ItemInfo(id)
                    local L = {}
                    for i = 1, #it.buyouts do
                        L[#L + 1] = { u = it.buyouts[i] / it.counts[i], c = it.counts[i], b = it.buyouts[i],
                            mine = it.mine and it.mine[i] or nil }
                    end
                    local cap, capKey = nil, nil
                    if ns.Anomalies then cap, capKey = ns.Anomalies.Ceiling(key, id, nil, c.capMode) end
                    return FL.Analyze(L, { rate = rate, sell = info and info.sellPrice or 0,
                        depPct = FL.DEPOSIT_PCT[c.duration], stack = info and info.stack or 20, spd = spd,
                        hours = c.duration, cap = cap, capKey = capKey, usual = usual, usualMax = c.usualMax / 100 })
                end)
                if not ok then
                    if ns.Diag then ns.Diag.Error("flip", r) end
                elseif r then
                    r.id, r.spd, r.usual = id, spd, usual
                    out[#out + 1] = r
                end
            end
        end
    end
    local st = store(true)
    if st then st[key] = { time = readAt, list = out } end
    ns.Fire("FLIP_CHANGED")
    return true
end

-- Résultats d'un HDV (dernière lecture analysée) / results of a market
function FL.List(key)
    local st = store(false)
    local r = st and st[key]
    if r then return r.list or {}, r.time end
    return {}, nil
end
function FL.Has(key) local _, t = FL.List(key) return t ~= nil end

-- Palier retenu pour un budget (pc) : la meilleure plus-value dont le coût
-- tient dans le budget ; sans budget, N max. Nil si rien ne tient.
function FL.Pick(r, budget)
    if not budget or r.max.cost <= budget then return r.max end
    local best
    for _, st in ipairs(r.steps or {}) do
        if st.cost <= budget and (not best or st.profit > best.profit) then best = st end
    end
    return best
end

-- Effacer les résultats d'un HDV / clear stored results
function FL.Clear(key)
    local st = store(false)
    if st then st[key] = nil end
    ns.Fire("FLIP_CHANGED")
end

-- Nouveau calcul sur la dernière lecture (réglages changés, onglet ouvert)
function FL.Rerun()
    local A = ns.Arbitrage
    if A and A.live and A.liveKey and not A.processing then
        return FL.Compute(A.live.items, A.liveKey, A.live.time)
    end
    return false
end

ns.On("SETTINGS_CHANGED", function()
    if FL.lastCfg and FL.lastCfg ~= FL.CfgKey(cfg()) then FL.Rerun() end
end)

-- Texte d'un palier (infobulle, chat) / step text
function FL.StepText(st)
    return string.format(TR("%s u. : coût %s, revente %s / u., plus-value %s"), U.Group(st.q),
        U.Money(st.cost, true), U.Money(st.resale, true), U.Money(st.profit, true, true))
end
