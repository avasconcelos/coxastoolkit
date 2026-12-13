--------------------------------------------------------------------------------
-- The collection: one entry per addon, data only. Adding an addon to the
-- toolkit is one more entry here, and its CurseForge slug in .pkgmeta's
-- optional-dependencies.
--
--   addon   : its folder (its .toc's name)
--   title   : its name, as in the game
--   short   : the shortcut after /coxa
--   slug    : its CurseForge slug (curseforge.com/wow/addons/<slug>)
--   command : its own slash command, shown in the lists
--   slash   : its SlashCmdList key
--   open    : what to pass its slash command to open its window (nil: none)
--   options : what to pass it to open its options (nil: none)
--   minimap : global names of its minimap buttons (grouped into the toolkit's)
--   what    : one line about it
--
-- Its icon is the toolkit's own copy, Media\Collection\<addon>.tga (the same
-- as the addon's Media\Icon.tga), so it shows whether the addon is installed
-- or not. When an addon's icon changes, copy it here too.
--------------------------------------------------------------------------------

local _, ns = ...
local L = ns.L

local Collection = {
    {
        addon = "EasyRecipe",
        title = "EasyRecipe",
        slug = "easy-recipe",
        short = "ezr",
        command = "/ezr",
        slash = "EASYRECIPE",
        open = "book",
        options = "config",
        minimap = { "LibDBIcon10_EasyRecipe" },
        what = L["The book of recipes, reagents and where they drop, in item tooltips."],
    },
    {
        addon = "EasyBank",
        title = "EasyBank",
        slug = "easybank",
        short = "eb",
        command = "/eb",
        slash = "EASYBANK",
        open = "",
        minimap = { "LibDBIcon10_EasyBank" },
        what = L["What every character keeps in the bank and in the bags, from anywhere."],
    },
}
ns.Collection = Collection

local byShort = {}
for _, entry in ipairs(Collection) do byShort[entry.short] = entry end

function Collection.Find(short)
    return short and byShort[short:lower()]
end

function Collection.State(entry)
    return ns.AddOns.State(entry.addon)
end

function Collection.URL(entry)
    return "https://www.curseforge.com/wow/addons/" .. entry.slug
end

-- The addon's icon: the toolkit's own copy, there whether it's installed or
-- not. An addon without one in the toolkit shows its .toc's.
function Collection.Icon(entry)
    if entry.slug then return [[Interface\AddOns\CoxasToolkit\Media\Collection\]] .. entry.addon end
    return ns.AddOns.Metadata(entry.addon, "IconTexture") or ns.FALLBACK_ICON
end

-- The game's icons have a dark border drawn in: cut off, so they line up
-- with icons painted to the edge.
function Collection.SetIcon(texture, entry)
    local icon = Collection.Icon(entry)
    texture:SetTexture(icon)
    if type(icon) == "string" and icon:lower():find("^interface[\\/]icons[\\/]") then
        texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    else
        texture:SetTexCoord(0, 1, 0, 1)
    end
end

-- Runs the addon's own slash command with these arguments; false and why
-- when it can't (not running, or it no longer answers to that command).
function Collection.Run(entry, args)
    local state = Collection.State(entry)
    if not state.loaded then
        local why = state.exists and L["%s isn't loaded: /coxa shows the collection."]
            or L["%s isn't installed: /coxa shows the collection."]
        return false, why:format(entry.title)
    end
    local fn = SlashCmdList and SlashCmdList[entry.slash]
    if type(fn) ~= "function" then
        return false, L["%s doesn't answer to %s any more."]:format(entry.title, entry.command)
    end
    local ok, err = pcall(fn, args or "")
    if not ok then ns.Print(tostring(err)) end
    return true
end

-- An addon without a window opens its options, and one without options its window.
function Collection.Open(entry)
    if entry.open ~= nil then return Collection.Run(entry, entry.open) end
    if entry.options ~= nil then return Collection.Options(entry) end
    return false
end

function Collection.Options(entry)
    if entry.options == nil then return Collection.Open(entry) end
    if ns.InCombat() then return false, L["The options can't be opened in combat."] end
    return Collection.Run(entry, entry.options)
end

-- The same, saying in the chat what went wrong.
function Collection.Do(action, entry)
    local ok, err = Collection[action](entry)
    if not ok and err then ns.Print(err) end
    return ok
end
