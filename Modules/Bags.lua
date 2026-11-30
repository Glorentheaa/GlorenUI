local _, ns = ...

local UI = ns.UI

local BagsMod = {}

local hiddenParent = CreateFrame("Frame")
hiddenParent:Hide()

local bagsWindow
local bankWindow
local bagsContent
local bankContent

local bagHolders = {}
local buttonPool = {}
local bagBarButtons = {}
local originalParents = {}

local hooksInstalled = false
local isBankOpen = false
local isMerchantOpen = false
local pendingCombatRefresh = false
local lastToggleTime = 0
local hoveredBagFilter = nil

local CATEGORY_ORDER = {
    { key = "new", labelKey = "BAGS_CAT_NEW" },
    { key = "hearth", labelKey = "BAGS_CAT_HEARTH" },
    { key = "quest", labelKey = "BAGS_CAT_QUEST" },
    { key = "equipment", labelKey = "BAGS_CAT_EQUIPMENT" },
    { key = "consumable", labelKey = "BAGS_CAT_CONSUMABLE" },
    { key = "trade", labelKey = "BAGS_CAT_TRADE" },
    { key = "recipe", labelKey = "BAGS_CAT_RECIPE" },
    { key = "misc", labelKey = "BAGS_CAT_MISC" },
    { key = "junk", labelKey = "BAGS_CAT_JUNK" },
}

local HEARTH_ITEM_IDS = {
    [6948] = true, -- Hearthstone
    [110560] = true, -- Garrison Hearthstone
    [140192] = true, -- Dalaran Hearthstone
    [141605] = true, -- Flight Master's Whistle
}

local function GetConfig()
    return ns.db and ns.db.modules and ns.db.modules.bags
end

local function IsBagsEnabled()
    return ns:IsModuleEnabled("bags")
end

local function GetBagIndexes()
    local list = {}
    local enumBag = Enum and Enum.BagIndex
    if enumBag then
        list[#list + 1] = enumBag.Backpack or 0
        list[#list + 1] = enumBag.Bag_1 or 1
        list[#list + 1] = enumBag.Bag_2 or 2
        list[#list + 1] = enumBag.Bag_3 or 3
        list[#list + 1] = enumBag.Bag_4 or 4
        local reagent = enumBag.ReagentBag or 5
        if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(reagent) > 0 then
            list[#list + 1] = reagent
        end
    else
        for i = 0, 4 do
            list[#list + 1] = i
        end
    end
    return list
end

local function GetBankIndexes()
    local list = {}
    local enumBankType = Enum and Enum.BankType
    if C_Bank and C_Bank.FetchPurchasedBankTabIDs and enumBankType and enumBankType.Character then
        local ok, tabs = pcall(C_Bank.FetchPurchasedBankTabIDs, enumBankType.Character)
        if ok and type(tabs) == "table" and #tabs > 0 then
            for i = 1, #tabs do
                list[#list + 1] = tabs[i]
            end
            return list
        end
    end
    local enumBag = Enum and Enum.BagIndex
    if enumBag and enumBag.Bank then
        list[#list + 1] = enumBag.Bank
    end
    for i = 5, 11 do
        if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(i) > 0 then
            list[#list + 1] = i
        end
    end
    return list
end

local function GetHolderForBag(parentContainer, bagID)
    if not bagHolders[bagID] then
        local holder = CreateFrame("Frame", nil, parentContainer)
        holder:SetSize(1, 1)
        holder:SetID(bagID)
        bagHolders[bagID] = holder
    elseif bagHolders[bagID]:GetParent() ~= parentContainer then
        bagHolders[bagID]:SetParent(parentContainer)
    end
    return bagHolders[bagID]
end

local function ApplyQualityBorder(btn, quality, showBorder)
    if not btn._glorenBorder then
        local border = CreateFrame("Frame", nil, btn, "BackdropTemplate")
        border:SetAllPoints()
        border:SetFrameLevel(btn:GetFrameLevel() + 2)
        border:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        border:Hide()
        btn._glorenBorder = border
    end

    if showBorder and quality and quality >= 2 and C_Item and C_Item.GetItemQualityColor then
        local r, g, b = C_Item.GetItemQualityColor(quality)
        if r and g and b then
            btn._glorenBorder:SetBackdropBorderColor(r, g, b, 0.92)
            btn._glorenBorder:Show()
            return
        end
    end
    btn._glorenBorder:Hide()
end

local function ApplySlotDecorations(btn, bagID, slotID, info, cfg)
    if not btn._glorenIlvl then
        local ilvl = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        ilvl:SetPoint("TOPLEFT", 2, -2)
        ilvl:SetTextColor(1, 0.92, 0.55)
        btn._glorenIlvl = ilvl

        local junk = btn:CreateTexture(nil, "OVERLAY")
        junk:SetSize(13, 13)
        junk:SetPoint("BOTTOMLEFT", 2, 2)
        junk:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
        junk:Hide()
        btn._glorenJunk = junk
    end

    local texture = info and info.iconFileID
    local count = info and info.stackCount
    local locked = info and info.isLocked
    local quality = info and info.quality
    local link = info and info.hyperlink
    local itemID = info and info.itemID
    local hasNoValue = info and info.hasNoValue

    if SetItemButtonTexture then
        SetItemButtonTexture(btn, texture)
    elseif btn.icon then
        btn.icon:SetTexture(texture)
    end

    if SetItemButtonCount then
        SetItemButtonCount(btn, count or 0)
    end
    if SetItemButtonDesaturated then
        SetItemButtonDesaturated(btn, locked and true or false)
    end
    if SetItemButtonQuality then
        pcall(SetItemButtonQuality, btn, quality, itemID or link, false, info and info.isBound)
    end
    if ClearItemButtonOverlay and not info then
        pcall(ClearItemButtonOverlay, btn)
    end

    ApplyQualityBorder(btn, quality, cfg and cfg.showQualityBorder ~= false)

    -- Cooldown
    if btn.Cooldown and C_Container and C_Container.GetContainerItemCooldown then
        local startTime, duration, enable = C_Container.GetContainerItemCooldown(bagID, slotID)
        if startTime and duration and enable and duration > 0 and btn.Cooldown.SetCooldown then
            btn.Cooldown:SetCooldown(startTime, duration)
            btn.Cooldown:Show()
        else
            btn.Cooldown:Hide()
        end
    end

    -- Item level on equipment
    local showIlvl = false
    if info and link and cfg and cfg.showItemLevel ~= false and C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, equipLoc, _, classID = C_Item.GetItemInfoInstant(link)
        if (classID == 2 or classID == 4) and equipLoc and equipLoc ~= "" then
            if C_Item.GetDetailedItemLevelInfo then
                local effectiveLvl = C_Item.GetDetailedItemLevelInfo(link)
                if effectiveLvl and effectiveLvl > 1 then
                    btn._glorenIlvl:SetText(tostring(effectiveLvl))
                    showIlvl = true
                end
            end
        end
    end
    btn._glorenIlvl:SetShown(showIlvl)

    -- Junk badge
    local isSellableJunk = info and quality == 0 and not hasNoValue
    btn._glorenJunk:SetShown(isSellableJunk and (cfg and cfg.showJunkIcon ~= false) or false)

    if btn.UpgradeIcon then
        btn.UpgradeIcon:Hide()
    end
    if btn.NewItemTexture then
        local isNew = C_NewItems and C_NewItems.IsNewItem and C_NewItems.IsNewItem(bagID, slotID)
        btn.NewItemTexture:SetShown(isNew and true or false)
    end
end

local function GetSlotButton(parentContainer, bagID, slotID)
    buttonPool[bagID] = buttonPool[bagID] or {}
    local btn = buttonPool[bagID][slotID]
    if not btn then
        if InCombatLockdown and InCombatLockdown() then
            pendingCombatRefresh = true
            return nil
        end
        local holder = GetHolderForBag(parentContainer, bagID)
        local btnName = "GlorenUIBagSlot_" .. tostring(bagID) .. "_" .. tostring(slotID)
        btn = CreateFrame("ItemButton", btnName, holder, "ContainerFrameItemButtonTemplate")
        btn:SetID(slotID)
        if btn.SetBagID then
            btn:SetBagID(bagID)
        end
        buttonPool[bagID][slotID] = btn
    else
        local holder = GetHolderForBag(parentContainer, bagID)
        if btn:GetParent() ~= holder then
            btn:SetParent(holder)
        end
    end
    return btn
end

local function ClassifyItem(bagID, slotID, info)
    if C_NewItems and C_NewItems.IsNewItem and C_NewItems.IsNewItem(bagID, slotID) then
        return "new"
    end
    if info.quality == 0 then
        return "junk"
    end
    local itemID = info.itemID
    if itemID and HEARTH_ITEM_IDS[itemID] then
        return "hearth"
    end
    if C_Container and C_Container.GetContainerItemQuestInfo then
        local qInfo = C_Container.GetContainerItemQuestInfo(bagID, slotID)
        if qInfo and (qInfo.isQuestItem or qInfo.questID) then
            return "quest"
        end
    end

    local classID
    if info.hyperlink and C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, _, cid = C_Item.GetItemInfoInstant(info.hyperlink)
        classID = cid
    end

    if classID == 12 then
        return "quest"
    elseif classID == 2 or classID == 4 then
        return "equipment"
    elseif classID == 0 then
        return "consumable"
    elseif classID == 7 then
        return "trade"
    elseif classID == 3 or classID == 9 then
        return "recipe"
    end
    return "misc"
end

local QUALITY_KEYWORDS = {
    [0] = "poor junk gray",
    [1] = "common white",
    [2] = "uncommon green",
    [3] = "rare blue",
    [4] = "epic purple",
    [5] = "legendary orange",
}

local function MatchesSearch(query, bagID, slotID, info)
    if not query or query == "" then
        return true
    end
    if not info then
        return false
    end
    local q = query:lower()

    if q == "new" and C_NewItems and C_NewItems.IsNewItem and C_NewItems.IsNewItem(bagID, slotID) then
        return true
    end
    if info.isBound and (q == "soulbound" or q == "bound") then
        return true
    elseif not info.isBound and q == "boe" then
        return true
    end

    local qualWord = QUALITY_KEYWORDS[info.quality or -1]
    if qualWord and qualWord:find(q, 1, true) then
        return true
    end

    local name, itemType, itemSubType
    if info.hyperlink and C_Item and C_Item.GetItemInfo then
        local iName, _, _, _, _, iType, iSub = C_Item.GetItemInfo(info.hyperlink)
        name, itemType, itemSubType = iName, iType, iSub
    end
    if type(name) == "string" and name:lower():find(q, 1, true) then
        return true
    end
    if type(itemType) == "string" and itemType:lower():find(q, 1, true) then
        return true
    end
    if type(itemSubType) == "string" and itemSubType:lower():find(q, 1, true) then
        return true
    end
    return false
end

local function HideAllPoolButtons(bagIDs)
    for b = 1, #bagIDs do
        local bid = bagIDs[b]
        local list = buttonPool[bid]
        if list then
            for s = 1, #list do
                list[s]:Hide()
            end
        end
    end
end

local function PlaceEmptyTile(win, scrollChild, x, y, iconSize, firstFreeBag, firstFreeSlot, freeCount)
    if not win.emptyTile then
        local tile = CreateFrame("Button", nil, scrollChild, "BackdropTemplate")
        tile:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        tile:SetBackdropColor(0.10, 0.12, 0.16, 0.85)
        tile:SetBackdropBorderColor(0.35, 0.40, 0.50, 0.80)

        local icon = tile:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 3, -3)
        icon:SetPoint("BOTTOMRIGHT", -3, 3)
        icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        icon:SetAlpha(0.75)

        local count = tile:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        count:SetPoint("BOTTOMRIGHT", -2, 2)
        tile.countText = count

        tile:RegisterForDrag("LeftButton")
        tile:SetScript("OnClick", function(self)
            if self.freeBag ~= nil and self.freeSlot ~= nil and GetCursorInfo and GetCursorInfo() ~= nil then
                if C_Container and C_Container.PickupContainerItem then
                    pcall(C_Container.PickupContainerItem, self.freeBag, self.freeSlot)
                end
            end
        end)
        tile:SetScript("OnReceiveDrag", function(self)
            if self.freeBag ~= nil and self.freeSlot ~= nil and C_Container and C_Container.PickupContainerItem then
                pcall(C_Container.PickupContainerItem, self.freeBag, self.freeSlot)
            end
        end)
        tile:SetScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(ns.L.BAGS_EMPTY_SLOTS, 1, 0.82, 0)
                GameTooltip:AddLine(tostring(self.freeTotal or 0), 1, 1, 1)
                GameTooltip:Show()
            end
        end)
        tile:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
        win.emptyTile = tile
    end

    local tile = win.emptyTile
    tile:SetSize(iconSize, iconSize)
    tile:ClearAllPoints()
    tile:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", x, y)
    tile.freeBag = firstFreeBag
    tile.freeSlot = firstFreeSlot
    tile.freeTotal = freeCount
    tile.countText:SetText(tostring(freeCount))
    tile:Show()
end

local function LayoutContainerWindow(win, scrollChild, bagIDs, isBank)
    if not (win and win:IsShown()) then
        return
    end
    local cfg = GetConfig()
    local L = ns.L
    local cols = math.max(6, math.min(16, (cfg and cfg.columns) or 10))
    local iconSize = math.max(28, math.min(48, (cfg and cfg.iconSize) or 37))
    local gap = 4
    local viewMode = (cfg and cfg.viewMode) or "category"
    local searchQuery = win.searchBox and win.searchBox:GetText() or ""

    HideAllPoolButtons(bagIDs)
    if win.catHeaders then
        for i = 1, #win.catHeaders do
            win.catHeaders[i]:Hide()
        end
    end
    if win.emptyTile then
        win.emptyTile:Hide()
    end

    local totalSlots = 0
    local freeSlots = 0
    local firstFreeBag, firstFreeSlot = nil, nil
    local items = {}
    local singleSlots = {}

    for b = 1, #bagIDs do
        local bagID = bagIDs[b]
        local numSlots = (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bagID))
            or 0
        for slotID = 1, numSlots do
            totalSlots = totalSlots + 1
            local info = C_Container
                and C_Container.GetContainerItemInfo
                and C_Container.GetContainerItemInfo(bagID, slotID)
            if not info then
                freeSlots = freeSlots + 1
                if not firstFreeBag then
                    firstFreeBag, firstFreeSlot = bagID, slotID
                end
            else
                items[#items + 1] = {
                    bagID = bagID,
                    slotID = slotID,
                    info = info,
                    category = ClassifyItem(bagID, slotID, info),
                }
            end
            singleSlots[#singleSlots + 1] = { bagID = bagID, slotID = slotID, info = info }
        end
    end

    local contentWidth = cols * iconSize + (cols - 1) * gap
    local totalHeight
    local headerIdx = 0

    local function PlaceButton(entry, x, y)
        local btn = GetSlotButton(scrollChild, entry.bagID, entry.slotID)
        if not btn then
            return
        end
        local scale = iconSize / 37
        btn:SetScale(scale)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", x / scale, y / scale)
        ApplySlotDecorations(btn, entry.bagID, entry.slotID, entry.info, cfg)

        local matches = MatchesSearch(searchQuery, entry.bagID, entry.slotID, entry.info)
        local bagFilterMatch = (hoveredBagFilter == nil) or (hoveredBagFilter == entry.bagID)
        if matches and bagFilterMatch then
            btn:SetAlpha(1.0)
        else
            btn:SetAlpha(0.22)
        end
        btn:Show()
    end

    if viewMode == "single" then
        for idx = 1, #singleSlots do
            local entry = singleSlots[idx]
            local col = (idx - 1) % cols
            local row = math.floor((idx - 1) / cols)
            PlaceButton(entry, col * (iconSize + gap), -(row * (iconSize + gap)))
        end
        local rows = math.max(1, math.ceil(#singleSlots / cols))
        totalHeight = rows * iconSize + math.max(0, rows - 1) * gap + 6
    else
        -- Category View
        local grouped = {}
        for i = 1, #CATEGORY_ORDER do
            grouped[CATEGORY_ORDER[i].key] = {}
        end
        for i = 1, #items do
            local it = items[i]
            local bucket = grouped[it.category] or grouped.misc
            bucket[#bucket + 1] = it
        end

        local curY = 0
        win.catHeaders = win.catHeaders or {}

        for i = 1, #CATEGORY_ORDER do
            local catDef = CATEGORY_ORDER[i]
            local list = grouped[catDef.key]
            if #list > 0 then
                headerIdx = headerIdx + 1
                local hdr = win.catHeaders[headerIdx]
                if not hdr then
                    hdr = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                    win.catHeaders[headerIdx] = hdr
                end
                hdr:ClearAllPoints()
                hdr:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 2, -curY)
                hdr:SetText(string.format("%s |cff888888(%d)|r", L[catDef.labelKey], #list))
                hdr:Show()
                curY = curY + 16

                for idx = 1, #list do
                    local col = (idx - 1) % cols
                    local row = math.floor((idx - 1) / cols)
                    PlaceButton(list[idx], col * (iconSize + gap), -(curY + row * (iconSize + gap)))
                end

                local rows = math.ceil(#list / cols)
                curY = curY + rows * iconSize + (rows - 1) * gap + 10
            end
        end

        if freeSlots > 0 and cfg and cfg.showEmptySlots ~= false then
            headerIdx = headerIdx + 1
            local hdr = win.catHeaders[headerIdx]
            if not hdr then
                hdr = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                win.catHeaders[headerIdx] = hdr
            end
            hdr:ClearAllPoints()
            hdr:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 2, -curY)
            hdr:SetText(string.format("%s |cff888888(%d)|r", L.BAGS_EMPTY_SLOTS, freeSlots))
            hdr:Show()
            curY = curY + 16

            PlaceEmptyTile(win, scrollChild, 0, -curY, iconSize, firstFreeBag, firstFreeSlot, freeSlots)
            curY = curY + iconSize + 8
        end

        totalHeight = math.max(iconSize + 10, curY)
    end

    scrollChild:SetSize(contentWidth, totalHeight)

    -- Resize window cleanly to fit grid width + comfortable max height
    local extraScrollW = 24
    local bagBarOffset = (not isBank and cfg and cfg.showBagBar) and 42 or 0
    local chromeTop = 62 + bagBarOffset
    local chromeBottom = 36
    local maxScrollH = math.floor((GetScreenHeight and GetScreenHeight() or 1080) * 0.62)
    local scrollH = math.max(120, math.min(maxScrollH, totalHeight))

    win:SetSize(contentWidth + 24 + extraScrollW, chromeTop + scrollH + chromeBottom)
    win.scroll:ClearAllPoints()
    win.scroll:SetPoint("TOPLEFT", 12, -chromeTop)
    win.scroll:SetPoint("BOTTOMRIGHT", -28, chromeBottom)

    win.slotsText:SetText(string.format(L.BAGS_SLOTS_FREE, freeSlots, totalSlots))

    -- Footer: gold + currencies + merchant junk button
    if not isBank then
        if win.goldText and GetMoney and GetCoinTextureString then
            win.goldText:SetText(GetCoinTextureString(GetMoney()))
        end
        if win.currencyText and C_CurrencyInfo and C_CurrencyInfo.GetBackpackCurrencyInfo then
            local parts = {}
            for idx = 1, 3 do
                local okCur, curInfo = pcall(C_CurrencyInfo.GetBackpackCurrencyInfo, idx)
                if okCur and type(curInfo) == "table" and curInfo.name and curInfo.quantity then
                    local iconTag = curInfo.iconFileID and ("|T" .. curInfo.iconFileID .. ":12:12:0:0|t ") or ""
                    parts[#parts + 1] = iconTag .. tostring(curInfo.quantity)
                end
            end
            win.currencyText:SetText(table.concat(parts, "   "))
        end
        if win.sellJunkBtn then
            local hasJunk = false
            for i = 1, #items do
                if items[i].info.quality == 0 and not items[i].info.hasNoValue then
                    hasJunk = true
                    break
                end
            end
            win.sellJunkBtn:SetShown(isMerchantOpen and hasJunk)
        end
    end
end

local function UpdateBackpackButtonHighlights()
    local shown = bagsWindow and bagsWindow:IsShown() or false
    local buttons = { _G.MainMenuBarBackpackButton }
    for i = 0, 3 do
        local b = _G["CharacterBag" .. i .. "Slot"]
        if b then
            buttons[#buttons + 1] = b
        end
    end
    if _G.CharacterReagentBag0Slot then
        buttons[#buttons + 1] = _G.CharacterReagentBag0Slot
    end
    for i = 1, #buttons do
        local b = buttons[i]
        if b then
            if b.SlotHighlightTexture then
                b.SlotHighlightTexture:SetShown(shown)
            elseif b.SetChecked then
                pcall(b.SetChecked, b, shown)
            end
        end
    end
end

local function UpdateBagBar(win)
    if not win or not win.bagBar then
        return
    end
    local cfg = GetConfig()
    local show = cfg and cfg.showBagBar == true
    win.bagBar:SetShown(show)
    if not show then
        return
    end

    local bagIDs = GetBagIndexes()
    for i = 1, #bagBarButtons do
        bagBarButtons[i]:Hide()
    end

    for i = 1, #bagIDs do
        local bagID = bagIDs[i]
        local btn = bagBarButtons[i]
        if not btn then
            btn = CreateFrame("Button", nil, win.bagBar, "BackdropTemplate")
            btn:SetSize(30, 30)
            btn:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
            })
            btn:SetBackdropColor(0.10, 0.12, 0.16, 0.90)
            btn:SetBackdropBorderColor(0.35, 0.40, 0.50, 0.85)
            btn.icon = btn:CreateTexture(nil, "ARTWORK")
            btn.icon:SetPoint("TOPLEFT", 2, -2)
            btn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
            bagBarButtons[i] = btn
        end
        btn:ClearAllPoints()
        btn:SetPoint("LEFT", win.bagBar, "LEFT", (i - 1) * 34, 0)

        if bagID == 0 then
            btn.icon:SetTexture("Interface\\Buttons\\Button-Backpack-Up")
        else
            local invID = C_Container
                and C_Container.ContainerIDToInventoryID
                and C_Container.ContainerIDToInventoryID(bagID)
            local tex = invID and _G.GetInventoryItemTexture and _G.GetInventoryItemTexture("player", invID)
            btn.icon:SetTexture(tex or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag")
        end

        btn:SetScript("OnEnter", function(self)
            hoveredBagFilter = bagID
            LayoutContainerWindow(bagsWindow, bagsContent, GetBagIndexes(), false)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                local bagName = C_Container and C_Container.GetBagName and C_Container.GetBagName(bagID)
                GameTooltip:SetText(bagName or (ns.L.BAGS_BTN_BAGS .. " " .. tostring(bagID)), 1, 0.82, 0)
                GameTooltip:Show()
            end
        end)
        btn:SetScript("OnLeave", function()
            hoveredBagFilter = nil
            LayoutContainerWindow(bagsWindow, bagsContent, GetBagIndexes(), false)
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
        btn:Show()
    end
end

local function SellAllJunk()
    local bagIDs = GetBagIndexes()
    local soldCount = 0
    local totalValue = 0
    for b = 1, #bagIDs do
        local bagID = bagIDs[b]
        local numSlots = (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bagID))
            or 0
        for slotID = 1, numSlots do
            local info = C_Container
                and C_Container.GetContainerItemInfo
                and C_Container.GetContainerItemInfo(bagID, slotID)
            if info and info.quality == 0 and not info.hasNoValue then
                if info.hyperlink and C_Item and C_Item.GetItemInfo then
                    local _, _, _, _, _, _, _, _, _, _, sellPrice = C_Item.GetItemInfo(info.hyperlink)
                    if sellPrice then
                        totalValue = totalValue + (sellPrice * (info.stackCount or 1))
                    end
                end
                if C_Container.UseContainerItem then
                    pcall(C_Container.UseContainerItem, bagID, slotID)
                    soldCount = soldCount + 1
                end
            end
        end
    end
    if soldCount > 0 then
        local moneyStr = GetCoinTextureString and GetCoinTextureString(totalValue) or tostring(totalValue)
        ns:Print(string.format(ns.L.BAGS_SOLD_JUNK, soldCount, moneyStr))
    end
end

local function BuildContainerWindow(frameName, isBank)
    local f = CreateFrame("Frame", frameName, UIParent, "BackdropTemplate")
    f:SetSize(430, 420)
    if isBank then
        f:SetPoint("CENTER", -240, 20)
    else
        f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -40, 90)
    end
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    f:SetBackdropColor(0.05, 0.06, 0.09, 0.94)
    f:SetBackdropBorderColor(0.35, 0.40, 0.52, 0.92)

    -- Header bar
    local header = CreateFrame("Frame", nil, f, "BackdropTemplate")
    header:SetHeight(28)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    header:SetBackdropColor(0.09, 0.11, 0.16, 0.95)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        f:StartMoving()
    end)
    header:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
    end)

    local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", 10, 0)
    f.titleText = title

    local slotsText = header:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    slotsText:SetPoint("LEFT", title, "RIGHT", 10, 0)
    f.slotsText = slotsText

    local function MakeTopBtn(labelText, width, anchorTo, tooltipKey, onClick)
        local b = CreateFrame("Button", nil, header, "BackdropTemplate")
        b:SetSize(width, 20)
        b:SetPoint("RIGHT", anchorTo, anchorTo == header and "RIGHT" or "LEFT", -4, 0)
        b:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        b:SetBackdropColor(0.14, 0.16, 0.22, 0.92)
        b:SetBackdropBorderColor(0.35, 0.40, 0.52, 0.85)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("CENTER")
        b.text:SetText(labelText)
        b:SetScript("OnClick", onClick)
        if tooltipKey then
            b:SetScript("OnEnter", function(self)
                if GameTooltip then
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    GameTooltip:SetText(ns.L[tooltipKey], 1, 0.82, 0)
                    GameTooltip:Show()
                end
            end)
            b:SetScript("OnLeave", function()
                if GameTooltip then
                    GameTooltip:Hide()
                end
            end)
        end
        return b
    end

    local btnClose = MakeTopBtn("X", 22, header, nil, function()
        f:Hide()
    end)
    local btnSettings = MakeTopBtn("*", 22, btnClose, "BAGS_BTN_SETTINGS_TT", function()
        ns:OpenMainWindow("bags")
    end)
    local btnView = MakeTopBtn("Cat", 42, btnSettings, "BAGS_BTN_VIEW_TT", function()
        local cfg = GetConfig()
        if cfg then
            cfg.viewMode = (cfg.viewMode == "category") and "single" or "category"
            BagsMod:RefreshAll()
        end
    end)
    local btnSort = MakeTopBtn("Sort", 44, btnView, "BAGS_BTN_SORT_TT", function()
        if not C_Container then
            return
        end
        if isBank then
            local enumBank = Enum and Enum.BankType
            if C_Container.SortBank and enumBank and enumBank.Character then
                pcall(C_Container.SortBank, enumBank.Character)
            elseif C_Container.SortBankBags then
                pcall(C_Container.SortBankBags)
            end
        elseif C_Container.SortBags then
            pcall(C_Container.SortBags)
        end
    end)
    f.btnView = btnView
    f.btnSort = btnSort

    if not isBank then
        local btnBags = MakeTopBtn("Bags", 44, btnSort, "BAGS_BTN_BAGBAR_TT", function()
            local cfg = GetConfig()
            if cfg then
                cfg.showBagBar = not cfg.showBagBar
                UpdateBagBar(f)
                LayoutContainerWindow(f, bagsContent, GetBagIndexes(), false)
            end
        end)
        f.btnBags = btnBags
    end

    -- Search bar
    local searchBox = CreateFrame("EditBox", nil, f, "BackdropTemplate")
    searchBox:SetHeight(22)
    searchBox:SetPoint("TOPLEFT", 12, -34)
    searchBox:SetPoint("TOPRIGHT", -12, -34)
    searchBox:SetAutoFocus(false)
    searchBox:SetFontObject("ChatFontSmall")
    searchBox:SetTextInsets(8, 22, 0, 0)
    searchBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    searchBox:SetBackdropColor(0.02, 0.03, 0.05, 0.92)
    searchBox:SetBackdropBorderColor(0.28, 0.32, 0.42, 0.85)

    local ph = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 8, 0)
    searchBox.placeholder = ph

    searchBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    searchBox:SetScript("OnTextChanged", function(self)
        ph:SetShown(self:GetText() == "")
        if isBank then
            LayoutContainerWindow(bankWindow, bankContent, GetBankIndexes(), true)
        else
            LayoutContainerWindow(bagsWindow, bagsContent, GetBagIndexes(), false)
        end
    end)
    f.searchBox = searchBox

    if not isBank then
        local bagBar = CreateFrame("Frame", nil, f)
        bagBar:SetHeight(32)
        bagBar:SetPoint("TOPLEFT", searchBox, "BOTTOMLEFT", 0, -6)
        bagBar:SetPoint("TOPRIGHT", searchBox, "BOTTOMRIGHT", 0, -6)
        bagBar:Hide()
        f.bagBar = bagBar
    end

    -- Scroll area
    local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -62)
    scroll:SetPoint("BOTTOMRIGHT", -28, 36)
    f.scroll = scroll

    local scrollChild = CreateFrame("Frame", nil, scroll)
    scrollChild:SetSize(380, 300)
    scroll:SetScrollChild(scrollChild)

    -- Footer
    if not isBank then
        local goldText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        goldText:SetPoint("BOTTOMRIGHT", -12, 10)
        f.goldText = goldText

        local currencyText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        currencyText:SetPoint("BOTTOMLEFT", 12, 10)
        f.currencyText = currencyText

        local sellJunkBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        sellJunkBtn:SetSize(96, 20)
        sellJunkBtn:SetPoint("BOTTOM", 0, 7)
        sellJunkBtn:SetScript("OnClick", SellAllJunk)
        sellJunkBtn:Hide()
        f.sellJunkBtn = sellJunkBtn
    end

    f:HookScript("OnShow", function()
        local L = ns.L
        f.titleText:SetText(isBank and L.BAGS_WIN_BANK or L.BAGS_WIN_BAGS)
        f.btnSort.text:SetText(L.BAGS_BTN_SORT)
        if f.btnBags then
            f.btnBags.text:SetText(L.BAGS_BTN_BAGS)
        end
        if f.sellJunkBtn then
            f.sellJunkBtn:SetText(L.BAGS_BTN_SELL_JUNK)
        end
        f.searchBox.placeholder:SetText(L.BAGS_SEARCH_PLACEHOLDER)
    end)

    if isBank then
        f:HookScript("OnHide", function()
            if isBankOpen then
                if C_Bank and C_Bank.CloseBankFrame then
                    pcall(C_Bank.CloseBankFrame)
                elseif CloseBankFrame then
                    pcall(CloseBankFrame)
                end
            end
        end)
    else
        f:HookScript("OnHide", function()
            UpdateBackpackButtonHighlights()
        end)
    end

    if UISpecialFrames then
        table.insert(UISpecialFrames, frameName)
    end

    f:Hide()
    return f, scrollChild
end

local function SaveAndReparent(frame, targetParent)
    if not frame then
        return
    end
    if originalParents[frame] == nil then
        originalParents[frame] = frame:GetParent()
    end
    if frame:GetParent() ~= targetParent then
        pcall(frame.SetParent, frame, targetParent)
    end
end

local function SyncBlizzardBagSuppression()
    local enable = IsBagsEnabled()
    for i = 1, 13 do
        local cf = _G["ContainerFrame" .. i]
        if cf then
            if enable then
                SaveAndReparent(cf, hiddenParent)
            elseif originalParents[cf] ~= nil then
                pcall(cf.SetParent, cf, originalParents[cf])
            end
        end
    end
    if _G.ContainerFrameCombinedBags then
        if enable then
            SaveAndReparent(_G.ContainerFrameCombinedBags, hiddenParent)
        elseif originalParents[_G.ContainerFrameCombinedBags] ~= nil then
            pcall(
                _G.ContainerFrameCombinedBags.SetParent,
                _G.ContainerFrameCombinedBags,
                originalParents[_G.ContainerFrameCombinedBags]
            )
        end
    end
    if _G.BankFrame then
        if enable then
            SaveAndReparent(_G.BankFrame, hiddenParent)
        elseif originalParents[_G.BankFrame] ~= nil then
            pcall(_G.BankFrame.SetParent, _G.BankFrame, originalParents[_G.BankFrame])
        end
    end
end

function BagsMod:ShowBags()
    if not IsBagsEnabled() or not bagsWindow then
        return
    end
    bagsWindow:Show()
    self:RefreshAll()
    UpdateBackpackButtonHighlights()
end

function BagsMod:HideBags()
    if bagsWindow then
        bagsWindow:Hide()
    end
    UpdateBackpackButtonHighlights()
end

function BagsMod:ToggleBags()
    if not IsBagsEnabled() then
        return
    end
    local now = GetTime and GetTime() or 0
    if now == lastToggleTime then
        return
    end
    lastToggleTime = now
    if bagsWindow and bagsWindow:IsShown() then
        self:HideBags()
    else
        self:ShowBags()
    end
end

function BagsMod:RefreshAll()
    local cfg = GetConfig()
    if bagsWindow and bagsWindow:IsShown() then
        local viewMode = (cfg and cfg.viewMode) or "category"
        bagsWindow.btnView.text:SetText(viewMode == "category" and ns.L.BAGS_VIEW_CATEGORY or ns.L.BAGS_VIEW_SINGLE)
        UpdateBagBar(bagsWindow)
        LayoutContainerWindow(bagsWindow, bagsContent, GetBagIndexes(), false)
    end
    if bankWindow and bankWindow:IsShown() then
        local viewMode = (cfg and cfg.viewMode) or "category"
        bankWindow.btnView.text:SetText(viewMode == "category" and ns.L.BAGS_VIEW_CATEGORY or ns.L.BAGS_VIEW_SINGLE)
        LayoutContainerWindow(bankWindow, bankContent, GetBankIndexes(), true)
    end
end

function BagsMod:ResetPositions()
    if bagsWindow then
        bagsWindow:ClearAllPoints()
        bagsWindow:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -40, 90)
    end
    if bankWindow then
        bankWindow:ClearAllPoints()
        bankWindow:SetPoint("CENTER", -240, 20)
    end
    ns:Print(ns.L.BAGS_RESET_POS_DONE)
end

function BagsMod:ApplySettings()
    SyncBlizzardBagSuppression()
    if not IsBagsEnabled() then
        if bagsWindow then
            bagsWindow:Hide()
        end
        if bankWindow then
            bankWindow:Hide()
        end
        return
    end
    self:RefreshAll()
end

local function InstallBagHooks()
    if hooksInstalled then
        return
    end
    hooksInstalled = true

    local function OnToggleCall()
        if IsBagsEnabled() then
            BagsMod:ToggleBags()
        end
    end
    local function OnOpenCall()
        if IsBagsEnabled() then
            BagsMod:ShowBags()
        end
    end
    local function OnCloseCall()
        if IsBagsEnabled() then
            BagsMod:HideBags()
        end
    end

    if type(ToggleAllBags) == "function" then
        hooksecurefunc("ToggleAllBags", OnToggleCall)
    end
    if type(ToggleBackpack) == "function" then
        hooksecurefunc("ToggleBackpack", OnToggleCall)
    end
    if type(ToggleBag) == "function" then
        hooksecurefunc("ToggleBag", OnToggleCall)
    end
    if type(OpenAllBags) == "function" then
        hooksecurefunc("OpenAllBags", OnOpenCall)
    end
    if type(CloseAllBags) == "function" then
        hooksecurefunc("CloseAllBags", OnCloseCall)
    end
    if type(OpenBackpack) == "function" then
        hooksecurefunc("OpenBackpack", OnOpenCall)
    end
    if type(CloseBackpack) == "function" then
        hooksecurefunc("CloseBackpack", OnCloseCall)
    end

    local bagBtns = { _G.MainMenuBarBackpackButton }
    for i = 0, 3 do
        local b = _G["CharacterBag" .. i .. "Slot"]
        if b then
            bagBtns[#bagBtns + 1] = b
        end
    end
    if _G.CharacterReagentBag0Slot then
        bagBtns[#bagBtns + 1] = _G.CharacterReagentBag0Slot
    end
    for i = 1, #bagBtns do
        local b = bagBtns[i]
        if b and b.HookScript then
            b:HookScript("OnClick", OnToggleCall)
        end
    end
end

function BagsMod:Init()
    if ns.Diagnostics and ns.Diagnostics.RegisterCheck then
        ns.Diagnostics:RegisterCheck("Bags", "C_Container.GetContainerItemInfo", function()
            if not (C_Container and C_Container.GetContainerItemInfo) then
                return "FAIL", "C_Container.GetContainerItemInfo missing"
            end
            return "OK"
        end)
        ns.Diagnostics:RegisterCheck("Bags", "ContainerFrameItemButtonTemplate", function()
            if not (C_XMLUtil and C_XMLUtil.GetTemplateInfo) then
                return "WARN", "C_XMLUtil.GetTemplateInfo unavailable"
            end
            local ok, info = pcall(C_XMLUtil.GetTemplateInfo, "ContainerFrameItemButtonTemplate")
            if not ok or not info then
                return "FAIL", "ContainerFrameItemButtonTemplate missing"
            end
            return "OK"
        end)
    end

    bagsWindow, bagsContent = BuildContainerWindow("GlorenUIBagsFrame", false)
    bankWindow, bankContent = BuildContainerWindow("GlorenUIBankFrame", true)

    ns:RegisterEvent("BAG_UPDATE_DELAYED", function()
        if IsBagsEnabled() then
            BagsMod:RefreshAll()
        end
    end)

    ns:RegisterEvent("BAG_UPDATE_COOLDOWN", function()
        if IsBagsEnabled() and bagsWindow and bagsWindow:IsShown() then
            BagsMod:RefreshAll()
        end
    end)

    ns:RegisterEvent("PLAYER_MONEY", function()
        if IsBagsEnabled() and bagsWindow and bagsWindow:IsShown() then
            BagsMod:RefreshAll()
        end
    end)

    ns:RegisterSafeEvent("CURRENCY_DISPLAY_UPDATE", function()
        if IsBagsEnabled() and bagsWindow and bagsWindow:IsShown() then
            BagsMod:RefreshAll()
        end
    end)

    ns:RegisterEvent("BANKFRAME_OPENED", function()
        isBankOpen = true
        if not IsBagsEnabled() then
            return
        end
        SyncBlizzardBagSuppression()
        if bankWindow then
            bankWindow:Show()
        end
        BagsMod:ShowBags()
    end)

    ns:RegisterEvent("BANKFRAME_CLOSED", function()
        isBankOpen = false
        if bankWindow then
            bankWindow:Hide()
        end
        if IsBagsEnabled() then
            BagsMod:HideBags()
        end
    end)

    ns:RegisterEvent("MERCHANT_SHOW", function()
        isMerchantOpen = true
        if IsBagsEnabled() then
            BagsMod:ShowBags()
        end
    end)

    ns:RegisterEvent("MERCHANT_CLOSED", function()
        isMerchantOpen = false
        if bagsWindow and bagsWindow.sellJunkBtn then
            bagsWindow.sellJunkBtn:Hide()
        end
    end)

    ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if pendingCombatRefresh then
            pendingCombatRefresh = false
            if IsBagsEnabled() then
                BagsMod:RefreshAll()
            end
        end
    end)
end

function BagsMod:OnPlayerLogin()
    InstallBagHooks()
    SyncBlizzardBagSuppression()

    -- Pre-allocate bag slot buttons cleanly out of combat
    if not (InCombatLockdown and InCombatLockdown()) and C_Container and C_Container.GetContainerNumSlots then
        local bagIDs = GetBagIndexes()
        for b = 1, #bagIDs do
            local bagID = bagIDs[b]
            local num = C_Container.GetContainerNumSlots(bagID) or 0
            for slotID = 1, num do
                GetSlotButton(bagsContent, bagID, slotID)
            end
        end
    end
end

local function BuildOptionsPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()

    local heading = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 16, -14)
    page.heading = heading

    local statusBadge = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusBadge:SetPoint("TOPRIGHT", -16, -18)
    page.statusBadge = statusBadge

    local divider = UI.CreateDivider(page, heading, -8)

    local desc = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -10)
    desc:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    desc:SetJustifyH("LEFT")
    desc:SetSpacing(2)
    page.desc = desc

    local cbEnable = UI.CreateCheckbox(page, function()
        local cfg = GetConfig()
        return not (cfg and cfg.enabled == false)
    end, function(val)
        local cfg = GetConfig()
        if cfg then
            cfg.enabled = val
            BagsMod:ApplySettings()
        end
    end)
    cbEnable:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", -4, -10)
    page.cbEnable = cbEnable

    local card = UI.CreateCard(page)
    card:SetPoint("TOPLEFT", cbEnable, "BOTTOMLEFT", 4, -10)
    card:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    card:SetHeight(270)

    local viewLabel = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    viewLabel:SetPoint("TOPLEFT", 12, -14)
    card.viewLabel = viewLabel

    local viewChoice = UI.CreateSegmentedChoice(
        card,
        {
            { value = "category", labelKey = "BAGS_VIEW_CATEGORY" },
            { value = "single", labelKey = "BAGS_VIEW_SINGLE" },
        },
        125,
        function()
            local cfg = GetConfig()
            return (cfg and cfg.viewMode) or "category"
        end,
        function(val)
            local cfg = GetConfig()
            if cfg then
                cfg.viewMode = val
                BagsMod:RefreshAll()
            end
        end
    )
    viewChoice:SetPoint("LEFT", viewLabel, "RIGHT", 12, 0)
    card.viewChoice = viewChoice

    local slColumns = UI.CreateSlider(card, 6, 16, 1, function(v)
        return string.format("%d", math.floor(v + 0.5))
    end, function()
        local cfg = GetConfig()
        return (cfg and cfg.columns) or 10
    end, function(val)
        local cfg = GetConfig()
        if cfg then
            cfg.columns = math.floor(val + 0.5)
            BagsMod:RefreshAll()
        end
    end)
    slColumns:SetPoint("TOPLEFT", viewLabel, "BOTTOMLEFT", 0, -16)
    card.slColumns = slColumns

    local slIconSize = UI.CreateSlider(card, 28, 48, 1, function(v)
        return string.format("%d px", math.floor(v + 0.5))
    end, function()
        local cfg = GetConfig()
        return (cfg and cfg.iconSize) or 37
    end, function(val)
        local cfg = GetConfig()
        if cfg then
            cfg.iconSize = math.floor(val + 0.5)
            BagsMod:RefreshAll()
        end
    end)
    slIconSize:SetPoint("LEFT", slColumns, "RIGHT", 36, 0)
    card.slIconSize = slIconSize

    local function MakeCheck(key)
        return UI.CreateCheckbox(card, function()
            local cfg = GetConfig()
            return cfg and cfg[key] ~= false
        end, function(val)
            local cfg = GetConfig()
            if cfg then
                cfg[key] = val
                BagsMod:RefreshAll()
            end
        end)
    end

    local cbIlvl = MakeCheck("showItemLevel")
    cbIlvl:SetPoint("TOPLEFT", slColumns, "BOTTOMLEFT", -4, -14)
    card.cbIlvl = cbIlvl

    local cbQuality = MakeCheck("showQualityBorder")
    cbQuality:SetPoint("LEFT", cbIlvl, "LEFT", 280, 0)
    card.cbQuality = cbQuality

    local cbJunk = MakeCheck("showJunkIcon")
    cbJunk:SetPoint("TOPLEFT", cbIlvl, "BOTTOMLEFT", 0, -4)
    card.cbJunk = cbJunk

    local cbEmpty = MakeCheck("showEmptySlots")
    cbEmpty:SetPoint("LEFT", cbJunk, "LEFT", 280, 0)
    card.cbEmpty = cbEmpty

    local btnResetPos = UI.CreateButton(card, 220, 22, function()
        BagsMod:ResetPositions()
    end)
    btnResetPos:SetPoint("TOPLEFT", cbJunk, "BOTTOMLEFT", 4, -18)
    card.btnResetPos = btnResetPos

    page.Refresh = function(self)
        local L = ns.L
        self.heading:SetText(L.MOD_BAGS_TITLE)
        self.desc:SetText(L.MOD_BAGS_DESC)

        local cfg = GetConfig()
        local enabled = not (cfg and cfg.enabled == false)
        local stateColor = enabled and "|cff44dd66" or "|cff888888"
        self.statusBadge:SetText(
            string.format("%s%s|r  |cff44dd66(%s)|r", stateColor, enabled and L.ENABLED or L.DISABLED, L.STATUS_ACTIVE)
        )

        self.cbEnable.labelText:SetText(L.MOD_ENABLE_LABEL)
        self.cbEnable:RefreshValue()

        card.viewLabel:SetText(L.BAGS_VIEW_MODE .. ":")
        card.viewChoice:RefreshValue()
        card.slColumns.titleText:SetText(L.BAGS_COLUMNS)
        card.slColumns:RefreshValue()
        card.slIconSize.titleText:SetText(L.BAGS_ICON_SIZE)
        card.slIconSize:RefreshValue()

        card.cbIlvl.labelText:SetText(L.BAGS_SHOW_ILVL)
        card.cbIlvl:RefreshValue()
        card.cbQuality.labelText:SetText(L.BAGS_SHOW_QUALITY)
        card.cbQuality:RefreshValue()
        card.cbJunk.labelText:SetText(L.BAGS_SHOW_JUNK)
        card.cbJunk:RefreshValue()
        card.cbEmpty.labelText:SetText(L.BAGS_SHOW_EMPTY)
        card.cbEmpty:RefreshValue()

        card.btnResetPos:SetText(L.BAGS_RESET_POS_BTN)
    end

    return page
end

ns:RegisterModule("bags", BagsMod)
ns:RegisterModuleOptions("bags", BuildOptionsPage)
