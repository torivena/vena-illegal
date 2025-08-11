local pickedLocations = {}

-- Framework imports
local QBCore = nil
local ESX = nil

-- QBCore import
if GetResourceState('qb-core') == 'started' then
    QBCore = exports['qb-core']:GetCoreObject()
end

-- ESX import
if GetResourceState('es_extended') == 'started' then
    ESX = exports['es_extended']:getSharedObject()
end

-- Item verme fonksiyonu
function GiveRandomItem(source)
    local item = Config.Items[math.random(#Config.Items)]
    local amount = math.random(item.min, item.max)
    
    -- Framework kontrolü ve item verme
    local frameworkFound = false
    
    -- QBCore kontrolü
    if GetResourceState('qb-core') == 'started' and QBCore then
        local Player = QBCore.Functions.GetPlayer(source)
        if Player then
            Player.Functions.AddItem(item.name, amount)
            TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items[item.name], "add")
            TriggerClientEvent('QBCore:Notify', source, amount .. 'x ' .. item.label .. ' eklendi!', 'success')
            frameworkFound = true
        end
    end
    
    -- ESX kontrolü (QBCore bulunamadıysa)
    if not frameworkFound and GetResourceState('es_extended') == 'started' and ESX then
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            xPlayer.addInventoryItem(item.name, amount)
            TriggerClientEvent('esx:showNotification', source, amount .. 'x ' .. item.label .. ' eklendi!')
            frameworkFound = true
        end
    end
    
    -- Framework bulunamadıysa standalone mesaj
    if not frameworkFound then
        TriggerClientEvent('chat:addMessage', source, {
            color = {0, 255, 0},
            multiline = true,
            args = {"Sistem", amount .. 'x ' .. item.label .. ' eklendi!'}
        })
    end
end

-- Ot toplama tamamlandığında
RegisterNetEvent('vena_weed:pickupComplete')
AddEventHandler('vena_weed:pickupComplete', function(locationIndex)
    local source = source
    local currentTime = os.time() * 1000 -- milisaniye cinsinden
    
    -- Eğer bu lokasyon zaten toplanmışsa ve respawn süresi dolmamışsa
    local pickedTime = pickedLocations[locationIndex]
    if pickedTime and (type(pickedTime) == 'number' and (currentTime - pickedTime) < Config.RespawnTime) then
        TriggerClientEvent('chat:addMessage', source, {
            color = {255, 0, 0},
            multiline = true,
            args = {"Sistem", "Bu ot henüz toplanmamış!"}
        })
        return
    end
    
    -- Lokasyonu işaretle
    pickedLocations[locationIndex] = currentTime
    
    -- Item ver
    GiveRandomItem(source)
    
    -- Tüm oyunculara senkronize et
    TriggerClientEvent('vena_weed:syncPickup', -1, locationIndex, currentTime)
end)

-- Oyuncu sunucuya girdiğinde mevcut durumu senkronize et
RegisterNetEvent('vena_weed:requestSync')
AddEventHandler('vena_weed:requestSync', function()
    local source = source
    for locationIndex, timestamp in pairs(pickedLocations) do
        TriggerClientEvent('vena_weed:syncPickup', source, locationIndex, timestamp)
    end
end)

-- Sunucu başladığında
AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        --('^2[Vena Weed] ^7Ot toplama scripti başlatıldı!')
    end
end) 

RegisterNetEvent('vena_weed:simpleProcessComplete')
AddEventHandler('vena_weed:simpleProcessComplete', function()
    local src = source
    local weedAmount = math.random(2, 3) -- 1 tohumdan 2-3 weed
    local frameworkFound = false
    
    if GetResourceState('ox_inventory') == 'started' then
        -- ox-inventory için item kontrolü ve işleme
        local hasItem = exports.ox_inventory:GetItem(src, 'weed_seed', nil, true)
        if hasItem and hasItem >= 1 then
            -- Tohum sil ve weed ekle
            exports.ox_inventory:RemoveItem(src, 'weed_seed', 1)
            exports.ox_inventory:AddItem(src, 'weed', weedAmount)
            
            -- Bildirim gönder
            TriggerClientEvent('ox_lib:notify', src, {
                title = 'Başarılı',
                description = '1x tohum işlendi! '..weedAmount..'x weed üretildi!',
                type = 'success'
            })
            frameworkFound = true
        else
            TriggerClientEvent('ox_lib:notify', src, {
                title = 'Hata',
                description = 'Tohum yok!',
                type = 'error'
            })
        end
    elseif GetResourceState('qb-core') == 'started' then
        local Player = QBCore.Functions.GetPlayer(src)
        if Player then
            -- Tohum kontrolü ve silme
            if Player.Functions.RemoveItem('weed_seed', 1) then
                Player.Functions.AddItem('weed', weedAmount)
                TriggerClientEvent('QBCore:Notify', src, '1x tohum işlendi! '..weedAmount..'x weed üretildi!', 'success')
                TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items['weed'], "add")
            else
                TriggerClientEvent('QBCore:Notify', src, 'Tohum yok!', 'error')
            end
            frameworkFound = true
        end
    elseif GetResourceState('es_extended') == 'started' then
        local xPlayer = ESX.GetPlayerFromId(src)
        if xPlayer then
            if xPlayer.getInventoryItem('weed_seed').count >= 1 then
                xPlayer.removeInventoryItem('weed_seed', 1)
                xPlayer.addInventoryItem('weed', weedAmount)
                TriggerClientEvent('esx:showNotification', src, '1x tohum işlendi! '..weedAmount..'x weed üretildi!')
            else
                TriggerClientEvent('esx:showNotification', src, 'Tohum yok!')
            end
            frameworkFound = true
        end
    end
    
    if not frameworkFound then
        -- Standalone test
        TriggerClientEvent('chat:addMessage', src, {
            color = {0, 255, 0},
            multiline = true,
            args = {"Sistem", '1x tohum işlendi! '..weedAmount..'x weed üretildi! (envanter kontrolü yok)'}
        })
    end
end) 

-- Weed satma complete event
RegisterNetEvent('vena_weed:sellComplete')
AddEventHandler('vena_weed:sellComplete', function()
    local src = source
    local moneyAmount = math.random(50000, 75000) -- 150-300 arası para
    local frameworkFound = false

    -- Server tarafında meslek kontrolü
    local hasJob = false
    if GetResourceState('qb-core') == 'started' then
        local Player = QBCore.Functions.GetPlayer(src)
        if Player and Player.PlayerData.job.name == "torbaci9" then
            hasJob = true
        end
    elseif GetResourceState('es_extended') == 'started' then
        local xPlayer = ESX.GetPlayerFromId(src)
        if xPlayer and xPlayer.job.name == "torbaci9" then
            hasJob = true
        end
    end

    if not hasJob then
        TriggerClientEvent('chat:addMessage', src, { color = {255, 0, 0}, multiline = true, args = {"Sistem", 'Bu işi yapmak için torbaci9 mesleği gerekli!'} })
        return
    end

    if GetResourceState('ox_inventory') == 'started' then
        -- ox-inventory logic
        local hasItem = exports.ox_inventory:GetItem(src, 'weed', nil, true)
        if hasItem and hasItem >= 1 then
            exports.ox_inventory:RemoveItem(src, 'weed', 1)
            exports.ox_inventory:AddItem(src, 'karapara', moneyAmount)
            TriggerClientEvent('ox_lib:notify', src, { title = 'Başarılı', description = '1x weed satıldı! $'..moneyAmount..' kazandın!', type = 'success' })
            frameworkFound = true
        else
            TriggerClientEvent('ox_lib:notify', src, { title = 'Hata', description = 'Weed yok!', type = 'error' })
        end
    elseif GetResourceState('qb-core') == 'started' then
        -- QBCore logic
        local Player = QBCore.Functions.GetPlayer(src)
        if Player then
            if Player.Functions.RemoveItem('weed', 1) then
                Player.Functions.AddMoney('cash', moneyAmount)
                TriggerClientEvent('QBCore:Notify', src, '1x weed satıldı! $'..moneyAmount..' kazandın!', 'success')
                TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items['weed'], "remove")
            else
                TriggerClientEvent('QBCore:Notify', src, 'Weed yok!', 'error')
            end
            frameworkFound = true
        end
    elseif GetResourceState('es_extended') == 'started' then
        -- ESX logic
        local xPlayer = ESX.GetPlayerFromId(src)
        if xPlayer then
            if xPlayer.getInventoryItem('weed').count >= 1 then
                xPlayer.removeInventoryItem('weed', 1)
                xPlayer.addMoney(moneyAmount)
                TriggerClientEvent('esx:showNotification', src, '1x weed satıldı! $'..moneyAmount..' kazandın!')
            else
                TriggerClientEvent('esx:showNotification', src, 'Weed yok!')
            end
            frameworkFound = true
        end
    end

    if not frameworkFound then
        TriggerClientEvent('chat:addMessage', src, { color = {0, 255, 0}, multiline = true, args = {"Sistem", '1x weed satıldı! $'..moneyAmount..' kazandın! (envanter kontrolü yok)'} })
    end
end) 