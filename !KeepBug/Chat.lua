-- KeepBug: what it says in chat. One line when something is caught (at most one every ten
-- seconds, so a flood of errors is not a flood of lines), and at login how many errors loading
-- brought. /bug chat switches the lines off and on (KeepBugDB.chat; on unless switched off).
local _, ns = ...
local Grabber, Sack = ns.Grabber, ns.Sack

local Chat = {}
ns.Chat = Chat

local loggedIn = false
local lastNotice = 0
local NOTICE_SECONDS = 10 -- one line in chat at most this often

local function Say(text)
    print("KeepBug: " .. text)
end

function Chat.On()
    local db = Grabber.DB()
    return not db or db.chat ~= false
end

-- Off or on, by /bug chat. Returns what it is now (nil before the saved data is there).
function Chat.Toggle()
    local db = Grabber.DB()
    if not db then return nil end
    db.chat = not Chat.On()
    return db.chat
end

Grabber.Listen(function(entry, isNew, quiet)
    if quiet or not isNew or not entry or not loggedIn or not Chat.On() then return end
    local now = GetTime and GetTime() or 0
    if now - lastNotice < NOTICE_SECONDS then return end
    lastNotice = now
    Say(string.format("|cffff5555%s|r%s. /bug to see it.",
        entry.kind == "error" and "an error" or ("a " .. entry.kind .. (entry.kind == "warning" and "" or " action")),
        entry.addon and (" in " .. entry.addon) or ""))
end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    loggedIn = true
    -- (said whatever the setting: these two change what KeepBug does)
    if Grabber.idle then
        Say("BugGrabber is installed, so it catches the errors; KeepBug only records blocked actions. Switch BugGrabber and BugSack off to use KeepBug.")
    elseif Grabber.retaken then
        Say("another addon had taken the game's error handler; KeepBug took it back.")
    end
    local count = #Sack.Entries("session")
    if count > 0 and Chat.On() then
        Say(string.format("|cffff5555%d error(s)|r while the interface loaded. /bug to see them.", count))
    end
end)
