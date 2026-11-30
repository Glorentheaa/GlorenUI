local _, ns = ...

local UI = ns.UI

local MinimapMod = {}

local SQUARE_MASK = "Interface\\ChatFrame\\ChatFrameBackground"
local ROUND_MASK = "Textures\\MinimapMask"

local squareBorder
local applyingMask = false
local hasModifiedMask = false
local hooksInstalled = false
local pendingScale = nil
local wheelHooked = false

local function GetConfig()
    return ns.db and ns.db.modules and ns.db.modules.interface and ns.db.modules.interface.minimap
end

local function IsSquareActive()
    if not ns:IsModuleEnabled("interface") then
        return false
    end
    local cfg = GetConfig()
    return cfg and cfg.shape == "square" or false
end

local function ClampScale(val)
    val = tonumber(val) or 1.0
    if val < 0.85 then
        return 0.85
    end
    if val > 1.45 then
        return 1.45
    end
    return math.floor(val * 100 + 0.5) / 100
end

local function EnsureSquareBorder()
    if squareBorder or not Minimap then
        return squareBorder
    end
    local border = CreateFrame("Frame", "GlorenUIMinimapSquareBorder", Minimap, "BackdropTemplate")
    border:SetFrameStrata("BACKGROUND")
    border:SetFrameLevel(math.max(0, (Minimap:GetFrameLevel() or 1) - 1))
    border:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -2, 2)
    border:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 2, -2)
    border:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 2,
    })
    border:SetBackdropColor(0, 0, 0, 0)
    border:SetBackdropBorderColor(0.08, 0.09, 0.12, 0.95)
    border:Hide()
    squareBorder = border
    return border
end

local function ApplyShape()
    if not Minimap then
        return
    end
    local square = IsSquareActive()

    if square then
        _G["GetMinimapShape"] = function()
            return "SQUARE"
        end
        if _G.MinimapCompassTexture then
            _G.MinimapCompassTexture:Hide()
        end
        if _G.MinimapCompassTextureUnderlay then
            _G.MinimapCompassTextureUnderlay:Hide()
        end
        applyingMask = true
        if Minimap.SetMaskTexture then
            Minimap:SetMaskTexture(SQUARE_MASK)
            hasModifiedMask = true
        end
        applyingMask = false

        if Minimap.SetArchBlobRingScalar then
            Minimap:SetArchBlobRingScalar(0)
            Minimap:SetArchBlobRingAlpha(0)
        end
        if Minimap.SetQuestBlobRingScalar then
            Minimap:SetQuestBlobRingScalar(0)
            Minimap:SetQuestBlobRingAlpha(0)
        end

        local border = EnsureSquareBorder()
        if border then
            border:Show()
        end
    else
        if hasModifiedMask then
            _G["GetMinimapShape"] = function()
                return "ROUND"
            end
            applyingMask = true
            if Minimap.SetMaskTexture then
                Minimap:SetMaskTexture(ROUND_MASK)
            end
            applyingMask = false
            if _G.MinimapCompassTexture then
                _G.MinimapCompassTexture:Show()
            end
            if _G.MinimapCompassTextureUnderlay then
                _G.MinimapCompassTextureUnderlay:Show()
            end
            if Minimap.SetArchBlobRingScalar then
                Minimap:SetArchBlobRingScalar(1)
                Minimap:SetArchBlobRingAlpha(1)
            end
            if Minimap.SetQuestBlobRingScalar then
                Minimap:SetQuestBlobRingScalar(1)
                Minimap:SetQuestBlobRingAlpha(1)
            end
        end
        if squareBorder then
            squareBorder:Hide()
        end
    end
end

local function ApplyScale(fromUI)
    if not MinimapCluster then
        return
    end
    local cfg = GetConfig()
    local targetScale = ns:IsModuleEnabled("interface") and ClampScale(cfg and cfg.scale or 1.0) or 1.0

    local currentScale = MinimapCluster:GetScale() or 1.0
    if math.abs(currentScale - targetScale) < 0.005 then
        return
    end

    if InCombatLockdown and InCombatLockdown() then
        pendingScale = targetScale
        if fromUI then
            ns:Print(ns.L.IFACE_MINIMAP_COMBAT_DEFER)
        end
        return
    end

    pendingScale = nil
    pcall(MinimapCluster.SetScale, MinimapCluster, targetScale)
end

local function InstallHooks()
    if hooksInstalled or not Minimap then
        return
    end
    hooksInstalled = true

    if Minimap.SetMaskTexture then
        hooksecurefunc(Minimap, "SetMaskTexture", function()
            if not applyingMask and IsSquareActive() then
                ApplyShape()
            end
        end)
    end
    if _G.MinimapCompassTexture and _G.MinimapCompassTexture.Show then
        hooksecurefunc(_G.MinimapCompassTexture, "Show", function()
            if IsSquareActive() then
                ApplyShape()
            end
        end)
    end
    if _G.MinimapCompassTextureUnderlay and _G.MinimapCompassTextureUnderlay.Show then
        hooksecurefunc(_G.MinimapCompassTextureUnderlay, "Show", function()
            if IsSquareActive() then
                ApplyShape()
            end
        end)
    end

    if not wheelHooked and Minimap.EnableMouseWheel then
        wheelHooked = true
        Minimap:EnableMouseWheel(true)
        Minimap:HookScript("OnMouseWheel", function(self, delta)
            if not ns:IsModuleEnabled("interface") then
                return
            end
            local cur = self:GetZoom()
            local maxZoom = self:GetZoomLevels() and (self:GetZoomLevels() - 1) or 5
            if delta > 0 and cur < maxZoom then
                self:SetZoom(cur + 1)
            elseif delta < 0 and cur > 0 then
                self:SetZoom(cur - 1)
            end
        end)
    end
end

function MinimapMod:ApplySettings(fromUI)
    ApplyShape()
    ApplyScale(fromUI)
    ns:NotifyMinimapChanged()
end

function MinimapMod:Reset()
    local cfg = GetConfig()
    if cfg then
        cfg.shape = "round"
        cfg.scale = 1.0
    end
    self:ApplySettings(true)
end

function MinimapMod:Init()
    if ns.Diagnostics and ns.Diagnostics.RegisterCheck then
        ns.Diagnostics:RegisterCheck("Minimap", "MinimapCluster", function()
            if not MinimapCluster then
                return "FAIL", "MinimapCluster missing"
            end
            return "OK"
        end)
    end

    ns:RegisterEvent("PLAYER_ENTERING_WORLD", function()
        if IsSquareActive() then
            ApplyShape()
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function()
                    if IsSquareActive() then
                        ApplyShape()
                    end
                end)
            end
        end
    end)

    ns:RegisterEvent("CVAR_UPDATE", function(_, _, cvarName)
        if type(cvarName) == "string" and cvarName:lower() == "rotateminimap" and IsSquareActive() then
            ApplyShape()
        end
    end)

    ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if pendingScale then
            pendingScale = nil
            self:ApplySettings(false)
        end
    end)
end

function MinimapMod:OnPlayerLogin()
    InstallHooks()
    self:ApplySettings(false)
end

function MinimapMod:BuildSettingsCard(parent, anchorTo)
    local card = UI.CreateCard(parent)
    card:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, -10)
    card:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
    card:SetHeight(186)

    local title = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    card.title = title

    local desc = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    desc:SetPoint("RIGHT", card, "RIGHT", -12, 0)
    desc:SetJustifyH("LEFT")
    desc:SetSpacing(2)
    card.desc = desc

    local shapeLabel = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    shapeLabel:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -12)
    card.shapeLabel = shapeLabel

    local shapeChoice = UI.CreateSegmentedChoice(
        card,
        {
            { value = "round", labelKey = "IFACE_MINIMAP_ROUND" },
            { value = "square", labelKey = "IFACE_MINIMAP_SQUARE" },
        },
        150,
        function()
            local cfg = GetConfig()
            return (cfg and cfg.shape) or "round"
        end,
        function(val)
            local cfg = GetConfig()
            if cfg then
                cfg.shape = val
                MinimapMod:ApplySettings(true)
            end
        end
    )
    shapeChoice:SetPoint("LEFT", shapeLabel, "RIGHT", 14, 0)
    card.shapeChoice = shapeChoice

    local slScale = UI.CreateSlider(card, 0.85, 1.45, 0.05, function(v)
        return string.format("%d%%", math.floor(v * 100 + 0.5))
    end, function()
        local cfg = GetConfig()
        return ClampScale(cfg and cfg.scale or 1.0)
    end, function(val)
        local cfg = GetConfig()
        if cfg then
            cfg.scale = ClampScale(val)
            MinimapMod:ApplySettings(true)
        end
    end)
    slScale:SetPoint("TOPLEFT", shapeLabel, "BOTTOMLEFT", 0, -16)
    card.slScale = slScale

    local btnReset = UI.CreateButton(card, 150, 22, function()
        MinimapMod:Reset()
        if ns.RefreshMainWindow then
            ns:RefreshMainWindow()
        end
    end)
    btnReset:SetPoint("BOTTOMRIGHT", -12, 12)
    card.btnReset = btnReset

    card.Refresh = function(cardFrame)
        local L = ns.L
        cardFrame.title:SetText(L.IFACE_MINIMAP_TITLE)
        cardFrame.desc:SetText(L.IFACE_MINIMAP_DESC)
        cardFrame.shapeLabel:SetText(L.IFACE_MINIMAP_SHAPE .. ":")
        cardFrame.shapeChoice:RefreshValue()
        cardFrame.slScale.titleText:SetText(L.IFACE_MINIMAP_SCALE)
        cardFrame.slScale:RefreshValue()
        cardFrame.btnReset:SetText(L.IFACE_MINIMAP_RESET)
    end

    return card
end

ns:RegisterModule("minimap", MinimapMod)
