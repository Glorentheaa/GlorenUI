local _, ns = ...

local UI = {}
ns.UI = UI

function UI.CreateDivider(parent, anchorTo, offsetY)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, offsetY or -8)
    line:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
    line:SetColorTexture(0.75, 0.62, 0.30, 0.35)
    return line
end

function UI.CreateCard(parent)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    card:SetBackdropColor(0.08, 0.08, 0.10, 0.72)
    card:SetBackdropBorderColor(0.55, 0.46, 0.25, 0.65)
    return card
end

function UI.CreateCheckbox(parent, getter, setter, tooltipKey)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(26, 26)

    local label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb.labelText = label

    cb.RefreshValue = function(self)
        self:SetChecked(getter() and true or false)
    end

    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        setter(checked)
        if ns.RefreshMainWindow then
            ns:RefreshMainWindow()
        end
    end)

    if tooltipKey then
        cb:SetScript("OnEnter", function(self)
            if not GameTooltip then
                return
            end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.labelText:GetText() or "", 1, 0.82, 0)
            GameTooltip:AddLine(ns.L[tooltipKey], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
    end

    return cb
end

function UI.CreateButton(parent, width, height, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, height or 22)
    btn:SetScript("OnClick", onClick)
    return btn
end

function UI.CreateSlider(parent, minVal, maxVal, step, formatFn, getter, setter)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(250, 46)

    local title = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOPLEFT", 0, 0)
    holder.titleText = title

    local valueText = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    valueText:SetPoint("TOPRIGHT", 0, 0)
    holder.valueText = valueText

    local slider = CreateFrame("Slider", nil, holder, "BackdropTemplate")
    slider:SetOrientation("HORIZONTAL")
    slider:SetHeight(14)
    slider:SetPoint("TOPLEFT", 2, -18)
    slider:SetPoint("TOPRIGHT", -2, -18)
    slider:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true,
        tileSize = 8,
        edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then
        slider:SetObeyStepOnDrag(true)
    end

    local lowLabel = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    lowLabel:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, 0)
    lowLabel:SetText(formatFn and formatFn(minVal) or tostring(minVal))

    local highLabel = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    highLabel:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", 0, 0)
    highLabel:SetText(formatFn and formatFn(maxVal) or tostring(maxVal))

    local syncing = false
    local function UpdateValueText(v)
        valueText:SetText(formatFn and formatFn(v) or tostring(v))
    end

    slider:SetScript("OnValueChanged", function(_, value)
        local snapped = math.floor((value / step) + 0.5) * step
        snapped = math.max(minVal, math.min(maxVal, snapped))
        UpdateValueText(snapped)
        if syncing then
            return
        end
        setter(snapped)
    end)

    holder.RefreshValue = function(self)
        local cur = getter()
        if type(cur) ~= "number" then
            cur = minVal
        end
        cur = math.max(minVal, math.min(maxVal, cur))
        syncing = true
        slider:SetValue(cur)
        syncing = false
        UpdateValueText(cur)
    end

    holder.slider = slider
    return holder
end

function UI.CreateSegmentedChoice(parent, choices, btnWidth, getter, setter)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(#choices * (btnWidth + 6), 24)
    holder.buttons = {}

    local prev
    for i = 1, #choices do
        local ch = choices[i]
        local btn = UI.CreateButton(holder, btnWidth, 22, function()
            setter(ch.value)
            holder:RefreshValue()
            if ns.RefreshMainWindow then
                ns:RefreshMainWindow()
            end
        end)
        btn.choiceValue = ch.value
        btn.labelKey = ch.labelKey
        if prev then
            btn:SetPoint("LEFT", prev, "RIGHT", 6, 0)
        else
            btn:SetPoint("LEFT", 0, 0)
        end
        prev = btn
        holder.buttons[#holder.buttons + 1] = btn
    end

    holder.RefreshValue = function(self)
        local activeVal = getter()
        for i = 1, #self.buttons do
            local b = self.buttons[i]
            b:SetText(ns.L[b.labelKey])
            if b.choiceValue == activeVal then
                b:Disable()
            else
                b:Enable()
            end
        end
    end

    return holder
end

function UI.CreateScrollContainer(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -10)
    scroll:SetPoint("BOTTOMRIGHT", -28, 10)

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(580, 760)
    scroll:SetScrollChild(child)

    scroll:SetScript("OnSizeChanged", function(self, width)
        if width and width > 40 then
            child:SetWidth(width - 4)
        end
    end)

    return scroll, child
end
