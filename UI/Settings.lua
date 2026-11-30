local _, ns = ...

local settingsCategory

---@param parent Frame
---@param label string
---@param tooltip string
---@param getter fun(): boolean
---@param setter fun(value: boolean)
---@param anchorTo Region
---@param offsetY number
---@return CheckButton
local function CreateCheckbox(parent, label, tooltip, getter, setter, anchorTo, offsetY)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, offsetY)

    local text = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("LEFT", cb, "RIGHT", 6, 0)
    text:SetText(label)
    cb.labelText = text

    cb:SetScript("OnShow", function(self)
        self:SetChecked(getter() and true or false)
    end)

    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        setter(checked)
    end)

    cb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(label, 1, 1, 1)
        GameTooltip:AddLine(tooltip, nil, nil, nil, true)
        GameTooltip:Show()
    end)

    cb:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return cb
end

function ns:InitSettings()
    if settingsCategory or not (Settings and Settings.RegisterCanvasLayoutCategory) then
        return
    end

    local panel = CreateFrame("Frame")
    panel.name = "GlorenUI"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("GlorenUI |cff888888(" .. self.version .. ")|r")

    local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    subtitle:SetText(
        string.format(
            "WoW: Forever Dev Skeleton  |  Client %s (Interface %d)",
            self.client.version,
            self.client.interface
        )
    )

    local cbEnabled = CreateCheckbox(panel, "Enable GlorenUI", "Toggle core GlorenUI functionality.", function()
        return self.db and self.db.enabled
    end, function(val)
        if self.db then
            self.db.enabled = val
            self:Print("GlorenUI " .. (val and "enabled." or "disabled."))
        end
    end, subtitle, -18)

    local cbWelcome = CreateCheckbox(
        panel,
        "Show login message",
        "Print addon version and status in chat on login.",
        function()
            return self.db and self.db.showWelcomeMessage
        end,
        function(val)
            if self.db then
                self.db.showWelcomeMessage = val
            end
        end,
        cbEnabled,
        -8
    )

    CreateCheckbox(panel, "Debug logging", "Print verbose diagnostic messages in chat.", function()
        return self.db and self.db.debug
    end, function(val)
        if self.db then
            self.db.debug = val
            self:Print("Debug mode " .. (val and "ON" or "OFF"))
        end
    end, cbWelcome, -8)

    settingsCategory = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(settingsCategory)
end

function ns:OpenSettings()
    if InCombatLockdown and InCombatLockdown() then
        self:Print("Cannot open settings while in combat.")
        return
    end
    if settingsCategory and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(settingsCategory:GetID())
    else
        self:Print("Settings panel is not available yet.")
    end
end

-- Addon Compartment button callback declared in GlorenUI.toc
function GlorenUI_OnAddonCompartmentClick()
    ns:OpenSettings()
end
