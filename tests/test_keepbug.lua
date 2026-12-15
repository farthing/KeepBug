-- KeepBug: catching errors from the first moment, counting repeats, blocked actions, sessions,
-- the list window, the lines in chat, and stepping aside for BugGrabber.
local T = {}

local function Said(text)
    for _, line in ipairs(Stub.chat) do
        if tostring(line):find(text, 1, true) then return true end
    end
    return false
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    local G, Sack, Chat = ns.Grabber, ns.Sack, ns.Chat

    check(G.Holding(), "KeepBug holds the game's error handler from its first file on")
    eq(KeepBugDB.session, 1, "the first session")

    -- An error before login (another addon loading)
    Stub.stack = "Interface/AddOns/Broken/Broken.lua:3: in main chunk"
    geterrorhandler()("Interface/AddOns/Broken/Broken.lua:3: attempt to index a nil value")
    local first = G.All()[1]
    check(first and first.kind == "error", "an error is caught")
    eq(first.addon, "Broken", "its addon is read from the path")
    eq(first.session, 1, "it belongs to this session")
    check(first.stack and first.stack:find("main chunk"), "with its stack")
    check(first.locals ~= nil, "and its locals")

    -- The same error again is counted, not kept twice
    geterrorhandler()("Interface/AddOns/Broken/Broken.lua:3: attempt to index a nil value")
    eq(#G.All(), 1, "a repeat is not a new entry")
    eq(first.count, 2, "it is counted")

    -- Login: what loading brought is said
    Stub.chat = {}
    Stub.fire("PLAYER_LOGIN")
    check(Said("1 error(s)"), "the errors of loading are told at login")

    -- Blocked and forbidden actions
    Stub.stack = nil
    Stub.fire("ADDON_ACTION_BLOCKED", "SomeBars", "SetPoint()")
    Stub.fire("ADDON_ACTION_FORBIDDEN", "SomeAddon", "CopyToClipboard()")
    Stub.fire("LUA_WARNING", 0, "something odd")
    local kinds = {}
    for _, entry in ipairs(G.All()) do kinds[#kinds + 1] = entry.kind end
    eq(table.concat(kinds, ","), "error,blocked,forbidden,warning", "every kind is caught")
    check(G.All()[2].message:find("SomeBars was blocked from calling SetPoint"), "a blocked action reads plainly")

    -- A new error after login: one line in chat, then quiet for a while (the blocked actions
    -- above just had their line)
    Stub.advance(11)
    Stub.chat = {}
    geterrorhandler()("Interface/AddOns/Other/A.lua:1: boom")
    check(Said("an error") and Said("/bug"), "a new error is said in chat")
    Stub.chat = {}
    geterrorhandler()("Interface/AddOns/Other/A.lua:2: boom again")
    check(not Said("/bug"), "a second one at once is not (no flood)")

    -- /bug chat switches the lines off, and on again
    SlashCmdList.KEEPBUG("chat")
    check(not Chat.On() and KeepBugDB.chat == false, "/bug chat switches the lines off")
    Stub.advance(11)
    Stub.chat = {}
    geterrorhandler()("Interface/AddOns/Other/A.lua:3: quiet")
    check(not Said("/bug to see it"), "nothing is said then")
    eq(G.All()[#G.All()].message, "Interface/AddOns/Other/A.lua:3: quiet", "but it is caught all the same")
    SlashCmdList.KEEPBUG("chat")
    check(Chat.On(), "and on again")

    -- The window, in KeepBug's own look
    SlashCmdList.KEEPBUG("")
    check(Sack.IsShown(), "/bug opens the list")
    check(KeepBugWindow ~= nil, "its window")
    local text = Sack.Format(G.All()[1], true)
    check(text:find("Lua error in Broken") and text:find("x2") and text:find("Locals:"), "an entry as text: " .. text)
    eq(#Sack.Entries("session"), #G.All(), "this session's errors")
    eq(#Sack.Entries("last"), 0, "none from a last session yet")
    SlashCmdList.KEEPBUG("")
    check(not Sack.IsShown(), "/bug again closes it")

    -- An unknown word: the commands are listed
    Stub.chat = {}
    SlashCmdList.KEEPBUG("what")
    check(Said("/bug clear") and not Sack.IsShown(), "an unknown word lists the commands")

    -- A reload: a new session; the old errors are the last session's
    local count = #G.All()
    ns = Stub.reload()
    G, Sack = ns.Grabber, ns.Sack
    eq(KeepBugDB.session, 2, "the next session")
    eq(#Sack.Entries("last"), count, "last session's errors are kept")
    eq(#Sack.Entries("session"), 0, "this session starts clean")
    geterrorhandler()("Interface/AddOns/Broken/Broken.lua:3: attempt to index a nil value")
    eq(#Sack.Entries("session"), 1, "an error seen last session is new in this one")

    -- Clearing
    SlashCmdList.KEEPBUG("clear")
    eq(#G.All(), 0, "/bug clear forgets everything")

    -- Too many different errors in one session: the rest are cut off
    G.MAX_SESSION = 5
    for i = 1, 8 do geterrorhandler()("flood " .. i) end
    eq(#G.All(), 5, "a flood is cut off")
    eq(G.Dropped(), 3, "and counted")

    -- With BugGrabber installed, KeepBug leaves the handler alone
    BugGrabber = {}
    Stub.chat = {}
    ns = Stub.reload()
    check(ns.Grabber.idle, "BugGrabber there: KeepBug is idle")
    check(not ns.Grabber.Holding(), "and doesn't take the handler")
    check(Said("BugGrabber is installed"), "and says so at login")
    BugGrabber = nil
end

return T
