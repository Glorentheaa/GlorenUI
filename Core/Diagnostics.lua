local ADDON_NAME, ns = ...

local Diagnostics = {
    checks = {},
    auditResults = {},
    auditSummary = { total = 0, ok = 0, warn = 0, fail = 0 },
    updateDetected = false,
    updateSummary = nil,
    interfaceMismatch = false,
    notifiedErrors = {},
    externalTaintCount = 0,
}
ns.Diagnostics = Diagnostics

local function TrimList(list, maxLen)
    while #list > maxLen do
        table.remove(list, 1)
    end
end

local function SafeZoneName()
    local zone = GetZoneText and ns.SafeValue(GetZoneText(), "") or ""
    if zone == "" and GetRealZoneText then
        zone = ns.SafeValue(GetRealZoneText(), "Unknown")
    end
    return zone ~= "" and zone or "Unknown"
end

local function SafeInCombat()
    return InCombatLockdown and InCombatLockdown() and true or false
end

local function SafeInstanceInfo()
    if not IsInInstance then
        return false, "none"
    end
    local ok, inInst, instType = pcall(IsInInstance)
    if ok then
        return inInst and true or false, tostring(instType or "none")
    end
    return false, "unknown"
end

---Writes a structured entry to the persistent GlorenUIDiagLog ring buffer.
---@param level string "INFO"|"WARN"|"ERROR"|"TAINT"|"UPDATE"|"METRIC"
---@param moduleName string
---@param message string
---@param data? table
function Diagnostics:Log(level, moduleName, message, data)
    local store = ns.diagLog
    if not store or type(store.logs) ~= "table" then
        return
    end
    local maxEntries = (ns.db and ns.db.diagnostics and ns.db.diagnostics.maxLogEntries) or 400
    store.logs[#store.logs + 1] = {
        ts = ns.Timestamp(),
        level = tostring(level or "INFO"),
        module = tostring(moduleName or "Core"),
        msg = tostring(message or ""),
        build = ns.client.build,
        combat = SafeInCombat(),
        data = data,
    }
    TrimList(store.logs, maxEntries)
end

---Registers a health/compatibility check executed on WoW updates and manual audits.
---@param moduleName string
---@param checkName string
---@param fn fun(): string, string?  -- returns ("OK"|"WARN"|"FAIL", detail)
---@param critical? boolean
function Diagnostics:RegisterCheck(moduleName, checkName, fn, critical)
    self.checks[#self.checks + 1] = {
        module = moduleName,
        name = checkName,
        fn = fn,
        critical = critical ~= false,
    }
end

local function CheckGlobal(name, expectedType)
    return function()
        local val = _G[name]
        if val == nil then
            return "FAIL", "missing global '" .. name .. "'"
        end
        if expectedType and type(val) ~= expectedType then
            return "FAIL", string.format("expected %s, got %s", expectedType, type(val))
        end
        return "OK"
    end
end

local function CheckMember(tblName, memberName, expectedType)
    return function()
        local tbl = _G[tblName]
        if type(tbl) ~= "table" then
            return "FAIL", "missing namespace '" .. tblName .. "'"
        end
        local member = tbl[memberName]
        if member == nil then
            return "FAIL", string.format("missing %s.%s", tblName, memberName)
        end
        if expectedType and type(member) ~= expectedType then
            return "FAIL", string.format("%s.%s expected %s, got %s", tblName, memberName, expectedType, type(member))
        end
        return "OK"
    end
end

local function CheckTemplate(templateName)
    return function()
        if not (C_XMLUtil and C_XMLUtil.GetTemplateInfo) then
            return "WARN", "C_XMLUtil.GetTemplateInfo unavailable"
        end
        local ok, info = pcall(C_XMLUtil.GetTemplateInfo, templateName)
        if not ok or not info then
            return "FAIL", "XML template missing: " .. templateName
        end
        return "OK"
    end
end

function Diagnostics:RegisterBuiltInChecks()
    -- Core & Client
    self:RegisterCheck("Client", "WoW Forever Interface (16xxx)", function()
        if not ns.client.isForever then
            return "FAIL", "Unexpected non-Forever interface: " .. tostring(ns.client.interface)
        end
        if ns.client.interface ~= ns.EXPECTED_INTERFACE then
            return "WARN",
                string.format(
                    "Client interface %d differs from GlorenUI baseline %d — review API changes & bump .toc",
                    ns.client.interface,
                    ns.EXPECTED_INTERFACE
                )
        end
        return "OK", string.format("build %s (interface %d)", ns.client.build, ns.client.interface)
    end, true)

    self:RegisterCheck("Core", "C_AddOns.GetAddOnMetadata", CheckMember("C_AddOns", "GetAddOnMetadata", "function"))
    self:RegisterCheck("Core", "C_Timer.After", CheckMember("C_Timer", "After", "function"))
    self:RegisterCheck("Core", "CreateFrame", CheckGlobal("CreateFrame", "function"))
    self:RegisterCheck("Core", "InCombatLockdown", CheckGlobal("InCombatLockdown", "function"))

    -- Forever / 12.0 Secret Values & Traits
    self:RegisterCheck("Forever12", "issecretvalue", CheckGlobal("issecretvalue", "function"))
    self:RegisterCheck("Forever12", "issecrettable", CheckGlobal("issecrettable", "function"))
    self:RegisterCheck("Forever12", "C_Secrets", CheckGlobal("C_Secrets", "table"))
    self:RegisterCheck("Forever12", "C_RestrictedActions", CheckGlobal("C_RestrictedActions", "table"))
    self:RegisterCheck("Forever12", "C_Traits", CheckGlobal("C_Traits", "table"))

    -- Blizzard Settings API
    self:RegisterCheck(
        "Settings",
        "Settings.RegisterCanvasLayoutCategory",
        CheckMember("Settings", "RegisterCanvasLayoutCategory", "function")
    )
    self:RegisterCheck(
        "Settings",
        "Settings.RegisterCanvasLayoutSubcategory",
        CheckMember("Settings", "RegisterCanvasLayoutSubcategory", "function")
    )
    self:RegisterCheck(
        "Settings",
        "Settings.RegisterAddOnCategory",
        CheckMember("Settings", "RegisterAddOnCategory", "function")
    )
    self:RegisterCheck("Settings", "Settings.OpenToCategory", CheckMember("Settings", "OpenToCategory", "function"))

    -- XML Templates required for UI & Secure Frames
    self:RegisterCheck("Templates", "ButtonFrameTemplate", CheckTemplate("ButtonFrameTemplate"))
    self:RegisterCheck("Templates", "InsetFrameTemplate", CheckTemplate("InsetFrameTemplate"))
    self:RegisterCheck("Templates", "UICheckButtonTemplate", CheckTemplate("UICheckButtonTemplate"))
    self:RegisterCheck("Templates", "UIPanelButtonTemplate", CheckTemplate("UIPanelButtonTemplate"))
    self:RegisterCheck("Templates", "UIPanelScrollFrameTemplate", CheckTemplate("UIPanelScrollFrameTemplate"))
    self:RegisterCheck("Templates", "BackdropTemplate", CheckTemplate("BackdropTemplate"))
    self:RegisterCheck("Templates", "SecureHandlerBaseTemplate", CheckTemplate("SecureHandlerBaseTemplate"))
    self:RegisterCheck("Templates", "SecureActionButtonTemplate", CheckTemplate("SecureActionButtonTemplate"))

    -- Planned GlorenUI Modules API Readiness
    self:RegisterCheck("ActionBars", "C_ActionBar", CheckGlobal("C_ActionBar", "table"))
    self:RegisterCheck("ActionBars", "C_Spell", CheckGlobal("C_Spell", "table"))
    self:RegisterCheck("ActionBars", "RegisterStateDriver", CheckGlobal("RegisterStateDriver", "function"))
    self:RegisterCheck("ClickCast", "C_ClickBindings", CheckGlobal("C_ClickBindings", "table"))
    self:RegisterCheck("UnitFrames", "C_NamePlate", CheckGlobal("C_NamePlate", "table"))
    self:RegisterCheck("UnitFrames", "C_UnitAuras", CheckGlobal("C_UnitAuras", "table"))
    self:RegisterCheck("Map", "C_Map", CheckGlobal("C_Map", "table"))
    self:RegisterCheck("Map", "WorldMapFrame", CheckGlobal("WorldMapFrame", "table"))
    self:RegisterCheck("Map", "Minimap", CheckGlobal("Minimap", "table"))
    self:RegisterCheck("Chat", "C_ChatInfo", CheckGlobal("C_ChatInfo", "table"))
    self:RegisterCheck("Chat", "ChatFrame1", CheckGlobal("ChatFrame1", "table"))

    -- Profiling & Dev Environment
    self:RegisterCheck("Profiler", "C_AddOnProfiler", function()
        if not (C_AddOnProfiler and C_AddOnProfiler.IsEnabled) then
            return "WARN", "C_AddOnProfiler unavailable"
        end
        local ok, enabled = pcall(C_AddOnProfiler.IsEnabled)
        if not ok or not enabled then
            return "WARN", "C_AddOnProfiler disabled"
        end
        return "OK", "native CPU profiler active"
    end, false)

    self:RegisterCheck("DevEnv", "scriptErrors CVar", function()
        if not (C_CVar and C_CVar.GetCVarBool) then
            return "WARN", "C_CVar unavailable"
        end
        local enabled = C_CVar.GetCVarBool("scriptErrors")
        if not enabled then
            return "WARN", "scriptErrors is 0 (run '/console scriptErrors 1' while testing)"
        end
        return "OK", "scriptErrors=1"
    end, false)
end

---Runs all registered API/compatibility checks and stores results.
---@return table summary
function Diagnostics:RunAudit()
    local results = {}
    local summary = { total = 0, ok = 0, warn = 0, fail = 0 }

    for i = 1, #self.checks do
        local chk = self.checks[i]
        local ok, status, detail = pcall(chk.fn)
        if not ok then
            detail = "check threw error: " .. tostring(status)
            status = "FAIL"
        end
        status = status or "FAIL"
        if status == "FAIL" and not chk.critical then
            status = "WARN"
        end

        summary.total = summary.total + 1
        if status == "OK" then
            summary.ok = summary.ok + 1
        elseif status == "WARN" then
            summary.warn = summary.warn + 1
        else
            summary.fail = summary.fail + 1
        end

        results[#results + 1] = {
            module = chk.module,
            name = chk.name,
            status = status,
            detail = detail or "",
        }
    end

    self.auditResults = results
    self.auditSummary = summary

    local level = summary.fail > 0 and "ERROR" or (summary.warn > 0 and "WARN" or "INFO")
    self:Log(
        level,
        "Audit",
        string.format("API Audit: %d/%d OK, %d WARN, %d FAIL", summary.ok, summary.total, summary.warn, summary.fail)
    )
    return summary
end

---Detects WoW Forever client build or interface updates between sessions.
function Diagnostics:CheckClientUpdate()
    local store = ns.diagLog
    if not store then
        return
    end

    local cur = {
        version = ns.client.version,
        build = ns.client.build,
        buildDate = ns.client.buildDate,
        interface = ns.client.interface,
        projectID = ns.client.projectID,
        seenAt = ns.Timestamp(),
    }

    self.interfaceMismatch = (cur.interface ~= ns.EXPECTED_INTERFACE)
    local prev = store.lastClient

    if
        type(prev) == "table"
        and (prev.build ~= cur.build or prev.interface ~= cur.interface or prev.version ~= cur.version)
    then
        self.updateDetected = true
        self.updateSummary = string.format(
            "WoW updated: %s.%s (if:%s) -> %s.%s (if:%s)",
            tostring(prev.version),
            tostring(prev.build),
            tostring(prev.interface),
            tostring(cur.version),
            tostring(cur.build),
            tostring(cur.interface)
        )
        store.updateHistory[#store.updateHistory + 1] = {
            ts = cur.seenAt,
            fromVersion = prev.version,
            fromBuild = prev.build,
            fromInterface = prev.interface,
            toVersion = cur.version,
            toBuild = cur.build,
            toInterface = cur.interface,
            addonVersion = ns.version,
        }
        TrimList(store.updateHistory, 30)
        self:Log("UPDATE", "Watchdog", self.updateSummary)
    elseif self.interfaceMismatch then
        self.updateSummary =
            string.format("Interface mismatch: client=%d, GlorenUI baseline=%d", cur.interface, ns.EXPECTED_INTERFACE)
        self:Log("WARN", "Watchdog", self.updateSummary)
    end

    store.lastClient = cur
end

---Records a deduplicated Lua error captured inside GlorenUI.
---@param source string
---@param errMsg string
function Diagnostics:RecordError(source, errMsg)
    local store = ns.diagLog
    local msgStr = tostring(errMsg or "unknown error")
    local firstLine = msgStr:match("^([^\r\n]+)") or msgStr
    local key = tostring(source) .. "|" .. firstLine

    if store and type(store.errors) == "table" then
        local existing
        for i = 1, #store.errors do
            if store.errors[i].key == key then
                existing = store.errors[i]
                break
            end
        end

        local inInst, instType = SafeInstanceInfo()
        if existing then
            existing.count = (existing.count or 1) + 1
            existing.lastSeen = ns.Timestamp()
            existing.combat = SafeInCombat()
            existing.zone = SafeZoneName()
        else
            store.errors[#store.errors + 1] = {
                key = key,
                source = tostring(source),
                message = firstLine,
                stack = msgStr:sub(1, 1500),
                count = 1,
                firstSeen = ns.Timestamp(),
                lastSeen = ns.Timestamp(),
                addonVersion = ns.version,
                build = ns.client.build,
                interface = ns.client.interface,
                combat = SafeInCombat(),
                inInstance = inInst,
                instanceType = instType,
                zone = SafeZoneName(),
            }
            TrimList(store.errors, 100)
        end
    end

    self:Log("ERROR", tostring(source), firstLine)

    if not self.notifiedErrors[key] then
        self.notifiedErrors[key] = true
        if ns.db and ns.db.diagnostics and ns.db.diagnostics.alertOnIssues then
            ns:OwnerPrint(
                string.format("|cffff4444[ERROR]|r %s: %s (use /gloren diag)", tostring(source), firstLine:sub(1, 160))
            )
        end
    end
end

---Records a Blizzard protected-action / taint event caused by GlorenUI.
---@param eventName string
---@param blockedAction string
function Diagnostics:RecordTaint(eventName, blockedAction)
    local store = ns.diagLog
    local actionStr = tostring(blockedAction or "unknown")
    local inInst, instType = SafeInstanceInfo()

    if store and type(store.taints) == "table" then
        store.taints[#store.taints + 1] = {
            ts = ns.Timestamp(),
            event = eventName,
            action = actionStr,
            addonVersion = ns.version,
            build = ns.client.build,
            interface = ns.client.interface,
            combat = SafeInCombat(),
            inInstance = inInst,
            instanceType = instType,
            zone = SafeZoneName(),
        }
        TrimList(store.taints, 100)
    end

    self:Log("TAINT", eventName, actionStr)
    if ns.db and ns.db.diagnostics and ns.db.diagnostics.alertOnIssues then
        ns:OwnerPrint(
            string.format(
                "|cffff8800[TAINT:%s]|r GlorenUI blocked calling '%s' (combat=%s)",
                eventName,
                actionStr,
                tostring(SafeInCombat())
            )
        )
    end
end

function Diagnostics:ClearLogs()
    if not ns.diagLog then
        return
    end
    wipe(ns.diagLog.errors)
    wipe(ns.diagLog.taints)
    wipe(ns.diagLog.logs)
    wipe(ns.diagLog.sessions)
    wipe(self.notifiedErrors)
    self:Log("INFO", "Diagnostics", "Logs & metrics cleared by owner.")
end

---Builds a formatted plain-text / Markdown report ready to copy from the in-game Diagnostics window.
---@param section? string "report"|"checks"|"errors"|"log"|"metrics"
---@return string
function Diagnostics:BuildReport(section)
    section = section or "report"
    local lines = {}
    local function add(s)
        lines[#lines + 1] = s
    end

    if section == "report" or section == "checks" then
        add("=== GlorenUI Diagnostics Report ===")
        add(string.format("Timestamp: %s | Addon: v%s | Access: %s", ns.Timestamp(), ns.version, ns:GetAccessLevel()))
        add(
            string.format(
                "WoW Client: %s (build %s, interface %d, baseline %d, projectID %s)",
                ns.client.version,
                ns.client.build,
                ns.client.interface,
                ns.EXPECTED_INTERFACE,
                tostring(ns.client.projectID)
            )
        )
        if self.updateSummary then
            add("WATCHDOG ALERT: " .. self.updateSummary)
        end
        add(
            string.format(
                "API Audit: %d/%d OK | %d WARN | %d FAIL",
                self.auditSummary.ok,
                self.auditSummary.total,
                self.auditSummary.warn,
                self.auditSummary.fail
            )
        )
        add("")
        for i = 1, #self.auditResults do
            local r = self.auditResults[i]
            if section == "checks" or r.status ~= "OK" then
                local suffix = r.detail ~= "" and (" — " .. r.detail) or ""
                add(string.format("[%s] %s.%s%s", r.status, r.module, r.name, suffix))
            end
        end
        if section == "checks" then
            return table.concat(lines, "\n")
        end
        add("")
    end

    if section == "report" or section == "errors" then
        local errors = (ns.diagLog and ns.diagLog.errors) or {}
        local taints = (ns.diagLog and ns.diagLog.taints) or {}
        add(string.format("=== Errors (%d) & Taints (%d) ===", #errors, #taints))
        if #errors == 0 and #taints == 0 then
            add("No GlorenUI errors or taint blocks recorded.")
        else
            for i = #errors, math.max(1, #errors - 14), -1 do
                local e = errors[i]
                add(
                    string.format(
                        "[ERROR x%d] %s | %s | build %s | combat=%s | %s",
                        e.count or 1,
                        e.lastSeen or "",
                        e.source or "",
                        tostring(e.build or ""),
                        tostring(e.combat),
                        e.message or ""
                    )
                )
                if section == "errors" and e.stack then
                    add("  Stack: " .. e.stack:gsub("\n", "\n  "))
                end
            end
            for i = #taints, math.max(1, #taints - 14), -1 do
                local t = taints[i]
                add(
                    string.format(
                        "[TAINT] %s | %s -> %s | combat=%s | zone=%s",
                        t.ts or "",
                        t.event or "",
                        t.action or "",
                        tostring(t.combat),
                        t.zone or ""
                    )
                )
            end
        end
        if section == "errors" then
            return table.concat(lines, "\n")
        end
        add("")
    end

    if section == "report" or section == "metrics" then
        add("=== Owner Performance Metrics ===")
        if ns.Metrics and ns.Metrics.AppendReportLines then
            ns.Metrics:AppendReportLines(lines, section == "metrics")
        else
            add("Metrics module unavailable.")
        end
        if section == "metrics" then
            return table.concat(lines, "\n")
        end
        add("")
    end

    if section == "report" or section == "log" then
        local logs = (ns.diagLog and ns.diagLog.logs) or {}
        local limit = section == "log" and 80 or 20
        add(string.format("=== Recent Log Entries (showing last %d of %d) ===", math.min(limit, #logs), #logs))
        for i = math.max(1, #logs - limit + 1), #logs do
            local entry = logs[i]
            add(
                string.format(
                    "%s [%s] [%s] %s",
                    entry.ts or "",
                    entry.level or "INFO",
                    entry.module or "Core",
                    entry.msg or ""
                )
            )
        end
    end

    return table.concat(lines, "\n")
end

function Diagnostics:Init()
    self:RegisterBuiltInChecks()

    ns:RegisterSafeEvent("ADDON_ACTION_BLOCKED", function(_, eventName, addonName, blockedFunc)
        local safeAddon = ns.SafeValue(addonName, "")
        if safeAddon == ADDON_NAME then
            self:RecordTaint(eventName, ns.SafeValue(blockedFunc, "unknown"))
        else
            self.externalTaintCount = self.externalTaintCount + 1
        end
    end)

    ns:RegisterSafeEvent("ADDON_ACTION_FORBIDDEN", function(_, eventName, addonName, blockedFunc)
        local safeAddon = ns.SafeValue(addonName, "")
        if safeAddon == ADDON_NAME then
            self:RecordTaint(eventName, ns.SafeValue(blockedFunc, "unknown"))
        else
            self.externalTaintCount = self.externalTaintCount + 1
        end
    end)

    ns:RegisterSafeEvent("LUA_WARNING", function(_, _, warnType, warnText)
        local text = ns.SafeValue(warnText, "")
        if type(text) == "string" and text:find(ADDON_NAME, 1, true) then
            self:Log("WARN", "LUA_WARNING", string.format("[%s] %s", tostring(warnType), text))
        end
    end)
end

---Called on PLAYER_LOGIN to check for WoW updates and run startup audit.
function Diagnostics:OnPlayerLogin()
    self:CheckClientUpdate()
    local summary = self:RunAudit()

    if not ns:IsOwner() then
        return
    end

    local cfg = ns.db and ns.db.diagnostics
    if self.updateDetected and cfg and cfg.alertOnClientUpdate then
        ns:OwnerPrint("|cffffcc00[WATCHDOG]|r " .. tostring(self.updateSummary))
    end

    if summary.fail > 0 and cfg and cfg.alertOnIssues then
        ns:OwnerPrint(
            string.format(
                "|cffff4444[AUDIT FAILED]|r %d critical API issue(s) found on build %s! Type /gloren diag for details.",
                summary.fail,
                ns.client.build
            )
        )
    elseif self.interfaceMismatch and cfg and cfg.alertOnClientUpdate then
        ns:OwnerPrint(
            string.format(
                "|cffffcc00[WATCHDOG]|r Client Interface %d != GlorenUI baseline %d. Check /gloren diag.",
                ns.client.interface,
                ns.EXPECTED_INTERFACE
            )
        )
    end
end
