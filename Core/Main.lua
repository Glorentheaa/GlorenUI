local ADDON_NAME, ns = ...

local function PrintStatus()
    ns:Print(
        string.format(
            "v%s | Client: %s (build %s, interface %d, projectID %s)",
            ns.version,
            ns.client.version,
            ns.client.build,
            ns.client.interface,
            tostring(ns.client.projectID)
        )
    )
    ns:Print(
        string.format(
            "Forever detected: %s | Secret Values API: %s | Debug: %s",
            tostring(ns.client.isForever),
            tostring(issecretvalue ~= nil),
            tostring(ns.db and ns.db.debug or false)
        )
    )
end

local function HandleSlashCommand(input)
    local cmd = (input or ""):match("^%s*(%S*)"):lower()

    if cmd == "" or cmd == "config" or cmd == "options" then
        ns:OpenSettings()
    elseif cmd == "status" then
        PrintStatus()
    elseif cmd == "debug" then
        if ns.db then
            ns.db.debug = not ns.db.debug
            ns:Print("Debug mode " .. (ns.db.debug and "ON" or "OFF"))
        end
    elseif cmd == "reset" then
        ns:ResetDatabase()
    else
        ns:Print("Commands: /gloren [config | status | debug | reset]")
    end
end

local function RegisterSlashCommands()
    SLASH_GLORENUI1 = "/gloren"
    SLASH_GLORENUI2 = "/glorenui"
    SlashCmdList.GLORENUI = HandleSlashCommand
end

ns:RegisterEvent("ADDON_LOADED", function(self, _, loadedAddon)
    if loadedAddon ~= ADDON_NAME then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")
    self:InitDatabase()
    self:InitSettings()
    RegisterSlashCommands()
    self:Debug("ADDON_LOADED complete.")
end)

ns:RegisterEvent("PLAYER_LOGIN", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    if self.charDB then
        self.charDB.lastSeenVersion = self.version
    end
    if self.db and self.db.showWelcomeMessage then
        self:Print(
            string.format(
                "v%s loaded for WoW: Forever (Interface %d). Type /gloren for options.",
                self.version,
                self.client.interface
            )
        )
    end
end)
