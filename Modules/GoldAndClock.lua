local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall, rawget =
    type, pairs, ipairs, tonumber, tostring, select, pcall, rawget
local floor, max, min, format = math.floor, math.max, math.min, string.format

local GoldAndClock = ns.GoldAndClock or {}
ns.GoldAndClock = GoldAndClock
local L = ns.L

local CATCHES_PER_HOUR = 180
GoldAndClock.CATCHES_PER_HOUR = CATCHES_PER_HOUR

local NIGHTFIN_ID = 13759
local SUNSCALE_ID = 13760
local WINTER_SQUID_ID = 13755
local SUMMER_BASS_ID = 13756

GoldAndClock.FISH_IDS = {
    nightfin = NIGHTFIN_ID,
    sunscale = SUNSCALE_ID,
    winterSquid = WINTER_SQUID_ID,
    summerBass = SUMMER_BASS_ID,
}

local DAYS_BEFORE_MONTH = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 }
local MAR20_DOY = 59 + 20
local SEP23_DOY = 243 + 23

local function isKo()
    if ns.settings and ns.settings.language and ns.settings.language ~= "auto" then
        return ns.settings.language == "koKR"
    end
    if type(L) == "table" and rawget(L, "설정") ~= nil then
        return L["설정"] == "설정"
    end
    local loc = type(GetLocale) == "function" and GetLocale() or "koKR"
    return loc == "koKR"
end

local function tr(ko, en)
    return isKo() and ko or en
end

local function safeNum(v)
    if ns.CoerceSafeNumber then return ns.CoerceSafeNumber(v) end
    if type(issecretvalue) == "function" then
        local ok, sec = pcall(issecretvalue, v)
        if not ok or sec then return nil end
    end
    if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then
        return v
    end
    return nil
end

local function safeStr(v)
    if ns.CoerceSafeString then return ns.CoerceSafeString(v) end
    if type(issecretvalue) == "function" then
        local ok, sec = pcall(issecretvalue, v)
        if not ok or sec then return nil end
    end
    return type(v) == "string" and v or nil
end

local function extractCopper(raw)
    local n = safeNum(raw)
    if n and n > 0 then return floor(n) end
    if type(raw) == "table" then
        local u = safeNum(raw.unit) or safeNum(raw.price) or safeNum(raw.copper)
            or safeNum(raw.market) or safeNum(raw.buyout)
            or safeNum(raw.median) or safeNum(raw.mean) or safeNum(raw.avg)
            or safeNum(raw.min) or safeNum(raw[1])
        if u and u > 0 then return floor(u) end
    end
    return nil
end

local function currentMarketKey()
    local realm = type(GetRealmName) == "function" and safeStr(ns.UnwrapSafeValue and ns.UnwrapSafeValue(GetRealmName) or GetRealmName())
    local faction = type(UnitFactionGroup) == "function" and safeStr(ns.UnwrapSafeValue and ns.UnwrapSafeValue(UnitFactionGroup, "player") or UnitFactionGroup("player"))
    if realm and realm ~= "" and faction and faction ~= "" then
        return realm .. ":" .. faction
    end
    return nil
end

function ns:GetFishUnitPrice(itemID)
    local id = safeNum(tonumber(itemID))
    if not id or id <= 0 then return 0, nil end
    id = floor(id)

    local communityFallback

    -- 1. BayzUI-Bags public API
    local bagsAPI = rawget(_G, "BayzUI_BagsAPI")
    if type(bagsAPI) == "table" and type(bagsAPI.GetItemMarketPrice) == "function" then
        local ok, res, meta = pcall(bagsAPI.GetItemMarketPrice, id)
        local copper = ok and extractCopper(res) or nil
        if copper then
            local isComm = (type(meta) == "table" and meta.community == true)
                or (type(res) == "table" and res.community == true)
            if not isComm then return copper, "bags" end
            communityFallback = copper
        end
    end

    -- 2. BayzUI-Tooltip public API
    local ttAPI = rawget(_G, "BayzUI_Tooltip")
    if type(ttAPI) == "table" and type(ttAPI.GetMarketPrice) == "function" then
        local ok, res, meta = pcall(ttAPI.GetMarketPrice, id)
        local copper = ok and extractCopper(res) or nil
        if copper then
            local isComm = (type(meta) == "table" and meta.community == true)
                or (type(res) == "table" and res.community == true)
            if not isComm then return copper, "tooltip" end
            if not communityFallback then communityFallback = copper end
        end
    end

    -- 3. BayzUI_BagsDB fallback
    local bagsDB = rawget(_G, "BayzUI_BagsDB")
    if type(bagsDB) == "table" and type(bagsDB.markets) == "table" then
        local mKey = currentMarketKey()
        local market = mKey and bagsDB.markets[mKey]
        if type(market) == "table" and type(market.items) == "table" then
            local entry = market.items[id] or market.items[tostring(id)]
            local copper = extractCopper(entry)
            if copper then return copper, "bagsDB" end
        end
        local bestCopper, bestTime = nil, -1
        for _, m in pairs(bagsDB.markets) do
            if type(m) == "table" and type(m.items) == "table" then
                local entry = m.items[id] or m.items[tostring(id)]
                local copper = extractCopper(entry)
                if copper then
                    local t = type(entry) == "table" and (safeNum(entry.time) or 0) or 0
                    if t >= bestTime then
                        bestTime = t
                        bestCopper = copper
                    end
                end
            end
        end
        if bestCopper then return bestCopper, "bagsDB" end
    end

    -- 4. BayzUI_TooltipDB fallback
    local ttDB = rawget(_G, "BayzUI_TooltipDB")
    if type(ttDB) == "table" and type(ttDB.auctionPrices) == "table" then
        local raw = ttDB.auctionPrices[id] or ttDB.auctionPrices[tostring(id)]
        local copper = extractCopper(raw)
        if copper then return copper, "tooltipDB" end
    end

    -- 5. BayzUI_Share v38 Community AH Price fallback (nil-safe for standalone / v37)
    if communityFallback then return communityFallback, "community" end
    local share = rawget(_G, "BayzUI_Share")
    if type(share) == "table" and type(share.GetCommunityPrice) == "function" then
        local ok, res = pcall(share.GetCommunityPrice, id)
        local copper = ok and extractCopper(res) or nil
        if copper then return copper, "community" end
    end

    -- 6. C_Item.GetItemInfo / GetItemInfo vendor sell price fallback
    local sellPrice
    if C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok, _, _, _, _, _, _, _, _, _, _, vendor = pcall(C_Item.GetItemInfo, id)
        if ok then sellPrice = safeNum(vendor) end
    end
    if not sellPrice and type(rawget(_G, "GetItemInfo")) == "function" then
        local ok, _, _, _, _, _, _, _, _, _, _, vendor = pcall(_G.GetItemInfo, id)
        if ok then sellPrice = safeNum(vendor) end
    end
    if sellPrice and sellPrice > 0 then
        return floor(sellPrice), "vendor"
    end

    return 0, nil
end

local function clampInt(v)
    v = safeNum(v) or 0
    if v > 2000000000 then return 2000000000 end
    if v < 0 then return 0 end
    return floor(v)
end

function ns:FormatGoldCompact(copper, allowZero)
    copper = safeNum(copper) or 0
    if copper <= 0 then
        return allowZero and "0g" or "-"
    end
    if copper >= 1000000 then
        return format("%dg", clampInt(copper / 10000 + 0.5))
    elseif copper >= 10000 then
        return format("%.1fg", copper / 10000)
    elseif copper >= 100 then
        return format("%ds", clampInt(copper / 100))
    end
    return format("%dc", clampInt(copper))
end

function ns:FormatGoldColored(copper, allowZero)
    copper = safeNum(copper) or 0
    if copper <= 0 then
        return allowZero and "|cff8c94a30g|r" or "|cff8c94a3-|r"
    end
    local txt = ns:FormatGoldCompact(copper, allowZero)
    if copper >= 10000 then
        return "|cffffd700" .. txt .. "|r"
    elseif copper >= 100 then
        return "|cffc7c7cf" .. txt .. "|r"
    end
    return "|cffeda55f" .. txt .. "|r"
end

function ns:GetSessionGoldStats(session)
    session = session or (ns.Session and ns:Session())
    if type(session) ~= "table" then return 0, 0, 0 end
    if session.copper == nil then
        local total = 0
        if type(session.fish) == "table" then
            for itemID, qty in pairs(session.fish) do
                local n = safeNum(qty)
                if n and n > 0 then
                    local unit = ns:GetFishUnitPrice(itemID)
                    total = total + unit * n
                end
            end
        end
        session.copper = total
    end
    local totalCopper = safeNum(session.copper) or 0
    local nowSec = type(time) == "function" and time() or 0
    local startSec = safeNum(session.start) or nowSec
    local lastSec = safeNum(session.last) or startSec
    local dur = (nowSec - lastSec > 60) and (lastSec - startSec) or (nowSec - startSec)
    if dur < 0 then dur = 0 end
    local copperPerHour = (dur >= 60 and totalCopper > 0) and floor(totalCopper / dur * 3600 + 0.5) or 0
    return totalCopper, copperPerHour, dur
end

local goldenCache
local goldenDirty = true

function ns:InvalidateGoldenSpots()
    goldenDirty = true
end

function ns:ComputeGoldenSpots(limit)
    limit = tonumber(limit) or 5
    local data = ns.Data
    if type(data) ~= "table" or type(data.zones) ~= "table" then
        return {}
    end

    local ranked = {}
    for mapID, zoneRef in pairs(data.zones) do
        local fishMap, skill
        if ns.ExpectedZone then
            fishMap, skill = ns:ExpectedZone(mapID)
        elseif type(zoneRef) == "table" and type(zoneRef.f) == "table" then
            fishMap, skill = {}, zoneRef.s
            for idx = 1, #zoneRef.f, 2 do
                fishMap[zoneRef.f[idx]] = zoneRef.f[idx + 1]
            end
        end
        if type(fishMap) == "table" then
            local evCopper = 0
            local topFishID, topFishContrib, topFishPct, topFishPrice, topFishSrc = nil, -1, 0, 0, nil
            local hasMarket, hasCommunity = false, false
            for itemID, pct in pairs(fishMap) do
                local p = safeNum(pct)
                if p and p > 0 then
                    local unitCopper, src = ns:GetFishUnitPrice(itemID)
                    if src and src ~= "vendor" then hasMarket = true end
                    if src == "community" then hasCommunity = true end
                    local contrib = (p / 100) * unitCopper
                    evCopper = evCopper + contrib
                    if contrib > topFishContrib or (contrib == topFishContrib and p > topFishPct) then
                        topFishID = itemID
                        topFishContrib = contrib
                        topFishPct = p
                        topFishPrice = unitCopper
                        topFishSrc = src
                    end
                end
            end
            local copperPerHour = floor(evCopper * CATCHES_PER_HOUR + 0.5)
            ranked[#ranked + 1] = {
                mapID = mapID,
                name = ns.MapName and ns:MapName(mapID) or tostring(mapID),
                copperPerCatch = evCopper,
                copperPerHour = copperPerHour,
                skill = skill or (type(zoneRef) == "table" and zoneRef.s) or nil,
                topFishID = topFishID,
                topFishPct = topFishPct,
                topFishPrice = topFishPrice,
                topFishPriceSource = topFishSrc,
                hasMarketPrice = hasMarket,
                hasCommunityPrice = hasCommunity,
            }
        end
    end

    table.sort(ranked, function(a, b)
        if a.copperPerHour ~= b.copperPerHour then return a.copperPerHour > b.copperPerHour end
        if a.copperPerCatch ~= b.copperPerCatch then return a.copperPerCatch > b.copperPerCatch end
        return a.mapID < b.mapID
    end)

    local out = {}
    local n = min(limit, #ranked)
    for i = 1, n do
        out[i] = ranked[i]
    end
    goldenCache = out
    goldenDirty = false
    return out
end

function ns:GetGoldenSpots(forceRefresh, limit)
    limit = tonumber(limit) or 5
    if forceRefresh or goldenDirty or not goldenCache or #goldenCache < min(limit, 5) then
        return ns:ComputeGoldenSpots(limit)
    end
    return goldenCache
end

local NON_FISHING_NODE_KINDS = {
    herb = true, herbalism = true, flower = true,
    ore = true, mining = true, vein = true, deposit = true,
    chest = true, treasure = true, gas = true,
    g = true,
}

local function normalizeLiveCoord(v)
    local n = safeNum(v)
    if not n then return nil end
    if n > 1 then n = n / 100 end
    if n < 0 or n > 1 then return nil end
    return n
end

local function isFishingLiveNode(entry)
    local rawKind = safeStr(entry.kind) or safeStr(entry.type) or safeStr(entry.category) or safeStr(entry.nodeType)
    if rawKind then
        local low = rawKind:lower()
        if NON_FISHING_NODE_KINDS[low] then return false end
        if low:find("herb", 1, true) or low:find("ore", 1, true) or low:find("mine", 1, true) or low:find("vein", 1, true) then
            return false
        end
    end
    return true
end

function ns:GetLiveFishingPools(mapID)
    local targetMap = safeNum(tonumber(mapID))
    if targetMap then targetMap = floor(targetMap) end
    if not targetMap or targetMap <= 0 then return {} end

    local share = rawget(_G, "BayzUI_Share")
    if type(share) ~= "table" or type(share.GetLiveNodes) ~= "function" then
        return {}
    end

    local ok, raw = pcall(share.GetLiveNodes, targetMap)
    if not ok or type(raw) ~= "table" then return {} end

    local nowSec = type(time) == "function" and (safeNum(time()) or 0) or 0
    local out = {}
    local function push(entry)
        if type(entry) ~= "table" then return end
        if not isFishingLiveNode(entry) then return end
        local eMap = safeNum(entry.mapID or entry.m or entry.uiMapID)
        if eMap and floor(eMap) ~= targetMap then return end
        local x = normalizeLiveCoord(entry.x or entry[1])
        local y = normalizeLiveCoord(entry.y or entry[2])
        local ageSec = safeNum(entry.age or entry.ago or entry.ageSec)
        if not ageSec then
            local ts = safeNum(entry.seenAt or entry.t or entry.time or entry.seen or entry.ts or entry.timestamp or entry.updatedAt)
            if ts and nowSec > 0 then
                ageSec = max(0, nowSec - ts)
            else
                ageSec = 0
            end
        else
            ageSec = max(0, ageSec)
        end
        if ageSec > 3600 then return end
        local name = safeStr(entry.name) or safeStr(entry.label) or safeStr(entry.poolName)
            or safeStr(entry.nodeName) or tr("어군", "Fishing School")
        out[#out + 1] = {
            mapID = targetMap,
            name = name,
            x = x,
            y = y,
            ageSec = floor(ageSec + 0.5),
            ageMin = floor(ageSec / 60),
            by = safeStr(entry.by or entry.sender),
            count = safeNum(entry.count or entry.reporters) or 1,
        }
    end

    if #raw > 0 then
        for i = 1, #raw do push(raw[i]) end
    else
        for _, entry in pairs(raw) do push(entry) end
    end

    table.sort(out, function(a, b)
        if a.ageSec ~= b.ageSec then return a.ageSec < b.ageSec end
        return tostring(a.name) < tostring(b.name)
    end)
    return out
end

function ns:FormatLivePoolsHeader(pools)
    if type(pools) ~= "table" or #pools == 0 then return nil end
    local ageMin = safeNum(pools[1].ageMin) or 0
    if isKo() then
        if ageMin < 1 then return "실시간 어군 제보 · 방금" end
        return format("실시간 어군 제보 · %d분 전", ageMin)
    end
    if ageMin < 1 then return "Live Fishing Pools · just now" end
    return format("Live Fishing Pools · %dm ago", ageMin)
end

function ns:FormatLivePoolsBadge(pools)
    if type(pools) ~= "table" or #pools == 0 then return nil end
    local ageMin = safeNum(pools[1].ageMin) or 0
    if isKo() then
        local ago = ageMin < 1 and "방금" or format("%d분 전", ageMin)
        return format("어군 %d · %s", #pools, ago)
    end
    local ago = ageMin < 1 and "now" or format("%dm ago", ageMin)
    return format("%d live · %s", #pools, ago)
end

local function formatMinCountdown(totalMin)
    totalMin = max(0, floor(totalMin or 0))
    local h = floor(totalMin / 60)
    local m = totalMin % 60
    if isKo() then
        if h > 0 and m > 0 then return format("%d시간 %d분", h, m) end
        if h > 0 then return format("%d시간", h) end
        return format("%d분", m)
    else
        if h > 0 and m > 0 then return format("%dh %dm", h, m) end
        if h > 0 then return format("%dh", h) end
        return format("%dm", m)
    end
end

local function formatShortHM(totalMin)
    totalMin = max(0, floor(totalMin or 0))
    local h = floor(totalMin / 60)
    local m = totalMin % 60
    if h > 0 then return format("%dh%02dm", h, m) end
    return format("%dm", m)
end

local function resolveServerTimeAndDate(hour, minute, month, day)
    if hour == nil or minute == nil then
        local gt = rawget(_G, "GetGameTime")
        if type(gt) == "function" then
            local ok, h, m = pcall(gt)
            if ok then
                hour = hour or safeNum(h)
                minute = minute or safeNum(m)
            end
        end
    end
    if month == nil or day == nil then
        local cdt = rawget(_G, "C_DateAndTime")
        if type(cdt) == "table" and type(cdt.GetCurrentCalendarTime) == "function" then
            local ok, cal = pcall(cdt.GetCurrentCalendarTime)
            if ok and type(cal) == "table" then
                month = month or safeNum(cal.month)
                day = day or safeNum(cal.monthDay)
            end
        end
    end
    if (hour == nil or minute == nil or month == nil or day == nil) and type(date) == "function" then
        local ok, t = pcall(date, "*t")
        if ok and type(t) == "table" then
            hour = hour or safeNum(t.hour)
            minute = minute or safeNum(t.min)
            month = month or safeNum(t.month)
            day = day or safeNum(t.day)
        end
    end
    hour = max(0, min(23, floor(safeNum(hour) or 0)))
    minute = max(0, min(59, floor(safeNum(minute) or 0)))
    month = max(1, min(12, floor(safeNum(month) or 1)))
    day = max(1, min(31, floor(safeNum(day) or 1)))
    return hour, minute, month, day
end

local function fishLabelFallback(itemID, koName, enName)
    if ns.ItemName then
        local name = ns:ItemName(itemID, true)
        if type(name) == "string" and name ~= "" and name ~= (L and L["불러오는 중..."]) then
            return name
        end
    end
    return tr(koName, enName)
end

function ns:GetFishClockStatus(hour, minute, month, day)
    hour, minute, month, day = resolveServerTimeAndDate(hour, minute, month, day)
    local totalMin = hour * 60 + minute

    -- Nightfin Snapper: 00:00 - 06:00
    local nfActive = (totalMin < 360)
    local nfRem = nfActive and (360 - totalMin) or 0
    local nfUntil = nfActive and 0 or (1440 - totalMin)
    local nightfin = {
        key = "nightfin",
        itemID = NIGHTFIN_ID,
        name = fishLabelFallback(NIGHTFIN_ID, "밤비늘 도미", "Nightfin Snapper"),
        shortName = tr("밤비늘", "Nightfin"),
        active = nfActive,
        remainingMin = nfRem,
        untilMin = nfUntil,
        window = "00:00-06:00",
        statusText = nfActive
            and (tr("활성 · %s 남음", "Active · %s left"):format(formatMinCountdown(nfRem)))
            or (tr("%s 후 개방", "Opens in %s"):format(formatMinCountdown(nfUntil))),
    }

    -- Sunscale Salmon: 12:00 - 18:00
    local ssActive = (totalMin >= 720 and totalMin < 1080)
    local ssRem = ssActive and (1080 - totalMin) or 0
    local ssUntil = ssActive and 0 or ((totalMin < 720) and (720 - totalMin) or (1440 - totalMin + 720))
    local sunscale = {
        key = "sunscale",
        itemID = SUNSCALE_ID,
        name = fishLabelFallback(SUNSCALE_ID, "태양비늘 연어", "Sunscale Salmon"),
        shortName = tr("태양비늘", "Sunscale"),
        active = ssActive,
        remainingMin = ssRem,
        untilMin = ssUntil,
        window = "12:00-18:00",
        statusText = ssActive
            and (tr("활성 · %s 남음", "Active · %s left"):format(formatMinCountdown(ssRem)))
            or (tr("%s 후 개방", "Opens in %s"):format(formatMinCountdown(ssUntil))),
    }

    -- Seasonal: Winter Squid (Sept 23 - Mar 20) vs Summer Bass (Mar 20 - Sept 23)
    local mmdd = month * 100 + day
    local isWinter = (mmdd >= 923 or mmdd < 320)
    local doy = (DAYS_BEFORE_MONTH[month] or 0) + day
    local winterDaysLeft = isWinter and ((doy < MAR20_DOY) and (MAR20_DOY - doy) or (365 - doy + MAR20_DOY)) or 0
    local summerDaysLeft = (not isWinter) and (SEP23_DOY - doy) or 0
    local winterUntilDays = isWinter and 0 or (SEP23_DOY - doy)
    local summerUntilDays = (not isWinter) and 0 or ((doy < MAR20_DOY) and (MAR20_DOY - doy) or (365 - doy + MAR20_DOY))

    local winterSquid = {
        key = "winter_squid",
        itemID = WINTER_SQUID_ID,
        name = fishLabelFallback(WINTER_SQUID_ID, "겨울 오징어", "Winter Squid"),
        shortName = tr("겨울 오징어", "Winter Squid"),
        active = isWinter,
        daysLeft = winterDaysLeft,
        untilDays = winterUntilDays,
        window = "09/23-03/20",
        statusText = isWinter
            and (tr("겨울 시즌 · %d일 남음", "Winter · %dd left"):format(winterDaysLeft))
            or (tr("비시즌 · %d일 후", "Off-season · in %dd"):format(winterUntilDays)),
    }
    local summerBass = {
        key = "summer_bass",
        itemID = SUMMER_BASS_ID,
        name = fishLabelFallback(SUMMER_BASS_ID, "여름 농어", "Summer Bass"),
        shortName = tr("여름 농어", "Summer Bass"),
        active = not isWinter,
        daysLeft = summerDaysLeft,
        untilDays = summerUntilDays,
        window = "03/20-09/23",
        statusText = (not isWinter)
            and (tr("여름 시즌 · %d일 남음", "Summer · %dd left"):format(summerDaysLeft))
            or (tr("비시즌 · %d일 후", "Off-season · in %dd"):format(summerUntilDays)),
    }

    local seasonal = isWinter and winterSquid or summerBass
    local activeHudTag = nil
    if nfActive then
        activeHudTag = "|cff60cea3" .. nightfin.shortName .. " " .. formatShortHM(nfRem) .. "|r"
    elseif ssActive then
        activeHudTag = "|cffffd14d" .. sunscale.shortName .. " " .. formatShortHM(ssRem) .. "|r"
    end

    return {
        hour = hour,
        minute = minute,
        month = month,
        day = day,
        timeText = format("%02d:%02d", hour, minute),
        nightfin = nightfin,
        sunscale = sunscale,
        winterSquid = winterSquid,
        summerBass = summerBass,
        seasonal = seasonal,
        isWinter = isWinter,
        entries = { nightfin, sunscale, seasonal },
        activeHudTag = activeHudTag,
    }
end

function ns:BestCoordOnMap(mapID, itemID)
    if not mapID then return 0.5, 0.5 end
    if ns.WaterSpotsOnMap then
        local spots = ns:WaterSpotsOnMap(mapID, itemID)
        if type(spots) == "table" and #spots > 0 then
            local best = spots[1]
            for i = 2, #spots do
                if (spots[i].pct or 0) > (best.pct or 0) then best = spots[i] end
            end
            if best.x and best.y then return best.x, best.y end
        end
    end
    local water = ns.Data and ns.Data.water and ns.Data.water[mapID]
    if type(water) == "table" then
        local coords = water[0]
        if not coords then
            for _, c in pairs(water) do
                if type(c) == "table" and #c >= 2 then coords = c break end
            end
        end
        if type(coords) == "table" and #coords >= 2 then
            return coords[1] / 100, coords[2] / 100
        end
    end
    return 0.5, 0.5
end

function ns:NavigateToFishingSpot(mapID, itemID, label)
    local id = safeNum(tonumber(itemID))
    if id then id = floor(id) end

    if mapID ~= nil then
        mapID = safeNum(tonumber(mapID))
        if mapID then mapID = floor(mapID) end
    end

    if not mapID and id then
        local zones = ns.ZonesForFish and ns:ZonesForFish(id)
        if type(zones) == "table" and zones[1] and zones[1].mapID then
            mapID = zones[1].mapID
        elseif ns.PoolZonesForFish then
            local pZones = ns:PoolZonesForFish(id)
            if type(pZones) == "table" and pZones[1] and pZones[1].mapID then
                mapID = pZones[1].mapID
            end
        end
    end
    if not mapID then return false end

    local rawX, rawY = ns:BestCoordOnMap(mapID, id)
    local mx, my = safeNum(rawX), safeNum(rawY)
    if not (mx and my) then mx, my = 0.5, 0.5 end
    if mx > 1 or my > 1 then mx, my = mx / 100, my / 100 end
    if mx < 0 then mx = 0 elseif mx > 1 then mx = 1 end
    if my < 0 then my = 0 elseif my > 1 then my = 1 end

    local zoneName = ns.MapName and ns:MapName(mapID) or tostring(mapID)
    local spotLabel = label
    if not spotLabel or spotLabel == "" then
        if id and ns.ItemName then
            spotLabel = ns:ItemName(id, true) .. " · " .. zoneName
        else
            spotLabel = zoneName
        end
    end

    -- 1. MapFinder Smart Route / Waypoint integration
    local routed = false
    local mfAPI = rawget(_G, "BayzUIMapFinderAPI")
    if type(mfAPI) == "table" then
        if type(mfAPI.PlanSmartRoute) == "function" then
            local ok, okRoute = pcall(mfAPI.PlanSmartRoute, mapID, mx, my, spotLabel, { source = "BayzUI - Fishing" })
            if ok and okRoute ~= false then
                routed = true
            end
        end
        if not routed and type(mfAPI.ApplyWaypoint) == "function" then
            local ok, applied = pcall(mfAPI.ApplyWaypoint, { -1, mapID, mx, my }, spotLabel, "BayzUI - Fishing")
            if ok and applied ~= false then
                if C_Map and C_Map.HasUserWaypoint and C_Map.GetUserWaypoint then
                    local okH, hasWp = pcall(C_Map.HasUserWaypoint)
                    local okG, curWp = false, nil
                    if okH and hasWp == true then
                        okG, curWp = pcall(C_Map.GetUserWaypoint)
                    end
                    if okG and type(curWp) == "table" and curWp.uiMapID == mapID then
                        local pos = curWp.position
                        local wx, wy
                        if type(pos) == "table" then
                            if type(pos.GetXY) == "function" then
                                local okXY, a, b = pcall(pos.GetXY, pos)
                                if okXY then wx, wy = safeNum(a), safeNum(b) end
                            end
                            if not wx or not wy then wx, wy = safeNum(pos.x), safeNum(pos.y) end
                        end
                        if not (wx and wy) or (math.abs(wx - mx) < 0.005 and math.abs(wy - my) < 0.005) then
                            routed = true
                        end
                    end
                elseif applied == true then
                    routed = true
                end
            end
        end
    end

    -- 2. Direct WoW User Waypoint + Shared Waypoint Arrow + Optional FlightMap ETA fallback
    if not routed then
        if C_Map and type(C_Map.SetUserWaypoint) == "function"
            and UiMapPoint and type(UiMapPoint.CreateFromCoordinates) == "function" then
            local canSet = true
            if type(C_Map.CanSetUserWaypointOnMap) == "function" then
                local okCan, allowed = pcall(C_Map.CanSetUserWaypointOnMap, mapID)
                if okCan and allowed == false then canSet = false end
            end
            if canSet then
                local okPt, pt = pcall(UiMapPoint.CreateFromCoordinates, mapID, mx, my)
                if okPt and pt then
                    local okSet = pcall(C_Map.SetUserWaypoint, pt)
                    if okSet and C_SuperTrack and type(C_SuperTrack.SetSuperTrackedUserWaypoint) == "function" then
                        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
                    end
                end
            end
        end

        local arrowLabel = spotLabel
        local flightApi = rawget(_G, "BayzUI_FlightMapAPI")
        if type(flightApi) == "table" and type(flightApi.PlanTrip) == "function" then
            local okTrip, trip = pcall(flightApi.PlanTrip, mapID, mx, my, spotLabel, { source = "BayzUI - Fishing" })
            if okTrip and type(trip) == "table" and type(trip.nodeName) == "string" and trip.nodeName ~= "" then
                local shortNode = trip.nodeName:match("^([^,]+)") or trip.nodeName
                local etaSec = safeNum(trip.etaSec)
                local etaStr
                if etaSec and etaSec > 0 then
                    local sec = floor(etaSec + 0.5)
                    if sec < 60 then
                        etaStr = isKo() and (tostring(sec) .. "초") or (tostring(sec) .. "s")
                    else
                        local m, s = floor(sec / 60), sec % 60
                        if s == 0 then
                            etaStr = isKo() and (tostring(m) .. "분") or (tostring(m) .. "m")
                        else
                            etaStr = isKo() and (tostring(m) .. "분 " .. tostring(s) .. "초") or (tostring(m) .. "m " .. tostring(s) .. "s")
                        end
                    end
                end
                local notice = etaStr
                    and format(tr("✈ 추천 비행: %s (약 %s)", "✈ Recommended Flight: %s (~%s)"), shortNode, etaStr)
                    or format(tr("✈ 추천 비행: %s", "✈ Recommended Flight: %s"), shortNode)
                arrowLabel = spotLabel .. "\n|cffffd240" .. notice .. "|r"
            end
        end

        local arrow = rawget(_G, "BayzUI_WaypointArrow")
        if type(arrow) == "table" then
            if type(arrow.SetLabel) == "function" then
                pcall(arrow.SetLabel, arrowLabel, "BayzUI - Fishing")
            end
            if type(arrow.Refresh) == "function" then
                pcall(arrow.Refresh)
            end
        end
    end

    -- 3. Fishing map filter & WorldMap pin
    if ns.ShowFishOnMap then
        pcall(ns.ShowFishOnMap, ns, id, mapID)
    end
    return true, mapID, mx, my
end

ns:SubscribeAddonEvent("AM_DATA_CHANGED", function()
    goldenDirty = true
end)

-- Public Cross-Addon API
local api = rawget(_G, "BayzUI_FishingAPI")
if type(api) ~= "table" then
    api = {}
    _G.BayzUI_FishingAPI = api
end
api.version = 1

function api.ShowFish(itemID)
    local id = safeNum(tonumber(itemID))
    if not id or id <= 0 then return false end
    id = floor(id)

    local topMapID, topPct
    if ns.ZonesForFish then
        local zones = ns:ZonesForFish(id)
        if type(zones) == "table" and zones[1] then
            topMapID = zones[1].mapID
            topPct = zones[1].pct
        end
    end
    if not topMapID and ns.PoolZonesForFish then
        local pZones = ns:PoolZonesForFish(id)
        if type(pZones) == "table" and pZones[1] then
            topMapID = pZones[1].mapID
        end
    end

    if ns.OpenWindowTab then
        pcall(ns.OpenWindowTab, ns, "golden")
    elseif ns.ToggleWindow then
        local win = rawget(_G, "BayzUI_FishingWindow")
        if not win or not win:IsShown() then
            pcall(ns.ToggleWindow, ns, "golden")
        elseif win.SelectTab then
            pcall(win.SelectTab, win, "golden")
        end
    end

    if topMapID then
        ns:NavigateToFishingSpot(topMapID, id)
        return true, topMapID, topPct
    end
    if ns.SetFishFilter then
        pcall(ns.SetFishFilter, ns, id)
    end
    return false, nil, nil
end

function api.GetFishUnitPrice(itemID)
    return ns:GetFishUnitPrice(itemID)
end

function api.GetGoldenSpots(forceRefresh, limit)
    return ns:GetGoldenSpots(forceRefresh, limit)
end

function api.GetFishClockStatus(hour, minute, month, day)
    return ns:GetFishClockStatus(hour, minute, month, day)
end

function api.GetLiveFishingPools(mapID)
    return ns:GetLiveFishingPools(mapID)
end

GoldAndClock.GetFishUnitPrice = ns.GetFishUnitPrice
GoldAndClock.GetGoldenSpots = ns.GetGoldenSpots
GoldAndClock.GetFishClockStatus = ns.GetFishClockStatus
GoldAndClock.GetLiveFishingPools = ns.GetLiveFishingPools
GoldAndClock.FormatLivePoolsHeader = ns.FormatLivePoolsHeader
GoldAndClock.FormatLivePoolsBadge = ns.FormatLivePoolsBadge
GoldAndClock.NavigateToFishingSpot = ns.NavigateToFishingSpot
