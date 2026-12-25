local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local LiveFishingHUD = ns.LiveFishingHUD or {}
ns.LiveFishingHUD = LiveFishingHUD
local L = ns.L
local StyleService = ns.Style

local hud
local HUD_W = 356
local pendingCombatRefresh = false
local pendingCombatResetPos = false

local function inCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() and true or false
end

local function isKo()
    return L and L["설정"] == "설정"
end

local function hasFishingFoodBuff()
    if C_UnitAuras and type(C_UnitAuras.GetPlayerAuraBySpellID) == "function" then
        local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, 45694)
        if ok and aura ~= nil and not (issecretvalue and issecretvalue(aura)) then return true end
    end
    return false
end

local function fishingFoodCount()
    local countFn = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not countFn then return 0 end
    if ns.CoerceSafeNumber and ns.UnwrapSafeValue then
        return ns.CoerceSafeNumber(ns.UnwrapSafeValue(countFn, 34832)) or 0
    end
    local ok, n = pcall(countFn, 34832)
    return (ok and type(n) == "number" and not (issecretvalue and issecretvalue(n))) and n or 0
end

local function safeBestLureInfo()
    local best = ns.DoubleClickCastEngine and ns.DoubleClickCastEngine.resolveBestLure and ns.DoubleClickCastEngine.resolveBestLure()
    if not best then return nil, 0 end
    local countFn = (C_Item and C_Item.GetItemCount) or GetItemCount
    local cnt = 0
    if countFn then
        if ns.CoerceSafeNumber and ns.UnwrapSafeValue then
            cnt = ns.CoerceSafeNumber(ns.UnwrapSafeValue(countFn, best.id)) or 0
        else
            local ok, n = pcall(countFn, best.id)
            if ok and type(n) == "number" and not (issecretvalue and issecretvalue(n)) then cnt = n end
        end
    end
    return best, cnt
end

local function applyHudBackdropAlpha(frame)
    if not frame then return end
    local a = (ns.settings and tonumber(ns.settings.hudAlpha)) or (StyleService.bg and StyleService.bg[4]) or 0.96
    if a < 0.30 then a = 0.30 elseif a > 1.00 then a = 1.00 end
    local function paintTarget(target)
        if not target then return end
        if target.lookPanel then
            if target.lookPanel.ground and target.lookPanel.ground.SetAlpha then
                target.lookPanel.ground:SetAlpha(a)
            end
            if target.lookPanel.edge and target.lookPanel.edge.SetAlpha then
                target.lookPanel.edge:SetAlpha(math.max(0.45, a))
            end
            if target.SetBackdropColor then target:SetBackdropColor(0, 0, 0, 0) end
            if target.SetBackdropBorderColor then target:SetBackdropBorderColor(0, 0, 0, 0) end
        elseif target.SetBackdropColor then
            local bg = StyleService.bg or { 0.071, 0.094, 0.122, 0.96 }
            target:SetBackdropColor(bg[1], bg[2], bg[3], a)
        end
        target:SetAlpha(1)
    end
    paintTarget(frame)
    if frame.soundPanel then paintTarget(frame.soundPanel) end
end

local function makeHudButton(parent, height, tone, textColor, template)
    local btn = CreateFrame("Button", nil, parent, template or "BackdropTemplate")
    StyleService:Panel(btn, { 1, 1, 1, 0.04 }, StyleService.border)
    btn:SetHeight(height or 20)
    btn.label = StyleService:Text(btn, 10, textColor or StyleService.text, { outline = true })
    btn.label:SetPoint("CENTER", 0, 0)
    btn.label:SetJustifyH("CENTER")
    btn.t = btn.label
    if ns.Skin and ns.Skin.Button then
        ns.Skin.Button(btn, tone or "steel")
    end
    btn:HookScript("OnMouseDown", function(self)
        if self.label then self.label:SetPoint("CENTER", 1, -1) end
    end)
    btn:HookScript("OnMouseUp", function(self)
        if self.label then self.label:SetPoint("CENTER", 0, 0) end
    end)
    btn:HookScript("OnLeave", function(self)
        if self.label then self.label:SetPoint("CENTER", 0, 0) end
    end)
    return btn
end

local function sizeButtonToLabel(btn, minW, pad)
    if not (btn and btn.label) then return minW or 40 end
    local getW = btn.label.GetUnboundedStringWidth or btn.label.GetStringWidth
    local tw = (type(getW) == "function" and tonumber(getW(btn.label))) or 0
    local w = math.max(minW or 36, math.ceil(tw + (pad or 14)))
    btn:SetWidth(w)
    return w
end

function LiveFishingHUD.buildHUD()
    local windowFrame = CreateFrame("Button", "BayzUI_FishingHUD", UIParent, "BackdropTemplate")
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Panel) == "function" then
        windowFrame.lookPanel = look.Panel(windowFrame, "window")
        if type(look.WindowRim) == "function" then
            windowFrame.lookRim = look.WindowRim(windowFrame, StyleService.accent)
        end
    else
        StyleService:Panel(windowFrame)
    end
    local topAccent = windowFrame:CreateTexture(nil, "ARTWORK", nil, 2)
    topAccent:SetPoint("TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", -1, -1)
    topAccent:SetHeight(2)
    topAccent:SetColorTexture(StyleService.accent[1], StyleService.accent[2], StyleService.accent[3], 0.95)
    windowFrame.topAccent = topAccent

    applyHudBackdropAlpha(windowFrame)
    windowFrame:SetSize(HUD_W, 88)
    windowFrame:SetFrameStrata("MEDIUM")
    windowFrame:SetClampedToScreen(true)
    windowFrame:SetMovable(true)
    windowFrame:RegisterForDrag("LeftButton")
    windowFrame:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local coordPos = ns.db.hudPos
    if coordPos then
        windowFrame:SetPoint(coordPos[1], UIParent, coordPos[2], coordPos[3], coordPos[4])
    else
        windowFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
    end

    local hudDragging = false
    windowFrame:SetScript("OnDragStart", function(self)
        if inCombat() then return end
        hudDragging = true
        self:StartMoving()
    end)
    -- 끌던 중 전투가 시작되면 창이 잠기기 전에 끌기를 끝낸다. 이미 잠겼으면 전투가 끝난 뒤 끝낸다.
    local function finishHudDrag()
        if not hudDragging or inCombat() then return end
        hudDragging = false
        windowFrame:StopMovingOrSizing()
        local anchorTarget, _, relativePoint, coordX, coordY = windowFrame:GetPoint()
        if anchorTarget then
            ns.db.hudPos = { anchorTarget, relativePoint, coordX, coordY }
        end
    end
    windowFrame:SetScript("OnDragStop", finishHudDrag)
    ns:SubscribeAddonEvent("PLAYER_REGEN_DISABLED", finishHudDrag)
    ns:SubscribeAddonEvent("PLAYER_REGEN_ENABLED", finishHudDrag)
    windowFrame:SetScript("OnClick", function(_, button)
        if button == "RightButton" then ns:OpenSettings() else ns:ToggleWindow("session") end
    end)
    windowFrame:SetScript("OnEnter", function(self)
        if self.lookRim and self.lookRim.SetLit then
            self.lookRim:SetLit(true)
        elseif self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(unpack(StyleService.accent))
        end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("BayzUI - Fishing", unpack(StyleService.accent))
        GameTooltip:AddLine(L["왼쪽 클릭: 기록 창"], 0.929, 0.957, 0.969)
        GameTooltip:AddLine(L["오른쪽 클릭: 설정"], 0.655, 0.725, 0.773)
        GameTooltip:AddLine(L["드래그: 창 위치 이동"], 0.655, 0.725, 0.773)
        if ns.GetLiveFishingPools and C_Map and C_Map.GetBestMapForUnit then
            local okM, mapID = pcall(C_Map.GetBestMapForUnit, "player")
            local safeMap = okM and (ns.CoerceSafeNumber and ns.CoerceSafeNumber(mapID) or (type(mapID) == "number" and mapID)) or nil
            local livePools = safeMap and ns:GetLiveFishingPools(safeMap) or nil
            if type(livePools) == "table" and #livePools > 0 then
                local hdr = ns.FormatLivePoolsHeader and ns:FormatLivePoolsHeader(livePools)
                if hdr then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine(hdr, 0.271, 0.780, 0.878)
                end
                local shownPools = math.min(3, #livePools)
                for pi = 1, shownPools do
                    local p = livePools[pi]
                    local coord = (p.x and p.y) and string.format("%.0f, %.0f", p.x * 100, p.y * 100) or ""
                    local agoTxt = (p.ageMin and p.ageMin > 0) and (L["%d분 전"]:format(p.ageMin)) or L["방금"]
                    local rhs = coord ~= "" and (coord .. " · " .. agoTxt) or agoTxt
                    GameTooltip:AddDoubleLine(p.name, rhs, 0.929, 0.957, 0.969, 0.655, 0.725, 0.773)
                end
            end
        end
        GameTooltip:Show()
    end)
    windowFrame:SetScript("OnLeave", function(self)
        if self.lookRim and self.lookRim.SetLit then
            self.lookRim:SetLit(false)
        elseif self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(unpack(StyleService.border))
        end
        GameTooltip:Hide()
    end)

    -- Top quick-toggle strip: BG Sound 1-click toggle + Lure timer badge
    local bgSoundBtn = makeHudButton(windowFrame, 18, "steel", StyleService.muted)
    bgSoundBtn:SetPoint("TOPRIGHT", -8, -6)
    bgSoundBtn.label:SetText(L["배경음"])
    sizeButtonToLabel(bgSoundBtn, 32, 12)
    bgSoundBtn:HookScript("OnEnter", function(self)
        local sb = ns.SoundBoost
        local on = sb and sb.IsBgSoundEnabled and sb.IsBgSoundEnabled()
        local forced = sb and sb.IsBgSoundForcedByFishing and sb.IsBgSoundForcedByFishing()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["백그라운드 소리"] .. ": " .. (on and L["|cff00ff00켜짐|r"] or L["|cffff4040꺼짐|r"]), unpack(StyleService.accent))
        GameTooltip:AddLine(L["게임 창이 뒤에 있어도 찌 소리가 들리게 합니다. 낚시를 마치면 원래 설정으로 돌아갑니다."], 0.929, 0.957, 0.969, true)
        if forced then
            GameTooltip:AddLine(L["낚시 종료 시 자동으로 원래 값으로 복원됩니다."], 0.376, 0.808, 0.639, true)
        end
        GameTooltip:AddLine(L["클릭: 백그라운드 소리 켜기/끄기"], unpack(StyleService.muted))
        GameTooltip:AddDoubleLine(" ", "BayzUI - Fishing", 0, 0, 0, 0.5, 0.5, 0.5)
        GameTooltip:Show()
        if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
    end)
    bgSoundBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    bgSoundBtn:SetScript("OnClick", function(self)
        if ns.SoundBoost and ns.SoundBoost.ToggleBgSound then
            ns.SoundBoost.ToggleBgSound()
        end
        windowFrame:Update()
        if GameTooltip and GameTooltip:IsOwned(self) then
            local onEnter = self:GetScript("OnEnter")
            if onEnter then onEnter(self) end
        end
    end)
    windowFrame.bgSoundBtn = bgSoundBtn

    local lureBtn = makeHudButton(windowFrame, 18, "steel", StyleService.muted, "SecureActionButtonTemplate,BackdropTemplate")
    lureBtn:SetPoint("RIGHT", bgSoundBtn, "LEFT", -4, 0)
    lureBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    lureBtn:SetAttribute("useOnKeyDown", false)
    lureBtn:SetAttribute("type1", "macro")
    windowFrame.lureBtn = lureBtn
    windowFrame.lure = lureBtn.label
    lureBtn:HookScript("OnEnter", function(self)
        local rem = ns.LureRemaining and ns:LureRemaining()
        local best, cnt = safeBestLureInfo()
        local autoOn = ns.settings and ns.settings.autoLure
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["미끼 상태"], unpack(StyleService.accent))
        if rem then
            GameTooltip:AddLine(L["미끼 %s"]:format("|cff45c7e0" .. ns:FormatDuration(rem) .. "|r"), 0.929, 0.957, 0.969)
        else
            GameTooltip:AddLine(L["|cffd9a066미끼 없음|r"], 0.929, 0.957, 0.969)
        end
        if best then
            GameTooltip:AddLine(L["준비된 미끼: %s (+%d · %d개)"]:format(ns:ItemName(best.id), best.bonus or 0, cnt), 0.929, 0.957, 0.969)
        else
            GameTooltip:AddLine(L["가방에 사용할 수 있는 미끼가 없어요."], 0.85, 0.55, 0.45)
        end
        GameTooltip:AddLine(L["자동 미끼"] .. ": " .. (autoOn and L["|cff00ff00켜짐|r"] or L["|cffff4040꺼짐|r"]), unpack(StyleService.muted))
        GameTooltip:AddLine(isKo() and "왼쪽 클릭: 최고 미끼 즉시 사용 (비전투)" or "Left-Click: Apply best lure now (OOC)", 0.45, 0.85, 0.96)
        GameTooltip:AddLine(isKo() and "오른쪽 클릭: 미끼 자동 사용 켜기/끄기" or "Right-Click: Toggle auto-lure", unpack(StyleService.muted))
        GameTooltip:AddDoubleLine(" ", "BayzUI - Fishing", 0, 0, 0, 0.5, 0.5, 0.5)
        GameTooltip:Show()
        if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
    end)
    lureBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    lureBtn:HookScript("PostClick", function(self, mouseBtn)
        if mouseBtn ~= "RightButton" then return end
        if not ns.settings then return end
        ns.settings.autoLure = not ns.settings.autoLure
        ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "autoLure")
        if ns.Print then
            ns:Print(L["자동 미끼"] .. ": " .. (ns.settings.autoLure and L["|cff00ff00켜짐|r"] or L["|cffff4040꺼짐|r"]))
        end
        windowFrame:Update()
        if GameTooltip and GameTooltip:IsOwned(self) then
            local onEnter = self:GetScript("OnEnter")
            if onEnter then onEnter(self) end
        end
    end)

    local rodBtn = makeHudButton(windowFrame, 18, "steel", StyleService.text)
    rodBtn:SetPoint("RIGHT", lureBtn, "LEFT", -4, 0)
    rodBtn.label:SetText(isKo() and "낚싯대" or "Rod")
    sizeButtonToLabel(rodBtn, 36, 10)
    rodBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["낚싯대 / 평소 무기"], unpack(StyleService.accent))
        local worn = GetInventoryItemID and GetInventoryItemID("player", 16)
        if worn then
            GameTooltip:AddLine(ns:ItemName(worn), 0.929, 0.957, 0.969)
        end
        GameTooltip:AddLine(isKo() and "클릭: 최고 낚싯대 착용 / 평소 무기 복귀 (비전투)" or "Click: Swap best rod / weapons (OOC)", unpack(StyleService.muted))
        GameTooltip:Show()
    end)
    rodBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    rodBtn:SetScript("OnClick", function()
        if InCombatLockdown and InCombatLockdown() then
            if UIErrorsFrame and UIErrorsFrame.AddMessage then
                pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, isKo() and "전투 중에는 장비를 바꿀 수 없습니다." or "Cannot swap gear in combat.", 1, 0.78, 0.25, 1)
            end
            return
        end
        if ns.EquipBestPole then ns:EquipBestPole() end
        windowFrame:Update()
    end)
    windowFrame.rodBtn = rodBtn

    local foodBadge = makeHudButton(windowFrame, 18, "steel", StyleService.muted)
    foodBadge:SetPoint("RIGHT", rodBtn, "LEFT", -4, 0)
    foodBadge.label:SetText(isKo() and "음식" or "Food")
    sizeButtonToLabel(foodBadge, 32, 10)
    foodBadge:HookScript("OnEnter", function(self)
        local cnt = fishingFoodCount()
        local active = hasFishingFoodBuff()
        local autoFood = ns.settings and ns.settings.autoFishFood
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(isKo() and "낚시 버프 음식" or "Fishing Buff Food", unpack(StyleService.accent))
        GameTooltip:AddLine((isKo() and "상태: " or "Status: ") .. (active and (isKo() and "|cff00ff00활성|r" or "|cff00ff00Active|r") or (isKo() and "|cff8c94a3없음|r" or "|cff8c94a3None|r")), 0.929, 0.957, 0.969)
        GameTooltip:AddLine(string.format(isKo() and "보유: %d개 · 자동 사용: %s" or "In bags: %d · Auto: %s", cnt, autoFood and (isKo() and "켬" or "On") or (isKo() and "끔" or "Off")), unpack(StyleService.muted))
        GameTooltip:AddLine(isKo() and "클릭: 음식 자동 사용 켜기/끄기" or "Click: Toggle auto-use food", unpack(StyleService.muted))
        GameTooltip:Show()
    end)
    foodBadge:HookScript("OnLeave", function() GameTooltip:Hide() end)
    foodBadge:SetScript("OnClick", function(self)
        if not ns.settings then return end
        ns.settings.autoFishFood = not ns.settings.autoFishFood
        ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "autoFishFood")
        windowFrame:Update()
        if GameTooltip and GameTooltip:IsOwned(self) then
            local onEnter = self:GetScript("OnEnter")
            if onEnter then onEnter(self) end
        end
    end)
    windowFrame.foodBadge = foodBadge

    windowFrame.skill = StyleService:Text(windowFrame, 11, StyleService.muted, { outline = true })
    windowFrame.skill:SetPoint("TOPLEFT", 10, -9)
    windowFrame.skill:SetPoint("RIGHT", foodBadge, "LEFT", -6, 0)

    local labelKeys = { "시간", "낚음", "성공률", "시간당" }
    windowFrame.vals = {}
    windowFrame.lbls = {}
    for index, lookupKey in ipairs(labelKeys) do
        local entryValue = StyleService:Text(windowFrame, 14, StyleService.text, { outline = true })
        local leftPos = StyleService:Text(windowFrame, 9, StyleService.muted, { outline = true })
        leftPos:SetPoint("TOPLEFT", entryValue, "BOTTOMLEFT", 0, -2)
        leftPos:SetText(L[lookupKey])
        leftPos.key = lookupKey
        windowFrame.vals[index] = entryValue
        windowFrame.lbls[index] = leftPos
    end

    local function layoutStatCells(width)
        local cellW = (width - 20) / 4
        for index = 1, 4 do
            local entryValue = windowFrame.vals[index]
            entryValue:ClearAllPoints()
            entryValue:SetPoint("TOPLEFT", 10 + (index - 1) * cellW, -29)
        end
    end
    layoutStatCells(HUD_W)

    local line = StyleService:Line(windowFrame)
    line:SetPoint("BOTTOMLEFT", 0, 26)
    line:SetPoint("BOTTOMRIGHT", 0, 26)

    windowFrame.goldLine = StyleService:Line(windowFrame)
    windowFrame.goldLine:SetPoint("TOPLEFT", 0, -59)
    windowFrame.goldLine:SetPoint("TOPRIGHT", 0, -59)
    windowFrame.goldText = StyleService:Text(windowFrame, 11, StyleService.muted, { outline = true })
    windowFrame.goldText:SetPoint("TOPLEFT", 10, -64)
    windowFrame.clockTag = StyleService:Text(windowFrame, 10, StyleService.muted, { outline = true })
    windowFrame.clockTag:SetPoint("TOPRIGHT", -10, -65)
    windowFrame.clockTag:SetJustifyH("RIGHT")

    local poolBadge = makeHudButton(windowFrame, 16, "blue", StyleService.accent)
    poolBadge:SetPoint("RIGHT", windowFrame.clockTag, "LEFT", -6, 0)
    poolBadge.label:SetText(isKo() and "어군 0" or "Pools 0")
    sizeButtonToLabel(poolBadge, 44, 10)
    poolBadge:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(isKo() and "실시간 어군 제보" or "Live Fishing Pools", unpack(StyleService.accent))
        GameTooltip:AddLine(isKo() and "클릭: 현재 지역 지도에서 어군 위치 보기" or "Click: Show current zone pools on map", unpack(StyleService.muted))
        GameTooltip:Show()
    end)
    poolBadge:HookScript("OnLeave", function() GameTooltip:Hide() end)
    poolBadge:SetScript("OnClick", function()
        local mapID = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
        if ns.ShowFishOnMap then ns:ShowFishOnMap(nil, mapID) end
    end)
    poolBadge:Hide()
    windowFrame.poolBadge = poolBadge
    windowFrame.goldText:SetPoint("RIGHT", poolBadge, "LEFT", -6, 0)

    windowFrame.lastIcon = windowFrame:CreateTexture(nil, "ARTWORK")
    windowFrame.lastIcon:SetSize(14, 14)
    windowFrame.lastIcon:SetPoint("BOTTOMLEFT", 10, 6)
    StyleService:Round(windowFrame, windowFrame.lastIcon)

    windowFrame.stop = makeHudButton(windowFrame, 20, "red", { 1, 0.96, 0.95, 1 })
    windowFrame.stop:SetPoint("BOTTOMRIGHT", -6, 3)
    windowFrame.stop.label:SetText(L["낚시 종료"])
    sizeButtonToLabel(windowFrame.stop, 56, 16)
    windowFrame.stop:HookScript("OnEnter", function(self)
        if not ns.Skin and self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(0.878, 0.388, 0.361, 1)
        end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["낚시 종료"], 1, 1, 1)
        GameTooltip:AddLine(L["이번 세션을 마치고 평소 무기로 바꿉니다."], unpack(StyleService.muted))
        GameTooltip:AddDoubleLine(" ", "BayzUI - Fishing", 0, 0, 0, 0.5, 0.5, 0.5)
        GameTooltip:Show()
        if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
    end)
    windowFrame.stop:HookScript("OnLeave", function(self)
        if not ns.Skin and self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(unpack(StyleService.border))
        end
        GameTooltip:Hide()
    end)
    windowFrame.stop:SetScript("OnClick", function() ns:StopFishing() end)

    local rightOfText = windowFrame.stop
    if _G.BayzUI_MiniGames then
        local games = makeHudButton(windowFrame, 20, "blue", StyleService.accent)
        games:SetPoint("RIGHT", windowFrame.stop, "LEFT", -4, 0)
        games.label:SetText((type(_G.BayzUI_MiniGames.T) == "function" and _G.BayzUI_MiniGames.T("title")) or L["미니게임"])
        sizeButtonToLabel(games, 50, 14)
        games:HookScript("OnEnter", function(self)
            if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(StyleService.accent)) end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(L["미니게임"], 1, 1, 1)
            GameTooltip:AddLine(L["찌를 기다리는 동안 미니게임 창을 엽니다. 원버튼 키는 그대로 낚시에 쓰입니다."], StyleService.muted[1], StyleService.muted[2], StyleService.muted[3], true)
            GameTooltip:AddDoubleLine(" ", "BayzUI - Fishing", 0, 0, 0, 0.5, 0.5, 0.5)
            GameTooltip:Show()
            if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
        end)
        games:HookScript("OnLeave", function(self)
            if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(StyleService.border)) end
            GameTooltip:Hide()
        end)
        games:SetScript("OnClick", function()
            if _G.BayzUI_MiniGames then _G.BayzUI_MiniGames.Toggle() end
        end)
        windowFrame.games = games
        rightOfText = games
    end

    local history = makeHudButton(windowFrame, 20, "steel", StyleService.text)
    history:SetPoint("RIGHT", rightOfText, "LEFT", -4, 0)
    history.label:SetText(L["기록"])
    sizeButtonToLabel(history, 38, 14)
    history:HookScript("OnEnter", function(self)
        if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(StyleService.accent)) end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["기록"], 1, 1, 1)
        GameTooltip:AddLine(L["최근 3일 동안 낚은 물고기와, 낚시하는 동안의 전투·주 이름이나 보조 이름이 나온 채팅·귓속말을 종류별로 봅니다."], 0.655, 0.725, 0.773, true)
        GameTooltip:AddDoubleLine(" ", "BayzUI - Fishing", 0, 0, 0, 0.5, 0.5, 0.5)
        GameTooltip:Show()
        if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
    end)
    history:HookScript("OnLeave", function(self)
        if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(StyleService.border)) end
        GameTooltip:Hide()
    end)
    history:SetScript("OnClick", function() if ns.ToggleLogWindow then ns:ToggleLogWindow() end end)
    windowFrame.history = history
    rightOfText = history

    local journalBtn = makeHudButton(windowFrame, 20, "steel", StyleService.accent)
    journalBtn:SetPoint("RIGHT", rightOfText, "LEFT", -4, 0)
    journalBtn.label:SetText(L["도감"] or (isKo() and "도감" or "Journal"))
    sizeButtonToLabel(journalBtn, 38, 12)
    journalBtn:HookScript("OnEnter", function(self)
        if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(StyleService.accent)) end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["낚시 기록 창"] .. " (/bzfish)", unpack(StyleService.accent))
        GameTooltip:AddLine(isKo() and "클릭: 세션·도감·지역 창 열기" or "Click: Open Session, Journal & Zone window", unpack(StyleService.muted))
        GameTooltip:Show()
    end)
    journalBtn:HookScript("OnLeave", function(self)
        if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(StyleService.border)) end
        GameTooltip:Hide()
    end)
    journalBtn:SetScript("OnClick", function()
        if ns.OpenWindowTab then ns:OpenWindowTab("session") elseif ns.ToggleWindow then ns:ToggleWindow("session") end
    end)
    windowFrame.journalBtn = journalBtn
    rightOfText = journalBtn

    windowFrame.last = StyleService:Text(windowFrame, 11, StyleService.text, { outline = true })
    if windowFrame.last.SetWordWrap then windowFrame.last:SetWordWrap(false) end
    windowFrame.last:SetPoint("LEFT", windowFrame.lastIcon, "RIGHT", 6, 0)
    windowFrame.last:SetPoint("RIGHT", rightOfText, "LEFT", -6, 0)

    local function refitHudWidth()
        if inCombat() then
            pendingCombatRefresh = true
            return
        end
        local actionW = (windowFrame.stop:GetWidth() or 60) + (windowFrame.history:GetWidth() or 40) + (windowFrame.journalBtn:GetWidth() or 40) + 14
        if windowFrame.games then actionW = actionW + (windowFrame.games:GetWidth() or 54) + 4 end
        local topW = (windowFrame.bgSoundBtn:GetWidth() or 36) + (windowFrame.lureBtn:GetWidth() or 60) + (windowFrame.rodBtn:GetWidth() or 40) + (windowFrame.foodBadge:GetWidth() or 36) + 28
        local needW = math.max(HUD_W, actionW + 124, topW + 128)
        if math.abs((windowFrame:GetWidth() or HUD_W) - needW) > 1 then
            windowFrame:SetWidth(needW)
            layoutStatCells(needW)
        end
    end
    refitHudWidth()

    local cache = {}
    local skillDirty = true
    local function setTextIfChanged(key, fs, text)
        if cache[key] ~= text then
            cache[key] = text
            fs:SetText(text)
            return true
        end
        return false
    end

    function windowFrame:MarkSkillDirty()
        skillDirty = true
    end

    function windowFrame:Update(fromTick)
        for index, leftPos in ipairs(self.lbls or {}) do
            setTextIfChanged("lbl" .. index, leftPos, L[leftPos.key])
        end
        local btnsResized = false
        if self.stop and self.stop.label then
            if setTextIfChanged("stop", self.stop.label, L["낚시 종료"]) then
                sizeButtonToLabel(self.stop, 56, 16)
                btnsResized = true
            end
        end
        if self.games and self.games.label then
            local gTitle = (_G.BayzUI_MiniGames and type(_G.BayzUI_MiniGames.T) == "function" and _G.BayzUI_MiniGames.T("title")) or L["미니게임"]
            if setTextIfChanged("games", self.games.label, gTitle) then
                sizeButtonToLabel(self.games, 50, 14)
                btnsResized = true
            end
        end
        if self.history and self.history.label then
            if setTextIfChanged("history", self.history.label, L["기록"]) then
                sizeButtonToLabel(self.history, 38, 14)
                btnsResized = true
            end
        end
        if self.journalBtn and self.journalBtn.label then
            if setTextIfChanged("journal", self.journalBtn.label, L["도감"] or (isKo() and "도감" or "Journal")) then
                sizeButtonToLabel(self.journalBtn, 38, 12)
                btnsResized = true
            end
        end
        if self.rodBtn and self.rodBtn.label then
            if setTextIfChanged("rod", self.rodBtn.label, isKo() and "낚싯대" or "Rod") then
                sizeButtonToLabel(self.rodBtn, 36, 10)
                btnsResized = true
            end
        end
        if self.foodBadge and self.foodBadge.label then
            local fActive = hasFishingFoodBuff()
            local fCnt = fishingFoodCount()
            local fAuto = ns.settings and ns.settings.autoFishFood
            local fTxt = fActive and (isKo() and "음식✓" or "Food✓") or (fCnt > 0 and ((isKo() and "음식×" or "Food×") .. fCnt) or (isKo() and "음식" or "Food"))
            if setTextIfChanged("foodTxt", self.foodBadge.label, fTxt) then
                sizeButtonToLabel(self.foodBadge, 34, 10)
                btnsResized = true
            end
            local fTone = fActive and "green" or ((fAuto and fCnt > 0) and "gold" or "steel")
            if cache.foodTone ~= fTone then
                cache.foodTone = fTone
                if ns.Skin and ns.Skin.Button then ns.Skin.Button(self.foodBadge, fTone) end
                if fActive then
                    self.foodBadge.label:SetTextColor(0.42, 0.90, 0.65, 1)
                elseif fAuto and fCnt > 0 then
                    self.foodBadge.label:SetTextColor(1.0, 0.86, 0.35, 1)
                else
                    self.foodBadge.label:SetTextColor(unpack(StyleService.muted))
                end
            end
        end
        if btnsResized then refitHudWidth() end

        if self.bgSoundBtn then
            local sb = ns.SoundBoost
            local bgOn = sb and sb.IsBgSoundEnabled and sb.IsBgSoundEnabled() and true or false
            local bgTxt = L["배경음"]
            if setTextIfChanged("bgTxt", self.bgSoundBtn.label, bgTxt) then
                sizeButtonToLabel(self.bgSoundBtn, 32, 12)
            end
            if cache.bgOn ~= bgOn then
                cache.bgOn = bgOn
                if ns.Skin and ns.Skin.Button then
                    ns.Skin.Button(self.bgSoundBtn, bgOn and "green" or "steel")
                end
                if bgOn then
                    self.bgSoundBtn.label:SetTextColor(StyleService.accent[1], StyleService.accent[2], StyleService.accent[3], 1)
                else
                    self.bgSoundBtn.label:SetTextColor(unpack(StyleService.muted))
                end
            end
        end

        local stateFlag = ns:Session()
        local catches, casts = stateFlag and stateFlag.catches or 0, stateFlag and stateFlag.casts or 0
        local dur = 0
        if stateFlag then
            local nowSec = time()
            dur = (nowSec - stateFlag.last > 60) and (stateFlag.last - stateFlag.start) or (nowSec - stateFlag.start)
        end
        setTextIfChanged("val1", self.vals[1], ns:FormatDuration(dur))
        setTextIfChanged("val2", self.vals[2], catches)
        setTextIfChanged("val3", self.vals[3], casts > 0 and string.format("%.0f%%", catches / casts * 100) or "-")
        setTextIfChanged("val4", self.vals[4], dur > 60 and string.format("%.0f", catches / dur * 3600) or "-")

        local showGold = not ns.settings or ns.settings.showGoldHUD ~= false
        if cache.showGoldHUD ~= showGold then
            if inCombat() then
                pendingCombatRefresh = true
            else
                cache.showGoldHUD = showGold
                self:SetHeight(showGold and 110 or 88)
                self.goldLine:SetShown(showGold)
                self.goldText:SetShown(showGold)
                self.clockTag:SetShown(showGold)
                if self.poolBadge and not showGold then self.poolBadge:Hide() end
            end
        end
        if showGold then
            local totalCopper, copperPerHour = 0, 0
            if ns.GetSessionGoldStats then
                totalCopper, copperPerHour = ns:GetSessionGoldStats(stateFlag)
            end
            local totalStr = ns.FormatGoldColored and ns:FormatGoldColored(totalCopper, true) or "0g"
            local gphStr = (copperPerHour and copperPerHour > 0 and ns.FormatGoldColored)
                and (ns:FormatGoldColored(copperPerHour) .. "/hr")
                or "|cff8c94a3-/hr|r"
            setTextIfChanged("gold", self.goldText, L["수익"] .. " " .. totalStr .. "  |cff8c94a3·|r  " .. gphStr)
            local nowMinute = math.floor(time() / 60)
            if not fromTick or cache.clockMinute ~= nowMinute then
                cache.clockMinute = nowMinute
                local clock = ns.GetFishClockStatus and ns:GetFishClockStatus()
                local tagText = (clock and clock.activeHudTag) or ""
                setTextIfChanged("clockTag", self.clockTag, tagText)

                local poolCount = 0
                if ns.GetLiveFishingPools and C_Map and C_Map.GetBestMapForUnit then
                    local okM, mapID = pcall(C_Map.GetBestMapForUnit, "player")
                    local safeMap = okM and (ns.CoerceSafeNumber and ns.CoerceSafeNumber(mapID) or (type(mapID) == "number" and mapID)) or nil
                    local livePools = safeMap and ns:GetLiveFishingPools(safeMap) or nil
                    poolCount = type(livePools) == "table" and #livePools or 0
                end
                if self.poolBadge then
                    if poolCount > 0 then
                        local pTxt = isKo() and ("어군 " .. poolCount) or ("Pools " .. poolCount)
                        if setTextIfChanged("poolTxt", self.poolBadge.label, pTxt) then
                            sizeButtonToLabel(self.poolBadge, 42, 10)
                        end
                        self.poolBadge:ClearAllPoints()
                        if tagText ~= "" then
                            self.poolBadge:SetPoint("RIGHT", self.clockTag, "LEFT", -6, 0)
                        else
                            self.poolBadge:SetPoint("TOPRIGHT", -10, -64)
                        end
                        self.poolBadge:Show()
                        self.goldText:ClearAllPoints()
                        self.goldText:SetPoint("TOPLEFT", 10, -64)
                        self.goldText:SetPoint("RIGHT", self.poolBadge, "LEFT", -6, 0)
                    else
                        self.poolBadge:Hide()
                        self.goldText:ClearAllPoints()
                        self.goldText:SetPoint("TOPLEFT", 10, -64)
                        if tagText ~= "" then
                            self.goldText:SetPoint("RIGHT", self.clockTag, "LEFT", -6, 0)
                        else
                            self.goldText:SetPoint("RIGHT", -10, 0)
                        end
                    end
                end
            end
        end

        local lure = ns:LureRemaining()
        local hasLure = lure ~= nil
        if cache.hasLure == true and not hasLure and ns:HasPole() and not cache.lureExpiredNotified then
            cache.lureExpiredNotified = true
            if UIErrorsFrame and UIErrorsFrame.AddMessage then
                pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, L["미끼가 만료되었어요!"], 1, 0.78, 0.25, 1)
            end
        elseif hasLure then
            cache.lureExpiredNotified = false
        end
        if cache.hasLure ~= hasLure then
            cache.hasLure = hasLure
            skillDirty = true
        end
        local bestLure, bestCnt = safeBestLureInfo()
        if bestLure and self.lureBtn and cache.lureMacroId ~= bestLure.id then
            if not inCombat() then
                cache.lureMacroId = bestLure.id
                pcall(self.lureBtn.SetAttribute, self.lureBtn, "macrotext1", "/use item:" .. tostring(bestLure.id) .. "\n/use 16")
            else
                pendingCombatRefresh = true
            end
        elseif not bestLure and self.lureBtn and cache.lureMacroId ~= 0 then
            if not inCombat() then
                cache.lureMacroId = 0
                pcall(self.lureBtn.SetAttribute, self.lureBtn, "macrotext1", nil)
            else
                pendingCombatRefresh = true
            end
        end
        local cntTag = bestCnt > 0 and (" ×" .. tostring(bestCnt)) or ""
        local lureTone, lureText
        if lure then
            local expiring = lure <= 60
            lureTone = expiring and "gold" or "blue"
            local colorTag = expiring and "|cffffd83a" or "|cff45c7e0"
            lureText = L["미끼 %s"]:format(colorTag .. ns:FormatDuration(lure) .. "|r") .. cntTag
        else
            local autoOn = ns.settings and ns.settings.autoLure
            lureTone = autoOn and "gold" or "red"
            lureText = L["|cffd9a066미끼 없음|r"] .. cntTag
        end
        local lureChanged = setTextIfChanged("lure", self.lure, lureText)
        if lureChanged or cache.lureNeedsResize then
            if not inCombat() then
                cache.lureNeedsResize = nil
                sizeButtonToLabel(self.lureBtn, 56, 12)
                btnsResized = true
            else
                cache.lureNeedsResize = true
                pendingCombatRefresh = true
            end
        end
        if btnsResized then refitHudWidth() end
        if cache.lureTone ~= lureTone then
            cache.lureTone = lureTone
            if ns.Skin and ns.Skin.Button then
                ns.Skin.Button(self.lureBtn, lureTone)
            end
        end

        if not fromTick or skillDirty then
            skillDirty = false
            local rank, maxRank, mod = ns:FishingSkill()
            if rank then
                local mapID = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
                if ns.CoerceSafeNumber then mapID = ns.CoerceSafeNumber(mapID) end
                local _, need = ns:ExpectedHere(mapID)
                local mine = rank + (mod or 0)
                local colorRGB = (need and mine < need) and "|cffd9a066" or "|cffeeeff2"
                setTextIfChanged("skill", self.skill, string.format(L["숙련 %s%d|r%s%s"], colorRGB, mine,
                    (mod and mod > 0) and ("|cff8c94a3(+" .. mod .. ")|r") or "",
                    need and ("  |cff8c94a3" .. L["권장 %d"]:format(need) .. "|r") or ""))
            else
                setTextIfChanged("skill", self.skill, L["낚시"])
            end
        end

        if ns.bobberFound == false then
            if cache.lastMode ~= "nobobber" then
                cache.lastMode = "nobobber"
                cache.lastIconTex = nil
                self.lastIcon:Hide()
                self.last:ClearAllPoints()
                self.last:SetPoint("LEFT", self, "BOTTOMLEFT", 10, 13)
                self.last:SetPoint("RIGHT", rightOfText, "LEFT", -6, 0)
            end
            setTextIfChanged("last", self.last, L["|cffd9a066찌 인식 안 됨 · 마우스를 찌에 올리고 키를 누르세요|r"])
        else
            local rowEntry = ns.db.recent[1]
            if rowEntry and stateFlag and rowEntry.t >= stateFlag.start then
                if cache.lastMode ~= "item" then
                    cache.lastMode = "item"
                    self.lastIcon:Show()
                    self.last:ClearAllPoints()
                    self.last:SetPoint("LEFT", self.lastIcon, "RIGHT", 6, 0)
                    self.last:SetPoint("RIGHT", rightOfText, "LEFT", -6, 0)
                end
                local tex = ns:ItemIcon(rowEntry.id)
                if cache.lastIconTex ~= tex then
                    cache.lastIconTex = tex
                    self.lastIcon:SetTexture(tex)
                end
                setTextIfChanged("last", self.last, ns:ItemName(rowEntry.id))
            else
                if cache.lastMode ~= "idle" then
                    cache.lastMode = "idle"
                    cache.lastIconTex = nil
                    self.lastIcon:Hide()
                    self.last:ClearAllPoints()
                    self.last:SetPoint("LEFT", windowFrame, "BOTTOMLEFT", 10, 13)
                    self.last:SetPoint("RIGHT", rightOfText, "LEFT", -6, 0)
                end
                setTextIfChanged("last", self.last, L["|cff8c94a3낚시를 시작해 보세요|r"])
            end
        end
    end

    local elapsed = 0
    windowFrame:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        if elapsed < 1 then return end
        elapsed = 0
        self:Update(true)
    end)
    if ns.AttachSoundControls then ns.AttachSoundControls(windowFrame) end
    applyHudBackdropAlpha(windowFrame)
    windowFrame:Hide()
    return windowFrame
end

function LiveFishingHUD.refreshVisibility()
    if not ns.settings then return end
    if inCombat() then
        pendingCombatRefresh = true
        return
    end
    pendingCombatRefresh = false
    local show = ns.settings.showHUD and ns:HasPole()
    if show and not hud then hud = LiveFishingHUD.buildHUD() end
    if hud then
        do
        local nextHudScale = ns.settings.hudScale or 1
        if hud:IsShown() and math.abs((hud:GetScale() or 1) - nextHudScale) > 0.001 and ns.GamePad and ns.GamePad.ScaleFromTopLeft then
            ns.GamePad.ScaleFromTopLeft(hud, nextHudScale)
            local point, _, relativePoint, x, y = hud:GetPoint()
            if point then ns.db.hudPos = { point, relativePoint, x, y } end
        else
            hud:SetScale(nextHudScale)
        end
    end
        hud:SetShown(show)
        applyHudBackdropAlpha(hud)
        if show then hud:Update() end
    end
end

local function placeHUDDefault(frame)
    local db = ns.db
    if db and db.firstLayout then ns.FirstLayout(db) end
    local p = db and db.hudPos
    frame:ClearAllPoints()
    if p then
        frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
    end
end
ns.PlaceHUDDefault = placeHUDDefault

function ns:ResetHUDPosition()
    if ns.db then ns.db.hudPos = nil end
    if hud then
        if inCombat() then
            pendingCombatResetPos = true
            return
        end
        pendingCombatResetPos = false
        placeHUDDefault(hud)
    elseif ns.db and ns.db.firstLayout then
        ns.FirstLayout(ns.db)
    end
end

local function flushPendingCombat()
    if inCombat() then return end
    if pendingCombatResetPos then
        pendingCombatResetPos = false
        if hud then placeHUDDefault(hud) end
    end
    if pendingCombatRefresh then
        pendingCombatRefresh = false
        LiveFishingHUD.refreshVisibility()
    end
end

ns:SubscribeAddonEvent("PLAYER_REGEN_ENABLED", flushPendingCombat)
ns:SubscribeAddonEvent("PLAYER_ENTERING_WORLD", LiveFishingHUD.refreshVisibility)
ns:SubscribeAddonEvent("PLAYER_EQUIPMENT_CHANGED", LiveFishingHUD.refreshVisibility)
ns:SubscribeAddonEvent("AM_SETTINGS_CHANGED", function(lookupKey)
    if lookupKey == "showHUD" or lookupKey == "hudScale" then
        LiveFishingHUD.refreshVisibility()
    elseif lookupKey == "hudAlpha" and hud then
        applyHudBackdropAlpha(hud)
    elseif (lookupKey == "showGoldHUD" or lookupKey == "bgSound" or lookupKey == "autoLure" or lookupKey == "autoFishFood") and hud and hud:IsShown() then
        hud:Update()
    end
end)
ns:SubscribeAddonEvent("AM_BOBBER_CHANGED", function()
    if hud and hud:IsShown() then hud:Update() end
end)
ns:SubscribeAddonEvent("AM_DATA_CHANGED", function()
    if hud and hud:IsShown() then hud:Update() end
end)
local function onHudContextChanged()
    if not hud then return end
    hud:MarkSkillDirty()
    if hud:IsShown() then hud:Update() end
end
for _, ev in ipairs({ "SKILL_LINES_CHANGED", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS" }) do
    ns:SubscribeAddonEvent(ev, onHudContextChanged)
end
ns:SubscribeAddonEvent("UNIT_INVENTORY_CHANGED", function(unit)
    local safeUnit
    if ns.CoerceSafeString then
        safeUnit = ns.CoerceSafeString(unit)
    elseif not (issecretvalue and issecretvalue(unit)) then
        safeUnit = unit
    end
    if safeUnit == "player" then
        onHudContextChanged()
    end
end)
