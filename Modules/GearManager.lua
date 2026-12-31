local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local FishingGearManager = ns.FishingGearManager or {}
ns.FishingGearManager = FishingGearManager
local L = ns.L

local equipTargetItemSlot = (C_Item and C_Item.EquipItemByName) or EquipItemByName

local NOTE_GATHER, NOTE_WAIT, NOTE_WAITS = 0.6, 0.5, 6
local notes, noteQueued, noteWaits = {}, false, 0
local function nameKnown(id)
    if not id then return true end
    local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id))
        or (GetItemInfo and GetItemInfo(id))
    if name then return true end
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return false
end
local function flushNotes()
    noteQueued = false

    if InCombatLockdown and InCombatLockdown() and C_Timer and C_Timer.After then
        noteQueued = true
        C_Timer.After(1, flushNotes)
        return
    end
    local ready = true
    for _, n in ipairs(notes) do
        for _, id in pairs(n.ids or {}) do
            if not nameKnown(id) then ready = false end
        end
    end
    if not ready and noteWaits < NOTE_WAITS and C_Timer and C_Timer.After then
        noteWaits = noteWaits + 1
        noteQueued = true
        C_Timer.After(NOTE_WAIT, flushNotes)
        return
    end
    local parts, back = {}, false
    for _, n in ipairs(notes) do
        local ok, text = true, n.text
        if type(text) == "function" then ok, text = pcall(text) end
        if ok and type(text) == "string" and text ~= "" then parts[#parts + 1] = text end
        if n.back then back = true end
    end
    notes, noteWaits = {}, 0
    if #parts == 0 then return end
    local line = table.concat(parts, " · ")
    if back then line = line .. ". " .. L["낚시를 마치면 모두 원래대로 돌아갑니다."] end
    ns:Print(line)
end

local function swapNote(text, ids, back, now)
    if ns.settings and ns.settings.swapMessages == false then return end
    if now then
        local ok, line = true, text
        if type(line) == "function" then ok, line = pcall(line) end
        if ok and type(line) == "string" and line ~= "" then ns:Print(line) end
        return
    end
    notes[#notes + 1] = { text = text, ids = ids, back = back }
    if noteQueued then return end
    noteQueued = true
    if C_Timer and C_Timer.After then C_Timer.After(NOTE_GATHER, flushNotes) else flushNotes() end
end
ns.SwapNote = swapNote

local lastWeapons = {}
local poleBeforeCombat

function FishingGearManager.characterKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
end

function FishingGearManager.savedWeapons()
    local store = ns.db and ns.db.weaponsBeforePole
    return store and store[FishingGearManager.characterKey()]
end

function FishingGearManager.rememberWeapons(set)
    if not ns.db then return end
    ns.db.weaponsBeforePole = ns.db.weaponsBeforePole or {}
    ns.db.weaponsBeforePole[FishingGearManager.characterKey()] = set and set[16] and { [16] = set[16], [17] = set[17] } or nil
end

ns:SubscribeAddonEvent("AM_DB_READY", function()
    ns.db.gear = nil
end)

function FishingGearManager.isItemInPlayerBags(itemID)
    if not itemID then return false end
    local countFn = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not countFn then return false end
    return (countFn(itemID) or 0) > 0
end

function FishingGearManager.poleInMainHand()
    return FishingGearManager.hasPoleItem(GetInventoryItemID("player", 16))
end

function FishingGearManager.itemText(itemID)
    if not itemID then return "" end
    local link = (C_Item and C_Item.GetItemInfo and select(2, C_Item.GetItemInfo(itemID)))
        or (GetItemInfo and select(2, GetItemInfo(itemID)))
    return link or ns:ItemName(itemID)
end

function FishingGearManager.weaponSetText(set)
    local parts = {}
    if set and set[16] then parts[#parts + 1] = FishingGearManager.itemText(set[16]) end
    if set and set[17] then parts[#parts + 1] = FishingGearManager.itemText(set[17]) end
    return #parts > 0 and table.concat(parts, ", ") or L["맨손"]
end

function FishingGearManager.wornWeapons()
    return { [16] = GetInventoryItemID("player", 16), [17] = GetInventoryItemID("player", 17) }
end

ns:SubscribeAddonEvent("PLAYER_EQUIPMENT_CHANGED", function(slot)
    if slot ~= 16 and slot ~= 17 and slot ~= nil then return end
    if FishingGearManager.poleInMainHand() then

        if not FishingGearManager.savedWeapons() and lastWeapons[16] then
            FishingGearManager.rememberWeapons(lastWeapons)
            local set = lastWeapons
            swapNote(function() return string.format(L["낚싯대 착용 전 장비를 기억했어요: %s"], FishingGearManager.weaponSetText(set)) end,
                { set[16], set[17] })
        end
        FishingGearManager.outfitPoleOn()
    elseif ns.db then
        lastWeapons = FishingGearManager.wornWeapons()
        if not poleBeforeCombat then FishingGearManager.outfitPoleOff() end
        if not poleBeforeCombat then FishingGearManager.rememberWeapons(nil) end
    end
end)

function FishingGearManager.equipWeaponSet(set)
    if not (set and FishingGearManager.isItemInPlayerBags(set[16])) then return false end
    equipTargetItemSlot(set[16], 16)
    if FishingGearManager.isItemInPlayerBags(set[17]) then equipTargetItemSlot(set[17], 17) end
    return true
end

ns:SubscribeAddonEvent("PLAYER_REGEN_DISABLED", function()
    if not ns.settings or not ns.settings.combatSwap or not FishingGearManager.poleInMainHand() then return end

    poleBeforeCombat = GetInventoryItemID("player", 16)
    local saved = FishingGearManager.savedWeapons()
    if FishingGearManager.equipWeaponSet(saved) then
        local pole = poleBeforeCombat
        swapNote(function() return string.format(L["전투 시작: %s 벗고 %s 착용"], FishingGearManager.itemText(pole), FishingGearManager.weaponSetText(saved)) end,
            { pole, saved and saved[16], saved and saved[17] }, false, true)
    else
        poleBeforeCombat = nil
    end
end)

ns:SubscribeAddonEvent("PLAYER_REGEN_ENABLED", function()
    local pole = poleBeforeCombat
    if not pole then return end
    poleBeforeCombat = nil
    if ns.settings.reequipPole and FishingGearManager.isItemInPlayerBags(pole) and not FishingGearManager.poleInMainHand() then
        C_Timer.After(0.5, function()
            if not InCombatLockdown() then
                equipTargetItemSlot(pole, 16)
                swapNote(function() return string.format(L["전투 끝: 다시 %s 착용"], FishingGearManager.itemText(pole)) end, { pole })
            end
        end)
    elseif not FishingGearManager.poleInMainHand() then
        FishingGearManager.outfitPoleOff()
        FishingGearManager.rememberWeapons(nil)
    end
end)

local POLE_BONUS = {
    [6256] = 0,
    [12225] = 3,
    [6365] = 5,
    [6366] = 15,
    [285094] = 15,
    [6367] = 20,
    [19022] = 25,
    [19970] = 35,
}

function FishingGearManager.tooltipBonus(itemID)
    if not C_TooltipInfo or not C_TooltipInfo.GetItemByID then return 0 end
    local isCallOk, payloadData = pcall(C_TooltipInfo.GetItemByID, itemID)
    if not isCallOk or not payloadData or not payloadData.lines then return 0 end
    for _, line in ipairs(payloadData.lines) do
        local extractSafeTooltipText = line.leftText
        if extractSafeTooltipText and (extractSafeTooltipText:find("낚시") or extractSafeTooltipText:find("Fishing") or extractSafeTooltipText:find("Angeln") or extractSafeTooltipText:find("Pêche") or extractSafeTooltipText:find("Pesca") or extractSafeTooltipText:find("釣魚")) then
            local nodeEntry = tonumber(extractSafeTooltipText:match("%+(%d+)"))
            if nodeEntry then return nodeEntry end
        end
    end
    return 0
end

function FishingGearManager.resolvePoleBonus(itemID)
    return POLE_BONUS[itemID] or FishingGearManager.tooltipBonus(itemID)
end

function FishingGearManager.hasPoleItem(itemID)
    if not itemID then return false end
    local instantFn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not instantFn then return false end
    local _, _, _, _, _, classID, subClassID = instantFn(itemID)
    return (classID == 2 and subClassID == 20) or (classID == 19 and subClassID == 10)
end

function FishingGearManager.resolveBestPoleInBags()
    local getNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    local getItemID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
    if not (getNumSlots and getItemID) then return nil, nil end
    local bestID, bestBonus
    for bag = 0, 4 do
        for slot = 1, (getNumSlots(bag) or 0) do
            local entityID = getItemID(bag, slot)
            if FishingGearManager.hasPoleItem(entityID) then
                local buttonWidget = FishingGearManager.resolvePoleBonus(entityID)
                if not bestBonus or buttonWidget > bestBonus then bestID, bestBonus = entityID, buttonWidget end
            end
        end
    end
    return bestID, bestBonus
end

local pendingSetName, pendingSetTries = nil, 0
local OUTFIT_SLOTS = { 1, 5, 6, 7, 8, 9, 10, 15, 16, 17 }

function FishingGearManager.savedOutfit()
    local store = ns.db and ns.db.outfitBeforeFishing
    return store and store[FishingGearManager.characterKey()]
end

function FishingGearManager.rememberOutfit(snap)
    if not ns.db then return end
    ns.db.outfitBeforeFishing = ns.db.outfitBeforeFishing or {}
    ns.db.outfitBeforeFishing[FishingGearManager.characterKey()] = snap
end

function FishingGearManager.snapshotOutfit()
    local snap = {}
    for _, slot in ipairs(OUTFIT_SLOTS) do
        local id = GetInventoryItemID("player", slot)
        if id then snap[slot] = id end
    end
    return snap
end

-- The saved outfit also carries `set` (items of the fishing set), `worn` (the pole was in
-- hand with this outfit saved) and `off` (it was taken off without going through us).
function FishingGearManager.fishingSetItems(setID)
    local ok, ids = false, nil
    if C_EquipmentSet and C_EquipmentSet.GetItemIDs then ok, ids = pcall(C_EquipmentSet.GetItemIDs, setID) end
    if not ok or type(ids) ~= "table" then return nil end
    local items = {}
    for _, id in pairs(ids) do
        if type(id) == "number" and id > 1 then items[id] = true end
    end
    return items
end

-- Fishing gear that is still on keeps the item saved before it; everything else is what
-- the player wears now.
function FishingGearManager.refreshOutfit(old, items, weapons)
    local snap = FishingGearManager.snapshotOutfit()
    snap.set = items
    if type(old) ~= "table" then return snap end
    for _, slot in ipairs(OUTFIT_SLOTS) do
        if slot < 16 and snap[slot] and items and items[snap[slot]] then snap[slot] = old[slot] end
    end
    if weapons then
        snap[16], snap[17] = weapons[16], weapons[17]
    elseif FishingGearManager.poleInMainHand() or (items and items[snap[16]]) then
        snap[16], snap[17] = old[16], old[17]
    end
    return snap
end

function FishingGearManager.outfitPoleOff()
    local snap = FishingGearManager.savedOutfit()
    if type(snap) == "table" and snap.worn then snap.off = true end
end

function FishingGearManager.outfitPoleOn()
    local snap = FishingGearManager.savedOutfit()
    if type(snap) ~= "table" then return end
    if snap.off then
        snap = FishingGearManager.refreshOutfit(snap, snap.set, FishingGearManager.savedWeapons())
        FishingGearManager.rememberOutfit(snap)
    end
    snap.worn = true
end

function FishingGearManager.hasLockedSlot()
    if type(IsInventoryItemLocked) ~= "function" then return false end
    for _, slot in ipairs(OUTFIT_SLOTS) do
        local ok, locked = pcall(IsInventoryItemLocked, slot)
        if ok and locked then return true end
    end
    return false
end

function FishingGearManager.equipEquipmentSetByName(setName)
    if type(setName) ~= "string" or setName == "" then return false end
    if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetID and C_EquipmentSet.UseEquipmentSet) then return false end
    local okId, setID = pcall(C_EquipmentSet.GetEquipmentSetID, setName)
    if not okId or type(setID) ~= "number" then return false end
    if (InCombatLockdown and InCombatLockdown()) or FishingGearManager.hasLockedSlot() then
        pendingSetName = setName
        pendingSetTries = pendingSetTries + 1
        if pendingSetTries <= 5 and C_Timer and C_Timer.After then
            C_Timer.After(0.25, function() FishingGearManager.retryPendingSet() end)
        end
        return true
    end
    pendingSetName, pendingSetTries = nil, 0
    FishingGearManager.rememberOutfit(FishingGearManager.refreshOutfit(
        FishingGearManager.savedOutfit(), FishingGearManager.fishingSetItems(setID)))
    local okUse, used = pcall(C_EquipmentSet.UseEquipmentSet, setID)
    return okUse and used ~= false
end

function FishingGearManager.retryPendingSet()
    if not pendingSetName then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if FishingGearManager.hasLockedSlot() then
        if pendingSetTries < 5 and C_Timer and C_Timer.After then
            pendingSetTries = pendingSetTries + 1
            C_Timer.After(0.25, function() FishingGearManager.retryPendingSet() end)
        end
        return
    end
    local target = pendingSetName
    pendingSetName, pendingSetTries = nil, 0
    FishingGearManager.equipEquipmentSetByName(target)
end

ns:SubscribeAddonEvent("ITEM_UNLOCKED", function()
    if pendingSetName then FishingGearManager.retryPendingSet() end
end)

function FishingGearManager.restoreOutfit()
    local snap = FishingGearManager.savedOutfit()
    if type(snap) ~= "table" then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    local restored = false
    for _, slot in ipairs(OUTFIT_SLOTS) do
        local want = snap[slot]
        local cur = GetInventoryItemID("player", slot)
        if want and cur ~= want and FishingGearManager.isItemInPlayerBags(want) then
            equipTargetItemSlot(want, slot)
            restored = true
        end
    end
    if restored then FishingGearManager.rememberOutfit(nil) end
    return restored
end

function ns:EquipBestPole()
    local setName = ns.settings and ns.settings.fishingEquipmentSet
    if type(setName) == "string" and setName ~= "" and not ns:HasPole() then
        if FishingGearManager.equipEquipmentSetByName(setName) then
            swapNote(function() return string.format("%s (%s)", setName, L["낚싯대 / 평소 무기"]) end, nil, true)
            return
        end
    end
    local bagID, bagBonus = FishingGearManager.resolveBestPoleInBags()
    local worn = GetInventoryItemID("player", 16)
    if ns:HasPole() then

        if bagID and bagBonus > FishingGearManager.resolvePoleBonus(worn) then
            equipTargetItemSlot(bagID, 16)
            swapNote(function() return L["더 좋은 낚싯대로 바꿨어요: "] .. ns:ItemName(bagID) end, { bagID })
        elseif FishingGearManager.poleInMainHand() then
            ns:EquipWeapons()
        end
        return
    end
    if not bagID then
        ns:Print(L["가방에 낚싯대가 없어요."])
        return
    end
    local worn = FishingGearManager.wornWeapons()
    FishingGearManager.rememberWeapons(worn)
    equipTargetItemSlot(bagID, 16)
    if worn[16] then
        swapNote(function()
            return string.format(L["%s → %s (낚시 +%d)"], FishingGearManager.weaponSetText(worn), FishingGearManager.itemText(bagID), bagBonus)
        end, { worn[16], worn[17], bagID }, true)
    else
        swapNote(function() return string.format(L["%s 착용 (낚시 +%d)"], FishingGearManager.itemText(bagID), bagBonus) end, { bagID }, true)
    end
end

function ns:EquipWeapons()
    if FishingGearManager.restoreOutfit() then
        FishingGearManager.rememberWeapons(nil)
        return true
    end
    local saved = FishingGearManager.savedWeapons()
    local pole = GetInventoryItemID("player", 16)
    if FishingGearManager.equipWeaponSet(saved) then
        swapNote(function() return string.format(L["%s 벗고 원래 장비 %s 착용"], FishingGearManager.itemText(pole), FishingGearManager.weaponSetText(saved)) end,
            { pole, saved and saved[16], saved and saved[17] })
        return true
    end
    ns:Print(L["돌아갈 무기를 가방에서 찾지 못했어요."])
    return false
end

function ns:StopFishing()
    local stateFlag = ns:Session()
    if stateFlag and stateFlag.catches > 0 then
        local dur = math.max(0, stateFlag.last - stateFlag.start)
        ns:Print(L["낚시를 마쳤어요. 이번 세션: %d마리 · %s"]:format(stateFlag.catches, ns:FormatDuration(dur)))
    end
    if ns.SoundBoost and ns.SoundBoost.RestoreBgSound then
        ns.SoundBoost.RestoreBgSound()
    end
    ns:EndSession()
    if FishingGearManager.poleInMainHand() then ns:EquipWeapons() end
end
