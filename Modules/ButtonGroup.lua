local _, ns = ...

local UI = ns.UI

local ButtonGroup = {}

local toggleBtn
local drawerFrame
local drawerEmptyText
local drawerHintText
local slotHighlight
local snapPreview
local dragGhost
local dragWatcher
local globalMouseWatcher

local managedButtons = {}
local buttonByName = {}
local originalState = {}
local dockedNames = {}
local dockedLookup = {}

local activeShiftDrag = nil
local isMovingToggle = false

local IGNORE_EXACT = {
    GlorenUIButtonGroupToggle = true,
    GlorenUIMinimapButton = true,
    GlorenUIWhisperMinimapButton = true,
    MinimapBackdrop = true,
    MinimapZoomIn = true,
    MinimapZoomOut = true,
    MinimapToggleButton = true,
    GameTimeFrame = true,
    TimeManagerClockButton = true,
    MiniMapTracking = true,
    MiniMapTrackingButton = true,
    MiniMapMailFrame = true,
    MiniMapBattlefieldFrame = true,
    MiniMapLFGFrame = true,
    MiniMapWorldMapButton = true,
    GarrisonLandingPageMinimapButton = true,
    ExpansionLandingPageMinimapButton = true,
    AddonCompartmentFrame = true,
    QueueStatusButton = true,
    MiniMapInstanceDifficulty = true,
    GuildInstanceDifficulty = true,
    MiniMapChallengeMode = true,
    MiniMapRecordingButton = true,
}

local IGNORE_PREFIXES = {
    "QuestieFrame",
    "GatherMate",
    "HandyNotes",
    "HereBeDragons",
    "FarmHud",
    "TomTom",
    "Ping",
    "Poi",
    "MinimapZone",
}

local function GetConfig()
    return ns.db and ns.db.modules and ns.db.modules.buttonGroup
end

local function IsEnabled()
    return ns:IsModuleEnabled("buttonGroup")
end

local function SafeName(frame)
    if type(frame) ~= "table" or not frame.GetName then
        return nil
    end
    local ok, name = pcall(frame.GetName, frame)
    if ok and type(name) == "string" and name ~= "" then
        return name
    end
    return nil
end

local function IsIgnoredName(name)
    if not name or IGNORE_EXACT[name] then
        return true
    end
    for i = 1, #IGNORE_PREFIXES do
        if name:sub(1, #IGNORE_PREFIXES[i]) == IGNORE_PREFIXES[i] then
            return true
        end
    end
    return false
end

local function GetCursorInUIParent()
    local cx, cy = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale() or 1
    return cx / scale, cy / scale
end

local function ComputeMinimapAngleFromCursor()
    if not Minimap then
        return 155
    end
    local mx, my = Minimap:GetCenter()
    if not mx or not my then
        return 155
    end
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale() or 1
    return math.deg(math.atan2((cy / scale) - my, (cx / scale) - mx))
end

local function ExtractButtonIcon(btn)
    if btn.icon and btn.icon.GetTexture then
        return btn.icon:GetTexture()
    end
    if btn.Icon and btn.Icon.GetTexture then
        return btn.Icon:GetTexture()
    end
    if btn.GetRegions then
        local regions = { btn:GetRegions() }
        for i = 1, #regions do
            local reg = regions[i]
            if reg and reg.IsObjectType and reg:IsObjectType("Texture") and reg:GetDrawLayer() == "ARTWORK" then
                local tex = reg:GetTexture()
                if tex then
                    return tex
                end
            end
        end
    end
    return "Interface\\Icons\\INV_Misc_Gear_01"
end

local function SaveOriginalState(btn)
    if originalState[btn] then
        return
    end
    local points = {}
    local numPoints = btn.GetNumPoints and btn:GetNumPoints() or 0
    for i = 1, numPoints do
        local p, rel, rp, x, y = btn:GetPoint(i)
        points[#points + 1] = { p, rel, rp, x, y }
    end
    originalState[btn] = {
        parent = btn:GetParent(),
        points = points,
        strata = btn:GetFrameStrata(),
        level = btn:GetFrameLevel(),
        scale = btn:GetScale(),
        onDragStart = btn:GetScript("OnDragStart"),
        onDragStop = btn:GetScript("OnDragStop"),
        shown = btn:IsShown(),
    }
end

local function UpdateToggleBadge()
    if not toggleBtn then
        return
    end
    local count = #dockedNames
    toggleBtn.countText:SetText(count > 0 and tostring(count) or "")
end

local function AnchorDrawerToToggle()
    if not (drawerFrame and toggleBtn) then
        return
    end
    local tx, ty = toggleBtn:GetCenter()
    local screenW = GetScreenWidth and GetScreenWidth() or 1920
    local screenH = GetScreenHeight and GetScreenHeight() or 1080

    local vert = (ty and ty > (screenH * 0.5)) and "TOP" or "BOTTOM"
    local horiz = (tx and tx > (screenW * 0.5)) and "RIGHT" or "LEFT"
    local anchorPoint = vert .. horiz
    local relHoriz = (horiz == "RIGHT") and "LEFT" or "RIGHT"
    local relPoint = vert .. relHoriz
    local offsetX = (horiz == "RIGHT") and -6 or 6

    drawerFrame:ClearAllPoints()
    drawerFrame:SetPoint(anchorPoint, toggleBtn, relPoint, offsetX, 0)
end

local function EnsureOrderContains(name)
    local cfg = GetConfig()
    if not cfg then
        return
    end
    cfg.order = cfg.order or {}
    for i = 1, #cfg.order do
        if cfg.order[i] == name then
            return
        end
    end
    cfg.order[#cfg.order + 1] = name
end

local function GetSlotLayoutParams()
    local cfg = GetConfig()
    local cols = math.max(2, math.min(8, (cfg and cfg.columns) or 4))
    local btnSize = math.max(24, math.min(44, (cfg and cfg.buttonSize) or 32))
    local pad = 10
    local gap = 6
    local headerH = 8
    local footerH = 22
    return cols, btnSize, pad, gap, headerH, footerH
end

local function LayoutDrawer()
    if not drawerFrame then
        return
    end
    local cfg = GetConfig()
    local detachedMap = (cfg and cfg.detached) or {}
    local order = (cfg and cfg.order) or {}

    wipe(dockedNames)
    wipe(dockedLookup)

    -- Add ordered docked buttons first
    local seen = {}
    for i = 1, #order do
        local name = order[i]
        local btn = buttonByName[name]
        if btn and not detachedMap[name] and not seen[name] then
            seen[name] = true
            dockedNames[#dockedNames + 1] = name
            dockedLookup[btn] = true
        end
    end
    -- Append any newly discovered buttons not yet in order
    for i = 1, #managedButtons do
        local btn = managedButtons[i]
        local name = SafeName(btn)
        if name and not detachedMap[name] and not seen[name] then
            seen[name] = true
            EnsureOrderContains(name)
            dockedNames[#dockedNames + 1] = name
            dockedLookup[btn] = true
        end
    end

    -- Place detached buttons around Minimap edge
    for i = 1, #managedButtons do
        local btn = managedButtons[i]
        local name = SafeName(btn)
        if name and detachedMap[name] ~= nil then
            btn:SetParent(Minimap)
            btn:SetFrameStrata("MEDIUM")
            btn:SetFrameLevel(8)
            btn:SetScale(1)
            ns:PositionOnMinimapEdge(btn, tonumber(detachedMap[name]) or 200, 8)
            btn:Show()
        end
    end

    local cols, btnSize, pad, gap, headerH, footerH = GetSlotLayoutParams()
    local count = #dockedNames
    local displayCols = count > 0 and math.min(cols, math.max(1, count)) or cols
    if count == 0 then
        displayCols = math.max(3, cols)
    end
    local rows = count > 0 and math.ceil(count / cols) or 1

    local width = pad * 2 + displayCols * btnSize + math.max(0, displayCols - 1) * gap
    width = math.max(width, 190)
    local height = headerH + rows * btnSize + math.max(0, rows - 1) * gap + pad + footerH

    drawerFrame:SetSize(width, height)
    AnchorDrawerToToggle()

    if count == 0 then
        drawerEmptyText:Show()
    else
        drawerEmptyText:Hide()
    end

    for idx = 1, count do
        local name = dockedNames[idx]
        local btn = buttonByName[name]
        if btn then
            local col = (idx - 1) % cols
            local row = math.floor((idx - 1) / cols)
            local x = pad + col * (btnSize + gap)
            local y = -headerH - row * (btnSize + gap)

            btn:SetParent(drawerFrame)
            btn:SetFrameStrata("MEDIUM")
            btn:SetFrameLevel(12)
            local origW = btn:GetWidth() or btnSize
            local scale = origW > 0 and (btnSize / origW) or 1
            if scale < 0.7 or scale > 1.25 then
                scale = 1
            end
            btn:SetScale(scale)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", drawerFrame, "TOPLEFT", x / scale, y / scale)
            btn:Show()
        end
    end

    UpdateToggleBadge()
end

local function ComputeDrawerDropIndex(cursorX, cursorY)
    if not (drawerFrame and drawerFrame:IsShown()) then
        return nil
    end
    local left, bottom, width, height = drawerFrame:GetRect()
    if not left then
        return nil
    end
    local scale = drawerFrame:GetEffectiveScale() / (UIParent:GetEffectiveScale() or 1)
    left = left * scale
    bottom = bottom * scale
    local right = left + width * scale
    local top = bottom + height * scale

    local margin = 14
    if
        cursorX < (left - margin)
        or cursorX > (right + margin)
        or cursorY < (bottom - margin)
        or cursorY > (top + margin)
    then
        return nil
    end

    local cols, btnSize, pad, gap, headerH = GetSlotLayoutParams()
    local relX = cursorX - left - pad
    local relY = top - cursorY - headerH
    local step = btnSize + gap

    local col = math.max(0, math.min(cols - 1, math.floor((relX + step * 0.5) / step)))
    local row = math.max(0, math.floor(relY / step))
    local idx = row * cols + col + 1

    local maxIdx = #dockedNames
    if activeShiftDrag and not dockedLookup[activeShiftDrag.btn] then
        maxIdx = maxIdx + 1
    end
    idx = math.max(1, math.min(math.max(1, maxIdx), idx))
    return idx, col, row, pad, headerH, btnSize, gap
end

local function FinishShiftDrag()
    if not activeShiftDrag then
        return
    end
    local drag = activeShiftDrag
    activeShiftDrag = nil

    if dragWatcher then
        dragWatcher:SetScript("OnUpdate", nil)
    end
    if dragGhost then
        dragGhost:Hide()
    end
    if slotHighlight then
        slotHighlight:Hide()
    end
    if snapPreview then
        snapPreview:Hide()
    end
    if drawerFrame then
        drawerFrame:SetBackdropBorderColor(0.35, 0.40, 0.50, 0.85)
    end

    local btn = drag.btn
    local name = drag.name
    local cfg = GetConfig()
    if not (btn and name and cfg) then
        return
    end

    local cx, cy = GetCursorInUIParent()
    local dropIndex = ComputeDrawerDropIndex(cx, cy)

    if dropIndex then
        -- Dock / Reorder inside drawer
        cfg.detached = cfg.detached or {}
        cfg.detached[name] = nil
        cfg.order = cfg.order or {}

        for i = #cfg.order, 1, -1 do
            if cfg.order[i] == name then
                table.remove(cfg.order, i)
            end
        end

        -- Map visual docked index into cfg.order
        local cleanDocked = {}
        for i = 1, #dockedNames do
            if dockedNames[i] ~= name then
                cleanDocked[#cleanDocked + 1] = dockedNames[i]
            end
        end
        local insertPos = math.max(1, math.min(#cleanDocked + 1, dropIndex))
        table.insert(cleanDocked, insertPos, name)

        -- Rebuild cfg.order preserving detached entries at the end
        local newOrder = {}
        local used = {}
        for i = 1, #cleanDocked do
            newOrder[#newOrder + 1] = cleanDocked[i]
            used[cleanDocked[i]] = true
        end
        for i = 1, #cfg.order do
            if not used[cfg.order[i]] then
                newOrder[#newOrder + 1] = cfg.order[i]
            end
        end
        cfg.order = newOrder
    else
        -- Detach to Minimap edge at cursor angle
        local angleDeg = ComputeMinimapAngleFromCursor()
        cfg.detached = cfg.detached or {}
        cfg.detached[name] = angleDeg
        EnsureOrderContains(name)
    end

    LayoutDrawer()
end

local function StartShiftDrag(btn)
    if not IsEnabled() or activeShiftDrag then
        return
    end
    local name = SafeName(btn)
    if not name then
        return
    end

    activeShiftDrag = {
        btn = btn,
        name = name,
        wasDocked = dockedLookup[btn] == true,
    }

    if drawerFrame and not drawerFrame:IsShown() then
        drawerFrame:Show()
        LayoutDrawer()
    end
    if drawerFrame then
        drawerFrame:SetBackdropBorderColor(1.0, 0.82, 0.20, 0.95)
    end

    dragGhost.icon:SetTexture(ExtractButtonIcon(btn))
    dragGhost:Show()

    dragWatcher:SetScript("OnUpdate", function()
        if not activeShiftDrag then
            dragWatcher:SetScript("OnUpdate", nil)
            return
        end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
            FinishShiftDrag()
            return
        end

        local cx, cy = GetCursorInUIParent()
        dragGhost:ClearAllPoints()
        dragGhost:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)

        local dropIdx, col, row, pad, headerH, btnSize, gap = ComputeDrawerDropIndex(cx, cy)
        if dropIdx then
            snapPreview:Hide()
            slotHighlight:ClearAllPoints()
            slotHighlight:SetSize(btnSize + 4, btnSize + 4)
            slotHighlight:SetPoint(
                "TOPLEFT",
                drawerFrame,
                "TOPLEFT",
                pad + col * (btnSize + gap) - 2,
                -headerH - row * (btnSize + gap) + 2
            )
            slotHighlight:Show()
        else
            slotHighlight:Hide()
            local angle = ComputeMinimapAngleFromCursor()
            ns:PositionOnMinimapEdge(snapPreview, angle, 8)
            snapPreview:Show()
        end
    end)
end

local function AdoptButton(btn)
    if type(btn) ~= "table" or managedButtons[btn] or buttonByName[SafeName(btn) or ""] then
        return
    end
    local name = SafeName(btn)
    if not name or IsIgnoredName(name) then
        return
    end

    local w = btn.GetWidth and btn:GetWidth() or 0
    local h = btn.GetHeight and btn:GetHeight() or 0
    if w < 16 or w > 54 or h < 16 or h > 54 then
        return
    end

    SaveOriginalState(btn)
    managedButtons[btn] = true
    managedButtons[#managedButtons + 1] = btn
    buttonByName[name] = btn

    if btn.RegisterForDrag then
        pcall(btn.RegisterForDrag, btn, "LeftButton")
    end

    local orig = originalState[btn]
    if btn.SetScript then
        btn:SetScript("OnDragStart", function(self, ...)
            if IsEnabled() and IsShiftKeyDown() then
                StartShiftDrag(self)
                return
            end
            if not dockedLookup[self] and orig and orig.onDragStart then
                orig.onDragStart(self, ...)
            end
        end)
        btn:SetScript("OnDragStop", function(self, ...)
            if activeShiftDrag and activeShiftDrag.btn == self then
                FinishShiftDrag()
                return
            end
            if not dockedLookup[self] and orig and orig.onDragStop then
                orig.onDragStop(self, ...)
                -- Persist updated detached minimap angle if moved normally
                if IsEnabled() and not dockedLookup[self] then
                    local cfg = GetConfig()
                    if cfg and cfg.detached then
                        cfg.detached[name] = ComputeMinimapAngleFromCursor()
                    end
                end
            end
        end)
    end
end

function ButtonGroup:ScanButtons()
    if not IsEnabled() or not Minimap then
        return
    end

    -- 1. Scan LibDBIcon-1.0 buttons if present
    local ldbi = LibStub and LibStub("LibDBIcon-1.0", true)
    if ldbi and ldbi.GetButtonList and ldbi.GetMinimapButton then
        local okList, list = pcall(ldbi.GetButtonList, ldbi)
        if okList and type(list) == "table" then
            for i = 1, #list do
                local okBtn, btn = pcall(ldbi.GetMinimapButton, ldbi, list[i])
                if okBtn and type(btn) == "table" then
                    AdoptButton(btn)
                end
            end
        end
        if ldbi.RegisterCallback and not self.ldbiHooked then
            self.ldbiHooked = true
            pcall(ldbi.RegisterCallback, ldbi, "LibDBIcon_IconCreated", function(_, btn)
                if IsEnabled() and type(btn) == "table" then
                    AdoptButton(btn)
                    LayoutDrawer()
                end
            end)
        end
    end

    -- 2. Scan direct Button children of Minimap and MinimapBackdrop
    local parents = { Minimap, _G.MinimapBackdrop }
    for p = 1, #parents do
        local parentFrame = parents[p]
        if parentFrame and parentFrame.GetChildren then
            local children = { parentFrame:GetChildren() }
            for i = 1, #children do
                local child = children[i]
                if
                    type(child) == "table"
                    and child.IsObjectType
                    and child:IsObjectType("Button")
                    and not (child.IsForbidden and child:IsForbidden())
                then
                    AdoptButton(child)
                end
            end
        end
    end

    LayoutDrawer()
end

local function RestoreAllButtons()
    if drawerFrame then
        drawerFrame:Hide()
    end
    if toggleBtn then
        toggleBtn:Hide()
    end
    for i = 1, #managedButtons do
        local btn = managedButtons[i]
        local orig = originalState[btn]
        if orig then
            btn:SetParent(orig.parent or Minimap)
            btn:SetFrameStrata(orig.strata or "MEDIUM")
            btn:SetFrameLevel(orig.level or 8)
            btn:SetScale(orig.scale or 1)
            btn:ClearAllPoints()
            for p = 1, #orig.points do
                local pt = orig.points[p]
                if pt[1] then
                    btn:SetPoint(pt[1], pt[2], pt[3], pt[4], pt[5])
                end
            end
            if orig.shown then
                btn:Show()
            else
                btn:Hide()
            end
        end
    end
end

function ButtonGroup:DockAll()
    local cfg = GetConfig()
    if cfg then
        cfg.detached = {}
    end
    LayoutDrawer()
    ns:Print(ns.L.BTNGRP_DOCK_DONE)
end

function ButtonGroup:ApplySettings()
    if not toggleBtn then
        return
    end
    local cfg = GetConfig()
    if IsEnabled() then
        toggleBtn:Show()
        ns:PositionOnMinimapEdge(toggleBtn, (cfg and cfg.anchorAngle) or 155, 8)
        self:ScanButtons()
        if drawerFrame and drawerFrame:IsShown() and drawerHintText then
            drawerHintText:SetText(ns.L.BTNGRP_DRAWER_HINT)
            drawerEmptyText:SetText(ns.L.BTNGRP_DRAWER_EMPTY)
        end
    else
        RestoreAllButtons()
    end
end

local function CreateDrawerAndToggle()
    if toggleBtn or not Minimap then
        return
    end

    local btn = CreateFrame("Button", "GlorenUIButtonGroupToggle", Minimap, "BackdropTemplate")
    btn:SetSize(30, 30)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(9)
    btn:SetMovable(true)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    btn:SetBackdropColor(0.08, 0.09, 0.13, 0.90)
    btn:SetBackdropBorderColor(0.45, 0.50, 0.62, 0.90)

    -- Crisp 2x2 grid glyph inside the toggle button
    local coords = { { -4, 4 }, { 4, 4 }, { -4, -4 }, { 4, -4 } }
    for i = 1, #coords do
        local sq = btn:CreateTexture(nil, "ARTWORK")
        sq:SetSize(5, 5)
        sq:SetPoint("CENTER", coords[i][1], coords[i][2])
        sq:SetColorTexture(0.95, 0.78, 0.25, 0.95)
    end

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.14)

    local countText = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    countText:SetPoint("BOTTOMRIGHT", -1, 1)
    btn.countText = countText

    btn:SetScript("OnDragStart", function(self)
        isMovingToggle = true
        self:SetScript("OnUpdate", function()
            local angle = ComputeMinimapAngleFromCursor()
            local cfg = GetConfig()
            if cfg then
                cfg.anchorAngle = angle
            end
            ns:PositionOnMinimapEdge(self, angle, 8)
            if drawerFrame and drawerFrame:IsShown() then
                AnchorDrawerToToggle()
            end
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        isMovingToggle = false
        self:SetScript("OnUpdate", nil)
    end)

    btn:SetScript("OnClick", function()
        if isMovingToggle or not drawerFrame then
            return
        end
        if drawerFrame:IsShown() then
            drawerFrame:Hide()
        else
            ButtonGroup:ScanButtons()
            drawerFrame:Show()
            LayoutDrawer()
        end
    end)

    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        local L = ns.L
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(L.BTNGRP_TOGGLE_TT_TITLE, 1, 0.82, 0)
        GameTooltip:AddLine(string.format(L.BTNGRP_TOGGLE_TT_COUNT, #dockedNames), 0.4, 0.9, 1)
        GameTooltip:AddLine(L.BTNGRP_TOGGLE_TT_LEFT, 1, 1, 1)
        GameTooltip:AddLine(L.BTNGRP_TOGGLE_TT_DRAG, 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    toggleBtn = btn

    -- Collapsible dropdown drawer
    local drawer = CreateFrame("Frame", "GlorenUIButtonGroupDrawer", UIParent, "BackdropTemplate")
    drawer:SetFrameStrata("MEDIUM")
    drawer:SetFrameLevel(10)
    drawer:SetClampedToScreen(true)
    drawer:EnableMouse(true)
    drawer:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    drawer:SetBackdropColor(0.06, 0.07, 0.10, 0.92)
    drawer:SetBackdropBorderColor(0.35, 0.40, 0.50, 0.85)
    drawer:Hide()

    drawerEmptyText = drawer:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    drawerEmptyText:SetPoint("CENTER", 0, 8)
    drawerEmptyText:SetText(ns.L.BTNGRP_DRAWER_EMPTY)

    drawerHintText = drawer:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    drawerHintText:SetPoint("BOTTOMLEFT", 8, 5)
    drawerHintText:SetPoint("BOTTOMRIGHT", -8, 5)
    drawerHintText:SetJustifyH("CENTER")
    drawerHintText:SetText(ns.L.BTNGRP_DRAWER_HINT)

    slotHighlight = CreateFrame("Frame", nil, drawer, "BackdropTemplate")
    slotHighlight:SetFrameLevel(15)
    slotHighlight:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    slotHighlight:SetBackdropColor(1.0, 0.82, 0.20, 0.18)
    slotHighlight:SetBackdropBorderColor(1.0, 0.82, 0.20, 0.95)
    slotHighlight:Hide()

    snapPreview = CreateFrame("Frame", nil, Minimap, "BackdropTemplate")
    snapPreview:SetSize(32, 32)
    snapPreview:SetFrameStrata("TOOLTIP")
    snapPreview:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 2,
    })
    snapPreview:SetBackdropColor(0.20, 0.80, 1.0, 0.22)
    snapPreview:SetBackdropBorderColor(0.20, 0.80, 1.0, 0.95)
    snapPreview:Hide()

    dragGhost = CreateFrame("Frame", nil, UIParent)
    dragGhost:SetSize(28, 28)
    dragGhost:SetFrameStrata("TOOLTIP")
    dragGhost:Hide()
    dragGhost.icon = dragGhost:CreateTexture(nil, "OVERLAY")
    dragGhost.icon:SetAllPoints()
    dragGhost.icon:SetAlpha(0.85)

    dragWatcher = CreateFrame("Frame")

    globalMouseWatcher = CreateFrame("Frame")
    globalMouseWatcher:SetScript("OnEvent", function()
        if not drawer:IsShown() or activeShiftDrag then
            return
        end
        if drawer:IsMouseOver(8, -8, -8, 8) or (toggleBtn and toggleBtn:IsMouseOver(4, -4, -4, 4)) then
            return
        end
        drawer:Hide()
    end)

    drawer:HookScript("OnShow", function()
        drawerEmptyText:SetText(ns.L.BTNGRP_DRAWER_EMPTY)
        drawerHintText:SetText(ns.L.BTNGRP_DRAWER_HINT)
        globalMouseWatcher:RegisterEvent("GLOBAL_MOUSE_DOWN")
    end)

    drawer:HookScript("OnHide", function()
        globalMouseWatcher:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    end)

    if UISpecialFrames then
        table.insert(UISpecialFrames, "GlorenUIButtonGroupDrawer")
    end

    drawerFrame = drawer
end

function ButtonGroup:Init()
    if ns.Diagnostics and ns.Diagnostics.RegisterCheck then
        ns.Diagnostics:RegisterCheck("ButtonGroup", "Minimap", function()
            if not Minimap then
                return "FAIL", "Minimap frame missing"
            end
            return "OK"
        end)
    end

    CreateDrawerAndToggle()

    ns:OnMinimapChanged(function()
        if IsEnabled() then
            if toggleBtn then
                local cfg = GetConfig()
                ns:PositionOnMinimapEdge(toggleBtn, (cfg and cfg.anchorAngle) or 155, 8)
            end
            LayoutDrawer()
        end
    end)

    ns:RegisterEvent("ADDON_LOADED", function()
        if IsEnabled() and C_Timer and C_Timer.After then
            C_Timer.After(0.2, function()
                if IsEnabled() then
                    ButtonGroup:ScanButtons()
                end
            end)
        end
    end)
end

function ButtonGroup:OnPlayerLogin()
    self:ApplySettings()
    if C_Timer and C_Timer.After then
        C_Timer.After(1.5, function()
            if IsEnabled() then
                ButtonGroup:ScanButtons()
            end
        end)
        C_Timer.After(4.0, function()
            if IsEnabled() then
                ButtonGroup:ScanButtons()
            end
        end)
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
    desc:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -12)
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
            ButtonGroup:ApplySettings()
        end
    end)
    cbEnable:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", -4, -14)
    page.cbEnable = cbEnable

    local card = UI.CreateCard(page)
    card:SetPoint("TOPLEFT", cbEnable, "BOTTOMLEFT", 4, -12)
    card:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    card:SetHeight(165)

    local slColumns = UI.CreateSlider(card, 2, 8, 1, function(v)
        return string.format("%d", math.floor(v + 0.5))
    end, function()
        local cfg = GetConfig()
        return (cfg and cfg.columns) or 4
    end, function(val)
        local cfg = GetConfig()
        if cfg then
            cfg.columns = math.floor(val + 0.5)
            LayoutDrawer()
        end
    end)
    slColumns:SetPoint("TOPLEFT", 14, -16)
    page.slColumns = slColumns

    local btnRescan = UI.CreateButton(card, 185, 24, function()
        ButtonGroup:ScanButtons()
    end)
    btnRescan:SetPoint("TOPLEFT", slColumns, "BOTTOMLEFT", 0, -24)
    page.btnRescan = btnRescan

    local btnDockAll = UI.CreateButton(card, 185, 24, function()
        ButtonGroup:DockAll()
    end)
    btnDockAll:SetPoint("LEFT", btnRescan, "RIGHT", 12, 0)
    page.btnDockAll = btnDockAll

    page.Refresh = function(self)
        local L = ns.L
        self.heading:SetText(L.MOD_BUTTONGROUP_TITLE)
        self.desc:SetText(L.MOD_BUTTONGROUP_DESC)

        local cfg = GetConfig()
        local enabled = not (cfg and cfg.enabled == false)
        local stateColor = enabled and "|cff44dd66" or "|cff888888"
        self.statusBadge:SetText(
            string.format("%s%s|r  |cff44dd66(%s)|r", stateColor, enabled and L.ENABLED or L.DISABLED, L.STATUS_ACTIVE)
        )

        self.cbEnable.labelText:SetText(L.MOD_ENABLE_LABEL)
        self.cbEnable:RefreshValue()
        self.slColumns.titleText:SetText(L.BTNGRP_COLUMNS)
        self.slColumns:RefreshValue()
        self.btnRescan:SetText(L.BTNGRP_RESCAN_BTN)
        self.btnDockAll:SetText(L.BTNGRP_DOCK_ALL_BTN)
    end

    return page
end

ns:RegisterModule("buttonGroup", ButtonGroup)
ns:RegisterModuleOptions("buttonGroup", BuildOptionsPage)
