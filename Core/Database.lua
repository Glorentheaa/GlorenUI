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
        interface = { enabled = true },
        bars = { enabled = true },
        moveDrop = { enabled = true },
        buttonGroup = { enabled = true },
        partyRaid = { enabled = true },
        nameplates = { enabled = true },
        bags = { enabled = true },
        auction = { enabled = true },
    },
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
    if self.RefreshAllUI then
        self:RefreshAllUI()
    end
end
