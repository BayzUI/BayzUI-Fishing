local _, ns = ...
local rawget, type = rawget, type

local SupportLinkModal = ns.SupportLinkModal or {}
ns.SupportLinkModal = SupportLinkModal
local L = ns.L
local StyleService = ns.Style

ns.DONATE_URL = "https://buymeacoffee.com/qqhrqqhr2"

function ns:ShowDonate()
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.OpenDonate) == "function" then
        local isKo = (L["설정"] == "설정")
        lib.OpenDonate({
            url = ns.DONATE_URL,
            icon = (StyleService and StyleService.ICON) or "Interface\\AddOns\\BayzUI-Fishing\\Media\\icon",
            text = function(ko, en) return isKo and ko or en end,
        })
    end
end

function ns:RefreshDonateLocale()
end
