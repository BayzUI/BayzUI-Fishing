local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local PartyGuildSpotSync = ns.PartyGuildSpotSync or {}
ns.PartyGuildSpotSync = PartyGuildSpotSync
local L = ns.L

local PREFIX = "BayzUISFSync"
local MERGE_RADIUS = 0.015
local MAX_SPOTS_PER_MAP = 400
local MAX_MSG = 240

local playerName

local playerWithSurname

local function isOwnSender(sender)
    if sender == playerName then return true end
    local name = UnitName("player")
    local short = Ambiguate and Ambiguate(sender, "none") or sender
    if short == name or sender == name then return true end
    return playerWithSurname ~= nil and (sender == playerWithSurname or short == playerWithSurname)
end

function PartyGuildSpotSync.resolveChannels()
    local itemList = {}
    if ns.Share.IsEnabled() and IsInGuild and IsInGuild() then itemList[#itemList + 1] = "GUILD" end
    return itemList
end

function PartyGuildSpotSync.transmitAddonSyncPayload(msg)
    if ns.Share.ShareBusy() then return end
    for _, chVal in ipairs(PartyGuildSpotSync.resolveChannels()) do
        pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, chVal)
    end
end

local queue, sending = {}, false
function PartyGuildSpotSync.processNextQueuedBatch()
    if ns.Share.ShareBusy() then sending = false; return end
    if not ns.Share.IsEnabled() or not (IsInGuild and IsInGuild()) then queue, sending = {}, false; return end
    local msg = table.remove(queue, 1)
    if not msg then sending = false return end
    PartyGuildSpotSync.transmitAddonSyncPayload(msg)
    C_Timer.After(0.35, PartyGuildSpotSync.processNextQueuedBatch)
end
function PartyGuildSpotSync.enqueueOutgoingSyncRecord(msg)
    if not ns.Share.IsEnabled() or not (IsInGuild and IsInGuild()) then return end
    queue[#queue + 1] = msg
    if not sending then sending = true PartyGuildSpotSync.processNextQueuedBatch() end
end

local function resumeFishing()
    if not sending and queue[1] and not ns.Share.ShareBusy() then
        sending = true
        PartyGuildSpotSync.processNextQueuedBatch()
    end
end
ns:SubscribeAddonEvent("PLAYER_REGEN_ENABLED", resumeFishing)
ns:SubscribeAddonEvent("GROUP_LEFT", function() C_Timer.After(0.25, resumeFishing) end)

function PartyGuildSpotSync.locateSpot(spots, x, y)
    for _, stateFlag in ipairs(spots) do
        local dxVal, dyVal = stateFlag.x - x, stateFlag.y - y
        if dxVal * dxVal + dyVal * dyVal <= MERGE_RADIUS * MERGE_RADIUS then return stateFlag end
    end
end

function PartyGuildSpotSync.addShared(mapID, x, y, itemID, count, merge)
    local savedDB = ns.db
    savedDB.shared = savedDB.shared or {}
    local spots = savedDB.shared[mapID]
    if not spots then
        spots = {}
        savedDB.shared[mapID] = spots
    end
    local spot = PartyGuildSpotSync.locateSpot(spots, x, y)
    if not spot then
        if #spots >= MAX_SPOTS_PER_MAP then return false end
        spot = { x = x, y = y, n = 0, fish = {} }
        spots[#spots + 1] = spot
    end
    local before = spot.fish[itemID] or 0
    if merge then
        spot.fish[itemID] = math.max(before, count)
    else
        spot.fish[itemID] = before + count
    end
    spot.n = spot.n + math.max(0, spot.fish[itemID] - before)
    spot.last = time()

    return spot.fish[itemID] ~= before
end

function PartyGuildSpotSync.parseFiniteNumber(v, minV, maxV)
    v = tonumber(v)
    if not v or v ~= math.floor(v) or v < minV or v > maxV then return nil end
    return v
end

local senderWindow
local function newCounter() return { n = 0 } end
function PartyGuildSpotSync.allow(sender, n)
    if not senderWindow then senderWindow = ns.Share.NewRecentCache(60, 2048, true) end
    local row = senderWindow(sender, newCounter)
    if not row then return false end
    row.n = row.n + n
    return row.n <= 2000
end

local recentCatch, recentCount = {}, 0
local function seenCatch(key)
    local now = GetTime()
    if (recentCatch[key] or -100) > now - 3 then return true end
    if recentCount > 200 then
        recentCount = 0
        for k, t in pairs(recentCatch) do
            if now - t > 10 then recentCatch[k] = nil else recentCount = recentCount + 1 end
        end
    end
    recentCatch[key] = now
    recentCount = recentCount + 1
    return false
end

local function receiveFishing(prefix, msg, channel, sender)
    prefix, msg, sender = ns.CoerceSafeString(prefix), ns.CoerceSafeString(msg), ns.CoerceSafeString(sender)
    if prefix ~= PREFIX or not msg or not sender or not ns.db or not ns.settings.receiveShared then return end
    if not (IsInGuild and IsInGuild()) or isOwnSender(sender) then return end
    local kind, rest = msg:match("^(%u)|(.*)$")
    if kind == "C" then
        if seenCatch(sender .. "\1" .. rest) then return end
        local matchRef, x, y, item, priorityQueue = strsplit("|", rest)
        matchRef, x, y = PartyGuildSpotSync.parseFiniteNumber(matchRef, 1, 100000), PartyGuildSpotSync.parseFiniteNumber(x, 0, 1000), PartyGuildSpotSync.parseFiniteNumber(y, 0, 1000)
        item, priorityQueue = PartyGuildSpotSync.parseFiniteNumber(item, 1, 1000000), PartyGuildSpotSync.parseFiniteNumber(priorityQueue, 1, 50)
        if not (matchRef and x and y and item and priorityQueue) or not PartyGuildSpotSync.allow(sender, 1) then return end
        PartyGuildSpotSync.addShared(matchRef, x / 1000, y / 1000, item, priorityQueue, false)
        ns:PublishAddonEvent("AM_DATA_CHANGED")
    elseif kind == "S" then
        local matchRef, body = rest:match("^(%d+)|(.*)$")
        matchRef = PartyGuildSpotSync.parseFiniteNumber(matchRef, 1, 100000)
        if not matchRef or not body then return end
        local n = 0
        for sxVal, syVal, sitem, scVal in body:gmatch("(%d+),(%d+),(%d+),(%d+)") do
            local x, y = PartyGuildSpotSync.parseFiniteNumber(sxVal, 0, 1000), PartyGuildSpotSync.parseFiniteNumber(syVal, 0, 1000)
            local item, themeColor = PartyGuildSpotSync.parseFiniteNumber(sitem, 1, 1000000), PartyGuildSpotSync.parseFiniteNumber(scVal, 1, 100000)
            if x and y and item and themeColor then
                n = n + 1
                if not PartyGuildSpotSync.allow(sender, 1) then break end
                PartyGuildSpotSync.addShared(matchRef, x / 1000, y / 1000, item, themeColor, true)
            end
        end
        if n > 0 then ns:PublishAddonEvent("AM_DATA_CHANGED") end
    end
end

function PartyGuildSpotSync.onMessage(prefix, msg, channel, sender)
    if ns.CoerceSafeString(channel) ~= "GUILD" or ns.CoerceSafeString(prefix) ~= PREFIX then return end
    msg, sender = ns.CoerceSafeString(msg), ns.CoerceSafeString(sender)
    if not msg or not sender or not ns.Share.IsEnabled() or not ns.settings or not ns.settings.receiveShared then return end
    if not ns.Share.AfterShareCombat(receiveFishing, PREFIX, msg, "GUILD", sender) then
        receiveFishing(PREFIX, msg, "GUILD", sender)
    end
end

local POOL_EXCLUSIVE_ITEMS = {
    [19807] = true, -- Speckled Tastyfish
    [21071] = true, -- Raw Sagefish
    [21113] = true, -- Watertight Trunk
    [20708] = true, -- Tightly Sealed Trunk
    [21150] = true, -- Iron Bound Trunk
    [21151] = true, -- Rumsey Rum Black Label / Mithril Head Trout trunk loot
    [21228] = true, -- Mithril Bound Trunk
    [7070]  = true, -- Elemental Water (Pure Water pool)
}

local POOL_TOOLTIP_KEYWORDS = {
    "school", "swarm", "wreckage", "debris", "pure water", "oil spill", "patch",
    "떼", "잔해", "표류물", "순수한 물", "기름", "물고기",
}

local lastPoolHoverAt = 0
local lastLiveReportAt = {}

local function textLooksLikePool(txt)
    if type(txt) ~= "string" or txt == "" then return false end
    local low = txt:lower()
    for i = 1, #POOL_TOOLTIP_KEYWORDS do
        if low:find(POOL_TOOLTIP_KEYWORDS[i], 1, true) then
            return true
        end
    end
    return false
end

local function checkTooltipForPool()
    local tip = rawget(_G, "GameTooltip")
    if type(tip) ~= "table" or (tip.IsShown and not tip:IsShown()) then return false end
    local line1 = rawget(_G, "GameTooltipTextLeft1")
    if line1 and type(line1.GetText) == "function" then
        local ok, raw = pcall(line1.GetText, line1)
        if ok then
            local safe = ns.CoerceSafeString and ns.CoerceSafeString(raw) or (not (issecretvalue and issecretvalue(raw)) and type(raw) == "string" and raw or nil)
            if textLooksLikePool(safe) then
                lastPoolHoverAt = GetTime and GetTime() or 0
                return true
            end
        end
    end
    return false
end

if type(rawget(_G, "GameTooltip")) == "table" and GameTooltip.HookScript then
    pcall(GameTooltip.HookScript, GameTooltip, "OnShow", checkTooltipForPool)
end

function PartyGuildSpotSync.DetectPoolCatch(mapID, x, y, items, tooltipHint)
    if type(mapID) ~= "number" or mapID <= 0 or type(items) ~= "table" then return nil end
    local now = GetTime and GetTime() or 0
    local hoveredPool = (tooltipHint and textLooksLikePool(tooltipHint))
        or (lastPoolHoverAt > 0 and (now - lastPoolHoverAt) <= 25)
    local firstItem = nil

    -- 1. Pool-exclusive loot item check
    for itemID in pairs(items) do
        if type(itemID) == "number" and itemID > 0 then
            if not firstItem then firstItem = itemID end
            if POOL_EXCLUSIVE_ITEMS[itemID] then
                return itemID
            end
        end
    end

    -- 2. Bobber / tooltip pool hover + any caught fish
    if hoveredPool and firstItem then
        return firstItem
    end

    -- 3. Known pool coordinates in ns.Data.pools[mapID] + matching pool fish
    local data = ns.Data
    local mapPools = data and type(data.pools) == "table" and data.pools[mapID]
    local poolTypes = data and type(data.poolTypes) == "table" and data.poolTypes
    if type(mapPools) == "table" and type(poolTypes) == "table" and type(x) == "number" and type(y) == "number" then
        local px100, py100 = x * 100, y * 100
        local maxDistSq = 3.5 * 3.5
        for i = 1, #mapPools - 2, 3 do
            local ptId, sx, sy = mapPools[i], mapPools[i + 1], mapPools[i + 2]
            if sx and sy then
                local dx, dy = sx - px100, sy - py100
                if dx * dx + dy * dy <= maxDistSq then
                    local pt = poolTypes[ptId]
                    if pt and pt.fish and items[pt.fish] then
                        return pt.fish
                    end
                end
            end
        end
    end
    return nil
end

local function reportLivePoolIfDetected(mapID, x, y, items)
    local share = rawget(_G, "BayzUI_Share") or ns.Share
    if not (type(share) == "table" and type(share.ReportLiveNode) == "function") then return false end
    local poolItemID = PartyGuildSpotSync.DetectPoolCatch(mapID, x, y, items)
    if not poolItemID then return false end
    local now = GetTime and GetTime() or 0
    local throttleKey = string.format("%d:%d:%d:%d", mapID, math.floor(x * 100 + 0.5), math.floor(y * 100 + 0.5), poolItemID)
    if (lastLiveReportAt[throttleKey] or -100) > now - 20 then return false end
    lastLiveReportAt[throttleKey] = now
    local ok = pcall(share.ReportLiveNode, "f", poolItemID, mapID, x, y)
    return ok and true or false
end

ns:SubscribeAddonEvent("AM_CATCH", function(mapID, x, y, items)
    if not ns.settings.shareCatches or mapID == 0 then return end
    for itemID, priorityQueue in pairs(items) do
        PartyGuildSpotSync.enqueueOutgoingSyncRecord(string.format("C|%d|%d|%d|%d|%d", mapID, math.floor(x * 1000 + 0.5), math.floor(y * 1000 + 0.5), itemID, math.min(priorityQueue, 50)))
    end
    reportLivePoolIfDetected(mapID, x, y, items)
end)

local refreshQueued = false
local function queueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(1, function()
        refreshQueued = false
        ns:PublishAddonEvent("AM_DATA_CHANGED")
    end)
end

if ns.Share and ns.Share.RegisterKind then
    ns.Share.RegisterKind("F", {
        budgetOwn = true,
        own = function(pause)
            local out, seen = {}, {}
            if not (ns.db and ns.settings and ns.settings.shareCatches) then return out end
            for mapID, spots in pairs(ns.db.spots or {}) do
                if type(mapID) == "number" and mapID ~= 0 and type(spots) == "table" then
                    for _, spot in ipairs(spots) do
                        local qx = math.floor((tonumber(spot.x) or 0) * 1000 + 0.5)
                        local qy = math.floor((tonumber(spot.y) or 0) * 1000 + 0.5)
                        for itemID, count in pairs(spot.fish or {}) do
                            if type(itemID) == "number" and type(count) == "number" and count > 0 then
                                -- Fixed count=1 prevents mutating body & churning sync.seq on every catch
                                local body = string.format("%d,%d,%d,%d,1", mapID, qx, qy, itemID)
                                if not seen[body] then
                                    seen[body] = true
                                    out[#out + 1] = body
                                end
                            end
                        end
                        if pause then pause() end
                    end
                end
            end
            return out
        end,
        receive = function(body)
            if type(body) ~= "string" or (issecretvalue and issecretvalue(body)) then return false end
            if not (ns.db and ns.settings and ns.settings.receiveShared) then return false end
            local m, x, y, item, count = body:match("^(%d+),(%d+),(%d+),(%d+),(%d+)$")
            if not m then
                m, x, y, item = body:match("^(%d+),(%d+),(%d+),(%d+)$")
                count = "1"
            end
            m, x, y = PartyGuildSpotSync.parseFiniteNumber(m, 1, 100000), PartyGuildSpotSync.parseFiniteNumber(x, 0, 1000),
                PartyGuildSpotSync.parseFiniteNumber(y, 0, 1000)
            item, count = PartyGuildSpotSync.parseFiniteNumber(item, 1, 1000000), PartyGuildSpotSync.parseFiniteNumber(count, 1, 100000)
            if not (m and x and y and item and count) then return false end
            if not PartyGuildSpotSync.addShared(m, x / 1000, y / 1000, item, count, true) then return false end
            queueRefresh()
            return true
        end,

        used = function()
            if not (ns.db and ns.settings and ns.settings.receiveShared) then return 0 end
            local n = 0
            for _, spots in pairs(type(ns.db.shared) == "table" and ns.db.shared or {}) do
                if type(spots) == "table" then n = n + #spots end
            end
            return n
        end,
    })
end

function ns:SendAllRecords()
    if #PartyGuildSpotSync.resolveChannels() == 0 then
        ns:Print(L["길드에 있어야 기록을 보낼 수 있어요."])
        return
    end
    local count = 0
    for mapID, spots in pairs(ns.db.spots) do
        if mapID ~= 0 then
            local head = "S|" .. mapID .. "|"
            local parts = {}
            local strLength = #head
            local function flush()
                if #parts > 0 then PartyGuildSpotSync.enqueueOutgoingSyncRecord(head .. table.concat(parts, ";")) end
                parts, strLength = {}, #head
            end
            for _, stateFlag in ipairs(spots) do
                for itemID, themeColor in pairs(stateFlag.fish) do
                    local part = string.format("%d,%d,%d,%d", math.floor(stateFlag.x * 1000 + 0.5), math.floor(stateFlag.y * 1000 + 0.5), itemID, themeColor)
                    if strLength + #part + 1 > MAX_MSG then flush() end
                    parts[#parts + 1] = part
                    strLength = strLength + #part + 1
                    count = count + 1
                end
            end
            flush()
        end
    end
    ns:Print(string.format(L["내 낚시 기록 %d건을 길드에 보내는 중이에요."], count))
end

function ns:ClearShared()
    ns.db.shared = {}
    ns:Print(L["공유받은 낚시 기록을 지웠어요."])
    ns:PublishAddonEvent("AM_DATA_CHANGED")
end

function ns:SharedCount()
    local n = 0
    for _, spots in pairs(ns.db.shared or {}) do n = n + #spots end
    return n
end

local function dropOwnEchoes(savedDB)
    if savedDB.ownEchoesDropped then return end
    savedDB.ownEchoesDropped = 1
    for mapID, list in pairs(savedDB.shared) do
        local own = type(savedDB.spots) == "table" and savedDB.spots[mapID]
        if type(list) == "table" and type(own) == "table" then
            for i = #list, 1, -1 do
                local s = list[i]
                for _, o in ipairs(own) do
                    local dx, dy = (s.x or 9) - (o.x or 0), (s.y or 9) - (o.y or 0)
                    if dx * dx + dy * dy <= MERGE_RADIUS * MERGE_RADIUS and type(s.fish) == "table" and type(o.fish) == "table" then
                        local within = true
                        for itemID, count in pairs(s.fish) do
                            if (tonumber(count) or 0) > (tonumber(o.fish[itemID]) or 0) then within = false break end
                        end
                        if within then table.remove(list, i) break end
                    end
                end
            end
        end
    end
end

ns:SubscribeAddonEvent("AM_DB_READY", function()
    ns.db.shared = ns.db.shared or {}
    pcall(dropOwnEchoes, ns.db)
    playerName = (UnitName("player") or "Player") .. "-" .. ((GetNormalizedRealmName and GetNormalizedRealmName()) or (GetRealmName and GetRealmName()) or "")
    local name, second = UnitName("player")

    if type(name) == "string" and type(second) == "string" and second ~= ""
        and not (issecretvalue and (issecretvalue(name) or issecretvalue(second))) then
        playerWithSurname = name .. " " .. second
    end
    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
end)
ns:SubscribeAddonEvent("CHAT_MSG_ADDON", PartyGuildSpotSync.onMessage)
