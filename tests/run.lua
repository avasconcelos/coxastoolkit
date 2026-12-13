-- Runs the toolkit against a stand-in for the WoW API.
-- From the repository root, with Lua 5.1: lua tests/run.lua

local ADDON = "CoxasToolkit"

local failures, checks = 0, 0
local function check(condition, label)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL: ", label, "\n")
    end
end
local function equal(actual, expected, label)
    check(actual == expected, ("%s (expected %s, got %s)"):format(label, tostring(expected), tostring(actual)))
end

---------------------------------------------------------------------------
-- The game
---------------------------------------------------------------------------
local game

local function NewWidget(name)
    local widget = { name = name, events = {}, scripts = {}, shown = true }
    function widget:RegisterEvent(event) self.events[event] = true end
    function widget:SetScript(script, fn) self.scripts[script] = fn end
    function widget:Show()
        local was = self.shown
        self.shown = true
        if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function widget:Hide() self.shown = false end
    function widget:SetShown(shown) if shown then self:Show() else self:Hide() end end
    function widget:IsShown() return self.shown end
    function widget:SetText(text) self.text = text end
    function widget:SetTexture(texture) self.texture = texture end
    function widget:SetChecked(checked) self.checked = checked end
    function widget:GetChecked() return self.checked end
    function widget:GetParent() return self.parent end
    function widget:SetAlpha(alpha) self.alpha = alpha end
    function widget:EnableMouse(on) self.mouse = on end
    function widget:IsMouseEnabled() return self.mouse end
    function widget:CreateFontString() return NewWidget() end
    function widget:CreateTexture() return NewWidget() end
    return setmetatable(widget, { __index = function() return function() end end })
end

local function Install()
    game = {
        frames = {}, printed = {}, ran = {},
        -- folder -> { loaded, enabled, version, icon }
        addons = {
            EasyRecipe = { loaded = true, enabled = true, version = "v0.9.5", icon = [[Interface\AddOns\EasyRecipe\Media\Icon]] },
            EasyBank = { loaded = false, enabled = false, version = "v0.1.0", icon = [[Interface\Icons\INV_Misc_Bag_10]] },
        },
        reloads = 0,
    }
    print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        game.printed[#game.printed + 1] = table.concat(parts, " ")
    end
    GetLocale = function() return "enUS" end
    UnitName = function() return "Coxinha" end
    InCombatLockdown = function() return game.combat end
    ReloadUI = function() game.reloads = game.reloads + 1 end
    LibStub = nil
    game.timers = {}
    C_Timer = {
        After = function(_, fn) game.timers[#game.timers + 1] = fn end,
        NewTicker = function() return { Cancel = function() end } end,
    }
    -- EasyRecipe's own minimap button, made by LibDBIcon.
    LibDBIcon10_EasyRecipe = NewWidget("LibDBIcon10_EasyRecipe")
    LibDBIcon10_EasyRecipe.mouse = true
    UISpecialFrames = {}
    UIParent = NewWidget("UIParent")
    GameTooltip = NewWidget("GameTooltip")
    SlashCmdList = {
        EASYRECIPE = function(msg) game.ran[#game.ran + 1] = "ezr:" .. msg end,
    }
    C_AddOns = {
        DoesAddOnExist = function(name) return game.addons[name] ~= nil end,
        IsAddOnLoaded = function(name) return game.addons[name] and game.addons[name].loaded end,
        GetAddOnEnableState = function(name, character)
            assert(character == "Coxinha", "asks for the character playing")
            return game.addons[name] and game.addons[name].enabled and 2 or 0
        end,
        GetAddOnInfo = function(name)
            local a = game.addons[name]
            if not a then return name, nil, nil, false, "MISSING" end
            return name, name, "", a.loaded, (not a.enabled) and "DISABLED" or nil
        end,
        GetAddOnMetadata = function(name, field)
            local a = game.addons[name]
            if not a then return nil end
            if field == "Version" then return a.version end
            if field == "IconTexture" then return a.icon end
            if field == "Notes" then return "Notes of " .. name end
        end,
        EnableAddOn = function(name) game.addons[name].enabled = true end,
        DisableAddOn = function(name) game.addons[name].enabled = false end,
    }
    CreateFrame = function(_, name, parent)
        local frame = NewWidget(name)
        frame.parent = parent
        game.frames[#game.frames + 1] = frame
        return frame
    end
end

local function Load()
    local ns = {}
    local toc = assert(io.open(ADDON .. ".toc", "r"), "TOC not found; run from the repository root")
    for line in toc:lines() do
        line = line:gsub("\r", ""):gsub("^%s+", ""):gsub("%s+$", "")
        if line ~= "" and line:sub(1, 1) ~= "#" and line:sub(1, 5) ~= "Libs\\" then
            assert(loadfile((line:gsub("\\", "/"))))(ADDON, ns)
        end
    end
    toc:close()
    return ns
end

local function Fire(event, ...)
    for _, frame in ipairs(game.frames) do
        if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
    end
end

local function Printed(text)
    for _, line in ipairs(game.printed) do
        if line:find(text, 1, true) then return true end
    end
    return false
end

-- The window's row for this addon.
local function RowOf(title)
    for _, frame in ipairs(game.frames) do
        local entry = rawget(frame, "entry")
        if entry and entry.title == title and rawget(frame, "title") then return frame end
    end
end

---------------------------------------------------------------------------
-- The collection
---------------------------------------------------------------------------
Install()
CoxasToolkitDB = nil
local ns = Load()
Fire("PLAYER_LOGIN")
check(type(CoxasToolkitDB) == "table", "the saved data is made at login")

local ezr, eb = ns.Collection.Find("ezr"), ns.Collection.Find("EB")
equal(ezr and ezr.addon, "EasyRecipe", "/coxa ezr is EasyRecipe")
equal(eb and eb.addon, "EasyBank", "shortcuts are found whatever the case")

local state = ns.Collection.State(ezr)
check(state.exists and state.loaded and state.enabled, "a running addon is on")
equal(state.version, "v0.9.5", "with its version")
state = ns.Collection.State(eb)
check(state.exists and not state.loaded and not state.enabled, "a turned-off addon is off")
check(not ns.AddOns.NeedsReload(state), "and nothing changes on /reload")

---------------------------------------------------------------------------
-- Running the addons' commands
---------------------------------------------------------------------------
SlashCmdList.COXASTOOLKIT("ezr book")
equal(game.ran[1], "ezr:book", "/coxa ezr book runs /ezr book")
check(ns.Collection.Do("Open", ezr), "Open runs its window's command")
equal(game.ran[2], "ezr:book", "EasyRecipe's window is its book")
ns.Collection.Do("Options", ezr)
equal(game.ran[3], "ezr:config", "its options are /ezr config")
game.combat = true
check(not ns.Collection.Do("Options", ezr), "options are not opened in combat")
check(Printed("can't be opened in combat"), "and it says so")
game.combat = false

check(not ns.Collection.Do("Open", eb), "an addon that isn't loaded can't be opened")
check(Printed("EasyBank isn't loaded"), "and it says so")
game.addons.EasyBank = nil
ns.Collection.Do("Open", eb)
check(Printed("EasyBank isn't installed"), "nor one that isn't installed")
game.addons.EasyBank = { loaded = true, enabled = true, version = "v0.1.0", icon = [[Interface\Icons\INV_Misc_Bag_10]] }
ns.Collection.Do("Open", eb)
check(Printed("EasyBank doesn't answer to /eb"), "an addon without its command says so")
SlashCmdList.EASYBANK = function(msg) game.ran[#game.ran + 1] = "eb:" .. msg end
ns.Collection.Do("Options", eb)
equal(game.ran[#game.ran], "eb:", "an addon without options opens its window instead")

SlashCmdList.COXASTOOLKIT("list")
check(Printed("EasyRecipe v0.9.5"), "/coxa list names each addon with its version")
SlashCmdList.COXASTOOLKIT("what")
check(Printed("/coxa <ezr|eb>"), "an unknown command shows the help, with the shortcuts")

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
game.addons.EasyBank.loaded, game.addons.EasyBank.enabled = false, false
SlashCmdList.COXASTOOLKIT("")
local window
for _, frame in ipairs(game.frames) do
    if frame.name == "CoxasToolkitFrame" then window = frame end
end
check(window and window:IsShown(), "/coxa opens the window")

local row = RowOf("EasyRecipe")
check(row ~= nil, "a row for EasyRecipe")
equal(row.state.text, "|cff33dd33On|r", "it's on")
equal(row.version.text, "v0.9.5", "with its version")
equal(row.icon.texture, [[Interface\AddOns\CoxasToolkit\Media\Collection\EasyRecipe]], "and its icon, the toolkit's copy")
check(row.open.shown and row.options.shown, "with Open and Options")
check(row.check.checked, "ticked")

local bank = RowOf("EasyBank")
equal(bank.state.text, "|cff999999Off|r", "EasyBank is off")
check(not bank.open.shown, "with nothing to open")

bank.check.checked = true
bank.check.scripts.OnClick(bank.check)
check(game.addons.EasyBank.enabled, "ticking turns it on for this character")
equal(bank.state.text, "|cffff9933Turns on on the next /reload|r", "on the next /reload")
local reload
for _, frame in ipairs(game.frames) do
    if frame.text == "Reload" then reload = frame end
end
check(reload and reload.shown, "the Reload button shows")
reload.scripts.OnClick(reload)
equal(game.reloads, 1, "and reloads")

game.printed = {}
row.open.scripts.OnClick(row.open)
check(not window:IsShown(), "Open closes the window")
equal(game.ran[#game.ran], "ezr:book", "and opens the addon's")

SlashCmdList.COXASTOOLKIT("minimap")
equal(CoxasToolkitDB.minimap.hide, true, "/coxa minimap hides the minimap button")

---------------------------------------------------------------------------
-- The minimap bar and grouping
---------------------------------------------------------------------------
for _, fn in ipairs(game.timers) do fn() end
local button = LibDBIcon10_EasyRecipe
equal(button.alpha, 0, "EasyRecipe's minimap button is made invisible")
equal(button.mouse, false, "and unclickable")
check(button.shown, "but not hidden: showing it stays EasyRecipe's own setting")

game.addons.EasyBank.loaded = false
ns.Minimap.ToggleBar()
check(ns.Minimap.BarShown(), "the bar opens")
local icons = {}
for _, frame in ipairs(game.frames) do
    local entry = rawget(frame, "entry")
    if entry and rawget(frame, "texture") and frame.shown then icons[#icons + 1] = frame end
end
equal(#icons, 1, "with an icon for each addon that is on")
local icon = icons[1]
equal(icon.entry.title, "EasyRecipe", "EasyRecipe's")
equal(icon.texture.texture, [[Interface\AddOns\CoxasToolkit\Media\Collection\EasyRecipe]], "with its icon")

local lines = {}
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
icon.scripts.OnEnter(icon)
equal(lines[1], "EasyRecipe", "its tooltip has its name")
equal(lines[2], ezr.what, "what it does")
equal(lines[3], "Left-click: open", "how to open it")
equal(lines[4], "Right-click: options", "and its options")

icon.scripts.OnClick(icon, "RightButton")
equal(game.ran[#game.ran], "ezr:config", "right-click opens its options")
check(not ns.Minimap.BarShown(), "and closes the bar")
ns.Minimap.ToggleBar()
icon.scripts.OnClick(icon, "LeftButton")
equal(game.ran[#game.ran], "ezr:book", "left-click opens it")

game.addons.EasyRecipe.loaded = false
game.printed = {}
ns.Minimap.ToggleBar()
check(not ns.Minimap.BarShown(), "with nothing on, no bar")
check(Printed("None of the collection's addons is on"), "but a word in the chat")
game.addons.EasyRecipe.loaded = true

SlashCmdList.COXASTOOLKIT("group")
equal(button.alpha, 1, "/coxa group gives the button back")
equal(button.mouse, true, "clickable as it was")
check(Printed("back on the minimap"), "and says so")
SlashCmdList.COXASTOOLKIT("group")
equal(button.alpha, 0, "and groups it again")
check(not CoxasToolkitDB.minimap.hide, "grouping shows the toolkit's own button")

---------------------------------------------------------------------------
-- An addon that isn't installed, as in Zul's Toolkit
---------------------------------------------------------------------------
game.addons.EasyBank = nil
game.printed = {}
SlashCmdList.COXASTOOLKIT("list")
check(Printed("https://www.curseforge.com/wow/addons/easybank"), "/coxa list gives where to get it")

if not window:IsShown() then SlashCmdList.COXASTOOLKIT("") end
bank = RowOf("EasyBank")
equal(bank.icon.texture, [[Interface\AddOns\CoxasToolkit\Media\Collection\EasyBank]], "its icon shows all the same")
check(bank.missing.shown and not bank.check.shown, "with how to get it instead of the buttons")
local said = {}
GameTooltip.AddLine = function(_, text) said[#said + 1] = text end
bank.scripts.OnEnter(bank)
local found = false
for _, text in ipairs(said) do
    if tostring(text):find("CurseForge app", 1, true) then found = true end
end
check(found, "and its tooltip says how to install it")

for _, file in ipairs({ "EasyRecipe", "EasyBank" }) do
    local f = io.open("Media/Collection/" .. file .. ".tga", "rb")
    check(f ~= nil, "the toolkit has its own copy of " .. file .. "'s icon")
    if f then f:close() end
end

io.write(("%d checks, %d failed\n"):format(checks, failures))
if failures > 0 then os.exit(1) end
