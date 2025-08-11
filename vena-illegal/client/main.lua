
local QBCore, ESX = nil, nil

if GetResourceState('qb-core') == 'started' then QBCore = exports['qb-core']:GetCoreObject() end
if GetResourceState('es_extended') == 'started' then ESX = exports['es_extended']:getSharedObject() end

local isPicking = false
local currentPickup = nil
local pickedLocations, activeMarkers = {}, {}
local MAX_ACTIVE_MARKERS = 3
local isProcessing, processingNPC = false, nil
local isSelling, sellingNPC = false, nil
local lastPlayerCoords = nil
local movementThreshold = 1.0

function CheckPlayerMovement()
    local c = GetEntityCoords(PlayerPedId())
    if lastPlayerCoords then
        if #(c - lastPlayerCoords) > movementThreshold then
            return true
        end
    end
    lastPlayerCoords = c
    return false
end

function StartMovementCheck() lastPlayerCoords = GetEntityCoords(PlayerPedId()) end
function StopMovementCheck() lastPlayerCoords = nil end

function CancelAllProcesses(reason)
    if isPicking then CancelPickup() ShowNotification("Ot toplama iptal edildi! " .. reason) end
    if isProcessing then CancelSimpleProcessing() ShowNotification("İşleme iptal edildi! " .. reason) end
    if isSelling then CancelSellingProcess() ShowNotification("Satma iptal edildi! " .. reason) end
end

local function getRandomInactiveMarkers(count)
    local available, selected = {}, {}
    for i, _ in ipairs(Config.PickupLocations) do
        if not pickedLocations[i] or (GetGameTimer() - pickedLocations[i]) >= Config.RespawnTime then
            table.insert(available, i)
        end
    end
    for _ = 1, math.min(count, #available) do
        local idx = math.random(#available)
        table.insert(selected, available[idx])
        table.remove(available, idx)
    end
    return selected
end

local function refreshActiveMarkers() activeMarkers = getRandomInactiveMarkers(MAX_ACTIVE_MARKERS) end

Citizen.CreateThread(function()
    while true do
        Wait(1000)
        for k = #activeMarkers, 1, -1 do
            local idx = activeMarkers[k]
            if pickedLocations[idx] and (GetGameTimer() - pickedLocations[idx]) < Config.RespawnTime then
                table.remove(activeMarkers, k)
            end
        end
        if #activeMarkers < MAX_ACTIVE_MARKERS then
            local newMarkers = getRandomInactiveMarkers(MAX_ACTIVE_MARKERS - #activeMarkers)
            for _, idx in ipairs(newMarkers) do table.insert(activeMarkers, idx) end
        end
    end
end)

function ShowProgressBar(show, duration, type)
    SendNUIMessage({type = "showProgress", show = show, duration = duration or 10000, progressType = type or "pickup"})
    SetNuiFocus(false, false)
end

function LoadAnimDict(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do Wait(10) end
end

function PlayPickupAnimation()
    LoadAnimDict(Config.Animation.dict)
    TaskPlayAnim(PlayerPedId(), Config.Animation.dict, Config.Animation.anim, 8.0, -8.0, -1, Config.Animation.flag, 0, false, false, false)
end

function PlayConvertAnimation()
    LoadAnimDict("amb@world_human_gardener_plant@male@idle_a")
    TaskPlayAnim(PlayerPedId(), "amb@world_human_gardener_plant@male@idle_a", "idle_a", 8.0, -8.0, -1, 49, 0, false, false, false)
end

function StopPickupAnimation() ClearPedTasks(PlayerPedId()) end

function ShowNotification(message) end

function StartPickup(locationIndex)
    if isPicking then ShowNotification(Config.Notifications.already_picking) return end
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local pickupCoords = Config.PickupLocations[locationIndex]
    local distance = #(playerCoords - vector3(pickupCoords.x, pickupCoords.y, pickupCoords.z))
    if distance > Config.PickupDistance then ShowNotification(Config.Notifications.too_far) return end
    isPicking = true
    currentPickup = locationIndex
    StartMovementCheck()
    PlayPickupAnimation()
    ShowProgressBar(true, Config.PickupTime, "pickup")
    ShowNotification(Config.Notifications.pickup_start)
    local startTime = GetGameTimer()
    local endTime = startTime + Config.PickupTime
    Citizen.CreateThread(function()
        while isPicking and GetGameTimer() < endTime do
            local playerCoords = GetEntityCoords(PlayerPedId())
            local pickupCoords = Config.PickupLocations[currentPickup]
            local distance = #(playerCoords - vector3(pickupCoords.x, pickupCoords.y, pickupCoords.z))
            if distance > Config.PickupDistance then CancelPickup() return end
            if CheckPlayerMovement() then CancelAllProcesses("Hareket ettin!") return end
            Wait(100)
        end
        if isPicking then CompletePickup() end
    end)
end

function CancelPickup()
    isPicking = false
    currentPickup = nil
    StopPickupAnimation()
    ShowProgressBar(false)
    StopMovementCheck()
    ShowNotification(Config.Notifications.pickup_failed)
end

function CompletePickup()
    isPicking = false
    local locationIndex = currentPickup
    currentPickup = nil
    StopPickupAnimation()
    ShowProgressBar(false)
    StopMovementCheck()
    TriggerServerEvent('vena_weed:pickupComplete', locationIndex)
    ShowNotification(Config.Notifications.pickup_complete)
    pickedLocations[locationIndex] = GetGameTimer()
    for k, idx in ipairs(activeMarkers) do
        if idx == locationIndex then table.remove(activeMarkers, k) break end
    end
end

Citizen.CreateThread(function()
    while true do
        local sleep = 1000
        local playerCoords = GetEntityCoords(PlayerPedId())
        for _, idx in ipairs(activeMarkers) do
            local location = Config.PickupLocations[idx]
            local distance = #(playerCoords - vector3(location.x, location.y, location.z))
            if distance < 50.0 then
                sleep = 0
                if pickedLocations[idx] and (GetGameTimer() - pickedLocations[idx]) < Config.RespawnTime then goto continue end
                DrawMarker(
                    Config.Marker.type,
                    location.x, location.y, location.z - 1.0,
                    0.0, 0.0, 0.0,
                    0.0, 0.0, 0.0,
                    Config.Marker.size.x, Config.Marker.size.y, Config.Marker.size.z,
                    Config.Marker.color.r, Config.Marker.color.g, Config.Marker.color.b, Config.Marker.color.a,
                    false, true, 2, false, nil, nil, false
                )
                if distance < Config.PickupDistance and not isPicking then
                    DrawText3D(location.x, location.y, location.z, "~g~[E]~w~ Ot Topla")
                    if IsControlJustPressed(0, 38) then StartPickup(idx) end
                end
            end
            ::continue::
        end
        Wait(sleep)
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
    DrawRect(_x, _y + 0.0125, 0.015 + factor, 0.03, 41, 11, 41, 68)
end

RegisterNetEvent('vena_weed:syncPickup')
AddEventHandler('vena_weed:syncPickup', function(locationIndex, timestamp)
    pickedLocations[locationIndex] = timestamp
end)

Citizen.CreateThread(function()
    local processingNPCHash = GetHashKey(Config.ProcessingNPC.model)
    RequestModel(processingNPCHash)
    while not HasModelLoaded(processingNPCHash) do Wait(10) end
    processingNPC = CreatePed(4, processingNPCHash, Config.ProcessingNPC.coords.x, Config.ProcessingNPC.coords.y, Config.ProcessingNPC.coords.z - 1.0, Config.ProcessingNPC.heading, false, true)
    SetEntityInvincible(processingNPC, true)
    SetBlockingOfNonTemporaryEvents(processingNPC, true)
    FreezeEntityPosition(processingNPC, true)
    local sellingNPCHash = GetHashKey(Config.SellingNPC.model)
    RequestModel(sellingNPCHash)
    while not HasModelLoaded(sellingNPCHash) do Wait(10) end
    sellingNPC = CreatePed(4, sellingNPCHash, Config.SellingNPC.coords.x, Config.SellingNPC.coords.y, Config.SellingNPC.coords.z - 1.0, Config.SellingNPC.heading, false, true)
    SetEntityInvincible(sellingNPC, true)
    SetBlockingOfNonTemporaryEvents(sellingNPC, true)
    FreezeEntityPosition(sellingNPC, true)
end)

function CheckInventoryForSeeds(requiredAmount)
    if GetResourceState('ox_inventory') == 'started' then
        local hasItem = exports.ox_inventory:Search('count', 'weed_seed')
        if hasItem and hasItem >= requiredAmount then return true end
    elseif GetResourceState('qb-core') == 'started' then
        local Player = QBCore.Functions.GetPlayerData()
        if Player and Player.items then
            for _, item in pairs(Player.items) do
                if item.name == 'weed_seed' and item.amount and item.amount >= requiredAmount then return true end
            end
        end
    elseif GetResourceState('es_extended') == 'started' then
        local Player = ESX.GetPlayerData()
        for _, item in pairs(Player.inventory or {}) do
            if item.name == 'weed_seed' and item.count and item.count >= requiredAmount then return true end
        end
    else
        return true
    end
    return false
end

Citizen.CreateThread(function()
    while true do
        Wait(0)
        local playerCoords = GetEntityCoords(PlayerPedId())
        local dist = #(playerCoords - Config.ProcessingNPC.coords)
        if dist < 2.0 and not isProcessing then
            DrawText3D(Config.ProcessingNPC.coords.x, Config.ProcessingNPC.coords.y, Config.ProcessingNPC.coords.z + 1.0, "~g~[E]~w~ Tohum İşle")
            if IsControlJustPressed(0, 38) then
                local hasSeeds = CheckInventoryForSeeds(1)
                if not hasSeeds then
                    if GetResourceState('ox_inventory') == 'started' then
                        TriggerEvent('ox_lib:notify', { title = 'Hata', description = 'Tohum yok!', type = 'error' })
                    elseif GetResourceState('qb-core') == 'started' then
                        TriggerEvent('QBCore:Notify', 'Tohum yok!', 'error')
                    else
                        ShowNotification("Tohum yok!")
                    end
                else
                    StartSimpleProcessing()
                end
            end
        end
        if dist < 10.0 then
            DrawText3D(Config.ProcessingNPC.coords.x, Config.ProcessingNPC.coords.y, Confiag.ProcessingNPC.coords.z + 1.5, "~y~" .. Config.ProcessingNPC.name)
        end
    end
end)

function StartSimpleProcessing()
    isProcessing = true
    local processTime = math.random(5000, 20000)
    StartMovementCheck()
    ShowProgressBar(true, processTime, "convert")
    PlayConvertAnimation()
    local startTime = GetGameTimer()
    local endTime = startTime + processTime
    Citizen.CreateThread(function()
        while isProcessing and GetGameTimer() < endTime do
            local playerCoords = GetEntityCoords(PlayerPedId())
            local dist = #(playerCoords - Config.ProcessingNPC.coords)
            if dist > 3.0 then CancelSimpleProcessing() return end
            if CheckPlayerMovement() then CancelAllProcesses("Hareket ettin!") return end
            Wait(100)
        end
        if isProcessing then CompleteSimpleProcessing() end
    end)
end

function CancelSimpleProcessing()
    isProcessing = false
    StopPickupAnimation()
    ShowProgressBar(false)
    StopMovementCheck()
    ShowNotification("İşleme iptal edildi!")
end

function CompleteSimpleProcessing()
    isProcessing = false
    StopPickupAnimation()
    ShowProgressBar(false)
    StopMovementCheck()
    TriggerServerEvent('vena_weed:simpleProcessComplete')
    ShowNotification("İşleme tamamlandı!")
end

Citizen.CreateThread(function()
    while true do
        Wait(0)
        local playerCoords = GetEntityCoords(PlayerPedId())
        local dist = #(playerCoords - Config.SellingNPC.coords)
        if dist < 2.0 and not isSelling then
            DrawText3D(Config.SellingNPC.coords.x, Config.SellingNPC.coords.y, Config.SellingNPC.coords.z + 1.0, "~g~[E]~w~ Weed Sat")
            if IsControlJustPressed(0, 38) then
                local hasJob = CheckPlayerJob("torbaci9")
                if not hasJob then
                    if GetResourceState('ox_inventory') == 'started' then
                        TriggerEvent('ox_lib:notify', { title = 'Hata', description = 'Bu işi yapmak için torbaci9 mesleği gerekli!', type = 'error' })
                    elseif GetResourceState('qb-core') == 'started' then
                        TriggerEvent('QBCore:Notify', 'Bu işi yapmak için torbaci9 mesleği gerekli!', 'error')
                    else
                        ShowNotification("Bu işi yapmak için torbaci9 mesleği gerekli!")
                    end
                    return
                end
                local hasWeed = CheckInventoryForWeed(1)
                if not hasWeed then
                    if GetResourceState('ox_inventory') == 'started' then
                        TriggerEvent('ox_lib:notify', { title = 'Hata', description = 'Weed yok!', type = 'error' })
                    elseif GetResourceState('qb-core') == 'started' then
                        TriggerEvent('QBCore:Notify', 'Weed yok!', 'error')
                    else
                        ShowNotification("Weed yok!")
                    end
                else
                    StartSellingProcess()
                end
            end
        end
        if dist < 10.0 then
            DrawText3D(Config.SellingNPC.coords.x, Config.SellingNPC.coords.y, Config.SellingNPC.coords.z + 1.5, "~y~" .. Config.SellingNPC.name)
        end
    end
end)

function CheckPlayerJob(requiredJob)
    if GetResourceState('qb-core') == 'started' then
        local Player = QBCore.Functions.GetPlayerData()
        if Player and Player.job then return Player.job.name == requiredJob end
    elseif GetResourceState('es_extended') == 'started' then
        local Player = ESX.GetPlayerData()
        if Player and Player.job then return Player.job.name == requiredJob end
    end
    return false
end

function CheckInventoryForWeed(requiredAmount)
    if GetResourceState('ox_inventory') == 'started' then
        local hasItem = exports.ox_inventory:Search('count', 'weed')
        if hasItem and hasItem >= requiredAmount then return true end
    elseif GetResourceState('qb-core') == 'started' then
        local Player = QBCore.Functions.GetPlayerData()
        if Player and Player.items then
            for _, item in pairs(Player.items) do
                if item.name == 'weed' and item.amount and item.amount >= requiredAmount then return true end
            end
        end
    elseif GetResourceState('es_extended') == 'started' then
        local Player = ESX.GetPlayerData()
        for _, item in pairs(Player.inventory or {}) do
            if item.name == 'weed' and item.count and item.count >= requiredAmount then return true end
        end
    else
        return true
    end
    return false
end

function PlayBargainingAnimation()
    local playerPed = PlayerPedId()
    LoadAnimDict("amb@world_human_drug_dealer_hard@male@base")
    TaskPlayAnim(playerPed, "amb@world_human_drug_dealer_hard@male@base", "base", 8.0, -8.0, -1, 1, 0, false, false, false)
end

function StartSellingProcess()
    isSelling = true
    local sellTime = 5000
    StartMovementCheck()
    PlayBargainingAnimation()
    local startTime = GetGameTimer()
    Citizen.CreateThread(function()
        while isSelling and GetGameTimer() < startTime + sellTime do
            local playerCoords = GetEntityCoords(PlayerPedId())
            local dist = #(playerCoords - Config.SellingNPC.coords)
            if dist > 3.0 then CancelSellingProcess() return end
            if CheckPlayerMovement() then CancelAllProcesses("Hareket ettin!") return end
            Wait(100)
        end
        if isSelling then CompleteSellingProcess() end
    end)
end

function CancelSellingProcess()
    isSelling = false
    ClearPedTasks(PlayerPedId())
    StopMovementCheck()
    ShowNotification("Satma iptal edildi!")
end

function CompleteSellingProcess()
    isSelling = false
    ClearPedTasks(PlayerPedId())
    StopMovementCheck()
    TriggerServerEvent('vena_weed:sellComplete')
    ShowNotification("Weed satıldı!")
end
