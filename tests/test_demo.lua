-- The examples (/bug demo): in place of the real list, never saved, the real one untouched.
local T = {}

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    local G, Sack, Button = ns.Grabber, ns.Sack, ns.MinimapButton
    Stub.fire("PLAYER_LOGIN")
    geterrorhandler()("Interface/AddOns/Real/A.lua:1: one")
    eq(Button.Caught(), 1, "one real error")

    SlashCmdList.KEEPBUG("demo")
    check(G.InDemo() and Sack.IsShown(), "/bug demo opens the list")
    eq(#Sack.Entries("session"), 3, "examples of this session")
    eq(#Sack.Entries("last"), 2, "and of the last")
    eq(#Sack.Entries("all"), 5, "none of them real")
    eq(Button.Caught(), 3, "the spider counts them")
    for _, entry in ipairs(G.All()) do
        check((entry.addon or entry.message):find("^Example"), "a made-up addon: " .. Sack.Format(entry, true))
    end
    eq(#KeepBugDB.errors, 1, "nothing of them is saved")

    geterrorhandler()("Interface/AddOns/Real/A.lua:2: two")
    eq(#KeepBugDB.errors, 2, "a real error is still caught")
    eq(#Sack.Entries("all"), 5, "but doesn't show among the examples")

    StaticPopupDialogs.KEEPBUG_CLEAR.OnAccept()
    eq(#Sack.Entries("all"), 0, "Clear all empties the examples")
    eq(Button.Caught(), 0, "the spider is blue")
    eq(#KeepBugDB.errors, 2, "the real list is untouched")

    SlashCmdList.KEEPBUG("demo")
    check(not G.InDemo(), "/bug demo again")
    eq(#Sack.Entries("session"), 2, "the real list is back, with what came meanwhile")
    eq(Button.Caught(), 2, "and the spider's count")
    geterrorhandler()("Interface/AddOns/Real/A.lua:2: two")
    eq(G.All()[2].count, 2, "repeats are still counted")

    SlashCmdList.KEEPBUG("demo")
    ns = Stub.reload()
    check(not ns.Grabber.InDemo(), "a reload ends it")
    eq(#ns.Sack.Entries("all"), 2, "with the real list")
end

return T
