local _, ns = ...

local settingsCategory
local blizzPanel

function ns:RefreshBlizzardSettings()
    if not blizzPanel then
        return
    end
    local L = self.L
    blizzPanel.title:SetText(L.ADDON_TITLE .. " |cff888888(v" .. self.version .. ")|r")
    blizzPanel.desc:SetText(L.BLIZZ_SETTINGS_DESC)
    blizzPanel.openBtn:SetText(L.BLIZZ_SETTINGS_OPEN_BTN)
end

function ns:InitSettings()
    if settingsCategory or not (Settings and Settings.RegisterCanvasLayoutCategory) then
        return
    end

    local panel = CreateFrame("Frame")
    panel.name = "GlorenUI"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    panel.title = title

    local desc = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    desc:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
    desc:SetJustifyH("LEFT")
    panel.desc = desc

    local openBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    openBtn:SetSize(220, 26)
    openBtn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -18)
    openBtn:SetScript("OnClick", function()
        if HideUIPanel and SettingsPanel and SettingsPanel:IsShown() then
            pcall(HideUIPanel, SettingsPanel)
        end
        ns:OpenMainWindow("overview")
    end)
    panel.openBtn = openBtn

    blizzPanel = panel
    self:RefreshBlizzardSettings()

    settingsCategory = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(settingsCategory)
end

function ns:OpenSettings()
    self:OpenMainWindow("overview")
end

-- Addon Compartment button callback declared in GlorenUI.toc
function GlorenUI_OnAddonCompartmentClick()
    ns:ToggleMainWindow()
end
