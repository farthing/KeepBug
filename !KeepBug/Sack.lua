-- KeepBug: the list. /bug (or /keepbug) opens a window with the errors caught, one at a time:
-- what went wrong, in which addon, how often, when, and where (the stack); the values of the
-- variables at that moment ("locals") on request. The text can be selected and copied
-- (Ctrl+A, Ctrl+C) for a report: the game lets no addon put text on the clipboard itself.
-- Drawn with KeepBug's own look (Look.lua).
--   /bug          the window (this session's errors)
--   /bug clear    forget every error kept
--   /bug minimap  show or hide the minimap button (Minimap.lua)
--   /bug chat     the lines in chat when something is caught, off or on (Chat.lua)
--   /bug demo     made-up examples in place of the list, on or off (Demo.lua)
local _, ns = ...
local Grabber = ns.Grabber

local Sack = {}
ns.Sack = Sack

local FILTERS = {
    { key = "session", title = "This session" },
    { key = "last", title = "Last session" },
    { key = "all", title = "All" },
}
local KIND_NAMES = { error = "Lua error", blocked = "Blocked action", forbidden = "Forbidden action", warning = "Warning" }

local window, box, counter, filterButtons, prevButton, nextButton, localsCheck
local filter = "session"
local index = 1
local showLocals = false
local shown          -- the entry the window shows
local behind = false -- the text shown is not the latest: it is being copied

-- The errors a filter shows, oldest first
function Sack.Entries(which)
    local now = Grabber.Session()
    local list = {}
    for _, entry in ipairs(Grabber.All()) do
        if which == "all" or (which == "session" and entry.session == now)
            or (which == "last" and now and entry.session == now - 1) then
            list[#list + 1] = entry
        end
    end
    return list
end

-- One error as text, as the window shows it and a report wants it
function Sack.Format(entry, withLocals)
    if not entry then return "" end
    local lines = {}
    local when = date and date("%Y-%m-%d %H:%M:%S", entry.time) or tostring(entry.time)
    lines[#lines + 1] = string.format("%s%s  (x%d)", KIND_NAMES[entry.kind] or entry.kind,
        entry.addon and (" in " .. entry.addon) or "", entry.count or 1)
    lines[#lines + 1] = "Time: " .. when .. "   Session: " .. tostring(entry.session)
    lines[#lines + 1] = ""
    lines[#lines + 1] = entry.message or ""
    if entry.stack and entry.stack ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "Stack:"
        lines[#lines + 1] = entry.stack
    end
    if withLocals and entry.locals and entry.locals ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "Locals:"
        lines[#lines + 1] = entry.locals
    end
    return table.concat(lines, "\n")
end

-- ---------------------------------------------------------------------------------------------
local function Show()
    if not window then return end
    local list = Sack.Entries(filter)
    if index > #list then index = #list end
    if index < 1 then index = #list > 0 and 1 or 0 end
    local entry = list[index]
    shown, behind = entry, false
    box.current = entry and Sack.Format(entry, showLocals) or "No errors here."
    box:SetText(box.current)
    box:SetCursorPosition(0)
    counter:SetText(#list > 0 and string.format("%d of %d", index, #list) or "0 of 0")
    prevButton:SetEnabled(index > 1)
    nextButton:SetEnabled(index < #list)
    local W = ns.Look
    for key, button in pairs(filterButtons) do
        if key == filter then button.label:SetTextColor(unpack(W.COLORS.accent)) else button.label:SetTextColor(1, 1, 1) end
    end
end

local function Create()
    local W = ns.Look
    window = W.Panel("KeepBugWindow", UIParent, 640, 440)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    W.Toplevel(window)
    W.Movable(window)
    -- Its size (0.3.1): the right button held on the window and dragged (Look.lua); kept in
    -- KeepBugDB.scale. "/bug size" makes it 100% again.
    W.Scalable(window, {
        get = function() return window:GetScale() or 1 end,
        set = function(size, done)
            W.ScaleInPlace(window, size)
            local db = Grabber.DB()
            if done and db then db.scale = size end
        end,
    })
    local db = Grabber.DB()
    local saved = db and tonumber(db.scale)
    if saved then window:SetScale(math.max(0.6, math.min(1.6, saved))) end
    window:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, "KeepBugWindow") end
    W.TitleBar(window, "KeepBug", function() window:Hide() end, nil, true)
    local top = -40 - W.ChromeTop(window)

    filterButtons = {}
    local x = 14
    for _, f in ipairs(FILTERS) do
        local button = W.Button(window, f.title, 110, 22, function()
            filter = f.key
            index = #Sack.Entries(filter) -- (newest first)
            Show()
        end)
        button:SetPoint("TOPLEFT", x, top)
        filterButtons[f.key] = button
        x = x + 114
    end

    local field = CreateFrame("Frame", nil, window, "BackdropTemplate")
    field:SetPoint("TOPLEFT", 14, top - 30)
    field:SetPoint("BOTTOMRIGHT", -14, 46 + W.ChromeBottom(window))
    W.Skin(field, W.COLORS.header, nil, "field")
    local scroll = CreateFrame("ScrollFrame", nil, field)
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -6, 6)
    box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(W.FontObject("GameFontHighlightSmall") or "GameFontHighlightSmall")
    box:SetWidth(596)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusLost", function()
        if behind then Show() end
    end)
    -- Read only: what is typed is put back (selecting and copying still work)
    box:SetScript("OnTextChanged", function(self, userInput)
        if userInput and self.current then self:SetText(self.current) end
    end)
    scroll:SetScrollChild(box)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local most = math.max(0, (box:GetHeight() or 0) - (self:GetHeight() or 0))
        local offset = self:GetVerticalScroll() - delta * 40
        if offset < 0 then offset = 0 elseif offset > most then offset = most end
        self:SetVerticalScroll(offset)
    end)
    field:EnableMouse(true)
    field:SetScript("OnMouseDown", function() box:SetFocus() end)

    local bottom = 14 + W.ChromeBottom(window)
    prevButton = W.Button(window, "<", 30, 22, function() index = index - 1; Show() end)
    prevButton:SetPoint("BOTTOMLEFT", 14, bottom)
    counter = W.Text(window, "GameFontHighlightSmall", "")
    counter:SetPoint("LEFT", prevButton, "RIGHT", 8, 0)
    counter:SetWidth(70)
    nextButton = W.Button(window, ">", 30, 22, function() index = index + 1; Show() end)
    nextButton:SetPoint("LEFT", counter, "RIGHT", 8, 0)
    localsCheck = W.Check(window, "Show locals", function(on) showLocals = on; Show() end)
    localsCheck:SetPoint("LEFT", nextButton, "RIGHT", 16, 0)
    local select = W.Button(window, "Select all", 90, 22, function()
        box:SetFocus()
        box:HighlightText()
    end)
    select.tooltip = "Selects the text; Ctrl+C copies it."
    local clear = W.Button(window, "Clear all", 90, 22, function() StaticPopup_Show("KEEPBUG_CLEAR") end)
    clear:SetPoint("BOTTOMRIGHT", -14, bottom)
    select:SetPoint("RIGHT", clear, "LEFT", -8, 0)
end

StaticPopupDialogs["KEEPBUG_CLEAR"] = {
    text = "Forget every error KeepBug has kept?",
    button1 = YES or "Yes", button2 = NO or "No",
    OnAccept = function() Grabber.Clear(); Show() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

function Sack.Open(which)
    if not window then Create() end
    filter = which or filter
    index = #Sack.Entries(filter) -- the newest
    window:Show()
    Show()
end

function Sack.Toggle()
    if window and window:IsShown() then window:Hide() else Sack.Open() end
end

function Sack.IsShown() return window ~= nil and window:IsShown() end

-- A new error while the window shows this session: shown at once; a repeat of the one on show: its
-- count. Not while the text is being selected or copied (an error can come every frame, and each
-- change undoes the selection): then once that is done.
Grabber.Listen(function(entry, isNew)
    if not (window and window:IsShown()) then return end
    if entry and not isNew and entry ~= shown then return end
    if entry and box:HasFocus() then
        behind = true
        return
    end
    if isNew and filter == "session" then index = #Sack.Entries(filter) end
    Show()
end)

local function SizeBack()
    ns.Look.ScaleInPlace(window, 1)
end

SLASH_KEEPBUG1 = "/bug"
SLASH_KEEPBUG2 = "/keepbug"
SlashCmdList.KEEPBUG = function(text)
    text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if text == "clear" then
        Grabber.Clear()
        print(Grabber.InDemo() and "KeepBug: the examples are gone; your own list comes back with /bug demo." or "KeepBug: every error forgotten.")
    elseif text == "minimap" then
        local shown = ns.MinimapButton and ns.MinimapButton.Toggle()
        if shown ~= nil then print("KeepBug: minimap button " .. (shown and "shown." or "hidden.")) end
    elseif text == "chat" then
        local on = ns.Chat and ns.Chat.Toggle()
        if on ~= nil then print("KeepBug: lines in chat " .. (on and "on." or "off.")) end
    elseif text == "demo" then
        if ns.Demo.Toggle() then
            Sack.Open("session")
            print("KeepBug: made-up examples. Your own list is kept: /bug demo again brings it back.")
        else
            if Sack.IsShown() then Sack.Open("session") end
            print("KeepBug: your own list again.")
        end
    elseif text == "size" then
        local db = Grabber.DB()
        if db then db.scale = nil end
        if window then SizeBack() end
        print("KeepBug: the window is its own size again (hold the right mouse button on it and drag to size it).")
    elseif text ~= "" then
        print("KeepBug: /bug (the list), /bug clear, /bug minimap, /bug chat, /bug demo (examples to look at), /bug size (the window's size back to 100%)")
    else
        Sack.Toggle()
    end
end
