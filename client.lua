local markers = {}
local shotCount = 0
local maxCasings = 1
local casingsDropped = 0
local lastShotTime = 0

-- Génération d'un serial de secours si l'arme n'en possède pas (arme non enregistrée)
local function GenerateText(num)
    local str
    repeat
        str = {}
        for i = 1, num do
            str[i] = string.char(math.random(65, 90))
        end
        str = table.concat(str)
    until str ~= 'POL' and str ~= 'EMS'
    return str
end

local function GenerateSerial(text)
    if text and text:len() > 3 then
        return text
    end
    return ('%s%s%s'):format(math.random(100000, 999999), text == nil and GenerateText(3) or text, math.random(100000, 999999))
end

-- Récupère le vrai numéro de série de l'arme équipée via ox_inventory
local function GetWeaponSerial()
    local weapon = exports.ox_inventory:getCurrentWeapon()
    if weapon and weapon.metadata and weapon.metadata.serial then
        return weapon.metadata.serial
    end
    return GenerateSerial(nil) -- fallback si arme sans serial
end

-- Récupère le label/nom de l'arme via ox_inventory
local function GetWeaponLabel()
    local weapon = exports.ox_inventory:getCurrentWeapon()
    if weapon and weapon.label then
        return weapon.label
    end
    local weaponHash = GetSelectedPedWeapon(PlayerPedId())
    return GetWeaponNameFromHash(weaponHash)
end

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

                    -- On envoie bien le serial au serveur
                    TriggerServerEvent("douille:pickup", marker.serial)

                    table.remove(markers, i)
                end
            end
        end
    end
end)

-- Drop des douilles (1 douille max par 12 tirs)
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        local ped = PlayerPedId()
        if IsPedShooting(ped) then
            local now = GetGameTimer()
            -- Évite de compter plusieurs fois le même tir (IsPedShooting reste true plusieurs frames)
            if now - lastShotTime >= 120 then
                lastShotTime = now
                shotCount = shotCount + 1

                if casingsDropped < maxCasings and math.random(1, 12) <= (12 - shotCount + casingsDropped) then
                    local playerCoords = GetEntityCoords(ped)
                    local weaponName = GetWeaponLabel()
                    local serial = GetWeaponSerial() -- vrai serial de l'arme

                    table.insert(markers, {
                        x = playerCoords.x,
                        y = playerCoords.y,
                        z = playerCoords.z,
                        weapon = weaponName,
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
    end
end)

function GetWeaponNameFromHash(hash)
    for name, weaponHash in pairs(WEAPON_HASHES) do
        if weaponHash == hash then
            return name
        end
    end
    return "Unknown"
end

WEAPON_HASHES = {
    ["Pistolet"] = GetHashKey("WEAPON_PISTOL"),
    ["Lampe Torche"] = GetHashKey("WEAPON_FLASHLIGHT"),
}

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