local _, ns = ...

local UI = ns.UI

local MoveDrop = {}

local hooked = {}
local handles = {}
local pending = {}
local walked = {}
local showHooked = {}
local hooksInstalled = false
local restoring = false

local SKIP_FRAMES = {
    BarberShopFrame = true,
    CharCustomizeFrame = true,
    CinematicFrame = true,
    CinematicFrameCloseDialog = true,
    MovieFrame = true,
    CharacterCreateFrame = true,
    WorldFrame = true,
    GlorenUIMainFrame = true,
    GlorenUIBagsFrame = true,
    GlorenUIBankFrame = true,
    GlorenUIWhisperFrame = true,
}

local KNOWN_FRAMES = {
    "PVEFrame",
    "LFGParentFrame",
    "LFDParentFrame",
    "GroupLootContainer",
    "ContainerFrameCombinedBags",
}
for i = 1, 13 do
    KNOWN_FRAMES[#KNOWN_FRAMES + 1] = "ContainerFrame" .. i
end

local ROLL_FRAMES = {
    "GroupLootFrame1",
    "GroupLootFrame2",
    "GroupLootFrame3",
    "GroupLootFrame4",
}

local INTERACTIVE_TYPES = {
    "Button",
    "EditBox",
    "Slider",
    "ScrollFrame",
    "Model",
    "ModelScene",
    "SimpleHTML",
    "ColorSelect",
    "StatusBar",
}

local OWN_SCRIPTS = {
    "OnClick",
    "OnDragStart",
    "OnReceiveDrag",
}

local function GetConfig()
    return ns.db and ns.db.modules and ns.db.modules.moveDrop
end

local function IsEnabled()
    return ns:IsModuleEnabled("moveDrop")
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

local function IsForbiddenFrame(frame)
    return frame.IsForbidden and frame:IsForbidden() or false
end

local function IsProtectedFrame(frame)
    if type(frame) ~= "table" or not frame.IsProtected then
        return false
    end
    local ok, prot = pcall(frame.IsProtected, frame)
    return ok and prot and true or false
end

local function IsBlocked(frame)
    return InCombatLockdown and InCombatLockdown() and IsProtectedFrame(frame)
end

local function TryCall(frame, method, ...)
    if type(frame) ~= "table" or type(frame[method]) ~= "function" then
        return false
    end
    local ok = pcall(frame[method], frame, ...)
    return ok
end

local function IsBagFrame(frame)
    local name = SafeName(frame)
    return name ~= nil and name:find("^ContainerFrame") ~= nil
end

local function IsUnsafeFrame(frame)
    if IsForbiddenFrame(frame) then
        return true
    end
    local name = SafeName(frame) or ""
    if SKIP_FRAMES[name] then
        return true
    end
    if name:find("^Gamepad") or name:find("ActionBar") then
        return true
    end
    local corners = {}
    local numPoints = frame.GetNumPoints and frame:GetNumPoints() or 0
    for i = 1, numPoints do
        local point, rel = frame:GetPoint(i)
        if rel == nil or rel == UIParent or rel == WorldFrame then
            corners[point or ""] = true
        end
    end
    if (corners.TOPLEFT and corners.BOTTOMRIGHT) or (corners.TOPRIGHT and corners.BOTTOMLEFT) then
        return true
    end
    if frame.GetSize and UIParent and UIParent.GetSize then
        local w, h = frame:GetSize()
        local screenW, screenH = UIParent:GetSize()
        local frameScale = (frame.GetEffectiveScale and frame:GetEffectiveScale() or 1)
            / (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1)
        if w and h and screenW and screenH and screenW > 0 and screenH > 0 then
            if (w * frameScale) >= (screenW * 0.95) and (h * frameScale) >= (screenH * 0.95) then
                return true
            end
        end
    end
    return false
end

local function SavePosition(frame)
    local cfg = GetConfig()
    if not (cfg and cfg.rememberPositions) then
        return
    end
    local name = SafeName(frame)
    if not name or not frame.GetPoint then
        return
    end
    local point, rel, relPoint, x, y = frame:GetPoint(1)
    if not point then
        return
    end
    local relName = (rel and SafeName(rel)) or "UIParent"
    cfg.positions = cfg.positions or {}
    cfg.positions[name] = { point, relName, relPoint or point, x or 0, y or 0 }
end

local function RestorePosition(frame)
    if not IsEnabled() or restoring then
        return
    end
    local cfg = GetConfig()
    if not (cfg and cfg.rememberPositions and type(cfg.positions) == "table") then
        return
    end
    local name = SafeName(frame)
    if not name then
        return
    end
    local pos = cfg.positions[name]
    if type(pos) ~= "table" then
        return
    end
    if IsBlocked(frame) then
        pending[frame] = true
        return
    end

    local rel = _G[pos[2]] or UIParent
    if frame.GetNumPoints and frame:GetNumPoints() == 1 then
        local curPoint, curRel, curRelPoint, curX, curY = frame:GetPoint(1)
        if
            curPoint == pos[1]
            and curRel == rel
            and (curRelPoint or curPoint) == (pos[3] or pos[1])
            and math.abs((curX or 0) - (tonumber(pos[4]) or 0)) < 0.01
            and math.abs((curY or 0) - (tonumber(pos[5]) or 0)) < 0.01
        then
            return
        end
    end

    restoring = true
    pcall(frame.ClearAllPoints, frame)
    TryCall(frame, "SetPoint", pos[1], rel, pos[3], pos[4], pos[5])
    restoring = false
end

local function StartDrag(frame)
    if not IsEnabled() then
        return
    end
    if IsShiftKeyDown() and IsControlKeyDown() then
        return
    end
    if IsBlocked(frame) then
        return
    end
    if GetCursorInfo and GetCursorInfo() ~= nil then
        return
    end
    local cfg = GetConfig()
    TryCall(frame, "SetMovable", true)
    TryCall(frame, "SetClampedToScreen", not (cfg and cfg.clampToScreen == false))
    pcall(frame.StartMoving, frame)
end

local function StopDrag(frame)
    pcall(frame.StopMovingOrSizing, frame)
    if IsEnabled() then
        SavePosition(frame)
    end
end

local function IsInteractiveWidget(widget)
    if not widget.IsObjectType then
        return true
    end
    for i = 1, #INTERACTIVE_TYPES do
        if widget:IsObjectType(INTERACTIVE_TYPES[i]) then
            return true
        end
    end
    if widget.Thumb or widget.Track or widget.GetThumb then
        return true
    end
    if widget.ScrollTarget or widget.GetScrollTarget then
        return true
    end
    for i = 1, #OWN_SCRIPTS do
        local ok, fn = pcall(widget.GetScript, widget, OWN_SCRIPTS[i])
        if ok and fn then
            return true
        end
    end
    return false
end

local function AddHandle(frame, handle)
    if
        type(handle) ~= "table"
        or not handle.HookScript
        or not handle.RegisterForDrag
        or handles[handle]
        or hooked[handle]
        or IsForbiddenFrame(handle)
        or IsBlocked(handle)
    then
        return
    end
    handles[handle] = frame
    if not (TryCall(handle, "EnableMouse", true) and TryCall(handle, "RegisterForDrag", "LeftButton")) then
        return
    end
    handle:HookScript("OnDragStart", function()
        StartDrag(frame)
    end)
    handle:HookScript("OnDragStop", function()
        StopDrag(frame)
    end)
end

local function WalkHandles(frame, node, depth)
    if depth > 4 or not node.GetChildren then
        return
    end
    local children = { node:GetChildren() }
    for i = 1, #children do
        local child = children[i]
        if type(child) == "table" and not hooked[child] and not IsForbiddenFrame(child) then
            local childName = SafeName(child)
            local isOwnPanel = childName and UIPanelWindows and UIPanelWindows[childName]
            if
                not isOwnPanel
                and not (handles[child] and handles[child] ~= frame)
                and not IsInteractiveWidget(child)
            then
                if not handles[child] and child.IsMouseEnabled and child:IsMouseEnabled() then
                    AddHandle(frame, child)
                end
                WalkHandles(frame, child, depth + 1)
            end
        end
    end
end

local function AutoHandles(frame)
    if IsBagFrame(frame) then
        return
    end
    local now = GetTime and GetTime() or 0
    if walked[frame] and (now - walked[frame]) < 1 then
        return
    end
    walked[frame] = now
    pcall(WalkHandles, frame, frame, 1)
end

local function MakeMovable(frame)
    if hooked[frame] or type(frame) ~= "table" or not frame.StartMoving then
        return
    end
    if IsUnsafeFrame(frame) then
        return
    end
    if IsBlocked(frame) then
        pending[frame] = true
        return
    end

    hooked[frame] = true
    local cfg = GetConfig()
    TryCall(frame, "SetMovable", true)
    TryCall(frame, "SetClampedToScreen", not (cfg and cfg.clampToScreen == false))
    TryCall(frame, "EnableMouse", true)
    TryCall(frame, "RegisterForDrag", "LeftButton")

    frame:HookScript("OnDragStart", function(self)
        StartDrag(self)
    end)
    frame:HookScript("OnDragStop", function(self)
        StopDrag(self)
    end)
    frame:HookScript("OnShow", function(self)
        AutoHandles(self)
    end)

    local name = SafeName(frame)
    local explicitHandles = {
        frame.TitleContainer,
        frame.TitleBar,
        frame.Header,
        frame.DragBar,
        name and _G[name .. "TitleBar"],
        name and _G[name .. "DragFrame"],
    }
    for i = 1, #explicitHandles do
        if explicitHandles[i] then
            AddHandle(frame, explicitHandles[i])
        end
    end

    AutoHandles(frame)
    if frame:IsShown() then
        RestorePosition(frame)
    end
end

local function RestoreAllShown()
    if not IsEnabled() then
        return
    end
    for frame in pairs(hooked) do
        if type(frame) == "table" and frame.IsShown and frame:IsShown() and SafeName(frame) then
            RestorePosition(frame)
        end
    end
end

local function ScanKnownFrames()
    if not IsEnabled() then
        return
    end
    for i = 1, #KNOWN_FRAMES do
        local f = _G[KNOWN_FRAMES[i]]
        if type(f) == "table" and f.StartMoving then
            pcall(MakeMovable, f)
            if hooked[f] and f.HookScript and not showHooked[f] then
                showHooked[f] = true
                f:HookScript("OnShow", RestorePosition)
            end
        end
    end

    local loot = _G.GroupLootContainer
    if loot and hooked[loot] then
        for i = 1, #ROLL_FRAMES do
            if _G[ROLL_FRAMES[i]] then
                AddHandle(loot, _G[ROLL_FRAMES[i]])
            end
        end
    end

    if type(UIPanelWindows) == "table" then
        for name in pairs(UIPanelWindows) do
            local panel = _G[name]
            if type(panel) == "table" and panel.StartMoving then
                pcall(MakeMovable, panel)
            end
        end
    end
end

local function InstallGlobalHooks()
    if hooksInstalled then
        return
    end
    hooksInstalled = true

    if type(ShowUIPanel) == "function" then
        hooksecurefunc("ShowUIPanel", function(frame)
            if not IsEnabled() then
                return
            end
            if type(frame) == "table" and frame.GetName then
                MakeMovable(frame)
                if hooked[frame] then
                    RestorePosition(frame)
                    AutoHandles(frame)
                end
            end
            RestoreAllShown()
        end)
    end

    if type(HideUIPanel) == "function" then
        hooksecurefunc("HideUIPanel", RestoreAllShown)
    end

    local layoutFuncs = {
        "UpdateUIPanelPositions",
        "UpdateContainerFrameAnchors",
        "UIParent_ManageFramePositions",
    }
    for i = 1, #layoutFuncs do
        local fnName = layoutFuncs[i]
        if type(_G[fnName]) == "function" then
            hooksecurefunc(fnName, RestoreAllShown)
        end
    end

    if type(GroupLootContainer_Update) == "function" then
        hooksecurefunc("GroupLootContainer_Update", function(self)
            if IsEnabled() and hooked[self] and self:IsShown() then
                RestorePosition(self)
            end
        end)
    end
end

function MoveDrop:ApplySettings()
    local cfg = GetConfig()
    local clamp = not (cfg and cfg.clampToScreen == false)
    for frame in pairs(hooked) do
        if type(frame) == "table" and not IsBlocked(frame) then
            TryCall(frame, "SetClampedToScreen", clamp)
        end
    end
    if IsEnabled() then
        ScanKnownFrames()
        RestoreAllShown()
    end
end

function MoveDrop:ResetPositions()
    local cfg = GetConfig()
    if cfg then
        cfg.positions = {}
    end
    ns:Print(ns.L.MOVEDROP_RESET_DONE)
end

function MoveDrop:Init()
    if ns.Diagnostics and ns.Diagnostics.RegisterCheck then
        ns.Diagnostics:RegisterCheck("MoveDrop", "ShowUIPanel", function()
            if type(ShowUIPanel) ~= "function" then
                return "FAIL", "ShowUIPanel missing"
            end
            return "OK"
        end)
    end

    InstallGlobalHooks()

    ns:RegisterEvent("ADDON_LOADED", function()
        if IsEnabled() then
            ScanKnownFrames()
        end
    end)

    ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        for frame in pairs(pending) do
            pending[frame] = nil
            if IsEnabled() then
                if not hooked[frame] then
                    MakeMovable(frame)
                end
                if hooked[frame] and frame.IsShown and frame:IsShown() then
                    RestorePosition(frame)
                end
            end
        end
    end)

    ns:RegisterSafeEvent("LOOT_OPENED", function()
        if not IsEnabled() then
            return
        end
        local loot = _G.LootFrame
        if not (loot and hooked[loot]) then
            return
        end
        if GetCVarBool and GetCVarBool("lootUnderMouse") then
            return
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                if loot:IsShown() then
                    RestorePosition(loot)
                end
            end)
        end
    end)
end

function MoveDrop:OnPlayerLogin()
    self:ApplySettings()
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
            MoveDrop:ApplySettings()
        end
    end)
    cbEnable:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", -4, -14)
    page.cbEnable = cbEnable

    local card = UI.CreateCard(page)
    card:SetPoint("TOPLEFT", cbEnable, "BOTTOMLEFT", 4, -12)
    card:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    card:SetHeight(165)

    local cbRemember = UI.CreateCheckbox(card, function()
        local cfg = GetConfig()
        return not (cfg and cfg.rememberPositions == false)
    end, function(val)
        local cfg = GetConfig()
        if cfg then
            cfg.rememberPositions = val
        end
    end)
    cbRemember:SetPoint("TOPLEFT", 12, -14)
    page.cbRemember = cbRemember

    local cbClamp = UI.CreateCheckbox(card, function()
        local cfg = GetConfig()
        return not (cfg and cfg.clampToScreen == false)
    end, function(val)
        local cfg = GetConfig()
        if cfg then
            cfg.clampToScreen = val
            MoveDrop:ApplySettings()
        end
    end)
    cbClamp:SetPoint("TOPLEFT", cbRemember, "BOTTOMLEFT", 0, -6)
    page.cbClamp = cbClamp

    local resetBtn = UI.CreateButton(card, 210, 24, function()
        MoveDrop:ResetPositions()
    end)
    resetBtn:SetPoint("TOPLEFT", cbClamp, "BOTTOMLEFT", 4, -18)
    page.resetBtn = resetBtn

    page.Refresh = function(self)
        local L = ns.L
        self.heading:SetText(L.MOD_MOVEDROP_TITLE)
        self.desc:SetText(L.MOD_MOVEDROP_DESC)

        local cfg = GetConfig()
        local enabled = not (cfg and cfg.enabled == false)
        local stateColor = enabled and "|cff44dd66" or "|cff888888"
        self.statusBadge:SetText(
            string.format("%s%s|r  |cff44dd66(%s)|r", stateColor, enabled and L.ENABLED or L.DISABLED, L.STATUS_ACTIVE)
        )

        self.cbEnable.labelText:SetText(L.MOD_ENABLE_LABEL)
        self.cbEnable:RefreshValue()
        self.cbRemember.labelText:SetText(L.MOVEDROP_REMEMBER)
        self.cbRemember:RefreshValue()
        self.cbClamp.labelText:SetText(L.MOVEDROP_CLAMP)
        self.cbClamp:RefreshValue()
        self.resetBtn:SetText(L.MOVEDROP_RESET_BTN)
    end

    return page
end

ns:RegisterModule("moveDrop", MoveDrop)
ns:RegisterModuleOptions("moveDrop", BuildOptionsPage)
