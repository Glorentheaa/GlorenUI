local _, ns = ...

local eventFrame = CreateFrame("Frame")
local handlers = {}

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then
        return
    end
    for i = 1, #list do
        list[i](ns, event, ...)
    end
end)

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
        eventFrame:UnregisterEvent(event)
        return
    end
    for i = #list, 1, -1 do
        if list[i] == callback then
            table.remove(list, i)
        end
    end
    if #list == 0 then
        handlers[event] = nil
        eventFrame:UnregisterEvent(event)
    end
end
