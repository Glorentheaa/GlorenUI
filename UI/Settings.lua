local _, ns = ...

local settingsCategory
local ownerSubcategory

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

local function CreateSettingsButton(parent, width, label, onClick, anchorTo, offsetX, offsetY)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, 24)
    btn:SetText(label)
    if offsetX then
        btn:SetPoint("LEFT", anchorTo, "RIGHT", offsetX, 0)
    else
        btn:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, offsetY or -12)
    end
    btn:SetScript("OnClick", onClick)
    return btn
end

local function RegisterOwnerSubcategory(parentCategory)
    if ownerSubcategory or not (Settings and Settings.RegisterCanvasLayoutSubcategory) then
        return
    end

    local panel = CreateFrame("Frame")
    panel.name = "Diagnostics (Owner)"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("GlorenUI — Owner Diagnostics & Telemetry")

    local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    subtitle:SetText(
        "Visible only in Owner/Developer mode. Regular CurseForge users do not see this tab or technical commands."
    )

    local cbDebug = CreateCheckbox(panel, "Verbose debug chat logging", "Print [DEBUG] messages in chat.", function()
        return ns.db and ns.db.debug
    end, function(val)
        if ns.db then
            ns.db.debug = val
        end
    end, subtitle, -18)

    local cbUpdateAlerts = CreateCheckbox(
        panel,
        "Alert on WoW client updates / interface mismatch",
        "Highlight in chat whenever WoW: Forever build or Interface version changes.",
        function()
            return ns.db and ns.db.diagnostics and ns.db.diagnostics.alertOnClientUpdate
        end,
        function(val)
            if ns.db and ns.db.diagnostics then
                ns.db.diagnostics.alertOnClientUpdate = val
            end
        end,
        cbDebug,
        -8
    )

    local cbIssueAlerts = CreateCheckbox(
        panel,
        "Alert on GlorenUI errors & taint blocks",
        "Show immediate chat alerts if GlorenUI throws a Lua error or triggers ADDON_ACTION_BLOCKED/FORBIDDEN.",
        function()
            return ns.db and ns.db.diagnostics and ns.db.diagnostics.alertOnIssues
        end,
        function(val)
            if ns.db and ns.db.diagnostics then
                ns.db.diagnostics.alertOnIssues = val
            end
        end,
        cbUpdateAlerts,
        -8
    )

    local cbMetrics = CreateCheckbox(
        panel,
        "Record Owner session metrics to SavedVariables log",
        "Collects boot timings, C_AddOnProfiler CPU, memory, FPS and handler timings "
            .. "(flushed on /reload or logout).",
        function()
            return ns.db and ns.db.diagnostics and ns.db.diagnostics.metricsEnabled
        end,
        function(val)
            if ns.db and ns.db.diagnostics then
                ns.db.diagnostics.metricsEnabled = val
                if val and ns.Metrics then
                    ns.Metrics:StartSession()
                elseif not val and ns.Metrics then
                    ns.Metrics:StopSession()
                end
            end
        end,
        cbIssueAlerts,
        -8
    )

    local btnOpen = CreateSettingsButton(panel, 190, "Open Diagnostics Window", function()
        ns:OpenDiagnosticsWindow("report")
    end, cbMetrics, nil, -18)

    local btnAudit = CreateSettingsButton(panel, 140, "Run API Audit", function()
        if ns.Diagnostics then
            local s = ns.Diagnostics:RunAudit()
            ns:OwnerPrint(string.format("Audit complete: %d/%d OK, %d WARN, %d FAIL", s.ok, s.total, s.warn, s.fail))
        end
    end, btnOpen, 10)

    CreateSettingsButton(panel, 150, "Take Metric Snapshot", function()
        if ns.Metrics then
            local snap = ns.Metrics:TakeSnapshot("settings")
            if snap then
                ns:OwnerPrint(
                    string.format(
                        "Snapshot saved: Mem=%s KB, FPS=%s",
                        tostring(snap.memKB or "n/a"),
                        tostring(snap.fps or "n/a")
                    )
                )
            end
        end
    end, btnAudit, 10)

    CreateSettingsButton(panel, 210, "Switch to User Preview Mode", function()
        ns:SetOwnerMode(false)
    end, btnOpen, nil, -14)

    ownerSubcategory = Settings.RegisterCanvasLayoutSubcategory(parentCategory, panel, panel.name)
end

function ns:InitSettings()
    if settingsCategory or not (Settings and Settings.RegisterCanvasLayoutCategory) then
        return
    end

    local panel = CreateFrame("Frame")
    panel.name = "GlorenUI"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("GlorenUI |cff888888(v" .. self.version .. ")|r")

    local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    subtitle:SetText(string.format("Modular UI Suite for World of Warcraft: Forever (v%s)", self.version))

    local cbEnabled = CreateCheckbox(panel, "Enable GlorenUI", "Toggle core GlorenUI functionality.", function()
        return self.db and self.db.enabled
    end, function(val)
        if self.db then
            self.db.enabled = val
            self:Print("GlorenUI " .. (val and "enabled." or "disabled."))
        end
    end, subtitle, -18)

    CreateCheckbox(panel, "Show login message", "Print addon version in chat on login.", function()
        return self.db and self.db.showWelcomeMessage
    end, function(val)
        if self.db then
            self.db.showWelcomeMessage = val
        end
    end, cbEnabled, -8)

    settingsCategory = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(settingsCategory)

    if self:IsOwner() then
        RegisterOwnerSubcategory(settingsCategory)
    end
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
