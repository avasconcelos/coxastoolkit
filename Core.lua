--------------------------------------------------------------------------------
-- Coxa's Toolkit: namespace, printing, saved data, events, and the state of
-- each addon of the collection.
--
-- The toolkit never changes the addons of the collection: it reads their state
-- with the game's AddOns API and calls their own slash commands.
--------------------------------------------------------------------------------

local _, ns = ...

ns.NAME = "Coxa's Toolkit"
ns.ACCENT = "ff9a3c"
-- Until the toolkit has an icon of its own, it wears a copy of EasyRecipe's.
ns.ICON = [[Interface\AddOns\CoxasToolkit\Media\Icon]]
ns.PORTRAIT = [[Interface\AddOns\CoxasToolkit\Media\Portrait]]
ns.MINIMAP_ICON = [[Interface\AddOns\CoxasToolkit\Media\Minimap]]
ns.FALLBACK_ICON = [[Interface\Icons\INV_Misc_QuestionMark]]

function ns.Print(fmt, ...)
    local msg = select("#", ...) > 0 and fmt:format(...) or tostring(fmt)
    print("|cff" .. ns.ACCENT .. ns.NAME .. "|r: " .. msg)
end

-- fn(...)'s results, or nothing when it errors.
function ns.Call(fn, ...)
    if type(fn) ~= "function" then return end
    local results = { pcall(fn, ...) }
    if not results[1] then return end
    return unpack(results, 2, table.maxn(results))
end

function ns.InCombat()
    return (InCombatLockdown and InCombatLockdown()) and true or false
end

--------------------------------------------------------------------------------
-- Events: ns.Listen(event, fn); "LOGIN" is PLAYER_LOGIN.
--------------------------------------------------------------------------------

local listeners = {}
local events = CreateFrame("Frame")

function ns.Listen(event, fn)
    local name = event == "LOGIN" and "PLAYER_LOGIN" or event
    if not listeners[name] then
        listeners[name] = {}
        events:RegisterEvent(name)
    end
    table.insert(listeners[name], fn)
end

events:SetScript("OnEvent", function(_, event, ...)
    for _, fn in ipairs(listeners[event] or {}) do
        local ok, err = pcall(fn, ...)
        if not ok then ns.Print(tostring(err)) end
    end
end)

--------------------------------------------------------------------------------
-- Saved data, read first at login: the files after this one listen later.
--------------------------------------------------------------------------------

ns.Listen("LOGIN", function()
    if type(CoxasToolkitDB) ~= "table" then CoxasToolkitDB = {} end
    ns.db = CoxasToolkitDB
    if type(ns.db.minimap) ~= "table" then ns.db.minimap = {} end
end)

--------------------------------------------------------------------------------
-- The game's AddOns API, new names first, the old globals as a fallback. The
-- old GetAddOnEnableState took the character first.
--------------------------------------------------------------------------------

local AddOns = {}
ns.AddOns = AddOns

local C = C_AddOns or {}
local GetInfo = C.GetAddOnInfo or GetAddOnInfo
local IsLoaded = C.IsAddOnLoaded or IsAddOnLoaded
local GetMetadata = C.GetAddOnMetadata or GetAddOnMetadata
local Enable = C.EnableAddOn or EnableAddOn
local Disable = C.DisableAddOn or DisableAddOn

local function Character()
    return (UnitName("player"))
end

local function EnableState(name)
    if C.GetAddOnEnableState then return ns.Call(C.GetAddOnEnableState, name, Character()) end
    if GetAddOnEnableState then return ns.Call(GetAddOnEnableState, Character(), name) end
end

function AddOns.Metadata(name, field)
    local value = ns.Call(GetMetadata, name, field)
    if value == "" then return nil end
    return value
end

-- The addon is in the AddOns folder.
function AddOns.Exists(name)
    if C.DoesAddOnExist then return ns.Call(C.DoesAddOnExist, name) and true or false end
    local _, title, _, _, reason = ns.Call(GetInfo, name)
    return title ~= nil and reason ~= "MISSING"
end

-- One addon's state:
--   exists  : in the AddOns folder
--   loaded  : running now
--   enabled : on in this character's AddOns list (what the next /reload loads)
--   reason  : why the game didn't load it (DISABLED, INTERFACE_VERSION...)
--   version : its .toc's Version
function AddOns.State(name)
    local state = { exists = AddOns.Exists(name) }
    if not state.exists then return state end
    state.loaded = ns.Call(IsLoaded, name) and true or false
    local enableState = EnableState(name)
    if type(enableState) == "number" then
        state.enabled = enableState > 0
    else
        state.enabled = state.loaded
    end
    state.reason = select(5, ns.Call(GetInfo, name))
    state.version = AddOns.Metadata(name, "Version")
    return state
end

-- The next /reload changes something: on but not running, or running but off.
function AddOns.NeedsReload(state)
    if not state.exists then return false end
    if state.loaded and not state.enabled then return true end
    return state.enabled and not state.loaded and (state.reason == nil or state.reason == "DISABLED")
end

-- Turns an addon on or off in this character's AddOns list (on /reload).
function AddOns.SetEnabled(name, on)
    local fn = on and Enable or Disable
    if not fn then return false end
    return pcall(fn, name, Character())
end
