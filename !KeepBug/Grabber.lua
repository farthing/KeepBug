-- KeepBug: the catcher. KeepBug is an error catcher and an error list in one addon.
-- (BugGrabber and BugSack, which split the two jobs, are all rights reserved: nothing of them
-- was read into this. The idea of a first-loading catcher is theirs, and is credited in
-- CREDITS.md. KeepBug began on 2026-12-12 as a part of KeepUI and is an addon of its own
-- since 0.3.0.)
--
-- Why the folder is "!KeepBug" and needs nothing: the game loads addons that don't depend on
-- each other in the order of their folder names, and "!" comes before every letter. Loaded
-- first, KeepBug catches the errors other addons make while they load.
--
-- What it catches:
--   "error"      a Lua error in any addon (the game's error handler, seterrorhandler)
--   "blocked"    the game refused a protected action from an addon (ADDON_ACTION_BLOCKED:
--                a protected frame touched in combat, mostly) or from a macro
--   "forbidden"  the same, for calls addons may never make (ADDON_ACTION_FORBIDDEN; on
--                Forever: the combat log, the clipboard ...)
--   "warning"    a Lua warning from the game (LUA_WARNING)
-- The same error again in one session is counted, not stored again. Each load of the
-- interface is a session (numbered); the newest MAX_SAVED errors are kept between sessions.
--
-- When BugGrabber is installed (it loads before KeepBug, "!B" before "!K"), KeepBug leaves
-- the game's error handler to it and says so once: two catchers would fight over it.
local ADDON, ns = ...

local Grabber = {}
ns.Grabber = Grabber

Grabber.MAX_SAVED = 500       -- errors kept between sessions (the oldest go first)
Grabber.MAX_SESSION = 300     -- different errors kept in one session (a flood is cut off)

local db                      -- KeepBugDB, once the game has loaded it
local session                 -- this session's number
local pending = {}            -- errors caught before the saved data was there
local seen = {}               -- this session: signature -> its entry
local newCount = 0            -- different errors this session
local dropped = 0             -- errors past MAX_SESSION
local listeners = {}
local busy = false            -- (an error while recording one is not recorded)

-- fn(entry, isNew, quiet) after each error caught (quiet: only the count, nothing to say in chat);
-- fn(nil) when the list was emptied or is another one
function Grabber.Listen(fn)
    listeners[#listeners + 1] = fn
end

local demo -- the examples of /bug demo, while they are on show (Demo.lua)

local function Tell(entry, isNew, quiet)
    for _, fn in ipairs(listeners) do pcall(fn, entry, isNew, quiet) end
end

local function Text(value)
    if value == nil then return nil end
    local ok, text = pcall(tostring, value)
    if ok and type(text) == "string" then return text end
    return "(something that can't be written out)"
end

-- The addon an error is in, from the first file path in it ("Interface/AddOns/Name/...")
function Grabber.AddonOf(message, stack)
    local text = (message or "") .. "\n" .. (stack or "")
    return text:match("AddOns[/\\]([^/\\]+)[/\\]")
end

local function Save(entry)
    local list = db.errors
    list[#list + 1] = entry
    while #list > Grabber.MAX_SAVED do table.remove(list, 1) end
end

function Grabber.Record(kind, message, stack, locals)
    message = Text(message) or "(no message)"
    local signature = kind .. "\0" .. message .. "\0" .. (stack or "")
    local entry = seen[signature]
    if entry then
        entry.count = entry.count + 1
        entry.last = time()
        if not demo then Tell(entry, false) end
        return entry
    end
    if newCount >= Grabber.MAX_SESSION then
        dropped = dropped + 1
        return nil
    end
    newCount = newCount + 1
    entry = {
        kind = kind, message = message, stack = stack, locals = locals,
        count = 1, time = time(), session = session, addon = Grabber.AddonOf(message, stack),
    }
    seen[signature] = entry
    if db then Save(entry) else pending[#pending + 1] = entry end
    -- (while the examples are on show a real error is kept as always, and shows once they are gone)
    if not demo then Tell(entry, true) end
    return entry
end

-- The game's error handler while KeepBug has it
local function Handler(err)
    if busy then return end
    busy = true
    pcall(function()
        -- (level 3: past this handler and the game's call into it, at the code that failed)
        local stack = debugstack and Text(debugstack(3)) or nil
        local locals = debuglocals and Text(debuglocals(3)) or nil
        Grabber.Record("error", err, stack, locals)
    end)
    busy = false
end
Grabber.Handler = Handler

-- (C_AddOns on today's clients; the plain function on older ones)
local IsLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
Grabber.idle = (BugGrabber ~= nil) or (IsLoaded and IsLoaded("!BugGrabber")) or false
if not Grabber.idle and seterrorhandler then
    seterrorhandler(Handler)
end

-- Whether KeepBug holds the game's error handler right now
function Grabber.Holding()
    return geterrorhandler and geterrorhandler() == Handler or false
end

function Grabber.Session() return session end
-- KeepBugDB once the game has loaded it (nil before): the minimap button keeps its place there
function Grabber.DB() return db end
function Grabber.Dropped() return dropped end

-- Every error kept, oldest first (those of before the saved data loaded too)
function Grabber.All()
    if demo then return demo end
    if db then return db.errors end
    return pending
end

function Grabber.Clear()
    if demo then -- (only the examples: the real list is not touched)
        demo = {}
        Tell(nil, false)
        return
    end
    if db then db.errors = {} end
    pending = {}
    seen = {}
    newCount, dropped = 0, 0
    Tell(nil, false)
end

-- Shows this list of entries in place of the real one; nil: the real one again. Nothing of it is saved.
function Grabber.SetDemo(list)
    demo = list
    Tell(nil, false)
    for _, entry in ipairs(Grabber.All()) do
        if entry.session == session then Tell(entry, true, true) end
    end
end

function Grabber.InDemo() return demo ~= nil end

-- ---------------------------------------------------------------------------------------------
local events = CreateFrame("Frame")
for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
    "MACRO_ACTION_BLOCKED", "MACRO_ACTION_FORBIDDEN", "LUA_WARNING" }) do
    pcall(events.RegisterEvent, events, event)
end

events:SetScript("OnEvent", function(_, event, a, b)
    if event == "ADDON_LOADED" then
        if a ~= ADDON then return end
        KeepBugDB = type(KeepBugDB) == "table" and KeepBugDB or {}
        db = KeepBugDB
        db.errors = type(db.errors) == "table" and db.errors or {}
        db.session = (tonumber(db.session) or 0) + 1
        session = db.session
        for _, entry in ipairs(pending) do
            entry.session = session
            Save(entry)
        end
        pending = {}
    elseif event == "PLAYER_LOGIN" then
        -- Another addon may have taken the handler since: it is taken back once, and said
        if not Grabber.idle and seterrorhandler and not Grabber.Holding() then
            seterrorhandler(Handler)
            Grabber.retaken = true
        end
    elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        -- (a: the addon the game blames, b: the function it refused)
        local kind = event == "ADDON_ACTION_BLOCKED" and "blocked" or "forbidden"
        local stack = debugstack and Text(debugstack(2)) or nil
        Grabber.Record(kind, string.format("%s was %s from calling %s", Text(a) or "?", kind, Text(b) or "?"), stack)
    elseif event == "MACRO_ACTION_BLOCKED" or event == "MACRO_ACTION_FORBIDDEN" then
        local kind = event == "MACRO_ACTION_BLOCKED" and "blocked" or "forbidden"
        Grabber.Record(kind, string.format("a macro was %s from calling %s", kind, Text(a) or "?"))
    elseif event == "LUA_WARNING" then
        Grabber.Record("warning", Text(b) or Text(a))
    end
end)
