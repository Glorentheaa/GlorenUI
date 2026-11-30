local _, ns = ...

local minimapButton
local ICON_TEXTURE = "Interface\\Icons\\INV_Misc_Gear_01"

local function PositionMinimapButton(btn, angleDeg)
    ns:PositionOnMinimapEdge(btn, angleDeg or 220, 8)
end

local function UpdateButtonFromCursor(btn)
    if not Minimap then
        return
    end
    local mx, my = Minimap:GetCenter()
    if not mx or not my then
        return
    end
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale() or 1
    cx = cx / scale
    cy = cy / scale

    local angleDeg = math.deg(math.atan2(cy - my, cx - mx))
    if ns.db and ns.db.minimap then
        ns.db.minimap.angle = angleDeg
    end
    PositionMinimapButton(btn, angleDeg)
end

function ns:InitMinimapButton()
    if minimapButton or not Minimap then
        return
    end

    local btn = CreateFrame("Button", "GlorenUIMinimapButton", Minimap)
    btn:SetSize(32, 32)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetMovable(true)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetPoint("CENTER")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER")
    icon:SetTexture(ICON_TEXTURE)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if icon.SetMask then
        icon:SetMask("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    end
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    btn:SetScript("OnDragStart", function(frame)
        frame.isDragging = true
        frame:SetScript("OnUpdate", UpdateButtonFromCursor)
    end)

    btn:SetScript("OnDragStop", function(frame)
        frame.isDragging = false
        frame:SetScript("OnUpdate", nil)
        UpdateButtonFromCursor(frame)
    end)

    btn:SetScript("OnClick", function(frame, mouseButton)
        if frame.isDragging then
            return
        end
        if mouseButton == "RightButton" and ns:IsOwner() then
            ns:OpenMainWindow("diagnostics")
        else
            ns:ToggleMainWindow()
        end
    end)

    btn:SetScript("OnEnter", function(frame)
        if not GameTooltip then
            return
        end
        local L = ns.L
        GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
        GameTooltip:SetText(L.MINIMAP_TT_TITLE .. " |cff888888v" .. ns.version .. "|r", 1, 0.82, 0)
        GameTooltip:AddLine(L.MINIMAP_TT_LEFT, 1, 1, 1)
        if ns:IsOwner() then
            GameTooltip:AddLine(L.MINIMAP_TT_RIGHT_OWNER, 0.4, 0.9, 1)
        end
        GameTooltip:AddLine(L.MINIMAP_TT_DRAG, 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    minimapButton = btn
    local angle = (self.db and self.db.minimap and self.db.minimap.angle) or 220
    PositionMinimapButton(btn, angle)
    self:UpdateMinimapButtonVisibility()

    ns:OnMinimapChanged(function()
        if minimapButton then
            local savedAngle = (ns.db and ns.db.minimap and ns.db.minimap.angle) or 220
            PositionMinimapButton(minimapButton, savedAngle)
        end
    end)
end

function ns:UpdateMinimapButtonVisibility()
    if not minimapButton then
        return
    end
    local show = not (self.db and self.db.minimap and self.db.minimap.show == false)
    if show then
        minimapButton:Show()
    else
        minimapButton:Hide()
    end
end
