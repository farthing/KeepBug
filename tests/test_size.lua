-- The window's size by the mouse (0.3.1): the right button held on the window and dragged.
-- To the right or down makes it bigger, to the left or up smaller; the top left corner stays
-- where it is; the size is kept; "/bug size" puts 100% back.
local T = {}

-- The pointer goes down on the frame with the right button, travels, and the button is let go
local function RightDrag(frame, look, dx, dy)
    Stub.cursor = { 500, 500 }
    frame:GetScript("OnMouseDown")(frame, "RightButton")
    Stub.cursor = { 500 + dx, 500 + dy }
    look.ScaleFollow()
    frame:GetScript("OnMouseUp")(frame, "RightButton")
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what)
        local same = a == b or (type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.0001)
        check(same, what .. ": " .. tostring(a) .. " ~= " .. tostring(b))
    end
    local Look = ns.Look
    ns.Sack.Open()
    local window = KeepBugWindow
    eq(window:GetScale(), 1, "the window opens at its own size")

    -- The left button moves the window; it does not size it
    Stub.cursor = { 500, 500 }
    window:GetScript("OnMouseDown")(window, "LeftButton")
    check(not Look.Scaling(), "the left button does not size")
    window:GetScript("OnMouseUp")(window, "LeftButton")

    -- Right and down: bigger (the screen's y runs upwards, so down is less)
    window.left, window.top = 500, 600
    RightDrag(window, Look, 80, -40)
    eq(window:GetScale(), 1.3, "120 of travel adds 0.30")
    eq(KeepBugDB.scale, 1.3, "kept in the saved data when the button is let go")
    check(not Look.Scaling(), "and the sizing is over")
    local point = window.points[#window.points]
    eq(point[1], "TOPLEFT", "the window is held by its top left corner")
    check(math.abs(point[4] - 500 / 1.3) < 0.001 and math.abs(point[5] - 600 / 1.3) < 0.001,
        "which stays where it was on the screen")

    -- While the button is held the window follows the pointer, and nothing is saved yet
    Stub.cursor = { 500, 500 }
    window:GetScript("OnMouseDown")(window, "RightButton")
    check(Look.Scaling(), "sizing while the right button is held")
    Stub.cursor = { 460, 500 }
    Look.ScaleFollow()
    eq(window:GetScale(), 1.2, "left: smaller, at once")
    eq(KeepBugDB.scale, 1.3, "not saved until the button is let go")
    window:GetScript("OnMouseUp")(window, "RightButton")
    eq(KeepBugDB.scale, 1.2, "then it is")

    -- The limits
    RightDrag(window, Look, 5000, 0)
    eq(window:GetScale(), 1.6, "never past the largest")
    RightDrag(window, Look, -5000, 0)
    eq(window:GetScale(), 0.6, "nor under the smallest")

    -- Not in combat
    Stub.lockdown = true
    window:GetScript("OnMouseDown")(window, "RightButton")
    check(not Look.Scaling(), "no sizing in combat")
    Stub.lockdown = false

    -- Kept over a reload
    ns = Stub.reload()
    ns.Sack.Open()
    eq(KeepBugWindow:GetScale(), 0.6, "the size is there again after a reload")

    -- /bug size
    SlashCmdList.KEEPBUG("size")
    eq(KeepBugWindow:GetScale(), 1, "/bug size: the window's own size again")
    eq(KeepBugDB.scale, nil, "and nothing kept")
end

return T
