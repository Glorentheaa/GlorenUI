local _, ns = ...

ns.Locales = {}
ns.DEFAULT_LOCALE = "enUS"
ns.SUPPORTED_LOCALES = {
    { code = "enUS", label = "English" },
    { code = "ukUA", label = "Українська" },
}

local localeListeners = {}

---Returns active addon locale code ("enUS" or "ukUA").
---@return string
function ns:GetLocale()
    local code = self.db and self.db.locale
    if code and self.Locales[code] then
        return code
    end
    return self.DEFAULT_LOCALE
end

---Switches the internal addon language live and notifies UI listeners.
---@param code string "enUS"|"ukUA"
---@return boolean changed
function ns:SetLocale(code)
    if not self.Locales[code] then
        return false
    end
    if self.db then
        self.db.locale = code
    end
    for i = 1, #localeListeners do
        self:SafeCall("Locale", "OnChange", localeListeners[i], code)
    end
    return true
end

---Registers a callback invoked when the addon language changes.
---@param fn fun(localeCode: string)
function ns:OnLocaleChanged(fn)
    localeListeners[#localeListeners + 1] = fn
end

-- Dynamic localization table: resolves active locale -> enUS fallback -> key string
ns.L = setmetatable({}, {
    __index = function(_, key)
        local active = ns.Locales[ns:GetLocale()]
        if active and active[key] ~= nil then
            return active[key]
        end
        local fallback = ns.Locales[ns.DEFAULT_LOCALE]
        if fallback and fallback[key] ~= nil then
            return fallback[key]
        end
        return tostring(key)
    end,
})
