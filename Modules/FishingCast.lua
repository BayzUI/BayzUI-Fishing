local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local DoubleClickCastEngine = ns.DoubleClickCastEngine or {}
local L = ns.L
ns.DoubleClickCastEngine = DoubleClickCastEngine

local FISHING_IDS = { 131474, 7620, 7731, 7732, 18248 }
local FISHING_SET = {}
for _, entityID in ipairs(FISHING_IDS) do FISHING_SET[entityID] = true end

local ownerFrame = CreateFrame("Frame", "BayzUI_FishingBindingOwner")
local castButton = CreateFrame("Button", "BayzUI_FishingCastButton", UIParent, "SecureActionButtonTemplate")
castButton:SetAttribute("type", "macro")
castButton:Hide()

local clickDirectionPending
function DoubleClickCastEngine.refreshClickDirection()
    if InCombatLockdown() then
        clickDirectionPending = true
        return
    end
    clickDirectionPending = nil
    local isCallOk, useKeyDown = false, nil
    if C_CVar and C_CVar.GetCVarBool then
        isCallOk, useKeyDown = pcall(C_CVar.GetCVarBool, "ActionButtonUseKeyDown")
    end
    castButton:RegisterForClicks((isCallOk and useKeyDown) and "AnyDown" or "AnyUp")
end
DoubleClickCastEngine.refreshClickDirection()

local mode, boundKey, lastMacro
local channeling = false

local moving = false

local function getSpellName(spellID)
    if not spellID then return nil end
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spellID)
    end
    if GetSpellInfo then
        return (GetSpellInfo(spellID))
    end
    return nil
end

function DoubleClickCastEngine.resolveFishingSpellName()
    for _, entityID in ipairs(FISHING_IDS) do
        if IsPlayerSpell(entityID) then
            return getSpellName(entityID)
        end
    end
    return getSpellName(7620)
end

function DoubleClickCastEngine.hasFishingSpell(spellID)
    spellID = ns.CoerceSafeNumber(spellID)
    if spellID and FISHING_SET[spellID] then return true end
    local displayName = spellID and getSpellName(spellID)
    return displayName ~= nil and displayName == DoubleClickCastEngine.resolveFishingSpellName()
end

ns.IsFishingSpell = DoubleClickCastEngine.hasFishingSpell

function DoubleClickCastEngine.hasPole(itemID)
    if not ns.CoerceSafeNumber(itemID) then return false end
    local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local _, _, _, _, _, classID, subClassID = ns.UnwrapSafeValue(instant, itemID)
    classID, subClassID = ns.CoerceSafeNumber(classID), ns.CoerceSafeNumber(subClassID)

    return (classID == 2 and subClassID == 20) or (classID == 19 and subClassID == 10)
end

function DoubleClickCastEngine.containsPole()
    return DoubleClickCastEngine.hasPole(ns.UnwrapSafeValue(GetInventoryItemID, "player", 16))
        or DoubleClickCastEngine.hasPole(ns.UnwrapSafeValue(GetInventoryItemID, "player", 28))
end

function ns:HasPole() return DoubleClickCastEngine.containsPole() end

local CLAMS = { 5523, 5524, 7973 }
local CLAM_SET = {}
for _, itemID in ipairs(CLAMS) do CLAM_SET[itemID] = true end

local CLAM_CONTENTS = { [5503] = true, [5504] = true, [7974] = true, [5498] = true, [5500] = true, [7971] = true, [13926] = true }

local CLAM_FREE_SLOTS = 2
local CLAM_OPEN_DELAY = 0.08
local CLAM_OPEN_TIMEOUT = 1.5
local FISHING_LOOT_GRACE = 2

local ITEM_MOVING_FRAMES = { "MerchantFrame", "BankFrame", "MailFrame", "TradeFrame", "AuctionHouseFrame", "AuctionFrame", "GuildBankFrame" }

local clamOpenTimer = false
local clamBagsFullTold = false
local caughtClams = {}
local catchSlots, landedClams = {}, {}
local fishingStock, fishingLootAt
local clamContentsHandled = false
local directClamAttempt, directClamFailed, lastClamUseAt
local retryClamID
local keyClam, keyFood

local tradeWindows = {}

local function clamBagCount(itemID)
    local countFn = (C_Item and C_Item.GetItemCount) or GetItemCount
    return ns.CoerceSafeNumber(ns.UnwrapSafeValue(countFn, itemID))
end

local function hasRecentFishingLoot()
    return fishingStock and fishingLootAt and GetTime() - fishingLootAt <= FISHING_LOOT_GRACE
end

local function syncCaughtClams()
    local useFishingStock = hasRecentFishingLoot()
    if not useFishingStock and not next(caughtClams) and not next(landedClams) then return end
    for _, itemID in ipairs(CLAMS) do
        local entry = caughtClams[itemID]
        local landed = landedClams[itemID] or 0
        local beforeCatch = useFishingStock and fishingStock[itemID]
        if entry or landed > 0 or beforeCatch then
            local owned = clamBagCount(itemID)
            if owned then

                if beforeCatch then
                    landed = math.max(0, owned - beforeCatch)
                    fishingStock[itemID] = owned
                end
                local previous = entry and entry.owned or beforeCatch or 0
                local removed = math.max(0, previous + landed - owned)
                local eligible = (entry and entry.eligible or 0) + landed - removed
                caughtClams[itemID] = eligible > 0 and owned > 0 and { eligible = math.min(eligible, owned), owned = owned } or nil
                landedClams[itemID] = nil
            end
        end
    end
end

function DoubleClickCastEngine.freeBagSlots()
    if not (C_Container and C_Container.GetContainerNumFreeSlots) then return 0 end
    local free = 0
    for bag = 0, 4 do
        local isCallOk, slots, bagFamily = pcall(C_Container.GetContainerNumFreeSlots, bag)
        slots, bagFamily = ns.CoerceSafeNumber(slots), ns.CoerceSafeNumber(bagFamily)
        if isCallOk and slots and (bagFamily == nil or bagFamily == 0) then free = free + slots end
    end
    return free
end

function DoubleClickCastEngine.findClam()
    if not next(caughtClams) then return nil end
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then return nil end
    for bag = 0, 4 do
        local _, numSlots = pcall(C_Container.GetContainerNumSlots, bag)
        for slot = 1, ns.CoerceSafeNumber(numSlots) or 0 do
            local isCallOk, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
            local itemID = isCallOk and type(info) == "table" and ns.CoerceSafeNumber(info.itemID)
            if itemID and caughtClams[itemID] then
                if ns.IsReadableValue(info.isLocked) and info.isLocked == false then return bag, slot, itemID end
            end
        end
    end
    return nil
end

function DoubleClickCastEngine.resolveClam()
    if not (ns.settings and ns.settings.autoClam) then return nil end
    local bag, slot, itemID = DoubleClickCastEngine.findClam()
    if not bag then return nil end
    if DoubleClickCastEngine.freeBagSlots() < CLAM_FREE_SLOTS then
        if not clamBagsFullTold then
            clamBagsFullTold = true
            ns:Print(L["가방 빈칸이 2칸보다 적어서 조개를 열지 않았어요."])
        end
        return nil
    end
    clamBagsFullTold = false
    return bag, slot, itemID
end

local TRADE_INTERACTIONS = { "Merchant", "Banker", "MailInfo", "Auctioneer", "GuildBanker", "TradePartner" }

function DoubleClickCastEngine.itemWindowOpen()
    if next(tradeWindows) then return true end
    for _, frameName in ipairs(ITEM_MOVING_FRAMES) do
        local frame = _G[frameName]
        if type(frame) == "table" and frame.IsShown and frame:IsShown() then return true end
    end

    local pim = C_PlayerInteractionManager
    local types = Enum and Enum.PlayerInteractionType
    if pim and type(pim.IsInteractingWithNpcOfType) == "function" and types then
        for _, name in ipairs(TRADE_INTERACTIONS) do
            local kind = types[name]
            if kind then
                local ok, open = pcall(pim.IsInteractingWithNpcOfType, kind)
                if ok and issecretvalue and issecretvalue(open) then return true end
                if ok and open == true then return true end
            end
        end
    end
    return false
end

function DoubleClickCastEngine.directClamBlocked()
    return directClamFailed or not (C_Container and C_Container.UseContainerItem)
        or (ns.db and ns.db.clamOpenBlocked == (select(2, GetBuildInfo())))
end

local function clamUseReady()
    if InCombatLockdown() or channeling or clamContentsHandled or DoubleClickCastEngine.itemWindowOpen() then return false end
    local castName = ns.UnwrapSafeValue(UnitCastingInfo, "player")
    local channelName = ns.UnwrapSafeValue(UnitChannelInfo, "player")
    local targeting = ns.UnwrapSafeValue(SpellIsTargeting)
    local hasItem = ns.UnwrapSafeValue(CursorHasItem)
    return type(castName) == "nil" and type(channelName) == "nil"
        and not (ns.IsReadableValue(targeting) and targeting == true)
        and not (ns.IsReadableValue(hasItem) and hasItem == true)
        and (ns.CoerceSafeNumber(ns.UnwrapSafeValue(GetNumLootItems)) or 0) == 0
end

local function useClamKey()
    directClamAttempt = nil
    directClamFailed = true
    DoubleClickCastEngine.refreshActiveView()
    if ns.settings.oneButton then
        ns:Print(L["조개를 열려면 원버튼 낚시 키를 누르세요. 한 번에 하나씩 엽니다."])
    end
end

function DoubleClickCastEngine.openClamNow()
    clamOpenTimer = false
    syncCaughtClams()
    if not (ns.settings and ns.settings.autoClam) or not ns.db then return end
    DoubleClickCastEngine.refreshActiveView()
    if directClamAttempt or DoubleClickCastEngine.directClamBlocked() then return end
    if not DoubleClickCastEngine.containsPole() or not clamUseReady() then return end
    local bag, slot, itemID = DoubleClickCastEngine.resolveClam()
    if not bag then return end
    local attempt = { itemID = itemID, owned = clamBagCount(itemID) }
    directClamAttempt = attempt
    lastClamUseAt = GetTime()
    if not pcall(C_Container.UseContainerItem, bag, slot) then
        if directClamAttempt == attempt then useClamKey() end
        return
    end
    C_Timer.After(CLAM_OPEN_TIMEOUT, function()
        if directClamAttempt ~= attempt then return end
        directClamAttempt = nil
        local owned = clamBagCount(attempt.itemID)
        if owned and attempt.owned and owned < attempt.owned then
            retryClamID = nil
            DoubleClickCastEngine.scheduleClamOpen()
        elseif ns.settings.autoClam and DoubleClickCastEngine.containsPole() and clamUseReady() then
            if retryClamID == attempt.itemID then
                useClamKey()
            else
                retryClamID = attempt.itemID
                DoubleClickCastEngine.scheduleClamOpen()
            end
        end
    end)
end

function DoubleClickCastEngine.scheduleClamOpen(delay)
    if clamOpenTimer or not (ns.settings and ns.settings.autoClam) then return end
    if not next(caughtClams) and not next(landedClams) and not hasRecentFishingLoot() then return end
    clamOpenTimer = true
    C_Timer.After(delay or CLAM_OPEN_DELAY, DoubleClickCastEngine.openClamNow)
end

function DoubleClickCastEngine.isClamLoot()
    local numItems = ns.CoerceSafeNumber(ns.UnwrapSafeValue(GetNumLootItems)) or 0
    if numItems == 0 then return false end
    local onlyContents = true
    for slot = 1, numItems do
        local guid = ns.CoerceSafeString(ns.UnwrapSafeValue(GetLootSourceInfo, slot))
        if guid and guid:match("^Item%-") and C_Item and C_Item.GetItemIDByGUID then
            local sourceID = ns.CoerceSafeNumber(ns.UnwrapSafeValue(C_Item.GetItemIDByGUID, guid))
            if sourceID and CLAM_SET[sourceID] then return true end
        end
        local link = ns.CoerceSafeString(ns.UnwrapSafeValue(GetLootSlotLink, slot))
        local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
        local itemID = link and ns.CoerceSafeNumber(ns.UnwrapSafeValue(instant, link))
        if not (itemID and CLAM_CONTENTS[itemID]) then onlyContents = false end
    end
    return onlyContents and lastClamUseAt and GetTime() - lastClamUseAt <= 5
end

function DoubleClickCastEngine.assembleMacro()
    keyClam, keyFood = nil, nil
    if ns.settings.autoClam and (directClamAttempt or clamContentsHandled) then return "" end
    if next(caughtClams) and clamUseReady() then
        local _, _, itemID = DoubleClickCastEngine.resolveClam()
        if itemID then
            if DoubleClickCastEngine.directClamBlocked() then
                keyClam = itemID
                return "/use item:" .. itemID
            end

            DoubleClickCastEngine.scheduleClamOpen()
            return ""
        end
    end
    if DoubleClickCastEngine.eatingFishingFood() then return "" end
    local lure = DoubleClickCastEngine.selectLure()
    if lure then
        return "/use item:" .. lure.id .. "\n/use 16"
    end
    local food = DoubleClickCastEngine.selectFishingFood()
    if food then
        keyFood = food
        return "/use item:" .. food.id
    end
    local displayName = DoubleClickCastEngine.resolveFishingSpellName()
    if displayName then return "/cast " .. displayName end
    return ""
end

castButton:SetScript("PreClick", function()
    if keyClam and not InCombatLockdown() then lastClamUseAt = GetTime() end
    if keyFood and not InCombatLockdown() then
        DoubleClickCastEngine.noteFishingFoodUsed(keyFood)
        for _, delay in ipairs({ 0.1, 2.2, 11.7 }) do
            C_Timer.After(delay, function() DoubleClickCastEngine.refreshActiveView() end)
        end
    end
end)

local foodBuffSeen
ns:SubscribeAddonEvent("UNIT_AURA", function(unit)
    if ns.CoerceSafeString(unit) ~= "player" or InCombatLockdown() then return end
    if not (ns.settings and ns.settings.autoFishFood) then return end
    local active = DoubleClickCastEngine.fishingFoodActive()
    if active == foodBuffSeen then return end
    foodBuffSeen = active
    DoubleClickCastEngine.refreshActiveView()
end)

function DoubleClickCastEngine.assignMode(newMode)
    if InCombatLockdown() then return end
    local lookupKey = ns.settings and ns.settings.key or "SPACE"
    if newMode == mode and (not newMode or lookupKey == boundKey) then return end
    ClearOverrideBindings(ownerFrame)
    if newMode == "cast" then
        SetOverrideBindingClick(ownerFrame, true, lookupKey, "BayzUI_FishingCastButton", "LeftButton")
    elseif newMode == "interact" then
        SetOverrideBinding(ownerFrame, true, lookupKey, "INTERACTTARGET")
    elseif newMode == "mouseover" then

        SetOverrideBinding(ownerFrame, true, lookupKey, "INTERACTMOUSEOVER")
    end
    mode, boundKey = newMode, newMode and lookupKey
end

local BOBBER_OBJECT_ID = 35591

function DoubleClickCastEngine.resolveGameObjectID(guid)
    guid = ns.CoerceSafeString(guid)
    if not guid then return nil end
    return tonumber(guid:match("^GameObject%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)%-"))
end

function DoubleClickCastEngine.resolveBobberTargeted(softTargetGUID)
    local guid = softTargetGUID
    if guid == nil then guid = ns.UnwrapSafeValue(UnitGUID, "softinteract") end
    return DoubleClickCastEngine.resolveGameObjectID(guid) == BOBBER_OBJECT_ID
end

ns.bobberFound = nil

function DoubleClickCastEngine.refreshWithSoftTarget(softTargetGUID)
    if not ns.settings or InCombatLockdown() then return end
    if not ns.settings.oneButton or not DoubleClickCastEngine.containsPole() then
        DoubleClickCastEngine.assignMode(nil)
        return
    end
    if channeling then
        ns.bobberFound = DoubleClickCastEngine.resolveBobberTargeted(softTargetGUID)
        DoubleClickCastEngine.assignMode(ns.bobberFound and "interact" or "mouseover")
    elseif moving then
        ns.bobberFound = nil
        DoubleClickCastEngine.assignMode(nil)
    else
        ns.bobberFound = nil
        local macro = DoubleClickCastEngine.assembleMacro()
        if lastMacro ~= macro then
            castButton:SetAttribute("macrotext", macro)
            lastMacro = macro
        end
        DoubleClickCastEngine.assignMode("cast")
    end
end

function DoubleClickCastEngine.refreshActiveView()
    DoubleClickCastEngine.refreshWithSoftTarget(nil)
end
ns.RefreshFishing = DoubleClickCastEngine.refreshActiveView

function DoubleClickCastEngine.assignCVarSafe(displayName, value)
    pcall(function()
        if GetCVar(displayName) ~= nil and GetCVar(displayName) ~= tostring(value) then SetCVar(displayName, value) end
    end)
end

local SOFT_INTERACT_CVARS = {
    { name = "SoftTargetInteract", value = 3, option = "setSoftInteract" },
    { name = "SoftTargetInteractRange", value = 30, option = "expandInteract" },
    { name = "SoftTargetInteractArc", value = 2, option = "expandInteract" },
    { name = "SoftTargetInteractRangeIsHard", value = 0, option = "expandInteract" },
}
local cvarsFallback = {}
function DoubleClickCastEngine.cvarsBeforePole()
    if not ns.db then return cvarsFallback end
    ns.db.cvarsBeforePole = type(ns.db.cvarsBeforePole) == "table" and ns.db.cvarsBeforePole or {}
    return ns.db.cvarsBeforePole
end

local function softTargetGuard()
    local g = rawget(_G, "BayzUI_SoftTargetGuard")
    if type(g) ~= "table" then
        g = { owners = {}, baseline = {} }
        _G.BayzUI_SoftTargetGuard = g
    end
    if type(g.owners) ~= "table" then g.owners = {} end
    if type(g.baseline) ~= "table" then g.baseline = {} end
    return g
end

local function otherSoftTargetClaim(guard, name)
    for owner, claims in pairs(guard.owners) do
        if owner ~= "fishing" and type(claims) == "table" and claims[name] ~= nil then
            return claims[name]
        end
    end
    return nil
end

local LOGIN_QUIET = 25
local loadedAt = GetTime and GetTime() or 0
local function afterLogin(fn)
    local wait = LOGIN_QUIET - ((GetTime and GetTime() or 0) - loadedAt)
    if wait > 0 and C_Timer and C_Timer.After then C_Timer.After(wait, fn) else fn() end
end

function DoubleClickCastEngine.commitSoftInteract(forceRestore)
    if InCombatLockdown() and not forceRestore then
        DoubleClickCastEngine.softInteractPending = true
        return
    end
    DoubleClickCastEngine.softInteractPending = nil
    local cvarsBeforePole = DoubleClickCastEngine.cvarsBeforePole()
    local guard = softTargetGuard()
    if type(guard.owners.fishing) ~= "table" then guard.owners.fishing = {} end
    local claims = guard.owners.fishing
    local active = not forceRestore and ns.settings and ns.settings.setSoftInteract and DoubleClickCastEngine.containsPole()
    local applied, restored = false, false
    for _, cv in ipairs(SOFT_INTERACT_CVARS) do
        local wanted = active and ns.settings[cv.option]
        local okRead, current = pcall(GetCVar, cv.name)
        if guard.baseline[cv.name] == nil and cvarsBeforePole[cv.name] ~= nil then
            guard.baseline[cv.name] = cvarsBeforePole[cv.name]
        end
        if okRead and current ~= nil then
            if wanted then
                local wantStr = tostring(cv.value)
                claims[cv.name] = wantStr
                if guard.baseline[cv.name] == nil then guard.baseline[cv.name] = current end
                if cvarsBeforePole[cv.name] == nil then cvarsBeforePole[cv.name] = guard.baseline[cv.name] end
                if current ~= wantStr then applied = true end
                DoubleClickCastEngine.assignCVarSafe(cv.name, cv.value)
            else
                claims[cv.name] = nil
                local otherClaim = otherSoftTargetClaim(guard, cv.name)
                if otherClaim ~= nil then
                    if current ~= tostring(otherClaim) then
                        DoubleClickCastEngine.assignCVarSafe(cv.name, otherClaim)
                    end
                    cvarsBeforePole[cv.name] = nil
                elseif cvarsBeforePole[cv.name] ~= nil or guard.baseline[cv.name] ~= nil then
                    local baseVal = guard.baseline[cv.name] or cvarsBeforePole[cv.name]
                    if baseVal ~= nil then
                        if current ~= tostring(baseVal) then restored = true end
                        DoubleClickCastEngine.assignCVarSafe(cv.name, baseVal)
                    end
                    cvarsBeforePole[cv.name] = nil
                    guard.baseline[cv.name] = nil
                end
            end
        elseif not wanted then
            claims[cv.name] = nil
        end
    end
    if forceRestore then return end

    local widened = next(cvarsBeforePole) ~= nil
    if widened and (applied or not DoubleClickCastEngine.softInteractAnnounced) then
        DoubleClickCastEngine.softInteractAnnounced = true
        afterLogin(function()

            if next(DoubleClickCastEngine.cvarsBeforePole()) == nil then return end

            if ns.SwapNote then
                ns.SwapNote(L["상호작용 설정을 낚시용으로 바꿈"], nil, true)
            elseif not (ns.settings and ns.settings.swapMessages == false) then
                ns:Print(L["낚싯대를 착용해서 찌를 잘 인식하도록 상호작용 설정을 바꿨어요. 낚시를 마치면 원래대로 돌아갑니다."])
            end
        end)
    elseif restored then
        DoubleClickCastEngine.softInteractAnnounced = nil
        if not (ns.settings and ns.settings.swapMessages == false) then
            afterLogin(function() ns:Print(L["상호작용 설정을 낚싯대 착용 전 값으로 되돌렸어요."]) end)
        end
    end
end

ns:SubscribeAddonEvent("PLAYER_EQUIPMENT_CHANGED", function(slot)
    if slot == 16 or slot == 28 or slot == nil then DoubleClickCastEngine.commitSoftInteract() end
end)

ns:SubscribeAddonEvent("PLAYER_LOGOUT", function() DoubleClickCastEngine.commitSoftInteract(true) end)

ns:SubscribeAddonEvent("AM_DB_READY", function()
    ns:SubscribeAddonEvent("PLAYER_ENTERING_WORLD", function()
        DoubleClickCastEngine.commitSoftInteract()
        DoubleClickCastEngine.refreshActiveView()
    end)
end)

ns:SubscribeAddonEvent("AM_SETTINGS_CHANGED", function(lookupKey)
    if lookupKey == "setSoftInteract" or lookupKey == "expandInteract" then DoubleClickCastEngine.commitSoftInteract() end
    if lookupKey == "key" then
        DoubleClickCastEngine.assignMode(nil)
    end
    DoubleClickCastEngine.refreshActiveView()
end)

ns:SubscribeAddonEvent("PLAYER_EQUIPMENT_CHANGED", DoubleClickCastEngine.refreshActiveView)
ns:SubscribeAddonEvent("UNIT_INVENTORY_CHANGED", function(unit) if unit == "player" then DoubleClickCastEngine.refreshActiveView() end end)
ns:SubscribeAddonEvent("CVAR_UPDATE", function(cvarName)
    cvarName = ns.CoerceSafeString(cvarName)
    if cvarName and cvarName:lower() == "actionbuttonusekeydown" then DoubleClickCastEngine.refreshClickDirection() end
end)
ns:SubscribeAddonEvent("PLAYER_REGEN_ENABLED", function()
    if clickDirectionPending then DoubleClickCastEngine.refreshClickDirection() end
    if DoubleClickCastEngine.softInteractPending then DoubleClickCastEngine.commitSoftInteract() end
    DoubleClickCastEngine.refreshActiveView()
end)

local dblOwner = CreateFrame("Frame", "BayzUI_FishingDblClickOwner")
local dblArmed, dblTimer = false, nil
local DBL_WINDOW = 0.35

function DoubleClickCastEngine.disarmDoubleClick()
    if dblTimer then
        if dblTimer.Cancel then pcall(dblTimer.Cancel, dblTimer) end
        dblTimer = nil
    end
    if not dblArmed then return end
    dblArmed = false
    if not (InCombatLockdown and InCombatLockdown()) and ClearOverrideBindings then
        pcall(ClearOverrideBindings, dblOwner)
    end
end

function DoubleClickCastEngine.onWorldMouseDown(button)
    if button ~= "RightButton" then return end
    if not (ns.settings and ns.settings.doubleRightClick) then return end
    if (InCombatLockdown and InCombatLockdown()) or moving or channeling then return end
    if not DoubleClickCastEngine.containsPole() then return end
    if dblArmed then
        DoubleClickCastEngine.disarmDoubleClick()
        return
    end
    local macro = DoubleClickCastEngine.assembleMacro()
    if not macro or macro == "" then return end
    castButton:SetAttribute("macrotext", macro)
    lastMacro = macro
    dblArmed = true
    if SetOverrideBindingClick then
        pcall(SetOverrideBindingClick, dblOwner, true, "BUTTON2", "BayzUI_FishingCastButton", "LeftButton")
    end
    if C_Timer and C_Timer.NewTimer then
        dblTimer = C_Timer.NewTimer(DBL_WINDOW, function() DoubleClickCastEngine.disarmDoubleClick() end)
    end
end

if WorldFrame and WorldFrame.HookScript then
    pcall(WorldFrame.HookScript, WorldFrame, "OnMouseDown", function(_, btn)
        DoubleClickCastEngine.onWorldMouseDown(btn)
    end)
end

ns:SubscribeAddonEvent("PLAYER_REGEN_DISABLED", function()
    DoubleClickCastEngine.disarmDoubleClick()

    if not InCombatLockdown() then DoubleClickCastEngine.assignMode(nil) end
end)

ns:SubscribeAddonEvent("PLAYER_STARTED_MOVING", function()
    moving = true
    DoubleClickCastEngine.disarmDoubleClick()
    DoubleClickCastEngine.refreshActiveView()
end)
ns:SubscribeAddonEvent("PLAYER_STOPPED_MOVING", function()
    moving = false
    DoubleClickCastEngine.refreshActiveView()
end)

function DoubleClickCastEngine.refreshBobber(softTargetGUID)
    local before = ns.bobberFound
    DoubleClickCastEngine.refreshWithSoftTarget(softTargetGUID)
    if before ~= ns.bobberFound then ns:PublishAddonEvent("AM_BOBBER_CHANGED") end
end

local softInteractFrame = CreateFrame("Frame")
local softInteractEventOk = pcall(softInteractFrame.RegisterEvent, softInteractFrame, "PLAYER_SOFT_INTERACT_CHANGED")
softInteractFrame:SetScript("OnEvent", function(_, _, _, newTargetGUID)
    if not channeling then return end
    DoubleClickCastEngine.refreshBobber(newTargetGUID)
end)

local watcher = CreateFrame("Frame")
local elapsedAcc = 0
watcher:Hide()
watcher:SetScript("OnUpdate", function(self, dt)
    elapsedAcc = elapsedAcc + dt
    if elapsedAcc < 0.15 then return end
    elapsedAcc = 0
    if not channeling then self:Hide() return end
    DoubleClickCastEngine.refreshBobber(nil)
end)

ns:SubscribeAddonEvent("UNIT_SPELLCAST_CHANNEL_START", function(unit, _, spellID)
    if ns.CoerceSafeString(unit) ~= "player" or not DoubleClickCastEngine.hasFishingSpell(spellID) then return end
    syncCaughtClams()
    fishingStock, fishingLootAt = {}, nil
    for _, itemID in ipairs(CLAMS) do fishingStock[itemID] = clamBagCount(itemID) end
    channeling = true
    DoubleClickCastEngine.refreshActiveView()
    if not softInteractEventOk then
        elapsedAcc = 0
        watcher:Show()
    end
    ns:PublishAddonEvent("AM_BOBBER_CHANGED")
end)

ns:SubscribeAddonEvent("UNIT_SPELLCAST_CHANNEL_STOP", function(unit, _, spellID)
    if ns.CoerceSafeString(unit) ~= "player" or not channeling then return end
    channeling = false
    DoubleClickCastEngine.refreshActiveView()
    ns:PublishAddonEvent("AM_BOBBER_CHANGED")
end)

local function queueClam() DoubleClickCastEngine.scheduleClamOpen() end
for _, eventName in ipairs({ "PLAYER_REGEN_ENABLED", "PLAYER_EQUIPMENT_CHANGED", "CURSOR_CHANGED", "CURRENT_SPELL_CAST_CHANGED", "ITEM_LOCK_CHANGED" }) do
    ns:SubscribeAddonEvent(eventName, queueClam)
end
ns:SubscribeAddonEvent("BAG_UPDATE_DELAYED", function()
    syncCaughtClams()
    if directClamAttempt and directClamAttempt.owned then
        local owned = clamBagCount(directClamAttempt.itemID)
        if owned and owned < directClamAttempt.owned then
            directClamAttempt, retryClamID = nil, nil
        end
    end
    DoubleClickCastEngine.refreshActiveView()
    queueClam()
end)
local TRADE_CLOSE = { MERCHANT_CLOSED = "merchant", BANKFRAME_CLOSED = "bank", MAIL_CLOSED = "mail", TRADE_CLOSED = "trade",
    AUCTION_HOUSE_CLOSED = "auction", GUILDBANKFRAME_CLOSED = "guildbank" }
for eventName, key in pairs(TRADE_CLOSE) do
    ns:SubscribeAddonEvent(eventName, function()
        tradeWindows[key] = nil
        queueClam()
    end)
end
ns:SubscribeAddonEvent("PLAYER_ENTERING_WORLD", function()
    wipe(tradeWindows)
    local guid = ns.CoerceSafeString(ns.UnwrapSafeValue(UnitGUID, "player"))
    if guid and ns.db then
        ns.db.caughtClams = ns.db.caughtClams or {}
        ns.db.caughtClams[guid] = ns.db.caughtClams[guid] or caughtClams
        caughtClams = ns.db.caughtClams[guid]
    end
    syncCaughtClams()
    queueClam()
end)
for _, eventName in ipairs({ "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_STOP" }) do
    ns:SubscribeAddonEvent(eventName, function(unit)
        if ns.CoerceSafeString(unit) == "player" then queueClam() end
    end)
end
ns:SubscribeAddonEvent("AM_SETTINGS_CHANGED", function(lookupKey)
    if lookupKey == "autoClam" then queueClam() end
end)

local TRADE_OPEN = { MERCHANT_SHOW = "merchant", BANKFRAME_OPENED = "bank", MAIL_SHOW = "mail", TRADE_SHOW = "trade",
    AUCTION_HOUSE_SHOW = "auction", GUILDBANKFRAME_OPENED = "guildbank" }
for eventName, key in pairs(TRADE_OPEN) do
    ns:SubscribeAddonEvent(eventName, function()
        tradeWindows[key] = true
        DoubleClickCastEngine.refreshActiveView()
        C_Timer.After(0.1, DoubleClickCastEngine.refreshActiveView)
    end)
end

local function onClamLoot(isAutoLoot)
    local fishingLoot = ns.UnwrapSafeValue(IsFishingLoot)
    if ns.IsReadableValue(fishingLoot) and fishingLoot == true then
        fishingLootAt = GetTime()
        for slot = 1, (ns.CoerceSafeNumber(ns.UnwrapSafeValue(GetNumLootItems)) or 0) do
            local link = ns.CoerceSafeString(ns.UnwrapSafeValue(GetLootSlotLink, slot))
            local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
            local itemID = link and ns.CoerceSafeNumber(ns.UnwrapSafeValue(instant, link))
            if itemID and CLAM_SET[itemID] and catchSlots[slot] == nil then
                local _, _, quantity = ns.UnwrapSafeValue(GetLootSlotInfo, slot)
                catchSlots[slot] = { itemID = itemID, quantity = math.max(1, ns.CoerceSafeNumber(quantity) or 1) }
            end
        end
        return
    end
    if clamContentsHandled or not (ns.settings and ns.settings.autoClam) then return end
    if not DoubleClickCastEngine.isClamLoot() then return end
    directClamAttempt, lastClamUseAt, retryClamID = nil, nil, nil
    clamContentsHandled = true
    if ns.IsReadableValue(isAutoLoot) and isAutoLoot == true then return end
    for slot = (ns.CoerceSafeNumber(ns.UnwrapSafeValue(GetNumLootItems)) or 0), 1, -1 do
        LootSlot(slot)
    end
end
ns:SubscribeAddonEvent("LOOT_READY", onClamLoot)
ns:SubscribeAddonEvent("LOOT_OPENED", onClamLoot)
ns:SubscribeAddonEvent("LOOT_SLOT_CLEARED", function(slot)
    slot = ns.CoerceSafeNumber(slot)
    local catch = slot and catchSlots[slot]
    if not catch then return end
    catchSlots[slot] = false
    landedClams[catch.itemID] = (landedClams[catch.itemID] or 0) + catch.quantity
end)
ns:SubscribeAddonEvent("LOOT_CLOSED", function()
    wipe(catchSlots)
    clamContentsHandled = false
    if hasRecentFishingLoot() then syncCaughtClams() end
    DoubleClickCastEngine.refreshActiveView()
    queueClam()
end)

local clamBlockFrame = CreateFrame("Frame")
pcall(clamBlockFrame.RegisterEvent, clamBlockFrame, "ADDON_ACTION_BLOCKED")
pcall(clamBlockFrame.RegisterEvent, clamBlockFrame, "ADDON_ACTION_FORBIDDEN")
clamBlockFrame:SetScript("OnEvent", function(_, _, addonName, functionName)
    if not directClamAttempt or ns.CoerceSafeString(addonName) ~= ADDON then return end
    functionName = ns.CoerceSafeString(functionName)
    if functionName and functionName:find("UseContainerItem", 1, true) then
        ns.db.clamOpenBlocked = (select(2, GetBuildInfo()))
        useClamKey()
    end
end)

function DoubleClickCastEngine.queueBagClams()
    if not (ns.settings and ns.settings.autoClam) then
        ns:Print(L["설정에서 ‘낚은 조개 바로 열기’를 켜세요."])
        return
    end
    syncCaughtClams()
    local queued = 0
    for _, itemID in ipairs(CLAMS) do
        local owned = clamBagCount(itemID)
        if owned and owned > 0 then
            caughtClams[itemID] = { eligible = owned, owned = owned }
            queued = queued + owned
        end
    end
    ns:Print(L["가방에서 열 조개 %d개를 등록했어요."]:format(queued))
    DoubleClickCastEngine.refreshActiveView()
    queueClam()
end
