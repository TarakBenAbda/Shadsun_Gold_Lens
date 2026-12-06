-- =============================================================================
-- Shadsun Gold Lens — Core/Anomalies.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Quatrième stratégie « Anomalies » : annonces anormalement basses
--      repérées dans la lecture des annonces (scan complet de l'HDV), pour
--      les racheter et les remettre en vente sur le même HDV.
--
--      Règles (seuils dans Paramètres › Calculs) :
--       - le prix unitaire le plus bas est au moins 50 % sous l'annonce
--         suivante (première « marche » des prix triés) ;
--       - et, si la valeur habituelle (14 jours, application) est connue,
--         au moins 40 % sous cette valeur.
--      Toutes les annonces sous la marche (paliers) sont comptées. Revente
--      conseillée : juste sous l'annonce suivante, plafonnée à 110 % de la
--      valeur habituelle. Gain net = revente − commission − dépôt − achat.
--      Armes et armures : chaque variante à suffixe (« … de l'aigle ») est
--      comparée à elle-même (nom complet de l'annonce).
--      Lecture seule : l'achat reste manuel, jamais automatique.
-- EN : Abnormally low listings found in the full AH scan (read only).
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local AN = {}
ns.Anomalies = AN

AN.CHUNK = 400              -- objets analysés par image / items per frame
AN.RESALE_CAP = 1.10        -- revente plafonnée à 110 % de la valeur habituelle
AN.running = false
AN.progress = nil           -- { done, total }
AN.partial = nil            -- résultats en cours d'analyse / in-progress results

local function cfg()
    local s = ns.settings and ns.settings.anomalies or {}
    return {
        dropNext = (tonumber(s.dropNext) or 50) / 100,
        dropUsual = (tonumber(s.dropUsual) or 40) / 100,
        minGain = math.floor((tonumber(s.minGain) or 1) * 10000 + 0.5),
    }
end
AN.Config = cfg

-- Stockage par royaume et par HDV (partagé par le compte) / per realm and AH
local function store(create)
    local g = ns.DB and ns.DB.G
    if not g then return nil end
    g.anomalies = type(g.anomalies) == "table" and g.anomalies or {}
    local realm = U.Realm()
    local r = g.anomalies[realm]
    if not r and create then r = {}; g.anomalies[realm] = r end
    return r
end

-- Dernier scan d'un HDV : { time, total, list } / last scan of an AH
function AN.Last(key)
    local r = store(false)
    return r and r[key] or nil
end

-- -----------------------------------------------------------------------------
-- Calcul pur, testable hors jeu / pure computation
-- L : { { u = prix unitaire, c = quantité, b = prix total }, ... }
-- o : { usual, rate, depUnit, dropNext, dropUsual, spd }
-- Retourne nil, raison ou un résultat.
-- -----------------------------------------------------------------------------
function AN.Analyze(L, o)
    local n = #L
    if n < 2 then return nil, "few" end
    table.sort(L, function(a, b) return a.u < b.u end)
    -- Marche : L[k] au moins dropNext sous L[k + 1], avec au moins
    -- autant d'annonces normales que d'annonces basses (sinon c'est le marché).
    local k
    local maxLow = math.floor(n / 2)
    -- La marche la plus haute retenue : paliers bas (10 pc, 20 pc) puis prix normal.
    for i = 1, math.min(n - 1, math.max(1, maxLow)) do
        if L[i].u <= L[i + 1].u * (1 - o.dropNext) + 1e-9 then k = i end
    end
    if not k then return nil, "nogap" end
    local low, nextU, usual = L[1].u, L[k + 1].u, o.usual
    if usual and L[k].u > usual * (1 - o.dropUsual) + 1e-9 then return nil, "usual" end
    -- Revente conseillée : 1 pc sous l'annonce suivante, plafonnée près de l'habituel
    local resale = math.floor(nextU) - 1
    if usual then resale = math.min(resale, math.floor(usual * AN.RESALE_CAP)) end
    if resale <= L[k].u then return nil, "resale" end
    local gain, qty, spend, deals = 0, 0, 0, 0
    for i = 1, k do
        local x = L[i]
        local gross = x.c * resale
        local net = gross - math.ceil(gross * o.rate - 1e-9) - math.ceil(x.c * (o.depUnit or 0)) - x.b
        if net > 0 then gain, qty, spend, deals = gain + net, qty + x.c, spend + x.b, deals + 1 end
    end
    if gain <= 0 then return nil, "gain" end
    local r = {
        low = math.floor(low + 0.5), next = math.floor(nextU + 0.5), usual = usual, resale = resale,
        gain = gain, qty = qty, spend = spend, deals = deals, lowN = k, n = n,
        roi = spend > 0 and (gain / spend * 100) or nil, spd = o.spd,
        pctNext = math.floor((1 - low / nextU) * 100 + 0.5),
        pctUsual = usual and math.floor((1 - low / usual) * 100 + 0.5) or nil,
    }
    -- Confiance / confidence
    local normalN = n - k
    if usual then
        local coherent = nextU >= usual * 0.6 and nextU <= usual * 1.6
        if coherent and normalN >= 2 and (o.spd or 0) >= 0.5 then r.conf = 3
        else r.conf = 2 end
    else
        r.conf = (normalN >= 3 and low <= nextU * 0.35) and 2 or 1
    end
    -- Raison : codes traduits à l'affichage (changement de langue possible)
    local why = { "next" }
    why[#why + 1] = r.pctUsual and "usual" or "nousual"
    if usual and not (nextU >= usual * 0.6 and nextU <= usual * 1.6) then why[#why + 1] = "far" end
    if normalN < 2 then why[#why + 1] = "few" end
    if not o.spd or o.spd < 0.5 then why[#why + 1] = "slow" end
    r.why = table.concat(why, ",")
    return r
end

AN.CONF = { [3] = "Haute", [2] = "Moyenne", [1] = "Basse" }

-- Texte de la raison / reason text
function AN.Reason(r)
    local out = {}
    for code in tostring(r.why or ""):gmatch("[^,]+") do
        if code == "next" then out[#out + 1] = string.format(TR("%d %% sous l'annonce suivante"), r.pctNext or 0)
        elseif code == "usual" then out[#out + 1] = string.format(TR("%d %% sous l'habituel"), r.pctUsual or 0)
        elseif code == "nousual" then out[#out + 1] = TR("habituel inconnu")
        elseif code == "far" then out[#out + 1] = TR("annonce suivante éloignée de l'habituel")
        elseif code == "few" then out[#out + 1] = TR("peu d'annonces")
        elseif code == "slow" then out[#out + 1] = TR("ventes lentes ou inconnues") end
    end
    return table.concat(out, " · ")
end

-- -----------------------------------------------------------------------------
-- Analyse d'une lecture d'annonces, en tranches / chunked analysis of a read
-- items[id] = { buyouts, counts, gear, names } (Core/Arbitrage.lua)
-- -----------------------------------------------------------------------------
local function evalItem(id, it, key, rate, c, snap, out)
    local MK = ns.Market
    local spd, usual = MK.Stats(snap, id)
    local info = U.ItemInfo(id)
    local sell = info and info.sellPrice or 0
    local depUnit = sell * (ns.DB.Num("economy", "depositPct") or 15) / 100
    local groups = {}
    for i = 1, #it.buyouts do
        local g = it.gear and it.names and it.names[i] or ""
        local L = groups[g]
        if not L then L = {}; groups[g] = L end
        L[#L + 1] = { u = it.buyouts[i] / it.counts[i], c = it.counts[i], b = it.buyouts[i] }
    end
    for name, L in pairs(groups) do
        -- Variante à suffixe : valeur habituelle inconnue (celle de l'objet de base)
        local variant = (name ~= "" and info and name ~= info.name) and name or nil
        if name ~= "" and not info then variant = name end
        local r = AN.Analyze(L, { usual = (not variant) and usual or nil, rate = rate, depUnit = depUnit,
            dropNext = c.dropNext, dropUsual = c.dropUsual, spd = (not variant) and spd or nil })
        if r and r.gain >= c.minGain then
            r.id, r.key, r.variant = id, key, variant
            out[#out + 1] = r
        end
    end
end

-- Lance l'analyse (appelée à la fin de la lecture des annonces).
function AN.Start(items, key, readAt, total)
    if not items or not key then return false end
    local ids = {}
    for id in pairs(items) do ids[#ids + 1] = id end
    table.sort(ids)
    local c = cfg()
    local rate = ns.Market.Rate(key)
    local snap = ns.Market.Snap(key)
    local out = {}
    AN.running, AN.cancel = true, false
    AN.progress = { done = 0, total = #ids }
    AN.partial = { key = key, time = readAt, list = out }
    local i = 0
    local function step()
        if AN.cancel then
            AN.running, AN.progress, AN.partial = false, nil, nil
            ns.Fire("ANOMALIES_CHANGED")
            return
        end
        local last = math.min(i + AN.CHUNK, #ids)
        for j = i + 1, last do
            local ok, err = pcall(evalItem, ids[j], items[ids[j]], key, rate, c, snap, out)
            if not ok and ns.Diag then ns.Diag.Error("anomalies", err) end
        end
        i = last
        AN.progress.done = i
        if i < #ids then
            -- Avancement seulement (ligne d'état) : le tableau ne change qu'à la fin.
            ns.Fire("ANOMALIES_PROGRESS")
            C_Timer.After(0, step)
        else
            local r = store(true)
            r[key] = { time = readAt, total = total, list = out }
            AN.running, AN.progress, AN.partial = false, nil, nil
            AN.Alert(key, out)
            ns.Fire("ANOMALIES_CHANGED")
        end
    end
    ns.Fire("ANOMALIES_PROGRESS")
    step()
    return true
end

function AN.Stop() if AN.running then AN.cancel = true end end

-- Résultats d'un HDV : dernier scan analysé en entier (0.22 : jamais une
-- analyse en cours, pour que le tableau ne bouge pas pendant l'analyse).
-- Retourne liste, heure du scan, analyse en cours sur cet HDV (true/false).
function AN.List(key)
    local running = AN.partial and AN.partial.key == key or false
    local last = AN.Last(key)
    if last then return last.list or {}, last.time, running end
    return {}, nil, running
end
-- Avancement de l'analyse d'un HDV : pourcentage, anomalies trouvées / progress
function AN.Progress(key)
    if not (AN.partial and AN.partial.key == key and AN.progress) then return nil end
    return math.floor(AN.progress.done / math.max(1, AN.progress.total) * 100), #AN.partial.list
end

-- Nombre d'anomalies d'un HDV (badge de l'onglet) / count for the tab badge
function AN.Count(key)
    local l = AN.List(key)
    return #l
end

-- Ligne de chat et son quand une anomalie dépasse le gain minimal.
function AN.Alert(key, list)
    local s = ns.settings and ns.settings.anomalies or {}
    if #list == 0 or s.alert == false then return end
    local best = 0
    for _, r in ipairs(list) do if r.gain > best then best = r.gain end end
    U.Print(string.format(TR("Anomalies : %d annonce(s) anormalement basse(s) sur %s, gain net jusqu'à %s. Onglet « Anomalies » du panneau."),
        #list, ns.Market.Label(key), U.Money(best, true)))
    if s.sound ~= false and PlaySound then
        pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
    end
    AN.lastAlert = { key = key, n = #list, best = best }
end

-- Effacer les résultats d'un HDV / clear stored results
function AN.Clear(key)
    local r = store(false)
    if r then r[key] = nil end
    ns.Fire("ANOMALIES_CHANGED")
end
