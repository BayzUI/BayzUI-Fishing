local _, ns = ...

local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, entry in pairs(value) do result[key] = copy(entry) end
    return result
end

local function spotLists(source)
    local maps = {}
    for map, rows in pairs(source or {}) do
        local keys, list = {}, {}
        for key in pairs(rows) do keys[#keys + 1] = key end
        table.sort(keys, function(a, b)
            if type(a) ~= type(b) then return type(a) == "number" end
            return a < b
        end)
        for _, key in ipairs(keys) do list[#list + 1] = copy(rows[key]) end
        maps[map] = list
    end
    return maps
end

local function addReports(shared, reports)
    local cells = {}
    local function cellKey(x, y) return ("%.3f:%.3f"):format(x, y) end
    for map, spots in pairs(shared) do
        cells[map] = {}
        for _, spot in ipairs(spots) do cells[map][cellKey(spot.x, spot.y)] = spot end
    end
    for _, row in pairs(reports or {}) do
        local map, key = row.m, cellKey(row.x, row.y)
        cells[map], shared[map] = cells[map] or {}, shared[map] or {}
        local spot = cells[map][key]
        if not spot then
            spot = {x = row.x, y = row.y, fish = {}, n = 0}
            shared[map][#shared[map] + 1] = spot
            cells[map][key] = spot
        end
        local previous = spot.fish[row.id] or 0
        if row.n > previous then
            spot.fish[row.id] = row.n
            spot.n = spot.n + row.n - previous
        end
        spot.last = math.max(spot.last or 0, row.last)
    end
end

function ns.ImportFishing3(root)
    local current = root.fishing3
    if type(current) ~= "table" or current.schema ~= 3 or root.beforeFishing3Import then return root end

    local result = {fishing3 = current, beforeFishing3Import = {}}
    for key, value in pairs(root) do
        if key ~= "fishing3" then
            result.beforeFishing3Import[key] = value
            result[key] = copy(value)
        end
    end
    for _, key in ipairs({"settings", "journal", "totals", "recent", "catchLog", "logSubs",
        "eventLog", "catchLogSeeded", "hudPos", "logPos", "characters", "caughtClams", "ownEchoesDropped"}) do
        result[key] = copy(current[key])
    end
    result.spots = spotLists(current.spots)
    result.shared = spotLists(current.shared)
    addReports(result.shared, current.reports)
    local settings = result.settings or {}
    result.settings = settings
    if settings.clam ~= nil then settings.autoClam = settings.clam end
    if type(settings.pos) == "table" then
        settings.minimapFreeX, settings.minimapFreeY = settings.pos[1], settings.pos[2]
    end
    if type(settings.hud) == "table" then
        result.hudPos = {"CENTER", "CENTER", settings.hud[1], settings.hud[2]}
    end

    local latest = not current.sessionOwner and current.session or nil
    result.caughtClams = result.caughtClams or {}
    for guid, player in pairs(current.players or {}) do
        if player.summary and (not latest or player.summary.last > latest.last) then latest = player.summary end
        if type(player.clams) == "table" then
            local clams = {}
            for id, count in pairs(player.clams) do
                if count > 0 then clams[id] = {eligible = count, owned = count} end
            end
            result.caughtClams[guid] = clams
        end
    end
    result.session = copy(latest)
    return result
end
