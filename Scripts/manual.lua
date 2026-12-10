local Data = require("data")
local Board = require("board")

local Manual = {}

local KINDS = {
    [1] = { into = "Cooks into: %s in %s at %s", from = "Cooked from: %s", station = "stove" },
    [2] = { into = "Smelts into: %s in %s at %s", from = "Smelted from: %s", station = "smelter" },
    [3] = { into = "Grows into: %s in %s at %s", from = "Grown from: %s", station = "planter" },
    [4] = { into = "Cooks into: %s in %s at %s", from = "Cooked from: %s", station = "oven" },
}
local PAGE_RECIPES, SEARCH_LIMIT, REOPEN_MS = 30, 10, 150

local T = function(text, ...) return select("#", ...) > 0 and string.format(text, ...) or text end
local state = { id = nil, inventory = nil, panel = nil, board = Board.new() }

function Manual.setup(translate)
    T = translate
    state.panel = Hub.layout.panel({ id = "manual", title = T("Field manual"), edge = "left", order = 5 })
end

local function shortList(names, shown)
    local list = {}
    for index = 1, math.min(#names, shown) do list[#list + 1] = names[index] end
    local text = table.concat(list, ", ")
    if #names > shown then text = T("%s and %d more", text, #names - shown) end
    return text
end

local function counted(id, amount)
    local name = Data.name(id)
    return amount and amount > 1 and string.format("%s x%d", name, amount) or name
end

local function kindOf(kinds)
    return KINDS[kinds and kinds[1]] or KINDS[1]
end

local function stationsOf(kinds)
    local names, seen = {}, {}
    for _, kind in ipairs(kinds or {}) do
        local name = Data.kindName(kind) or (KINDS[kind] and T(KINDS[kind].station))
        if name and not seen[name] then
            seen[name] = true
            names[#names + 1] = name
        end
    end
    return table.concat(names, ", ")
end

local function recipeLabel(recipe)
    local products = recipe.products or {}
    local made
    if #products == 1 and Data.name(products[1].id) == recipe.name then
        made = counted(products[1].id, products[1].amount)
    else
        local parts = {}
        for _, product in ipairs(products) do parts[#parts + 1] = counted(product.id, product.amount) end
        made = #parts > 0 and recipe.name .. ": " .. table.concat(parts, ", ") or recipe.name
    end
    return string.format("%s (%d)", made, recipe.amount)
end

local function facts(id, shown)
    local lines = {}
    local fuel, fertilizer = Data.fuelFor(id), Data.fertilizerFor(id)
    if #fuel > 0 then lines[#lines + 1] = T("Fuel for: %s", shortList(fuel, shown)) end
    if #fertilizer > 0 then lines[#lines + 1] = T("Fertilizer for: %s", shortList(fertilizer, shown)) end
    local cook = Data.cooking(id)
    if cook and cook.product then
        lines[#lines + 1] = T(kindOf(cook.kinds).into, counted(cook.product, cook.amount), Data.duration(cook.time), stationsOf(cook.kinds))
    end
    local sources = Data.cookedFrom(id)
    if #sources > 0 then
        local names = {}
        for _, source in ipairs(sources) do names[#names + 1] = Data.name(source.from) end
        lines[#lines + 1] = T(kindOf(sources[1].kinds).from, shortList(names, shown))
    end
    return lines
end

function Manual.lines(id, shown)
    local lines = facts(id, shown)
    local recipes = Data.recipes(id)
    if #recipes > 0 then
        local labels = {}
        for _, recipe in ipairs(recipes) do labels[#labels + 1] = recipeLabel(recipe) end
        lines[#lines + 1] = T("Recipes (%d): %s", #recipes, shortList(labels, shown))
    end
    return lines
end

function Manual.page(id)
    local item = Data.item(id)
    if not item then return {} end
    local lines = { { text = item.name, tone = "title" } }
    if item.fuel > 0 and Data.isFuel(id) then lines[#lines + 1] = { text = T("Burns for %s", Data.duration(item.fuel)), tone = "normal" } end
    for _, text in ipairs(facts(id, math.huge)) do lines[#lines + 1] = { text = text, tone = "normal" } end
    local recipes = Data.recipes(id)
    if #recipes > 0 then
        lines[#lines + 1] = { text = T("Recipes (%d):", #recipes), tone = "attention" }
        for index = 1, math.min(#recipes, PAGE_RECIPES) do lines[#lines + 1] = { text = recipeLabel(recipes[index]), tone = "normal" } end
        if #recipes > PAGE_RECIPES then lines[#lines + 1] = { text = T("and %d more", #recipes - PAGE_RECIPES), tone = "dim" } end
    end
    if #lines == 1 then lines[#lines + 1] = { text = T("No recipes, cooking or fuel use"), tone = "dim" } end
    return lines
end

local function screenInventory()
    return Hub.layout.screen().inventory == true
end

function Manual.refresh()
    if not state.id or not state.panel then return end
    local player = Hub.player()
    local hud = player and Data.try(function() return player.PlayerHUD end)
    if not Data.valid(hud) or screenInventory() ~= state.inventory then
        Manual.close()
        return
    end
    state.board.show(state.panel, hud, Manual.page(state.id))
end

function Manual.open(id)
    if not Data.item(id) then return false end
    state.id, state.inventory = id, screenInventory()
    Manual.refresh()
    return true
end

function Manual.close()
    state.id = nil
    if state.panel then state.panel.show(false) end
end

function Manual.destroy()
    state.id = nil
    state.board.destroy(state.panel)
end

function Manual.isOpen()
    return state.id ~= nil
end

local function choose(matches, text)
    if #matches == 0 then
        Hub.notify(T("No item matches %s", text))
    elseif #matches == 1 then
        Manual.open(matches[1].id)
    else
        local choices = {}
        for _, match in ipairs(matches) do choices[#choices + 1] = { label = match.name, value = match.id } end
        ExecuteInGameThreadWithDelay(REOPEN_MS, function()
            if not screenInventory() then
                Manual.open(matches[1].id)
                return
            end
            Hub.modal.open({
                title = T("Field manual"), text = T("%d items match %s", #matches, text), choices = choices,
                confirm = T("Show"), cancel = T("Cancel"), onConfirm = function(id) Manual.open(id) end,
            })
        end)
    end
end

function Manual.search(text)
    local matches = Data.find(text, SEARCH_LIMIT)
    choose(matches, text)
    return matches
end

function Manual.ask()
    if Manual.isOpen() then
        Manual.close()
        return
    end
    if Hub.modal.isOpen() then return end
    if not screenInventory() then
        Hub.notify(T("Open the inventory to search the field manual"))
        return
    end
    Hub.modal.open({
        title = T("Field manual"), text = T("Type part of an item name."), input = { value = "", hint = T("Wood") },
        confirm = T("Search"), cancel = T("Cancel"), onConfirm = function(text) Manual.search(text) end,
    })
end

function Manual.debug()
    return { open = state.id, modal = Hub.modal.isOpen(), page = state.board.debug(state.panel) }
end

return Manual
