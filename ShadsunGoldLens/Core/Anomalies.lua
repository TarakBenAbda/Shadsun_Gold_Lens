-- =============================================================================
-- Shadsun Gold Lens — Core/Anomalies.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Quatrième stratégie « Anomalies » : annonces anormalement basses
--      repérées dans la lecture des annonces (scan complet de l'HDV), pour
--      les racheter et les remettre en vente sur le même HDV.
--
--      Règle (0.23) : « erreur de mise en vente ». L'annonce la moins chère
--      porte peu d'unités (3 au plus, réglable) et son prix unitaire est au
--      moins 30 % (réglable) sous l'annonce suivante. Le marché étant liquide,
--      l'annonce suivante donne le vrai prix ; la valeur habituelle ne sert
--      plus de règle (simple information). Vos propres annonces (vos
--      personnages du serveur) sont ignorées.
--      Revente conseillée : 1 pc sous l'annonce suivante. Gain net = revente −
--      commission − dépôt − achat. Profondeur : nombre d'annonces à moins de
--      10 % du prix suivant (1 = « suivant isolé », prix de revente moins sûr).
--      Armes et armures : chaque variante à suffixe (« … de l'aigle ») est
--      comparée à elle-même (nom complet de l'annonce).
--      0.24 : revente plafonnée par les autres HDV (neutre : le moins cher des
--      HDV de faction, réglable ; faction : le neutre), profondeur comptée en
--      vendeurs différents, prix bas proche de l'habituel écarté (réglable).
--      Lecture seule : l'achat reste manuel, jamais automatique.
-- EN : Abnormally low listings found in the full AH scan (read only).
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local AN = {}
ns.Anomalies = AN

AN.CHUNK = 400              -- objets analysés par image / items per frame
AN.DEPTH_PCT = 0.10         -- profondeur : annonces à moins de 10 % du prix suivant
AN.ALERT_LINES = 5          -- lignes de chat détaillées à la fin de l'analyse
AN.WAIT_MAX = 20            -- secondes d'attente des informations d'objets (armes, armures)
AN.requested = {}           -- objets déjà demandés au jeu / items already requested
AN.running = false
AN.progress = nil           -- { done, total }
AN.partial = nil            -- résultats en cours d'analyse / in-progress results

local function cfg()
    local s = ns.settings and ns.settings.anomalies or {}
    return {
        dropNext = (tonumber(s.dropNext) or 30) / 100,
        maxUnits = math.floor(tonumber(s.maxUnits) or 3),
        -- Plafond des autres HDV : "min" (le moins cher), "max" (le plus cher des deux), "off"
        capMode = (s.capMode == "max" or s.capMode == "off") and s.capMode or "min",
        usualGap = (tonumber(s.usualGap) or 20) / 100,
        requireCap = s.requireCap and true or false,
        minGain = math.floor((tonumber(s.minGain) or 1) * 10000 + 0.5),
    }
end
AN.Config = cfg
function AN.CfgKey(c) return table.concat({ c.dropNext, c.maxUnits, c.minGain, c.capMode, c.usualGap, tostring(c.requireCap) }, ":") end

-- Plafond de revente d'après les autres HDV / resale ceiling from the other AHs
--  - HDV neutre : chaque acheteur compare avec l'HDV de sa faction ; « min » =
--    le moins cher des deux (strict), « max » = le plus cher des deux ;
--  - HDV de faction : ses acheteurs peuvent passer par le neutre → minimum du neutre.
-- Retourne prix, HDV du plafond, ou nil, nil, inconnu (vrai si aucun prix).
function AN.Ceiling(key, id, variant, mode)
    if mode == "off" then return nil end
    local MK = ns.Market
    local function minOn(k)
        local snap = MK.Snap(k)
        if not snap then return nil end
        if variant then return (MK.VarItem(snap, id, variant)) end
        return (MK.Item(snap, id))
    end
    if key == "N" then
        local a, h = minOn("A"), minOn("H")
        if not a and not h then return nil, nil, true end
        if a and h then
            if mode == "max" then if a >= h then return a, "A" end return h, "H" end
            if a <= h then return a, "A" end
            return h, "H"
        end
        -- Un seul côté connu : plafond prudent seulement en mode « min »
        if mode == "min" then if a then return a, "A" end return h, "H" end
        return nil, nil, true
    end
    local n = minOn("N")
    if not n then return nil, nil, true end
    return n, "N"
end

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
-- L : { { u = prix unitaire, c = quantité, b = prix total, mine = vrai }, ... }
-- o : { rate, depUnit, dropNext, maxUnits (0 = sans limite), usual, spd }
-- Retourne nil, raison ou un résultat.
-- -----------------------------------------------------------------------------
function AN.Analyze(L, o)
    -- Vos annonces ne comptent ni comme erreur ni comme prix suivant
    local M = {}
    for _, x in ipairs(L) do if not x.mine then M[#M + 1] = x end end
    L = M
    local n = #L
    if n < 2 then return nil, "few" end
    table.sort(L, function(a, b) return a.u < b.u end)
    -- Marche : L[k] au moins dropNext sous L[k + 1], avec au plus maxUnits
    -- unités sous la marche (paliers bas compris). La plus haute marche retenue.
    local maxU = o.maxUnits or 3
    local k, units = nil, 0
    for i = 1, n - 1 do
        units = units + L[i].c
        if maxU > 0 and units > maxU then break end
        if L[i].u <= L[i + 1].u * (1 - o.dropNext) + 1e-9 then k = i end
    end
    if not k then return nil, "nogap" end
    local low, nextU = L[1].u, L[k + 1].u
    -- Prix bas proche de la valeur habituelle : c'est le prix normal (0.24, réglable)
    if o.usual and (o.usualGap or 0) > 0 and low >= o.usual * (1 - o.usualGap) - 1e-9 then return nil, "normal" end
    local resale = math.floor(nextU) - 1
    -- Plafond des autres HDV (0.24) : au-dessus, les acheteurs vont ailleurs
    local capped = false
    if o.cap and o.cap - 1 < resale then resale, capped = math.floor(o.cap) - 1, true end
    if resale <= L[k].u then return nil, capped and "capped" or "resale" end
    local gain, qty, spend, deals = 0, 0, 0, 0
    for i = 1, k do
        local x = L[i]
        local gross = x.c * resale
        local net = gross - math.ceil(gross * o.rate - 1e-9) - math.ceil(x.c * (o.depUnit or 0)) - x.b
        if net > 0 then gain, qty, spend, deals = gain + net, qty + x.c, spend + x.b, deals + 1 end
    end
    if gain <= 0 then return nil, "gain" end
    -- Profondeur : vendeurs différents au prix suivant (à 10 % près) (0.24) ;
    -- annonce sans vendeur connu = un vendeur / distinct sellers at the next price
    local depth, seen = 0, {}
    for i = k + 1, n do
        if L[i].u <= nextU * (1 + AN.DEPTH_PCT) + 1e-9 then
            local who = L[i].owner
            if not who then depth = depth + 1
            elseif not seen[who] then seen[who] = true; depth = depth + 1 end
        end
    end
    local r = {
        low = math.floor(low + 0.5), next = math.floor(nextU + 0.5), usual = o.usual, resale = resale,
        gain = gain, qty = qty, spend = spend, deals = deals, lowN = k, n = n, depth = depth,
        roi = spend > 0 and (gain / spend * 100) or nil, spd = o.spd,
        pctNext = math.floor((1 - low / nextU) * 100 + 0.5),
        cap = o.cap and math.floor(o.cap + 0.5) or nil, capKey = o.capKey, capped = capped or nil,
        noCap = o.capUnknown and true or nil,
    }
    local why = { "next", "units" }
    if capped then why[#why + 1] = "capped" end
    if o.capUnknown then why[#why + 1] = "nocap" end
    if depth < 2 then why[#why + 1] = "isolated" end
    r.why = table.concat(why, ",")
    return r
end

-- Texte de la raison / reason text
function AN.Reason(r)
    local out = {}
    for code in tostring(r.why or ""):gmatch("[^,]+") do
        if code == "next" then out[#out + 1] = string.format(TR("%d %% sous l'annonce suivante"), r.pctNext or 0)
        elseif code == "units" then out[#out + 1] = string.format(TR("%d unité(s) au prix bas"), r.qty or 0)
        elseif code == "isolated" then out[#out + 1] = TR("un seul vendeur au prix suivant : prix de revente moins sûr")
        elseif code == "capped" then
            out[#out + 1] = string.format(TR("revente plafonnée : %s à %s"), r.capKey and ns.Market.Label(r.capKey) or "?", U.Money(r.cap or 0, true))
        elseif code == "nocap" then out[#out + 1] = TR("prix des autres HDV inconnus")
        -- Codes des versions 0.21-0.22 (résultats enregistrés) / older codes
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
-- Nom de l'objet de base deviné sans les informations du jeu (dernier recours) :
-- le nom le plus court dont les autres noms commencent tous par lui.
local function guessBase(groups)
    local best
    for name in pairs(groups) do if name ~= "" and (not best or #name < #best) then best = name end end
    if not best then return nil end
    for name in pairs(groups) do
        if name ~= "" and name:sub(1, #best) ~= best then return nil end
    end
    return best
end
AN.GuessBase = guessBase
-- Nom de base d'une variante sans informations : inconnu (nil) / unknown
function AN.BaseOf(variant) return nil end

-- Retourne false si l'objet doit attendre ses informations (armes et armures :
-- sans son nom, impossible de distinguer l'objet de base des variantes) (0.24.1).
local function evalItem(id, it, key, rate, c, snap, out, force)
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
        L[#L + 1] = { u = it.buyouts[i] / it.counts[i], c = it.counts[i], b = it.buyouts[i], mine = it.mine and it.mine[i] or nil,
            owner = it.owners and it.owners[i] or nil }
    end
    -- Nom de base : informations du jeu, sinon déduit des noms des annonces
    -- (objet de base + variantes « … de l'aigle ») ; sinon attente (0.24.2 :
    -- seulement ces cas rares, demande au jeu une seule fois).
    local nGroups = 0
    for _ in pairs(groups) do nGroups = nGroups + 1 end
    local baseName = info and info.name or (nGroups <= 1 and next(groups)) or guessBase(groups)
    if it.gear and not baseName and not force then
        if not AN.requested[id] then AN.requested[id] = true; U.RequestItem(id) end
        return false
    end
    for name, L in pairs(groups) do
        -- Variante à suffixe : indicateurs de l'objet de base non applicables.
        -- Nom de base inconnu (informations jamais reçues) : traité comme l'objet de base.
        local variant = (name ~= "" and baseName and name ~= baseName) and name or nil
        local cap, capKey, capUnknown = AN.Ceiling(key, id, variant, c.capMode)
        -- Variante sans prix sur les autres HDV : gardée par défaut (peut-être
        -- absente ailleurs : une occasion), écartée si l'option est cochée.
        if capUnknown and c.requireCap then L = {} end
        local r = AN.Analyze(L, { rate = rate, depUnit = depUnit, dropNext = c.dropNext, maxUnits = c.maxUnits,
            usual = (not variant) and usual or nil, spd = (not variant) and spd or nil,
            usualGap = c.usualGap, cap = cap, capKey = capKey, capUnknown = capUnknown })
        if r and r.gain >= c.minGain then
            r.id, r.key, r.variant = id, key, variant
            out[#out + 1] = r
        end
    end
    return true
end

-- Lance l'analyse (appelée à la fin de la lecture des annonces).
function AN.Start(items, key, readAt, total, silent)
    if not items or not key then return false end
    local ids = {}
    for id in pairs(items) do ids[#ids + 1] = id end
    table.sort(ids)
    local c = cfg()
    AN.lastCfg = AN.CfgKey(c)
    local rate = ns.Market.Rate(key)
    local snap = ns.Market.Snap(key)
    local out = {}
    AN.running, AN.cancel = true, false
    AN.progress = { done = 0, total = #ids }
    AN.partial = { key = key, time = readAt, list = out }
    local i = 0
    local waiting, nWait, polls = {}, 0, 0
    local function run(id, force)
        local ok, res = pcall(evalItem, id, items[id], key, rate, c, snap, out, force)
        if not ok then
            if ns.Diag then ns.Diag.Error("anomalies", res) end
            return true
        end
        return res
    end
    local function finish()
        local r = store(true)
        r[key] = { time = readAt, total = total, list = out }
        AN.running, AN.progress, AN.partial, AN.waiting = false, nil, nil, nil
        if not silent then AN.Alert(key, out) end
        ns.Fire("ANOMALIES_CHANGED")
    end
    -- Armes et armures dont les informations arrivent après la lecture : nouvel
    -- essai toutes les 0,5 s ; au bout de AN.WAIT_MAX s, nom de base deviné.
    local function poll()
        if AN.cancel then
            AN.running, AN.progress, AN.partial, AN.waiting = false, nil, nil, nil
            ns.Fire("ANOMALIES_CHANGED")
            return
        end
        polls = polls + 1
        local force = polls * 0.5 >= AN.WAIT_MAX
        for id in pairs(waiting) do
            if run(id, force) then waiting[id] = nil; nWait = nWait - 1 end
        end
        AN.waiting = nWait
        if nWait <= 0 then finish() return end
        ns.Fire("ANOMALIES_PROGRESS")
        C_Timer.After(0.5, poll)
    end
    local function step()
        if AN.cancel then
            AN.running, AN.progress, AN.partial, AN.waiting = false, nil, nil, nil
            ns.Fire("ANOMALIES_CHANGED")
            return
        end
        local last = math.min(i + AN.CHUNK, #ids)
        for j = i + 1, last do
            if not run(ids[j], false) then waiting[ids[j]] = true; nWait = nWait + 1 end
        end
        i = last
        AN.progress.done = i
        if i < #ids then
            -- Avancement seulement (ligne d'état) : le tableau ne change qu'à la fin.
            ns.Fire("ANOMALIES_PROGRESS")
            C_Timer.After(0, step)
        elseif nWait > 0 then
            AN.waiting = nWait
            ns.Fire("ANOMALIES_PROGRESS")
            C_Timer.After(0.5, poll)
        else
            finish()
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
    return math.floor(AN.progress.done / math.max(1, AN.progress.total) * 100), #AN.partial.list, AN.waiting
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
    local sorted = {}
    for _, r in ipairs(list) do sorted[#sorted + 1] = r end
    table.sort(sorted, function(a, b) return a.gain > b.gain end)
    U.Print(string.format(TR("Erreurs de mise en vente : %d sur %s, gain net jusqu'à %s. Onglet « Anomalies » du panneau."),
        #list, ns.Market.Label(key), U.Money(sorted[1].gain, true)))
    -- Détail des meilleures : lien de l'objet, quantité, prix, gain / best ones
    for i = 1, math.min(AN.ALERT_LINES, #sorted) do
        local r = sorted[i]
        local info = U.ItemInfo(r.id)
        local link = r.variant or (info and info.link) or (info and info.name) or (TR("objet n° ") .. r.id)
        U.Print(string.format(TR("  %s : %d u. à %s (suivante %s), gain %s"), link, r.qty or 0,
            U.Money(r.low, true), U.Money(r.next, true), U.Money(r.gain, true)))
    end
    if s.sound ~= false and PlaySound then
        pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
    end
    AN.lastAlert = { key = key, n = #list, best = sorted[1].gain }
end

-- Seuils changés dans les Paramètres : nouvelle analyse de la dernière lecture
ns.On("SETTINGS_CHANGED", function()
    local c = cfg()
    if AN.lastCfg and AN.lastCfg ~= AN.CfgKey(c) then AN.Rerun() end
end)

-- Relance l'analyse sur la dernière lecture (seuils changés, HDV ouvert) (0.23)
function AN.Rerun()
    local A = ns.Arbitrage
    if A and A.live and A.liveKey and not A.processing and not AN.running then
        return AN.Start(A.live.items, A.liveKey, A.live.time, A.live.total, true)
    end
    return false
end

-- Effacer les résultats d'un HDV / clear stored results
function AN.Clear(key)
    local r = store(false)
    if r then r[key] = nil end
    ns.Fire("ANOMALIES_CHANGED")
end
