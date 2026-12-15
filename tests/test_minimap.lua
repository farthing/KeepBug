-- KeepBug's minimap button: the spider, blue until something is caught and red from then on;
-- its clicks, its place, /bug minimap, the addon menu.
local T = {}

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    local G, Sack, Mini = ns.Grabber, ns.Sack, ns.MinimapButton
    local function Blue(texture) return type(texture) == "string" and texture:find("!KeepBug\\Media\\Icon", 1, true) ~= nil and not texture:find("Caught", 1, true) end
    local function Red(texture) return type(texture) == "string" and texture:find("!KeepBug\\Media\\IconCaught", 1, true) ~= nil end

    eq(Mini.Kind(), nil, "no button before the world is entered")
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    eq(Mini.Kind(), "own", "a button of KeepBug's own (no library loaded)")
    local button = KeepBugMinimapButton
    check(button and button:IsShown() and button:GetParent() == Minimap, "shown on the minimap")
    check(Blue(button.icon.texture), "blue: nothing caught")
    eq(KeepBugDB.minimap.angle, 225, "at its default place")
    eq(#button.points, 1, "placed on the minimap's edge")

    -- Caught: red, and counted once however often it repeats
    Stub.stack = "Interface/AddOns/Broken/Broken.lua:3: in main chunk"
    geterrorhandler()("Interface/AddOns/Broken/Broken.lua:3: boom")
    check(Red(button.icon.texture), "red from the first thing caught")
    geterrorhandler()("Interface/AddOns/Broken/Broken.lua:3: boom")
    eq(Mini.Caught(), 1, "a repeat is not counted again")
    Stub.fire("ADDON_ACTION_FORBIDDEN", "SomeAddon", "PurchaseBankTab()")
    eq(Mini.Caught(), 2, "a forbidden action is caught too")
    check(Red(button.icon.texture), "and it stays red")

    -- The tooltip says how many
    local said = {}
    function GameTooltip:AddLine(text) said[#said + 1] = tostring(text) end
    button:GetScript("OnEnter")(button)
    GameTooltip.AddLine = nil
    local tip = table.concat(said, "\n")
    check(tip:find("KeepBug", 1, true) and tip:find("2 caught this session", 1, true), "the tooltip counts them: " .. tip)

    -- A left click opens and closes the list
    button:Click("LeftButton")
    check(Sack.IsShown(), "a left click opens the list")
    button:Click("LeftButton")
    check(not Sack.IsShown(), "and closes it")

    -- A right click asks to forget them (the stand-in game answers Yes at once): blue again
    Stub.popup = nil
    button:Click("RightButton")
    eq(Stub.popup, "KEEPBUG_CLEAR", "a right click asks whether to forget them")
    eq(#G.All(), 0, "forgotten")
    eq(Mini.Caught(), 0, "none caught any more")
    check(Blue(button.icon.texture), "blue again")
    Stub.popup = nil
    button:Click("RightButton")
    eq(Stub.popup, nil, "nothing to forget: no question")

    -- /bug minimap hides and shows it
    SlashCmdList.KEEPBUG("minimap")
    check(not button:IsShown() and KeepBugDB.minimap.show == false, "/bug minimap hides it")
    SlashCmdList.KEEPBUG("minimap")
    check(button:IsShown() and KeepBugDB.minimap.show == true, "and shows it again")

    -- Dragged: its place is kept
    Stub.cursor = { 70, 170 }
    function Minimap:GetCenter() return 70, 70 end
    button:GetScript("OnDragStart")(button)
    button:GetScript("OnUpdate")(button)
    button:GetScript("OnDragStop")(button)
    Minimap.GetCenter = nil
    eq(KeepBugDB.minimap.angle, 90, "dragged to the top: kept")

    -- The addon menu does the same
    KeepBug_OnAddonCompartmentClick(nil, "LeftButton")
    check(Sack.IsShown(), "the addon menu's entry opens the list")
    KeepBug_OnAddonCompartmentClick(nil, "LeftButton")

    -- A new session starts blue, whatever the last one caught, and keeps the button's place
    geterrorhandler()("Interface/AddOns/Broken/Broken.lua:7: last session's")
    check(Red(button.icon.texture), "(red as the session ends)")
    ns = Stub.reload()
    G, Sack, Mini = ns.Grabber, ns.Sack, ns.MinimapButton
    button = KeepBugMinimapButton
    check(Blue(button.icon.texture), "a new session starts blue")
    eq(KeepBugDB.minimap.angle, 90, "its place kept over a reload")
    geterrorhandler()("Interface/AddOns/Broken/Broken.lua:9: this session's")
    check(Red(button.icon.texture), "and turns red at its own first catch")
    eq(Mini.Caught(), 1, "one caught")

    -- The version in the tooltip comes from the TOC, by whichever call the client has
    local said2 = {}
    function GameTooltip:AddLine(text) said2[#said2 + 1] = tostring(text) end
    local modern = C_AddOns
    C_AddOns = nil
    function GetAddOnMetadata(_, field) return field == "Version" and "9.8.7" or nil end
    button:GetScript("OnEnter")(button)
    GetAddOnMetadata = nil
    C_AddOns = modern
    GameTooltip.AddLine = nil
    check(table.concat(said2, "\n"):find("v9.8.7", 1, true) ~= nil, "an older client's GetAddOnMetadata is used when C_AddOns is not there")
end

return T
