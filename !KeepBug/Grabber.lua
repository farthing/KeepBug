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
--                Also the blocked actions the game tells only in chat ("Interface action failed
--                because of an AddOn") and sends no event for: a game window opened or closed in
--                combat with addon code somewhere in the chain (Refused, below)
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

local MAX_TEXT = 20000 -- characters kept of one message, stack or list of locals

-- A value the game hides from addons ("secret") can't be compared, searched or kept
local function Hidden(value)
    return issecretvalue ~= nil and issecretvalue(value) and true or false
end

local function Text(value)
    if Hidden(value) then return "(a value the game keeps secret)" end
    if value == nil then return nil end
    local ok, text = pcall(tostring, value)
    if ok and Hidden(text) then return "(a value the game keeps secret)" end
    if not ok or type(text) ~= "string" then return "(something that can't be written out)" end
    if #text > MAX_TEXT + 100 then -- (a text cut before, with its last line, is left as it is)
        -- (not in the middle of a letter of several bytes)
        text = text:sub(1, MAX_TEXT):gsub("[\192-\255][\128-\191]*$", "") .. "\n(cut here: " .. #text .. " characters in all)"
    end
    return text
end

local function IsAddon(name)
    local exists = C_AddOns and C_AddOns.DoesAddOnExist
    if exists then return exists(name) and true or false end
    return GetAddOnInfo ~= nil and select(5, GetAddOnInfo(name)) ~= "MISSING"
end

-- The addon an error belongs to: the one the game itself names ("tainted by 'Name'"), or else
-- that of the first file path in it ("Interface/AddOns/Name/...")
function Grabber.AddonOf(message, stack)
    local named = message and message:match("tainted by '([^']+)'")
    if named then
        local ok, there = pcall(IsAddon, named)
        if ok and there then return named end
    end
    local text = (message or "") .. "\n" .. (stack or "")
    return text:match("AddOns[/\\]([^/\\\n]+)[/\\]")
end

local function Save(entry)
    local list = db.errors
    list[#list + 1] = entry
    while #list > Grabber.MAX_SAVED do table.remove(list, 1) end
end

-- addon: whose it is, when that is known already
function Grabber.Record(kind, message, stack, locals, addon)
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
        count = 1, time = time(), session = session,
        addon = addon or Grabber.AddonOf(message, stack),
    }
    seen[signature] = entry
    if db then Save(entry) else pending[#pending + 1] = entry end
    -- (while the examples are on show a real error is kept as always, and shows once they are gone)
    if not demo then Tell(entry, true) end
    return entry
end

-- Other addons put handlers of their own in front of KeepBug's and pass each error on. Their
-- calls then lie between KeepBug and the code that failed, and would get the blame. KeepBug
-- loads first, so it hears of each one: the files that set a handler (path -> true).
local handlerFiles = {}

local function FileOf(line)
    return line:match("^%[?([^%]:]*AddOns[/\\][^%]:]+)%]?:%d+")
end

local function NoteHandler()
    for line in debugstack(1):gmatch("[^\n]+") do
        local file = FileOf(line)
        if file and not file:find("!KeepBug", 1, true) then
            handlerFiles[file] = true
            return
        end
    end
end

-- How many of these calls (nearest first) only pass the error on: other addons' handlers, the
-- pcalls round them, and the game's own call into the first handler ("[C]: ?"), which is the last
-- of them. An addon that hands over a failure itself has no such call: its own line ends it.
local function Passing(stack)
    -- (the game wouldn't tell who sets a handler, and somebody has: their functions have no name)
    local guess = Grabber.hookProblem ~= nil and not Grabber.Holding()
    local count, total = 0, 0
    local done = false
    for line in stack:gmatch("[^\n]+") do
        total = total + 1
        if not done then
            local file = FileOf(line)
            if line:find("^%[C%]: %?") then
                count, done = total, true
            elseif (file and (handlerFiles[file] or (guess and line:find("in function <", 1, true)))) or line:find("^%[C%]: in function .x?pcall")
                or line:find("^[%[%(]tail call") then
                count = total
            else
                done = true
            end
        end
    end
    return count < total and count or nil
end

-- The game's error handler while KeepBug has it
local function Handler(err)
    if busy then return end
    busy = true
    -- Each on its own: when the game won't give the locals or the stack, the error is still kept
    local level = 3
    local stack, locals
    pcall(function()
        -- (levels: 1 is this function, 2 the pcall, 3 the handler, 4 who called it; then past
        -- those that only pass the error on, to the code that failed)
        if not debugstack then return end
        local ok, passing = pcall(Passing, debugstack(4, 30, 0))
        if ok and passing then level = 4 + passing end
        stack = Text(debugstack(level))
    end)
    pcall(function() -- (as deep as the one above, so the level is the same)
        if debuglocals then locals = Text(debuglocals(level)) end
    end)
    pcall(Grabber.Record, "error", err, stack, locals)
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

-- What was saved, without anything that is no error (a spoilt file must not stop KeepBug)
local function Sound(list)
    local good = {}
    local function Only(value, kind) return type(value) == kind and value or nil end
    for _, entry in ipairs(type(list) == "table" and list or {}) do
        if type(entry) == "table" and type(entry.message) == "string" then
            entry.message = Text(entry.message)
            entry.stack, entry.locals = Text(Only(entry.stack, "string")), Text(Only(entry.locals, "string"))
            entry.kind, entry.addon = Only(entry.kind, "string") or "error", Only(entry.addon, "string")
            entry.count, entry.time = Only(entry.count, "number") or 1, Only(entry.time, "number") or time()
            entry.session = Only(entry.session, "number") or 0
            good[#good + 1] = entry
        end
    end
    return good
end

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
        local ok, sound = pcall(Sound, db.errors)
        db.errors = ok and sound or {}
        db.hookProblem, db.blockedProblem = Grabber.hookProblem, Grabber.blockedProblem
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
        Grabber.Record(kind, string.format("%s was %s from calling %s", Text(a) or "?", kind, Text(b) or "?"), stack, nil,
            not Hidden(a) and type(a) == "string" and a ~= "" and #a < 100 and a or nil)
    elseif event == "MACRO_ACTION_BLOCKED" or event == "MACRO_ACTION_FORBIDDEN" then
        local kind = event == "MACRO_ACTION_BLOCKED" and "blocked" or "forbidden"
        Grabber.Record(kind, string.format("a macro was %s from calling %s", kind, Text(a) or "?"))
    elseif event == "LUA_WARNING" then
        Grabber.Record("warning", Text(b) or Text(a))
    end
end)

-- ---------------------------------------------------------------------------------------------
-- "Interface action failed because of an AddOn" in chat, and no event (0.3.5). In combat the game lets no
-- addon code open or close its windows: ShowUIPanel and HideUIPanel print that line and stop
-- (UIParentPanelManager.lua, CheckProtectedFunctionsAllowed), and the controller's navigation does the same.
-- The line comes once per load of the interface, the refusals go on. So the function that prints it is followed.
--
-- The game names nobody here. An addon in the chain of calls is named; when there is none, something the game's
-- own code read was written by an addon: what can be found of that goes in front of the locals.
-- ---------------------------------------------------------------------------------------------
local CHAIN = { "ToggleGameMenu", "CloseAllWindows", "CloseWindows", "CloseAllBags", "CloseBackpack", "CloseBag", "ShowUIPanel",
    "HideUIPanel", "UpdateUIPanelPositions", "FRAME_THAT_OPENED_BAGS", "UIPanelWindows" }
local MAX_MARKS = 40

-- What addons have written of all that such a call reads: "name: addon", a line each
local function Marks(stack, window)
    local lines, done = {}, {}
    local function Ask(label, ...)
        if done[label] or #lines >= MAX_MARKS then return end
        done[label] = true
        local secure, addon = issecurevariable(...)
        if not secure then lines[#lines + 1] = label .. ": " .. (Text(addon) or "?") end
    end
    local function Fields(name)
        local frame = _G[name]
        if type(frame) ~= "table" then return end
        for key in pairs(frame) do
            if not Hidden(key) and type(key) == "string" then Ask(name .. "." .. key, frame, key) end
        end
    end
    for name in stack:gmatch("in function '([%a_][%w_]*)'") do
        if rawget(_G, name) ~= nil then Ask(name, name) end
    end
    for _, name in ipairs(CHAIN) do Ask(name, name) end
    if window then
        Ask(window, window)
        pcall(Fields, window)
    end
    pcall(Fields, "ContainerFrameCombinedBags")
    for i = 1, NUM_CONTAINER_FRAMES or 13 do pcall(Fields, "ContainerFrame" .. i) end
    return table.concat(lines, "\n")
end

local function Refused()
    local stack, window, doing, locals, addon
    pcall(function()
        -- (one line is one level, for debuglocals too: 1 is this function)
        local all = debugstack(1, 60, 0)
        if Hidden(all) then return end
        local lines, level = {}, 0
        for line in all:gmatch("[^\n]+") do
            level = level + 1
            local file = FileOf(line)
            -- (KeepBug's own calls and the game's into them come first)
            if #lines > 0 or (file and not file:find("!KeepBug", 1, true)) then
                lines[#lines + 1] = line
                local panel = line:match("in function '(%a+)UIPanel'")
                if not doing and (panel == "Show" or panel == "Hide") then
                    doing = panel == "Show" and "opening" or "closing"
                    pcall(function() -- (two levels further in)
                        local found = debuglocals(level + 2)
                        if not Hidden(found) then window = found:match("frame = ([%a_][%w_]*) {") end
                    end)
                end
                local name = file and file:match("AddOns[/\\]([^/\\]+)")
                if name and not addon and not name:find("^Blizzard_") then addon = name end
            end
        end
        if #lines > 0 then stack = Text(table.concat(lines, "\n") .. "\n") end
    end)
    -- (the game's own answer to ADDON_ACTION_BLOCKED and its kin prints the same line: KeepBug has those already)
    if stack and (stack:find("EventImplementation.lua", 1, true) or stack:find("UIParent_OnEvent", 1, true)) then return end
    if issecurevariable then
        pcall(function()
            local marks = Marks(stack or "", window)
            locals = marks ~= "" and "Written by addons (not all of it matters):\n" .. Text(marks) or nil
        end)
    end
    Grabber.Record("blocked", string.format("%s was blocked from %s in combat (the game says so only in chat)", addon or "An addon the game doesn't name",
        doing and (doing .. " " .. (window or "a window")) or "an interface action"), stack, locals, addon)
end

-- Last in the file and guarded: whatever the game makes of it, KeepBug itself is loaded by now (0.3.3 did
-- this first thing, and nothing after it was there)
if not Grabber.idle and seterrorhandler and debugstack then
    local ok, why = pcall(function()
        hooksecurefunc("seterrorhandler", function() pcall(NoteHandler) end)
    end)
    if not ok then Grabber.hookProblem = Text(why) or "?" end
end

do
    local ok, why = pcall(function()
        hooksecurefunc("DisplayInterfaceActionBlockedMessage", function() pcall(Refused) end)
    end)
    if not ok then Grabber.blockedProblem = Text(why) or "?" end
end
