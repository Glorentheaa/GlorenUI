local _, ns = ...

local ACCOUNT_DEFAULTS = {
    enabled = true,
    locale = "enUS",
    debug = false,
    showWelcomeMessage = true,
    minimap = {
        show = true,
        angle = 220,
    },
    modules = {
        interface = {
            enabled = true,
            minimap = {
                shape = "round",
                scale = 1.0,
            },
            chat = {
                enabled = true,
                timestamps = true,
                timestampFormat = "%H:%M",
                classColors = true,
                shortChannels = true,
                urlLinks = true,
                copyChatButton = true,
                mouseWheelScroll = true,
                editBoxPosition = "bottom",
                editBoxAltArrows = true,
                hideChatButtons = false,
                fontSize = 13,
                fadeMessages = false,
                stickyChannels = true,
                tellTargetCommand = true,
                historyLines = 512,
            },
            whispers = {
                enabled = true,
                showMinimapButton = true,
                minimapAngle = 190,
                popupOnReceive = true,
                popupOnSend = true,
                suppressInCombat = true,
                hideFromMainChat = false,
                playSound = true,
                saveHistory = true,
                maxHistoryPerContact = 60,
                windowWidth = 420,
                windowHeight = 290,
            },
        },
        bars = { enabled = true },
        moveDrop = {
            enabled = true,
            rememberPositions = true,
            clampToScreen = true,
            positions = {},
        },
        buttonGroup = {
            enabled = true,
            anchorAngle = 155,
            columns = 4,
            buttonSize = 32,
            order = {},
            detached = {},
        },
        partyRaid = { enabled = true },
        nameplates = { enabled = true },
        bags = {
            enabled = true,
            viewMode = "category",
            columns = 10,
            iconSize = 37,
            showItemLevel = true,
            showQualityBorder = true,
            showJunkIcon = true,
            showEmptySlots = true,
            showBagBar = false,
        },
        auction = { enabled = true },
    },
    whisperHistory = {},
    access = {
        ownerEnabled = false,
        forceUserPreview = false,
    },
    diagnostics = {
        alertOnClientUpdate = true,
        alertOnIssues = true,
        metricsEnabled = true,
        snapshotIntervalSec = 60,
        maxLogEntries = 400,
        maxSessions = 15,
    },
}

local CHAR_DEFAULTS = {
    lastSeenVersion = "",
}

local DIAG_LOG_DEFAULTS = {
    schemaVersion = 1,
    lastClient = nil,
    updateHistory = {},
    errors = {},
    taints = {},
    logs = {},
    sessions = {},
}

---@param target table
---@param defaults table
local function ApplyDefaults(target, defaults)
    for key, defaultValue in pairs(defaults) do
        if type(defaultValue) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end
            ApplyDefaults(target[key], defaultValue)
        elseif target[key] == nil then
            target[key] = defaultValue
        end
    end
end

function ns:InitDatabase()
    if type(GlorenUIDB) ~= "table" then
        GlorenUIDB = {}
    end
    if type(GlorenUICharDB) ~= "table" then
        GlorenUICharDB = {}
    end
    if type(GlorenUIDiagLog) ~= "table" then
        GlorenUIDiagLog = {}
    end

    ApplyDefaults(GlorenUIDB, ACCOUNT_DEFAULTS)
    ApplyDefaults(GlorenUICharDB, CHAR_DEFAULTS)
    ApplyDefaults(GlorenUIDiagLog, DIAG_LOG_DEFAULTS)

    self.db = GlorenUIDB
    self.charDB = GlorenUICharDB
    self.diagLog = GlorenUIDiagLog
end

function ns:ResetDatabase()
    local keepOwner = self.db and self.db.access and self.db.access.ownerEnabled or false
    local keepPreview = self.db and self.db.access and self.db.access.forceUserPreview or false

    if type(GlorenUIDB) == "table" then
        wipe(GlorenUIDB)
    else
        GlorenUIDB = {}
    end
    ApplyDefaults(GlorenUIDB, ACCOUNT_DEFAULTS)

    GlorenUIDB.access.ownerEnabled = keepOwner
    GlorenUIDB.access.forceUserPreview = keepPreview

    self.db = GlorenUIDB
    self:Print(self.L.OVERVIEW_RESET_DONE)
    if self.RefreshAllModules then
        self:RefreshAllModules()
    end
    if self.RefreshAllUI then
        self:RefreshAllUI()
    end
end
