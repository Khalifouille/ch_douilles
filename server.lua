RegisterNetEvent("douille:pickup", function(serial)
    local playerId = source
    local itemName = "douille"
    local itemCount = 1

    -- Préparation des métadonnées de la douille
    local metadata = {}
    if type(serial) == "string" and #serial > 0 then
        serial = serial:sub(1, 32) -- sécurité
        metadata.serial = serial
    end

    local canCarry = exports.ox_inventory:CanCarryItem(playerId, itemName, itemCount, metadata)

    if canCarry then
        local success, response = exports.ox_inventory:AddItem(playerId, itemName, itemCount, metadata)
        if not success then
            TriggerClientEvent("ox_lib:notify", playerId, {
                type = "error",
                description = "Impossible de récupérer la douille : " .. tostring(response or "inventaire plein")
            })
        end
    else
        TriggerClientEvent("ox_lib:notify", playerId, {
            type = "error",
            description = "Vous ne pouvez pas porter plus de douilles."
        })
    end
end)