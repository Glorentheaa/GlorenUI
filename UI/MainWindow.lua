local _, ns = ...

local mainFrame
local activeSection = "overview"
local activeDiagTab = "report"

local SECTIONS = {
    { key = "overview", labelKey = "NAV_OVERVIEW", kind = "overview" },
    {
        key = "interface",
        labelKey = "NAV_INTERFACE",
        kind = "module",
        titleKey = "MOD_INTERFACE_TITLE",
        descKey = "MOD_INTERFACE_DESC",
        itemsKey = "MOD_INTERFACE_ITEMS",
    },
    {
        key = "bars",
        labelKey = "NAV_BARS",
        kind = "module",
        titleKey = "MOD_BARS_TITLE",
        descKey = "MOD_BARS_DESC",
        itemsKey = "MOD_BARS_ITEMS",
    },
    {
        key = "moveDrop",
        labelKey = "NAV_MOVEDROP",
        kind = "module",
        titleKey = "MOD_MOVEDROP_TITLE",
        descKey = "MOD_MOVEDROP_DESC",
        itemsKey = "MOD_MOVEDROP_ITEMS",
    },
    {
        key = "buttonGroup",
        labelKey = "NAV_BUTTONGROUP",
        kind = "module",
        titleKey = "MOD_BUTTONGROUP_TITLE",
        descKey = "MOD_BUTTONGROUP_DESC",
        itemsKey = "MOD_BUTTONGROUP_ITEMS",
    },
    {
        key = "partyRaid",
        labelKey = "NAV_PARTYRAID",
        kind = "module",
        titleKey = "MOD_PARTYRAID_TITLE",
        descKey = "MOD_PARTYRAID_DESC",
        itemsKey = "MOD_PARTYRAID_ITEMS",
    },
    {
        key = "nameplates",
        labelKey = "NAV_NAMEPLATES",
        kind = "module",
        titleKey = "MOD_NAMEPLATES_TITLE",
        descKey = "MOD_NAMEPLATES_DESC",
        itemsKey = "MOD_NAMEPLATES_ITEMS",
    },
    {
        key = "bags",
        labelKey = "NAV_BAGS",
        kind = "module",
        titleKey = "MOD_BAGS_TITLE",
        descKey = "MOD_BAGS_DESC",
        itemsKey = "MOD_BAGS_ITEMS",
    },
    {
        key = "auction",
        labelKey = "NAV_AUCTION",
        kind = "module",
        titleKey = "MOD_AUCTION_TITLE",
        descKey = "MOD_AUCTION_DESC",
        itemsKey = "MOD_AUCTION_ITEMS",
    },
    {
        key = "diagnostics",
        labelKey = "NAV_DIAGNOSTICS",
        kind = "diagnostics",
        ownerOnly = true,
    },
}

local DIAG_TABS = {
    { key = "report", labelKey = "DIAG_TAB_SUMMARY" },
    { key = "checks", labelKey = "DIAG_TAB_CHECKS" },
    { key = "errors", labelKey = "DIAG_TAB_ERRORS" },
    { key = "metrics", labelKey = "DIAG_TAB_METRICS" },
    { key = "log", labelKey = "DIAG_TAB_LOG" },
}

local function CreateDivider(parent, anchorTo, offsetY)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, offsetY or -8)
    line:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
    line:SetColorTexture(0.75, 0.62, 0.30, 0.35)
    return line
end

local function CreateBlizzCard(parent)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    card:SetBackdropColor(0.08, 0.08, 0.10, 0.72)
    card:SetBackdropBorderColor(0.55, 0.46, 0.25, 0.65)
    return card
end

local function CreateCheckbox(parent, getter, setter, tooltipKey)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(26, 26)

    local label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb.labelText = label

    cb.RefreshValue = function(self)
        self:SetChecked(getter() and true or false)
    end

    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        setter(checked)
        if mainFrame and mainFrame:IsShown() then
            ns:RefreshMainWindow()
        end
    end)

    if tooltipKey then
        cb:SetScript("OnEnter", function(self)
            if not GameTooltip then
                return
            end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.labelText:GetText() or "", 1, 0.82, 0)
            GameTooltip:AddLine(ns.L[tooltipKey], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
    end

    return cb
end

local function CreateActionButton(parent, width, height, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, height or 22)
    btn:SetScript("OnClick", onClick)
    return btn
end

local function GetSectionDef(key)
    for i = 1, #SECTIONS do
        if SECTIONS[i].key == key then
            return SECTIONS[i]
        end
    end
    return SECTIONS[1]
end

local function IsModuleEnabled(moduleKey)
    local mods = ns.db and ns.db.modules
    if mods and mods[moduleKey] ~= nil then
        return mods[moduleKey].enabled ~= false
    end
    return true
end

local function SetModuleEnabled(moduleKey, enabled)
    if not ns.db then
        return
    end
    if type(ns.db.modules) ~= "table" then
        ns.db.modules = {}
    end
    if type(ns.db.modules[moduleKey]) ~= "table" then
        ns.db.modules[moduleKey] = {}
    end
    ns.db.modules[moduleKey].enabled = enabled and true or false
end

local function BuildOverviewPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()

    local heading = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 16, -14)
    page.heading = heading

    local divider = CreateDivider(page, heading, -8)

    -- Info card
    local infoCard = CreateBlizzCard(page)
    infoCard:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -10)
    infoCard:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    infoCard:SetHeight(106)

    local desc = infoCard:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", 12, -10)
    desc:SetPoint("TOPRIGHT", -12, -10)
    desc:SetJustifyH("LEFT")
    desc:SetSpacing(2)
    page.desc = desc

    local metaLine = infoCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    metaLine:SetPoint("BOTTOMLEFT", 12, 10)
    metaLine:SetPoint("BOTTOMRIGHT", -12, 10)
    metaLine:SetJustifyH("LEFT")
    page.metaLine = metaLine

    -- General settings header
    local genTitle = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    genTitle:SetPoint("TOPLEFT", infoCard, "BOTTOMLEFT", 0, -14)
    page.genTitle = genTitle

    -- Language selector row
    local langLabel = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    langLabel:SetPoint("TOPLEFT", genTitle, "BOTTOMLEFT", 2, -10)
    page.langLabel = langLabel

    page.langButtons = {}
    local prevLangBtn
    for i = 1, #ns.SUPPORTED_LOCALES do
        local loc = ns.SUPPORTED_LOCALES[i]
        local b = CreateActionButton(page, 105, 22, function()
            ns:SetLocale(loc.code)
        end)
        b:SetText(loc.label)
        b.localeCode = loc.code
        if prevLangBtn then
            b:SetPoint("LEFT", prevLangBtn, "RIGHT", 8, 0)
        else
            b:SetPoint("LEFT", langLabel, "RIGHT", 14, 0)
        end
        prevLangBtn = b
        page.langButtons[#page.langButtons + 1] = b
    end

    local cbEnabled = CreateCheckbox(page, function()
        return ns.db and ns.db.enabled
    end, function(val)
        if ns.db then
            ns.db.enabled = val
        end
    end, "OVERVIEW_ENABLE_ADDON_TT")
    cbEnabled:SetPoint("TOPLEFT", langLabel, "BOTTOMLEFT", -4, -12)
    page.cbEnabled = cbEnabled

    local cbMinimap = CreateCheckbox(page, function()
        return not (ns.db and ns.db.minimap and ns.db.minimap.show == false)
    end, function(val)
        if ns.db and ns.db.minimap then
            ns.db.minimap.show = val
            ns:UpdateMinimapButtonVisibility()
        end
    end, "OVERVIEW_MINIMAP_BTN_TT")
    cbMinimap:SetPoint("LEFT", cbEnabled, "LEFT", 260, 0)
    page.cbMinimap = cbMinimap

    local cbLogin = CreateCheckbox(page, function()
        return ns.db and ns.db.showWelcomeMessage
    end, function(val)
        if ns.db then
            ns.db.showWelcomeMessage = val
        end
    end, "OVERVIEW_LOGIN_MSG_TT")
    cbLogin:SetPoint("TOPLEFT", cbEnabled, "BOTTOMLEFT", 0, -4)
    page.cbLogin = cbLogin

    -- Modules Overview Grid
    local modTitle = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    modTitle:SetPoint("TOPLEFT", cbLogin, "BOTTOMLEFT", 4, -14)
    page.modTitle = modTitle

    local modCard = CreateBlizzCard(page)
    modCard:SetPoint("TOPLEFT", modTitle, "BOTTOMLEFT", -2, -6)
    modCard:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    modCard:SetHeight(126)

    page.moduleRows = {}
    local colIdx = 0
    local rowIdx = 0
    for i = 1, #SECTIONS do
        local sec = SECTIONS[i]
        if sec.kind == "module" then
            local rowBtn = CreateFrame("Button", nil, modCard)
            rowBtn:SetSize(270, 24)
            rowBtn:SetPoint("TOPLEFT", 12 + (colIdx * 290), -10 - (rowIdx * 28))

            local hl = rowBtn:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints()
            hl:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
            hl:SetBlendMode("ADD")
            hl:SetAlpha(0.35)

            local nameText = rowBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            nameText:SetPoint("LEFT", 4, 0)
            rowBtn.nameText = nameText

            local stateText = rowBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            stateText:SetPoint("RIGHT", -4, 0)
            rowBtn.stateText = stateText
            rowBtn.sectionKey = sec.key
            rowBtn.labelKey = sec.labelKey

            rowBtn:SetScript("OnClick", function()
                ns:OpenMainWindow(sec.key)
            end)

            page.moduleRows[#page.moduleRows + 1] = rowBtn

            colIdx = colIdx + 1
            if colIdx >= 2 then
                colIdx = 0
                rowIdx = rowIdx + 1
            end
        end
    end

    -- Footer hint + Reset button
    local hint = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", 16, 16)
    hint:SetPoint("RIGHT", page, "RIGHT", -165, 0)
    hint:SetJustifyH("LEFT")
    page.hint = hint

    local resetBtn = CreateActionButton(page, 145, 24, function()
        ns:ResetDatabase()
    end)
    resetBtn:SetPoint("BOTTOMRIGHT", -16, 12)
    page.resetBtn = resetBtn

    page.Refresh = function(self)
        local L = ns.L
        self.heading:SetText(L.OVERVIEW_HEADING)
        self.desc:SetText(L.OVERVIEW_DESC)

        local accessText = ns:IsOwner() and ("|cff00ff99" .. L.ACCESS_OWNER .. "|r") or L.ACCESS_USER
        self.metaLine:SetText(
            string.format(
                "%s: |cffffffffv%s|r   |   %s: |cffffffff%s (%s)|r   |   %s: |cffffffff%d|r   |   %s: %s",
                L.VERSION_LABEL,
                ns.version,
                L.CLIENT_LABEL,
                ns.client.version,
                ns.client.build,
                L.INTERFACE_LABEL,
                ns.client.interface,
                L.ACCESS_LABEL,
                accessText
            )
        )

        self.genTitle:SetText(L.OVERVIEW_GENERAL_SETTINGS)
        self.langLabel:SetText(L.OVERVIEW_LANGUAGE .. ":")

        local currentLocale = ns:GetLocale()
        for i = 1, #self.langButtons do
            local b = self.langButtons[i]
            if b.localeCode == currentLocale then
                b:Disable()
            else
                b:Enable()
            end
        end

        self.cbEnabled.labelText:SetText(L.OVERVIEW_ENABLE_ADDON)
        self.cbEnabled:RefreshValue()
        self.cbMinimap.labelText:SetText(L.OVERVIEW_MINIMAP_BTN)
        self.cbMinimap:RefreshValue()
        self.cbLogin.labelText:SetText(L.OVERVIEW_LOGIN_MSG)
        self.cbLogin:RefreshValue()

        self.modTitle:SetText(L.OVERVIEW_MODULES_TITLE)
        for i = 1, #self.moduleRows do
            local r = self.moduleRows[i]
            r.nameText:SetText(L[r.labelKey])
            if IsModuleEnabled(r.sectionKey) then
                r.stateText:SetText("|cff44dd66" .. L.ENABLED .. "|r")
            else
                r.stateText:SetText("|cff888888" .. L.DISABLED .. "|r")
            end
        end

        self.hint:SetText(L.OVERVIEW_COMMANDS_HINT)
        self.resetBtn:SetText(L.OVERVIEW_RESET_BTN)
    end

    return page
end

local function BuildModulePage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    page.currentModuleKey = "interface"

    local heading = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 16, -14)
    page.heading = heading

    local statusBadge = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusBadge:SetPoint("TOPRIGHT", -16, -18)
    page.statusBadge = statusBadge

    local divider = CreateDivider(page, heading, -8)

    local desc = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -12)
    desc:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    desc:SetJustifyH("LEFT")
    desc:SetSpacing(2)
    page.desc = desc

    local cbEnable = CreateCheckbox(page, function()
        return IsModuleEnabled(page.currentModuleKey)
    end, function(val)
        SetModuleEnabled(page.currentModuleKey, val)
    end)
    cbEnable:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", -4, -14)
    page.cbEnable = cbEnable

    local card = CreateBlizzCard(page)
    card:SetPoint("TOPLEFT", cbEnable, "BOTTOMLEFT", 4, -14)
    card:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    card:SetHeight(170)

    local plannedTitle = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    plannedTitle:SetPoint("TOPLEFT", 14, -12)
    page.plannedTitle = plannedTitle

    local itemsText = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    itemsText:SetPoint("TOPLEFT", plannedTitle, "BOTTOMLEFT", 0, -10)
    itemsText:SetPoint("RIGHT", card, "RIGHT", -14, 0)
    itemsText:SetJustifyH("LEFT")
    itemsText:SetSpacing(5)
    page.itemsText = itemsText

    local soonHint = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    soonHint:SetPoint("BOTTOMLEFT", 14, 12)
    soonHint:SetPoint("BOTTOMRIGHT", -14, 12)
    soonHint:SetJustifyH("LEFT")
    page.soonHint = soonHint

    page.Refresh = function(self, secDef)
        local L = ns.L
        self.currentModuleKey = secDef.key
        self.heading:SetText(L[secDef.titleKey])
        self.desc:SetText(L[secDef.descKey])

        local enabled = IsModuleEnabled(secDef.key)
        local stateColor = enabled and "|cff44dd66" or "|cff888888"
        self.statusBadge:SetText(
            string.format("%s%s|r  |cff999999(%s)|r", stateColor, enabled and L.ENABLED or L.DISABLED, L.STATUS_PLANNED)
        )

        self.cbEnable.labelText:SetText(L.MOD_ENABLE_LABEL)
        self.cbEnable:RefreshValue()
        self.plannedTitle:SetText(L.MOD_PLANNED_TITLE)
        self.itemsText:SetText(L[secDef.itemsKey])
        self.soonHint:SetText(L.MOD_HINT_SOON)
    end

    return page
end

local function BuildDiagnosticsPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()

    local heading = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 16, -14)
    page.heading = heading

    local divider = CreateDivider(page, heading, -8)

    local statusLine = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusLine:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -8)
    statusLine:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    statusLine:SetJustifyH("LEFT")
    page.statusLine = statusLine

    -- Compact 2x2 Owner options
    local cbDebug = CreateCheckbox(page, function()
        return ns.db and ns.db.debug
    end, function(val)
        if ns.db then
            ns.db.debug = val
        end
    end)
    cbDebug:SetPoint("TOPLEFT", statusLine, "BOTTOMLEFT", -4, -6)
    page.cbDebug = cbDebug

    local cbUpdates = CreateCheckbox(page, function()
        return ns.db and ns.db.diagnostics and ns.db.diagnostics.alertOnClientUpdate
    end, function(val)
        if ns.db and ns.db.diagnostics then
            ns.db.diagnostics.alertOnClientUpdate = val
        end
    end)
    cbUpdates:SetPoint("LEFT", cbDebug, "LEFT", 285, 0)
    page.cbUpdates = cbUpdates

    local cbIssues = CreateCheckbox(page, function()
        return ns.db and ns.db.diagnostics and ns.db.diagnostics.alertOnIssues
    end, function(val)
        if ns.db and ns.db.diagnostics then
            ns.db.diagnostics.alertOnIssues = val
        end
    end)
    cbIssues:SetPoint("TOPLEFT", cbDebug, "BOTTOMLEFT", 0, -2)
    page.cbIssues = cbIssues

    local cbMetrics = CreateCheckbox(page, function()
        return ns.db and ns.db.diagnostics and ns.db.diagnostics.metricsEnabled
    end, function(val)
        if ns.db and ns.db.diagnostics then
            ns.db.diagnostics.metricsEnabled = val
            if val and ns.Metrics then
                ns.Metrics:StartSession()
            elseif not val and ns.Metrics then
                ns.Metrics:StopSession()
            end
        end
    end)
    cbMetrics:SetPoint("LEFT", cbIssues, "LEFT", 285, 0)
    page.cbMetrics = cbMetrics

    -- Report sub-tabs
    page.tabButtons = {}
    local prevTab
    for i = 1, #DIAG_TABS do
        local tabInfo = DIAG_TABS[i]
        local tb = CreateActionButton(page, 110, 21, function()
            activeDiagTab = tabInfo.key
            ns:RefreshMainWindow()
        end)
        tb.tabKey = tabInfo.key
        tb.labelKey = tabInfo.labelKey
        if prevTab then
            tb:SetPoint("LEFT", prevTab, "RIGHT", 6, 0)
        else
            tb:SetPoint("TOPLEFT", cbIssues, "BOTTOMLEFT", 4, -8)
        end
        prevTab = tb
        page.tabButtons[#page.tabButtons + 1] = tb
    end

    -- Copyable scrollable report box
    local boxBg = CreateBlizzCard(page)
    boxBg:SetPoint("TOPLEFT", page.tabButtons[1], "BOTTOMLEFT", 0, -6)
    boxBg:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -16, 44)
    boxBg:SetBackdropColor(0.02, 0.03, 0.05, 0.92)

    local scroll = CreateFrame("ScrollFrame", "GlorenUIDiagScrollFrame", boxBg, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)

    local editBox = CreateFrame("EditBox", nil, scroll)
    editBox:SetMultiLine(true)
    editBox:SetAutoFocus(false)
    editBox:SetFontObject("ChatFontSmall")
    editBox:SetWidth(545)
    editBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    scroll:SetScrollChild(editBox)
    page.editBox = editBox

    -- Bottom action buttons
    local btnAudit = CreateActionButton(page, 114, 22, function()
        if ns.Diagnostics then
            ns.Diagnostics:RunAudit()
        end
        ns:RefreshMainWindow()
    end)
    btnAudit:SetPoint("BOTTOMLEFT", 16, 12)
    page.btnAudit = btnAudit

    local btnSnap = CreateActionButton(page, 108, 22, function()
        if ns.Metrics then
            ns.Metrics:TakeSnapshot("manual")
        end
        ns:RefreshMainWindow()
    end)
    btnSnap:SetPoint("LEFT", btnAudit, "RIGHT", 6, 0)
    page.btnSnap = btnSnap

    local btnSelect = CreateActionButton(page, 108, 22, function()
        editBox:SetFocus()
        editBox:HighlightText()
        ns:OwnerPrint(ns.L.DIAG_COPY_HINT)
    end)
    btnSelect:SetPoint("LEFT", btnSnap, "RIGHT", 6, 0)
    page.btnSelect = btnSelect

    local btnClear = CreateActionButton(page, 100, 22, function()
        if ns.Diagnostics then
            ns.Diagnostics:ClearLogs()
            ns:OwnerPrint(ns.L.DIAG_CLEARED)
        end
        ns:RefreshMainWindow()
    end)
    btnClear:SetPoint("LEFT", btnSelect, "RIGHT", 6, 0)
    page.btnClear = btnClear

    local btnPreview = CreateActionButton(page, 130, 22, function()
        ns:SetOwnerMode(false)
    end)
    btnPreview:SetPoint("BOTTOMRIGHT", -16, 12)
    page.btnPreview = btnPreview

    page.Refresh = function(self)
        local L = ns.L
        self.heading:SetText(L.DIAG_TITLE)

        local diag = ns.Diagnostics
        local summary = diag and diag.auditSummary or { ok = 0, total = 0, warn = 0, fail = 0 }
        local errCount = (ns.diagLog and ns.diagLog.errors) and #ns.diagLog.errors or 0
        local taintCount = (ns.diagLog and ns.diagLog.taints) and #ns.diagLog.taints or 0

        local clientBadge
        if diag and diag.interfaceMismatch then
            clientBadge = "|cffff4444" .. L.DIAG_STATUS_MISMATCH .. "|r"
        elseif diag and diag.updateDetected then
            clientBadge = "|cffffcc00" .. L.DIAG_STATUS_UPDATED .. "|r"
        else
            clientBadge = "|cff00ff99" .. L.DIAG_STATUS_SYNCED .. "|r"
        end

        local auditColor = summary.fail > 0 and "|cffff4444" or (summary.warn > 0 and "|cffffcc00" or "|cff00ff99")
        local errColor = (errCount > 0 or taintCount > 0) and "|cffff4444" or "|cff00ff99"

        self.statusLine:SetText(
            string.format(
                "%s.%s (if:%d) [%s]   |   Audit: %s%d/%d (%dW/%dF)|r   |   %sErr: %d  Taint: %d|r",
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

        self.cbDebug.labelText:SetText(L.DIAG_OPT_DEBUG)
        self.cbDebug:RefreshValue()
        self.cbUpdates.labelText:SetText(L.DIAG_OPT_UPDATES)
        self.cbUpdates:RefreshValue()
        self.cbIssues.labelText:SetText(L.DIAG_OPT_ISSUES)
        self.cbIssues:RefreshValue()
        self.cbMetrics.labelText:SetText(L.DIAG_OPT_METRICS)
        self.cbMetrics:RefreshValue()

        for i = 1, #self.tabButtons do
            local tb = self.tabButtons[i]
            tb:SetText(L[tb.labelKey])
            if tb.tabKey == activeDiagTab then
                tb:Disable()
            else
                tb:Enable()
            end
        end

        self.btnAudit:SetText(L.DIAG_BTN_AUDIT)
        self.btnSnap:SetText(L.DIAG_BTN_SNAPSHOT)
        self.btnSelect:SetText(L.DIAG_BTN_SELECT)
        self.btnClear:SetText(L.DIAG_BTN_CLEAR)
        self.btnPreview:SetText(L.DIAG_BTN_PREVIEW)

        if diag then
            self.editBox:SetText(diag:BuildReport(activeDiagTab))
            self.editBox:SetCursorPosition(0)
        end
    end

    return page
end

local function CreateNavButton(parent, sectionDef)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(184, 30)

    local selectedBg = btn:CreateTexture(nil, "BACKGROUND")
    selectedBg:SetAllPoints()
    selectedBg:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
    selectedBg:SetBlendMode("ADD")
    selectedBg:SetVertexColor(0.95, 0.78, 0.25, 0.45)
    selectedBg:Hide()
    btn.selectedBg = selectedBg

    local leftBar = btn:CreateTexture(nil, "ARTWORK")
    leftBar:SetSize(3, 22)
    leftBar:SetPoint("LEFT", 2, 0)
    leftBar:SetColorTexture(1, 0.82, 0, 0.95)
    leftBar:Hide()
    btn.leftBar = leftBar

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
    hl:SetBlendMode("ADD")
    hl:SetAlpha(0.28)

    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("LEFT", 12, 0)
    text:SetPoint("RIGHT", -8, 0)
    text:SetJustifyH("LEFT")
    btn.labelText = text

    btn.sectionDef = sectionDef
    btn:SetScript("OnClick", function()
        activeSection = sectionDef.key
        ns:RefreshMainWindow()
    end)

    return btn
end

local function CreateMainWindow()
    local f = CreateFrame("Frame", "GlorenUIMainFrame", UIParent, "ButtonFrameTemplate")
    f:SetSize(860, 560)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)

    if ButtonFrameTemplate_HidePortrait then
        ButtonFrameTemplate_HidePortrait(f)
    end
    if ButtonFrameTemplate_HideButtonBar then
        ButtonFrameTemplate_HideButtonBar(f)
    end
    if f.Inset then
        f.Inset:Hide()
    end

    if f.SetTitle then
        f:SetTitle("GlorenUI")
    elseif f.TitleText then
        f.TitleText:SetText("GlorenUI")
    end

    -- Left sidebar inset (Blizzard native inset frame)
    local navInset = CreateFrame("Frame", nil, f, "InsetFrameTemplate")
    navInset:SetPoint("TOPLEFT", 10, -28)
    navInset:SetPoint("BOTTOMLEFT", 10, 12)
    navInset:SetWidth(202)
    f.navInset = navInset

    -- Right content inset (Blizzard native inset frame)
    local contentInset = CreateFrame("Frame", nil, f, "InsetFrameTemplate")
    contentInset:SetPoint("TOPLEFT", navInset, "TOPRIGHT", 6, 0)
    contentInset:SetPoint("BOTTOMRIGHT", -10, 12)
    f.contentInset = contentInset

    -- Build navigation buttons
    f.navButtons = {}
    local ownerDivider = navInset:CreateTexture(nil, "ARTWORK")
    ownerDivider:SetHeight(1)
    ownerDivider:SetColorTexture(0.75, 0.62, 0.30, 0.40)
    f.ownerDivider = ownerDivider

    for i = 1, #SECTIONS do
        local btn = CreateNavButton(navInset, SECTIONS[i])
        f.navButtons[#f.navButtons + 1] = btn
    end

    -- Build content views
    f.overviewPage = BuildOverviewPage(contentInset)
    f.modulePage = BuildModulePage(contentInset)
    f.diagnosticsPage = BuildDiagnosticsPage(contentInset)

    if UISpecialFrames then
        table.insert(UISpecialFrames, "GlorenUIMainFrame")
    end

    f:Hide()
    return f
end

function ns:RefreshMainWindow()
    if not mainFrame then
        return
    end

    local isOwner = self:IsOwner()
    local L = self.L

    -- If owner privileges were disabled while viewing Diagnostics, fall back to Overview
    if activeSection == "diagnostics" and not isOwner then
        activeSection = "overview"
    end

    if mainFrame.SetTitle then
        mainFrame:SetTitle(L.ADDON_TITLE .. "  |cff999999v" .. self.version .. "|r")
    end

    -- Layout and update left navigation buttons
    local yOffset = -10
    mainFrame.ownerDivider:Hide()
    for i = 1, #mainFrame.navButtons do
        local btn = mainFrame.navButtons[i]
        local def = btn.sectionDef
        if def.ownerOnly and not isOwner then
            btn:Hide()
        else
            if def.ownerOnly then
                mainFrame.ownerDivider:ClearAllPoints()
                mainFrame.ownerDivider:SetPoint("TOPLEFT", mainFrame.navInset, "TOPLEFT", 12, yOffset - 4)
                mainFrame.ownerDivider:SetPoint("TOPRIGHT", mainFrame.navInset, "TOPRIGHT", -12, yOffset - 4)
                mainFrame.ownerDivider:Show()
                yOffset = yOffset - 12
            end
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", mainFrame.navInset, "TOPLEFT", 9, yOffset)
            btn:Show()
            btn.labelText:SetText(L[def.labelKey])

            local isSelected = (activeSection == def.key)
            if isSelected then
                btn.selectedBg:Show()
                btn.leftBar:Show()
                btn.labelText:SetFontObject("GameFontNormal")
            else
                btn.selectedBg:Hide()
                btn.leftBar:Hide()
                btn.labelText:SetFontObject(def.ownerOnly and "GameFontHighlightSmall" or "GameFontHighlight")
            end

            yOffset = yOffset - 32
        end
    end

    -- Show active right page
    local secDef = GetSectionDef(activeSection)
    mainFrame.overviewPage:Hide()
    mainFrame.modulePage:Hide()
    mainFrame.diagnosticsPage:Hide()

    if secDef.kind == "overview" then
        mainFrame.overviewPage:Show()
        mainFrame.overviewPage:Refresh()
    elseif secDef.kind == "diagnostics" and isOwner then
        mainFrame.diagnosticsPage:Show()
        mainFrame.diagnosticsPage:Refresh()
    else
        mainFrame.modulePage:Show()
        mainFrame.modulePage:Refresh(secDef)
    end
end

---Opens the main GlorenUI Blizzard-style Settings window (optionally selecting a section).
---@param sectionKey? string
function ns:OpenMainWindow(sectionKey)
    if InCombatLockdown and InCombatLockdown() then
        self:Print(self.L.CHAT_COMBAT_LOCKED)
        return
    end
    if not mainFrame then
        mainFrame = CreateMainWindow()
    end
    if sectionKey then
        if sectionKey == "diagnostics" and not self:IsOwner() then
            activeSection = "overview"
        else
            activeSection = sectionKey
        end
    end
    mainFrame:Show()
    self:RefreshMainWindow()
end

function ns:ToggleMainWindow()
    if mainFrame and mainFrame:IsShown() then
        mainFrame:Hide()
    else
        self:OpenMainWindow()
    end
end

---Opens the Owner Diagnostics & Log section inside the main window.
---@param tabKey? string "report"|"checks"|"errors"|"metrics"|"log"
function ns:OpenDiagnosticsWindow(tabKey)
    if not self:IsOwner() then
        return
    end
    if tabKey then
        activeDiagTab = tabKey
    end
    self:OpenMainWindow("diagnostics")
end

function ns:RefreshDiagnosticsWindow()
    self:RefreshMainWindow()
end

function ns:RefreshAllUI()
    self:UpdateMinimapButtonVisibility()
    self:RefreshMainWindow()
    if self.RefreshBlizzardSettings then
        self:RefreshBlizzardSettings()
    end
end

ns:OnLocaleChanged(function()
    ns:RefreshAllUI()
end)

ns.Access:OnChange(function()
    ns:RefreshAllUI()
end)
