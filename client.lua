local markers = {}
local shotCount = 0
local maxCasings = 1
local casingsDropped = 0
local dernierTir = 0

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        local playerPed = PlayerPedId()
        local playerWeapon = GetSelectedPedWeapon(playerPed)
        local playerCoords = GetEntityCoords(playerPed)

        if playerWeapon == GetHashKey("WEAPON_FLASHLIGHT") and IsPlayerFreeAiming(PlayerId()) then
            for _, marker in ipairs(markers) do
                local distance = #(vector3(marker.x, marker.y, marker.z) - playerCoords)

                if distance <= 3.0 then
                    DrawMarker(23, marker.x, marker.y, marker.z + 0.1 - 1.0, 0, 0, 0, 0, 0, 0, 1.0, 1.0, 1.0, 0, 0, 255, 100, false, true, 2, nil, nil, false)
                    DrawText3D(marker.x, marker.y, marker.z + 0.1, "Numéro de série: " .. marker.serial)
                end
            end
        end

        for i = #markers, 1, -1 do
            local marker = markers[i]
            local distance = #(vector3(marker.x, marker.y, marker.z) - playerCoords)

            if distance <= 1.0 then
                if IsControlJustPressed(1, 38) then
                    TaskStartScenarioInPlace(playerPed, "CODE_HUMAN_MEDIC_TEND_TO_DEAD", 0, true)
                    Citizen.Wait(150)
                    ClearPedTasks(playerPed)

                    TriggerServerEvent("douille:pickup", marker.serial, marker.weapon)

                    table.remove(markers, i)
                    break
                end
            end
        end
    end
end)

-- DROP D'UNE DOUILLE TOUS LES 12 TIRS
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        local playerPed = PlayerPedId()
        local now = GetGameTimer()

        if IsPedArmed(playerPed, 4) and IsPedShooting(playerPed) and now - dernierTir >= 80 then
            dernierTir = now
            shotCount = shotCount + 1

            if casingsDropped < maxCasings and math.random(1, 12) <= (12 - shotCount + casingsDropped) then
                local playerCoords = GetEntityCoords(playerPed)
                local arme = exports.ox_inventory:getCurrentWeapon()

                local serial = "Inconnu"
                if arme and arme.metadata then
                    if arme.metadata.partialSerial then
                        serial = arme.metadata.partialSerial
                    elseif arme.metadata.serial then
                        serial = arme.metadata.serial
                    end
                end

                local weaponLabel = (arme and arme.label) or "Arme inconnue"

                table.insert(markers, {
                    x = playerCoords.x,
                    y = playerCoords.y,
                    z = playerCoords.z,
                    weapon = weaponLabel,
                    serial = serial
                })
                casingsDropped = casingsDropped + 1
            end

            if shotCount >= 12 then
                shotCount = 0
                casingsDropped = 0
            end
        end
    end
end)

function DrawText3D(x, y, z, text)
    local onScreen, _x, _y = World3dToScreen2d(x, y, z)
    local px, py, pz = table.unpack(GetGameplayCamCoords())
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry("STRING")
    SetTextCentre(1)
    AddTextComponentString(text)
    DrawText(_x, _y)
    local factor = (string.len(text)) / 370
    DrawRect(_x, _y + 0.0125, 0.015 + factor, 0.03, 41, 11, 41, 100)
end