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
    crafted = "CraftedItems_22_E469062542D1554151AC9391C992A01E",
    cookTypes = "CookingType_23_EDC994D84D5A7BF1235DE3A60854943C",
    costItem = "Item_2_75DA1F3645FDA366094190A853658F2B",
    costAmount = "Amount_5_9BB6E2444CD3AA340121BA986DA11205",
    startItem = "StartingItem_4_3D162DE74BCEEDB231B953B9BDE94D2F",
    cookTime = "CookingTime_19_7E86F408455596762BB5F0A0A8BA418C",
    returns = "ReturnItems_18_85F00B674C1EB84455639380084002F0",
}
Data.Key = Key

local RECIPES = "/Game/SurvivalGameKitV2/Blueprints/Items/MasterLists/MasterCraftingRecipeList.MasterCraftingRecipeList"
local COOKING = "/Game/SurvivalGameKitV2/Blueprints/Items/MasterLists/MasterCookingList.MasterCookingList"

-- WHY: a closure per call (try(function() ... end)) was most of MiseryInfo's share of the garbage all Hub mods
-- collect; valid, call and get pcall fixed functions instead, which allocates nothing.
local function isValid(object) return object:IsValid() end

function Data.valid(object)
    if object == nil then return false end
    local ok, result = pcall(isValid, object)
    return ok and result == true
end
local valid = Data.valid

function Data.try(fn)
    local ok, result = pcall(fn)
    if ok then return result end
end
local try = Data.try

local function invoke(object, name, ...) return object[name](object, ...) end

function Data.call(object, name, ...)
    local ok, result = pcall(invoke, object, name, ...)
    if ok then return result end
end

local function index(object, key) return object[key] end

function Data.get(object, key)
    local ok, result = pcall(index, object, key)
    if ok then return result end
end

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

function Data.find(text, limit)
    local all = loadItems()
    local needle = tostring(text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if not all or needle == "" then return {} end
    local found = {}
    for id, item in pairs(all) do
        local name = item.name:lower()
        if name:find(needle, 1, true) or id:lower():find(needle, 1, true) then
            found[#found + 1] = { id = id, name = item.name, exact = name == needle, starts = name:sub(1, #needle) == needle }
        end
    end
    table.sort(found, function(a, b)
        if a.exact ~= b.exact then return a.exact end
        if a.starts ~= b.starts then return a.starts end
        return a.name < b.name
    end)
    while #found > limit do table.remove(found) end
    return found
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

local function amounts(list)
    local found, order = {}, {}
    pcall(function()
        list:ForEach(function(_, wrapped)
            local entry = wrapped:get()
            local item = entry[Key.costItem].RowName:ToString()
            if item ~= "None" then
                if not found[item] then order[#order + 1] = item end
                found[item] = (found[item] or 0) + (tonumber(entry[Key.costAmount]) or 1)
            end
        end)
    end)
    local result = {}
    for _, item in ipairs(order) do result[#result + 1] = { id = item, amount = found[item] } end
    return result
end

function Data.recipes(id)
    if not uses then
        local found = {}
        local ok = eachRow(RECIPES, function(_, row)
            local name = try(function() return row[Key.recipeName]:ToString() end) or ""
            local products = amounts(try(function() return row[Key.crafted] end))
            for _, cost in ipairs(amounts(try(function() return row[Key.cost] end))) do
                found[cost.id] = found[cost.id] or {}
                table.insert(found[cost.id], { name = name, amount = cost.amount, products = products })
            end
        end)
        if not ok then return {} end
        for _, list in pairs(found) do table.sort(list, function(a, b) return a.name < b.name end) end
        uses = found
    end
    return uses[id] or {}
end

local function cookingKinds(row)
    local kinds = {}
    pcall(function()
        row[Key.cookTypes]:ForEach(function(element)
            local value = type(element) == "userdata" and element:get() or element
            if type(value) == "number" then kinds[#kinds + 1] = value end
        end)
    end)
    table.sort(kinds)
    return kinds
end

local function loadCooking()
    if cooking then return cooking end
    local found, made = {}, {}
    local ok = eachRow(COOKING, function(_, row)
        local start = try(function() return row[Key.startItem].RowName:ToString() end)
        if start then
            local returns = amounts(try(function() return row[Key.returns] end))
            local kinds = cookingKinds(row)
            local product = returns[1] and returns[1].id
            found[start] = {
                time = try(function() return row[Key.cookTime] end) or 0, product = product,
                amount = returns[1] and returns[1].amount or 1, kinds = kinds,
            }
            if product then
                made[product] = made[product] or {}
                table.insert(made[product], { from = start, kinds = kinds })
            end
        end
    end)
    if not ok then return nil end
    cooking = { start = found, made = made }
    return cooking
end

function Data.cooking(id)
    local all = loadCooking()
    return all and all.start[id]
end

function Data.cookedFrom(id)
    local all = loadCooking()
    return all and all.made[id] or {}
end

function Data.stationName(owner)
    local class = try(function() return owner:GetClass():GetFName():ToString() end) or ""
    local core = class:match("^BP_(.-)_C$") or class
    local item = Data.item("BuildPart_" .. core)
    if item and item.name ~= "" then return item.name end
    local words = core:gsub("_", " "):gsub("(%l)(%u)", "%1 %2"):lower()
    return (words:gsub("^%l", string.upper))
end

local stations, stationsAt = nil, nil
local STATION_REFRESH = 300
Data.CROP = 3

local function addName(map, id, name)
    map[id] = map[id] or {}
    map[id][name] = true
end

function Data.stations()
    if stations and os.clock() - stationsAt <= STATION_REFRESH then return stations end
    local found = { fuel = {}, fertilizer = {}, kinds = {} }
    local any = false
    for _, class in ipairs({ "BP_CookingComponent_C", "BP_CraftingComponent_C" }) do
        for _, component in ipairs(FindAllOf(class) or {}) do
            local owner = valid(component) and try(function() return component:GetOwner() end)
            if valid(owner) then
                local name = Data.stationName(owner)
                local kind = class == "BP_CookingComponent_C" and try(function() return component.CookingType end) or nil
                if type(kind) == "number" then found.kinds[kind] = found.kinds[kind] or name end
                local target = kind == Data.CROP and found.fertilizer or found.fuel
                pcall(function()
                    component.FuelItems:ForEach(function(_, wrapped)
                        addName(target, wrapped:get().RowName:ToString(), name)
                        any = true
                    end)
                end)
            end
        end
    end
    if any or not stations then stations, stationsAt = found, os.clock() end
    return stations
end

local function sortedNames(set)
    local list = {}
    for name in pairs(set or {}) do list[#list + 1] = name end
    table.sort(list)
    return list
end

function Data.fuelFor(id)
    return sortedNames(Data.stations().fuel[id])
end

function Data.fertilizerFor(id)
    return sortedNames(Data.stations().fertilizer[id])
end

function Data.isFuel(id)
    return next(Data.stations().fuel[id] or {}) ~= nil
end

function Data.kindName(kind)
    return Data.stations().kinds[kind]
end

function Data.duration(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    if seconds < 60 then return string.format("%ds", seconds) end
    if seconds < 3600 then return string.format("%dm %02ds", seconds // 60, seconds % 60) end
    return string.format("%dh %02dm", seconds // 3600, seconds % 3600 // 60)
end

return Data
