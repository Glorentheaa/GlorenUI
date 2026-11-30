local _, ns = ...

local eventFrame = CreateFrame("Frame")
local handlers = {}

local function FormatStackError(err)
    if debugstack then
        return tostring(err) .. "\n" .. debugstack(2)
    end
    return tostring(err)
end

local function InvokeProtected(source, fn, ...)
    local metrics = ns.Metrics
    local trackPerf = metrics and metrics.IsRecording and metrics:IsRecording()
    local startMs = trackPerf and debugprofilestop and debugprofilestop() or nil

    local argCount = select("#", ...)
    local ok, resultOrErr
    if argCount == 0 then
        ok, resultOrErr = xpcall(fn, FormatStackError)
    elseif argCount == 1 then
        local a1 = ...
        ok, resultOrErr = xpcall(function()
            return fn(a1)
        end, FormatStackError)
    elseif argCount == 2 then
        local a1, a2 = ...
        ok, resultOrErr = xpcall(function()
            return fn(a1, a2)
        end, FormatStackError)
    elseif argCount == 3 then
        local a1, a2, a3 = ...
        ok, resultOrErr = xpcall(function()
            return fn(a1, a2, a3)
        end, FormatStackError)
    elseif argCount == 4 then
        local a1, a2, a3, a4 = ...
        ok, resultOrErr = xpcall(function()
            return fn(a1, a2, a3, a4)
        end, FormatStackError)
    else
        local args = { ... }
        ok, resultOrErr = xpcall(function()
            return fn(unpack(args, 1, argCount))
        end, FormatStackError)
    end

    if startMs and debugprofilestop and metrics and metrics.RecordEventSample then
        metrics:RecordEventSample(source, debugprofilestop() - startMs)
    end

    if not ok then
        if ns.Diagnostics and ns.Diagnostics.RecordError then
            ns.Diagnostics:RecordError(source, resultOrErr)
        elseif geterrorhandler then
            geterrorhandler()(resultOrErr)
        end
        return false, resultOrErr
    end

    return true, resultOrErr
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then
        return
    end
    -- Iterate over a snapshot count in case a callback unregisters itself during dispatch
    local i = 1
    while list and i <= #list do
        local cb = list[i]
        InvokeProtected("Event:" .. tostring(event), cb, ns, event, ...)
        if list[i] == cb then
            i = i + 1
        end
    end
end)

---Runs any module function safely, capturing errors and optional owner timing metrics.
---@param moduleName string
---@param label string
---@param fn function
---@return boolean ok
---@return any resultOrError
function ns:SafeCall(moduleName, label, fn, ...)
    return InvokeProtected(tostring(moduleName) .. "." .. tostring(label), fn, ...)
end

---Registers a callback function for a WoW client event.
---@param event string
---@param callback fun(self: GlorenUINamespace, event: string, ...)
function ns:RegisterEvent(event, callback)
    if not handlers[event] then
        handlers[event] = {}
        eventFrame:RegisterEvent(event)
    end
    handlers[event][#handlers[event] + 1] = callback
end

---Safely registers an optional WoW client event (never throws if the event does not exist on a future patch).
---@param event string
---@param callback fun(self: GlorenUINamespace, event: string, ...)
---@return boolean registered
function ns:RegisterSafeEvent(event, callback)
    if not handlers[event] then
        local ok = pcall(eventFrame.RegisterEvent, eventFrame, event)
        if not ok then
            return false
        end
        handlers[event] = {}
    end
    handlers[event][#handlers[event] + 1] = callback
    return true
end

---Unregisters a specific callback (or all callbacks if callback is nil) for an event.
---@param event string
---@param callback? fun(self: GlorenUINamespace, event: string, ...)
function ns:UnregisterEvent(event, callback)
    local list = handlers[event]
    if not list then
        return
    end
    if not callback then
        handlers[event] = nil
        pcall(eventFrame.UnregisterEvent, eventFrame, event)
        return
    end
    for i = #list, 1, -1 do
        if list[i] == callback then
            table.remove(list, i)
        end
    end
    if #list == 0 then
        handlers[event] = nil
        pcall(eventFrame.UnregisterEvent, eventFrame, event)
    end
end
