local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local ThemeStyler = ns.ThemeStyler or {}
ns.ThemeStyler = ThemeStyler
local L = ns.L

local StyleService = {}
ns.Style = StyleService

StyleService.bg      = { 0.071, 0.094, 0.122, 0.96 }
StyleService.bgSub   = { 0.114, 0.157, 0.192, 0.94 }
StyleService.border  = { 0.204, 0.298, 0.357, 0.90 }
StyleService.line    = { 0.204, 0.298, 0.357, 0.45 }
StyleService.hover   = { 0.376, 0.808, 0.639, 0.10 }
StyleService.accent  = { 0.376, 0.808, 0.639, 1.00 }
StyleService.text    = { 0.929, 0.957, 0.969, 1.00 }
StyleService.muted   = { 0.655, 0.725, 0.773, 1.00 }
StyleService.font    = STANDARD_TEXT_FONT

StyleService.CIRCLE  = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
StyleService.WHITE   = "Interface\\Buttons\\WHITE8x8"

StyleService.ICON       = "Interface\\AddOns\\BayzUI-Fishing\\Media\\icon"
StyleService.ICON_INNER = "Interface\\AddOns\\BayzUI-Fishing\\Media\\icon_inner"

local pendingLookTexts = setmetatable({}, { __mode = "k" })
local lookWorldEntered = false

local function applyFallbackFont(fs, size, kind)
    local baseObj = _G.GameFontHighlightSmall or _G.GameFontNormal
    local fontPath = (baseObj and baseObj.GetFont and select(1, baseObj:GetFont())) or _G.STANDARD_TEXT_FONT or StyleService.font
    local flags = (kind == "heavy" and "THICKOUTLINE") or ((kind == "outline" or kind == "number") and "OUTLINE") or ""
    if fontPath and fs.SetFont then
        pcall(fs.SetFont, fs, fontPath, size or 12, flags)
    end
end

function StyleService:ApplyFont(fs, size, opts)
    if not fs then return fs end
    local kind = (type(opts) == "table" and (opts.kind or (opts.outline and "outline"))) or "none"
    local h = tonumber(size) or 12
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Text) == "function" then
        if fs.SetTextScale then pcall(fs.SetTextScale, fs, 1) end
        pcall(look.Text, fs, kind, { height = h })
        pendingLookTexts[fs] = nil
    elseif lookWorldEntered then
        if fs.SetTextScale then pcall(fs.SetTextScale, fs, 1) end
        applyFallbackFont(fs, h, kind)
        pendingLookTexts[fs] = nil
    else
        pendingLookTexts[fs] = { h, kind }
        if fs.SetTextScale and fs.GetFont then
            local _, baseH = fs:GetFont()
            if type(baseH) == "number" and baseH > 0 then
                pcall(fs.SetTextScale, fs, math.max(0.5, math.min(2.5, h / baseH)))
            end
        end
    end
    return fs
end

if ns.SubscribeAddonEvent then
    ns:SubscribeAddonEvent("PLAYER_ENTERING_WORLD", function()
        if lookWorldEntered then return end
        lookWorldEntered = true
        local look = rawget(_G, "BayzUILook")
        local hasLook = type(look) == "table" and type(look.Text) == "function"
        for fs, spec in pairs(pendingLookTexts) do
            if fs.SetTextScale then pcall(fs.SetTextScale, fs, 1) end
            if hasLook then
                pcall(look.Text, fs, spec[2], { height = spec[1] })
            else
                applyFallbackFont(fs, spec[1], spec[2])
            end
            pendingLookTexts[fs] = nil
        end
    end)
end

function StyleService:Panel(frame, bg, border)
    frame:SetBackdrop({ bgFile = StyleService.WHITE, edgeFile = StyleService.WHITE, edgeSize = 1 })
    frame:SetBackdropColor(unpack(bg or StyleService.bg))
    frame:SetBackdropBorderColor(unpack(border or StyleService.border))
end

function StyleService:Text(parent, a, b, c, d)
    local initialText, size, color, layer, opts
    if type(a) == "string" then
        initialText, size, color, opts = a, b, c, d
        if type(opts) == "string" then layer, opts = opts, nil end
    else
        size, color, layer, opts = a, b, c, d
        if type(layer) == "table" then opts, layer = layer, layer.layer end
    end
    local h = tonumber(size) or 12
    local template = (type(opts) == "table" and opts.template) or (h >= 14 and "GameFontNormal" or "GameFontHighlightSmall")
    local labelRegion = parent:CreateFontString(nil, layer or (type(opts) == "table" and opts.layer) or "OVERLAY", template)
    StyleService:ApplyFont(labelRegion, h, opts)
    local kind = type(opts) == "table" and (opts.kind or (opts.outline and "outline")) or nil
    if color or kind ~= "number" then
        labelRegion:SetTextColor(unpack(color or StyleService.text))
    end
    labelRegion:SetJustifyH("LEFT")
    labelRegion:SetWordWrap(false)
    if initialText ~= nil then labelRegion:SetText(initialText) end
    return labelRegion
end

function StyleService:Line(parent, layer)
    local resolvedValue = parent:CreateTexture(nil, layer or "ARTWORK")
    resolvedValue:SetColorTexture(unpack(StyleService.line))
    resolvedValue:SetHeight(1)
    return resolvedValue
end

function StyleService:Round(parent, texture)
    local mask = parent:CreateMaskTexture()
    mask:SetTexture(StyleService.CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(texture)
    texture:AddMaskTexture(mask)
end

function StyleService:Toggle(parent, onChange)
    local buttonWidget = CreateFrame("Button", nil, parent)
    buttonWidget:SetSize(30, 16)

    buttonWidget.track = buttonWidget:CreateTexture(nil, "BACKGROUND")
    buttonWidget.track:SetAllPoints()

    buttonWidget.knob = buttonWidget:CreateTexture(nil, "ARTWORK")
    buttonWidget.knob:SetSize(12, 12)
    buttonWidget.knob:SetColorTexture(1, 1, 1, 1)
    StyleService:Round(buttonWidget, buttonWidget.knob)

    function buttonWidget:SetOn(on)
        self.on = on and true or false
        self.track:SetColorTexture(unpack(self.on and StyleService.accent or StyleService.border))
        self.knob:ClearAllPoints()
        self.knob:SetPoint(self.on and "RIGHT" or "LEFT", self.on and -2 or 2, 0)
    end

    buttonWidget:SetScript("OnClick", function(self)
        self:SetOn(not self.on)
        onChange(self.on)
    end)
    return buttonWidget
end

local function embeddedItemName(itemID)
    local locale = GetLocale and GetLocale()
    if locale == "enGB" then locale = "enUS" elseif locale == "esMX" then locale = "esES" end
    local names = ns.ItemNames and ns.ItemNames[locale]
    return names and names[itemID]
end

function ns:ItemName(itemID, plain)
    local displayName = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID))
        or (GetItemInfo and select(1, GetItemInfo(itemID)))
    if not displayName then
        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(itemID) end
        return embeddedItemName(itemID) or L["불러오는 중..."]
    end
    if plain then return displayName end
    local quality = (C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(itemID))
        or (GetItemInfo and select(3, GetItemInfo(itemID)))
    local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if color and color.hex then return color.hex .. displayName .. "|r" end
    return displayName
end

function ns:ItemIcon(itemID)
    return (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID))
        or (GetItemIcon and GetItemIcon(itemID))
        or (GetItemInfoInstant and select(5, GetItemInfoInstant(itemID)))
        or StyleService.ICON_INNER
end
