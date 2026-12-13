local _, ns = ...
local L = ns.L

local NAME = "CoxasToolkit"

local Minimap = {}
ns.Minimap = Minimap

local function Library(name)
    return LibStub and LibStub(name, true)
end

-- The button is LibDBIcon's, so minimap addons collect and skin it like every
-- other addon's button.
ns.Listen("LOGIN", function()
    local broker, icons = Library("LibDataBroker-1.1"), Library("LibDBIcon-1.0")
    if not (broker and icons) or icons:IsRegistered(NAME) then return end
    local launcher = broker:NewDataObject(NAME, {
        type = "launcher",
        text = ns.NAME,
        icon = ns.MINIMAP_ICON,
        OnClick = function() ns.Panel.Toggle() end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine(ns.NAME)
            tooltip:AddLine(L["Click: the collection"], 1, 1, 1)
        end,
    })
    if launcher then icons:Register(NAME, launcher, ns.db.minimap) end
end)

function Minimap.IsShown()
    return not ns.db.minimap.hide
end

function Minimap.SetShown(shown)
    ns.db.minimap.hide = not shown
    local icons = Library("LibDBIcon-1.0")
    if icons then icons:Refresh(NAME, ns.db.minimap) end
end
