--------------------------------------------------------------------------------
-- The collection's window (/coxa, the minimap button): one row per addon with
-- its icon, name, version and state, a check box to turn it on or off for this
-- character, and buttons to open its window and options.
--------------------------------------------------------------------------------

local _, ns = ...
local L = ns.L
local Collection = ns.Collection

local Panel = {}
ns.Panel = Panel

local WIDTH = 500
local ROW_HEIGHT = 54
local BUTTON_WIDTH = 78

local GREEN, ORANGE, GREY, RED = "|cff33dd33", "|cffff9933", "|cff999999", "|cffff5555"

local window
local rows = {}
local footer = {}

-- A part a template gives a frame (Inset, CloseButton...), or nil when this
-- client's template has none.
local function Part(frame, key)
    local part = frame and frame[key]
    if type(part) == "table" or type(part) == "userdata" then return part end
end

local function StateText(state)
    if not state.exists then return GREY .. L["Not installed"] .. "|r" end
    if state.loaded and state.enabled then return GREEN .. L["On"] .. "|r" end
    if state.loaded then return ORANGE .. L["Turns off on the next /reload"] .. "|r" end
    if not state.enabled then return GREY .. L["Off"] .. "|r" end
    if state.reason and state.reason ~= "DISABLED" then
        local why = _G["ADDON_" .. state.reason] or state.reason
        return RED .. L["Not loaded: %s"]:format(why) .. "|r"
    end
    return ORANGE .. L["Turns on on the next /reload"] .. "|r"
end

local function SmallButton(parent, text, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(BUTTON_WIDTH, 22)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function Row(i)
    if rows[i] then return rows[i] end
    local inset = Part(window, "Inset") or window
    local row = CreateFrame("Frame", nil, inset)
    row:SetHeight(ROW_HEIGHT)

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(38, 38)
    row.icon:SetPoint("LEFT", row, "LEFT", 2, 0)

    -- Fixed columns, whatever the addon has: check box, Open, Options.
    row.options = SmallButton(row, L["Options"], function(self)
        window:Hide()
        Collection.Do("Options", self:GetParent().entry)
    end)
    row.options:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    row.open = SmallButton(row, L["Open"], function(self)
        window:Hide()
        Collection.Do("Open", self:GetParent().entry)
    end)
    row.open:SetPoint("RIGHT", row, "RIGHT", -(BUTTON_WIDTH + 4), 0)
    -- Not installed: where the buttons would be, how to get it.
    row.missing = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    row.missing:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.missing:SetJustifyH("RIGHT")
    row.missing:SetText(L["Install it with the CurseForge app"])

    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetSize(26, 26)
    row.check:SetPoint("RIGHT", row, "RIGHT", -(BUTTON_WIDTH * 2 + 10), 0)
    row.check:SetScript("OnClick", function(self)
        local entry = self:GetParent().entry
        if not ns.AddOns.SetEnabled(entry.addon, self:GetChecked()) then
            ns.Print(L["The game didn't let %s be turned on or off."]:format(entry.title))
        end
        Panel.Refresh()
    end)
    row.check:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["On for this character"], 1, 1, 1)
        GameTooltip:AddLine(L["Takes effect on the next /reload."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    row.check:SetScript("OnLeave", function() GameTooltip:Hide() end)

    row.title = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.title:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 1)
    row.title:SetJustifyH("LEFT")
    row.version = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    row.version:SetPoint("BOTTOMLEFT", row.title, "BOTTOMRIGHT", 6, 0)
    row.what = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.what:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -3)
    row.what:SetPoint("RIGHT", row.check, "LEFT", -6, 0)
    row.what:SetJustifyH("LEFT")
    row.what:SetWordWrap(false)
    row.state = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.state:SetPoint("TOPLEFT", row.what, "BOTTOMLEFT", 0, -3)
    row.state:SetJustifyH("LEFT")

    -- The addon's notes and command, on the row.
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        local entry = self.entry
        GameTooltip:SetOwner(self.icon, "ANCHOR_LEFT")
        GameTooltip:AddLine(entry.title, 1, 1, 1)
        GameTooltip:AddLine(ns.AddOns.Metadata(entry.addon, "Notes") or entry.what, nil, nil, nil, true)
        GameTooltip:AddLine(" ")
        if Collection.State(entry).exists then
            GameTooltip:AddLine(L["Command: %s"]:format(entry.command), 0.5, 0.8, 1)
        else
            GameTooltip:AddLine(L["Not installed: in the CurseForge app, search for its name, or find it among Coxa's Toolkit's optional addons."], 1, 0.82, 0, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)

    rows[i] = row
    return row
end

function Panel.Refresh()
    if not (window and window:IsShown()) then return end
    local inset = Part(window, "Inset") or window
    local anyReload = false
    for i, entry in ipairs(Collection) do
        local row, state = Row(i), Collection.State(entry)
        row.entry = entry
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", inset, "TOPLEFT", 6, -4 - (i - 1) * ROW_HEIGHT)
        row:SetPoint("RIGHT", inset, "RIGHT", -6, 0)
        Collection.SetIcon(row.icon, entry)
        row.icon:SetDesaturated(not state.loaded)
        row:SetAlpha(state.exists and 1 or 0.6)
        row.missing:SetShown(not state.exists)
        row.title:SetText(entry.title)
        row.version:SetText(state.version or "")
        row.what:SetText(entry.what)
        row.state:SetText(StateText(state))
        row.check:SetShown(state.exists)
        row.check:SetChecked(state.enabled and true or false)
        row.open:SetShown(state.loaded and entry.open ~= nil)
        row.options:SetShown(state.loaded and entry.options ~= nil)
        row:Show()
        anyReload = anyReload or ns.AddOns.NeedsReload(state)
    end

    -- Under the list: the reload button, when something changes on /reload.
    local y = -4 - #Collection * ROW_HEIGHT - 6
    footer.reload:SetShown(anyReload)
    footer.text:SetShown(anyReload)
    if anyReload then
        footer.reload:ClearAllPoints()
        footer.reload:SetPoint("TOPRIGHT", inset, "TOPRIGHT", -6, y)
        y = y - 30
    end
    -- The title bar and the line above the list take ~64 at the top.
    window:SetHeight(64 + 8 - y)
end

local function Build()
    window = CreateFrame("Frame", "CoxasToolkitFrame", UIParent, "ButtonFrameTemplate")
    window:Hide()
    window:SetSize(WIDTH, 300)
    window:SetFrameStrata("DIALOG")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint(1)
        ns.db.windowPos = { point, relativePoint, x, y }
    end)
    local pos = ns.db.windowPos
    if type(pos) == "table" and pos[1] then
        window:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        window:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    end

    if window.SetTitle then
        window:SetTitle(ns.NAME)
    elseif Part(window, "TitleText") then
        window.TitleText:SetText(ns.NAME)
    end
    if window.SetPortraitToAsset then pcall(window.SetPortraitToAsset, window, ns.PORTRAIT) end
    if ButtonFrameTemplate_HideButtonBar then pcall(ButtonFrameTemplate_HideButtonBar, window) end

    local help = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    help:SetPoint("LEFT", window, "TOPLEFT", 64, -43)
    help:SetText(L["The collection:"])

    -- The template's close button uses HideUIPanel, protected in combat: hide directly.
    local close = Part(window, "CloseButton") or Part(_G, "CoxasToolkitFrameCloseButton")
    if close then close:SetScript("OnClick", function() window:Hide() end) end

    local inset = Part(window, "Inset") or window
    footer.reload = SmallButton(inset, L["Reload"], function() ReloadUI() end)
    footer.reload:SetWidth(110)
    footer.text = inset:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    footer.text:SetPoint("RIGHT", footer.reload, "LEFT", -8, 0)
    footer.text:SetText(L["Changes take effect on the next /reload."])

    window:SetScript("OnShow", Panel.Refresh)
    if UISpecialFrames then table.insert(UISpecialFrames, "CoxasToolkitFrame") end
end

function Panel.Toggle()
    if not ns.db then return end
    if not window then Build() end
    window:SetShown(not window:IsShown())
end

-- An addon loaded later, or turned on or off elsewhere: the window follows.
ns.Listen("ADDON_LOADED", function() Panel.Refresh() end)
