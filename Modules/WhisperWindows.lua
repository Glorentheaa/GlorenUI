local _, ns = ...

local UI = ns.UI

local WhisperMod = {}
ns.Whispers = WhisperMod

local whisperFrame
local minimapBtn
local popupMenu
local popupMenuWatcher
local filtersRegistered = false
local isDraggingMinimap = false

local conversations = {}
local convOrder = {}
local activeKey = nil

local WHISPER_EVENTS = {
    "CHAT_MSG_WHISPER",
    "CHAT_MSG_WHISPER_INFORM",
    "CHAT_MSG_BN_WHISPER",
    "CHAT_MSG_BN_WHISPER_INFORM",
}

local function GetConfig()
    return ns.db and ns.db.modules and ns.db.modules.interface and ns.db.modules.interface.whispers
end

local function IsWhisperEnabled()
    if not ns:IsModuleEnabled("interface") then
        return false
    end
    local cfg = GetConfig()
    return cfg and cfg.enabled ~= false or false
end

local function GetShortName(fullName)
    if type(fullName) ~= "string" then
        return ""
    end
    return fullName:match("^([^%-]+)") or fullName
end

local function GetClassColorHex(classFile)
    if classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile] then
        local c = RAID_CLASS_COLORS[classFile]
        return string.format("%02x%02x%02x", math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255))
    end
    return "ffffff"
end

local function TotalUnreadCount()
    local total = 0
    for i = 1, #convOrder do
        local c = conversations[convOrder[i]]
        if c and (c.unread or 0) > 0 then
            total = total + c.unread
        end
    end
    return total
end

local function UpdateMinimapBadge()
    if not minimapBtn then
        return
    end
    local unread = TotalUnreadCount()
    if unread > 0 then
        minimapBtn.badgeText:SetText(unread > 99 and "99+" or tostring(unread))
        minimapBtn.badgeText:Show()
        minimapBtn.pulseAnim:Play()
        minimapBtn:SetBackdropBorderColor(0.95, 0.35, 0.90, 1.0)
    else
        minimapBtn.badgeText:Hide()
        minimapBtn.pulseAnim:Stop()
        minimapBtn.glow:SetAlpha(0)
        minimapBtn:SetBackdropBorderColor(0.45, 0.50, 0.62, 0.90)
    end
end

local function PersistConversation(conv)
    local cfg = GetConfig()
    if not (cfg and cfg.saveHistory and ns.db) then
        return
    end
    ns.db.whisperHistory = ns.db.whisperHistory or {}
    local store = ns.db.whisperHistory
    local maxEntries = cfg.maxHistoryPerContact or 60

    local savedMsgs = {}
    local startIdx = math.max(1, #conv.messages - maxEntries + 1)
    for i = startIdx, #conv.messages do
        local m = conv.messages[i]
        savedMsgs[#savedMsgs + 1] = {
            ts = m.ts,
            text = m.text,
            outgoing = m.outgoing and true or false,
            isSystem = m.isSystem and true or false,
        }
    end

    store[conv.key] = {
        key = conv.key,
        name = conv.name,
        target = conv.target,
        isBNet = conv.isBNet and true or false,
        bnetID = conv.bnetID,
        classFile = conv.classFile,
        lastUpdated = conv.lastUpdated or 0,
        messages = savedMsgs,
    }

    -- Keep at most 25 contacts in SavedVariables
    local keys = {}
    for k, v in pairs(store) do
        keys[#keys + 1] = { key = k, ts = (type(v) == "table" and v.lastUpdated) or 0 }
    end
    if #keys > 25 then
        table.sort(keys, function(a, b)
            return a.ts > b.ts
        end)
        for i = 26, #keys do
            store[keys[i].key] = nil
        end
    end
end

local function LoadPersistedHistory()
    local cfg = GetConfig()
    if not (cfg and cfg.saveHistory and ns.db and type(ns.db.whisperHistory) == "table") then
        return
    end
    local loaded = {}
    for k, entry in pairs(ns.db.whisperHistory) do
        if type(entry) == "table" and type(entry.name) == "string" then
            local conv = {
                key = k,
                name = entry.name,
                target = entry.target or entry.name,
                isBNet = entry.isBNet and true or false,
                bnetID = entry.bnetID,
                classFile = entry.classFile,
                lastUpdated = entry.lastUpdated or 0,
                unread = 0,
                messages = entry.messages or {},
                sentHistory = {},
                statusNote = nil,
            }
            conversations[k] = conv
            loaded[#loaded + 1] = conv
        end
    end
    table.sort(loaded, function(a, b)
        return (a.lastUpdated or 0) > (b.lastUpdated or 0)
    end)
    wipe(convOrder)
    for i = 1, #loaded do
        convOrder[#convOrder + 1] = loaded[i].key
    end
    if convOrder[1] then
        activeKey = convOrder[1]
    end
end

local function EnsureConversation(key, displayName, target, isBNet, bnetID, classFile)
    local conv = conversations[key]
    if not conv then
        conv = {
            key = key,
            name = displayName,
            target = target or displayName,
            isBNet = isBNet and true or false,
            bnetID = bnetID,
            classFile = classFile,
            lastUpdated = GetTime and GetTime() or 0,
            unread = 0,
            messages = {},
            sentHistory = {},
            statusNote = nil,
        }
        conversations[key] = conv
        table.insert(convOrder, 1, key)
    else
        conv.name = displayName or conv.name
        conv.target = target or conv.target
        if bnetID then
            conv.bnetID = bnetID
        end
        if classFile then
            conv.classFile = classFile
        end
    end
    return conv
end

local function FormatDisplayLine(conv, msgEntry)
    local tsPart = "|cff7c8699[" .. (msgEntry.ts or "00:00") .. "]|r "
    if msgEntry.isSystem then
        return tsPart .. "|cffffcc00" .. msgEntry.text .. "|r"
    end
    local body = msgEntry.text
    if ns.Chat and ns.Chat.FormatURLs then
        body = ns.Chat:FormatURLs(body)
    end
    if msgEntry.outgoing then
        local outColor = conv.isBNet and "|cff33b5ff" or "|cffff66ee"
        return tsPart .. outColor .. "-> [" .. GetShortName(conv.name) .. "]:|r " .. body
    end
    local nameHex = conv.isBNet and "00ccff" or GetClassColorHex(conv.classFile)
    local textColor = conv.isBNet and "|cff99ddff" or "|cffe8a8ff"
    return tsPart .. "|cff" .. nameHex .. "[" .. GetShortName(conv.name) .. "]|r: " .. textColor .. body .. "|r"
end

local function RefreshTabsAndMessages()
    if not whisperFrame then
        return
    end

    local L = ns.L
    local count = #convOrder

    if count == 0 then
        activeKey = nil
        whisperFrame.titleText:SetText(L.WHISPER_WIN_TITLE)
        whisperFrame.statusText:SetText("")
        whisperFrame.emptyText:SetText(L.WHISPER_NO_CHATS)
        whisperFrame.emptyText:Show()
        whisperFrame.msgFrame:Clear()
        whisperFrame.replyBox:SetEnabled(false)
        whisperFrame.btnInvite:Disable()
        whisperFrame.btnWho:Disable()
        whisperFrame.btnCopy:Disable()
        whisperFrame.btnCloseTab:Disable()
        for i = 1, #whisperFrame.tabButtons do
            whisperFrame.tabButtons[i]:Hide()
        end
        UpdateMinimapBadge()
        return
    end

    if not activeKey or not conversations[activeKey] then
        activeKey = convOrder[1]
    end

    local activeConv = conversations[activeKey]
    if whisperFrame:IsShown() then
        activeConv.unread = 0
    end

    whisperFrame.emptyText:Hide()
    whisperFrame.replyBox:SetEnabled(true)
    whisperFrame.btnCopy:Enable()
    whisperFrame.btnCloseTab:Enable()
    if activeConv.isBNet then
        whisperFrame.btnInvite:Disable()
        whisperFrame.btnWho:Disable()
    else
        whisperFrame.btnInvite:Enable()
        whisperFrame.btnWho:Enable()
    end

    local nameHex = activeConv.isBNet and "00ccff" or GetClassColorHex(activeConv.classFile)
    local prefixTag = activeConv.isBNet and "|cff00ccff[BNet]|r " or ""
    whisperFrame.titleText:SetText(prefixTag .. "|cff" .. nameHex .. activeConv.name .. "|r")
    whisperFrame.statusText:SetText(activeConv.statusNote or "")

    -- Layout tabs
    local tabX = 4
    for i = 1, count do
        local key = convOrder[i]
        local conv = conversations[key]
        local tab = whisperFrame.tabButtons[i]
        if not tab then
            tab = CreateFrame("Button", nil, whisperFrame.tabScrollChild, "BackdropTemplate")
            tab:SetHeight(22)
            tab:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
            })
            tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            tab.label:SetPoint("CENTER", 0, 0)
            whisperFrame.tabButtons[i] = tab
        end

        local unreadSuffix = (conv.unread and conv.unread > 0) and (" |cffff44aa(" .. conv.unread .. ")|r") or ""
        local short = GetShortName(conv.name)
        tab.label:SetText(short .. unreadSuffix)
        local tabW = math.max(66, math.min(130, (tab.label:GetStringWidth() or 50) + 18))
        tab:SetWidth(tabW)
        tab:ClearAllPoints()
        tab:SetPoint("LEFT", whisperFrame.tabScrollChild, "LEFT", tabX, 0)
        tabX = tabX + tabW + 4

        if key == activeKey then
            tab:SetBackdropColor(0.20, 0.24, 0.34, 0.95)
            tab:SetBackdropBorderColor(0.95, 0.78, 0.25, 0.95)
        else
            tab:SetBackdropColor(0.09, 0.10, 0.14, 0.85)
            tab:SetBackdropBorderColor(0.32, 0.36, 0.45, 0.75)
        end

        tab:SetScript("OnClick", function()
            activeKey = key
            conversations[key].unread = 0
            RefreshTabsAndMessages()
        end)
        tab:Show()
    end
    for i = count + 1, #whisperFrame.tabButtons do
        whisperFrame.tabButtons[i]:Hide()
    end
    whisperFrame.tabScrollChild:SetWidth(math.max(whisperFrame.tabScroll:GetWidth() or 300, tabX))

    -- Render messages
    whisperFrame.msgFrame:Clear()
    for i = 1, #activeConv.messages do
        whisperFrame.msgFrame:AddMessage(FormatDisplayLine(activeConv, activeConv.messages[i]))
    end
    whisperFrame.msgFrame:ScrollToBottom()

    UpdateMinimapBadge()
end

local function CreateWhisperWindow()
    if whisperFrame then
        return whisperFrame
    end

    local cfg = GetConfig()
    local f = CreateFrame("Frame", "GlorenUIWhisperFrame", UIParent, "BackdropTemplate")
    f:SetSize((cfg and cfg.windowWidth) or 420, (cfg and cfg.windowHeight) or 290)
    f:SetPoint("CENTER", 0, -40)
    f:SetFrameStrata("MEDIUM")
    f:SetFrameLevel(20)
    f:SetMovable(true)
    f:SetResizable(true)
    if f.SetResizeBounds then
        f:SetResizeBounds(340, 220, 720, 560)
    end
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    f:SetBackdropColor(0.05, 0.06, 0.09, 0.93)
    f:SetBackdropBorderColor(0.35, 0.40, 0.52, 0.90)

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

    local titleText = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    titleText:SetPoint("LEFT", 10, 0)
    f.titleText = titleText

    local statusText = header:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    statusText:SetPoint("LEFT", titleText, "RIGHT", 8, 0)
    f.statusText = statusText

    local function MakeHeaderBtn(labelText, width, anchorTo, onClick)
        local b = CreateFrame("Button", nil, header, "BackdropTemplate")
        b:SetSize(width, 20)
        b:SetPoint("RIGHT", anchorTo, anchorTo == header and "RIGHT" or "LEFT", -4, 0)
        b:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        b:SetBackdropColor(0.14, 0.16, 0.22, 0.90)
        b:SetBackdropBorderColor(0.35, 0.40, 0.52, 0.85)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("CENTER")
        b.text:SetText(labelText)
        b:SetScript("OnClick", onClick)
        return b
    end

    local btnHide = MakeHeaderBtn("X", 22, header, function()
        f:Hide()
    end)
    local btnCloseTab = MakeHeaderBtn("-", 22, btnHide, function()
        if not activeKey then
            return
        end
        conversations[activeKey] = nil
        for i = #convOrder, 1, -1 do
            if convOrder[i] == activeKey then
                table.remove(convOrder, i)
            end
        end
        activeKey = convOrder[1]
        RefreshTabsAndMessages()
    end)
    local btnCopy = MakeHeaderBtn("Copy", 44, btnCloseTab, function()
        local conv = activeKey and conversations[activeKey]
        if not conv or not ns.Chat then
            return
        end
        local lines = {}
        for i = 1, #conv.messages do
            local m = conv.messages[i]
            local dir = m.outgoing and "To" or "From"
            lines[#lines + 1] = string.format("[%s] %s %s: %s", m.ts or "", dir, conv.name, m.text or "")
        end
        ns.Chat:ShowCopyDialog(conv.name, table.concat(lines, "\n"))
    end)
    local btnWho = MakeHeaderBtn("Who", 38, btnCopy, function()
        local conv = activeKey and conversations[activeKey]
        if conv and not conv.isBNet and C_FriendList and C_FriendList.SendWho then
            pcall(C_FriendList.SendWho, conv.target)
        end
    end)
    local btnInvite = MakeHeaderBtn("Inv", 34, btnWho, function()
        local conv = activeKey and conversations[activeKey]
        if conv and not conv.isBNet and C_PartyInfo and C_PartyInfo.InviteUnit then
            pcall(C_PartyInfo.InviteUnit, conv.target)
        end
    end)
    f.btnHide = btnHide
    f.btnCloseTab = btnCloseTab
    f.btnCopy = btnCopy
    f.btnWho = btnWho
    f.btnInvite = btnInvite

    -- Tab bar
    local tabScroll = CreateFrame("ScrollFrame", nil, f)
    tabScroll:SetHeight(24)
    tabScroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 6, -4)
    tabScroll:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -6, -4)
    local tabScrollChild = CreateFrame("Frame", nil, tabScroll)
    tabScrollChild:SetSize(380, 24)
    tabScroll:SetScrollChild(tabScrollChild)
    f.tabScroll = tabScroll
    f.tabScrollChild = tabScrollChild
    f.tabButtons = {}

    -- Message history area
    local msgFrame = CreateFrame("ScrollingMessageFrame", nil, f)
    msgFrame:SetPoint("TOPLEFT", tabScroll, "BOTTOMLEFT", 4, -6)
    msgFrame:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 38)
    msgFrame:SetFontObject("ChatFontNormal")
    msgFrame:SetJustifyH("LEFT")
    msgFrame:SetFading(false)
    msgFrame:SetMaxLines(250)
    msgFrame:SetHyperlinksEnabled(true)
    msgFrame:EnableMouseWheel(true)
    msgFrame:SetScript("OnMouseWheel", function(self, delta)
        if delta > 0 then
            self:ScrollUp()
        else
            self:ScrollDown()
        end
    end)
    msgFrame:SetScript("OnHyperlinkClick", function(_, link, text, button)
        if type(link) == "string" and link:match("^addon:GlorenUI:url:") then
            local url = link:match("^addon:GlorenUI:url:(.+)$")
            if url and ns.Chat then
                ns.Chat:ShowCopyDialog(ns.L.CHAT_URL_DIALOG_TITLE, url)
            end
            return
        end
        if SetItemRef then
            pcall(SetItemRef, link, text, button)
        end
    end)
    msgFrame:SetScript("OnHyperlinkEnter", function(self, link)
        if type(link) == "string" and not link:match("^addon:") and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
            pcall(GameTooltip.SetHyperlink, GameTooltip, link)
            GameTooltip:Show()
        end
    end)
    msgFrame:SetScript("OnHyperlinkLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    f.msgFrame = msgFrame

    local emptyText = f:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    emptyText:SetPoint("CENTER", msgFrame, "CENTER", 0, 0)
    f.emptyText = emptyText

    -- Reply EditBox
    local replyBox = CreateFrame("EditBox", "GlorenUIWhisperReplyBox", f, "BackdropTemplate")
    replyBox:SetHeight(26)
    replyBox:SetPoint("BOTTOMLEFT", 8, 8)
    replyBox:SetPoint("BOTTOMRIGHT", -24, 8)
    replyBox:SetAutoFocus(false)
    replyBox:SetFontObject("ChatFontNormal")
    replyBox:SetTextInsets(8, 8, 0, 0)
    replyBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    replyBox:SetBackdropColor(0.02, 0.03, 0.05, 0.95)
    replyBox:SetBackdropBorderColor(0.32, 0.36, 0.48, 0.85)

    local placeholder = replyBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    placeholder:SetPoint("LEFT", 8, 0)
    placeholder:SetText(ns.L.WHISPER_REPLY_HINT)
    replyBox.placeholder = placeholder

    replyBox:SetScript("OnTextChanged", function(self)
        placeholder:SetShown(self:GetText() == "")
    end)
    replyBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    replyBox:SetScript("OnEnterPressed", function(self)
        local text = self:GetText()
        local conv = activeKey and conversations[activeKey]
        if not conv or not text or text == "" then
            self:ClearFocus()
            return
        end
        if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
            return
        end
        conv.sentHistory[#conv.sentHistory + 1] = text
        conv.histIndex = #conv.sentHistory + 1

        if conv.isBNet and conv.bnetID then
            if C_BattleNet and C_BattleNet.SendWhisper then
                pcall(C_BattleNet.SendWhisper, conv.bnetID, text)
            elseif BNSendWhisper then
                pcall(BNSendWhisper, conv.bnetID, text)
            end
        else
            if C_ChatInfo and C_ChatInfo.SendChatMessage then
                pcall(C_ChatInfo.SendChatMessage, text, "WHISPER", nil, conv.target)
            elseif SendChatMessage then
                pcall(SendChatMessage, text, "WHISPER", nil, conv.target)
            end
        end
        self:SetText("")
    end)
    replyBox:SetScript("OnKeyDown", function(self, key)
        local conv = activeKey and conversations[activeKey]
        if not conv or #conv.sentHistory == 0 then
            return
        end
        if key == "UP" then
            conv.histIndex = math.max(1, (conv.histIndex or (#conv.sentHistory + 1)) - 1)
            self:SetText(conv.sentHistory[conv.histIndex] or "")
            self:SetCursorPosition(#(self:GetText()))
        elseif key == "DOWN" then
            conv.histIndex = math.min(#conv.sentHistory + 1, (conv.histIndex or (#conv.sentHistory + 1)) + 1)
            self:SetText(conv.sentHistory[conv.histIndex] or "")
            self:SetCursorPosition(#(self:GetText()))
        end
    end)
    f.replyBox = replyBox

    -- Support Shift-click item/spell link insertion into active reply box
    if type(ChatEdit_InsertLink) == "function" then
        hooksecurefunc("ChatEdit_InsertLink", function(link)
            if replyBox:HasFocus() and type(link) == "string" then
                replyBox:Insert(link)
            end
        end)
    end

    -- Resize grip
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function()
        f:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        local c = GetConfig()
        if c then
            c.windowWidth = math.floor(f:GetWidth() + 0.5)
            c.windowHeight = math.floor(f:GetHeight() + 0.5)
        end
        RefreshTabsAndMessages()
    end)

    f:HookScript("OnShow", function()
        f.btnCopy.text:SetText(ns.L.WHISPER_BTN_COPY)
        f.btnWho.text:SetText(ns.L.WHISPER_BTN_WHO)
        f.btnInvite.text:SetText(ns.L.WHISPER_BTN_INVITE)
        replyBox.placeholder:SetText(ns.L.WHISPER_REPLY_HINT)
        RefreshTabsAndMessages()
    end)

    if UISpecialFrames then
        table.insert(UISpecialFrames, "GlorenUIWhisperFrame")
    end

    f:Hide()
    whisperFrame = f
    return f
end

function WhisperMod:OpenWindow(targetKey)
    local f = CreateWhisperWindow()
    if targetKey and conversations[targetKey] then
        activeKey = targetKey
    elseif #convOrder > 0 then
        -- Prefer most recent unread conversation
        for i = 1, #convOrder do
            local conv = conversations[convOrder[i]]
            if conv and (conv.unread or 0) > 0 then
                activeKey = conv.key
                break
            end
        end
    end
    f:Show()
    RefreshTabsAndMessages()
end

local function ShowRecentPopupMenu(anchorBtn)
    if not popupMenu then
        local m = CreateFrame("Frame", "GlorenUIWhisperPopupMenu", UIParent, "BackdropTemplate")
        m:SetWidth(210)
        m:SetFrameStrata("DIALOG")
        m:SetClampedToScreen(true)
        m:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        m:SetBackdropColor(0.06, 0.07, 0.10, 0.94)
        m:SetBackdropBorderColor(0.38, 0.44, 0.56, 0.92)
        m.rows = {}

        local header = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        header:SetPoint("TOPLEFT", 10, -8)
        m.header = header

        popupMenuWatcher = CreateFrame("Frame")
        popupMenuWatcher:SetScript("OnEvent", function()
            if m:IsShown() and not m:IsMouseOver(6, -6, -6, 6) and not (minimapBtn and minimapBtn:IsMouseOver()) then
                m:Hide()
            end
        end)
        m:HookScript("OnShow", function()
            popupMenuWatcher:RegisterEvent("GLOBAL_MOUSE_DOWN")
        end)
        m:HookScript("OnHide", function()
            popupMenuWatcher:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        end)
        m:Hide()
        popupMenu = m
    end

    if popupMenu:IsShown() then
        popupMenu:Hide()
        return
    end

    local L = ns.L
    popupMenu.header:SetText(L.WHISPER_MENU_RECENT)

    for i = 1, #popupMenu.rows do
        popupMenu.rows[i]:Hide()
    end

    local items = {}
    local limit = math.min(8, #convOrder)
    for i = 1, limit do
        local conv = conversations[convOrder[i]]
        if conv then
            local badge = (conv.unread and conv.unread > 0) and (" |cffff44aa(" .. conv.unread .. ")|r") or ""
            local hex = conv.isBNet and "00ccff" or GetClassColorHex(conv.classFile)
            items[#items + 1] = {
                text = "|cff" .. hex .. GetShortName(conv.name) .. "|r" .. badge,
                onClick = function()
                    popupMenu:Hide()
                    WhisperMod:OpenWindow(conv.key)
                end,
            }
        end
    end

    items[#items + 1] = {
        text = "|cffffd200" .. L.WHISPER_MENU_OPEN_WIN .. "|r",
        onClick = function()
            popupMenu:Hide()
            WhisperMod:OpenWindow()
        end,
    }
    items[#items + 1] = {
        text = L.WHISPER_MENU_MARK_READ,
        onClick = function()
            for i = 1, #convOrder do
                conversations[convOrder[i]].unread = 0
            end
            UpdateMinimapBadge()
            popupMenu:Hide()
        end,
    }
    items[#items + 1] = {
        text = "|cffaaaaaa" .. L.WHISPER_MENU_CLEAR .. "|r",
        onClick = function()
            WhisperMod:ClearHistory()
            popupMenu:Hide()
        end,
    }

    local y = -26
    for i = 1, #items do
        local row = popupMenu.rows[i]
        if not row then
            row = CreateFrame("Button", nil, popupMenu)
            row:SetSize(194, 20)
            local hl = row:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints()
            hl:SetColorTexture(1, 1, 1, 0.12)
            row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.label:SetPoint("LEFT", 6, 0)
            row.label:SetPoint("RIGHT", -6, 0)
            row.label:SetJustifyH("LEFT")
            popupMenu.rows[i] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 8, y)
        row.label:SetText(items[i].text)
        row:SetScript("OnClick", items[i].onClick)
        row:Show()
        y = y - 22
    end

    popupMenu:SetHeight(-y + 8)
    popupMenu:ClearAllPoints()
    popupMenu:SetPoint("TOPRIGHT", anchorBtn, "BOTTOMLEFT", -4, -4)
    popupMenu:Show()
end

local function CreateMinimapButton()
    if minimapBtn or not Minimap then
        return
    end
    local btn = CreateFrame("Button", "GlorenUIWhisperMinimapButton", Minimap, "BackdropTemplate")
    btn:SetSize(30, 30)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(9)
    btn:SetMovable(true)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    btn:SetBackdropColor(0.08, 0.09, 0.13, 0.90)
    btn:SetBackdropBorderColor(0.45, 0.50, 0.62, 0.90)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\Icons\\INV_Letter_15")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.icon = icon

    local glow = btn:CreateTexture(nil, "OVERLAY")
    glow:SetAllPoints()
    glow:SetColorTexture(0.95, 0.35, 0.90, 0.45)
    glow:SetAlpha(0)
    btn.glow = glow

    local animGroup = glow:CreateAnimationGroup()
    animGroup:SetLooping("REPEAT")
    local a1 = animGroup:CreateAnimation("Alpha")
    a1:SetFromAlpha(0.1)
    a1:SetToAlpha(0.75)
    a1:SetDuration(0.6)
    a1:SetOrder(1)
    local a2 = animGroup:CreateAnimation("Alpha")
    a2:SetFromAlpha(0.75)
    a2:SetToAlpha(0.1)
    a2:SetDuration(0.6)
    a2:SetOrder(2)
    btn.pulseAnim = animGroup

    local badge = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    badge:SetPoint("TOPRIGHT", 1, 1)
    badge:SetTextColor(1, 0.3, 0.85)
    badge:Hide()
    btn.badgeText = badge

    btn:SetScript("OnDragStart", function(self)
        isDraggingMinimap = true
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            if not mx or not my then
                return
            end
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale() or 1
            local angle = math.deg(math.atan2((cy / scale) - my, (cx / scale) - mx))
            local cfg = GetConfig()
            if cfg then
                cfg.minimapAngle = angle
            end
            ns:PositionOnMinimapEdge(self, angle, 8)
        end)
    end)
    btn:SetScript("OnDragStop", function(self)
        isDraggingMinimap = false
        self:SetScript("OnUpdate", nil)
    end)
    btn:SetScript("OnClick", function(self, mouseButton)
        if isDraggingMinimap then
            return
        end
        if mouseButton == "RightButton" then
            ShowRecentPopupMenu(self)
        else
            WhisperMod:OpenWindow()
        end
    end)
    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        local L = ns.L
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(L.WHISPER_MINIMAP_TT_TITLE, 1, 0.82, 0)
        GameTooltip:AddLine(string.format(L.WHISPER_MINIMAP_TT_UNREAD, TotalUnreadCount()), 0.9, 0.5, 1)
        GameTooltip:AddLine(L.WHISPER_MINIMAP_TT_LEFT, 1, 1, 1)
        GameTooltip:AddLine(L.WHISPER_MINIMAP_TT_RIGHT, 1, 1, 1)
        GameTooltip:AddLine(L.WHISPER_MINIMAP_TT_DRAG, 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    minimapBtn = btn
end

local function MainChatWhisperFilter()
    local cfg = GetConfig()
    if IsWhisperEnabled() and cfg and cfg.hideFromMainChat then
        return true
    end
    return false
end

local function RecordWhisperMessage(key, displayName, target, isBNet, bnetID, classFile, text, outgoing, isSystem)
    local conv = EnsureConversation(key, displayName, target, isBNet, bnetID, classFile)
    local stamp = date and date("%H:%M") or "00:00"
    local now = GetTime and GetTime() or 0

    conv.lastUpdated = now
    conv.messages[#conv.messages + 1] = {
        ts = stamp,
        text = text,
        outgoing = outgoing and true or false,
        isSystem = isSystem and true or false,
    }

    local cfg = GetConfig()
    local maxMsgs = (cfg and cfg.maxHistoryPerContact) or 60
    while #conv.messages > maxMsgs do
        table.remove(conv.messages, 1)
    end

    -- Move conversation to front of tab order
    for i = #convOrder, 1, -1 do
        if convOrder[i] == key then
            table.remove(convOrder, i)
        end
    end
    table.insert(convOrder, 1, key)

    if not outgoing and not isSystem then
        if not (whisperFrame and whisperFrame:IsShown() and activeKey == key) then
            conv.unread = (conv.unread or 0) + 1
        end
        if cfg and cfg.playSound and PlaySound and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then
            pcall(PlaySound, SOUNDKIT.TELL_MESSAGE, "Master")
        end
    end

    PersistConversation(conv)

    local inCombat = InCombatLockdown and InCombatLockdown()
    local shouldPop = false
    if cfg then
        if outgoing and cfg.popupOnSend then
            shouldPop = true
        elseif not outgoing and not isSystem and cfg.popupOnReceive then
            if not (cfg.suppressInCombat and inCombat) then
                shouldPop = true
            end
        end
    end

    if shouldPop then
        WhisperMod:OpenWindow(key)
    else
        if whisperFrame and whisperFrame:IsShown() then
            RefreshTabsAndMessages()
        else
            UpdateMinimapBadge()
        end
    end
end

function WhisperMod:ClearHistory()
    wipe(conversations)
    wipe(convOrder)
    activeKey = nil
    if ns.db then
        ns.db.whisperHistory = {}
    end
    if whisperFrame then
        RefreshTabsAndMessages()
    else
        UpdateMinimapBadge()
    end
    ns:Print(ns.L.IFACE_WHISPER_CLEARED)
end

function WhisperMod:ApplySettings()
    local cfg = GetConfig()
    local active = IsWhisperEnabled()

    if minimapBtn then
        if active and cfg and cfg.showMinimapButton ~= false then
            minimapBtn:Show()
            ns:PositionOnMinimapEdge(minimapBtn, (cfg and cfg.minimapAngle) or 190, 8)
            UpdateMinimapBadge()
        else
            minimapBtn:Hide()
        end
    end

    if not active and whisperFrame then
        whisperFrame:Hide()
    end
end

function WhisperMod:Init()
    if ns.Diagnostics and ns.Diagnostics.RegisterCheck then
        ns.Diagnostics:RegisterCheck("Whispers", "C_ChatInfo.SendChatMessage", function()
            if not (C_ChatInfo and C_ChatInfo.SendChatMessage) and not SendChatMessage then
                return "FAIL", "Whisper send API missing"
            end
            return "OK"
        end)
    end

    CreateMinimapButton()

    ns:OnMinimapChanged(function()
        if minimapBtn and IsWhisperEnabled() then
            local cfg = GetConfig()
            if cfg and cfg.showMinimapButton ~= false then
                ns:PositionOnMinimapEdge(minimapBtn, cfg.minimapAngle or 190, 8)
            end
        end
    end)

    if not filtersRegistered then
        filtersRegistered = true
        for i = 1, #WHISPER_EVENTS do
            local ev = WHISPER_EVENTS[i]
            if ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter then
                pcall(ChatFrameUtil.AddMessageEventFilter, ev, MainChatWhisperFilter)
            elseif ChatFrame_AddMessageEventFilter then
                pcall(ChatFrame_AddMessageEventFilter, ev, MainChatWhisperFilter)
            end
        end
    end

    local function OnWhisperEvent(_, event, msg, sender, _, _, _, statusFlag, _, _, _, _, _, guid, bnetID)
        if not IsWhisperEnabled() then
            return
        end
        if ns.IsSecret(msg) or type(msg) ~= "string" then
            return
        end

        if event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_WHISPER_INFORM" then
            if ns.IsSecret(sender) or type(sender) ~= "string" or sender == "" then
                return
            end
            local classFile
            if guid and not ns.IsSecret(guid) and GetPlayerInfoByGUID then
                local okInfo, _, cls = pcall(GetPlayerInfoByGUID, guid)
                if okInfo and type(cls) == "string" and not ns.IsSecret(cls) then
                    classFile = cls
                end
            end
            local outgoing = (event == "CHAT_MSG_WHISPER_INFORM")
            local key = "char:" .. sender:lower()
            RecordWhisperMessage(key, sender, sender, false, nil, classFile, msg, outgoing, false)
            if not outgoing and type(statusFlag) == "string" and statusFlag ~= "" and conversations[key] then
                conversations[key].statusNote = "<" .. statusFlag .. ">"
            end
        elseif event == "CHAT_MSG_BN_WHISPER" or event == "CHAT_MSG_BN_WHISPER_INFORM" then
            local safeBNetID = ns.SafeValue(bnetID, nil)
            local safeSender = ns.SafeValue(sender, "BattleTag")
            local key = "bn:" .. tostring(safeBNetID or safeSender)
            local outgoing = (event == "CHAT_MSG_BN_WHISPER_INFORM")
            RecordWhisperMessage(
                key,
                tostring(safeSender),
                tostring(safeSender),
                true,
                safeBNetID,
                nil,
                msg,
                outgoing,
                false
            )
        elseif event == "CHAT_MSG_AFK" or event == "CHAT_MSG_DND" then
            if ns.IsSecret(sender) or type(sender) ~= "string" or sender == "" then
                return
            end
            local key = "char:" .. sender:lower()
            if conversations[key] then
                local tag = event == "CHAT_MSG_AFK" and "AFK" or "DND"
                conversations[key].statusNote = "<" .. tag .. ": " .. msg .. ">"
                RecordWhisperMessage(key, sender, sender, false, nil, nil, tag .. ": " .. msg, false, true)
            end
        end
    end

    for i = 1, #WHISPER_EVENTS do
        ns:RegisterSafeEvent(WHISPER_EVENTS[i], OnWhisperEvent)
    end
    ns:RegisterSafeEvent("CHAT_MSG_AFK", OnWhisperEvent)
    ns:RegisterSafeEvent("CHAT_MSG_DND", OnWhisperEvent)
end

function WhisperMod:OnPlayerLogin()
    LoadPersistedHistory()
    self:ApplySettings()
end

function WhisperMod:BuildSettingsCard(parent, anchorTo)
    local card = UI.CreateCard(parent)
    card:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, -10)
    card:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
    card:SetHeight(232)

    local title = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    card.title = title

    local desc = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    desc:SetPoint("RIGHT", card, "RIGHT", -12, 0)
    desc:SetJustifyH("LEFT")
    desc:SetSpacing(2)
    card.desc = desc

    local function MakeCheck(key)
        return UI.CreateCheckbox(card, function()
            local cfg = GetConfig()
            return cfg and cfg[key]
        end, function(val)
            local cfg = GetConfig()
            if cfg then
                cfg[key] = val
                WhisperMod:ApplySettings()
            end
        end)
    end

    local cbEnable = MakeCheck("enabled")
    cbEnable:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", -4, -8)
    card.cbEnable = cbEnable

    local cbMinimap = MakeCheck("showMinimapButton")
    cbMinimap:SetPoint("LEFT", cbEnable, "LEFT", 285, 0)
    card.cbMinimap = cbMinimap

    local cbPopRecv = MakeCheck("popupOnReceive")
    cbPopRecv:SetPoint("TOPLEFT", cbEnable, "BOTTOMLEFT", 0, -2)
    card.cbPopRecv = cbPopRecv

    local cbPopSend = MakeCheck("popupOnSend")
    cbPopSend:SetPoint("LEFT", cbPopRecv, "LEFT", 285, 0)
    card.cbPopSend = cbPopSend

    local cbCombat = MakeCheck("suppressInCombat")
    cbCombat:SetPoint("TOPLEFT", cbPopRecv, "BOTTOMLEFT", 0, -2)
    card.cbCombat = cbCombat

    local cbHideChat = MakeCheck("hideFromMainChat")
    cbHideChat:SetPoint("LEFT", cbCombat, "LEFT", 285, 0)
    card.cbHideChat = cbHideChat

    local cbSound = MakeCheck("playSound")
    cbSound:SetPoint("TOPLEFT", cbCombat, "BOTTOMLEFT", 0, -2)
    card.cbSound = cbSound

    local cbHistory = MakeCheck("saveHistory")
    cbHistory:SetPoint("LEFT", cbSound, "LEFT", 285, 0)
    card.cbHistory = cbHistory

    local btnOpen = UI.CreateButton(card, 165, 22, function()
        WhisperMod:OpenWindow()
    end)
    btnOpen:SetPoint("TOPLEFT", cbSound, "BOTTOMLEFT", 4, -14)
    card.btnOpen = btnOpen

    local btnClear = UI.CreateButton(card, 165, 22, function()
        WhisperMod:ClearHistory()
    end)
    btnClear:SetPoint("LEFT", btnOpen, "RIGHT", 12, 0)
    card.btnClear = btnClear

    card.Refresh = function(cardFrame)
        local L = ns.L
        cardFrame.title:SetText(L.IFACE_WHISPER_TITLE)
        cardFrame.desc:SetText(L.IFACE_WHISPER_DESC)

        cardFrame.cbEnable.labelText:SetText(L.IFACE_WHISPER_ENABLE)
        cardFrame.cbEnable:RefreshValue()
        cardFrame.cbMinimap.labelText:SetText(L.IFACE_WHISPER_MINIMAP)
        cardFrame.cbMinimap:RefreshValue()
        cardFrame.cbPopRecv.labelText:SetText(L.IFACE_WHISPER_POP_RECV)
        cardFrame.cbPopRecv:RefreshValue()
        cardFrame.cbPopSend.labelText:SetText(L.IFACE_WHISPER_POP_SEND)
        cardFrame.cbPopSend:RefreshValue()
        cardFrame.cbCombat.labelText:SetText(L.IFACE_WHISPER_COMBAT)
        cardFrame.cbCombat:RefreshValue()
        cardFrame.cbHideChat.labelText:SetText(L.IFACE_WHISPER_HIDE_CHAT)
        cardFrame.cbHideChat:RefreshValue()
        cardFrame.cbSound.labelText:SetText(L.IFACE_WHISPER_SOUND)
        cardFrame.cbSound:RefreshValue()
        cardFrame.cbHistory.labelText:SetText(L.IFACE_WHISPER_HISTORY)
        cardFrame.cbHistory:RefreshValue()

        cardFrame.btnOpen:SetText(L.IFACE_WHISPER_OPEN_BTN)
        cardFrame.btnClear:SetText(L.IFACE_WHISPER_CLEAR_BTN)
    end

    return card
end

-- Register combined Interface Options page (Minimap first -> Chat -> Private Whispers)
local function BuildInterfaceOptionsPage(parent)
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
    desc:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -8)
    desc:SetPoint("RIGHT", page, "RIGHT", -16, 0)
    desc:SetJustifyH("LEFT")
    page.desc = desc

    local cbEnable = UI.CreateCheckbox(page, function()
        local cfg = ns.db and ns.db.modules and ns.db.modules.interface
        return not (cfg and cfg.enabled == false)
    end, function(val)
        if ns.db and ns.db.modules and ns.db.modules.interface then
            ns.db.modules.interface.enabled = val
            ns:RefreshAllModules()
        end
    end)
    cbEnable:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", -4, -6)
    page.cbEnable = cbEnable

    local scrollFrame, scrollChild = UI.CreateScrollContainer(page)
    scrollFrame:ClearAllPoints()
    scrollFrame:SetPoint("TOPLEFT", cbEnable, "BOTTOMLEFT", 4, -6)
    scrollFrame:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -28, 10)
    scrollChild:SetHeight(765)

    local anchor = CreateFrame("Frame", nil, scrollChild)
    anchor:SetPoint("TOPLEFT", 0, 0)
    anchor:SetSize(1, 1)

    local minimapCard = ns.Modules.minimap:BuildSettingsCard(scrollChild, anchor)
    local chatCard = ns.Modules.chat:BuildSettingsCard(scrollChild, minimapCard)
    local whisperCard = WhisperMod:BuildSettingsCard(scrollChild, chatCard)

    page.minimapCard = minimapCard
    page.chatCard = chatCard
    page.whisperCard = whisperCard

    page.Refresh = function(self)
        local L = ns.L
        self.heading:SetText(L.MOD_INTERFACE_TITLE)
        self.desc:SetText(L.MOD_INTERFACE_DESC)

        local cfg = ns.db and ns.db.modules and ns.db.modules.interface
        local enabled = not (cfg and cfg.enabled == false)
        local stateColor = enabled and "|cff44dd66" or "|cff888888"
        self.statusBadge:SetText(
            string.format("%s%s|r  |cff44dd66(%s)|r", stateColor, enabled and L.ENABLED or L.DISABLED, L.STATUS_ACTIVE)
        )

        self.cbEnable.labelText:SetText(L.MOD_ENABLE_LABEL)
        self.cbEnable:RefreshValue()

        self.minimapCard:Refresh()
        self.chatCard:Refresh()
        self.whisperCard:Refresh()
    end

    return page
end

ns:RegisterModule("whispers", WhisperMod)
ns:RegisterModuleOptions("interface", BuildInterfaceOptionsPage)
