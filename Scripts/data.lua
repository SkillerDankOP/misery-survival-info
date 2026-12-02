local Data = {}

local Key = {
    name = "Name_126_D03100674B3BD75EEF9FD9A1E4F9CC34",
    weight = "Weight_7_794436A247BB7BC85C7BF3BC8B1D13BA",
    fuel = "FuelTime_87_FA2864E1445BEDCA473E40A9E167C9B5",
    consumable = "ConsumableDetails_77_3E970B0D497E2A71D3B074A210E6F3F1",
    hunger = "Hunger_9_0D90519F43945DD23F8A98A10994E8C6",
    thirst = "Thirst_10_D9ED71A24C1DAC5DFF4104823F0A5337",
    recipeName = "RecipeName_20_C66C5D3646F1470291D4CA8A5CBE8FC0",
    cost = "ItemCost_21_27A61614462A4CE9010DEEBFACCDD122",
    costItem = "Item_2_75DA1F3645FDA366094190A853658F2B",
    costAmount = "Amount_5_9BB6E2444CD3AA340121BA986DA11205",
    startItem = "StartingItem_4_3D162DE74BCEEDB231B953B9BDE94D2F",
    cookTime = "CookingTime_19_7E86F408455596762BB5F0A0A8BA418C",
    returns = "ReturnItems_18_85F00B674C1EB84455639380084002F0",
}
Data.Key = Key

local RECIPES = "/Game/SurvivalGameKitV2/Blueprints/Items/MasterLists/MasterCraftingRecipeList.MasterCraftingRecipeList"
local COOKING = "/Game/SurvivalGameKitV2/Blueprints/Items/MasterLists/MasterCookingList.MasterCookingList"

function Data.valid(object)
    if object == nil then return false end
    local ok, result = pcall(function() return object:IsValid() end)
    return ok and result == true
end
local valid = Data.valid

function Data.try(fn)
    local ok, result = pcall(fn)
    if ok then return result end
end
local try = Data.try

local items, uses, cooking = nil, nil, nil

local loading = nil

local function itemDetails()
    local instance = try(function() return FindFirstOf("BP_SGKGameInstance_C") end)
    if not valid(instance) then return nil end
    local details = try(function() return instance.CachedItemDetails end)
    local count = details and try(function() return details:GetArrayNum() end)
    if type(count) == "number" then return details, count, instance end
end

local function startItems()
    local _, count, instance = itemDetails()
    if not count then return false end
    local pending = {}
    pcall(function()
        instance.CachedItemIDToDetailsIndex:ForEach(function(key, value)
            pending[#pending + 1] = { key:get():ToString(), value:get() + 1 }
        end)
    end)
    if #pending == 0 then return false end
    loading = { count = count, pending = pending, position = 1, found = {} }
    return true
end

function Data.warm(budget)
    if items then return true end
    if not loading and not startItems() then return false end
    local work = loading
    local details, count = itemDetails()
    if not details or count ~= work.count then
        loading = nil
        return false
    end
    local last = math.min(#work.pending, work.position + (budget or math.huge) - 1)
    for index = work.position, last do
        local id, position = work.pending[index][1], work.pending[index][2]
        local row = try(function() return details[position] end)
        if row then
            local consumable = try(function() return row[Key.consumable] end)
            work.found[id] = {
                name = try(function() return row[Key.name]:ToString() end) or id,
                weight = try(function() return row[Key.weight] end) or 0,
                fuel = try(function() return row[Key.fuel] end) or 0,
                hunger = consumable and try(function() return consumable[Key.hunger] end) or 0,
                thirst = consumable and try(function() return consumable[Key.thirst] end) or 0,
            }
        end
    end
    work.position = last + 1
    if work.position <= #work.pending then return false end
    items, loading = work.found, nil
    return true
end

local function loadItems()
    Data.warm(math.huge)
    return items
end

function Data.item(id)
    local all = loadItems()
    return all and all[id]
end

function Data.name(id)
    local item = Data.item(id)
    return item and item.name or id
end

local function eachRow(path, fn)
    local tbl = StaticFindObject(path)
    if not valid(tbl) then return false end
    return pcall(function() tbl:ForEachRow(fn) end)
end

function Data.usedIn(id)
    if not uses then
        local found = {}
        local ok = eachRow(RECIPES, function(_, row)
            local name = try(function() return row[Key.recipeName]:ToString() end)
            pcall(function()
                row[Key.cost]:ForEach(function(_, wrapped)
                    local cost = wrapped:get()
                    local item = cost[Key.costItem].RowName:ToString()
                    found[item] = found[item] or {}
                    if name and name ~= "" then table.insert(found[item], name) end
                end)
            end)
        end)
        if not ok then return {} end
        for _, list in pairs(found) do table.sort(list) end
        uses = found
    end
    return uses[id] or {}
end

function Data.cooking(id)
    if not cooking then
        local found = {}
        local ok = eachRow(COOKING, function(_, row)
            local start = try(function() return row[Key.startItem].RowName:ToString() end)
            if start then
                local product
                pcall(function()
                    row[Key.returns]:ForEach(function(_, wrapped)
                        product = product or wrapped:get()[Key.costItem].RowName:ToString()
                    end)
                end)
                found[start] = { time = try(function() return row[Key.cookTime] end) or 0, product = product }
            end
        end)
        if not ok then return nil end
        cooking = found
    end
    return cooking[id]
end

local fuels, fuelsAt = nil, nil
local FUEL_REFRESH = 300

function Data.isFuel(id)
    if not fuels or os.clock() - fuelsAt > FUEL_REFRESH then
        local found = {}
        for _, class in ipairs({ "BP_CookingComponent_C", "BP_CraftingComponent_C" }) do
            for _, component in ipairs(FindAllOf(class) or {}) do
                if valid(component) then
                    pcall(function()
                        component.FuelItems:ForEach(function(_, wrapped)
                            found[wrapped:get().RowName:ToString()] = true
                        end)
                    end)
                end
            end
        end
        if next(found) then fuels = found end
        if not fuels then return false end
        fuelsAt = os.clock()
    end
    return fuels[id] == true
end

function Data.duration(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    if seconds < 60 then return string.format("%ds", seconds) end
    if seconds < 3600 then return string.format("%dm %02ds", seconds // 60, seconds % 60) end
    return string.format("%dh %02dm", seconds // 3600, seconds % 3600 // 60)
end

return Data
