local function notify(src, msg, type)
    TriggerClientEvent('ox_lib:notify', src, { type = type or 'inform', description = msg })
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

RegisterCommand('limerarme', function(source, args, raw)
    if source == 0 then return end
    local playerId = source

    if exports.ox_inventory:GetItemCount(playerId, 'limeuse') < 1 then
        return notify(playerId, 'Vous n\'avez pas de limeuse.', 'error')
    end

    local inv = exports.ox_inventory:GetInventory(playerId)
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

    local partial = partialSerial(originalSerial)
    metadata.originalSerial = originalSerial
    metadata.partialSerial = partial
    metadata.serial = "Partiellement limé"

    local ok, err = pcall(function()
        exports.ox_inventory:SetMetadata(playerId, 1, metadata)
    end)

    if not ok then
        return notify(playerId, 'Erreur lors de la modification de l\'arme : ' .. tostring(err), 'error')
    end

    exports.ox_inventory:RemoveItem(playerId, 'limeuse', 1)
    notify(playerId, 'Numéro de série partiellement limé.', 'success')
end, false)

RegisterNetEvent("douille:pickup", function(serial, weaponLabel, caliber)
    local playerId = source
    local itemName = "douille"
    local itemCount = 1

    if type(serial) ~= "string" or serial == "" then
        serial = "Inconnu"
    end

    if type(caliber) ~= "string" or caliber == "" then
        caliber = "Inconnu"
    end

    local metadata = {
        serial = serial,
        caliber = caliber,
        description = ("Calibre: %s"):format(caliber)
    }

    local canCarry = exports.ox_inventory:CanCarryItem(playerId, itemName, itemCount)

    if canCarry then
        exports.ox_inventory:AddItem(playerId, itemName, itemCount, metadata)
    else
        TriggerClientEvent("esx:showNotification", playerId, "Vous ne pouvez pas porter plus de ~r~douilles~s~.")
    end
end)