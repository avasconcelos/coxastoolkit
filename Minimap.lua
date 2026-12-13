--------------------------------------------------------------------------------
-- The minimap button: left-click opens a bar beside it with the collection's
-- addons that are on, right-click the collection's window. /coxa minimap shows
-- or hides it.
--
-- Grouping: the collection's own minimap buttons are made invisible and
-- unclickable (alpha 0, no mouse), so the toolkit's bar stands for them all.
-- Never hidden: whether they show stays their addon's own setting, so turning
-- grouping off (/coxa group) or removing the toolkit brings them back as they were.
--------------------------------------------------------------------------------

local _, ns = ...
local L = ns.L
local Collection = ns.Collection

local NAME = "CoxasToolkit"

local Minimap = {}
ns.Minimap = Minimap

local function Library(name)
    return LibStub and LibStub(name, true)
end

--------------------------------------------------------------------------------
-- The bar: one icon per addon of the collection that is on. Left-click on an
-- icon opens the addon, right-click its options (its window when it has
-- none). It grows towards the middle of the screen and closes after a click,
-- on Escape, or with another click on the button.
--------------------------------------------------------------------------------

-- Each icon, the space between icons, the margin inside the bar's border.
local BAR_ICON, BAR_GAP, BAR_PAD = 28, 7, 10
local bar
local barIcons = {}

local function IconTooltip(self)
    local entry = self.entry
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine(entry.title, 1, 1, 1)
    if entry.what and entry.what ~= "" then GameTooltip:AddLine(entry.what, nil, nil, nil, true) end
    if entry.open ~= nil then GameTooltip:AddLine(L["Left-click: open"], 0.5, 0.5, 0.5) end
    if entry.options ~= nil then GameTooltip:AddLine(L["Right-click: options"], 0.5, 0.5, 0.5) end
    GameTooltip:Show()
end

local function BarIcon(i)
    if barIcons[i] then return barIcons[i] end
    local icon = CreateFrame("Button", nil, bar)
    icon:SetSize(BAR_ICON, BAR_ICON)
    icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    -- An action button's look: its frame around the icon (64 px for a 36 px
    -- button), pressed and lit like one.
    local frame = icon:CreateTexture(nil, "OVERLAY")
    frame:SetTexture([[Interface\Buttons\UI-Quickslot2]])
    frame:SetSize(BAR_ICON * 64 / 36, BAR_ICON * 64 / 36)
    frame:SetPoint("CENTER")
    icon:SetPushedTexture([[Interface\Buttons\UI-Quickslot-Depress]])
    icon:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
    icon:SetScript("OnClick", function(self, mouse)
        GameTooltip:Hide()
        bar:Hide()
        Collection.Do(mouse == "RightButton" and "Options" or "Open", self.entry)
    end)
    icon:SetScript("OnEnter", IconTooltip)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    barIcons[i] = icon
    return icon
end

local function BuildBar()
    bar = CreateFrame("Frame", "CoxasToolkitMinimapBar", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    bar:SetFrameStrata("HIGH")
    bar:SetHeight(BAR_ICON + BAR_PAD * 2)
    -- Clicks between the icons don't fall through to the world.
    bar:EnableMouse(true)
    if bar.SetBackdrop then
        bar:SetBackdrop({
            bgFile = [[Interface\Tooltips\UI-Tooltip-Background]],
            edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        bar:SetBackdropColor(0, 0, 0, 0.85)
        bar:SetBackdropBorderColor(0.6, 0.6, 0.6)
    end
    bar:Hide()
    -- Escape closes it.
    if UISpecialFrames then table.insert(UISpecialFrames, "CoxasToolkitMinimapBar") end
end

-- The addons on the bar: the ones running now that have something to open.
local function BarEntries()
    local list = {}
    for _, entry in ipairs(Collection) do
        if Collection.State(entry).loaded and (entry.open ~= nil or entry.options ~= nil) then
            list[#list + 1] = entry
        end
    end
    return list
end

function Minimap.ToggleBar(owner)
    if bar and bar:IsShown() then
        bar:Hide()
        return
    end
    local entries = BarEntries()
    if #entries == 0 then
        ns.Print(L["None of the collection's addons is on: /coxa shows the collection."])
        return
    end
    if not bar then BuildBar() end
    local x = BAR_PAD
    for i, entry in ipairs(entries) do
        local icon = BarIcon(i)
        icon.entry = entry
        Collection.SetIcon(icon.texture, entry)
        icon:ClearAllPoints()
        icon:SetPoint("LEFT", bar, "LEFT", x, 0)
        icon:Show()
        x = x + BAR_ICON + BAR_GAP
    end
    for i = #entries + 1, #barIcons do barIcons[i]:Hide() end
    bar:SetWidth(x - BAR_GAP + BAR_PAD)
    -- Towards the middle of the screen: on its right half, to the button's left.
    bar:ClearAllPoints()
    local centre = owner and owner:GetCenter()
    if not owner then
        bar:SetPoint("CENTER", UIParent, "CENTER")
    elseif centre and centre > UIParent:GetWidth() / 2 then
        bar:SetPoint("RIGHT", owner, "LEFT", -2, -1)
    else
        bar:SetPoint("LEFT", owner, "RIGHT", 2, -1)
    end
    bar:Show()
end

function Minimap.BarShown()
    return bar ~= nil and bar:IsShown()
end

--------------------------------------------------------------------------------
-- Grouping the collection's minimap buttons
--------------------------------------------------------------------------------

-- [frame] = whether it took the mouse before the toolkit made it unclickable.
local grouped = {}
local ticker

local function ApplyGrouping()
    local missing = false
    for _, entry in ipairs(Collection) do
        for _, name in ipairs(entry.minimap or {}) do
            local frame = _G[name]
            if not frame then
                -- Not made yet, or its addon isn't running.
                missing = missing or Collection.State(entry).loaded
            elseif not (frame.IsProtected and frame:IsProtected()) then
                if ns.db.groupButtons and grouped[frame] == nil then
                    grouped[frame] = frame:IsMouseEnabled() and true or false
                    frame:SetAlpha(0)
                    frame:EnableMouse(false)
                elseif not ns.db.groupButtons and grouped[frame] ~= nil then
                    frame:SetAlpha(1)
                    frame:EnableMouse(grouped[frame])
                    grouped[frame] = nil
                end
            end
        end
    end
    -- An addon may make its button later (shown again with its own command):
    -- look now and then while grouping.
    if ns.db.groupButtons and missing and C_Timer.NewTicker then
        ticker = ticker or C_Timer.NewTicker(5, ApplyGrouping)
    elseif ticker then
        ticker:Cancel()
        ticker = nil
    end
end
Minimap.ApplyGrouping = ApplyGrouping

function Minimap.SetGrouped(on)
    ns.db.groupButtons = on and true or false
    ApplyGrouping()
    -- The toolkit's button is the way to the grouped addons: it shows.
    if on and not Minimap.IsShown() then Minimap.SetShown(true) end
end

--------------------------------------------------------------------------------
-- The button, LibDBIcon's, so minimap addons collect and skin it too.
--------------------------------------------------------------------------------

local function FillTooltip(tooltip)
    tooltip:AddLine(ns.NAME)
    tooltip:AddLine(L["Left-click: the collection's addons"], 0.5, 0.5, 0.5)
    tooltip:AddLine(L["Right-click: the collection"], 0.5, 0.5, 0.5)
end

ns.Listen("LOGIN", function()
    if ns.db.groupButtons == nil then ns.db.groupButtons = true end
    local broker, icons = Library("LibDataBroker-1.1"), Library("LibDBIcon-1.0")
    if broker and icons and not icons:IsRegistered(NAME) then
        local launcher = broker:NewDataObject(NAME, {
            type = "launcher",
            text = ns.NAME,
            icon = ns.MINIMAP_ICON,
            OnClick = function(owner, mouse)
                GameTooltip:Hide()
                if mouse == "RightButton" then
                    if bar then bar:Hide() end
                    ns.Panel.Toggle()
                else
                    Minimap.ToggleBar(owner)
                end
            end,
            OnTooltipShow = FillTooltip,
        })
        if launcher then icons:Register(NAME, launcher, ns.db.minimap) end
    end
    -- The other addons make their buttons at login too: once they're done.
    C_Timer.After(1, ApplyGrouping)
end)

ns.Listen("PLAYER_ENTERING_WORLD", function()
    if ns.db and ns.db.groupButtons then ApplyGrouping() end
end)

function Minimap.IsShown()
    return not ns.db.minimap.hide
end

function Minimap.SetShown(shown)
    ns.db.minimap.hide = not shown
    if not shown and bar then bar:Hide() end
    local icons = Library("LibDBIcon-1.0")
    if icons then icons:Refresh(NAME, ns.db.minimap) end
end

--------------------------------------------------------------------------------
-- The game's AddOns menu, where the client has one (named in the .toc): no
-- room for the bar there, so it opens the collection's window.
--------------------------------------------------------------------------------

function CoxasToolkit_OnAddonCompartmentClick()
    ns.Panel.Toggle()
end

function CoxasToolkit_OnAddonCompartmentEnter(_, owner)
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:AddLine(ns.NAME)
    GameTooltip:AddLine(L["Click: the collection"], 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

function CoxasToolkit_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end
