local markers = {}
local shotCount = 0
local maxCasings = 1
local casingsDropped = 0
local dernierTir = 0

local Calibres = {
    ['ammo-9']          = '9mm',
    ['ammo-rifle']      = '5.56x45',
    ['ammo-rifle2']     = '7.62x39',
    ['ammo-shotgun']    = '12 Gauge',
    ['ammo-sniper']     = '7.62x51',
    ['ammo-heavysniper']= '.50 BMG',
    ['ammo-45']         = '.45 ACP',
    ['ammo-50']         = '.50 AE',
    ['ammo-44']         = '.44 Magnum',
    ['ammo-38']         = '.38 LC',
    ['ammo-22']         = '.22 Long Rifle',
    ['ammo-flare']      = 'Fusée éclairante',
    ['ammo-firework']   = 'Feu d\'artifice',
    ['ammo-grenade']    = '40mm Explosif',
    ['ammo-rocket']     = 'Roquette',
    ['ammo-musket']     = '.50 Ball',
    ['ammo-laser']      = 'Charge laser',
    ['ammo-railgun']    = 'Charge railgun',
    ['ammo-emp']        = 'EMP',
    ['WEAPON_SNOWBALL'] = 'Boule de neige',
}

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
                    DrawText3D(marker.x, marker.y, marker.z + 0.1, ("Numéro de série: %s | Calibre: %s"):format(marker.serial, marker.caliber or "Inconnu"))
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

                    TriggerServerEvent("douille:pickup", marker.serial, marker.weapon, marker.caliber, marker.ballistic)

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
                local caliber = "Inconnu"
                local ballistic = nil
                local weaponLabel = (arme and arme.label) or "Arme inconnue"

                if arme and arme.metadata then
                    if arme.metadata.partialSerial then
                        serial = arme.metadata.partialSerial
                    elseif arme.metadata.serial then
                        serial = arme.metadata.serial
                    end
                    ballistic = arme.metadata.ballistic_id
                end

                if arme then
                    local ammoName = arme.ammo
                    if ammoName and Calibres[ammoName] then
                        caliber = Calibres[ammoName]
                    elseif ammoName then
                        caliber = ammoName
                    end

                    local special = arme.metadata and arme.metadata.specialAmmo
                    if special and caliber ~= "Inconnu" then
                        caliber = ("%s (%s)"):format(caliber, special)
                    end

                    -- Fallback : si l'arme n'a pas encore de ballistic_id (ancienne arme), on le demande au serveur
                    if not ballistic and arme.slot then
                        ballistic = lib.callback.await('ch_douilles:getBallisticId', false, arme.slot)
                    end
                end

                if not ballistic then
                    ballistic = "Non déterminée"
                end

                table.insert(markers, {
                    x = playerCoords.x,
                    y = playerCoords.y,
                    z = playerCoords.z,
                    weapon = weaponLabel,
                    serial = serial,
                    caliber = caliber,
                    ballistic = ballistic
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