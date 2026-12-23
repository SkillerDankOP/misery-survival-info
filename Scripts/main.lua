local Data = require("data")
local Base = require("base")
local Manual = require("manual")

local TAG = "[MiseryInfo] "
local function log(message) print(TAG .. message .. "\n") end
local valid, try = Data.valid, Data.try
local call, get = Data.call, Data.get

local T = Hub.translate({
    ru = {
        ["Survival info"] = "Полезная информация",
        ["Status labels"] = "Метки состояния",
        ["Label distance (m)"] = "Дальность меток (м)",
        ["Extra tooltip info"] = "Больше данных в подсказках",
        ["Needs fertilizer"] = "Нужно удобрение",
        ["Needs fuel"] = "Нужно топливо",
        ["Off"] = "Выкл",
        ["No power"] = "Нет питания",
        ["Fuel %d%%"] = "Топливо %d%%",
        ["Charge %d%%"] = "Заряд %d%%",
        ["%s left"] = "ещё %s",
        ["Per kg: %d food, %d water"] = "На кг: еда %d, вода %d",
        ["Per kg: %d food"] = "На кг: еда %d",
        ["Per kg: %d water"] = "На кг: вода %d",
        ["Burns for %s"] = "Горит %s",
        ["Field manual in tooltips"] = "Справочник в подсказках",
        ["What an item crafts and cooks into, its recipes, and which stations burn it or use it as fertilizer"] = "Во что предмет крафтится и готовится, его рецепты и какие станции сжигают его или используют как удобрение",
        ["Fuel for: %s"] = "Топливо для: %s",
        ["Fertilizer for: %s"] = "Удобрение для: %s",
        ["Cooks into: %s in %s at %s"] = "Готовится в: %s за %s (%s)",
        ["Smelts into: %s in %s at %s"] = "Переплавляется в: %s за %s (%s)",
        ["Grows into: %s in %s at %s"] = "Вырастает в: %s за %s (%s)",
        ["Cooked from: %s"] = "Готовится из: %s",
        ["Smelted from: %s"] = "Выплавляется из: %s",
        ["Grown from: %s"] = "Вырастает из: %s",
        ["Recipes (%d): %s"] = "Рецепты (%d): %s",
        ["stove"] = "плита",
        ["smelter"] = "плавильня",
        ["planter"] = "грядка",
        ["oven"] = "печь",
        ["Field manual"] = "Справочник",
        ["Search the field manual"] = "Поиск в справочнике",
        ["Shows every recipe, cooking and fuel use of an item. Right-click an item and choose FIELD MANUAL, or bind a key to search by name."] = "Показывает все рецепты, готовку и топливо для предмета. Нажмите правой кнопкой на предмет и выберите СПРАВОЧНИК или назначьте клавишу для поиска по названию.",
        ["FIELD MANUAL"] = "СПРАВОЧНИК",
        ["Recipes (%d):"] = "Рецепты (%d):",
        ["and %d more"] = "и ещё %d",
        ["No recipes, cooking or fuel use"] = "Нет рецептов, готовки или применения как топлива",
        ["No item matches %s"] = "Нет предметов по запросу %s",
        ["%d items match %s"] = "Найдено предметов по запросу %s: %d",
        ["Type part of an item name."] = "Введите часть названия предмета.",
        ["Wood"] = "Дерево",
        ["Search"] = "Найти",
        ["Open the inventory to search the field manual"] = "Откройте инвентарь, чтобы искать в справочнике",
        ["Show"] = "Показать",
        ["Cancel"] = "Отмена",
        ["%s and %d more"] = "%s и ещё %d",
        ["Base board"] = "Сводка базы",
        ["With the inventory"] = "С инвентарём",
        ["Always"] = "Всегда",
        ["Switch the base board"] = "Переключить сводку базы",
        ["On screen"] = "На экране",
        ["Base alerts"] = "Оповещения базы",
        ["Base alerts on the map"] = "Оповещения базы на карте",
        ["Emission warning"] = "Предупреждение о выбросе",
        ["Base"] = "База",
        ["%s: %s"] = "%s: %s",
        ["%s: %s ready"] = "%s: %s готово",
        ["%d ready"] = "готово: %d",
        ["Out of fuel"] = "Нет топлива",
        ["Burning fuel, nothing cooking"] = "Горит впустую",
        ["No power: %s"] = "Нет питания: %s",
        ["Idle: %s"] = "Без дела: %s",
        ["Next emission in %s"] = "Выброс через %s",
        ["Emission in %s"] = "Выброс через %s",
        ["Stoves, planters and generators at your base"] = "Плиты, грядки и генераторы на базе",
        ["Ready"] = "Готово",
        ["Burning fuel"] = "Горит впустую",
        ["%d need you"] = "Нужно внимание: %d",
        ["Emission countdown on screen"] = "Отсчёт до выброса на экране",
        ["Last 10 minutes"] = "Последние 10 минут",
    },
})

local settings = Hub.settings({
    title = "Survival info",
    translate = T,
    { key = "labels", label = "Status labels", type = "toggle", default = true },
    { key = "label_distance", label = "Label distance (m)", type = "number", min = 2, max = 30, step = 1, default = 10 },
    { key = "tooltips", label = "Extra tooltip info", type = "toggle", default = true },
    {
        key = "manual", label = "Field manual in tooltips", type = "toggle", default = true,
        description = "What an item crafts and cooks into, its recipes, and which stations burn it or use it as fertilizer",
    },
    {
        key = "manualKey", label = "Search the field manual", type = "keybind", default = "",
        description = "Shows every recipe, cooking and fuel use of an item. Right-click an item and choose FIELD MANUAL, or bind a key to search by name.",
    },
    {
        key = "board", label = "Base board", type = "choice", default = "hud", group = "Base",
        description = "Stoves, planters and generators at your base",
        choices = {
            { value = "hud", label = "On screen" }, { value = "inventory", label = "With the inventory" },
            { value = "always", label = "Always" }, { value = "off", label = "Off" },
        },
    },
    { key = "boardKey", label = "Switch the base board", type = "keybind", default = "", group = "Base" },
    { key = "base_alerts", label = "Base alerts", type = "toggle", default = true, group = "Base" },
    { key = "map_alerts", label = "Base alerts on the map", type = "toggle", default = true, group = "Base" },
    { key = "emission_warning", label = "Emission warning", type = "toggle", default = true, group = "Base" },
    {
        key = "emission_timer", label = "Emission countdown on screen", type = "choice", default = "always", group = "Base",
        choices = { { value = "always", label = "Always" }, { value = "soon", label = "Last 10 minutes" }, { value = "off", label = "Off" } },
    },
})

local ENTRY_CLASS = "/Game/SurvivalGameKitV2/Blueprints/Widgets/BP_InteractContextMenuEntry.BP_InteractContextMenuEntry_C"
local TOOLTIP_POLL_MS = 250
local ITEMS_PER_STEP = 60
local SLOT = {
    id = "ItemID_12_BF71A7764CB5AA9C7414C8B6682828FC", time = "Time_6_51E1F19A4EC9904979CC80B79F2EEE7B",
}
local ITEM_ID = "ID_2_84C2CB8945979246059C568DCD463423"
local CROP_TYPE = 3
local SCAN_SECONDS, UPDATE_SECONDS, LABEL_LIFT, LABEL_MAX_HEIGHT, DRAIN_WINDOW = 3, 0.5, 15, 80, 60
local STEP_SECONDS, SIGHT_SECONDS, LOOK_SECONDS, PREPARE_MARGIN = 0.05, 0.1, 0.1, 300
local DISCOVERY_MARGIN, TRACE_CHANNEL = 1500, 0
local NO_COLOR = { R = 0, G = 0, B = 0, A = 0 }
local USED_IN_SHOWN, COMMAND_MS = 4, 500
local MANUAL_SAMPLES = { "Resource_Scrap", "Resource_Wood", "Resource_Ash", "Food_SeedsTomato", "Food_Tomato", "Food_DeerMeatRaw" }

local state = {
    sources = {}, scannedAt = -100, updatedAt = -100, labels = {}, drain = {}, tooltips = {},
    order = {}, queue = {}, cursor = 0, lookedAt = -100, looked = nil,
}

local playerInventory = Hub.player

local function pawnLocation()
    local player = playerInventory()
    local pawn = player and get(player, "SGKCharacter")
    return valid(pawn) and call(pawn, "K2_GetActorLocation")
end

local function menuOpen()
    local player = playerInventory()
    return player ~= nil and get(player, "InventoryOpen") == true
end

local plates = { list = {}, at = -100 }

local function lookTarget()
    if os.clock() - plates.at >= SCAN_SECONDS then plates.at, plates.list = os.clock(), FindAllOf("BP_ItemName_C") or {} end
    for _, plate in ipairs(plates.list) do
        if valid(plate) and call(plate, "IsVisible") == true then
            local actor = get(plate, "LastActor")
            if valid(actor) then return actor:GetAddress() end
        end
    end
end

local slotScan = { active = 0 }

local function scanCookingSlot(_, wrapped)
    local slot = wrapped:get()
    local id = slot[SLOT.id]:ToString()
    if id ~= "None" then
        slotScan.active = slotScan.active + 1
        local remaining = tonumber(slot[SLOT.time]) or 0
        if not slotScan.soonest or remaining < slotScan.soonest then
            slotScan.soonest = remaining
            local recipe = Data.cooking(id)
            slotScan.product = recipe and recipe.product or id
            slotScan.total = recipe and recipe.time
        end
    end
end

local function eachCookingSlot(component) component.CookingSlots:ForEach(scanCookingSlot) end

local function cookingStatus(component)
    slotScan.active, slotScan.soonest, slotScan.product, slotScan.total = 0, nil, nil, nil
    pcall(eachCookingSlot, component)
    local active, soonest, product, total = slotScan.active, slotScan.soonest, slotScan.product, slotScan.total
    if active == 0 then return nil end
    local text = Data.name(product)
    if total and total > 0 and soonest then
        text = text .. string.format("  %d%%", math.floor((1 - soonest / total) * 100 + 0.5))
    end
    local on = get(component, "SwitchedOn") == true
    if on then
        text = text .. "  " .. T("%s left", Data.duration(soonest or 0))
    elseif get(component, "RequireFuel") == true then
        text = text .. "  " .. (get(component, "CookingType") == CROP_TYPE and T("Needs fertilizer") or T("Needs fuel"))
    else
        text = text .. "  " .. T("Off")
    end
    return text
end

local function powerStatus(owner, power, source)
    local key = owner:GetAddress()
    if get(power, "IsBattery") == true then
        local charge = get(power, "BatteryPower") or 0
        local maximum = get(power, "MaxBatteryPower") or 0
        if maximum <= 0 then return nil end
        if source.fuel == nil then source.fuel = (call(owner, "GetFullName") or ""):find("Generator", 1, true) ~= nil end
        local fuel = source.fuel
        local text = fuel and T("Fuel %d%%", math.floor(charge / maximum * 100 + 0.5)) or T("Charge %d%%", math.floor(charge / maximum * 100 + 0.5))
        local now = os.clock()
        local history = state.drain[key]
        if not history or charge > history.charge + 0.001 then
            history = { charge = charge, at = now }
            state.drain[key] = history
        elseif now - history.at >= 5 and charge < history.charge then
            local rate = (history.charge - charge) / (now - history.at)
            text = text .. "  " .. T("%s left", Data.duration(charge / rate))
            if now - history.at > DRAIN_WINDOW then state.drain[key] = { charge = charge, at = now } end
        end
        return text
    end
    local required = get(power, "RequiredPower") or 0
    if required > 0 and get(power, "HasRequiredPower") == false then return T("No power") end
end

local function readCooking(source) return cookingStatus(source.component) end
local function readPower(source) return powerStatus(source.owner, source.component, source) end

local function collect(here, reach)
    local list = {}
    local function near(owner)
        local spot = call(owner, "K2_GetActorLocation")
        if spot and (spot.X - here.X) ^ 2 + (spot.Y - here.Y) ^ 2 + (spot.Z - here.Z) ^ 2 <= reach * reach then return spot end
    end
    for _, component in ipairs(FindAllOf("BP_CookingComponent_C") or {}) do
        local owner = valid(component) and call(component, "GetOwner")
        local spot = valid(owner) and near(owner)
        if spot then
            list[#list + 1] = { owner = owner, component = component, spot = spot, read = readCooking }
        end
    end
    for _, power in ipairs(FindAllOf("BP_MasterPowerComponent_C") or {}) do
        local owner = valid(power) and call(power, "GetOwner")
        local spot = valid(owner) and near(owner)
        if spot then
            list[#list + 1] = { owner = owner, component = power, spot = spot, read = readPower }
        end
    end
    local kept = {}
    for _, source in ipairs(list) do
        local key = source.owner:GetAddress()
        if state.drain[key] then kept[key] = state.drain[key] end
    end
    state.drain = kept
    return list
end

local function createLabel(owner)
    local player = playerInventory()
    local pawn = player and try(function() return player.SGKCharacter end)
    local controller = valid(pawn) and try(function() return pawn.Controller end)
    local lib = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local class = StaticFindObject(ENTRY_CLASS)
    local componentClass = StaticFindObject("/Script/UMG.WidgetComponent")
    if not valid(controller) or not valid(lib) or not valid(class) or not valid(componentClass) then return nil end
    local widget = try(function() return lib:Create(pawn, class, controller) end)
    if not valid(widget) then return nil end
    local identity = { Translation = { X = 0, Y = 0, Z = 0 }, Rotation = { X = 0, Y = 0, Z = 0, W = 1 }, Scale3D = { X = 1, Y = 1, Z = 1 } }
    local component = try(function() return owner:AddComponentByClass(componentClass, false, identity, false) end)
    if not valid(component) then return nil end
    pcall(function() component:SetCollisionEnabled(0) end)
    pcall(function() component:SetGenerateOverlapEvents(false) end)
    pcall(function()
        component:SetWidgetSpace(1)
        component:SetDrawAtDesiredSize(true)
        component:SetWidget(widget)
    end)
    pcall(function() widget.Selected:SetVisibility(1) end)
    local origin, extent = {}, {}
    pcall(function() owner:GetActorBounds(true, origin, extent, false) end)
    local base = try(function() return owner:K2_GetActorLocation() end)
    if base and type(origin.Z) == "number" and type(extent.Z) == "number" then
        local top = math.min(origin.Z + extent.Z, base.Z + LABEL_MAX_HEIGHT)
        pcall(function() component:K2_SetWorldLocation({ X = origin.X, Y = origin.Y, Z = top + LABEL_LIFT }, false, {}, false) end)
    end
    return { component = component, widget = widget, text = nil, shown = true }
end

local function cameraLocation()
    local player = playerInventory()
    local pawn = player and get(player, "SGKCharacter")
    local controller = valid(pawn) and get(pawn, "Controller")
    local manager = valid(controller) and get(controller, "PlayerCameraManager")
    return valid(manager) and call(manager, "GetCameraLocation"), pawn
end

local sightIgnored = {}

local function traceSight(kismet, owner, camera, point, hit)
    kismet:LineTraceSingle(owner, camera, point, TRACE_CHANNEL, false, sightIgnored, 0, hit, true, NO_COLOR, NO_COLOR, 0)
end

local sightHit, sightKismet = {}, nil

local function canSee(owner, label, camera, pawn)
    label.point = label.point or call(label.component, "K2_GetComponentLocation")
    local point = label.point
    if not valid(sightKismet) then sightKismet = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") end
    local kismet = sightKismet
    if not point or not camera or not valid(kismet) then return true end
    local hit = sightHit
    sightIgnored[1] = pawn
    local ok = pcall(traceSight, kismet, owner, camera, point, hit)
    if not ok or not hit.bBlockingHit then return true end
    local handle = get(hit, "Component")
    local struck = handle ~= nil and call(handle, "Get")
    local blocker = struck and call(struck, "GetOwner")
    return valid(blocker) and blocker:GetAddress() == owner:GetAddress()
end

local function setComponentVisible(component, visible) component:SetVisibility(visible, true) end

local function show(label, visible)
    if label.shown == visible then return end
    label.shown = visible
    pcall(setComponentVisible, label.component, visible)
end

local LABEL_BLOCKS = { "TextBlock_86", "TextBlock" }
local function setBlockText(block, text) block:SetText(FText(text)) end

local function setLabel(label, text)
    if label.text == text then return end
    label.text = text
    for _, name in ipairs(LABEL_BLOCKS) do
        local block = get(label.widget, name)
        if valid(block) then pcall(setBlockText, block, text) end
    end
end

local function destroyLabel(label)
    if valid(label.component) then pcall(function() label.component:K2_DestroyComponent(label.component) end) end
end

local function clearLabels()
    for key, label in pairs(state.labels) do
        destroyLabel(label)
        state.labels[key] = nil
    end
end

local function labelLive(key)
    local label = state.labels[key]
    if not label then return nil end
    if valid(label.component) and valid(label.widget) then return label end
    destroyLabel(label)
    state.labels[key] = nil
end

local function resetWorld()
    clearLabels()
    plates.list, plates.at = {}, -100
    state.sources, state.scannedAt, state.drain, state.order, state.queue = {}, -100, {}, {}, {}
end

local function within(spot, here, reach)
    return (spot.X - here.X) ^ 2 + (spot.Y - here.Y) ^ 2 + (spot.Z - here.Z) ^ 2 <= reach * reach
end

local function stepSight(here, reach, all)
    if os.clock() - state.lookedAt >= LOOK_SECONDS then state.lookedAt, state.looked = os.clock(), lookTarget() end
    local waiting = table.remove(state.queue)
    if waiting and valid(waiting.source.owner) and not state.labels[waiting.key] then
        local label = createLabel(waiting.source.owner)
        if label then
            state.labels[waiting.key] = label
            state.order[#state.order + 1] = waiting
            setLabel(label, waiting.text)
            show(label, false)
        end
    end
    local order = state.order
    if #order == 0 then return end
    local camera, pawn = cameraLocation()
    for _ = 1, all and #order or math.ceil(#order * STEP_SECONDS / SIGHT_SECONDS) do
        state.cursor = state.cursor % #order + 1
        local entry = order[state.cursor]
        local label, owner = labelLive(entry.key), entry.source.owner
        if label and valid(owner) then
            show(label, within(entry.source.spot, here, reach) and entry.key ~= state.looked and canSee(owner, label, camera, pawn))
        end
    end
end

local function stepLabels(all)
    if not settings.labels then
        if next(state.labels) then clearLabels() end
        return
    end
    local player = playerInventory()
    local character = player and get(player, "SGKCharacter")
    local world = valid(character) and character:GetAddress() or nil
    if world ~= state.world then
        resetWorld()
        state.world = world
    end
    if menuOpen() then
        for key in pairs(state.labels) do
            local label = labelLive(key)
            if label then show(label, false) end
        end
        return
    end
    local here = pawnLocation()
    if not here then return end
    local reach = settings.label_distance * 100
    if os.clock() - state.scannedAt > SCAN_SECONDS then
        state.sources, state.scannedAt = collect(here, reach + DISCOVERY_MARGIN), os.clock()
        if not all then return end
    end
    if os.clock() - state.updatedAt < UPDATE_SECONDS then
        stepSight(here, reach, all)
        return
    end
    state.updatedAt = os.clock()
    local seen = {}
    state.order, state.queue = {}, {}
    for _, source in ipairs(state.sources) do
        if within(source.spot, here, reach + PREPARE_MARGIN) and valid(source.owner) and valid(source.component) then
            local key = source.owner:GetAddress()
            local text = not seen[key] and source.read(source)
            if text then
                seen[key] = true
                local label = labelLive(key)
                local list = label and state.order or state.queue
                list[#list + 1] = { key = key, source = source, text = text }
                if label then setLabel(label, text) end
            end
        end
    end
    for key, label in pairs(state.labels) do
        if not seen[key] or not valid(label.component) or not valid(label.widget) then
            destroyLabel(label)
            state.labels[key] = nil
        end
    end
    if all then stepSight(here, reach, true) end
end

local function tooltipLines(id)
    local item = Data.item(id)
    if not item then return {} end
    local lines = {}
    if item.weight > 0 and (item.hunger > 0 or item.thirst > 0) then
        local food, water = math.floor(item.hunger / item.weight + 0.5), math.floor(item.thirst / item.weight + 0.5)
        if item.hunger > 0 and item.thirst > 0 then lines[#lines + 1] = T("Per kg: %d food, %d water", food, water)
        elseif item.hunger > 0 then lines[#lines + 1] = T("Per kg: %d food", food)
        else lines[#lines + 1] = T("Per kg: %d water", water) end
    end
    if item.fuel > 0 and Data.isFuel(id) then lines[#lines + 1] = T("Burns for %s", Data.duration(item.fuel)) end
    if settings.manual then
        for _, line in ipairs(Manual.lines(id, USED_IN_SHOWN)) do lines[#lines + 1] = line end
    end
    return lines
end

local function decorateTooltip(tooltip)
    if not settings.tooltips or not valid(tooltip) then return end
    local block = try(function() return tooltip.ItemDescriptionText end)
    if not valid(block) then return end
    local id = try(function() return tooltip.InvItem[ITEM_ID]:ToString() end)
    if not id or id == "None" then return end
    local current = try(function() return block:GetText():ToString() end) or ""
    local record = state.tooltips[block:GetAddress()]
    if not record or record.shown ~= current then record = { base = current, block = block } end
    local lines = tooltipLines(id)
    local text = record.base
    if #lines > 0 then text = (text ~= "" and text .. "\n\n" or "") .. table.concat(lines, "\n") end
    record.shown = text
    state.tooltips[block:GetAddress()] = record
    if text ~= current then pcall(function() block:SetText(FText(text)) end) end
end

local function pollTooltips()
    if not settings.tooltips or not menuOpen() then return end
    for key, record in pairs(state.tooltips) do
        if not valid(record.block) then state.tooltips[key] = nil end
    end
    for _, tooltip in ipairs(FindAllOf("BP_ItemTooltip_C") or {}) do
        local name = valid(tooltip) and (try(function() return tooltip:GetFullName() end) or "") or ""
        local live = name:find("/Engine/Transient", 1, true) and not name:find("Default__", 1, true)
        local ok, problem = true, nil
        if live then ok, problem = pcall(decorateTooltip, tooltip) end
        if not ok and not state.reported then
            state.reported = true
            log("tooltip failed: " .. tostring(problem))
        end
    end
end

local NOTE_COLOR = { R = 0.95, G = 0.8, B = 0.45, A = 1 }
local MARKER_COLOR = { R = 0.95, G = 0.72, B = 0.3, A = 1 }
local BOARD_MS, EMISSION_WARN, EMISSION_SHOW, MARKER_SPREAD, BASE_REACH = 1000, 120, 3600, 400, 6000
local TIMER_SOON, TIMER_ATTENTION, TIMER_DANGER = 600, 300, 60
local board = { markers = {}, last = nil }
local boardPanel = Hub.view.panel({
    id = "board", title = T("Base board"), edge = "right", order = 20, avoidContainers = true,
    settings = settings, modeKey = "board", toggleKey = "boardKey", cycle = { "hud", "always", "inventory", "off" },
    labels = { hud = T("On screen"), inventory = T("With the inventory"), always = T("Always"), off = T("Off") },
})
local timerPanel = Hub.view.panel({ id = "emission", edge = "bottomleft", order = 10, frame = false, step = "heading" })

local function notify(text)
    if not settings.base_alerts then return end
    Hub.notify(text, NOTE_COLOR)
    log("alert " .. text)
end

local function emissionLeft()
    local world = Hub.world()
    return world and world.emission
end

local REASONS = { fuel = "Needs fuel", fertilizer = "Needs fertilizer", ready = "Ready", off = "Off", burning = "Burning fuel" }

local function markerGroups(rows)
    local groups = {}
    for _, row in ipairs(rows) do
        if REASONS[row.attention] and row.spot then
            local group
            for _, candidate in ipairs(groups) do
                if (candidate.spot.X - row.spot.X) ^ 2 + (candidate.spot.Y - row.spot.Y) ^ 2 <= MARKER_SPREAD * MARKER_SPREAD then group = candidate break end
            end
            if group then
                group.rows[#group.rows + 1] = row
            else
                groups[#groups + 1] = { spot = row.spot, rows = { row } }
            end
        end
    end
    return groups
end

local function syncMarkers(rows, here)
    local map = Hub.shared and Hub.shared("MiseryMap")
    local wanted = {}
    local atBase = false
    for _, row in ipairs(rows) do
        if here and row.spot and (row.spot.X - here.X) ^ 2 + (row.spot.Y - here.Y) ^ 2 <= BASE_REACH * BASE_REACH then
            atBase = true
            break
        end
    end
    if map and map.addMarker and settings.map_alerts and atBase then
        for index, group in ipairs(markerGroups(rows)) do
            local key = "info:" .. index
            wanted[key] = true
            local first = group.rows[1]
            local label = #group.rows == 1 and first.name .. ": " .. T(REASONS[first.attention]) or T("%d need you", #group.rows)
            local signature = label .. string.format("@%.0f,%.0f", group.spot.X, group.spot.Y)
            if board.markers[key] ~= signature then
                board.markers[key] = signature
                pcall(map.addMarker, key, group.spot, label, MARKER_COLOR)
            end
        end
    end
    for key in pairs(board.markers) do
        if not wanted[key] then
            board.markers[key] = nil
            if map and map.removeMarker then pcall(map.removeMarker, key) end
        end
    end
end

local STOPPED = { fuel = true, fertilizer = true }

local function nameList(devices)
    local names, counts = {}, {}
    for _, name in ipairs(devices) do
        if not counts[name] then names[#names + 1] = name end
        counts[name] = (counts[name] or 0) + 1
    end
    local shown = {}
    for index = 1, math.min(#names, USED_IN_SHOWN) do
        local name = names[index]
        shown[index] = counts[name] > 1 and string.format("%s (%d)", name, counts[name]) or name
    end
    local text = table.concat(shown, ", ")
    return #names > USED_IN_SHOWN and T("%s and %d more", text, #names - USED_IN_SHOWN) or text
end

local function boardLines(summary, left)
    local lines = {}
    if left and left <= EMISSION_SHOW then
        lines[#lines + 1] = { text = T("Next emission in %s", Data.duration(left)), tone = left <= EMISSION_WARN and "warning" or "dim" }
    end
    if #summary.unpowered > 0 then lines[#lines + 1] = { text = T("No power: %s", nameList(summary.unpowered)), tone = "danger" } end
    local grouped = {}
    for _, row in ipairs(summary.rows) do
        local tone = STOPPED[row.attention] and "danger" or row.attention and "warning" or "text"
        local key = row.name .. "\n" .. row.text .. "\n" .. tone
        local line = grouped[key]
        if line then
            line.count = line.count + 1
        else
            line = { name = row.name, body = row.text, tone = tone, count = 1 }
            grouped[key] = line
            lines[#lines + 1] = line
        end
    end
    for _, line in ipairs(lines) do
        if line.body then
            line.text = (line.count > 1 and string.format("%s (%d)", line.name, line.count) or line.name) .. ": " .. line.body
        end
    end
    if #summary.idle > 0 then lines[#lines + 1] = { text = T("Idle: %s", nameList(summary.idle)), tone = "dim" } end
    if #lines > 0 then table.insert(lines, 1, { text = T("Base"), tone = "heading", step = "heading" }) end
    return lines
end

local function stepBoard()
    local player = playerInventory()
    local pawn = player and get(player, "SGKCharacter")
    local hud = player and get(player, "PlayerHUD")
    if not valid(pawn) or not valid(hud) then
        if board.world then
            board.world, board.worldHud, board.worldPawn = nil, nil, nil
            Base.reset()
        end
        return
    end
    local hudAddress, pawnAddress = hud:GetAddress(), pawn:GetAddress()
    if not board.world or board.worldHud ~= hudAddress or board.worldPawn ~= pawnAddress then
        Base.reset()
        board.world, board.worldHud, board.worldPawn, board.warned = true, hudAddress, pawnAddress, nil
    end
    local summary = Base.step(T, notify)
    syncMarkers(summary.rows, call(pawn, "K2_GetActorLocation"))
    local left = emissionLeft()
    if left and settings.emission_warning then
        if left <= EMISSION_WARN and board.warned ~= true and (board.last or 0) > EMISSION_WARN then
            board.warned = true
            notify(T("Emission in %s", Data.duration(left)))
        elseif left > EMISSION_WARN then
            board.warned = nil
        end
    end
    board.last = left
    local timerMode = settings.emission_timer
    if settings.board ~= "off" then
        board.lines = boardLines(summary, timerMode == "off" and left or nil)
        boardPanel.show(board.lines)
    else
        board.lines = {}
        boardPanel.hide()
    end
    if left and timerMode ~= "off" and (timerMode == "always" or left <= TIMER_SOON) then
        local tone = left <= TIMER_DANGER and "danger" or (left <= TIMER_ATTENTION and "warning" or "text")
        timerPanel.show({ { text = T("Emission in %s", Data.duration(left)), tone = tone } })
    else
        timerPanel.hide()
    end
end

local function clearBoard()
    local map = Hub.shared and Hub.shared("MiseryMap")
    for key in pairs(board.markers) do
        if map and map.removeMarker then pcall(map.removeMarker, key) end
    end
    board.markers = {}
end

if Hub.share then
    Hub.share({
        debug = function()
            local texts = {}
            for _, line in ipairs(board.lines or {}) do texts[#texts + 1] = line.text end
            local markers = 0
            for _ in pairs(board.markers) do markers = markers + 1 end
            local manual = {}
            for _, id in ipairs(MANUAL_SAMPLES) do manual[id] = tooltipLines(id) end
            return {
                devices = Base.count(), lines = texts, board = boardPanel.debug(), timer = timerPanel.debug(), markers = markers,
                emission = emissionLeft(), layout = Hub.layout.debug and Hub.layout.debug(), manual = manual, manualMs = state.manualMs,
                page = Manual.debug(),
            }
        end,
    })
end

local function boardLoop()
    if not Data.warm(ITEMS_PER_STEP) then return end
    if not state.manualMs then
        local started = os.clock()
        local which = state.recipesMs and "cooking" or "recipes"
        local ok = pcall(which == "cooking" and Data.cooking or Data.recipes, "")
        local ms = math.floor((os.clock() - started) * 1000 + 0.5)
        if which == "recipes" then
            state.recipesMs = ms
        else
            state.manualMs = state.recipesMs + ms
            log(string.format("field manual cached: recipes %d ms, cooking %d ms (%s)", state.recipesMs, ms, tostring(ok)))
        end
        return
    end
    local ok, problem = pcall(stepBoard)
    if not ok and not board.reported then
        board.reported = true
        log("board failed: " .. tostring(problem))
    end
    if Manual.isOpen() then
        local shown, why = pcall(Manual.refresh)
        if not shown and not state.manualReported then
            state.manualReported = true
            log("field manual failed: " .. tostring(why))
        end
    end
end
LoopInGameThreadWithDelay(BOARD_MS, boardLoop)
LoopInGameThreadWithDelay(TOOLTIP_POLL_MS, function() pcall(pollTooltips) end)

Manual.setup(T)
Hub.layout.onScreen(function()
    if Manual.isOpen() then Manual.refresh() end
    if not state.warm then return end
    state.updatedAt = -100
    stepLabels(true)
end)
settings.onPress("manualKey", function() Manual.ask() end)
Hub.actions.item({
    id = "manual", label = T("FIELD MANUAL"),
    when = function(itemId) return settings.manual and Data.item(itemId) ~= nil end,
    run = function(itemId) Manual.open(itemId) end,
})

local COMMAND_FILE = Hub.dataPath("command.txt")
LoopInGameThreadWithDelay(COMMAND_MS, function()
    local file = io.open(COMMAND_FILE, "r")
    if not file then return end
    local command = (file:read("a") or ""):gsub("%s+$", "")
    file:close()
    os.remove(COMMAND_FILE)
    local verb, argument = command:match("^(%S+)%s*(.*)$")
    if verb == "manual" then
        log("command manual " .. argument .. ": " .. tostring(Manual.open(argument)))
    elseif verb == "search" then
        log("command search " .. argument .. ": " .. #Manual.search(argument) .. " matches")
    elseif verb == "close" then
        Manual.close()
    elseif verb == "confirm" then
        Hub.modal.confirm()
    else
        log("unknown command: " .. command)
    end
end)
LoopInGameThreadAfterFrames(2, function()
    if not state.warm then
        state.warm = Data.warm(ITEMS_PER_STEP)
        return
    end
    if os.clock() - (state.steppedAt or -100) < STEP_SECONDS then return end
    state.steppedAt = os.clock()
    local ok, problem = pcall(stepLabels)
    if not ok and not state.labelReported then
        state.labelReported = true
        log("labels failed: " .. tostring(problem))
    end
end)
if Hub.events then Hub.events.on("load", resetWorld) end
Hub.onUnload(function()
    clearLabels()
    clearBoard()
    Manual.close()
    for _, record in pairs(state.tooltips) do
        if valid(record.block) then pcall(function() record.block:SetText(FText(record.base)) end) end
    end
    state.tooltips = {}
end)
log("START")
