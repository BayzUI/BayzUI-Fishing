local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local MinimapLauncherButton = ns.MinimapLauncherButton or {}
ns.MinimapLauncherButton = MinimapLauncherButton
local L = ns.L
local StyleService = ns.Style

local button

local function GetMinimapRadius()
    local r = ((Minimap and Minimap:GetWidth()) or 140) / 2 + 5
    if r < 60 or r > 140 then r = 75 end
    return r
end

local function tryDockMinimap(physX, physY)
    if not (Minimap and ns.settings) then return false end
    local mScale = Minimap:GetEffectiveScale() or 1
    if mScale <= 0 then return false end
    local mxVal, myVal = Minimap:GetCenter()
    if not (mxVal and myVal) then return false end
    local dx = (physX / mScale) - mxVal
    local dy = (physY / mScale) - myVal
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist <= GetMinimapRadius() + 24 then
        ns.settings.minimapFreeX = nil
        ns.settings.minimapFreeY = nil
        ns.settings.minimapDocked = true
        ns.settings.minimapAngle = math.deg(math.atan2(dy, dx)) % 360
        MinimapLauncherButton.refreshPosition()
        return true
    end
    return false
end

function MinimapLauncherButton.refreshPosition()
    if not button or not Minimap then return end
    local gp = _G.BayzUI_GamePad or ns.GamePad
    local isFree = ns.settings and ns.settings.minimapFreeX and ns.settings.minimapFreeY
    local isMinimapDocked = ns.settings and ns.settings.minimapDocked == true
    if not isFree and not isMinimapDocked and gp and gp.PlaceLauncherDefault then
        gp.PlaceLauncherDefault(button)
        return
    end
    if gp and gp.MarkLauncherCustom then gp.MarkLauncherCustom(button) end
    local targetParent = isFree and UIParent or Minimap
    if button:GetParent() ~= targetParent then
        button:SetParent(targetParent)
    end
    button:SetScale(1)
    button:ClearAllPoints()
    if isFree then
        button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", ns.settings.minimapFreeX, ns.settings.minimapFreeY)
        return
    end
    local angle = math.rad((ns.settings and ns.settings.minimapAngle) or 200)
    local radius = GetMinimapRadius()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function MinimapLauncherButton.onDragUpdate(self)
    local btn = self or button
    if not btn or not Minimap or not ns.settings then return end
    local uScale = (UIParent and UIParent:GetEffectiveScale()) or (btn:GetEffectiveScale()) or 1
    local mScale = Minimap:GetEffectiveScale() or uScale
    local rawX, rawY = GetCursorPosition()
    local curX, curY = rawX / uScale + grabDX, rawY / uScale + grabDY

    local mxVal, myVal = Minimap:GetCenter()
    if mxVal and myVal then
        local curMX = (curX * uScale) / mScale
        local curMY = (curY * uScale) / mScale
        local dx, dy = curMX - mxVal, curMY - myVal
        local dist = math.sqrt(dx * dx + dy * dy)
        local ringRadius = GetMinimapRadius()
        if dist <= ringRadius + 24 then
            ns.settings.minimapFreeX = nil
            ns.settings.minimapFreeY = nil
            ns.settings.minimapAngle = math.deg(math.atan2(dy, dx)) % 360
            MinimapLauncherButton.refreshPosition()
            return
        end
    end

    local uiW = (UIParent and UIParent:GetWidth()) or 1920
    local uiH = (UIParent and UIParent:GetHeight()) or 1080
    if curX < 18 then curX = 18 elseif curX > uiW - 18 then curX = uiW - 18 end
    if curY < 18 then curY = 18 elseif curY > uiH - 18 then curY = uiH - 18 end
    ns.settings.minimapFreeX = curX
    ns.settings.minimapFreeY = curY
    MinimapLauncherButton.refreshPosition()
end

function MinimapLauncherButton.buildButton()
    local buttonWidget = CreateFrame("Button", "BayzUI_FishingMinimapButton", UIParent)
    buttonWidget:SetSize(36, 36)
    buttonWidget:SetScale(1)
    buttonWidget:SetFrameStrata("MEDIUM")
    buttonWidget:SetFrameLevel(8)
    buttonWidget:SetClampedToScreen(true)
    buttonWidget:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    buttonWidget:RegisterForDrag("LeftButton")

    buttonWidget.icon = buttonWidget:CreateTexture(nil, "ARTWORK")
    buttonWidget.icon:SetAllPoints()
    buttonWidget.icon:SetTexture(StyleService.ICON)

    local hlTex = buttonWidget:CreateTexture(nil, "HIGHLIGHT")
    hlTex:SetAllPoints()
    hlTex:SetTexture(StyleService.ICON)
    hlTex:SetBlendMode("ADD")
    hlTex:SetAlpha(0.35)
    buttonWidget.hl = hlTex
    local gpInit = _G.BayzUI_GamePad or ns.GamePad
    if gpInit and gpInit.RegisterLauncher then
        gpInit.RegisterLauncher(buttonWidget, 1, {
            save = function(x, y)
                if ns.settings then
                    ns.settings.minimapDocked = false
                    ns.settings.minimapFreeX = x
                    ns.settings.minimapFreeY = y
                    MinimapLauncherButton.refreshPosition()
                end
            end,
            reset = function()
                if ns.settings then
                    ns.settings.minimapDocked = nil
                    ns.settings.minimapFreeX = nil
                    ns.settings.minimapFreeY = nil
                end
            end,
            dockMinimap = tryDockMinimap,
        })
    end

    buttonWidget:SetScript("OnClick", function(self, mouse)
        if self.dragging then return end
        if mouse == "RightButton" then
            ns:OpenSettings()
        else
            ns:EquipBestPole()
        end
    end)
    buttonWidget:SetScript("OnDragStart", function(self)
        local gp = _G.BayzUI_GamePad or ns.GamePad
        if gp and gp.BeginLauncherDrag then
            gp.BeginLauncherDrag(self)
        end
    end)
    buttonWidget:SetScript("OnDragStop", function(self)
        local gp = _G.BayzUI_GamePad or ns.GamePad
        if gp and gp.EndLauncherDrag then
            gp.EndLauncherDrag(self)
        end
    end)
    buttonWidget:SetScript("OnEnter", function(self)
        if self.dragging then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("BayzUI - Fishing", unpack(StyleService.accent))
        GameTooltip:AddLine(L["왼쪽 클릭"] .. ": " .. (ns:HasPole() and L["평소 무기로"] or L["낚싯대 착용"]), 0.929, 0.957, 0.969)
        GameTooltip:AddLine(L["오른쪽 클릭"] .. ": " .. L["설정"], 0.655, 0.725, 0.773)
        GameTooltip:AddLine(L["드래그: 아이콘 위치 이동"], 0.655, 0.725, 0.773)
        GameTooltip:Show()
    end)
    buttonWidget:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return buttonWidget
end

function MinimapLauncherButton.refreshMinimapButton()
    if not ns.settings then return end
    if ns.settings.minimapButton then
        button = button or MinimapLauncherButton.buildButton()
        MinimapLauncherButton.refreshPosition()
        button:Show()
    elseif button then
        button:Hide()
    end
end

ns:SubscribeAddonEvent("AM_DB_READY", MinimapLauncherButton.refreshMinimapButton)
ns:SubscribeAddonEvent("AM_SETTINGS_CHANGED", function(key)
    if key == "minimapButton" then MinimapLauncherButton.refreshMinimapButton() end
end)

function BayzUI_Fishing_OnAddonCompartmentClick(_, mouse)
    if mouse == "RightButton" then ns:OpenSettings() else ns:EquipBestPole() end
end

function ns:ResetMinimapButton()
    if not self.settings then return end
    self.settings.minimapButton = true
    self.settings.minimapAngle = 200
    self.settings.minimapDocked = nil
    self.settings.minimapFreeX = nil
    self.settings.minimapFreeY = nil
    MinimapLauncherButton.refreshMinimapButton()
end
