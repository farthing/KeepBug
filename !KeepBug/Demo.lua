-- KeepBug: examples (/bug demo). Made-up errors of made-up addons, to see what the list looks like
-- (and to take pictures of it). They stand in place of the real list, which goes on catching behind
-- them, and are never saved: /bug demo again, or a reload, and the real list is back. "Clear all"
-- meanwhile empties only the examples, which turns the spider blue.
local _, ns = ...
local Grabber = ns.Grabber

local Demo = {}
ns.Demo = Demo

-- (oldest first; the list opens at the newest) ago: minutes; last: of the last session
local EXAMPLES = {
    { kind = "warning", ago = 190, last = true, message = "ExampleMap: a texture has no size" },
    { kind = "error", ago = 185, last = true, count = 3, addon = "ExampleMap",
      message = "Interface/AddOns/ExampleMap/Pins.lua:88: attempt to perform arithmetic on field 'x' (a nil value)",
      stack = "[Interface/AddOns/ExampleMap/Pins.lua]:88: in function 'PlacePin'\n[Interface/AddOns/ExampleMap/Pins.lua]:131: in function <Interface/AddOns/ExampleMap/Pins.lua:120>",
      locals = "pin = Frame {\n}\nx = nil\ny = 0.482000" },
    { kind = "blocked", ago = 24, count = 2, addon = "ExampleBars",
      message = "ExampleBars was blocked from calling ExampleBarsButton4:SetPoint()",
      stack = "[Interface/AddOns/ExampleBars/Layout.lua]:57: in function 'Arrange'\n[Interface/AddOns/ExampleBars/Core.lua]:203: in function <Interface/AddOns/ExampleBars/Core.lua:198>" },
    { kind = "error", ago = 11, addon = "ExampleQuests",
      message = "Interface/AddOns/ExampleQuests/Tracker.lua:46: bad argument #1 to 'ipairs' (table expected, got nil)",
      stack = "[C]: in function 'ipairs'\n[Interface/AddOns/ExampleQuests/Tracker.lua]:46: in function 'Refresh'\n[Interface/AddOns/ExampleQuests/Tracker.lua]:72: in function <Interface/AddOns/ExampleQuests/Tracker.lua:70>",
      locals = "self = ExampleQuestsTracker {\n}\nquests = nil\n(*temporary) = nil" },
    { kind = "error", ago = 2, count = 12, addon = "ExampleBags",
      message = "Interface/AddOns/ExampleBags/Window.lua:214: attempt to index local 'item' (a nil value)",
      stack = "[Interface/AddOns/ExampleBags/Window.lua]:214: in function 'UpdateSlot'\n[Interface/AddOns/ExampleBags/Window.lua]:167: in function 'UpdateBag'\n[Interface/AddOns/ExampleBags/Core.lua]:92: in function <Interface/AddOns/ExampleBags/Core.lua:85>",
      locals = "self = ExampleBagsWindow {\n  slots = <table> {\n  }\n}\nbag = 2\nslot = 7\nitem = nil" },
}

-- On or off. Returns what it is now
function Demo.Toggle()
    if Grabber.InDemo() then
        Grabber.SetDemo(nil)
        return false
    end
    local now, list = Grabber.Session() or 1, {}
    for i, example in ipairs(EXAMPLES) do
        list[i] = {
            kind = example.kind, message = example.message, stack = example.stack, locals = example.locals,
            addon = example.addon, count = example.count or 1, time = time() - example.ago * 60,
            session = example.last and now - 1 or now,
        }
    end
    Grabber.SetDemo(list)
    return true
end
