local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, pcall, rawget, unpack =
    type, pairs, ipairs, tonumber, tostring, pcall, rawget, unpack
local math_abs, math_floor, math_max, math_min = math.abs, math.floor, math.max, math.min
local string_format = string.format

local SoundBoost = {}
ns.SoundBoost = SoundBoost
local L = ns.L

local MEDIA = "Interface\\AddOns\\BayzUI-Fishing\\Media\\"
local CVARS = { "Sound_MasterVolume", "Sound_SFXVolume", "Sound_MusicVolume", "Sound_AmbienceVolume", "Sound_EnableSFX", "Sound_EnableSoundWhenGameIsInBG" }
local SOFT_BG_VOLUME = 0.15
local QUIET_MODES = { mute = true, soft = true, keep = true }
local fishing = false
local generation = 0
local pendingRestore = false
local pendingBgRestore = false

local function cvarMatches(current, expected)
    if current == nil or expected == nil then return false end
    local curStr, expStr = tostring(current), tostring(expected)
    if curStr == expStr then return true end
    local curNum, expNum = tonumber(curStr), tonumber(expStr)
    if curNum ~= nil and expNum ~= nil and math_abs(curNum - expNum) < 0.005 then return true end
    return false
end

local function getCVar(name)
    local ok, value = pcall(GetCVar, name)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
    return nil
end

local function setCVar(name, value)
    if value == nil then return true end
    local ok, applied = pcall(function()
        local current = GetCVar(name)
        if current == nil then return true end
        if issecretvalue and issecretvalue(current) then return false end
        if cvarMatches(current, value) then return true end
        local res = SetCVar(name, value)
        if res == false then return false end
        local after = GetCVar(name)
        if after ~= nil and not (issecretvalue and issecretvalue(after)) then
            if cvarMatches(after, value) then return true end
            if InCombatLockdown and InCombatLockdown() then return false end
        end
        return true
    end)
    return ok and applied == true
end

local function settings() return ns.settings or {} end

function SoundBoost.QuietMode()
    local s = settings()
    local mode = s.soundQuietMode
    if QUIET_MODES[mode] then return mode end
    return (s.soundQuiet ~= false) and "mute" or "keep"
end

function SoundBoost.SetQuietMode(mode)
    if not QUIET_MODES[mode] or type(ns.settings) ~= "table" then return false end
    ns.settings.soundQuietMode = mode
    ns.settings.soundQuiet = (mode ~= "keep")
    if ns.PublishAddonEvent then
        ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "soundQuietMode")
    else
        SoundBoost.Refresh()
    end
    return true
end

function SoundBoost.QuietModeLabel(mode)
    local m = QUIET_MODES[mode] and mode or SoundBoost.QuietMode()
    if m == "mute" then return L["음소거 (0%)"] end
    if m == "soft" then return L["은은하게 (15%)"] end
    return L["배경음 유지"]
end

function SoundBoost.HasPendingRestore()
    return pendingRestore and true or false
end

function SoundBoost.IsBgSoundEnabled()
    local val = getCVar("Sound_EnableSoundWhenGameIsInBG")
    return val == "1" or val == 1 or val == true
end

function SoundBoost.IsBgSoundForcedByFishing()
    return type(ns.db) == "table" and ns.db.bgSoundBefore ~= nil
end

function SoundBoost.RestoreBgSound()
    if type(ns.db) ~= "table" or ns.db.bgSoundBefore == nil then
        pendingBgRestore = false
        return false
    end
    local prev = ns.db.bgSoundBefore
    if not setCVar("Sound_EnableSoundWhenGameIsInBG", prev) then
        pendingBgRestore = true
        return false
    end
    ns.db.bgSoundBefore = nil
    pendingBgRestore = false
    if ns.PublishAddonEvent then ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "bgSound") end
    return true
end

function SoundBoost.ToggleBgSound()
    if SoundBoost.IsBgSoundEnabled() then
        if SoundBoost.IsBgSoundForcedByFishing() then
            SoundBoost.RestoreBgSound()
        else
            setCVar("Sound_EnableSoundWhenGameIsInBG", 0)
            if ns.PublishAddonEvent then ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "bgSound") end
        end
    else
        if type(ns.db) == "table" and ns.db.bgSoundBefore == nil then
            ns.db.bgSoundBefore = getCVar("Sound_EnableSoundWhenGameIsInBG") or "0"
        end
        setCVar("Sound_EnableSoundWhenGameIsInBG", 1)
        if ns.PublishAddonEvent then ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "bgSound") end
    end
    return SoundBoost.IsBgSoundEnabled()
end

function SoundBoost.Volume()
    local v = tonumber(settings().soundBoostVolume) or 1
    return math_max(0.1, math_min(2, v))
end

function SoundBoost.Restore()
    local saved = ns.db and ns.db.soundBefore
    if type(saved) ~= "table" then
        pendingRestore = false
        return true
    end
    local keepBg = SoundBoost.IsBgSoundForcedByFishing()
    local allOk = true
    for _, name in ipairs(CVARS) do
        if saved[name] ~= nil and not (keepBg and name == "Sound_EnableSoundWhenGameIsInBG") then
            if not setCVar(name, saved[name]) then
                allOk = false
            end
        end
    end
    if allOk then
        ns.db.soundBefore = nil
        pendingRestore = false
        return true
    end
    pendingRestore = true
    return false
end

function SoundBoost.Apply()
    if not ns.db then return end
    local s = settings()
    if not s.soundBoost then
        SoundBoost.Restore()
        return
    end
    if type(ns.db.soundBefore) ~= "table" then
        local saved = {}
        for _, name in ipairs(CVARS) do saved[name] = getCVar(name) end
        ns.db.soundBefore = saved
    end
    pendingRestore = false
    setCVar("Sound_EnableSFX", 1)
    setCVar("Sound_EnableSoundWhenGameIsInBG", 1)
    local saved = ns.db.soundBefore

    if saved.Sound_MasterVolume == nil then saved.Sound_MasterVolume = getCVar("Sound_MasterVolume") end
    local level = SoundBoost.Volume()
    setCVar("Sound_SFXVolume", string_format("%.2f", math_min(1, level)))

    local baseMaster = tonumber(saved.Sound_MasterVolume) or 1
    if level > 1 then
        setCVar("Sound_MasterVolume", string_format("%.2f", baseMaster + (1 - baseMaster) * (level - 1)))
    elseif saved.Sound_MasterVolume ~= nil then
        setCVar("Sound_MasterVolume", saved.Sound_MasterVolume)
    end
    local mode = SoundBoost.QuietMode()
    if mode == "mute" then
        setCVar("Sound_MusicVolume", 0)
        setCVar("Sound_AmbienceVolume", 0)
    elseif mode == "soft" then
        local baseMusic = tonumber(saved.Sound_MusicVolume)
        if baseMusic ~= nil then
            setCVar("Sound_MusicVolume", string_format("%.2f", math_max(0, math_min(baseMusic, SOFT_BG_VOLUME))))
        end
        local baseAmbience = tonumber(saved.Sound_AmbienceVolume)
        if baseAmbience ~= nil then
            setCVar("Sound_AmbienceVolume", string_format("%.2f", math_max(0, math_min(baseAmbience, SOFT_BG_VOLUME))))
        end
    else
        if saved.Sound_MusicVolume ~= nil then setCVar("Sound_MusicVolume", saved.Sound_MusicVolume) end
        if saved.Sound_AmbienceVolume ~= nil then setCVar("Sound_AmbienceVolume", saved.Sound_AmbienceVolume) end
    end
end

function SoundBoost.IsFishing() return fishing end

function SoundBoost.Refresh()
    if fishing then SoundBoost.Apply() else SoundBoost.Restore() end
    if ns.RefreshSoundControls then ns.RefreshSoundControls() end
end

ns:SubscribeAddonEvent("UNIT_SPELLCAST_CHANNEL_START", function(unit, _, spellID)
    if ns.CoerceSafeString(unit) ~= "player" or not (ns.IsFishingSpell and ns.IsFishingSpell(spellID)) then return end
    fishing = true
    generation = generation + 1
    SoundBoost.Apply()
end)

ns:SubscribeAddonEvent("UNIT_SPELLCAST_CHANNEL_STOP", function(unit)
    if ns.CoerceSafeString(unit) ~= "player" or not fishing then return end
    fishing = false

    local mine = generation
    C_Timer.After(1.5, function()
        if not fishing and generation == mine then SoundBoost.Restore() end
    end)
end)

ns:SubscribeAddonEvent("PLAYER_REGEN_DISABLED", function()
    if fishing or pendingRestore or (ns.db and type(ns.db.soundBefore) == "table") then
        fishing = false
        generation = generation + 1
        SoundBoost.Restore()
    end
end)

ns:SubscribeAddonEvent("PLAYER_REGEN_ENABLED", function()
    if pendingRestore or (not fishing and ns.db and type(ns.db.soundBefore) == "table") then
        SoundBoost.Restore()
    end
    if pendingBgRestore then
        SoundBoost.RestoreBgSound()
    elseif SoundBoost.IsBgSoundForcedByFishing() and not (ns.HasPole and ns:HasPole()) then
        SoundBoost.RestoreBgSound()
    end
end)

ns:SubscribeAddonEvent("AM_DB_READY", function()
    SoundBoost.Restore()
    if not (ns.HasPole and ns:HasPole()) then
        SoundBoost.RestoreBgSound()
    end
end)
ns:SubscribeAddonEvent("PLAYER_LOGOUT", function()
    fishing = false
    generation = generation + 1
    SoundBoost.Restore()
    SoundBoost.RestoreBgSound()
end)
ns:SubscribeAddonEvent("PLAYER_EQUIPMENT_CHANGED", function(slot)
    if slot ~= 16 and slot ~= 28 and slot ~= nil then return end
    if SoundBoost.IsBgSoundForcedByFishing() and not (ns.HasPole and ns:HasPole()) and not (InCombatLockdown and InCombatLockdown()) then
        SoundBoost.RestoreBgSound()
    end
end)
ns:SubscribeAddonEvent("CVAR_UPDATE", function(cvarName)
    local safe = ns.CoerceSafeString and ns.CoerceSafeString(cvarName) or (not (issecretvalue and issecretvalue(cvarName)) and cvarName)
    if type(safe) == "string" and safe:lower() == "sound_enablesoundwhengameisinbg" then
        if ns.PublishAddonEvent then ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "bgSound") end
    end
end)
ns:SubscribeAddonEvent("AM_SETTINGS_CHANGED", function(key)
    if key == "soundQuiet" then
        if type(ns.settings) == "table" then
            if ns.settings.soundQuiet == false then
                ns.settings.soundQuietMode = "keep"
            elseif ns.settings.soundQuietMode == "keep" or ns.settings.soundQuietMode == nil then
                ns.settings.soundQuietMode = "mute"
            end
        end
        SoundBoost.Refresh()
    elseif key == "soundQuietMode" then
        if type(ns.settings) == "table" then
            ns.settings.soundQuiet = (SoundBoost.QuietMode() ~= "keep")
        end
        SoundBoost.Refresh()
    elseif key == "soundBoost" or key == "soundBoostVolume" then
        SoundBoost.Refresh()
    end
end)

local panel

function ns.AttachSoundControls(hud)
    local Style = ns.Style
    panel = CreateFrame("Frame", nil, hud, "BackdropTemplate")
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Panel) == "function" then
        panel.lookPanel = look.Panel(panel, "window")
        if type(look.WindowRim) == "function" then
            panel.lookRim = look.WindowRim(panel, Style.accent)
        end
    else
        Style:Panel(panel)
        if ns.Skin then ns.Skin.Window(panel) end
    end
    panel:SetWidth(48)
    panel:SetPoint("TOPLEFT", hud, "TOPRIGHT", 3, 0)
    panel:SetPoint("BOTTOMLEFT", hud, "BOTTOMRIGHT", 3, 0)
    panel:EnableMouse(true)

    local function smallButton(text, onClick)
        local b = CreateFrame("Button", nil, panel, "BackdropTemplate")
        Style:Panel(b, { 1, 1, 1, 0.04 }, Style.border)
        b:SetSize(40, 18)
        b.label = Style:Text(b, 11, Style.text, { outline = true })
        b.label:SetPoint("CENTER")
        b.label:SetJustifyH("CENTER")
        b.label:SetText(text)
        b.t = b.label
        if ns.Skin then ns.Skin.Button(b) end
        b:SetScript("OnClick", onClick)
        b:HookScript("OnEnter", function(self)
            if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(Style.accent)) end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L["낚시 소리"], unpack(Style.accent))
            GameTooltip:AddLine(L["낚시를 던져 기다리는 동안만 효과음을 키웁니다."], 0.929, 0.957, 0.969, true)
            GameTooltip:AddLine(L["배경음 집중: %s"]:format(SoundBoost.QuietModeLabel()), 0.376, 0.808, 0.639, true)
            GameTooltip:AddLine(L["낚시 종료·전투 시작·로그아웃 시 원래 음량으로 자동 복원됩니다."], 0.929, 0.957, 0.969, true)
            GameTooltip:AddLine(L["클릭: 켜기/끄기 · +/-: 크기"], unpack(Style.muted))
            GameTooltip:AddLine(L["100%를 넘기면 주 음량까지 올립니다."], unpack(Style.muted))
            GameTooltip:AddDoubleLine(" ", "BayzUI - Fishing", 0, 0, 0, 0.5, 0.5, 0.5)
            GameTooltip:Show()
            if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
        end)
        b:HookScript("OnLeave", function(self)
            if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(Style.border)) end
            GameTooltip:Hide()
        end)
        return b
    end

    local function changeVolume(delta)
        local v = math_floor((SoundBoost.Volume() + delta) * 10 + 0.5) / 10
        ns.settings.soundBoostVolume = math_max(0.1, math_min(2, v))
        if not ns.settings.soundBoost then ns.settings.soundBoost = true end
        ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "soundBoostVolume")
    end

    panel.plus = smallButton("+", function() changeVolume(0.1) end)
    panel.plus:SetPoint("TOP", 0, -5)
    panel.value = Style:Text(panel, 11, Style.text, { outline = true })
    panel.value:SetPoint("TOP", panel.plus, "BOTTOM", 0, -4)
    panel.value:SetJustifyH("CENTER")
    panel.minus = smallButton("-", function() changeVolume(-0.1) end)
    panel.minus:SetPoint("TOP", panel.value, "BOTTOM", 0, -4)
    panel.toggle = smallButton("", function()
        ns.settings.soundBoost = not ns.settings.soundBoost
        ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "soundBoost")
    end)
    panel.toggle:SetPoint("BOTTOM", 0, 3)

    panel.toggle.icon = panel.toggle:CreateTexture(nil, "ARTWORK")
    panel.toggle.icon:SetSize(14, 14)
    panel.toggle.icon:SetPoint("CENTER")
    hud.soundPanel = panel
    ns.RefreshSoundControls()
end

function ns.RefreshSoundControls()
    if not panel then return end
    local on = settings().soundBoost and true or false
    local Style = ns.Style
    panel.value:SetText(math_floor(SoundBoost.Volume() * 100 + 0.5) .. "%")
    panel.value:SetTextColor(unpack(on and Style.text or Style.muted))
    panel.toggle.t:SetText("")
    panel.toggle.icon:SetTexture(MEDIA .. (on and "SpeakerOn" or "SpeakerOff"))
    panel.toggle.icon:SetVertexColor(unpack(on and Style.accent or Style.muted))
end
