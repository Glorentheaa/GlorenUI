local ADDON_NAME, ns = ...

---@class GlorenUINamespace
ns.name = ADDON_NAME
ns.prefix = "|cff33ccff[GlorenUI]|r "
ns.EXPECTED_INTERFACE = 16001
ns.bootStartTime = debugprofilestop and debugprofilestop() or 0

local rawVersion = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "dev"
if rawVersion == "@project-version@" or rawVersion == "" then
    rawVersion = "dev"
end
ns.version = rawVersion
ns.isDevBuild = (rawVersion == "dev")

local clientVersion, buildNumber, buildDate, interfaceVersion = GetBuildInfo()
ns.client = {
    version = clientVersion or "unknown",
    build = tostring(buildNumber or "unknown"),
    buildDate = buildDate or "unknown",
    interface = tonumber(interfaceVersion) or 0,
    isForever = (tonumber(interfaceVersion) or 0) >= 16000 and (tonumber(interfaceVersion) or 0) < 20000,
    projectID = WOW_PROJECT_ID,
}

---Returns true if the given value or table is protected by the 12.0/Forever Secret Values system.
---@param value any
---@return boolean
function ns.IsSecret(value)
    if issecretvalue and issecretvalue(value) then
        return true
    end
    if type(value) == "table" and issecrettable and issecrettable(value) then
        return true
    end
    return false
end

---Returns value if readable, or fallback if nil or secret.
---@generic T
---@param value T
---@param fallback T
---@return T
function ns.SafeValue(value, fallback)
    if value == nil or ns.IsSecret(value) then
        return fallback
    end
    return value
end

---Returns current wall-clock timestamp formatted for logs.
---@return string
function ns.Timestamp()
    if date then
        local ok, stamp = pcall(date, "%Y-%m-%d %H:%M:%S")
        if ok and type(stamp) == "string" then
            return stamp
        end
    end
    return "0000-00-00 00:00:00"
end

---Prints a formatted message to the default chat frame.
---@param msg string
function ns:Print(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(self.prefix .. tostring(msg))
    end
end

---Prints an owner-only diagnostic or alert message.
---@param msg string
function ns:OwnerPrint(msg)
    if self.IsOwner and self:IsOwner() then
        self:Print(msg)
    end
end

---Prints a message only when owner mode and debug logging are enabled.
---@param msg string
function ns:Debug(msg)
    if self.IsOwner and self:IsOwner() and self.db and self.db.debug then
        self:Print("|cffffcc00[DEBUG]|r " .. tostring(msg))
    end
end

-- Expose namespace globally for console inspection (/dump GlorenUI) and integrations
GlorenUI = ns
