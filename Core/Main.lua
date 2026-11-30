local ADDON_NAME, ns = ...

local function PrintOwnerStatus()
    local s = ns.Diagnostics and ns.Diagnostics.auditSummary or { ok = 0, total = 0, warn = 0, fail = 0 }
    local errCount = (ns.diagLog and ns.diagLog.errors) and #ns.diagLog.errors or 0
    local taintCount = (ns.diagLog and ns.diagLog.taints) and #ns.diagLog.taints or 0

    ns:Print(
        string.format(
            "v%s [%s] | Lang: %s | Client: %s (build %s, if:%d, baseline:%d)",
            ns.version,
            ns:GetAccessLevel():upper(),
            ns:GetLocale(),
            ns.client.version,
            ns.client.build,
            ns.client.interface,
            ns.EXPECTED_INTERFACE
        )
    )
    ns:Print(
        string.format(
            "Audit: %d/%d OK (%dW/%dF) | Errors: %d | Taints: %d | Metrics: %s",
            s.ok,
            s.total,
            s.warn,
            s.fail,
            errCount,
            taintCount,
            tostring(ns.Metrics and ns.Metrics:IsRecording() or false)
        )
    )
end

local function PrintHelp()
    if ns:IsOwner() then
        ns:Print(ns.L.CHAT_HELP_OWNER)
    else
        ns:Print(ns.L.CHAT_HELP_USER)
    end
end

local function HandleSlashCommand(input)
    local trimmed = (input or ""):match("^%s*(.-)%s*$")
    local cmd, arg = trimmed:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    arg = (arg or ""):lower()

    -- Hidden access-tier switch (not advertised to regular users)
    if cmd == "dev" or cmd == "owner" then
        if arg == "on" or arg == "enable" or arg == "1" then
            ns:SetOwnerMode(true)
        elseif arg == "off" or arg == "disable" or arg == "preview" or arg == "user" or arg == "0" then
            ns:SetOwnerMode(false)
        else
            ns:SetOwnerMode(not ns:IsOwner())
        end
        return
    end

    -- Public user commands
    if cmd == "" or cmd == "config" or cmd == "options" then
        ns:ToggleMainWindow()
        return
    elseif cmd == "minimap" then
        if ns.db and ns.db.minimap then
            ns.db.minimap.show = not ns.db.minimap.show
            ns:UpdateMinimapButtonVisibility()
            ns:RefreshMainWindow()
        end
        return
    elseif cmd == "lang" or cmd == "language" then
        if arg == "uk" or arg == "ua" or arg == "ukua" then
            ns:SetLocale("ukUA")
        elseif arg == "en" or arg == "enus" then
            ns:SetLocale("enUS")
        else
            ns:SetLocale(ns:GetLocale() == "enUS" and "ukUA" or "enUS")
        end
        return
    elseif cmd == "reset" then
        ns:ResetDatabase()
        return
    elseif cmd == "help" then
        PrintHelp()
        return
    end

    -- Owner-only diagnostic & telemetry commands
    if not ns:IsOwner() then
        PrintHelp()
        return
    end

    if cmd == "diag" or cmd == "diagnostics" or cmd == "log" then
        ns:OpenDiagnosticsWindow(cmd == "log" and "log" or "report")
    elseif cmd == "audit" or cmd == "selftest" then
        if ns.Diagnostics then
            local s = ns.Diagnostics:RunAudit()
            ns:Print(string.format("API Audit: %d/%d OK, %d WARN, %d FAIL", s.ok, s.total, s.warn, s.fail))
            if s.fail > 0 or s.warn > 0 then
                ns:OpenDiagnosticsWindow("checks")
            end
        end
    elseif cmd == "status" then
        PrintOwnerStatus()
    elseif cmd == "metrics" or cmd == "snap" then
        if ns.Metrics then
            local snap = ns.Metrics:TakeSnapshot("slash")
            if snap then
                ns:Print(
                    string.format(
                        "Snapshot saved: Mem=%s KB | FPS=%s | Ping=%s/%s ms",
                        tostring(snap.memKB or "n/a"),
                        tostring(snap.fps or "n/a"),
                        tostring(snap.latencyHome or "n/a"),
                        tostring(snap.latencyWorld or "n/a")
                    )
                )
            else
                ns:Print("Metrics recording is currently disabled in Owner Diagnostics settings.")
            end
        end
        ns:OpenDiagnosticsWindow("metrics")
    elseif cmd == "debug" then
        if ns.db then
            ns.db.debug = not ns.db.debug
            ns:Print("Debug mode " .. (ns.db.debug and "ON" or "OFF"))
        end
    elseif cmd == "clearlog" then
        if ns.Diagnostics then
            ns.Diagnostics:ClearLogs()
            ns:Print(ns.L.DIAG_CLEARED)
            ns:RefreshMainWindow()
        end
    else
        PrintHelp()
    end
end

local function RegisterSlashCommands()
    SLASH_GLORENUI1 = "/glorenui"
    SLASH_GLORENUI2 = "/gloren"
    SlashCmdList.GLORENUI = HandleSlashCommand
end

local function TimedInit(name, fn)
    local t0 = debugprofilestop and debugprofilestop() or 0
    ns:SafeCall("Boot", name, fn)
    if debugprofilestop and ns.Metrics then
        ns.Metrics:MarkBoot(name, debugprofilestop() - t0)
    end
end

ns:RegisterEvent("ADDON_LOADED", function(self, _, loadedAddon)
    if loadedAddon ~= ADDON_NAME then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")

    TimedInit("Database", function()
        self:InitDatabase()
    end)
    TimedInit("Diagnostics", function()
        if self.Diagnostics then
            self.Diagnostics:Init()
        end
    end)
    TimedInit("MinimapButton", function()
        self:InitMinimapButton()
    end)
    TimedInit("Settings", function()
        self:InitSettings()
    end)

    for i = 1, #self.ModuleOrder do
        local key = self.ModuleOrder[i]
        local mod = self.Modules[key]
        if mod and mod.Init then
            TimedInit("Mod:" .. key, function()
                mod:Init()
            end)
        end
    end

    TimedInit("SlashCommands", RegisterSlashCommands)

    if debugprofilestop and self.Metrics then
        self.Metrics:MarkBoot("TotalLoad", debugprofilestop() - self.bootStartTime)
    end
    self:Debug("ADDON_LOADED complete.")
end)

ns:RegisterEvent("PLAYER_LOGIN", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    if self.charDB then
        self.charDB.lastSeenVersion = self.version
    end

    for i = 1, #self.ModuleOrder do
        local key = self.ModuleOrder[i]
        local mod = self.Modules[key]
        if mod and mod.OnPlayerLogin then
            self:SafeCall("Login", key, mod.OnPlayerLogin, mod)
        end
    end

    if self.Diagnostics then
        self.Diagnostics:OnPlayerLogin()
    end
    if self.Metrics then
        self.Metrics:StartSession()
    end

    if self.db and self.db.showWelcomeMessage then
        if self:IsOwner() then
            self:Print(string.format(self.L.CHAT_LOADED_OWNER, self.version, self.client.interface))
        else
            self:Print(string.format(self.L.CHAT_LOADED_USER, self.version))
        end
    end
end)

ns:RegisterEvent("PLAYER_LOGOUT", function(self)
    for i = 1, #self.ModuleOrder do
        local key = self.ModuleOrder[i]
        local mod = self.Modules[key]
        if mod and mod.OnPlayerLogout then
            self:SafeCall("Logout", key, mod.OnPlayerLogout, mod)
        end
    end
    if self.Metrics then
        self.Metrics:StopSession()
    end
end)
