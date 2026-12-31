local ox = exports.ox_inventory
local ESX = exports['es_extended']:getSharedObject()

local function notify(src, msg, type)
    TriggerClientEvent('ox_lib:notify', src, { type = type or 'inform', description = msg })
end

local function chat(src, msg)
    TriggerClientEvent('chat:addMessage', src, { args = { '^1BALISTIQUE', msg } })
end

local function partialSerial(serial)
    if not serial or #serial < 4 then return "***" end
    local len = #serial
    local keep = math.floor(len / 3)
    if keep < 1 then keep = 1 end
    local first = serial:sub(1, keep)
    local last = serial:sub(-keep)
    local middle = string.rep("*", len - keep * 2)
    return first .. middle .. last
end

local function generateBallisticId()
    local chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    local id = 'BAL-'
    for i = 1, 4 do
        local idx = math.random(1, #chars)
        id = id .. chars:sub(idx, idx)
    end
    return id
end

local function estPolicier(src)
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return false end
    local job = xPlayer.getJob()
    if not job then return false end
    local ok = (job.name == 'police' or job.name == 'sheriff')
    return ok and job.onDuty ~= false
end

--- S'assure qu'une arme possède un ballistic_id (fallback pour armes déjà existantes)
local function ensureWeaponBallistic(src, slot)
    local inv = ox:GetInventory(src)
    if not inv or not inv.items then return nil end
    local item = inv.items[slot]
    if not item or not item.name or not string.find(item.name, '^WEAPON_') then return nil end

    local metadata = item.metadata or {}
    if not metadata.ballistic_id then
        metadata.ballistic_id = generateBallisticId()
        local ok = pcall(function()
            ox:SetMetadata(src, slot, metadata)
        end)
        if not ok then return nil end
    end
    return metadata.ballistic_id
end

-- Expose le ballistic_id d'une arme au client au moment du tir
lib.callback.register('ch_douilles:getBallisticId', function(source, slot)
    if not slot then return nil end
    return ensureWeaponBallistic(source, slot)
end)

RegisterCommand('limerarme', function(source, args, raw)
    if source == 0 then return end
    local playerId = source

    if ox:GetItemCount(playerId, 'limeuse') < 1 then
        return notify(playerId, 'Vous n\'avez pas de limeuse.', 'error')
    end

    local inv = ox:GetInventory(playerId)
    if not inv or not inv.items then
        return notify(playerId, 'Impossible de lire votre inventaire.', 'error')
    end

    local item = inv.items[1]
    if not item or not item.name or not item.metadata then
        return notify(playerId, 'Aucune arme dans le slot 1.', 'error')
    end

    if not string.find(item.name, '^WEAPON_') then
        return notify(playerId, 'L\'objet dans le slot 1 n\'est pas une arme.', 'error')
    end

    local metadata = item.metadata
    if metadata.serial == "Partiellement limé" or metadata.partialSerial then
        return notify(playerId, 'Le numéro de série est déjà partiellement limé.', 'error')
    end

    local originalSerial = metadata.serial
    if not originalSerial or originalSerial == '' then
        return notify(playerId, 'Cette arme n\'a pas de numéro de série à limer.', 'error')
    end

    metadata.originalSerial = originalSerial
    metadata.partialSerial = partialSerial(originalSerial)
    metadata.serial = "Partiellement limé"

    local ok, err = pcall(function()
        ox:SetMetadata(playerId, 1, metadata)
    end)

    if not ok then
        return notify(playerId, 'Erreur lors de la modification de l\'arme : ' .. tostring(err), 'error')
    end

    ox:RemoveItem(playerId, 'limeuse', 1)
    notify(playerId, 'Numéro de série partiellement limé.', 'success')
end, false)

RegisterCommand('analyserdouille', function(source, args)
    if source == 0 then return end
    local src = source

    if not estPolicier(src) then
        return notify(src, 'Réservé à la police en service.', 'error')
    end

    local slot = tonumber(args[1])
    if not slot then
        return notify(src, 'Usage : /analyserdouille [slot_de_la_douille]', 'error')
    end

    if ox:GetItemCount(src, 'kit_analyse') < 1 then
        return notify(src, 'Vous avez besoin d\'un kit d\'analyse balistique.', 'error')
    end

    local inv = ox:GetInventory(src)
    local item = inv and inv.items and inv.items[slot]
    if not item or item.name ~= 'douille' then
        return notify(src, 'Aucune douille dans ce slot.', 'error')
    end

    local m = item.metadata or {}
    local serial = m.serial or 'Inconnu'
    local caliber = m.caliber or 'Inconnu'
    local ballistic = m.ballistic_id or 'Non déterminée'

    ox:RemoveItem(src, 'kit_analyse', 1)

    chat(src, '=== RAPPORT D\'ANALYSE BALISTIQUE ===')
    chat(src, ('Objet : Douille'))
    chat(src, ('Numéro de série : %s'):format(serial))
    chat(src, ('Calibre : %s'):format(caliber))
    chat(src, ('Signature balistique : ^3%s'):format(ballistic))
    notify(src, 'Analyse de la douille terminée.', 'success')
end, false)

RegisterCommand('comparerdouilles', function(source, args)
    if source == 0 then return end
    local src = source

    if not estPolicier(src) then
        return notify(src, 'Réservé à la police en service.', 'error')
    end

    local slotDouille = tonumber(args[1])
    local slotArme = tonumber(args[2])

    if not slotDouille or not slotArme then
        return notify(src, 'Usage : /comparerdouilles [slot_douille] [slot_arme]', 'error')
    end

    if ox:GetItemCount(src, 'kit_analyse') < 1 then
        return notify(src, 'Vous avez besoin d\'un kit d\'analyse balistique.', 'error')
    end

    local inv = ox:GetInventory(src)
    if not inv or not inv.items then
        return notify(src, 'Inventaire introuvable.', 'error')
    end

    local douille = inv.items[slotDouille]
    local arme = inv.items[slotArme]

    if not douille or douille.name ~= 'douille' then
        return notify(src, 'Le premier slot ne contient pas une douille.', 'error')
    end

    if not arme or not arme.name or not string.find(arme.name, '^WEAPON_') then
        return notify(src, 'Le second slot ne contient pas une arme.', 'error')
    end

    local bDouille = douille.metadata and douille.metadata.ballistic_id
    if not bDouille then
        return notify(src, 'Cette douille n\'a pas de signature balistique exploitable.', 'error')
    end

    local bArme = ensureWeaponBallistic(src, slotArme)
    if not bArme then
        return notify(src, 'Impossible de lire la signature balistique de l\'arme.', 'error')
    end

    ox:RemoveItem(src, 'kit_analyse', 1)

    chat(src, '=== COMPARAISON BALISTIQUE (DOUILLE / ARME) ===')
    chat(src, ('Douille slot %d — Signature : %s'):format(slotDouille, bDouille))
    chat(src, ('Arme slot %d — Signature : %s'):format(slotArme, bArme))

    if bDouille == bArme then
        chat(src, '^2RÉSULTAT : POSITIF — La douille provient bien de cette arme.^0')
        notify(src, 'Correspondance confirmée.', 'success')
    else
        chat(src, '^1RÉSULTAT : NÉGATIF — La douille ne provient pas de cette arme.^0')
        notify(src, 'Aucune correspondance.', 'error')
    end
end, false)

RegisterNetEvent("douille:pickup", function(serial, weaponLabel, caliber, ballistic)
    local playerId = source
    local itemName = "douille"
    local itemCount = 1

    if type(serial) ~= "string" or serial == "" then serial = "Inconnu" end
    if type(caliber) ~= "string" or caliber == "" then caliber = "Inconnu" end
    if type(ballistic) ~= "string" or ballistic == "" then ballistic = "Non déterminée" end

    local metadata = {
        serial = serial,
        caliber = caliber,
        ballistic_id = ballistic,
        description = ("Calibre: %s"):format(caliber)
    }

    local canCarry = ox:CanCarryItem(playerId, itemName, itemCount)

    if canCarry then
        ox:AddItem(playerId, itemName, itemCount, metadata)
    else
        TriggerClientEvent("esx:showNotification", playerId, "Vous ne pouvez pas porter plus de ~r~douilles~s~.")
    end
end)