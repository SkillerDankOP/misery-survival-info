local Board = require("board")

local Timer = {}

local UI = Hub.ui
local valid = require("data").valid

local PASS_THROUGH, LEFT, FONT_SHARE = 3, 0, 0.8
local TONES = {
    normal = { R = 1, G = 1, B = 1, A = 0.75 },
    attention = { R = 0.95, G = 0.72, B = 0.3, A = 1 },
    danger = { R = 0.95, G = 0.32, B = 0.25, A = 1 },
}

local state = { built = nil, hud = nil }

local function build(hud)
    local found = Board.templates(hud)
    local block = UI.make(hud, "TextBlock")
    if not valid(block) then return nil end
    if found and valid(found.text) then UI.copyStyle(block, found.text) end
    local font = UI.structValue(block, "Font", "font")
    pcall(function()
        block:SetVisibility(PASS_THROUGH)
        block:SetJustification(LEFT)
        if font then
            font.Size = math.max(1, math.floor(font.Size * FONT_SHARE + 0.5))
            block:SetFont(font)
        end
    end)
    return Board.styled({ block = block }, found and found.text)
end

function Timer.show(panel, hud, text, tone)
    local old = state.built
    if old and (state.hud ~= hud:GetAddress() or not valid(old.block) or Board.restyled(old)) then Timer.destroy(panel) end
    if not state.built then
        state.built = build(hud)
        state.hud = state.built and hud:GetAddress() or nil
    end
    local built = state.built
    if not built or not panel.attach(hud, built.block) then return false end
    if built.text ~= text then
        built.text = text
        UI.setText(built.block, text)
    end
    if built.tone ~= tone then
        built.tone = tone
        pcall(function() built.block:SetColorAndOpacity({ SpecifiedColor = TONES[tone] or TONES.normal, ColorUseRule = 0 }) end)
    end
    return panel.show(true)
end

function Timer.hide(panel) panel.show(false) end

function Timer.destroy(panel)
    if panel then panel.detach() end
    if state.built and valid(state.built.block) then pcall(function() state.built.block:RemoveFromParent() end) end
    state.built, state.hud = nil, nil
end

function Timer.debug(panel)
    local built = state.built
    return { built = built ~= nil, visible = panel ~= nil and panel.visible(), text = built and built.text }
end

return Timer
