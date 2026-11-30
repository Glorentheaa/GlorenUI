local _, ns = ...

local diagFrame
local currentTab = "report"

local TABS = {
    { key = "report", label = "Summary" },
    { key = "checks", label = "API Checks" },
    { key = "errors", label = "Errors / Taint" },
    { key = "metrics", label = "Metrics" },
    { key = "log", label = "Log" },
}

local function CreateActionButton(parent, width, text, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, 22)
    btn:SetText(text)
    btn:SetScript("OnClick", onClick)
    return btn
end

local function RefreshDiagnosticsWindow()
    if not diagFrame or not diagFrame:IsShown() then
        return
    end
    local diag = ns.Diagnostics
    if not diag then
        return
    end

    local summary = diag.auditSummary
    local errCount = (ns.diagLog and ns.diagLog.errors) and #ns.diagLog.errors or 0
    local taintCount = (ns.diagLog and ns.diagLog.taints) and #ns.diagLog.taints or 0

    local clientBadge
    if diag.interfaceMismatch then
        clientBadge = "|cffff4444INTERFACE MISMATCH|r"
    elseif diag.updateDetected then
        clientBadge = "|cffffcc00WOW UPDATED|r"
    else
        clientBadge = "|cff00ff99SYNCED|r"
    end

    local auditColor = summary.fail > 0 and "|cffff4444" or (summary.warn > 0 and "|cffffcc00" or "|cff00ff99")
    local errColor = (errCount > 0 or taintCount > 0) and "|cffff4444" or "|cff00ff99"

    diagFrame.statusLine:SetText(
        string.format(
            "Client: %s.%s (if:%d) [%s]   |   Audit: %s%d/%d OK (%dW/%dF)|r   |   %sErrors: %d  Taints: %d|r",
            ns.client.version,
            ns.client.build,
            ns.client.interface,
            clientBadge,
            auditColor,
            summary.ok,
            summary.total,
            summary.warn,
            summary.fail,
            errColor,
            errCount,
            taintCount
        )
    )

    for i = 1, #diagFrame.tabButtons do
        local tb = diagFrame.tabButtons[i]
        if tb.tabKey == currentTab then
            tb:Disable()
        else
            tb:Enable()
        end
    end

    local text = diag:BuildReport(currentTab)
    diagFrame.editBox:SetText(text)
    diagFrame.editBox:SetCursorPosition(0)
end

local function CreateDiagnosticsWindow()
    local f = CreateFrame("Frame", "GlorenUIDiagnosticsFrame", UIParent, "BackdropTemplate")
    f:SetSize(740, 480)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)

    f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0.06, 0.07, 0.10, 0.96)
    f:SetBackdropBorderColor(0.25, 0.65, 0.85, 0.9)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("GlorenUI — Owner Diagnostics & Metrics |cff888888(v" .. ns.version .. ")|r")

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -4, -4)

    local statusLine = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusLine:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    statusLine:SetPoint("RIGHT", f, "RIGHT", -14, 0)
    statusLine:SetJustifyH("LEFT")
    f.statusLine = statusLine

    -- Tabs row
    f.tabButtons = {}
    local prevTab
    for i = 1, #TABS do
        local info = TABS[i]
        local tb = CreateActionButton(f, 108, info.label, function()
            currentTab = info.key
            RefreshDiagnosticsWindow()
        end)
        tb.tabKey = info.key
        if prevTab then
            tb:SetPoint("LEFT", prevTab, "RIGHT", 6, 0)
        else
            tb:SetPoint("TOPLEFT", statusLine, "BOTTOMLEFT", 0, -10)
        end
        prevTab = tb
        f.tabButtons[#f.tabButtons + 1] = tb
    end

    -- Scrollable copyable text area
    local boxBg = CreateFrame("Frame", nil, f, "BackdropTemplate")
    boxBg:SetPoint("TOPLEFT", f.tabButtons[1], "BOTTOMLEFT", 0, -8)
    boxBg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 44)
    boxBg:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    boxBg:SetBackdropColor(0.02, 0.03, 0.05, 0.95)
    boxBg:SetBackdropBorderColor(0.25, 0.30, 0.38, 0.85)

    local scroll = CreateFrame("ScrollFrame", "GlorenUIDiagScrollFrame", boxBg, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)

    local editBox = CreateFrame("EditBox", nil, scroll)
    editBox:SetMultiLine(true)
    editBox:SetAutoFocus(false)
    editBox:SetFontObject("ChatFontSmall")
    editBox:SetWidth(665)
    editBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        f:Hide()
    end)
    scroll:SetScrollChild(editBox)
    f.editBox = editBox

    -- Bottom action buttons
    local btnAudit = CreateActionButton(f, 110, "Run Audit", function()
        if ns.Diagnostics then
            ns.Diagnostics:RunAudit()
        end
        RefreshDiagnosticsWindow()
    end)
    btnAudit:SetPoint("BOTTOMLEFT", 14, 12)

    local btnSnap = CreateActionButton(f, 125, "Take Snapshot", function()
        if ns.Metrics then
            ns.Metrics:TakeSnapshot("manual")
        end
        RefreshDiagnosticsWindow()
    end)
    btnSnap:SetPoint("LEFT", btnAudit, "RIGHT", 8, 0)

    local btnSelect = CreateActionButton(f, 130, "Select All (Copy)", function()
        editBox:SetFocus()
        editBox:HighlightText()
        ns:OwnerPrint("Report highlighted — press Ctrl+C to copy.")
    end)
    btnSelect:SetPoint("LEFT", btnSnap, "RIGHT", 8, 0)

    local btnClear = CreateActionButton(f, 100, "Clear Log", function()
        if ns.Diagnostics then
            ns.Diagnostics:ClearLogs()
        end
        RefreshDiagnosticsWindow()
    end)
    btnClear:SetPoint("BOTTOMRIGHT", -14, 12)

    if UISpecialFrames then
        table.insert(UISpecialFrames, "GlorenUIDiagnosticsFrame")
    end

    f:Hide()
    return f
end

---Opens the Owner-only Diagnostics & Metrics window.
---@param tabKey? string "report"|"checks"|"errors"|"metrics"|"log"
function ns:OpenDiagnosticsWindow(tabKey)
    if not self:IsOwner() then
        return
    end
    if not diagFrame then
        diagFrame = CreateDiagnosticsWindow()
    end
    if tabKey then
        currentTab = tabKey
    end
    diagFrame:Show()
    RefreshDiagnosticsWindow()
end

function ns:RefreshDiagnosticsWindow()
    RefreshDiagnosticsWindow()
end
