local _, ns = ...

local ACCOUNT_DEFAULTS = {
    enabled = true,
    debug = false,
    showWelcomeMessage = true,
}

local CHAR_DEFAULTS = {
    lastSeenVersion = "",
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

    ApplyDefaults(GlorenUIDB, ACCOUNT_DEFAULTS)
    ApplyDefaults(GlorenUICharDB, CHAR_DEFAULTS)

    self.db = GlorenUIDB
    self.charDB = GlorenUICharDB
end

function ns:ResetDatabase()
    if type(GlorenUIDB) == "table" then
        wipe(GlorenUIDB)
    else
        GlorenUIDB = {}
    end
    ApplyDefaults(GlorenUIDB, ACCOUNT_DEFAULTS)
    self.db = GlorenUIDB
    self:Print("Settings reset to defaults.")
end
