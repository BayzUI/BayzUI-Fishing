local _, ns = ...
local Cast = ns.DoubleClickCastEngine or {}
ns.DoubleClickCastEngine = Cast

local lures = {
    { id = 6533, bonus = 100, skill = 100 },
    { id = 6532, bonus = 75, skill = 100 },
    { id = 7307, bonus = 75, skill = 100 },
    { id = 6811, bonus = 50, skill = 50 },
    { id = 6530, bonus = 50, skill = 50 },
    { id = 6529, bonus = 25, skill = 1 },
}

local read, number = ns.UnwrapSafeValue, ns.CoerceSafeNumber
function ns:FishingSkill()
    local _, _, _, fishing = read(GetProfessions)
    fishing = number(fishing)
    if not fishing then return end
    local _, _, rank, cap, _, _, _, modifier = read(GetProfessionInfo, fishing)
    rank = number(rank)
    if rank then return rank, number(cap), number(modifier) or 0 end
end

local function enchant()
    local ok, active, duration = pcall(GetWeaponEnchantInfo)
    if not ok or (issecretvalue and issecretvalue(active)) then return end

    if active == nil then return false end
    if not ns.IsReadableValue(active) then return end
    if active == false or active == 0 then return false end
    return true, number(duration)
end

function ns:LureRemaining()
    local active, ms = enchant()
    if active and ms and ms > 0 then return ms / 1000 end
end

local function eligible(lure, rank)
    if rank and lure.skill and rank < lure.skill then return false end
    local check = C_Item and C_Item.IsUsableItem or IsUsableItem
    if not check then return rank ~= nil end
    local ok, usable = pcall(check, lure.id)
    if not ok or (issecretvalue and issecretvalue(usable)) then return false end

    if usable == nil then return rank ~= nil end
    return ns.IsReadableValue(usable) and (usable == true or usable == 1)
end

function Cast.canUseLure(lure)
    return eligible(lure, ns:FishingSkill())
end

function Cast.resolveBestLure()
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    if not count then return end
    local rank, checked
    for _, lure in ipairs(lures) do
        local available = number(read(count, lure.id))
        if available and available > 0 then
            if not checked then rank, checked = ns:FishingSkill(), true end
            if eligible(lure, rank) then return lure end
        end
    end
end

function Cast.selectLure()
    if ns.settings and ns.settings.autoLure and enchant() == false then
        return Cast.resolveBestLure()
    end
end

function Cast.needsLure()
    return Cast.selectLure() ~= nil
end

local FISHING_FOODS = {
    { id = 34832, spellId = 45694, bonus = 10 },
}

local function hasPlayerBuff(spellId)
    if C_UnitAuras and type(C_UnitAuras.GetPlayerAuraBySpellID) == "function" then
        local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, spellId)
        if ok and aura ~= nil and not (issecretvalue and issecretvalue(aura)) then return true end
    end
    return false
end

function Cast.selectFishingFood()
    if not (ns.settings and ns.settings.autoFishFood) then return nil end
    if InCombatLockdown and InCombatLockdown() then return nil end
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    if not count then return nil end
    for _, food in ipairs(FISHING_FOODS) do
        local available = number(read(count, food.id))
        if available and available > 0 and not hasPlayerBuff(food.spellId) then
            return food
        end
    end
    return nil
end
