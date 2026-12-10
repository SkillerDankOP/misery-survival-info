local Board = {}

local UI = Hub.ui
local valid, try = require("data").valid, UI.try

local COLLAPSED, PASS_THROUGH, LEFT = 1, 3, 0
local FONT_SHARE, PAD_FONTS = 0.72, 0.8
local TONES = {
    title = { R = 0.85, G = 0.82, B = 0.72, A = 1 },
    normal = { R = 1, G = 1, B = 1, A = 0.88 },
    attention = { R = 0.95, G = 0.72, B = 0.3, A = 1 },
    dim = { R = 1, G = 1, B = 1, A = 0.55 },
}

local function firstText(root)
    local pending = { root }
    while #pending > 0 do
        local widget = table.remove(pending, 1)
        if UI.className(widget) == "TextBlock" then return widget end
        for _, child in ipairs(UI.children(widget)) do pending[#pending + 1] = child end
    end
end

local cache = {}

local function templates(hud)
    local key = hud:GetAddress()
    local found = cache[key]
    if found and valid(found.canvas) and valid(found.text) then return found end
    local hudRoot = UI.treeRoot(hud)
    local itemName = try(function() return hud.BP_ItemName end)
    if not valid(itemName) then itemName = hudRoot and UI.find(hudRoot, "BP_ItemName") end
    local root = valid(itemName) and UI.treeRoot(itemName)
    if not root then return nil end
    found = { canvas = hudRoot, text = firstText(root) }
    cache = { [key] = found }
    return found
end
Board.templates = templates

local function fontKey(block)
    local font = UI.structValue(block, "Font", "font")
    local object = font and try(function() return font.FontObject end)
    return valid(object) and object:GetAddress() or 0, font and font.Size or 0
end

-- WHY: MiseryInterface restyles the game's text when its font setting changes, but text copied from it keeps
-- the old font; a panel whose template font changed is rebuilt from the template.
function Board.restyled(built)
    local object, size = fontKey(built.template)
    return object ~= built.fontObject or size ~= built.fontSize
end

function Board.styled(built, template)
    built.template = template
    built.fontObject, built.fontSize = fontKey(template)
    return built
end

local function build(hud)
    local t = templates(hud)
    if not t then return nil end
    local box = UI.make(hud, "VerticalBox")
    if not valid(box) then return nil end
    pcall(function() box:SetVisibility(PASS_THROUGH) end)
    local font = UI.structValue(t.text, "Font", "font")
    local size = font and font.Size or 16
    local pad = size * FONT_SHARE * PAD_FONTS
    local plate = UI.surface(hud, box, { Left = pad * 1.5, Top = pad, Right = pad * 1.5, Bottom = pad })
    if not valid(plate) then return nil end
    return Board.styled({ plate = plate, box = box, rows = {}, hud = hud }, t.text)
end

local function row(built, index)
    local entry = built.rows[index]
    if entry and valid(entry.block) then return entry end
    local block = UI.make(built.hud, "TextBlock")
    if not valid(block) then return nil end
    if valid(built.template) then UI.copyStyle(block, built.template) end
    local font = UI.structValue(block, "Font", "font")
    pcall(function()
        block:SetVisibility(PASS_THROUGH)
        block:SetJustification(LEFT)
        if font then
            font.Size = math.max(1, math.floor(font.Size * FONT_SHARE + 0.5))
            block:SetFont(font)
        end
    end)
    local slot = try(function() return built.box:AddChildToVerticalBox(block) end)
    if valid(slot) then pcall(function() slot:SetHorizontalAlignment(LEFT) end) end
    entry = { block = block }
    built.rows[index] = entry
    return entry
end

local function setRow(entry, line)
    if entry.text ~= line.text then
        entry.text = line.text
        UI.setText(entry.block, line.text)
    end
    if entry.tone ~= line.tone then
        entry.tone = line.tone
        local color = TONES[line.tone] or TONES.normal
        pcall(function() entry.block:SetColorAndOpacity({ SpecifiedColor = color, ColorUseRule = 0 }) end)
    end
    if not entry.shown then
        entry.shown = true
        pcall(function() entry.block:SetVisibility(PASS_THROUGH) end)
    end
end

function Board.new()
    local state = { hud = nil, built = nil }
    local board = {}

    function board.destroy(panel)
        if panel then panel.detach() end
        if state.built and valid(state.built.plate) then pcall(function() state.built.plate:RemoveFromParent() end) end
        state.built, state.hud = nil, nil
    end

    function board.show(panel, hud, lines)
        local old = state.built
        if old and (state.hud ~= hud:GetAddress() or not valid(old.plate) or Board.restyled(old)) then board.destroy(panel) end
        if not state.built then
            state.built = build(hud)
            state.hud = state.built and hud:GetAddress() or nil
        end
        local built = state.built
        if not built or not panel.attach(hud, built.plate) then return false end
        for index, line in ipairs(lines) do
            local entry = row(built, index)
            if entry then setRow(entry, line) end
        end
        for index = #lines + 1, #built.rows do
            local entry = built.rows[index]
            if entry.shown and valid(entry.block) then
                entry.shown = false
                pcall(function() entry.block:SetVisibility(COLLAPSED) end)
            end
        end
        return panel.show(#lines > 0)
    end

    function board.debug(panel)
        local built = state.built
        if not built then return { built = false } end
        local texts = {}
        for _, entry in ipairs(built.rows) do
            if entry.shown then texts[#texts + 1] = entry.text end
        end
        return { built = true, visible = panel ~= nil and panel.visible(), rows = texts }
    end

    return board
end

local default = Board.new()
Board.show, Board.destroy, Board.debug = default.show, default.destroy, default.debug

return Board
