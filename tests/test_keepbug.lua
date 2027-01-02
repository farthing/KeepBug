-- KeepBug: catching errors from the first moment, counting repeats, blocked actions, sessions,
-- the list window, the lines in chat, and stepping aside for BugGrabber.
local T = {}

local function Said(text)
    for _, line in ipairs(Stub.chat) do
        if tostring(line):find(text, 1, true) then return true end
    end
    return false
end

-- (first a client that allows the hook; Forever, which doesn't, further down)
function T.before() Stub.hookAll = true end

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

    -- Whose error it is. The lines are those of real errors (2026-12-26 to 30), with two other addons' handlers in front
    local ours = geterrorhandler()
    Stub.stack = "[Interface/AddOns/!KeepBug/Grabber.lua]:9: in function <x>\n[C]: in function 'seterrorhandler'\n"
        .. "[Interface/AddOns/ForeverCore/Core/SafeCall.lua]:630: in function <y>"
    seterrorhandler(ours)
    Stub.stack = "[C]: in function 'seterrorhandler'\n[C]: in function 'pcall'\n[Interface/AddOns/ForeverForge/Core/Errors.lua]:954: in function <z>"
    seterrorhandler(ours)
    Stub.stack = nil
    local HANDLERS = { "[C]: in function 'pcall'", "[Interface/AddOns/ForeverCore/Core/SafeCall.lua]:576: in function <y>",
        "[Interface/AddOns/ForeverForge/Core/Errors.lua]:902: in function <z>" }
    local function Caught(message, handlers, ...)
        Stub.errorCallers = {}
        for _, line in ipairs(handlers) do table.insert(Stub.errorCallers, line) end
        for _, line in ipairs({ ... }) do table.insert(Stub.errorCallers, line) end
        ours(message)
        Stub.errorCallers = nil
        return G.All()[#G.All()]
    end
    local MICRO = "[Interface/AddOns/Blizzard_MicroMenu/Shared/MicroMenuContainer.lua]:137: in function 'GetEdgeButton'"
    for what, handlers in pairs({ ["behind other handlers"] = HANDLERS, ["with no other handler"] = {} }) do
        local cut = Caught("...Ons/Blizzard_MicroMenu/Shared/MicroMenuContainer.lua:137: attempt " .. what, handlers, "[C]: ?", MICRO)
        eq(cut.addon, "Blizzard_MicroMenu", "a path cut short, " .. what)
        eq(cut.stack, MICRO .. "\n", "the stack starts where it failed, " .. what)
        eq(cut.locals, "locals of " .. MICRO, "and the locals are from there, " .. what)
        -- An addon that hands its own failure to the handler
        local FAULT = "[Interface/AddOns/KeepUI/Core/Init.lua]:30: in function 'Fault'"
        local told = Caught("skin an alert: Cannot set tex coords " .. what, handlers, "[C]: in function 'pcall'", FAULT, "[C]: ?", MICRO)
        eq(told.addon, "KeepUI", "a failure an addon reports itself, " .. what)
        eq(told.locals, "locals of " .. FAULT, "its locals, " .. what)
    end
    local HERS = "[Interface/AddOns/ForeverForge/Core/Errors.lua]:12: in function 'Broken'"
    local own = Caught("no path here", HANDLERS, "[C]: ?", HERS)
    check(own.addon == "ForeverForge" and own.stack == HERS .. "\n", "an error in the very file that has a handler is still its own")
    check(Caught("nothing left", {}).stack:find("Grabber"), "with nothing behind the handler the whole stack is kept")
    Stub.addons = { OpenMap = true }
    eq(Caught("GetAuraDataByIndex(): Auras cannot be accessed when secret while tainted by 'OpenMap'", HANDLERS, "[C]: ?", MICRO).addon,
        "OpenMap", "the addon the game itself names")
    eq(Caught("odd: tainted by '*** ForceTaint_Strong ***'", HANDLERS, "[C]: ?", MICRO).addon, "Blizzard_MicroMenu", "if there is one of that name")
    Stub.stack = "[Interface/AddOns/Blizzard_EditMode/Shared/EditModeManager.lua]:1484: in function <x>"
    Stub.fire("ADDON_ACTION_BLOCKED", "KeepUI_Bars", "MainActionBar:SetPointBase()")
    eq(G.All()[#G.All()].addon, "KeepUI_Bars", "a blocked action is listed under the addon that was blocked")
    Stub.stack = nil

    -- What tests\fuzz.py found (0.3.3). The stack or the locals can't be had: the error is kept without
    local stack, locals = debugstack, debuglocals
    debuglocals = function() error("no locals") end
    ours("without locals")
    debugstack = function() error("no stack") end
    ours("without a stack")
    debugstack, debuglocals = stack, locals
    local list = G.All()
    check(list[#list - 1].message == "without locals" and list[#list - 1].stack and not list[#list - 1].locals, "no locals: kept, with its stack")
    check(list[#list].message == "without a stack", "no stack: kept")
    -- Values the game keeps secret, which can only be handed on
    local function Refuse() error("secret") end
    local secret = setmetatable({}, { __concat = Refuse, __index = Refuse, __tostring = Refuse })
    issecretvalue = function(value) return rawequal(value, secret) end
    ours(secret)
    Stub.fire("ADDON_ACTION_BLOCKED", secret, secret)
    Stub.fire("LUA_WARNING", 0, secret)
    issecretvalue = nil
    for i = 0, 2 do check(list[#list - i].message:find("keeps secret"), "a secret message is said to be one, " .. i) end
    -- Something endless is cut, once
    ours(("x"):rep(500000))
    local long = list[#list].message
    check(#long < 20100 and long:find("500000 characters in all"), "a huge message is cut, and says so")
    ns = Stub.reload()
    G, Sack = ns.Grabber, ns.Sack
    list, ours = G.All(), geterrorhandler()
    eq(list[#list].message, long, "a reload doesn't cut it again")
    -- An error that comes again and again while its text is selected in the list
    ours("every frame")
    Sack.Open("session")
    local box
    for _, frame in ipairs(Stub.frames) do if rawget(frame, "current") then box = frame end end
    local shown = box.current
    box:SetFocus()
    ours("every frame")
    ours("another one meanwhile")
    eq(box.current, shown, "a selection is left alone")
    box:ClearFocus()
    box.scripts.OnEditFocusLost(box)
    check(box.current:find("every frame", 1, true) and box.current:find("(x2)", 1, true), "and the text is up to date once that is done")
    ours("one more")
    check(box.current:find("one more", 1, true), "with nothing selected the newest shows at once")
    SlashCmdList.KEEPBUG("")
    -- A spoilt file
    KeepBugDB.errors = { 5, "x", { session = 1 }, false, { message = "good", stack = 5, addon = {}, count = "x" } }
    ns = Stub.reload()
    G, Sack = ns.Grabber, ns.Sack
    eq(#G.All(), 1, "only what is an error is left of a spoilt file")
    check(Sack.Format(G.All()[1], true):find("Lua error  (x1)", 1, true), "and it can be shown")
    eq(G.AddonOf("AddOns/\n[Interface/AddOns/Real/A.lua]:1: x"), "Real", "an addon's name is never read across a line's end")

    -- Clearing
    SlashCmdList.KEEPBUG("clear")
    eq(#G.All(), 0, "/bug clear forgets everything")

    -- Too many different errors in one session: the rest are cut off
    G.MAX_SESSION = 5
    for i = 1, 8 do geterrorhandler()("flood " .. i) end
    eq(#G.All(), 5, "a flood is cut off")
    eq(G.Dropped(), 3, "and counted")

    -- A game that won't let the setting of error handlers be hooked: all the rest works (0.3.3 didn't load)
    Stub.hookAll = nil
    KeepBugDB.errors = {}
    ns = Stub.reload()
    G = ns.Grabber
    check(G.hookProblem and KeepBugDB.hookProblem and G.Session() == KeepBugDB.session, "no hook: loaded all the same, and the reason is kept")
    check(KeepBugMinimapButton ~= nil, "with the spider on the minimap")
    ours = G.Handler
    seterrorhandler(function() end) -- (somebody else's, in front)
    eq(Caught("behind strangers", HANDLERS, "[C]: ?", MICRO).addon, "Blizzard_MicroMenu", "whose error it is, without the hook")
    eq(Caught("told by an addon", HANDLERS, "[C]: in function 'pcall'", "[Interface/AddOns/KeepUI/Core/Init.lua]:30: in function 'Fault'", MICRO).addon,
        "KeepUI", "and one an addon reports itself")

    -- A blocked action the game tells only in chat: a window opened or closed in combat (0.3.5)
    local stack, locals = debugstack, debuglocals
    local MINE = "[Interface/AddOns/!KeepBug/Grabber.lua]:9: in function <x>"
    local PANEL = "[Interface/AddOns/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua]:"
    local function Blocked(...)
        local lines = { MINE, "[C]: in function 'pcall'", MINE, "[C]: in function 'pcall'", MINE, "[C]: in function 'DisplayInterfaceActionBlockedMessage'", ... }
        debugstack = function(level) return table.concat(lines, "\n", level or 1) .. "\n" end
        -- (asked from two calls further in than the stack)
        debuglocals = function(level) return lines[level - 2] and lines[level - 2]:find("UIPanel'") and "frame = CharacterFrame {\n 0 = <userdata>\n}\n" or "other = 1" end
        local before = #G.All()
        DisplayInterfaceActionBlockedMessage()
        debugstack, debuglocals = stack, locals
        return G.All()[#G.All()], #G.All() - before
    end
    local KEY = "[Interface/AddOns/Blizzard_GameMenuEsc/Blizzard_GameMenuEsc.lua]:110: in function 'ToggleGameMenu'"
    CharacterFrame = { selectedTab = 1, fine = 2 }
    HideUIPanel = function() end
    issecurevariable = function(a, b)
        if a == CharacterFrame and b == "selectedTab" then return false, "SomeBars" end
        if a == "HideUIPanel" then return false, "SomeHooks" end
        return true
    end
    local entry, more = Blocked(PANEL .. "856: in function <y>", PANEL .. "932: in function 'HideUIPanel'", KEY)
    eq(more, 1, "a refusal told only in chat is caught")
    eq(entry.kind, "blocked", "as a blocked action")
    check(entry.message:find("An addon the game doesn't name was blocked from closing CharacterFrame in combat", 1, true), "what was being done: " .. entry.message)
    check(entry.stack:find(PANEL .. "856", 1, true) == 1, "the stack starts in the game's own code: " .. entry.stack)
    check(entry.locals:find("CharacterFrame.selectedTab: SomeBars", 1, true) and entry.locals:find("HideUIPanel: SomeHooks", 1, true)
        and not entry.locals:find("fine", 1, true), "what addons wrote of it: " .. entry.locals)
    entry, more = Blocked(PANEL .. "856: in function <y>", PANEL .. "932: in function 'HideUIPanel'", KEY)
    check(more == 0 and entry.count == 2, "again: counted, though the game's line comes only once")
    entry = Blocked(PANEL .. "856: in function <y>", PANEL .. "890: in function 'ShowUIPanel'", "[Interface/AddOns/SomeMap/Map.lua]:5: in function 'Open'", KEY)
    check(entry.addon == "SomeMap" and entry.message:find("SomeMap was blocked from opening CharacterFrame", 1, true), "an addon in the chain is named: " .. entry.message)
    entry, more = Blocked("[Interface/AddOns/Blizzard_Game/Mainline/EventImplementation.lua]:377: in function 'HandleActionBlocked'")
    eq(more, 0, "one that came as an event isn't listed twice")
    entry = Blocked("[Interface/AddOns/Blizzard_GamepadSmartNavigation/SecureHelper.lua]:77: in function <z>")
    check(entry.message:find("an interface action", 1, true), "the controller's: " .. entry.message)
    CharacterFrame, HideUIPanel, issecurevariable = nil, nil, nil
    check(KeepBugDB.blockedProblem == nil, "the hook was taken")
    -- A client that refuses this hook too: loaded all the same, and the reason is kept
    local hook = hooksecurefunc
    hooksecurefunc = function(name, ...)
        if name == "DisplayInterfaceActionBlockedMessage" then error("forbidden for hooking") end
        return hook(name, ...)
    end
    ns = Stub.reload()
    hooksecurefunc = hook
    G = ns.Grabber
    check(KeepBugMinimapButton and G.Session() == KeepBugDB.session and KeepBugDB.blockedProblem:find("forbidden"), "the hook refused: said, and the rest works")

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
