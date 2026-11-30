local _, ns = ...

local Access = {}
ns.Access = Access

ns.ACCESS_LEVEL = {
    USER = "user",
    OWNER = "owner",
}

-- Recognized developer character names (unlocks Owner Diagnostics & Log automatically unless User Preview is active)
local OWNER_CHARACTERS = {
    Glorenthea = true,
}

local changeListeners = {}

local function IsOwnerCharacter()
    if not UnitName then
        return false
    end
    local ok, name = pcall(UnitName, "player")
    if not ok or type(name) ~= "string" or ns.IsSecret(name) then
        return false
    end
    return OWNER_CHARACTERS[name] == true
end

---Returns true when owner/developer tooling is active.
---Regular CurseForge users default to USER mode; OWNER is active automatically for Glorenthea,
---on local dev builds, or once unlocked via the hidden `/glorenui dev on` command
---(unless User Preview mode is explicitly enabled).
---@return boolean
function ns:IsOwner()
    local accessCfg = self.db and self.db.access
    if accessCfg and accessCfg.forceUserPreview then
        return false
    end
    if accessCfg and accessCfg.ownerEnabled then
        return true
    end
    if IsOwnerCharacter() then
        return true
    end
    return self.isDevBuild == true
end

---Returns the current access level ("owner" or "user").
---@return string
function ns:GetAccessLevel()
    return self:IsOwner() and self.ACCESS_LEVEL.OWNER or self.ACCESS_LEVEL.USER
end

---Registers a callback invoked when the access level changes.
---@param fn fun(isOwner: boolean)
function Access:OnChange(fn)
    changeListeners[#changeListeners + 1] = fn
end

---Switches between OWNER (developer/diagnostics visible) and USER (clean public UI) mode.
---@param enabled boolean
function ns:SetOwnerMode(enabled)
    if not self.db or not self.db.access then
        return
    end
    local wantOwner = enabled and true or false
    self.db.access.ownerEnabled = wantOwner
    self.db.access.forceUserPreview = not wantOwner

    for i = 1, #changeListeners do
        self:SafeCall("Access", "OnChange", changeListeners[i], wantOwner)
    end

    if wantOwner then
        self:Print(self.L.CHAT_OWNER_ON)
    else
        self:Print(self.L.CHAT_OWNER_OFF)
    end
end
