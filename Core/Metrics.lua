local ADDON_NAME, ns = ...

local Metrics = {
    bootTimings = {},
    eventStats = {},
    currentSession = nil,
    ticker = nil,
}
ns.Metrics = Metrics

local PROFILER_KEYS = {
    "SessionAverageTime",
    "RecentAverageTime",
    "PeakTime",
    "EncounterAverageTime",
    "CountTimeOver1Ms",
    "CountTimeOver5Ms",
    "CountTimeOver10Ms",
}

local function Round(val, decimals)
    if type(val) ~= "number" then
        return nil
    end
    local mult = 10 ^ (decimals or 2)
    return math.floor(val * mult + 0.5) / mult
end

local function TrimList(list, maxLen)
    while #list > maxLen do
        table.remove(list, 1)
    end
end

---Returns true only when OWNER mode and metrics collection are both active.
---@return boolean
function Metrics:IsRecording()
    if not (ns.IsOwner and ns:IsOwner()) then
        return false
    end
    local cfg = ns.db and ns.db.diagnostics
    return cfg and cfg.metricsEnabled == true or false
end

---Records module initialization duration in milliseconds.
---@param moduleName string
---@param elapsedMs number
function Metrics:MarkBoot(moduleName, elapsedMs)
    self.bootTimings[moduleName] = Round(elapsedMs, 3)
end

---Records execution duration for an event or SafeCall handler.
---@param source string
---@param elapsedMs number
function Metrics:RecordEventSample(source, elapsedMs)
    local stat = self.eventStats[source]
    if not stat then
        stat = { count = 0, totalMs = 0, maxMs = 0 }
        self.eventStats[source] = stat
    end
    stat.count = stat.count + 1
    stat.totalMs = stat.totalMs + elapsedMs
    if elapsedMs > stat.maxMs then
        stat.maxMs = elapsedMs
    end
end

local function CollectProfilerMetrics()
    if not (C_AddOnProfiler and C_AddOnProfiler.IsEnabled and C_AddOnProfiler.GetAddOnMetric) then
        return nil
    end
    local okEnabled, enabled = pcall(C_AddOnProfiler.IsEnabled)
    if not okEnabled or not enabled then
        return nil
    end

    local enumTbl = Enum and Enum.AddOnProfilerMetric
    if type(enumTbl) ~= "table" then
        return nil
    end

    local result = {}
    local foundAny = false
    for i = 1, #PROFILER_KEYS do
        local key = PROFILER_KEYS[i]
        local enumVal = enumTbl[key]
        if enumVal ~= nil then
            local ok, val = pcall(C_AddOnProfiler.GetAddOnMetric, ADDON_NAME, enumVal)
            if ok and type(val) == "number" and not ns.IsSecret(val) then
                result[key] = Round(val, 4)
                foundAny = true
            end
        end
    end
    return foundAny and result or nil
end

local function CollectMemoryKB(allowUpdate)
    if not GetAddOnMemoryUsage then
        return nil
    end
    local inCombat = InCombatLockdown and InCombatLockdown()
    if allowUpdate and not inCombat and UpdateAddOnMemoryUsage then
        pcall(UpdateAddOnMemoryUsage)
    end
    local ok, kb = pcall(GetAddOnMemoryUsage, ADDON_NAME)
    if ok and type(kb) == "number" and not ns.IsSecret(kb) then
        return Round(kb, 1)
    end
    return nil
end

---Captures a lightweight performance/environment snapshot into the active owner session.
---@param reason? string
---@return table? snapshot
function Metrics:TakeSnapshot(reason)
    if not self:IsRecording() then
        return nil
    end
    if not self.currentSession then
        self:StartSession()
    end
    if not self.currentSession then
        return nil
    end

    local inCombat = InCombatLockdown and InCombatLockdown() and true or false
    local inInst, instType = false, "none"
    if IsInInstance then
        local okInst, flag, kind = pcall(IsInInstance)
        if okInst then
            inInst = flag and true or false
            instType = tostring(kind or "none")
        end
    end

    local fps = GetFramerate and Round(ns.SafeValue(GetFramerate(), 0), 1) or nil
    local latHome, latWorld
    if GetNetStats then
        local okNet, _, _, home, world = pcall(GetNetStats)
        if okNet then
            latHome = ns.SafeValue(home, nil)
            latWorld = ns.SafeValue(world, nil)
        end
    end

    local snapshot = {
        ts = ns.Timestamp(),
        reason = reason or "periodic",
        memKB = CollectMemoryKB(true),
        fps = fps,
        latencyHome = latHome,
        latencyWorld = latWorld,
        combat = inCombat,
        inInstance = inInst,
        instanceType = instType,
        profiler = CollectProfilerMetrics(),
    }

    local snaps = self.currentSession.snapshots
    snaps[#snaps + 1] = snapshot
    TrimList(snaps, 60)

    self.currentSession.eventSummary = self:GetTopEvents(12)
    self.currentSession.lastUpdatedAt = snapshot.ts
    return snapshot
end

---Returns top event/SafeCall sources sorted by total execution time.
---@param limit? number
---@return table[]
function Metrics:GetTopEvents(limit)
    limit = limit or 10
    local list = {}
    for source, stat in pairs(self.eventStats) do
        list[#list + 1] = {
            source = source,
            count = stat.count,
            totalMs = Round(stat.totalMs, 3),
            maxMs = Round(stat.maxMs, 3),
            avgMs = Round(stat.count > 0 and (stat.totalMs / stat.count) or 0, 3),
        }
    end
    table.sort(list, function(a, b)
        return (a.totalMs or 0) > (b.totalMs or 0)
    end)
    while #list > limit do
        table.remove(list)
    end
    return list
end

function Metrics:StartSession()
    if not self:IsRecording() or not ns.diagLog then
        return
    end
    if self.currentSession then
        return
    end

    local classFile = "UNKNOWN"
    if UnitClass then
        local okC, _, file = pcall(UnitClass, "player")
        if okC and file and not ns.IsSecret(file) then
            classFile = tostring(file)
        end
    end
    local level = UnitLevel and ns.SafeValue(UnitLevel("player"), 0) or 0
    local realm = GetRealmName and ns.SafeValue(GetRealmName(), "Unknown") or "Unknown"

    local session = {
        startedAt = ns.Timestamp(),
        lastUpdatedAt = ns.Timestamp(),
        addonVersion = ns.version,
        clientVersion = ns.client.version,
        build = ns.client.build,
        interface = ns.client.interface,
        class = classFile,
        level = level,
        realm = realm,
        bootMs = self.bootTimings,
        snapshots = {},
        eventSummary = {},
    }

    local sessions = ns.diagLog.sessions
    sessions[#sessions + 1] = session
    local maxSessions = (ns.db and ns.db.diagnostics and ns.db.diagnostics.maxSessions) or 15
    TrimList(sessions, maxSessions)
    self.currentSession = session

    self:TakeSnapshot("login")

    -- Start periodic lightweight out-of-combat sampler
    if not self.ticker and C_Timer and C_Timer.NewTicker then
        local interval = (ns.db and ns.db.diagnostics and ns.db.diagnostics.snapshotIntervalSec) or 60
        if interval < 15 then
            interval = 15
        end
        self.ticker = C_Timer.NewTicker(interval, function()
            if self:IsRecording() and not (InCombatLockdown and InCombatLockdown()) then
                self:TakeSnapshot("periodic")
            end
        end)
    end

    if ns.Diagnostics and ns.Diagnostics.Log then
        ns.Diagnostics:Log(
            "METRIC",
            "Metrics",
            string.format("Owner telemetry session started (%s Lv%s @ %s)", classFile, tostring(level), tostring(realm))
        )
    end
end

function Metrics:StopSession()
    if self.ticker and self.ticker.Cancel then
        self.ticker:Cancel()
        self.ticker = nil
    end
    if self.currentSession then
        self:TakeSnapshot("logout")
        self.currentSession.endedAt = ns.Timestamp()
    end
end

---Appends formatted metrics summary lines into a report table.
---@param lines string[]
---@param detailed? boolean
function Metrics:AppendReportLines(lines, detailed)
    local function add(s)
        lines[#lines + 1] = s
    end

    add(string.format("Recording active: %s (access=%s)", tostring(self:IsRecording()), ns:GetAccessLevel()))

    local bootParts = {}
    for modName, ms in pairs(self.bootTimings) do
        bootParts[#bootParts + 1] = string.format("%s=%.2fms", modName, ms)
    end
    table.sort(bootParts)
    if #bootParts > 0 then
        add("Boot timings: " .. table.concat(bootParts, ", "))
    end

    local latest
    if self.currentSession and #self.currentSession.snapshots > 0 then
        latest = self.currentSession.snapshots[#self.currentSession.snapshots]
    end

    if latest then
        add(
            string.format(
                "Latest snapshot (%s, %s): Mem=%s KB | FPS=%s | Ping=%s/%s ms | Instance=%s (%s)",
                tostring(latest.ts),
                tostring(latest.reason),
                tostring(latest.memKB or "n/a"),
                tostring(latest.fps or "n/a"),
                tostring(latest.latencyHome or "n/a"),
                tostring(latest.latencyWorld or "n/a"),
                tostring(latest.inInstance),
                tostring(latest.instanceType)
            )
        )
        if latest.profiler then
            local p = latest.profiler
            add(
                string.format(
                    "Native C_AddOnProfiler: avg=%sms | recent=%sms | peak=%sms | >1ms=%s | >5ms=%s | >10ms=%s",
                    tostring(p.SessionAverageTime or "n/a"),
                    tostring(p.RecentAverageTime or "n/a"),
                    tostring(p.PeakTime or "n/a"),
                    tostring(p.CountTimeOver1Ms or "n/a"),
                    tostring(p.CountTimeOver5Ms or "n/a"),
                    tostring(p.CountTimeOver10Ms or "n/a")
                )
            )
        end
    else
        add("No snapshots recorded yet in this session.")
    end

    local topEvents = self:GetTopEvents(detailed and 15 or 5)
    if #topEvents > 0 then
        add("Top tracked handlers:")
        for i = 1, #topEvents do
            local e = topEvents[i]
            add(
                string.format(
                    "  %-28s calls=%-5d total=%.3fms avg=%.3fms max=%.3fms",
                    e.source,
                    e.count,
                    e.totalMs,
                    e.avgMs,
                    e.maxMs
                )
            )
        end
    end

    local sessionCount = (ns.diagLog and ns.diagLog.sessions) and #ns.diagLog.sessions or 0
    add(string.format("Persisted sessions in SavedVariables: %d (flushed to WTF on /reload or logout)", sessionCount))
end
