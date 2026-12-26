local _, ns = ...
local Cast = ns.DoubleClickCastEngine or {}
ns.DoubleClickCastEngine = Cast

local lures = {
    { id = 6533, bonus = 100, skill = 100 },
    { id = 6532, bonus = 75, skill = 100 },
    { id = 7307, bonus = 75, skill = 100 },
    { id = 291005, bonus = 60, skill = 50 },
    { id = 6811, bonus = 50, skill = 50 },
    { id = 6530, bonus = 50, skill = 50 },
    { id = 6529, bonus = 25, skill = 1 },
    { id = 268880, bonus = 25, skill = 1 },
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

-- Cooked dishes whose Well Fed buff raises Fishing, best first.
local FISHING_FOODS = {
    { id = 8957, bonus = 18, level = 45 },
    { id = 13930, bonus = 18, level = 35 },
    { id = 4594, bonus = 12, level = 25 },
    { id = 4593, bonus = 8, level = 15 },
    { id = 5476, bonus = 5, level = 5 },
    { id = 6316, bonus = 3, level = 5 },
}
local FISHING_FOOD_BUFF = 1249521

-- The buff arrives after 10 seconds of sitting and eating.
local MEAL_SECONDS = 11.5
local USE_CHECK_SECONDS = 2
local RETRY_NOT_EATEN = 60
local RETRY_NO_BUFF = 900
local meal, retryAt

local function itemCount(id)
    return number(read(C_Item and C_Item.GetItemCount or GetItemCount, id)) or 0
end

-- true / false, or nil when the game does not let addons read it
local function foodBuff()
    if not (C_UnitAuras and type(C_UnitAuras.GetPlayerAuraBySpellID) == "function") then return nil end
    local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, FISHING_FOOD_BUFF)
    if not ok or (issecretvalue and issecretvalue(aura)) then return nil end
    return aura ~= nil
end

function Cast.fishingFoodActive()
    return foodBuff() == true
end

function Cast.fishingFoodCount()
    local total = 0
    for _, food in ipairs(FISHING_FOODS) do total = total + itemCount(food.id) end
    return total
end

function Cast.noteFishingFoodUsed(food)
    meal = { id = food.id, count = itemCount(food.id), at = GetTime() }
end

-- While this is true the fishing key does nothing, so a cast does not cut the meal short.
function Cast.eatingFishingFood()
    if not meal then return false end
    if foodBuff() then
        meal = nil
        return false
    end
    local elapsed = GetTime() - meal.at
    if elapsed > USE_CHECK_SECONDS and itemCount(meal.id) >= meal.count then
        meal, retryAt = nil, GetTime() + RETRY_NOT_EATEN
        return false
    end
    if elapsed > MEAL_SECONDS then
        meal, retryAt = nil, GetTime() + RETRY_NO_BUFF
        return false
    end
    return true
end

function Cast.selectFishingFood()
    if not (ns.settings and ns.settings.autoFishFood) then return nil end
    if InCombatLockdown and InCombatLockdown() then return nil end
    if retryAt and GetTime() < retryAt then return nil end
    if foodBuff() ~= false then return nil end
    local level = number(read(UnitLevel, "player"))
    for _, food in ipairs(FISHING_FOODS) do
        if (not level or level >= food.level) and itemCount(food.id) > 0 then return food end
    end
    return nil
end

local function stopMeal() meal = nil end
ns:SubscribeAddonEvent("PLAYER_STARTED_MOVING", stopMeal)
ns:SubscribeAddonEvent("PLAYER_REGEN_DISABLED", stopMeal)
