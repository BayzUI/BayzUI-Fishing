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
    if L["설정"] == "설정" then return ko end
    local text = ko and L[ko]
    return text ~= ko and text or en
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

local confirmModal, confirmSpecs

local function makeConfirmBtn(parent, width, height, tone, onClick)
    local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(width, height)
    if StyleService and StyleService.Panel then
        StyleService:Panel(b, StyleService.bgSub, StyleService.border)
    end
    b.label = StyleService:Text(b, 12, StyleService.text, { outline = true })
    b.label:SetPoint("CENTER", 0, 0)
    b.label:SetJustifyH("CENTER")
    b.t = b.label
    if ns.Skin and ns.Skin.Button then
        ns.Skin.Button(b, tone or "steel")
    end
    b:HookScript("OnMouseDown", function(self)
        if self.label then self.label:SetPoint("CENTER", 1, -1) end
    end)
    b:HookScript("OnMouseUp", function(self)
        if self.label then self.label:SetPoint("CENTER", 0, 0) end
    end)
    b:HookScript("OnLeave", function(self)
        if self.label then self.label:SetPoint("CENTER", 0, 0) end
    end)
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

local function ensureConfirmModal()
    if confirmModal then return confirmModal end
    local f = CreateFrame("Frame", "BayzUI_FishingConfirmDialog", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(384, 178)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    if f.SetToplevel then f:SetToplevel(true) end
    f:SetFrameLevel(260)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    if StyleService and StyleService.Panel then StyleService:Panel(f) end
    if ns.Skin and ns.Skin.Window then ns.Skin.Window(f) end
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "BayzUI_FishingConfirmDialog") end

    local topAccent = f:CreateTexture(nil, "ARTWORK", nil, 3)
    topAccent:SetPoint("TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", -1, -1)
    topAccent:SetHeight(2)
    topAccent:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.95)
    f.topAccent = topAccent

    local headerBg = f:CreateTexture(nil, "BACKGROUND", nil, -4)
    headerBg:SetPoint("TOPLEFT", 1, -1)
    headerBg:SetPoint("TOPRIGHT", -1, -1)
    headerBg:SetHeight(34)
    headerBg:SetColorTexture(unpack(StyleService.bgSub))

    local headerLine = f:CreateTexture(nil, "ARTWORK", nil, 2)
    headerLine:SetPoint("TOPLEFT", headerBg, "BOTTOMLEFT", 0, 0)
    headerLine:SetPoint("TOPRIGHT", headerBg, "BOTTOMRIGHT", 0, 0)
    headerLine:SetHeight(2)
    headerLine:SetColorTexture(unpack(StyleService.accent))

    f.title = StyleService:Text(f, 13, StyleService.text, { outline = true })
    f.title:SetPoint("LEFT", headerBg, "LEFT", 12, 0)
    f.title:SetJustifyH("LEFT")

    if ns.Skin and ns.Skin.Header then ns.Skin.Header(f, headerLine, headerBg) end

    local close = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    close:SetSize(22, 22)
    close:SetPoint("RIGHT", headerBg, "RIGHT", -6, 0)
    close.label = StyleService:Text(close, 14, { 1, 1, 1, 1 }, { outline = true })
    close.label:SetPoint("CENTER", 0, 0)
    close.label:SetJustifyH("CENTER")
    close.label:SetText("×")
    close.t = close.label
    if ns.Skin and ns.Skin.Button then ns.Skin.Button(close, "red") end
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.ControlIcon) == "function" then
        pcall(look.ControlIcon, close, "close", 12, close.label, true)
    end
    close:HookScript("OnEnter", function(self) self.label:SetTextColor(1, 1, 1, 1) end)
    close:HookScript("OnLeave", function(self) self.label:SetTextColor(1, 0.96, 0.95, 1) end)
    close:SetScript("OnClick", function() f:Hide() end)
    f.close = close
    f.title:SetPoint("RIGHT", close, "LEFT", -8, 0)

    f.body = StyleService:Text(f, 12, StyleService.text)
    f.body:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -48)
    f.body:SetPoint("TOPRIGHT", f, "TOPRIGHT", -20, -48)
    f.body:SetJustifyH("CENTER")
    f.body:SetWordWrap(true)

    f.brand = StyleService:Text(f, 10, StyleService.muted)
    f.brand:SetPoint("BOTTOM", f, "BOTTOM", 0, 50)
    f.brand:SetJustifyH("CENTER")
    f.brand:SetText("BayzUI - Fishing")

    f.confirm = makeConfirmBtn(f, 138, 26, "red", function()
        local fn = f.onAccept
        f:Hide()
        if type(fn) == "function" then fn() end
    end)
    f.confirm:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 42, 16)

    f.cancel = makeConfirmBtn(f, 138, 26, "steel", function() f:Hide() end)
    f.cancel:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -42, 16)

    f:SetScript("OnHide", function(self) self.onAccept = nil end)
    if ns.GamePad and ns.GamePad.RegisterWindow then
        pcall(ns.GamePad.RegisterWindow, f, { close = function() f:Hide() end })
    end
    f:Hide()
    confirmModal = f
    return f
end

function SettingsDialog.definePopups()
    confirmSpecs = {
        WOWSMARTFISHING_RELOAD = {
            title = "BayzUI - Fishing",
            text = L["언어 설정이 저장되었습니다. 채팅창에 /reload 를 입력하면 적용됩니다."],
            button1 = L["확인"] or OKAY or YES,
            button2 = L["취소"] or CANCEL or NO,
            danger = false,
            OnAccept = function()
                ns:Print(L["언어 설정이 저장되었습니다. 채팅창에 /reload 를 입력하면 적용됩니다."])
            end,
        },
        BAYZUIFISHING_RESET_ZONE = {
            title = L["현재 지역 낚시 지점"] .. " " .. L["지우기"],
            text = L["현재 지역의 낚시 지점 기록을 지울까요?"],
            button1 = L["지우기"] or YES,
            button2 = L["취소"] or NO,
            danger = true,
            OnAccept = function()
                local mapID = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
                if ns.CoerceSafeNumber then mapID = ns.CoerceSafeNumber(mapID) end
                if mapID then ns.db.spots[mapID] = nil end
                ns:Print(L["현재 지역 낚시 지점 기록을 지웠어요."])
                ns:PublishAddonEvent("AM_DATA_CHANGED")
            end,
        },
        BAYZUIFISHING_RESET_ALL = {
            title = L["모든 낚시 기록"] .. " " .. L["전부 지우기"],
            text = L["모든 낚시 기록(지점, 기록, 도감, 세션)을 지울까요?\n되돌릴 수 없어요."],
            button1 = L["전부 지우기"] or YES,
            button2 = L["취소"] or NO,
            danger = true,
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
        },
        BAYZUIFISHING_RESET_SHARED = {
            title = L["공유받은 기록"] .. " " .. L["지우기"],
            text = L["다른 플레이어에게 공유받은 낚시 기록을 모두 지울까요?"],
            button1 = L["지우기"] or YES,
            button2 = L["취소"] or NO,
            danger = true,
            OnAccept = function() ns:ClearShared() end,
        },
    }
    return confirmSpecs
end

function SettingsDialog.ask(popupName)
    if not confirmSpecs then SettingsDialog.definePopups() end
    local def = confirmSpecs and confirmSpecs[popupName]
    if not def then return end
    local pad = ns.GamePad
    if pad and pad.Confirm and pad.IsActive and pad.IsActive() then
        pad.Confirm(def.text .. "\n\n|cff8c8c8cBayzUI - Fishing|r", def.OnAccept, nil, def.button1, def.button2)
        return
    end
    local f = ensureConfirmModal()
    f.onAccept = def.OnAccept
    f.title:SetText(def.title or "BayzUI - Fishing")
    f.body:SetText(def.text or "")
    f.confirm.label:SetText(def.button1 or L["확인"] or YES)
    f.cancel.label:SetText(def.button2 or L["취소"] or NO)
    if ns.Skin and ns.Skin.Button then
        ns.Skin.Button(f.confirm, def.danger and "red" or "blue")
        ns.Skin.Button(f.cancel, "steel")
    end
    if def.danger then
        f.topAccent:SetColorTexture(0.878, 0.388, 0.361, 0.95)
        f.confirm.label:SetTextColor(1, 0.96, 0.95, 1)
    else
        f.topAccent:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.95)
        f.confirm.label:SetTextColor(unpack(StyleService.text))
    end
    local bodyH = (f.body.GetStringHeight and f.body:GetStringHeight()) or 36
    f:SetHeight(math.max(166, math.ceil(bodyH) + 124))
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:Show()
    if f.Raise then f:Raise() end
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
    soundQuietMode     = "낚시하는 동안 배경음악·주변음 처리 방식(음소거 0% / 은은하게 15% / 유지)을 고릅니다. 낚시 종료, 전투 시작, 로그아웃 시 원래 음량으로 즉시 복원됩니다.",
    shareCatches       = "BayzUI 애드온을 쓰는 다른 사용자에게 낚은 위치와 물고기를 보냅니다.",
    receiveShared      = "다른 사용자가 보낸 낚시 위치를 받아서 저장합니다.",
    showShared         = "공유받은 낚시 지점을 금색 테두리 핀으로 표시합니다.",
}

local function fishingLiveSummary()
    local wornID = GetInventoryItemID and GetInventoryItemID("player", 16)
    local rodText
    if ns.HasPole and ns:HasPole() and wornID then
        rodText = tr("낚싯대: ", "Rod: ") .. (ns.ItemName and ns:ItemName(wornID) or tostring(wornID))
    else
        rodText = tr("낚싯대: 미착용", "Rod: none")
    end
    local skillText = tr("숙련 -", "Skill -")
    if ns.FishingSkill then
        local rank, _, mod = ns:FishingSkill()
        if rank then
            local total = rank + (mod or 0)
            local mapID = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
            local _, need = ns.ExpectedHere and ns:ExpectedHere(mapID)
            if need then
                skillText = string.format(tr("숙련 %d/%d", "Skill %d/%d"), total, need)
            else
                skillText = string.format(tr("숙련 %d", "Skill %d"), total)
            end
        end
    end
    local kinds = 0
    if ns.db and type(ns.db.journal) == "table" then
        for _ in pairs(ns.db.journal) do kinds = kinds + 1 end
    end
    local catches = (ns.db and ns.db.totals and ns.db.totals.catches) or 0
    local recText = string.format(tr("도감 %d종 · %d마리", "%d species · %d caught"), kinds, catches)
    local syncOn = ns.settings and (ns.settings.shareCatches or ns.settings.receiveShared)
    local syncText = syncOn and tr("공유: 활성", "Sync: On") or tr("공유: 끔", "Sync: Off")
    return rodText .. "  ·  " .. skillText .. "\n" .. recText .. "  ·  " .. syncText
end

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

    local quietModeOptions = function()
        return {
            { value = "mute", text = L["음소거 (0%)"] },
            { value = "soft", text = L["은은하게 (15%)"] },
            { value = "keep", text = L["배경음 유지"] },
        }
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
                                tip = { "표범메기 구이처럼 낚시 숙련을 올려 주는 요리를 낚시 전에 먹습니다. 버프를 받을 때까지 10초 동안 앉아 있습니다.", "Eats a dish that raises Fishing, such as Bristle Whisker Catfish, before casting. You stay seated for 10 seconds until the buff arrives." },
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
                            { kind = "choice", key = "soundQuietMode", list = true,
                                text = function() return L["낚시 중 배경음 집중"] end,
                                tip = function() return L[CHECK_TOOLTIPS.soundQuietMode] or CHECK_TOOLTIPS.soundQuietMode end,
                                options = quietModeOptions,
                                get = function()
                                    if ns.SoundBoost and ns.SoundBoost.QuietMode then
                                        return ns.SoundBoost.QuietMode()
                                    end
                                    local mode = ns.settings and ns.settings.soundQuietMode
                                    if mode == "mute" or mode == "soft" or mode == "keep" then return mode end
                                    return (ns.settings and ns.settings.soundQuiet ~= false) and "mute" or "keep"
                                end,
                                set = function(mode)
                                    if ns.SoundBoost and ns.SoundBoost.SetQuietMode then
                                        ns.SoundBoost.SetQuietMode(mode)
                                    elseif ns.settings then
                                        ns.settings.soundQuietMode = mode
                                        ns.settings.soundQuiet = (mode ~= "keep")
                                        ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "soundQuietMode")
                                    end
                                end },
                        },
                    },
                    {
                        column = 2,
                        text = function() return L["장비"] or "Equipment" end,
                        rows = {
                            { kind = "note", key = "liveSummary", lines = 2,
                                text = fishingLiveSummary },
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
                            { kind = "action", key = "minigames", tone = "gold",
                                text = { "미니게임 (/bzgames)", "Mini Games (/bzgames)" },
                                hidden = function() return type(rawget(_G, "BayzUI_MiniGames")) ~= "table" end,
                                run = function()
                                    local mg = rawget(_G, "BayzUI_MiniGames")
                                    if type(mg) == "table" and type(mg.Toggle) == "function" then pcall(mg.Toggle) end
                                end },
                            { kind = "action", key = "resetPos", tone = "steel",
                                text = function() return L["세계지도 버튼 위치"] .. " · " .. L["아이콘"] .. " " .. L["처음 위치로"] end,
                                run = function(w)
                                    ns.settings.configPoint = nil
                                    if ns.ResetHUDPosition then ns:ResetHUDPosition() elseif ns.db then ns.db.hudPos = nil end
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
                            { kind = "toggle", key = "showGoldHUD",
                                text = { "세션 창에 시간당 골드(G/hr) 및 어종 시계 표시", "Show G/hr & Fish Clock on HUD" },
                                tip = { "세션 창에 실시간 예상 골드 수익(G/hr), 누적 가치, 밤비늘·태양비늘 활성 알림을 표시합니다.", "Displays live session gold value, estimated G/hr, and active ecological fish windows on the fishing HUD." },
                                get = function() return ns.settings.showGoldHUD ~= false end,
                                set = function(v)
                                    ns.settings.showGoldHUD = v and true or false
                                    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "showGoldHUD")
                                end },
                            { kind = "number", key = "hudScale",
                                text = function() return L["세션 창 크기"] or "HUD scale" end,
                                min = 70, max = 150, step = 5, bigStep = 10,
                                get = function() return floor(((ns.settings.hudScale or 1) * 100) + 0.5) end,
                                format = function(v) return tostring(v) .. "%" end,
                                set = function(v)
                                    ns.settings.hudScale = v / 100
                                    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "hudScale")
                                end },
                            { kind = "number", key = "hudAlpha",
                                text = { "세션 창 배경 불투명도", "HUD background opacity" },
                                tip = { "세션 창 배경의 불투명도만 조절합니다. 글자와 아이콘은 항상 선명하게 유지됩니다.", "Adjusts only the HUD backdrop opacity while keeping text and icons fully readable." },
                                min = 30, max = 100, step = 5, bigStep = 10,
                                get = function() return floor((((ns.settings.hudAlpha ~= nil and ns.settings.hudAlpha) or 0.96) * 100) + 0.5) end,
                                format = function(v) return tostring(v) .. "%" end,
                                set = function(v)
                                    ns.settings.hudAlpha = v / 100
                                    ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "hudAlpha")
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
                            { kind = "action", key = "clearZone", tone = "red",
                                text = function() return L["현재 지역 낚시 지점"] .. " " .. L["지우기"] end,
                                run = function() SettingsDialog.ask("BAYZUIFISHING_RESET_ZONE") end },
                            { kind = "action", key = "clearShared", tone = "red",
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
    local reloadNotice = L["언어 설정이 저장되었습니다. 채팅창에 /reload 를 입력하면 적용됩니다."]
    if settingsWin then
        settingsWin:Refresh()
        if settingsWin.Notice then settingsWin:Notice(reloadNotice) end
    end
    if canvasHandle and canvasHandle.Refresh then canvasHandle.Refresh() end
    if ns.UpdateMapLegend then ns:UpdateMapLegend() end
    if ns.RefreshDonateLocale then ns:RefreshDonateLocale() end
    local hudFrame = rawget(_G, "BayzUI_FishingHUD")
    if hudFrame and hudFrame.Update and hudFrame:IsShown() then
        hudFrame:Update()
    end
    local fishWin = rawget(_G, "BayzUI_FishingWindow")
    if fishWin and fishWin.Refresh and fishWin:IsShown() then
        fishWin:Refresh()
    end
    ns:PublishAddonEvent("AM_DATA_CHANGED")
    local langLabel = code == "auto" and L["자동 (게임 언어)"] or ((ns.LANGUAGE_NAMES and ns.LANGUAGE_NAMES[code]) or tostring(code))
    ns:Print(L["애드온 언어: %s"]:format(langLabel))
    ns:Print(reloadNotice)
end

ns:SubscribeAddonEvent("AM_SETTINGS_CHANGED", function(key)
    if key == "language" then ns:SetLanguage(ns.settings.language) end
end)
