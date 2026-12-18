local _, ns = ...
local ipairs, pcall, rawget, tonumber, tostring, type, wipe =
    ipairs, pcall, rawget, tonumber, tostring, type, wipe
local floor, format = math.floor, string.format

local PANEL_LANG_INDEX = { deDE = 1, frFR = 2, esES = 3, esMX = 3, ruRU = 4, zhCN = 5, zhTW = 6, de = 1, fr = 2, es = 3, ru = 4 }
local function panelText(code, ko, en, others)
    if code == "koKR" or code == "ko" then return ko end
    local index = PANEL_LANG_INDEX[code or ""]
    return (index and others and others[index]) or en
end

local SettingsDialog = ns.SettingsDialog or {}
ns.SettingsDialog = SettingsDialog
local L = ns.L
local StyleService = ns.Style

local ACCENT = { 0.376, 0.808, 0.639 }
local ICON = (StyleService and StyleService.ICON) or "Interface\\AddOns\\BayzUI-Fishing\\Media\\icon"

local settingsWin, canvasHandle

local function tr(ko, en)
    return (L["설정"] == "설정") and ko or en
end

function SettingsDialog.resolveKeyList()
    return {
        { "SPACE", L["스페이스"] },
        { "F", "F" }, { "G", "G" }, { "R", "R" }, { "T", "T" }, { "V", "V" },
        { "BUTTON3", L["마우스 휠 클릭"] },
        { "BUTTON4", L["마우스 4번 버튼"] },
        { "BUTTON5", L["마우스 5번 버튼"] },
    }
end

function SettingsDialog.definePopups()
    StaticPopupDialogs["WOWSMARTFISHING_RELOAD"] = {
        text = L["언어를 바꾸려면 UI를 다시 불러와야 해요. 지금 다시 불러올까요?"] .. "\n\n|cff8c8c8cBayzUI - Fishing|r",
        button1 = L["다시 불러오기"], button2 = L["나중에"],
        OnAccept = function() ReloadUI() end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }

    StaticPopupDialogs["BAYZUIFISHING_RESET_ZONE"] = {
        text = L["현재 지역의 낚시 지점 기록을 지울까요?"] .. "\n\n|cff8c8c8cBayzUI - Fishing|r",
        button1 = YES, button2 = NO,
        OnAccept = function()
            local mapID = C_Map.GetBestMapForUnit("player")
            if mapID then ns.db.spots[mapID] = nil end
            ns:Print(L["현재 지역 낚시 지점 기록을 지웠어요."])
            ns:PublishAddonEvent("AM_DATA_CHANGED")
        end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }

    StaticPopupDialogs["BAYZUIFISHING_RESET_ALL"] = {
        text = L["모든 낚시 기록(지점, 기록, 도감, 세션)을 지울까요?\n되돌릴 수 없어요."] .. "\n\n|cff8c8c8cBayzUI - Fishing|r",
        button1 = YES, button2 = NO,
        OnAccept = function()
            local db = ns.db
            wipe(db.spots)
            wipe(db.recent)
            wipe(db.journal)
            db.totals = { casts = 0, catches = 0, missed = 0 }
            db.session = nil
            if ns.FishingLog and ns.FishingLog.Clear then ns.FishingLog.Clear() end
            ns:Print(L["모든 낚시 기록을 지웠어요."])
            ns:PublishAddonEvent("AM_DATA_CHANGED")
        end,
        timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true, preferredIndex = 3,
    }

    StaticPopupDialogs["BAYZUIFISHING_RESET_SHARED"] = {
        text = L["다른 플레이어에게 공유받은 낚시 기록을 모두 지울까요?"] .. "\n\n|cff8c8c8cBayzUI - Fishing|r",
        button1 = YES, button2 = NO,
        OnAccept = function() ns:ClearShared() end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
end

function SettingsDialog.ask(popupName)
    local def = StaticPopupDialogs and StaticPopupDialogs[popupName]
    local pad = ns.GamePad
    if def and pad and pad.Confirm and pad.IsActive and pad.IsActive() then
        pad.Confirm(def.text, def.OnAccept, nil, def.button1, def.button2)
        return
    end
    if StaticPopup_Show then StaticPopup_Show(popupName) end
end

local CHECK_TOOLTIPS = {
    oneButton          = "낚싯대를 들고 있을 때 키 하나로 던지고, 찌가 물면 같은 키로 건져 올립니다.",
    autoLoot           = "낚은 물고기와 아이템을 전리품 창 없이 바로 가방에 넣습니다.",
    autoLure           = "낚싯대에 미끼가 없으면 원버튼을 눌렀을 때 가방에서 가장 좋은 미끼를 먼저 바릅니다.",
    autoClam           = "낚은 조개를 바로 열고, 안에 든 조개살과 진주를 전리품 창 없이 가방에 넣습니다.",
    setSoftInteract    = "게임의 상호작용 대상 설정을 켜서 찌를 자동으로 인식하게 합니다. 낚싯대를 벗으면 원래 설정으로 돌아갑니다.",
    expandInteract     = "찌가 멀리 떨어지거나 캐릭터 옆쪽에 있어도 인식되도록 상호작용 거리와 각도를 넓힙니다.",
    combatSwap         = "낚싯대를 든 채로 전투가 시작되면 마지막에 들었던 무기로 바꿉니다.",
    reequipPole        = "전투 때문에 무기로 바꿨다면 전투가 끝난 뒤 낚싯대를 다시 듭니다.",
    swapMessages       = "낚싯대와 무기를 바꿀 때나 찌 인식 설정이 바뀔 때 채팅창에 알려줍니다.",
    showHUD            = "숙련도, 미끼 남은 시간, 이번 세션 기록을 보여주는 작은 창입니다.",
    showPins           = "세계지도에 내가 낚은 지점을 물고기 아이콘으로 표시합니다.",
    mapButton          = "세계지도에서 물고기별 낚시 지점을 고르는 버튼입니다.",
    mapButtonAutoAlign = "세계지도 버튼을 다른 지도 애드온 버튼들과 함께 왼쪽 아래에 세로로 자동 정렬합니다.",
    itemTooltip        = "물고기 툴팁에 잘 잡히는 지역, 물고기 떼 위치, 내가 낚은 수를 덧붙입니다.",
    minimapButton      = "미니맵 옆 버튼. 왼쪽 클릭: 가장 좋은 낚싯대 착용, 오른쪽 클릭: 설정",
    showLegend         = "지역 지도를 열면 그 지역에서 일반 낚시로 잡히는 물고기와 확률을 목록으로 보여줍니다.",
    showPools          = "물고기 떼가 나타나는 자리를 지도에 파란 테두리 핀으로 표시합니다.",
    showExpected       = "물고기가 잡히는 곳과 확률을 지도에 핀으로 표시합니다.",
    newFishAlert       = "도감에 없던 물고기를 처음 낚으면 소리와 채팅으로 알려줍니다.",
    soundBoost         = "낚시를 던져 기다리는 동안만 효과음을 키워 찌 소리가 잘 들리게 합니다.",
    soundQuiet         = "낚시하는 동안 배경음악과 주변 소리를 꺼서 찌 소리가 더 잘 들리게 합니다.",
    shareCatches       = "BayzUI 애드온을 쓰는 다른 사용자에게 낚은 위치와 물고기를 보냅니다.",
    receiveShared      = "다른 사용자가 보낸 낚시 위치를 받아서 저장합니다.",
    showShared         = "공유받은 낚시 지점을 금색 테두리 핀으로 표시합니다.",
}

local function ensureWindow()
    if settingsWin then return settingsWin end
    SettingsDialog.definePopups()
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) ~= "table" or type(lib.New) ~= "function" then return nil end

    local langOptions = function()
        local out = {}
        for i, code in ipairs(ns.LANGUAGE_ORDER or { "auto", "koKR", "enUS" }) do
            out[i] = {
                value = code,
                text = code == "auto" and L["자동 (게임 언어)"] or (ns.LANGUAGE_NAMES and ns.LANGUAGE_NAMES[code]) or code,
            }
        end
        return out
    end

    local keyOptions = function()
        local out = {}
        for i, item in ipairs(SettingsDialog.resolveKeyList()) do
            out[i] = { value = item[1], text = item[2] }
        end
        return out
    end

    local function toggleRow(key, rawKey)
        return {
            kind = "toggle",
            key = key,
            text = function() return L[rawKey] or rawKey end,
            tip = CHECK_TOOLTIPS[key] and function() return L[CHECK_TOOLTIPS[key]] or CHECK_TOOLTIPS[key] end or nil,
            get = function() return ns.settings[key] and true or false end,
            set = function(v)
                ns.settings[key] = v and true or false
                ns:PublishAddonEvent("AM_SETTINGS_CHANGED", key)
            end,
        }
    end

    settingsWin = lib.New({
        name = "BayzUI_FishingConfig",
        title = "BayzUI - Fishing",
        subtitle = function() return L["낚싯대를 들고 있을 때 키 하나로 던지고, 찌가 물면 같은 키로 건져 올립니다."] end,
        icon = ICON,
        accent = ACCENT,
        text = tr,
        place = function() return ns.settings and ns.settings.configPoint end,
        onMove = function(p, rp, x, y)
            if ns.settings then ns.settings.configPoint = { p, rp, x, y } end
        end,
        tabs = {
            {
                key = "fishing",
                text = { "낚시·장비", "Fishing & Gear" },
                sections = {
                    {
                        column = 1,
                        text = function() return L["낚시"] or "Fishing" end,
                        rows = {
                            { kind = "choice", key = "language", list = true,
                                text = function() return L["언어"] or "Language" end,
                                options = langOptions,
                                get = function() return ns.settings.language or "auto" end,
                                set = function(code) ns:SetLanguage(code) end },
                            toggleRow("oneButton", "원버튼 낚시"),
                            { kind = "choice", key = "key", list = true,
                                text = function() return L["원버튼 키"] or "One-button key" end,
                                options = keyOptions,
                                get = function() return ns.settings.key or "SPACE" end,
                                set = function(keyCode)
                                    ns.settings.key = keyCode
                                    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "key")
                                end },
                            toggleRow("autoLoot", "자동 획득"),
                            toggleRow("autoLure", "미끼 자동 사용"),
                            { kind = "toggle", key = "autoFishFood",
                                text = { "낚시 버프 음식 자동 사용", "Auto-use Fishing Buff Food" },
                                tip = { "낚시 시전 전 럼지 선장의 맥주 등 낚시 숙련도 음식을 자동으로 먹습니다.", "Automatically consumes fishing skill buff food before casting." },
                                get = function() return ns.settings.autoFishFood and true or false end,
                                set = function(v)
                                    ns.settings.autoFishFood = v and true or false
                                    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "autoFishFood")
                                end },
                            { kind = "toggle", key = "doubleRightClick",
                                text = { "바닥 더블 우클릭 낚시", "Double Right-Click World Fishing" },
                                tip = { "낚싯대를 든 상태에서 화면 빈 곳을 빠르게 두 번 우클릭하면 낚시를 시전합니다.", "Quickly double right-click the world while holding a pole to cast Fishing." },
                                get = function() return ns.settings.doubleRightClick and true or false end,
                                set = function(v)
                                    ns.settings.doubleRightClick = v and true or false
                                    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "doubleRightClick")
                                end },
                            toggleRow("autoClam", "낚은 조개 바로 열기"),
                            toggleRow("setSoftInteract", "찌 자동 인식"),
                            toggleRow("expandInteract", "찌 인식 범위 넓히기"),
                            toggleRow("soundBoost", "낚시 중 소리 키우기"),
                            toggleRow("soundQuiet", "음악·주변 소리 줄이기"),
                        },
                    },
                    {
                        column = 2,
                        text = function() return L["장비"] or "Equipment" end,
                        rows = {
                            toggleRow("combatSwap", "전투가 시작되면 무기로 교체"),
                            toggleRow("reequipPole", "전투가 끝나면 낚싯대 다시 들기"),
                            toggleRow("swapMessages", "장비를 바꿀 때 채팅 알림"),
                            { kind = "choice", key = "fishingEquipmentSet", list = true,
                                text = { "낚시 장비 세트", "Fishing Equipment Set" },
                                tip = { "지정한 장비 관리 세트를 낚시 시작 시 통째로 갈아입고 끝나면 원래 장비로 되돌립니다.", "Swaps to the selected Equipment Manager set when fishing and restores afterward." },
                                options = function()
                                    local out = { { value = "", text = tr("사용 안 함 (낚싯대만)", "None (pole only)") } }
                                    if C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs and C_EquipmentSet.GetEquipmentSetInfo then
                                        local ok, ids = pcall(C_EquipmentSet.GetEquipmentSetIDs)
                                        if ok and type(ids) == "table" then
                                            for _, id in ipairs(ids) do
                                                local okI, name = pcall(C_EquipmentSet.GetEquipmentSetInfo, id)
                                                if okI and type(name) == "string" and name ~= "" then
                                                    out[#out + 1] = { value = name, text = name }
                                                end
                                            end
                                        end
                                    end
                                    return out
                                end,
                                get = function() return ns.settings.fishingEquipmentSet or "" end,
                                set = function(v)
                                    ns.settings.fishingEquipmentSet = v or ""
                                    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "fishingEquipmentSet")
                                end },
                            { kind = "action", key = "equipPole",
                                text = function() return L["낚싯대 / 평소 무기"] .. " (" .. L["바꾸기"] .. ")" end,
                                run = function() ns:EquipBestPole() end },
                            { kind = "action", key = "openJournal", tone = "green",
                                text = function() return L["낚시 기록 창"] .. " (/bzfish)" end,
                                run = function() ns:ToggleWindow("session") end },
                            { kind = "action", key = "resetPos", tone = "steel",
                                text = function() return L["세계지도 버튼 위치"] .. " · " .. L["아이콘"] .. " " .. L["처음 위치로"] end,
                                run = function(w)
                                    ns.settings.configPoint = nil
                                    ns:ResetMapButton()
                                    if w then w:ResetPlace() end
                                end },
                            { kind = "donate", key = "donate", run = function() ns:ShowDonate() end },
                        },
                    },
                },
            },
            {
                key = "display",
                text = { "화면·공유·기록", "Display, Share & Records" },
                sections = {
                    {
                        column = 1,
                        text = function() return L["화면"] or "Display" end,
                        rows = {
                            toggleRow("showHUD", "낚싯대를 들면 세션 창 표시"),
                            { kind = "number", key = "hudScale",
                                text = function() return L["세션 창 크기"] or "HUD scale" end,
                                min = 70, max = 150, step = 5, bigStep = 10,
                                get = function() return floor(((ns.settings.hudScale or 1) * 100) + 0.5) end,
                                format = function(v) return tostring(v) .. "%" end,
                                set = function(v)
                                    ns.settings.hudScale = v / 100
                                    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "hudScale")
                                end },
                            toggleRow("minimapButton", "미니맵 버튼 표시"),
                            toggleRow("itemTooltip", "아이템 툴팁에 잡히는 곳 표시"),
                            toggleRow("newFishAlert", "처음 낚은 물고기 알림"),
                            toggleRow("showPins", "지도에 낚시 지점 표시"),
                            { kind = "number", key = "pinScale",
                                text = function() return L["지도 핀 크기"] or "Map pin scale" end,
                                min = 60, max = 160, step = 5, bigStep = 10,
                                get = function() return floor(((ns.settings.pinScale or 1) * 100) + 0.5) end,
                                format = function(v) return tostring(v) .. "%" end,
                                set = function(v)
                                    ns.settings.pinScale = v / 100
                                    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "pinScale")
                                end },
                            toggleRow("mapButton", "세계지도에 물고기 선택 버튼 표시"),
                            toggleRow("mapButtonAutoAlign", "세계지도 버튼 좌하단 자동 정렬"),
                            toggleRow("showLegend", "세계지도에 일반 낚시 어종 목록 표시"),
                            toggleRow("showPools", "물고기 떼 출현 지점 표시"),
                            toggleRow("showExpected", "물고기가 나오는 지역과 확률 표시"),
                        },
                    },
                    {
                        column = 2,
                        text = function() return (L["공유"] or "Share") .. " · " .. (L["기록"] or "Records") end,
                        rows = {
                            toggleRow("shareCatches", "낚은 위치를 다른 사용자와 공유"),
                            toggleRow("receiveShared", "다른 플레이어의 공유 받기"),
                            toggleRow("showShared", "공유받은 위치 지도에 표시"),
                            { kind = "action", key = "sendAll",
                                text = function() return L["내 낚시 기록 전체"] .. " " .. L["보내기"] end,
                                run = function() ns:SendAllRecords() end },
                            { kind = "action", key = "clearZone",
                                text = function() return L["현재 지역 낚시 지점"] .. " " .. L["지우기"] end,
                                run = function() SettingsDialog.ask("BAYZUIFISHING_RESET_ZONE") end },
                            { kind = "action", key = "clearShared",
                                text = function() return L["공유받은 기록"] .. " " .. L["지우기"] end,
                                run = function() SettingsDialog.ask("BAYZUIFISHING_RESET_SHARED") end },
                            { kind = "action", key = "clearAll", tone = "red",
                                text = function() return L["모든 낚시 기록"] .. " " .. L["전부 지우기"] end,
                                run = function() SettingsDialog.ask("BAYZUIFISHING_RESET_ALL") end },
                        },
                    },
                },
            },
        },
    })
    return settingsWin
end

function SettingsDialog.buildConfigWindow()
    local w = ensureWindow()
    return w and (w:Frame() or w:Open()) or nil
end

function SettingsDialog.constructMainFrame()
    SettingsDialog.definePopups()
    if canvasHandle then return end
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.RegisterCanvas) == "function" then
        canvasHandle = lib.RegisterCanvas({
            name = "BayzUI - Fishing",
            frameName = "BayzUI_FishingOptionsPanel",
            icon = ICON,
            accent = ACCENT,
            command = "/bzfish config",
            text = tr,
            desc = function() return L["낚싯대를 들고 있을 때 키 하나로 던지고, 찌가 물면 같은 키로 건져 올립니다."] end,
            openText = function() return (L["설정"] or "설정") .. " (/bzfish config)" end,
            mainText = function() return (L["낚시 기록 창"] or "Fishing Journal") .. " (/bzfish)" end,
            onOpen = function() ns:OpenSettings() end,
            onMain = function() ns:ToggleWindow("session") end,
            hint = function()
                local code = ns.settings and ns.settings.language or "auto"
                if code == "auto" then code = GetLocale() end
                return panelText(code,
                    "채팅창에 /bzfish (낚시 기록 창) 또는 /bzfish config (설정)를 입력해도 열립니다.",
                    "Type /bzfish (fishing journal) or /bzfish config (settings) in chat.",
                    {
                        "Du kannst die Einstellungen auch mit /bzfish oder /bzfish config im Chat öffnen.",
                        "Vous pouvez aussi ouvrir les options en tapant /bzfish ou /bzfish config dans le chat.",
                        "También puedes abrir las opciones escribiendo /bzfish o /bzfish config en el chat.",
                        "Настройки также открываются командой /bzfish или /bzfish config в чате.",
                        "也可以在聊天框输入 /bzfish 或 /bzfish config 打开设置。",
                        "也可以在聊天框輸入 /bzfish 或 /bzfish config 開啟設定。",
                    })
            end,
        })
    end
end

function ns:OpenSettings()
    local w = ensureWindow()
    if w then w:Toggle() end
end

ns:SubscribeAddonEvent("AM_DB_READY", function()
    pcall(SettingsDialog.constructMainFrame)
end)

ns:SubscribeAddonEvent("AM_NEW_FISH", function(itemID)
    if not ns.settings.newFishAlert then return end
    ns:Print(L["새 물고기 발견! "] .. ns:ItemName(itemID))
    if SOUNDKIT and SOUNDKIT.RAID_WARNING then
        PlaySound(SOUNDKIT.RAID_WARNING)
    end
end)

function ns:SetLanguage(code)
    ns.settings.language = code
    if ns.ApplyLanguage then
        ns:ApplyLanguage(code)
    end
    SettingsDialog.definePopups()
    if settingsWin then settingsWin:Refresh() end
    if canvasHandle and canvasHandle.Refresh then canvasHandle.Refresh() end
    if ns.UpdateMapLegend then ns:UpdateMapLegend() end
    if ns.RefreshDonateLocale then ns:RefreshDonateLocale() end
    if _G.BayzUI_FishingHUD and _G.BayzUI_FishingHUD.Update and _G.BayzUI_FishingHUD:IsShown() then
        _G.BayzUI_FishingHUD:Update()
    end
    if _G.BayzUI_FishingWindow and _G.BayzUI_FishingWindow.Refresh and _G.BayzUI_FishingWindow:IsShown() then
        _G.BayzUI_FishingWindow:Refresh()
    end
    if _G.BayzUI_FishingWindow then
        SettingsDialog.ask("WOWSMARTFISHING_RELOAD")
    end
    ns:PublishAddonEvent("AM_DATA_CHANGED")
    ns:Print(L["애드온 언어: %s"]:format(code == "auto" and L["자동 (게임 언어)"] or ns.LANGUAGE_NAMES[code]))
end

ns:SubscribeAddonEvent("AM_SETTINGS_CHANGED", function(key)
    if key == "language" then ns:SetLanguage(ns.settings.language) end
end)
