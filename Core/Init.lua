local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local CoreBootstrap = ns.CoreBootstrap or {}
ns.CoreBootstrap = CoreBootstrap
local L = ns.L

ns.name = "BayzUI - Fishing"

local DEFAULTS = {
    oneButton = true,
    key = "SPACE",
    doubleRightClick = false,
    autoLure = true,
    autoFishFood = false,
    autoClam = true,
    fishingEquipmentSet = "",
    showPins = true,
    setSoftInteract = true,
    combatSwap = true,
    reequipPole = true,
    swapMessages = true,
    showHUD = true,
    showGoldHUD = true,
    hudScale = 1.0,
    hudAlpha = 0.96,
    pinScale = 1.0,
    sessionIdle = 15,
    newFishAlert = true,
    autoLoot = true,
    expandInteract = true,
    soundBoost = true,
    soundQuiet = false,
    soundBoostVolume = 1.0,
    minimapButton = true,
    mapButton = true,
    mapButtonAutoAlign = true,
    showPools = true,
    showExpected = true,
    showLegend = true,
    itemTooltip = true,
    language = "auto",
    legendCollapsed = true,
    shareCatches = true,
    receiveShared = true,
    showShared = true,
    minimapAngle = 200,
}

local containerFrame = CreateFrame("Frame")
local EVENT_DISPATCH_TABLE = {}

local PLAYER_UNIT_EVENTS = {
    UNIT_SPELLCAST_CHANNEL_START = true,
    UNIT_SPELLCAST_CHANNEL_STOP = true,
    UNIT_SPELLCAST_STOP = true,
    UNIT_INVENTORY_CHANGED = true,
    UNIT_AURA = true,
}

function ns:SubscribeAddonEvent(event, fn)
    if not EVENT_DISPATCH_TABLE[event] then
        EVENT_DISPATCH_TABLE[event] = {}
        if not event:match("^AM_") then
            if PLAYER_UNIT_EVENTS[event] and type(containerFrame.RegisterUnitEvent) == "function" then
                pcall(containerFrame.RegisterUnitEvent, containerFrame, event, "player")
            else
                pcall(containerFrame.RegisterEvent, containerFrame, event)
            end
        end
    end
    table.insert(EVENT_DISPATCH_TABLE[event], fn)
end

function ns:PublishAddonEvent(event, ...)
    local itemList = EVENT_DISPATCH_TABLE[event]
    if not itemList then return end
    for _, fn in ipairs(itemList) do
        local isCallOk, errorObj = pcall(fn, ...)
        if not isCallOk then geterrorhandler()(errorObj) end
    end
end

containerFrame:SetScript("OnEvent", function(_, event, ...)
    ns:PublishAddonEvent(event, ...)
end)

function CoreBootstrap.pass(isCallOk, ...)
    if isCallOk then return ... end
end

function ns.UnwrapSafeValue(fn, ...)
    if type(fn) ~= "function" then return end
    return CoreBootstrap.pass(pcall(fn, ...))
end

function ns.IsReadableValue(v)
    if issecretvalue then
        local isCallOk, secret = pcall(issecretvalue, v)
        if not isCallOk or secret then return false end
    end
    if v == nil then return false end
    if canaccessvalue then
        local isCallOk, can = pcall(canaccessvalue, v)
        if not isCallOk or not can then return false end
    end
    return true
end

function ns.CoerceSafeString(v) if ns.IsReadableValue(v) and type(v) == "string" then return v end end
function ns.CoerceSafeNumber(v) if ns.IsReadableValue(v) and type(v) == "number" and v == v then return v end end

local deferredChatLines = {}
local MAX_DEFERRED_CHAT_LINES = 30

function CoreBootstrap.isPlayerInCombat()
    if InCombatLockdown and InCombatLockdown() then return true end
    if UnitAffectingCombat then
        local isCallOk, inCombat = pcall(UnitAffectingCombat, "player")
        if isCallOk and ns.IsReadableValue(inCombat) and inCombat then return true end
    end
    return false
end

function CoreBootstrap.emitChatLine(line)
    if CoreBootstrap.isPlayerInCombat() then
        if #deferredChatLines < MAX_DEFERRED_CHAT_LINES then
            deferredChatLines[#deferredChatLines + 1] = line
        end
        return
    end
    print(line)
end

function CoreBootstrap.flushDeferredChat()
    if #deferredChatLines == 0 then return end
    local lines = deferredChatLines
    deferredChatLines = {}
    for _, line in ipairs(lines) do print(line) end
end

function ns:Print(msg)
    CoreBootstrap.emitChatLine("|cff60cea3[BayzUI - Fishing]|r " .. tostring(msg))
end

function ns:PrintRaw(msg)
    CoreBootstrap.emitChatLine(tostring(msg))
end

ns:SubscribeAddonEvent("PLAYER_REGEN_ENABLED", CoreBootstrap.flushDeferredChat)

-- First install only: accounts that already have saved settings keep theirs (db.firstLayout marks the new ones).
function ns.FirstLayout(db)
    db.hudPos = { "BOTTOM", "BOTTOM", -425, 152 }
    if db.logPos == nil then db.logPos = { "CENTER", "CENTER", 177, 10 } end
end

ns:SubscribeAddonEvent("ADDON_LOADED", function(name)
    if name ~= ADDON then return end
    if type(BayzUI_FishingDB) ~= "table" then
        if type(BayzUI_FishingDB) == "table" then
            BayzUI_FishingDB = BayzUI_FishingDB
        else
            BayzUI_FishingDB = { firstLayout = 1 }
            ns.FirstLayout(BayzUI_FishingDB)
        end
    end
    BayzUI_FishingDB = BayzUI_FishingDB
    local savedDB = BayzUI_FishingDB
    savedDB.version = 1
    savedDB.spots = savedDB.spots or {}
    savedDB.settings = savedDB.settings or {}
    for entryKey, v in pairs(DEFAULTS) do
        if savedDB.settings[entryKey] == nil then savedDB.settings[entryKey] = v end
    end
    local quietMode = savedDB.settings.soundQuietMode
    if quietMode ~= "mute" and quietMode ~= "soft" and quietMode ~= "keep" then
        quietMode = (savedDB.settings.soundQuiet ~= false) and "mute" or "keep"
        savedDB.settings.soundQuietMode = quietMode
    end
    savedDB.settings.soundQuiet = (quietMode ~= "keep")
    ns.db = savedDB
    ns.settings = savedDB.settings

    ns:ApplyLanguage(savedDB.settings.language)
    ns:PublishAddonEvent("AM_DB_READY")
end)

function CoreBootstrap.formatBooleanStateLabel(v) return v and L["|cff00ff00켜짐|r"] or L["|cffff4040꺼짐|r"] end

function CoreBootstrap.toggleBooleanOption(key, label)
    ns.settings[key] = not ns.settings[key]
    ns:Print(label .. ": " .. CoreBootstrap.formatBooleanStateLabel(ns.settings[key]))
    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", key)
end

SLASH_BAYZUIFISHING1 = "/bzfish"
SLASH_BAYZUIFISHING2 = "/bzfish"
SLASH_BAYZUIFISHING3 = "/스마트낚시"
SlashCmdList.BAYZUIFISHING = function(msg)
    local cmd, arg = strtrim(msg or ""):match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()

    if cmd == "" then
        ns:ToggleWindow()
    elseif cmd == "onebutton" or cmd == "원버튼" then
        CoreBootstrap.toggleBooleanOption("oneButton", L["원버튼 낚시"])
    elseif cmd == "lure" or cmd == "미끼" then
        CoreBootstrap.toggleBooleanOption("autoLure", L["자동 미끼"])
    elseif cmd == "clam" or cmd == "조개" then
        if arg:lower() == "open" or arg == "열기" then
            ns.DoubleClickCastEngine.queueBagClams()
        else
            CoreBootstrap.toggleBooleanOption("autoClam", L["낚은 조개 바로 열기"])
        end
    elseif cmd == "pins" or cmd == "핀" then
        CoreBootstrap.toggleBooleanOption("showPins", L["지도 핀"])
    elseif cmd == "key" or cmd == "키" then
        if arg == "" then
            ns:Print(L["현재 원버튼 키: %s  (예: /bzfish key F)"]:format(ns.settings.key))
            return
        end
        ns.settings.key = arg:upper()
        ns:Print(L["원버튼 키를 %s(으)로 바꿨습니다."]:format(ns.settings.key))
        ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "key")
    elseif cmd == "lang" or cmd == "언어" then
        local codes = {
            ko = "koKR", kr = "koKR", kokr = "koKR",
            en = "enUS", enus = "enUS", engb = "enUS",
            de = "deDE", dede = "deDE",
            fr = "frFR", frfr = "frFR",
            es = "esES", eses = "esES", esmx = "esES",
            ru = "ruRU", ruru = "ruRU",
            cn = "zhCN", zhcn = "zhCN",
            tw = "zhTW", zhtw = "zhTW", zh = "zhTW",
            auto = "auto",
        }
        local code = codes[arg:lower()] or (ns.LANGUAGE_NAMES[arg] and arg)
        if not code then
            ns:Print(L["사용법: /bzfish lang auto | ko | en | de | fr | es | ru | cn | tw"])
            return
        end
        ns:SetLanguage(code)
    elseif cmd == "donate" or cmd == "후원" then
        ns:ShowDonate()
    elseif cmd == "config" or cmd == "설정" then
        ns:OpenSettings()
    elseif cmd == "gear" or cmd == "장비" or cmd == "pole" then
        ns:EquipBestPole()
    elseif cmd == "log" or cmd == "기록" then
        if ns.ToggleLogWindow then ns:ToggleLogWindow() end
    elseif cmd == "hud" then
        CoreBootstrap.toggleBooleanOption("showHUD", L["세션 창"])
    elseif cmd == "session" or cmd == "세션" then
        ns:ResetSession()
        ns:Print(L["새 낚시 세션을 시작했어요."])
    elseif cmd == "reset" or cmd == "초기화" then
        local mapID = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
        if ns.CoerceSafeNumber then mapID = ns.CoerceSafeNumber(mapID) end
        if arg == "all" or arg == "전체" then
            wipe(ns.db.spots)
            ns:Print(L["모든 낚시 기록을 지웠습니다."])
        elseif mapID then
            ns.db.spots[mapID] = nil
            ns:Print(L["현재 지역 낚시 기록을 지웠습니다."])
        end
        ns:PublishAddonEvent("AM_DATA_CHANGED")
    else
        ns:Print(L["명령어:"])
        ns:PrintRaw(L["  /bzfish — 낚시 기록 창 열기/닫기"])
        ns:PrintRaw(L["  /bzfish config — 설정 열기 (게임 설정 > 애드온)"])
        ns:PrintRaw(L["  /bzfish log — 낚시 기록(물고기·전투·채팅) 창 열기/닫기"])
        ns:PrintRaw(L["  /bzfish onebutton — 원버튼 낚시 켜기/끄기"])
        ns:PrintRaw(L["  /bzfish key F — 원버튼 키 변경 (기본 SPACE)"])
        ns:PrintRaw(L["  /bzfish lure — 자동 미끼 켜기/끄기"])
        ns:PrintRaw(L["  /bzfish clam — 낚은 조개 바로 열기 켜기/끄기"])
        ns:PrintRaw(L["  /bzfish clam open — 가방에 있던 조개도 열기"])
        ns:PrintRaw(L["  /bzfish pins — 세계지도 핀 켜기/끄기"])
        ns:PrintRaw(L["  /bzfish pole — 가장 좋은 낚싯대 착용 / 평소 무기로"])
        ns:PrintRaw(L["  /bzfish hud — 세션 창 켜기/끄기"])
        ns:PrintRaw(L["  /bzfish session — 새 세션 시작"])
        ns:PrintRaw(L["  /bzfish reset — 현재 지역 지점 기록 삭제 (/bzfish reset all: 전체)"])
        ns:PrintRaw(L["  /bzfish lang en — 애드온 언어 변경 (auto, ko, en, de, fr, es, ru, cn, tw)"])
        ns:PrintRaw(L["  /bzfish donate — 후원 링크"])
    end
end

CoreBootstrap.PublishAddonEvent = ns.PublishAddonEvent
CoreBootstrap.CoerceSafeNumber = ns.CoerceSafeNumber
CoreBootstrap.SubscribeAddonEvent = ns.SubscribeAddonEvent
CoreBootstrap.IsReadableValue = ns.IsReadableValue
CoreBootstrap.UnwrapSafeValue = ns.UnwrapSafeValue
CoreBootstrap.CoerceSafeString = ns.CoerceSafeString

-- Fishing Bite <-> MiniGames Pause Hook (nil-safe across standalone / older MiniGames)
local fishingChannelForMiniGames = false
local lastMiniGamesPauseAt = 0

local function isMiniGamesWindowOpen(mg)
    if type(mg.IsOpen) == "function" then
        local ok, open = pcall(mg.IsOpen)
        if ok then return open and true or false end
    end
    local winName = type(mg.windowName) == "string" and mg.windowName or "BayzUIMiniGamesWindow"
    local win = mg.window or rawget(_G, winName)
    if type(win) == "table" and type(win.IsShown) == "function" then
        local ok, shown = pcall(win.IsShown, win)
        if ok then return shown and true or false end
    end
    if type(mg.IsPlaying) == "function" then
        local ok, playing = pcall(mg.IsPlaying)
        if ok then return playing and true or false end
    end
    return false
end

function ns:NotifyMiniGamesFishingBite(reason)
    local mg = rawget(_G, "BayzUI_MiniGames")
    if type(mg) ~= "table" or type(mg.PauseForEvent) ~= "function" then return false end
    if not isMiniGamesWindowOpen(mg) then return false end
    local nowT = (type(GetTime) == "function" and ns.CoerceSafeNumber(ns.UnwrapSafeValue(GetTime))) or 0
    if nowT > 0 and (nowT - lastMiniGamesPauseAt) < 0.35 then return false end
    lastMiniGamesPauseAt = nowT
    local ok = pcall(mg.PauseForEvent, reason or "fishing_bite")
    return ok and true or false
end

ns:SubscribeAddonEvent("UNIT_SPELLCAST_CHANNEL_START", function(unit, _, spellID)
    if ns.CoerceSafeString(unit) ~= "player" then return end
    if ns.IsFishingSpell and ns.IsFishingSpell(spellID) then
        fishingChannelForMiniGames = true
    end
end)

ns:SubscribeAddonEvent("UNIT_SPELLCAST_CHANNEL_STOP", function(unit, _, spellID)
    if ns.CoerceSafeString(unit) ~= "player" then return end
    local wasFishing = fishingChannelForMiniGames or (ns.IsFishingSpell and ns.IsFishingSpell(spellID))
    fishingChannelForMiniGames = false
    if wasFishing then
        ns:NotifyMiniGamesFishingBite("fishing_bite")
    end
end)

ns:SubscribeAddonEvent("LOOT_READY", function()
    local isFish = ns.UnwrapSafeValue(IsFishingLoot)
    if ns.IsReadableValue(isFish) and isFish == true then
        ns:NotifyMiniGamesFishingBite("fishing_bite")
    end
end)

CoreBootstrap.NotifyMiniGamesFishingBite = ns.NotifyMiniGamesFishingBite
