local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local FishingJournalWindow = ns.FishingJournalWindow or {}
ns.FishingJournalWindow = FishingJournalWindow
local L = ns.L
local StyleService = ns.Style

local frameWidth, frameHeight = 368, 560
local PAD = 14
function FishingJournalWindow.buildJournalTabButtons() return {
    { key = "session", label = L["세션"] },
    { key = "recent",  label = L["기록"] },
    { key = "journal", label = L["도감"] },
    { key = "zone",    label = L["지역"] },
    { key = "golden",  label = L["황금 어장"] },
} end

local windowFrame

function FishingJournalWindow.formatElapsedSecondsAgo(t)
    local dataEntry = time() - t
    if dataEntry < 60 then return L["방금"] end
    if dataEntry < 3600 then return L["%d분 전"]:format(math.floor(dataEntry / 60)) end
    if dataEntry < 86400 then return L["%d시간 전"]:format(math.floor(dataEntry / 3600)) end
    return date("%m/%d", t)
end

function FishingJournalWindow.formatPercentageString(a, b)
    if not b or b == 0 then return "-" end
    return string.format("%.0f%%", a / b * 100)
end

function FishingJournalWindow.assembleSession(page)
    local labels = { L["시간"], L["던짐"], L["낚음"], L["놓침"], L["성공률"], L["시간당"] }
    local gap = 6
    local boxWidth = (frameWidth - PAD * 2 - gap * 2) / 3
    page.stats = {}
    for index, formatLocalizedLabel in ipairs(labels) do
        local tile = StyleService:Stat(page, formatLocalizedLabel)
        tile:SetSize(boxWidth, 50)
        local columnIndex, rowWidget = (index - 1) % 3, math.floor((index - 1) / 3)
        tile:SetPoint("TOPLEFT", columnIndex * (boxWidth + gap), -rowWidget * (50 + gap))
        page.stats[index] = tile
    end

    page.skill = StyleService:Text(page, 11, StyleService.muted)
    page.skill:SetPoint("TOPLEFT", 0, -114)
    page.lure = StyleService:Text(page, 11, StyleService.muted)
    page.lure:SetPoint("TOPRIGHT", 0, -114)
    page.lure:SetJustifyH("RIGHT")

    page.gold = StyleService:Text(page, 11, StyleService.muted)
    page.gold:SetPoint("TOPLEFT", 0, -130)
    page.gold:SetPoint("TOPRIGHT", 0, -130)

    -- Live Readiness Strip (rod + lure + buff food + zone skill gap)
    local readyBox = CreateFrame("Frame", nil, page, "BackdropTemplate")
    StyleService:Panel(readyBox, { 0.06, 0.10, 0.14, 0.92 }, { 0.204, 0.298, 0.357, 0.75 })
    readyBox:SetPoint("TOPLEFT", 0, -148)
    readyBox:SetPoint("TOPRIGHT", 0, -148)
    readyBox:SetHeight(34)
    readyBox.line1 = StyleService:Text(readyBox, 10, StyleService.text)
    readyBox.line1:SetPoint("TOPLEFT", 7, -4)
    readyBox.line1:SetPoint("TOPRIGHT", -7, -4)
    if readyBox.line1.SetWordWrap then readyBox.line1:SetWordWrap(false) end
    readyBox.line2 = StyleService:Text(readyBox, 10, StyleService.muted)
    readyBox.line2:SetPoint("BOTTOMLEFT", 7, 4)
    readyBox.line2:SetPoint("BOTTOMRIGHT", -7, 4)
    if readyBox.line2.SetWordWrap then readyBox.line2:SetWordWrap(false) end
    page.readyBox = readyBox

    -- 1-Click Action Strip
    local koUI = (L["설정"] == "설정")
    local actionBar = CreateFrame("Frame", nil, page)
    actionBar:SetPoint("TOPLEFT", 0, -187)
    actionBar:SetPoint("TOPRIGHT", 0, -187)
    actionBar:SetHeight(22)
    local hasMg = type(rawget(_G, "BayzUI_MiniGames")) == "table" and type(_G.BayzUI_MiniGames.Toggle) == "function"
    local actDefs = {
        { label = koUI and "낚싯대 교체" or "Swap Rod", onClick = function()
            if InCombatLockdown and InCombatLockdown() then return end
            if ns.EquipBestPole then ns:EquipBestPole() end
            page:Tick()
        end },
        { label = koUI and "현재 지역 지도" or "Zone Map", onClick = function()
            local mID = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
            if ns.ShowFishOnMap then ns:ShowFishOnMap(nil, mID) end
        end },
        { label = koUI and "낚시 기록" or "Logs", onClick = function()
            if ns.ToggleLogWindow then ns:ToggleLogWindow() end
        end },
    }
    if hasMg then
        actDefs[#actDefs + 1] = { label = L["미니게임"] or (koUI and "미니게임" or "Mini Games"), tone = "gold", onClick = function()
            local mg = rawget(_G, "BayzUI_MiniGames")
            if type(mg) == "table" and type(mg.Toggle) == "function" then pcall(mg.Toggle) end
        end }
    end
    local aGap = 4
    local aCount = #actDefs
    local aW = math.floor((frameWidth - PAD * 2 - aGap * (aCount - 1)) / aCount)
    for idx, def in ipairs(actDefs) do
        local b = StyleService:Button(actionBar, def.label, def.onClick)
        b:SetSize(aW, 20)
        b:ClearAllPoints()
        b:SetPoint("LEFT", (idx - 1) * (aW + aGap), 0)
        if def.tone and ns.Skin and ns.Skin.Button then pcall(ns.Skin.Button, b, def.tone) end
        if b.t then
            b.t:ClearAllPoints()
            b.t:SetPoint("LEFT", 4, 0)
            b.t:SetPoint("RIGHT", -4, 0)
            if b.t.SetJustifyH then b.t:SetJustifyH("CENTER") end
            if b.t.SetWordWrap then b.t:SetWordWrap(false) end
            if ns.UIKit and ns.UIKit.FitFontString then
                ns.UIKit:FitFontString(b.t, math.max(16, aW - 8), 1)
            end
        end
    end

    local line = StyleService:Line(page)
    line:SetPoint("TOPLEFT", -PAD, -214)
    line:SetPoint("TOPRIGHT", PAD, -214)

    page.head = StyleService:Text(page, 12)
    page.head:SetPoint("TOPLEFT", 0, -224)
    page.head:SetText(L["이번 세션에 잡은 것"])

    page.reset = StyleService:Button(page, L["새 세션"], function() ns:ResetSession() end)
    page.reset:SetPoint("TOPRIGHT", 0, -219)
    page.reset:SetHeight(22)

    page.list = StyleService:List(page)
    page.list:SetPoint("TOPLEFT", -6, -252)
    page.list:SetPoint("BOTTOMRIGHT", 6, 0)
    page.list:SetEmptyText(L["낚싯대를 들고 낚시를 시작하면\n이번 세션 기록이 여기에 쌓여요."])

    function page:Tick()
        local stateFlag = ns:Session()
        local casts, catches, missed = stateFlag and stateFlag.casts or 0, stateFlag and stateFlag.catches or 0, stateFlag and stateFlag.missed or 0
        local dur = stateFlag and (math.max(stateFlag.last, time()) - stateFlag.start) or 0
        if stateFlag and time() - stateFlag.last > 60 then dur = stateFlag.last - stateFlag.start end
        local perHour = dur > 60 and (catches / dur * 3600) or 0
        local entryValue = {
            ns:FormatDuration(dur), casts, catches, missed,
            FishingJournalWindow.formatPercentageString(catches, casts), dur > 60 and string.format("%.0f", perHour) or "-",
        }
        for index, tile in ipairs(self.stats) do tile.value:SetText(entryValue[index]) end

        local rank, maxRank, mod = ns:FishingSkill()
        local mapID = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
        local _, needSkill = ns:ExpectedHere(mapID)
        if rank then
            local bonus = (mod and mod > 0) and ("  |cff45c7e0+" .. mod .. "|r") or ""
            self.skill:SetText(string.format(L["낚시 숙련 |cffeeeff2%d / %d|r%s"], rank, maxRank, bonus))
        else
            self.skill:SetText("")
        end
        local lure = ns:LureRemaining()
        if lure then
            self.lure:SetText(L["미끼 %s"]:format("|cff45c7e0" .. ns:FormatDuration(lure) .. "|r"))
        else
            self.lure:SetText(ns:HasPole() and L["미끼 없음"] or "")
        end
        if self.gold and ns.GetSessionGoldStats then
            local totalCopper, copperPerHour = ns:GetSessionGoldStats(stateFlag)
            local totalStr = ns.FormatGoldColored and ns:FormatGoldColored(totalCopper, true) or "0g"
            local gphStr = (copperPerHour and copperPerHour > 0 and ns.FormatGoldColored)
                and (ns:FormatGoldColored(copperPerHour) .. "/hr")
                or "|cff8c94a3-/hr|r"
            self.gold:SetText(L["수익"] .. " " .. totalStr .. "  |cff8c94a3·|r  " .. gphStr)
        end
        if self.readyBox then
            local ko = (L["설정"] == "설정")
            local wornID = GetInventoryItemID and GetInventoryItemID("player", 16)
            local hasPole = ns:HasPole()
            local rodText
            if hasPole and wornID then
                local gm = ns.FishingGearManager
                local bonus = (gm and gm.resolvePoleBonus and gm.resolvePoleBonus(wornID)) or 0
                rodText = "|cff60cea3" .. ns:ItemName(wornID) .. (bonus > 0 and (" (+" .. bonus .. ")") or "") .. "|r"
            else
                rodText = ko and "|cffd9a066낚싯대 미착용|r" or "|cffd9a066No rod equipped|r"
            end
            local best = ns.DoubleClickCastEngine and ns.DoubleClickCastEngine.resolveBestLure and ns.DoubleClickCastEngine.resolveBestLure()
            local cntFn = (C_Item and C_Item.GetItemCount) or GetItemCount
            local lureCnt = (best and cntFn and (ns.CoerceSafeNumber and ns.CoerceSafeNumber(ns.UnwrapSafeValue(cntFn, best.id)) or 0)) or 0
            local autoLure = ns.settings and ns.settings.autoLure
            local lureTag = string.format(ko and "미끼 %d개 (%s)" or "Lure ×%d (%s)", lureCnt, autoLure and (ko and "자동" or "Auto") or (ko and "수동" or "Manual"))
            self.readyBox.line1:SetText(rodText .. "  |cff556677·|r  " .. lureTag)

            local hasFoodBuff = false
            if C_UnitAuras and type(C_UnitAuras.GetPlayerAuraBySpellID) == "function" then
                local okFood, foodAura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, 45694)
                hasFoodBuff = okFood and foodAura ~= nil
            end
            local foodCnt = (cntFn and (ns.CoerceSafeNumber and ns.CoerceSafeNumber(ns.UnwrapSafeValue(cntFn, 34832)) or 0)) or 0
            local foodTag = hasFoodBuff and (ko and "|cff60cea3음식 버프 활성|r" or "|cff60cea3Food Active|r")
                or (string.format(ko and "음식 %d개" or "Food ×%d", foodCnt))
            local skillTag
            if rank and needSkill then
                local total = rank + (mod or 0)
                if total < needSkill then
                    skillTag = string.format(ko and "|cffd9a066숙련 %d/%d 부족|r" or "|cffd9a066Skill %d/%d low|r", total, needSkill)
                else
                    skillTag = string.format(ko and "|cff60cea3숙련 %d/%d 충분|r" or "|cff60cea3Skill %d/%d OK|r", total, needSkill)
                end
            elseif rank then
                skillTag = string.format(ko and "숙련 %d" or "Skill %d", rank + (mod or 0))
            else
                skillTag = ko and "숙련 -" or "Skill -"
            end
            self.readyBox.line2:SetText(foodTag .. "  |cff556677·|r  " .. skillTag)
        end
    end

    function page:Refresh()
        self:Tick()
        local stateFlag = ns:Session()
        local payloadData = {}
        if stateFlag then
            local itemList = ns:GetSortedFishBreakdown(stateFlag.fish)
            local grandTotal = 0
            for _, recordEntry in ipairs(itemList) do grandTotal = grandTotal + recordEntry.count end
            for _, recordEntry in ipairs(itemList) do
                payloadData[#payloadData + 1] = {
                    itemID = recordEntry.id, icon = ns:ItemIcon(recordEntry.id), title = ns:ItemName(recordEntry.id),
                    bar = recordEntry.count / itemList[1].count,
                    right = FishingJournalWindow.formatPercentageString(recordEntry.count, grandTotal), right2 = L["%d마리"]:format(recordEntry.count),
                }
            end
        end
        self.list:SetData(payloadData)
    end
end

function FishingJournalWindow.assembleRecent(page)
    page.head = StyleService:Text(page, 12)
    page.head:SetPoint("TOPLEFT", 0, -2)
    page.head:SetText(L["최근에 낚은 기록"])
    page.info = StyleService:Text(page, 10, StyleService.muted)
    page.info:SetPoint("TOPRIGHT", 0, -4)
    page.info:SetJustifyH("RIGHT")

    page.list = StyleService:List(page)
    page.list:SetPoint("TOPLEFT", -6, -26)
    page.list:SetPoint("BOTTOMRIGHT", 6, 0)
    page.list:SetEmptyText(L["아직 기록이 없어요.\n물고기를 낚으면 시간과 위치가 남아요."])

    local function handleWidgetMouseClick(dataEntry)
        if dataEntry.mapID and dataEntry.mapID ~= 0 then ns:ShowFishOnMap(dataEntry.itemID, dataEntry.mapID) end
    end

    function page:Refresh()
        local payloadData = {}
        for _, rowEntry in ipairs(ns.db.recent) do
            local place = ns:MapName(rowEntry.m)
            if rowEntry.sub then place = place .. " · " .. rowEntry.sub end
            payloadData[#payloadData + 1] = {
                itemID = rowEntry.id, mapID = rowEntry.m, icon = ns:ItemIcon(rowEntry.id),
                title = ns:ItemName(rowEntry.id) .. ((rowEntry.q or 1) > 1 and ("  |cff8c94a3x" .. rowEntry.q .. "|r") or ""),
                sub = place,
                right = FishingJournalWindow.formatElapsedSecondsAgo(rowEntry.t),
                right2 = (rowEntry.m ~= 0) and string.format("%.0f, %.0f", rowEntry.x * 100, rowEntry.y * 100) or "",
                hint = (rowEntry.m ~= 0) and L["클릭: 지도에서 이 물고기 지점 보기"] or nil,
                onClick = handleWidgetMouseClick,
            }
        end
        self.info:SetText(#payloadData > 0 and L["%d개"]:format(#payloadData) or "")
        self.list:SetData(payloadData)
    end
end

function FishingJournalWindow.assembleJournal(page)
    page.head = StyleService:Text(page, 12)
    page.head:SetPoint("TOPLEFT", 0, -2)
    page.head:SetText(L["내 낚시 도감"])
    page.info = StyleService:Text(page, 10, StyleService.muted)
    page.info:SetPoint("TOPRIGHT", 0, -4)
    page.info:SetJustifyH("RIGHT")

    page.totals = StyleService:Text(page, 10, StyleService.muted)
    page.totals:SetPoint("TOPLEFT", 0, -22)

    page.list = StyleService:List(page)
    page.list:SetPoint("TOPLEFT", -6, -42)
    page.list:SetPoint("BOTTOMRIGHT", 6, 0)
    page.list:SetEmptyText(L["처음 낚은 물고기부터 도감에 등록돼요."])

    local function handleWidgetMouseClick(dataEntry)
        ns:ShowFishOnMap(dataEntry.itemID, dataEntry.mapID ~= 0 and dataEntry.mapID or nil)
    end

    function page:Refresh()
        local payloadData, kinds = {}, 0
        local itemList = {}
        for entityID, subIndex in pairs(ns.db.journal) do itemList[#itemList + 1] = { id = entityID, j = subIndex } end
        table.sort(itemList, function(a, b) return a.j.n > b.j.n end)
        for _, recordEntry in ipairs(itemList) do
            kinds = kinds + 1
            payloadData[#payloadData + 1] = {
                itemID = recordEntry.id, mapID = recordEntry.j.lastMap, icon = ns:ItemIcon(recordEntry.id),
                title = ns:ItemName(recordEntry.id),
                sub = L["처음: %s · %s"]:format(ns:MapName(recordEntry.j.firstMap), date("%m/%d", recordEntry.j.first)),
                right = tostring(recordEntry.j.n), right2 = L["마리"],
                hint = L["클릭: 지도에서 이 물고기 지점 보기"],
                onClick = handleWidgetMouseClick,
            }
        end
        local t = ns.db.totals
        self.info:SetText(L["%d종"]:format(kinds))
        self.totals:SetText(string.format(L["총 %d마리 · 던짐 %d · 성공률 %s"], t.catches, t.casts, FishingJournalWindow.formatPercentageString(t.catches, t.casts)))
        self.list:SetData(payloadData)
    end
end

function FishingJournalWindow.assembleZone(page)
    page.head = StyleService:Text(page, 12)
    page.head:SetPoint("TOPLEFT", 0, -2)
    page.info = StyleService:Text(page, 10, StyleService.muted)
    page.info:SetPoint("TOPRIGHT", 0, -4)
    page.info:SetJustifyH("RIGHT")

    -- Live-pool chip + 1-click Pool Pins Only toggle
    local poolRow = CreateFrame("Frame", nil, page)
    poolRow:SetPoint("TOPLEFT", 0, -20)
    poolRow:SetPoint("TOPRIGHT", 0, -20)
    poolRow:SetHeight(20)
    page.poolChip = StyleService:Text(poolRow, 10, StyleService.accent)
    page.poolChip:SetPoint("LEFT", 0, 0)
    page.poolOnlyBtn = StyleService:Button(poolRow, (L["설정"] == "설정") and "어군 핀만 보기" or "Pools Only", function()
        if not ns.settings then return end
        local currentlyPoolOnly = ns.settings.showPools == true and ns.settings.showExpected == false
        if currentlyPoolOnly then
            ns.settings.showExpected = true
        else
            ns.settings.showPools = true
            ns.settings.showExpected = false
        end
        ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "showPools")
        ns:PublishAddonEvent("AM_SETTINGS_CHANGED", "showExpected")
        page:Refresh()
    end)
    page.poolOnlyBtn:SetHeight(18)
    page.poolOnlyBtn:SetPoint("RIGHT", 0, 0)

    page.list = StyleService:List(page)
    page.list:SetPoint("TOPLEFT", -6, -44)
    page.list:SetPoint("BOTTOMRIGHT", 6, 34)
    page.list:SetEmptyText(L["이 지역은 낚시 정보가 없어요.\n낚시를 하면 기록이 쌓여요."])

    page.hint = StyleService:Text(page, 10, StyleService.muted)
    page.hint:SetPoint("BOTTOMLEFT", 0, 6)
    page.hint:SetText(L["확률은 기본 데이터 예상치예요"])

    page.map = StyleService:Button(page, L["지도 열기"], function()
        ns:ShowFishOnMap(ns.settings.filterFish, page.mapID)
    end)
    page.map:SetPoint("BOTTOMRIGHT", 0, 0)

    local function handleWidgetMouseClick(dataEntry)
        if ns.settings.filterFish == dataEntry.itemID then
            ns:SetFishFilter(nil)
        else
            ns:ShowFishOnMap(dataEntry.itemID, page.mapID)
        end
    end

    function page:Refresh()
        local mapID = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
        if ns.CoerceSafeNumber then mapID = ns.CoerceSafeNumber(mapID) end
        self.mapID = mapID
        local expected, skill, sub = ns:ExpectedHere(mapID)
        self.head:SetText(ns:MapName(mapID) .. (sub and ("  |cff8c94a3" .. sub .. "|r") or ""))

        local own, grandTotal, spots = ns:FishOnMap(mapID)
        local apiInfo = {}
        if skill then
            local rank, _, mod = ns:FishingSkill()
            local mine = rank and (rank + (mod or 0))
            local colorRGB = (mine and mine < skill) and "|cffd9a066" or "|cff45c7e0"
            apiInfo[#apiInfo + 1] = L["권장 숙련 %s"]:format(colorRGB .. skill .. "|r")
        end
        if grandTotal > 0 then apiInfo[#apiInfo + 1] = string.format(L["내 기록 %d마리"], grandTotal) end
        self.info:SetText(table.concat(apiInfo, " · "))
        if self.poolChip then
            local ko = (L["설정"] == "설정")
            local livePools = ns.GetLiveFishingPools and mapID and ns:GetLiveFishingPools(mapID) or {}
            local cnt = type(livePools) == "table" and #livePools or 0
            self.poolChip:SetText(string.format(ko and "실시간 어군: %d곳" or "Live pools: %d", cnt))
        end
        if self.poolOnlyBtn then
            local ko = (L["설정"] == "설정")
            local isOnly = ns.settings and ns.settings.showPools == true and ns.settings.showExpected == false
            local txt = isOnly and (ko and "어군 핀만 (켬)" or "Pools Only (On)") or (ko and "어군 핀만 보기" or "Pools Only")
            if self.poolOnlyBtn.t then
                self.poolOnlyBtn.t:SetText(txt)
                local getW = self.poolOnlyBtn.t.GetUnboundedStringWidth or self.poolOnlyBtn.t.GetStringWidth
                local tw = (type(getW) == "function" and tonumber(getW(self.poolOnlyBtn.t))) or 80
                self.poolOnlyBtn:SetWidth(math.min(160, math.max(84, math.ceil(tw + 18))))
            end
            if ns.Skin and ns.Skin.Select then ns.Skin.Select(self.poolOnlyBtn, isOnly) end
        end

        local itemList, visitedMap = {}, {}
        for entityID, anchorTarget in pairs(expected or {}) do
            visitedMap[entityID] = true
            itemList[#itemList + 1] = { id = entityID, pct = anchorTarget, count = own[entityID] or 0 }
        end
        for entityID, themeColor in pairs(own) do
            if not visitedMap[entityID] then itemList[#itemList + 1] = { id = entityID, count = themeColor } end
        end
        table.sort(itemList, function(a, b)
            local paVal, pbVal = a.pct or -1, b.pct or -1
            if paVal ~= pbVal then return paVal > pbVal end
            return a.count > b.count
        end)
        local top = 0
        for _, recordEntry in ipairs(itemList) do top = math.max(top, recordEntry.pct or 0) end

        local payloadData = {}
        for _, recordEntry in ipairs(itemList) do
            payloadData[#payloadData + 1] = {
                itemID = recordEntry.id, icon = ns:ItemIcon(recordEntry.id), title = ns:ItemName(recordEntry.id),
                bar = recordEntry.pct and top > 0 and (recordEntry.pct / top) or 0,
                right = recordEntry.pct and string.format("%.1f%%", recordEntry.pct) or "-",
                right2 = recordEntry.count > 0 and L["내 기록 %d"]:format(recordEntry.count) or "",
                selected = ns.settings.filterFish == recordEntry.id,
                hint = L["클릭: 지도에 이 물고기 위치 표시"],
                onClick = handleWidgetMouseClick,
            }
        end
        self.list:SetData(payloadData)
    end
end

local function makeCompactBtn(parent, width, height, label, onClick, tone)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    StyleService:Panel(b, { 1, 1, 1, 0.04 }, StyleService.border)
    b:SetSize(width, height)
    b.label = StyleService:Text(b, 10)
    b.label:SetPoint("CENTER")
    b.label:SetJustifyH("CENTER")
    b.label:SetText(label)
    b.t = b.label
    if ns.Skin then ns.Skin.Button(b, tone) end
    b:HookScript("OnEnter", function(self)
        if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(StyleService.accent)) end
    end)
    b:HookScript("OnLeave", function(self)
        if not ns.Skin and self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(StyleService.border)) end
    end)
    b:SetScript("OnClick", onClick)
    return b
end

function FishingJournalWindow.assembleGolden(page)
    page.clockHead = StyleService:Text(page, 12)
    page.clockHead:SetPoint("TOPLEFT", 0, -2)
    page.clockHead:SetText(L["어종 시계"])

    page.clockTime = StyleService:Text(page, 10, StyleService.muted)
    page.clockTime:SetPoint("TOPRIGHT", 0, -4)
    page.clockTime:SetJustifyH("RIGHT")

    page.clockRows = {}
    for index = 1, 3 do
        local row = CreateFrame("Frame", nil, page, "BackdropTemplate")
        StyleService:Panel(row, { 1, 1, 1, 0.03 }, { 0.204, 0.298, 0.357, 0.65 })
        row:SetHeight(34)
        row:SetPoint("TOPLEFT", 0, -22 - (index - 1) * 37)
        row:SetPoint("TOPRIGHT", 0, -22 - (index - 1) * 37)

        row.glow = row:CreateTexture(nil, "ARTWORK")
        row.glow:SetPoint("TOPLEFT", 1, -1)
        row.glow:SetPoint("BOTTOMLEFT", 1, 1)
        row.glow:SetWidth(3)
        row.glow:SetColorTexture(unpack(StyleService.accent))
        row.glow:Hide()

        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20)
        row.icon:SetPoint("LEFT", 8, 0)
        StyleService:Round(row, row.icon)

        row.btn = makeCompactBtn(row, 62, 22, L["어장 보기"], function()
            if row.entry and ns.NavigateToFishingSpot then
                ns:NavigateToFishingSpot(nil, row.entry.itemID, row.entry.name)
            end
        end)
        row.btn:SetPoint("RIGHT", -6, 0)

        row.title = StyleService:Text(row, 11)
        row.title:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 1)
        row.title:SetPoint("RIGHT", row.btn, "LEFT", -6, 0)

        row.status = StyleService:Text(row, 10, StyleService.muted)
        row.status:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -3)
        row.status:SetPoint("RIGHT", row.btn, "LEFT", -6, 0)

        page.clockRows[index] = row
    end

    local divider = StyleService:Line(page)
    divider:SetPoint("TOPLEFT", -PAD, -138)
    divider:SetPoint("TOPRIGHT", PAD, -138)

    page.goldHead = StyleService:Text(page, 12)
    page.goldHead:SetPoint("TOPLEFT", 0, -148)
    page.goldHead:SetText(L["오늘의 황금 어장 TOP 5"])

    page.refreshBtn = makeCompactBtn(page, 62, 20, L["새로고침"], function()
        page:Refresh(true)
    end)
    page.refreshBtn:SetPoint("TOPRIGHT", 0, -145)

    page.goldSub = StyleService:Text(page, 10, StyleService.muted)
    page.goldSub:SetPoint("TOPLEFT", 0, -166)
    page.goldSub:SetPoint("TOPRIGHT", 0, -166)
    page.goldSub:SetText(L["예상 시간당 골드 (시세 기준)"])

    page.spotRows = {}
    for index = 1, 5 do
        local row = CreateFrame("Frame", nil, page, "BackdropTemplate")
        StyleService:Panel(row, { 1, 1, 1, 0.03 }, { 0.204, 0.298, 0.357, 0.55 })
        row:SetHeight(46)
        row:SetPoint("TOPLEFT", 0, -184 - (index - 1) * 49)
        row:SetPoint("TOPRIGHT", 0, -184 - (index - 1) * 49)
        row:EnableMouse(true)

        row.rank = StyleService:Text(row, 12, index == 1 and { 1, 0.84, 0.28, 1 } or StyleService.accent)
        row.rank:SetPoint("LEFT", 8, 0)
        row.rank:SetWidth(20)
        row.rank:SetText("#" .. index)

        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(24, 24)
        row.icon:SetPoint("LEFT", row.rank, "RIGHT", 4, 0)
        StyleService:Round(row, row.icon)

        row.mapBtn = makeCompactBtn(row, 48, 22, L["지도"], function()
            if row.spot and ns.NavigateToFishingSpot then
                ns:NavigateToFishingSpot(row.spot.mapID, row.spot.topFishID, row.spot.name)
            end
        end)
        row.mapBtn:SetPoint("RIGHT", -6, 0)

        row.gph = StyleService:Text(row, 11)
        row.gph:SetPoint("TOPRIGHT", row.mapBtn, "TOPLEFT", -6, 5)
        row.gph:SetJustifyH("RIGHT")

        row.zone = StyleService:Text(row, 12)
        row.zone:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 2)
        row.zone:SetPoint("RIGHT", row.gph, "LEFT", -6, 0)

        row.fish = StyleService:Text(row, 10, StyleService.muted)
        row.fish:SetPoint("TOPLEFT", row.zone, "BOTTOMLEFT", 0, -4)
        row.fish:SetPoint("RIGHT", row.mapBtn, "LEFT", -6, 0)

        row:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(unpack(StyleService.accent))
            local s = self.spot
            if not s or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(s.name, 1, 1, 1)
            local gphTxt = ns.FormatGoldColored and ns:FormatGoldColored(s.copperPerHour, true) or "0g"
            GameTooltip:AddDoubleLine(L["시간당"], gphTxt .. "/hr", 0.72, 0.85, 0.96, 1, 0.84, 0.28)
            if s.topFishID then
                local fName = ns.ItemName and ns:ItemName(s.topFishID) or tostring(s.topFishID)
                GameTooltip:AddDoubleLine(fName, string.format("%.1f%%", s.topFishPct or 0), 1, 1, 1, 0.65, 0.72, 0.77)
            end
            if s.skill then
                GameTooltip:AddLine(L["권장 숙련 %s"]:format("|cff45c7e0" .. tostring(s.skill) .. "|r"), unpack(StyleService.muted))
            end
            if s.hasCommunityPrice then
                local isKo = (L["설정"] == "설정")
                GameTooltip:AddLine(isKo and "시세: 커뮤니티 공유 시세 반영" or "Prices: Community AH fallback active", 0.478, 0.855, 0.831)
            end
            if ns.GetLiveFishingPools then
                local livePools = ns:GetLiveFishingPools(s.mapID)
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
        row:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(0.204, 0.298, 0.357, 0.55)
            if GameTooltip then GameTooltip:Hide() end
        end)

        page.spotRows[index] = row
    end

    function page:RefreshClock()
        self.clockHead:SetText(L["어종 시계"])
        local clock = ns.GetFishClockStatus and ns:GetFishClockStatus()
        if not clock then return end
        self.clockTime:SetText(clock.timeText .. " (" .. string.format("%02d/%02d", clock.month, clock.day) .. ")")
        for index, row in ipairs(self.clockRows) do
            local entry = clock.entries[index]
            row.entry = entry
            if entry then
                row.icon:SetTexture(ns:ItemIcon(entry.itemID))
                row.title:SetText(entry.name .. "  |cff8c94a3(" .. entry.window .. ")|r")
                row.status:SetText(entry.statusText)
                row.btn.t:SetText(L["어장 보기"])
                if entry.active then
                    row.glow:Show()
                    row.status:SetTextColor(0.376, 0.808, 0.639, 1)
                    row:SetBackdropColor(0.11, 0.21, 0.18, 0.55)
                else
                    row.glow:Hide()
                    row.status:SetTextColor(unpack(StyleService.muted))
                    row:SetBackdropColor(1, 1, 1, 0.03)
                end
                row:Show()
            else
                row:Hide()
            end
        end
    end

    function page:Refresh(forceRefresh)
        self:RefreshClock()
        self.goldHead:SetText(L["오늘의 황금 어장 TOP 5"])
        self.refreshBtn.t:SetText(L["새로고침"])
        local spots = ns.GetGoldenSpots and ns:GetGoldenSpots(forceRefresh == true, 5) or {}
        local anyMarket = false
        for _, s in ipairs(spots) do
            if s.hasMarketPrice then anyMarket = true break end
        end
        self.goldSub:SetText(anyMarket and L["예상 시간당 골드 (시세 기준)"] or L["시세 정보가 없으면 상점가로 계산해요"])
        for index, row in ipairs(self.spotRows) do
            local s = spots[index]
            row.spot = s
            if s then
                row.icon:SetTexture(s.topFishID and ns:ItemIcon(s.topFishID) or StyleService.ICON_INNER)
                row.zone:SetText(s.name)
                local gphTxt = ns.FormatGoldColored and ns:FormatGoldColored(s.copperPerHour, true) or "0g"
                row.gph:SetText(gphTxt .. "/hr")
                local fName = s.topFishID and ns:ItemName(s.topFishID, true) or "-"
                local skillTxt = s.skill and (" · " .. L["권장 %d"]:format(s.skill)) or ""
                local liveTxt = ""
                if ns.GetLiveFishingPools and ns.FormatLivePoolsBadge then
                    local livePools = ns:GetLiveFishingPools(s.mapID)
                    local badge = livePools and #livePools > 0 and ns:FormatLivePoolsBadge(livePools) or nil
                    if badge then
                        liveTxt = " |cff45c7e0· " .. badge .. "|r"
                    end
                end
                row.fish:SetText(string.format("%s (%.0f%%)%s%s", fName, s.topFishPct or 0, skillTxt, liveTxt))
                row.mapBtn.t:SetText(L["지도"])
                row:Show()
            else
                row:Hide()
            end
        end
    end
end

local BUILDERS = {
    session = FishingJournalWindow.assembleSession, recent = FishingJournalWindow.assembleRecent, journal = FishingJournalWindow.assembleJournal,
    zone = FishingJournalWindow.assembleZone, golden = FishingJournalWindow.assembleGolden,
}

function FishingJournalWindow.buildWindow()
    local windowFrameEntry = CreateFrame("Frame", "BayzUI_FishingWindow", UIParent, "BackdropTemplate")
    StyleService:Panel(windowFrameEntry)
    if ns.Skin then ns.Skin.Window(windowFrameEntry) end
    windowFrameEntry:SetSize(frameWidth, frameHeight)
    windowFrameEntry:SetPoint("CENTER")
    windowFrameEntry:SetFrameStrata("DIALOG")
    if windowFrameEntry.SetToplevel then windowFrameEntry:SetToplevel(true) end
    windowFrameEntry:SetClampedToScreen(true)
    windowFrameEntry:SetMovable(true)
    windowFrameEntry:EnableMouse(true)
    windowFrameEntry:RegisterForDrag("LeftButton")
    windowFrameEntry:SetScript("OnDragStart", windowFrameEntry.StartMoving)
    windowFrameEntry:SetScript("OnDragStop", windowFrameEntry.StopMovingOrSizing)
    tinsert(UISpecialFrames, "BayzUI_FishingWindow")

    local topAccent = windowFrameEntry:CreateTexture(nil, "ARTWORK", nil, 3)
    topAccent:SetPoint("TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", -1, -1)
    topAccent:SetHeight(2)
    topAccent:SetColorTexture(StyleService.accent[1], StyleService.accent[2], StyleService.accent[3], 0.95)

    local headerBg = windowFrameEntry:CreateTexture(nil, "BACKGROUND", nil, -4)
    headerBg:SetPoint("TOPLEFT", 1, -1)
    headerBg:SetPoint("TOPRIGHT", -1, -1)
    headerBg:SetHeight(48)
    headerBg:SetColorTexture(unpack(StyleService.bgSub))

    local headerLine = windowFrameEntry:CreateTexture(nil, "ARTWORK", nil, 2)
    headerLine:SetPoint("TOPLEFT", headerBg, "BOTTOMLEFT", 0, 0)
    headerLine:SetPoint("TOPRIGHT", headerBg, "BOTTOMRIGHT", 0, 0)
    headerLine:SetHeight(2)
    headerLine:SetColorTexture(unpack(StyleService.accent))

    windowFrameEntry.logo = windowFrameEntry:CreateTexture(nil, "ARTWORK")
    windowFrameEntry.logo:SetSize(26, 26)
    windowFrameEntry.logo:SetPoint("TOPLEFT", PAD, -11)
    windowFrameEntry.logo:SetTexture(StyleService.ICON)
    StyleService:Round(windowFrameEntry, windowFrameEntry.logo)

    windowFrameEntry.title = StyleService:Text(windowFrameEntry, 14, StyleService.text, { outline = true })
    windowFrameEntry.title:SetPoint("TOPLEFT", windowFrameEntry.logo, "TOPRIGHT", 10, -1)
    windowFrameEntry.title:SetText(ns.name)

    windowFrameEntry.zone = StyleService:Text(windowFrameEntry, 11, StyleService.muted)
    windowFrameEntry.zone:SetPoint("TOPLEFT", windowFrameEntry.title, "BOTTOMLEFT", 0, -2)

    if ns.Skin and ns.Skin.Header then ns.Skin.Header(windowFrameEntry, headerLine, headerBg) end

    local close = CreateFrame("Button", nil, windowFrameEntry, "BackdropTemplate")
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", -8, -13)
    close.label = StyleService:Text(close, 14, { 1, 1, 1, 1 }, { outline = true })
    close.label:SetPoint("CENTER", 0, 0)
    close.label:SetJustifyH("CENTER")
    close.label:SetText("×")
    close.t = close.label
    if ns.Skin then ns.Skin.Button(close, "red") end
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.ControlIcon) == "function" then
        pcall(look.ControlIcon, close, "close", 12, close.label, true)
    end
    close:HookScript("OnEnter", function(self) self.label:SetTextColor(1, 1, 1, 1) end)
    close:HookScript("OnLeave", function(self) self.label:SetTextColor(1, 0.96, 0.95, 1) end)
    close:HookScript("OnMouseDown", function(self)
        if type(look) == "table" and type(look.ControlState) == "function" then pcall(look.ControlState, self, true) end
    end)
    close:HookScript("OnMouseUp", function(self)
        if type(look) == "table" and type(look.ControlState) == "function" then pcall(look.ControlState, self, false) end
    end)
    close:SetScript("OnClick", function() windowFrameEntry:Hide() end)

    local cfgBtn = StyleService:Button(windowFrameEntry, L["설정"], function() ns:OpenSettings() end)
    cfgBtn:SetHeight(22)
    cfgBtn:SetPoint("RIGHT", close, "LEFT", -4, 0)
    windowFrameEntry.cfgBtn = cfgBtn
    windowFrameEntry.title:SetPoint("RIGHT", cfgBtn, "LEFT", -8, 0)
    windowFrameEntry.title:SetJustifyH("LEFT")
    if windowFrameEntry.title.SetWordWrap then windowFrameEntry.title:SetWordWrap(false) end
    windowFrameEntry.zone:SetPoint("RIGHT", cfgBtn, "LEFT", -8, 0)
    windowFrameEntry.zone:SetJustifyH("LEFT")
    if windowFrameEntry.zone.SetWordWrap then windowFrameEntry.zone:SetWordWrap(false) end
    cfgBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("BayzUI - Fishing", unpack(StyleService.accent))
        GameTooltip:AddLine(L["왼쪽 클릭"] .. ": " .. L["설정"] .. " (/bzfish config)", 0.929, 0.957, 0.969)
        GameTooltip:Show()
    end)
    cfgBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

    local tabButtons2 = FishingJournalWindow.buildJournalTabButtons()
    local tabW = (frameWidth - PAD * 2) / #tabButtons2
    windowFrameEntry.tabs, windowFrameEntry.pages = {}, {}
    for index, t in ipairs(tabButtons2) do
        local b = CreateFrame("Button", nil, windowFrameEntry)
        b:SetSize(tabW, 30)
        b:SetPoint("TOPLEFT", PAD + (index - 1) * tabW, -52)
        b.t = StyleService:Text(b, 12, StyleService.muted)
        b.t:SetPoint("CENTER")
        b.t:SetJustifyH("CENTER")
        b.t:SetText(t.label)
        b.bar = b:CreateTexture(nil, "OVERLAY")
        b.bar:SetHeight(2)
        b.bar:SetPoint("BOTTOMLEFT", 8, 0)
        b.bar:SetPoint("BOTTOMRIGHT", -8, 0)
        b.bar:SetColorTexture(unpack(StyleService.accent))
        b:SetScript("OnEnter", function(self) if windowFrameEntry.current ~= t.key then self.t:SetTextColor(unpack(StyleService.text)) end end)
        b:SetScript("OnLeave", function(self) if windowFrameEntry.current ~= t.key then self.t:SetTextColor(unpack(StyleService.muted)) end end)
        b:SetScript("OnClick", function() windowFrameEntry:SelectTab(t.key) end)
        b.key = t.key
        windowFrameEntry.tabs[index] = b

        local page = CreateFrame("Frame", nil, windowFrameEntry)
        page:SetPoint("TOPLEFT", PAD, -116)
        page:SetPoint("BOTTOMRIGHT", -PAD, PAD)
        page:Hide()
        BUILDERS[t.key](page)
        windowFrameEntry.pages[t.key] = page
    end
    local tabLine = StyleService:Line(windowFrameEntry)
    tabLine:SetPoint("TOPLEFT", 0, -82)
    tabLine:SetPoint("TOPRIGHT", 0, -82)

    local clockBar = CreateFrame("Button", nil, windowFrameEntry, "BackdropTemplate")
    StyleService:Panel(clockBar, { 0.08, 0.13, 0.17, 0.90 }, { 0.204, 0.298, 0.357, 0.65 })
    clockBar:SetHeight(24)
    clockBar:SetPoint("TOPLEFT", PAD, -86)
    clockBar:SetPoint("TOPRIGHT", -PAD, -86)
    clockBar.text = StyleService:Text(clockBar, 10, StyleService.muted)
    clockBar.text:SetPoint("LEFT", 8, 0)
    clockBar.text:SetPoint("RIGHT", -8, 0)
    clockBar:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(unpack(StyleService.accent)) end)
    clockBar:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.204, 0.298, 0.357, 0.65) end)
    clockBar:SetScript("OnClick", function() windowFrameEntry:SelectTab("golden") end)
    windowFrameEntry.clockBar = clockBar

    function windowFrameEntry:UpdateClockStrip()
        if not self.clockBar or not ns.GetFishClockStatus then return end
        local clock = ns:GetFishClockStatus()
        if not clock then return end
        local parts = { "|cff8c94a3" .. L["어종 시계"] .. " " .. clock.timeText .. "|r" }
        if clock.nightfin.active then
            parts[#parts + 1] = "|cff60cea3" .. clock.nightfin.shortName .. " " .. clock.nightfin.statusText .. "|r"
        elseif clock.sunscale.active then
            parts[#parts + 1] = "|cffffd14d" .. clock.sunscale.shortName .. " " .. clock.sunscale.statusText .. "|r"
        else
            local nextEntry = (clock.nightfin.untilMin <= clock.sunscale.untilMin) and clock.nightfin or clock.sunscale
            parts[#parts + 1] = "|cff8c94a3" .. nextEntry.shortName .. " " .. nextEntry.statusText .. "|r"
        end
        if clock.seasonal then
            parts[#parts + 1] = "|cff7ac6e8" .. clock.seasonal.shortName .. "|r"
        end
        self.clockBar.text:SetText(table.concat(parts, "  ·  "))
    end

    function windowFrameEntry:SelectTab(key)
        if not self.pages[key] then key = "session" end
        self.current = key
        ns.settings.tab = key
        local tabs = FishingJournalWindow.buildJournalTabButtons()
        for entryIndex, b in ipairs(self.tabs) do
            if tabs[entryIndex] then b.t:SetText(tabs[entryIndex].label) end
            local onVal = b.key == key
            b.t:SetTextColor(unpack(onVal and StyleService.text or StyleService.muted))
            b.bar:SetShown(onVal)
            if ns.Skin then ns.Skin.Select(b, onVal) end
        end
        for entryKey, page in pairs(self.pages) do page:SetShown(entryKey == key) end
        self:Refresh()
    end

    function windowFrameEntry:Refresh()
        if self.cfgBtn and self.cfgBtn.t then
            self.cfgBtn.t:SetText(L["설정"])
            local getW = self.cfgBtn.t.GetUnboundedStringWidth or self.cfgBtn.t.GetStringWidth
            local tw = (type(getW) == "function" and tonumber(getW(self.cfgBtn.t))) or 36
            self.cfgBtn:SetWidth(math.min(128, math.max(46, math.ceil(tw + 20))))
        end
        local tabs = FishingJournalWindow.buildJournalTabButtons()
        for entryIndex, b in ipairs(self.tabs) do
            if tabs[entryIndex] then b.t:SetText(tabs[entryIndex].label) end
        end
        local mapID = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
        if ns.CoerceSafeNumber then mapID = ns.CoerceSafeNumber(mapID) end
        self.zone:SetText(ns:MapName(mapID))
        self:UpdateClockStrip()
        local page = self.pages[self.current]
        if page and page.Refresh then page:Refresh() end
    end

    local elapsed = 0
    local clockElapsed = 0
    windowFrameEntry:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        if elapsed < 1 then return end
        elapsed = 0
        if self.current == "session" then self.pages.session:Tick() end
        clockElapsed = clockElapsed + 1
        if clockElapsed >= 30 then
            clockElapsed = 0
            self:UpdateClockStrip()
            if self.current == "golden" and self.pages.golden and self.pages.golden.RefreshClock then
                self.pages.golden:RefreshClock()
            end
        end
    end)

    windowFrameEntry:SetScript("OnShow", function(self) self:SelectTab(self.current or ns.settings.tab or "session") end)
    windowFrameEntry:Hide()
    return windowFrameEntry
end

function ns:OpenWindowTab(tab)
    windowFrame = windowFrame or FishingJournalWindow.buildWindow()
    windowFrame:Show()
    windowFrame:SelectTab(tab or windowFrame.current or ns.settings.tab or "session")
    return windowFrame
end

function ns:ToggleWindow(tab)
    if tab == "options" then
        ns:OpenSettings()
        return
    end
    windowFrame = windowFrame or FishingJournalWindow.buildWindow()
    if tab then

        if windowFrame:IsShown() and windowFrame.current == tab then
            windowFrame:Hide()
            return
        end
        windowFrame:Show()
        windowFrame:SelectTab(tab)
        return
    end
    windowFrame:SetShown(not windowFrame:IsShown())
end

local pending = false
function FishingJournalWindow.syncIfShown()
    if not windowFrame or not windowFrame:IsShown() or pending then return end
    pending = true
    C_Timer.After(0.1, function()
        pending = false
        if windowFrame:IsShown() then windowFrame:Refresh() end
    end)
end
ns:SubscribeAddonEvent("AM_DATA_CHANGED", FishingJournalWindow.syncIfShown)
ns:SubscribeAddonEvent("AM_SETTINGS_CHANGED", FishingJournalWindow.syncIfShown)
ns:SubscribeAddonEvent("ZONE_CHANGED_NEW_AREA", FishingJournalWindow.syncIfShown)
ns:SubscribeAddonEvent("ZONE_CHANGED", FishingJournalWindow.syncIfShown)
ns:SubscribeAddonEvent("GET_ITEM_INFO_RECEIVED", FishingJournalWindow.syncIfShown)

ns:SubscribeAddonEvent("ITEM_DATA_LOAD_RESULT", FishingJournalWindow.syncIfShown)
ns:SubscribeAddonEvent("PLAYER_EQUIPMENT_CHANGED", FishingJournalWindow.syncIfShown)
