local _, ns = ...

local Access = {}
ns.Access = Access

ns.ACCESS_LEVEL = {
    USER = "user",
    OWNER = "owner",
}

local changeListeners = {}

---Returns true when owner/developer tooling is active.
---Regular CurseForge users default to USER mode; OWNER is active on local dev builds
---(unless User Preview is enabled) or once unlocked via the hidden `/gloren dev on` command.
---@return boolean
function ns:IsOwner()
    local accessCfg = self.db and self.db.access
    if accessCfg then
        if accessCfg.forceUserPreview then
            return false
        end
        if accessCfg.ownerEnabled then
            return true
        end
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
        self:Print(
            "|cff00ff99Owner/Developer mode ENABLED.|r Diagnostics unlocked (/gloren diag). "
                .. "Type /reload to refresh Options."
        )
    else
        self:Print(
            "|cffffcc00User mode ENABLED.|r Technical tools hidden (public preview). "
                .. "Type /reload to refresh Options."
        )
    end
end
