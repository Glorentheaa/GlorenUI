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

-- Module & option-page registries
ns.Modules = {}
ns.ModuleOrder = {}
ns.ModuleOptions = {}

local minimapListeners = {}

---Registers a feature module so Core/Main manages its Init/Login/Logout/Refresh lifecycle.
---@param key string
---@param mod table
function ns:RegisterModule(key, mod)
    if not self.Modules[key] then
        self.ModuleOrder[#self.ModuleOrder + 1] = key
    end
    self.Modules[key] = mod
end

---Registers a custom settings page builder for a navigation section.
---@param sectionKey string
---@param buildFn fun(parent: Frame): Frame
function ns:RegisterModuleOptions(sectionKey, buildFn)
    self.ModuleOptions[sectionKey] = buildFn
end

---Returns true when GlorenUI globally and the specified module are enabled.
---@param moduleKey string
---@return boolean
function ns:IsModuleEnabled(moduleKey)
    if self.db and self.db.enabled == false then
        return false
    end
    local mods = self.db and self.db.modules
    if mods and mods[moduleKey] ~= nil then
        return mods[moduleKey].enabled ~= false
    end
    return true
end

---Notifies all registered modules to re-apply their live settings.
function ns:RefreshAllModules()
    for i = 1, #self.ModuleOrder do
        local key = self.ModuleOrder[i]
        local mod = self.Modules[key]
        if mod and mod.ApplySettings then
            self:SafeCall(key, "ApplySettings", mod.ApplySettings, mod)
        end
    end
end

---Subscribes to minimap shape or scale updates.
---@param fn fun()
function ns:OnMinimapChanged(fn)
    minimapListeners[#minimapListeners + 1] = fn
end

---Notifies minimap listeners (GlorenUI buttons, ButtonGroup, Whisper button) to re-snap.
function ns:NotifyMinimapChanged()
    for i = 1, #minimapListeners do
        self:SafeCall("Minimap", "OnChanged", minimapListeners[i])
    end
end

---Positions a frame along the Minimap perimeter (respecting Round vs Square shape).
---@param frame Frame
---@param angleDeg number
---@param extraOffset? number
function ns:PositionOnMinimapEdge(frame, angleDeg, extraOffset)
    if not frame or not Minimap then
        return
    end
    local rad = math.rad(angleDeg or 220)
    local offset = extraOffset or 8
    local halfW = ((Minimap:GetWidth() or 140) / 2) + offset
    local halfH = ((Minimap:GetHeight() or 140) / 2) + offset
    local shape = GetMinimapShape and GetMinimapShape() or "ROUND"

    local x, y
    if shape == "SQUARE" then
        local dx, dy = math.cos(rad), math.sin(rad)
        local maxComp = math.max(math.abs(dx), math.abs(dy))
        if maxComp < 0.0001 then
            maxComp = 1
        end
        x = (dx / maxComp) * halfW
        y = (dy / maxComp) * halfH
    else
        x = math.cos(rad) * halfW
        y = math.sin(rad) * halfH
    end

    frame:ClearAllPoints()
    frame:SetPoint("CENTER", Minimap, "CENTER", x, y)
end
