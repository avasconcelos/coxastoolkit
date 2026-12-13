--------------------------------------------------------------------------------
-- /coxa: the collection's window, its list in the chat, and shortcuts to each
-- addon's own command (/coxa ezr book = /ezr book).
--------------------------------------------------------------------------------

local _, ns = ...
local L = ns.L
local Collection = ns.Collection

local GREEN, ORANGE, GREY, RED, YELLOW = "|cff33dd33", "|cffff9933", "|cff999999", "|cffff5555", "|cffffd100"

local function StateWord(state)
    if not state.exists then return RED .. L["not installed"] .. "|r" end
    if state.loaded and state.enabled then return GREEN .. L["on"] .. "|r" end
    if state.loaded then return ORANGE .. L["off after /reload"] .. "|r" end
    if not state.enabled then return GREY .. L["off"] .. "|r" end
    return ORANGE .. L["on after /reload"] .. "|r"
end

local function List()
    ns.Print(L["the collection:"])
    for _, entry in ipairs(Collection) do
        local state = Collection.State(entry)
        local name = state.version and (entry.title .. " " .. state.version) or entry.title
        -- Not installed: where to get it, instead of a command that isn't there.
        local tail = state.exists and entry.command or Collection.URL(entry)
        print(("  %s  %s  %s"):format(YELLOW .. name .. "|r", StateWord(state), tail))
    end
end

local function Help()
    ns.Print(L["commands:"])
    print("  /coxa  " .. L["the collection's window"])
    print("  /coxa list  " .. L["the collection in the chat"])
    print("  /coxa minimap  " .. L["show or hide the minimap button"])
    print("  /coxa group  " .. L["group the collection's minimap buttons into the toolkit's, or not"])
    local shorts = {}
    for _, entry in ipairs(Collection) do shorts[#shorts + 1] = entry.short end
    print(("  /coxa <%s> ...  %s"):format(table.concat(shorts, "|"), L["the same as the addon's own command"]))
end

local COMMANDS = {
    [""] = function() ns.Panel.Toggle() end,
    list = List,
    minimap = function() ns.Minimap.SetShown(not ns.Minimap.IsShown()) end,
    group = function()
        ns.Minimap.SetGrouped(not ns.db.groupButtons)
        ns.Print(ns.db.groupButtons and L["The collection's minimap buttons are in the toolkit's bar."]
            or L["The collection's minimap buttons are back on the minimap."])
    end,
    help = Help,
    ["?"] = Help,
}

SLASH_COXASTOOLKIT1 = "/coxa"
SLASH_COXASTOOLKIT2 = "/coxastoolkit"
SlashCmdList.COXASTOOLKIT = function(msg)
    if not ns.db then return end
    local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()
    local fn = COMMANDS[cmd]
    if fn then return fn() end
    local entry = Collection.Find(cmd)
    if entry then
        local ok, err = Collection.Run(entry, rest)
        if not ok and err then ns.Print(err) end
        return
    end
    Help()
end
