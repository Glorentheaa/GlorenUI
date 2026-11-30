local _, ns = ...

local UI = ns.UI

local ChatMod = {}
ns.Chat = ChatMod

local copyDialog
local copyButtons = {}
local hookedFrames = {}
local wheelHooked = {}
local hooksInstalled = false
local lastHandledLink, lastHandledTime = nil, 0

local CLASS_COLOR_GROUPS = {
    "SAY",
    "EMOTE",
    "YELL",
    "GUILD",
    "OFFICER",
    "WHISPER",
    "BN_WHISPER",
    "PARTY",
    "PARTY_LEADER",
    "RAID",
    "RAID_LEADER",
    "RAID_WARNING",
    "INSTANCE_CHAT",
    "INSTANCE_CHAT_LEADER",
    "CHANNEL",
    "CHANNEL1",
    "CHANNEL2",
    "CHANNEL3",
    "CHANNEL4",
    "CHANNEL5",
    "CHANNEL6",
    "CHANNEL7",
    "CHANNEL8",
    "CHANNEL9",
    "CHANNEL10",
}

local STICKY_TYPES = {
    "SAY",
    "YELL",
    "PARTY",
    "GUILD",
    "OFFICER",
    "RAID",
    "WHISPER",
    "CHANNEL",
    "INSTANCE_CHAT",
}

local CHANNEL_SHORT = {
    Guild = "G",
    Officer = "O",
    Party = "P",
    ["Party Leader"] = "PL",
    Raid = "R",
    ["Raid Leader"] = "RL",
    ["Raid Warning"] = "RW",
    ["Instance"] = "I",
    ["Instance Leader"] = "IL",
    ["Instance Chat"] = "I",
    ["Instance Chat Leader"] = "IL",
}

local function GetConfig()
    return ns.db and ns.db.modules and ns.db.modules.interface and ns.db.modules.interface.chat
end

local function IsChatEnabled()
    if not ns:IsModuleEnabled("interface") then
        return false
    end
    local cfg = GetConfig()
    return cfg and cfg.enabled ~= false or false
end

function ChatMod:ShowCopyDialog(title, text)
    if not copyDialog then
        local f = CreateFrame("Frame", "GlorenUICopyDialog", UIParent, "ButtonFrameTemplate")
        f:SetSize(520, 340)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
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

        local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hint:SetPoint("TOPLEFT", 16, -32)
        hint:SetPoint("TOPRIGHT", -16, -32)
        hint:SetJustifyH("LEFT")
        f.hintText = hint

        local box = UI.CreateCard(f)
        box:SetPoint("TOPLEFT", 12, -50)
        box:SetPoint("BOTTOMRIGHT", -12, 14)
        box:SetBackdropColor(0.02, 0.03, 0.05, 0.94)

        local scroll = CreateFrame("ScrollFrame", "GlorenUICopyScrollFrame", box, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 8, -8)
        scroll:SetPoint("BOTTOMRIGHT", -28, 8)

        local editBox = CreateFrame("EditBox", nil, scroll)
        editBox:SetMultiLine(true)
        editBox:SetAutoFocus(false)
        editBox:SetFontObject("ChatFontNormal")
        editBox:SetWidth(456)
        editBox:SetScript("OnEscapePressed", function()
            f:Hide()
        end)
        scroll:SetScrollChild(editBox)
        f.editBox = editBox

        if UISpecialFrames then
            table.insert(UISpecialFrames, "GlorenUICopyDialog")
        end

        copyDialog = f
    end

    if copyDialog.SetTitle then
        copyDialog:SetTitle(title or ns.L.CHAT_COPY_DIALOG_TITLE)
    elseif copyDialog.TitleText then
        copyDialog.TitleText:SetText(title or ns.L.CHAT_COPY_DIALOG_TITLE)
    end
    copyDialog.hintText:SetText(ns.L.CHAT_COPY_DIALOG_HINT)
    copyDialog.editBox:SetText(text or "")
    copyDialog:Show()
    copyDialog.editBox:SetFocus()
    copyDialog.editBox:HighlightText()
end

function ChatMod:FormatURLs(text)
    if type(text) ~= "string" or ns.IsSecret(text) then
        return text
    end
    local cfg = GetConfig()
    if not (IsChatEnabled() and cfg and cfg.urlLinks) then
        return text
    end
    if not text:find("http", 1, true) and not text:find("www.", 1, true) then
        return text
    end

    -- Protect existing |H...|h...|h hyperlinks so we never corrupt item/spell/player links
    local placeholders = {}
    local idx = 0
    local masked = text:gsub("(|H.-|h.-|h)", function(fullLink)
        idx = idx + 1
        placeholders[idx] = fullLink
        return "\001GLINK" .. idx .. "\002"
    end)

    local function WrapURL(url)
        local safe = url:gsub("%%", "%%%%")
        return "|cff44ccff|Haddon:GlorenUI:url:" .. safe .. "|h[" .. url .. "]|h|r"
    end

    masked = masked:gsub("(%f[%S]https?://[%w%.%-_~:/%?#%[%]@!$&'%(%)%*%+,;=%%]+)", WrapURL)
    masked = masked:gsub("(%f[%S]www%.[%w%.%-_~:/%?#%[%]@!$&'%(%)%*%+,;=%%]+)", WrapURL)

    return (
        masked:gsub("\001GLINK(%d+)\002", function(numStr)
            return placeholders[tonumber(numStr)] or ""
        end)
    )
end

local function ShortenChannels(text)
    return text:gsub("|Hchannel:(.-)|h%[(.-)%]|h", function(chanId, chanLabel)
        local num = chanId:match("^channel:(%d+)") or chanLabel:match("^(%d+)%.")
        if num then
            return "|Hchannel:" .. chanId .. "|h[" .. num .. "]|h"
        end
        local short = CHANNEL_SHORT[chanLabel]
        if short then
            return "|Hchannel:" .. chanId .. "|h[" .. short .. "]|h"
        end
        return "|Hchannel:" .. chanId .. "|h[" .. chanLabel .. "]|h"
    end)
end

local function StripEscapesForCopy(line)
    if type(line) ~= "string" then
        return ""
    end
    local clean = line
    clean = clean:gsub("|T.-|t", "")
    clean = clean:gsub("|A.-|a", "")
    clean = clean:gsub("|H.-|h(.-)|h", "%1")
    clean = clean:gsub("|c%x%x%x%x%x%x%x%x", "")
    clean = clean:gsub("|r", "")
    return clean
end

local function ExtractChatFrameText(frame)
    if not (frame and frame.GetNumMessages and frame.GetMessageInfo) then
        return ""
    end
    local count = frame:GetNumMessages() or 0
    local startIdx = math.max(1, count - 150 + 1)
    local lines = {}
    for i = startIdx, count do
        local raw = frame:GetMessageInfo(i)
        if type(raw) == "string" and not ns.IsSecret(raw) then
            lines[#lines + 1] = StripEscapesForCopy(raw)
        end
    end
    return table.concat(lines, "\n")
end

local function HandleSetItemRef(link)
    if type(link) ~= "string" or ns.IsSecret(link) then
        return
    end
    local url = link:match("^addon:GlorenUI:url:(.+)$")
    if not url then
        return
    end
    local now = GetTime and GetTime() or 0
    if lastHandledLink == url and (now - lastHandledTime) < 0.2 then
        return
    end
    lastHandledLink = url
    lastHandledTime = now
    ChatMod:ShowCopyDialog(ns.L.CHAT_URL_DIALOG_TITLE, url)
end

local function EnhanceChatFrame(frame)
    if not frame or frame == _G.ChatFrame2 then
        return
    end

    local cfg = GetConfig()
    local active = IsChatEnabled()

    -- Hook AddMessage once per frame
    if not hookedFrames[frame] and frame.AddMessage then
        hookedFrames[frame] = true
        local origAddMessage = frame.AddMessage
        frame.AddMessage = function(selfFrame, text, r, g, b, id, ...)
            if IsChatEnabled() and type(text) == "string" and not ns.IsSecret(text) then
                local c = GetConfig()
                if c and c.shortChannels then
                    text = ShortenChannels(text)
                end
                if c and c.urlLinks then
                    text = ChatMod:FormatURLs(text)
                end
                if c and c.timestamps then
                    local cleanStart = text:gsub("^|c%x%x%x%x%x%x%x%x", "")
                    if not cleanStart:match("^%[%d%d:%d%d") and not cleanStart:match("^%d%d:%d%d") then
                        local stamp = date and date(c.timestampFormat or "%H:%M") or "00:00"
                        text = "|cff8899aa[" .. stamp .. "]|r " .. text
                    end
                end
            end
            return origAddMessage(selfFrame, text, r, g, b, id, ...)
        end
    end

    -- Mousewheel scrolling
    if not wheelHooked[frame] and frame.EnableMouseWheel then
        wheelHooked[frame] = true
        frame:EnableMouseWheel(true)
        frame:HookScript("OnMouseWheel", function(selfFrame, delta)
            if not (IsChatEnabled() and GetConfig() and GetConfig().mouseWheelScroll) then
                return
            end
            local lines = IsControlKeyDown() and 10 or 3
            if IsShiftKeyDown() then
                if delta > 0 and selfFrame.ScrollToTop then
                    selfFrame:ScrollToTop()
                elseif delta < 0 and selfFrame.ScrollToBottom then
                    selfFrame:ScrollToBottom()
                end
                return
            end
            if delta > 0 and selfFrame.ScrollUp then
                for _ = 1, lines do
                    selfFrame:ScrollUp()
                end
            elseif delta < 0 and selfFrame.ScrollDown then
                for _ = 1, lines do
                    selfFrame:ScrollDown()
                end
            end
        end)
    end

    if active and cfg then
        if frame.SetMaxLines then
            pcall(frame.SetMaxLines, frame, cfg.historyLines or 512)
        end
        if frame.SetFading then
            pcall(frame.SetFading, frame, cfg.fadeMessages and true or false)
        end
        if frame.GetFont and frame.SetFont and cfg.fontSize then
            local fontPath, _, fontFlags = frame:GetFont()
            if fontPath and not ns.IsSecret(fontPath) then
                pcall(frame.SetFont, frame, fontPath, cfg.fontSize, fontFlags)
            end
        end
    else
        if frame.SetFading then
            pcall(frame.SetFading, frame, true)
        end
    end

    -- EditBox customization
    local frameName = frame.GetName and frame:GetName()
    local editBox = frame.editBox or (frameName and _G[frameName .. "EditBox"])
    if editBox then
        if active and cfg then
            if editBox.SetAltArrowKeyMode then
                pcall(editBox.SetAltArrowKeyMode, editBox, not cfg.editBoxAltArrows)
            end
            editBox:ClearAllPoints()
            if cfg.editBoxPosition == "top" then
                editBox:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -5, 4)
                editBox:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 5, 4)
            else
                editBox:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", -5, -4)
                editBox:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 5, -4)
            end
        elseif editBox.SetAltArrowKeyMode then
            pcall(editBox.SetAltArrowKeyMode, editBox, true)
        end
    end

    -- Optional hiding of side scroll/menu buttons
    local hideButtons = active and cfg and cfg.hideChatButtons
    if frame.buttonFrame then
        frame.buttonFrame:SetShown(not hideButtons)
    end
    if frame.ScrollBar then
        frame.ScrollBar:SetShown(not hideButtons)
    end
    if frame.ScrollToBottomButton then
        frame.ScrollToBottomButton:SetShown(not hideButtons)
    end
end

local function EnsureCopyButton(chatFrame)
    if not chatFrame or copyButtons[chatFrame] then
        return
    end
    local btn = CreateFrame("Button", "GlorenUIChatCopyButton", chatFrame, "BackdropTemplate")
    btn:SetSize(22, 22)
    btn:SetPoint("TOPRIGHT", chatFrame, "TOPRIGHT", -4, -4)
    btn:SetFrameLevel((chatFrame:GetFrameLevel() or 2) + 5)
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    btn:SetBackdropColor(0.08, 0.09, 0.12, 0.80)
    btn:SetBackdropBorderColor(0.45, 0.50, 0.62, 0.85)
    btn:SetAlpha(0.28)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(14, 14)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\Buttons\\UI-GuildButton-PublicNote-Up")
    btn.icon = icon

    btn:SetScript("OnEnter", function(self)
        self:SetAlpha(1.0)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(ns.L.CHAT_COPY_BTN_TT, 1, 0.82, 0)
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetAlpha(0.28)
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    btn:SetScript("OnClick", function()
        local txt = ExtractChatFrameText(chatFrame)
        ChatMod:ShowCopyDialog(ns.L.CHAT_COPY_DIALOG_TITLE, txt)
    end)

    copyButtons[chatFrame] = btn
end

function ChatMod:ApplySettings()
    local cfg = GetConfig()
    local active = IsChatEnabled()

    local numWindows = _G.NUM_CHAT_WINDOWS or 10
    for i = 1, numWindows do
        local cf = _G["ChatFrame" .. i]
        if cf then
            EnhanceChatFrame(cf)
        end
    end

    if _G.ChatFrame1 then
        EnsureCopyButton(_G.ChatFrame1)
        local copyBtn = copyButtons[_G.ChatFrame1]
        if copyBtn then
            copyBtn:SetShown(active and cfg and cfg.copyChatButton ~= false)
        end
    end

    if _G.ChatFrameMenuButton then
        _G.ChatFrameMenuButton:SetShown(not (active and cfg and cfg.hideChatButtons))
    end
    if _G.QuickJoinToastButton then
        _G.QuickJoinToastButton:SetShown(not (active and cfg and cfg.hideChatButtons))
    end

    if active and cfg and ToggleChatColorNamesByClassGroup then
        for i = 1, #CLASS_COLOR_GROUPS do
            pcall(ToggleChatColorNamesByClassGroup, cfg.classColors and true or false, CLASS_COLOR_GROUPS[i])
        end
    end

    if active and cfg and type(_G.ChatTypeInfo) == "table" then
        local stickyVal = cfg.stickyChannels and 1 or 0
        for i = 1, #STICKY_TYPES do
            local info = _G.ChatTypeInfo[STICKY_TYPES[i]]
            if type(info) == "table" then
                info.sticky = stickyVal
            end
        end
    end
end

local function HandleTellTarget(msg)
    if not IsChatEnabled() or not (GetConfig() and GetConfig().tellTargetCommand) then
        return
    end
    if not msg or msg == "" then
        return
    end
    if not (UnitExists and UnitExists("target") and UnitIsPlayer("target") and UnitIsFriend("player", "target")) then
        ns:Print(ns.L.CHAT_TT_NO_TARGET)
        return
    end
    local name, realm = UnitName("target")
    if ns.IsSecret(name) or type(name) ~= "string" or name == "" then
        ns:Print(ns.L.CHAT_TT_NO_TARGET)
        return
    end
    local targetName = name
    if type(realm) == "string" and not ns.IsSecret(realm) and realm ~= "" then
        targetName = name .. "-" .. realm
    end
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
        return
    end
    if C_ChatInfo and C_ChatInfo.SendChatMessage then
        C_ChatInfo.SendChatMessage(msg, "WHISPER", nil, targetName)
    elseif SendChatMessage then
        SendChatMessage(msg, "WHISPER", nil, targetName)
    end
end

function ChatMod:Init()
    if ns.Diagnostics and ns.Diagnostics.RegisterCheck then
        ns.Diagnostics:RegisterCheck("Chat", "ChatFrame1", function()
            if not _G.ChatFrame1 then
                return "FAIL", "ChatFrame1 missing"
            end
            return "OK"
        end)
    end

    if not hooksInstalled then
        hooksInstalled = true
        if EventRegistry and EventRegistry.RegisterCallback then
            pcall(EventRegistry.RegisterCallback, EventRegistry, "SetItemRef", function(_, link)
                HandleSetItemRef(link)
            end)
        end
        if type(SetItemRef) == "function" then
            hooksecurefunc("SetItemRef", function(link)
                HandleSetItemRef(link)
            end)
        end
        if type(FCF_OpenTemporaryWindow) == "function" then
            hooksecurefunc("FCF_OpenTemporaryWindow", function()
                if C_Timer and C_Timer.After then
                    C_Timer.After(0, function()
                        ChatMod:ApplySettings()
                    end)
                end
            end)
        end
    end

    SLASH_GLORENUI_TT1 = "/tt"
    SlashCmdList.GLORENUI_TT = HandleTellTarget
end

function ChatMod:OnPlayerLogin()
    self:ApplySettings()
end

function ChatMod:BuildSettingsCard(parent, anchorTo)
    local card = UI.CreateCard(parent)
    card:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, -10)
    card:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
    card:SetHeight(296)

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
                ChatMod:ApplySettings()
            end
        end)
    end

    local cbEnable = MakeCheck("enabled")
    cbEnable:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", -4, -8)
    card.cbEnable = cbEnable

    local cbTimestamps = MakeCheck("timestamps")
    cbTimestamps:SetPoint("TOPLEFT", cbEnable, "BOTTOMLEFT", 0, -2)
    card.cbTimestamps = cbTimestamps

    local cbClassColors = MakeCheck("classColors")
    cbClassColors:SetPoint("LEFT", cbTimestamps, "LEFT", 285, 0)
    card.cbClassColors = cbClassColors

    local cbShort = MakeCheck("shortChannels")
    cbShort:SetPoint("TOPLEFT", cbTimestamps, "BOTTOMLEFT", 0, -2)
    card.cbShort = cbShort

    local cbUrls = MakeCheck("urlLinks")
    cbUrls:SetPoint("LEFT", cbShort, "LEFT", 285, 0)
    card.cbUrls = cbUrls

    local cbCopyBtn = MakeCheck("copyChatButton")
    cbCopyBtn:SetPoint("TOPLEFT", cbShort, "BOTTOMLEFT", 0, -2)
    card.cbCopyBtn = cbCopyBtn

    local cbWheel = MakeCheck("mouseWheelScroll")
    cbWheel:SetPoint("LEFT", cbCopyBtn, "LEFT", 285, 0)
    card.cbWheel = cbWheel

    local cbArrows = MakeCheck("editBoxAltArrows")
    cbArrows:SetPoint("TOPLEFT", cbCopyBtn, "BOTTOMLEFT", 0, -2)
    card.cbArrows = cbArrows

    local cbHideBtns = MakeCheck("hideChatButtons")
    cbHideBtns:SetPoint("LEFT", cbArrows, "LEFT", 285, 0)
    card.cbHideBtns = cbHideBtns

    local cbSticky = MakeCheck("stickyChannels")
    cbSticky:SetPoint("TOPLEFT", cbArrows, "BOTTOMLEFT", 0, -2)
    card.cbSticky = cbSticky

    local cbFade = MakeCheck("fadeMessages")
    cbFade:SetPoint("LEFT", cbSticky, "LEFT", 285, 0)
    card.cbFade = cbFade

    local editPosLabel = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    editPosLabel:SetPoint("TOPLEFT", cbSticky, "BOTTOMLEFT", 4, -12)
    card.editPosLabel = editPosLabel

    local editPosChoice = UI.CreateSegmentedChoice(
        card,
        {
            { value = "bottom", labelKey = "IFACE_CHAT_EDITBOX_BOTTOM" },
            { value = "top", labelKey = "IFACE_CHAT_EDITBOX_TOP" },
        },
        95,
        function()
            local cfg = GetConfig()
            return (cfg and cfg.editBoxPosition) or "bottom"
        end,
        function(val)
            local cfg = GetConfig()
            if cfg then
                cfg.editBoxPosition = val
                ChatMod:ApplySettings()
            end
        end
    )
    editPosChoice:SetPoint("LEFT", editPosLabel, "RIGHT", 10, 0)
    card.editPosChoice = editPosChoice

    local slFontSize = UI.CreateSlider(card, 10, 20, 1, function(v)
        return string.format("%d px", math.floor(v + 0.5))
    end, function()
        local cfg = GetConfig()
        return (cfg and cfg.fontSize) or 13
    end, function(val)
        local cfg = GetConfig()
        if cfg then
            cfg.fontSize = math.floor(val + 0.5)
            ChatMod:ApplySettings()
        end
    end)
    slFontSize:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -228)
    card.slFontSize = slFontSize

    card.Refresh = function(cardFrame)
        local L = ns.L
        cardFrame.title:SetText(L.IFACE_CHAT_TITLE)
        cardFrame.desc:SetText(L.IFACE_CHAT_DESC)

        cardFrame.cbEnable.labelText:SetText(L.IFACE_CHAT_ENABLE)
        cardFrame.cbEnable:RefreshValue()
        cardFrame.cbTimestamps.labelText:SetText(L.IFACE_CHAT_TIMESTAMPS)
        cardFrame.cbTimestamps:RefreshValue()
        cardFrame.cbClassColors.labelText:SetText(L.IFACE_CHAT_CLASS_COLORS)
        cardFrame.cbClassColors:RefreshValue()
        cardFrame.cbShort.labelText:SetText(L.IFACE_CHAT_SHORT_CHANNELS)
        cardFrame.cbShort:RefreshValue()
        cardFrame.cbUrls.labelText:SetText(L.IFACE_CHAT_URLS)
        cardFrame.cbUrls:RefreshValue()
        cardFrame.cbCopyBtn.labelText:SetText(L.IFACE_CHAT_COPY_BTN)
        cardFrame.cbCopyBtn:RefreshValue()
        cardFrame.cbWheel.labelText:SetText(L.IFACE_CHAT_WHEEL)
        cardFrame.cbWheel:RefreshValue()
        cardFrame.cbArrows.labelText:SetText(L.IFACE_CHAT_ALT_ARROWS)
        cardFrame.cbArrows:RefreshValue()
        cardFrame.cbHideBtns.labelText:SetText(L.IFACE_CHAT_HIDE_BUTTONS)
        cardFrame.cbHideBtns:RefreshValue()
        cardFrame.cbSticky.labelText:SetText(L.IFACE_CHAT_STICKY)
        cardFrame.cbSticky:RefreshValue()
        cardFrame.cbFade.labelText:SetText(L.IFACE_CHAT_FADE)
        cardFrame.cbFade:RefreshValue()

        cardFrame.editPosLabel:SetText(L.IFACE_CHAT_EDITBOX_POS .. ":")
        cardFrame.editPosChoice:RefreshValue()
        cardFrame.slFontSize.titleText:SetText(L.IFACE_CHAT_FONT_SIZE)
        cardFrame.slFontSize:RefreshValue()
    end

    return card
end

ns:RegisterModule("chat", ChatMod)
