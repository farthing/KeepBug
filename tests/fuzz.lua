-- KeepBug under random use (tests\fuzz.py runs it, many times, each from a seed). After every step the rules
-- at the foot are checked. A broken rule is told once per run, with the step that broke it.
local F = {}

-- A value the game keeps secret from addons: it can be handed on, and nothing else
local secrets = setmetatable({}, { __mode = "k" })
local function Refuse() error("attempt to use a secret value", 2) end
local function Secret()
    local value = setmetatable({}, { __concat = Refuse, __index = Refuse, __len = Refuse, __eq = Refuse, __lt = Refuse, __tostring = Refuse })
    secrets[value] = true
    return value
end

function F.run(load, seed, steps)
    math.randomseed(seed)
    for _ = 1, 5 do math.random() end
    local R = math.random
    local function Any(list) return list[R(#list)] end
    local broken, found = {}, {}
    local step = "loading"
    local function Rule(ok, name, more)
        if ok or broken[name] then return end
        broken[name] = true
        found[#found + 1] = name .. "  [" .. step .. "] " .. tostring(more or "")
    end

    local plainType, plainText, plainCall = type, tostring, pcall
    function issecretvalue(value) return secrets[value] == true end
    function type(value) if secrets[value] then return "string" end return plainType(value) end
    function tostring(value) if secrets[value] then return value end return plainText(value) end
    -- What fails inside KeepBug's own pcalls would never be seen: it is a finding too
    local quiet = false
    function pcall(fn, ...)
        local results = { plainCall(fn, ...) }
        if not results[1] and not quiet then
            local why = plainText(results[2])
            if why:find("^[%w]+%.lua:") and not why:find("fuzz%.lua") and not why:find("Library")
                and not why:find("seterrorhandler is forbidden for hooking", 1, true) then -- (expected on Forever, and handled)
                Rule(false, "fails unseen: " .. why:sub(1, 110))
            end
        end
        return unpack(results, 1, table.maxn(results))
    end

    Stub.hookAll = seed % 2 == 0
    local ns = load()
    local G, Sack
    local function Fresh(new) ns = new; G, Sack = ns.Grabber, ns.Sack end
    Fresh(ns)
    Stub.addons = { OpenMap = true, Alpha = true }

    local odd = setmetatable({}, { __tostring = function() error("no text") end })
    local odder = setmetatable({}, { __tostring = function() return "a table's text" end })
    local WORDS = { "", " ", "boom", "a|cffff0000red", "|", "||", "|Hitem:1|h[x]|h", "%s %d %", "line\nbreak", "\0nul", "\255\254", "tainted by 'OpenMap'",
        "tainted by ''", "tainted by '%s'", "Interface/AddOns/Alpha/A.lua:1: x", "Interface\\AddOns\\Beta\\B.lua:2: y", "...Ons/Gamma/C.lua:3: z",
        "AddOns/", "AddOns//", ("long "):rep(40000), "UNKNOWN()" }
    local function Odd()
        local pick = R(14)
        if pick == 1 then return nil elseif pick == 2 then return R(-5, 5) elseif pick == 3 then return R(2) == 1
        elseif pick == 4 then return odd elseif pick == 5 then return odder elseif pick == 6 then return function() end
        elseif pick == 7 then return Secret() elseif pick == 8 then return 0 / 0 end
        return Any(WORDS) .. (R(3) == 1 and R(1000) or "")
    end

    -- Calls above the handler, as the game writes them, with whose they are
    local OWNERS = { "Alpha", "Beta", "Gamma", "Blizzard_X" }
    local wrappers = {}
    local function Callers()
        local lines = {}
        for i = #wrappers, 1, -1 do
            if R(3) == 1 then lines[#lines + 1] = "[C]: in function 'pcall'" end
            lines[#lines + 1] = "[Interface/AddOns/" .. wrappers[i] .. "/Handler.lua]:" .. R(99) .. ": in function <Interface/AddOns/" .. wrappers[i] .. "/Handler.lua:1>"
            if R(5) == 1 then lines[#lines + 1] = "[tail call]: ?" end
        end
        local owner = Any(OWNERS)
        if R(4) == 1 then lines[#lines + 1] = "[C]: in function 'pcall'" else lines[#lines + 1] = "[C]: ?" end
        local first = #lines + 1
        if R(3) == 1 then lines[#lines + 1] = "[C]: in function '" .. Any({ "error", "SetTexCoord", "assert" }) .. "'" end
        lines[#lines + 1] = "[Interface/AddOns/" .. owner .. "/Core.lua]:" .. R(99) .. ": in function 'Go'"
        for _ = 1, R(0, 4) do
            lines[#lines + 1] = Any({ "[C]: ?", "[tail call]: ?", "[Interface/AddOns/Beta/B.lua]:5: in function <x>", "[string \"/run x\ny\"]:1: in main chunk", "...[C]: ?" })
        end
        return lines, owner, lines[first]
    end

    local function Total()
        local now, sum, count = G.Session(), 0, 0
        for _, entry in ipairs(KeepBugDB and KeepBugDB.errors or {}) do
            if plainType(entry) == "table" and entry.session == now and entry.fuzz == nil then sum = sum + (tonumber(entry.count) or 0); count = count + 1 end
        end
        return sum + G.Dropped(), count
    end
    local function Box()
        for _, frame in ipairs(Stub.frames) do if rawget(frame, "kind") == "EditBox" and rawget(frame, "current") then return frame end end
    end
    local function Buttons()
        local list = {}
        for _, frame in ipairs(Stub.frames) do
            local kind = rawget(frame, "kind")
            if (kind == "Button" or kind == "CheckButton") and frame.scripts and frame.scripts.OnClick then list[#list + 1] = frame end
        end
        return list
    end
    -- Something is caught: once more in all, whatever it is
    local function Catch(what, fn)
        step = what
        local before = Total()
        local ok, why = plainCall(fn)
        Rule(ok, "stops the game's call: " .. plainText(why):sub(1, 110))
        if G.MAX_SAVED < 400 then return end
        Rule(Total() == before + 1, "something was not kept", before .. " -> " .. Total())
    end

    local last
    local STEPS = {
        function() -- an error
            local message, lines, owner, first = Odd(), Callers()
            last = { message, lines }
            Stub.errorCallers = lines
            local count = #KeepBugDB.errors
            Catch("an error: " .. (secrets[message] and "secret" or plainType(message)), function() G.Handler(message) end)
            Stub.errorCallers = nil
            local list = KeepBugDB.errors
            local entry = #list > count and list[#list]
            if entry and plainType(message) == "string" and not message:find("AddOns") and not message:find("tainted by 'OpenMap") and entry.message == message and entry.count == 1
                and entry.session == G.Session() then
                Rule(entry.addon == owner, "another addon gets the blame", plainText(entry.addon) .. " for " .. owner .. " in\n" .. table.concat(lines, "\n"))
                Rule(entry.stack:sub(1, #first) == first, "the stack starts elsewhere", entry.stack:sub(1, 90) .. " for " .. first)
                Rule(entry.locals == "locals of " .. first, "locals from elsewhere", entry.locals)
            end
        end,
        function() -- the same one again, with the list open and its text selected
            if not last then return end
            local box = Sack.IsShown() and Box()
            local moved = 0
            local set, cursor
            if box then
                set, cursor = rawget(box, "SetText"), rawget(box, "SetCursorPosition")
                local oldSet, oldCursor = box.SetText, box.SetCursorPosition
                box.HasFocus = function() return true end
                box.SetText = function(...) moved = moved + 1; return oldSet(...) end
                box.SetCursorPosition = function(...) moved = moved + 1; return oldCursor(...) end
            end
            Stub.errorCallers = last[2]
            G.Handler(last[1]) -- (may be new after a reload or once forgotten)
            moved = 0
            Catch("the same error again", function() G.Handler(last[1]) end)
            Stub.errorCallers = nil
            Rule(moved == 0, "a repeat undoes the selection in the open list")
            if box then box.SetText, box.SetCursorPosition, box.HasFocus = set, cursor, nil end
        end,
        function()
            local event = Any({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "MACRO_ACTION_BLOCKED", "MACRO_ACTION_FORBIDDEN" })
            local a, b = Odd(), Odd()
            Catch(event, function() Stub.fire(event, a, b) end)
        end,
        function()
            local a, b = Odd(), Odd()
            Catch("LUA_WARNING", function() Stub.fire("LUA_WARNING", a, b) end)
        end,
        function() -- stack or locals that can't be had
            local stack, locals = debugstack, debuglocals
            local how = R(4)
            if how == 1 then debugstack = function() error("no stack") end elseif how == 2 then debuglocals = function() error("no locals") end
            elseif how == 3 then debugstack = function() return Secret() end else debuglocals = function() return Secret() end end
            quiet = true
            Catch("an error whose stack or locals fail, " .. how, function() G.Handler("lost " .. R(1e6)) end)
            quiet = false
            debugstack, debuglocals = stack, locals
        end,
        function()
            local words = { "", "clear", "demo", "minimap", "chat", "size", " CLEAR ", "what", "%s", "|" }
            local word = Any(words)
            step = "/bug " .. word
            local ok, why = plainCall(SlashCmdList.KEEPBUG, word)
            Rule(ok, "a command fails: " .. plainText(why):sub(1, 110))
        end,
        function()
            local list = Buttons()
            if #list == 0 then return end
            local button = Any(list)
            step = "a click"
            if button.IsEnabled and not button:IsEnabled() then return end
            local ok, why = plainCall(button.Click, button, Any({ "LeftButton", "RightButton" }))
            Rule(ok, "a click fails: " .. plainText(why):sub(1, 110))
        end,
        function() step = "time"; Stub.advance(R(0, 30)) end,
        function() -- a blocked action the game tells only in chat
            local stack, locals = debugstack, debuglocals
            local mine = "[Interface/AddOns/!KeepBug/Grabber.lua]:9: in function <x>"
            local lines = { mine, "[C]: in function 'pcall'", mine, "[C]: in function 'DisplayInterfaceActionBlockedMessage'" }
            if R(2) == 1 then lines[#lines + 1] = "[Interface/AddOns/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua]:856: in function <y>" end
            if R(2) == 1 then lines[#lines + 1] = "[Interface/AddOns/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua]:900: in function '" .. Any({ "ShowUIPanel", "HideUIPanel" }) .. "'" end
            for _, line in ipairs((Callers())) do lines[#lines + 1] = line end
            local how = R(5)
            debugstack = function(level) if how == 1 then error("no stack") elseif how == 2 then return Secret() end return table.concat(lines, "\n", level or 1) .. "\n" end
            debuglocals = function() if how == 3 then error("no locals") elseif how == 4 then return Secret() end return Any({ "", "frame = UIParent {\n}", "frame = nil", "frame = <unnamed> {" }) end
            issecurevariable = Any({ false, function() return true end, function() return false, Odd() end, function() error("no") end }) or nil
            quiet = true
            Catch("blocked, told only in chat, " .. how, DisplayInterfaceActionBlockedMessage)
            quiet = false
            debugstack, debuglocals, issecurevariable = stack, locals, nil
        end,
        function() -- another addon puts its handler in front
            if #wrappers >= 3 then return end
            step = "another handler"
            local name = Any({ "Alpha", "Beta", "Delta", "Epsilon" })
            for _, other in ipairs(wrappers) do if other == name then return end end
            Stub.stack = "[Interface/AddOns/!KeepBug/Grabber.lua]:9: in function <x>\n[C]: in function 'seterrorhandler'\n[Interface/AddOns/" .. name .. "/Handler.lua]:4: in main chunk"
            local before = geterrorhandler()
            seterrorhandler(function(message) return before(message) end)
            Stub.stack = nil
            wrappers[#wrappers + 1] = name
        end,
        function() -- a reload, at times with saved data something has spoilt
            step = "a reload"
            if R(2) == 1 then
                local spoilt = R(9)
                step = "a reload with spoilt data " .. spoilt
                local junk = { 1, "x", false, {}, { session = "a", time = "b", count = "c", message = {}, stack = 5, locals = true, kind = 7, addon = {}, fuzz = 1 },
                    { message = "old", session = G.Session(), kind = "odd", fuzz = 1 } }
                if spoilt == 1 then KeepBugDB = Any({ 5, "x", true }) elseif spoilt == 2 then KeepBugDB.errors = Any({ 5, "x", true })
                elseif spoilt == 3 then KeepBugDB.session = Any({ "x", {}, -3, 1.5, "7" }) elseif spoilt == 4 then KeepBugDB.scale = Any({ "x", {}, -3, 0, 99 })
                elseif spoilt == 5 then KeepBugDB.minimap = Any({ 5, "x", { angle = "x" }, { angle = {} }, { show = 5 }, { angle = 1e9 } })
                elseif spoilt == 6 then KeepBugDB.chat = Any({ 5, "x", {} })
                else for _ = 1, R(3) do table.insert(KeepBugDB.errors, R(#KeepBugDB.errors + 1), Any(junk)) end end
            end
            wrappers = {}
            local ok, why = plainCall(function() Fresh(Stub.reload()) end)
            Rule(ok, "loading fails: " .. plainText(why):sub(1, 110))
            if not ok then return "stop" end
            if R(4) == 1 then G.MAX_SAVED = R(3, 20) end
            if R(4) == 1 then G.MAX_SESSION = R(3, 20) end
        end,
    }
    local WEIGHTS = { 1, 1, 1, 1, 2, 3, 4, 5, 6, 6, 7, 7, 7, 7, 8, 9, 10, 11, 11 }
    for _ = 1, steps do
        if STEPS[Any(WEIGHTS)]() == "stop" then break end
        -- The rules
        local list = KeepBugDB.errors
        Rule(#list <= math.max(G.MAX_SAVED, 0) or G.MAX_SAVED < 400, "more kept than MAX_SAVED", #list)
        for _, entry in ipairs(list) do
            if plainType(entry) ~= "table" then Rule(false, "junk stays in the list", plainText(entry)) else
                for _, key in ipairs({ "message", "stack", "locals", "addon", "kind" }) do
                    local value = entry[key]
                    if key == "message" or key == "kind" or value ~= nil then
                        Rule(plainType(value) == "string", "an entry's " .. key .. " is no text", plainType(value))
                        if plainType(value) == "string" then Rule(#value < 100000, "an entry's " .. key .. " is huge", #value) end
                    end
                end
                Rule(entry.addon ~= "!KeepBug", "KeepBug gets the blame", entry.message)
            end
        end
        if not G.InDemo() then
            local count = #Sack.Entries("session")
            if G.MAX_SAVED >= 400 and ns.MinimapButton.Kind() then
                Rule((ns.MinimapButton.Caught() > 0) == (count > 0), "the spider's colour is wrong", ns.MinimapButton.Caught() .. " and " .. count)
            end
        end
        for _, which in ipairs({ "session", "last", "all" }) do
            for _, entry in ipairs(Sack.Entries(which)) do
                local ok, why = plainCall(Sack.Format, entry, true)
                Rule(ok, "an entry can't be shown: " .. plainText(why):sub(1, 110))
            end
        end
    end
    pcall, type, tostring = plainCall, plainType, plainText
    return table.concat(found, "\1")
end

return F
