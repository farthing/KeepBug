-- KeepBug: the look of its list window. The handful of pieces Sack.lua builds the window
-- from, in the colours of Keepnet's and Keepbag's first look (same author): dark, a thin black
-- edge, the blue accent. Only the game's own fonts and a plain white texture are used, so it
-- draws the same on every version of the game.
local _, ns = ...

local P = {}
ns.Look = P

P.COLORS = {
    background = { 0.06, 0.07, 0.09 }, header = { 0.13, 0.15, 0.19 }, button = { 0.17, 0.20, 0.25 },
    buttonHover = { 0.24, 0.29, 0.36 }, border = { 0, 0, 0 }, accent = { 0.31, 0.76, 0.97 },
}
local WHITE = "Interface\\Buttons\\WHITE8x8"

function P.Skin(frame, color)
    if not frame.SetBackdrop then return end
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    frame:SetBackdropColor(color[1], color[2], color[3], 0.96)
    frame:SetBackdropBorderColor(P.COLORS.border[1], P.COLORS.border[2], P.COLORS.border[3], 1)
end

function P.Panel(name, parent, width, height)
    local frame = CreateFrame("Frame", name, parent, "BackdropTemplate")
    frame:SetSize(width, height)
    P.Skin(frame, P.COLORS.background)
    return frame
end

function P.FontObject() return nil end -- (the game's own fonts)

function P.Text(parent, font, text)
    local fontString = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fontString:SetText(text or "")
    return fontString
end

function P.Button(parent, text, width, height, onClick)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, height)
    P.Skin(button, P.COLORS.button)
    button.label = P.Text(button, "GameFontHighlightSmall", text)
    button.label:SetPoint("CENTER")
    button:SetScript("OnClick", function(self, ...) if onClick then onClick(self, ...) end end)
    button:SetScript("OnEnter", function(self)
        local c = P.COLORS.buttonHover
        if self:IsEnabled() then self:SetBackdropColor(c[1], c[2], c[3], 0.96) end
        if self.tooltip and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(self.tooltip, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    button:SetScript("OnLeave", function(self)
        local c = P.COLORS.button
        self:SetBackdropColor(c[1], c[2], c[3], 0.96)
        if GameTooltip then GameTooltip:Hide() end
    end)
    button:SetScript("OnEnable", function(self) self.label:SetAlpha(1) end)
    button:SetScript("OnDisable", function(self) self.label:SetAlpha(0.35) end)
    return button
end

-- A tick box with its text to the right. onChange(checked) is called when the player clicks.
function P.Check(parent, text, onChange)
    local check = CreateFrame("CheckButton", nil, parent, "BackdropTemplate")
    check:SetSize(16, 16)
    P.Skin(check, P.COLORS.button)
    local tick = check:CreateTexture(nil, "OVERLAY")
    tick:SetPoint("TOPLEFT", 3, -3)
    tick:SetPoint("BOTTOMRIGHT", -3, 3)
    tick:SetColorTexture(P.COLORS.accent[1], P.COLORS.accent[2], P.COLORS.accent[3], 1)
    check:SetCheckedTexture(tick)
    check.label = P.Text(check, "GameFontHighlightSmall", text)
    check.label:SetPoint("LEFT", check, "RIGHT", 6, 0)
    check:SetHitRectInsets(0, -(check.label:GetStringWidth() or 0) - 8, 0, 0)
    check:SetScript("OnClick", function(self)
        if onChange then onChange(self:GetChecked() and true or false) end
    end)
    return check
end

function P.ChromeTop() return 0 end
function P.ChromeBottom() return 0 end

function P.TitleBar(window, title, onClose)
    local text = P.Text(window, "GameFontNormalLarge", title)
    text:SetPoint("TOPLEFT", 10, -10)
    local close = P.Button(window, "x", 22, 20, onClose)
    close:SetPoint("TOPRIGHT", -8, -8)
    return text, close
end

function P.Movable(frame)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
end

function P.Toplevel(frame)
    if frame.SetToplevel then frame:SetToplevel(true) end
end
