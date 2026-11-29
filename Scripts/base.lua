local Data = require("data")

local Base = {}

local valid, try = Data.valid, Data.try
local SLOT_ID, SLOT_TIME = "ItemID_12_BF71A7764CB5AA9C7414C8B6682828FC", "Time_6_51E1F19A4EC9904979CC80B79F2EEE7B"
local CELL = {
    occupied = "Occupied_7_0F396F8C4E8A3B8E24C3BF9D4E366AAC", root = "RootIndex_4_31C49987405FF01267287D9E3381FC5E",
    index = "SelfIndex_2_277281E743D41F5A7B4963B58ABB6819",
}
local CROP_TYPE, GENERATED, LEVEL = 3, "/WorldGeneration/", ":PersistentLevel."
local SCAN_SECONDS, LOW_FUEL, DRAIN_WINDOW, WARMUP_SECONDS, READS_PER_STEP = 3, 0.15, 60, 8, 4

local state = { devices = {}, scannedAt = -100, startedAt = nil }

function Base.built(owner)
    local name = try(function() return owner:GetFullName() end) or ""
    return name:find(LEVEL, 1, true) ~= nil and not name:find(GENERATED, 1, true)
end

local function deviceName(owner)
    local class = try(function() return owner:GetClass():GetFName():ToString() end) or ""
    local core = class:match("^BP_(.-)_C$") or class
    local item = Data.item("BuildPart_" .. core)
    if item and item.name ~= "" then return item.name end
    local words = core:gsub("_", " "):gsub("(%l)(%u)", "%1 %2"):lower()
    return (words:gsub("^%l", string.upper))
end

local function readCook(component)
    local total = try(function() return component.CookingSlots:GetArrayNum() end) or 0
    local fuelSlots = try(function() return component.NumberOfFuelSlots end) or 0
    local cookSlots = try(function() return component.NumberOfCookingSlots end) or 0
    local outputs = math.max(0, total - fuelSlots - cookSlots)
    local reading = { active = 0, ready = 0, fuel = 0 }
    pcall(function()
        component.CookingSlots:ForEach(function(_, wrapped)
            local slot = wrapped:get()
            local id = slot[SLOT_ID]:ToString()
            if id ~= "None" then
                reading.active = reading.active + 1
                local remaining = tonumber(slot[SLOT_TIME]) or 0
                if not reading.soonest or remaining < reading.soonest then
                    reading.soonest = remaining
                    local recipe = Data.cooking(id)
                    reading.product = recipe and recipe.product or id
                    reading.total = recipe and recipe.time
                end
            end
        end)
    end)
    pcall(function()
        component.Inventory:ForEach(function(_, wrapped)
            local cell = wrapped:get()
            if cell[CELL.occupied] and cell[CELL.root] == cell[CELL.index] then
                local index = cell[CELL.index]
                if index < outputs then reading.ready = reading.ready + 1
                elseif index < outputs + fuelSlots then reading.fuel = reading.fuel + 1 end
            end
        end)
    end)
    reading.readAt = os.clock()
    reading.on = try(function() return component.SwitchedOn end) == true
    reading.needsFuel = try(function() return component.RequireFuel end) == true
    reading.crop = try(function() return component.CookingType end) == CROP_TYPE
    return reading
end

local function readPower(device, power)
    if try(function() return power.IsBattery end) == true then
        local charge = try(function() return power.BatteryPower end) or 0
        local maximum = try(function() return power.MaxBatteryPower end) or 0
        if maximum <= 0 then return nil end
        local reading = { battery = true, share = charge / maximum }
        local now = os.clock()
        local history = device.drain
        if not history or charge > history.charge + 0.001 then
            device.drain = { charge = charge, at = now }
        elseif now - history.at >= 5 and charge < history.charge then
            reading.left = charge / ((history.charge - charge) / (now - history.at))
            if now - history.at > DRAIN_WINDOW then device.drain = { charge = charge, at = now } end
        end
        return reading
    end
    local required = try(function() return power.RequiredPower end) or 0
    if required > 0 and try(function() return power.HasRequiredPower end) == false then return { unpowered = true } end
end

local function scan()
    local seen = {}
    local function track(owner, kind, component)
        local key = owner:GetAddress()
        seen[key] = true
        local device = state.devices[key]
        if not device or device.kind ~= kind then
            local className = try(function() return owner:GetClass():GetFName():ToString() end) or ""
            device = { key = key, kind = kind, owner = owner, name = deviceName(owner), generator = className:find("Generator", 1, true) ~= nil }
            state.devices[key] = device
        end
        device.component = component
        device.spot = try(function() return owner:K2_GetActorLocation() end) or device.spot
    end
    for _, component in ipairs(FindAllOf("BP_CookingComponent_C") or {}) do
        local owner = valid(component) and try(function() return component:GetOwner() end)
        if valid(owner) and Base.built(owner) then track(owner, "cook", component) end
    end
    for _, power in ipairs(FindAllOf("BP_MasterPowerComponent_C") or {}) do
        local owner = valid(power) and try(function() return power:GetOwner() end)
        if valid(owner) and Base.built(owner) and not seen[owner:GetAddress()] then track(owner, "power", power) end
    end
    for key in pairs(state.devices) do
        if not seen[key] then state.devices[key] = nil end
    end
end

local function describe(device, reading, T)
    if device.kind == "cook" then
        local parts, attention = {}, nil
        if reading.active > 0 then
            local soonest = reading.soonest
            if soonest and reading.on then soonest = math.max(0, soonest - (os.clock() - reading.readAt)) end
            local text = Data.name(reading.product)
            if reading.total and reading.total > 0 and soonest then
                text = text .. string.format(" %d%%", math.floor((1 - soonest / reading.total) * 100 + 0.5))
            end
            parts[#parts + 1] = text
            if reading.on then
                parts[#parts + 1] = T("%s left", Data.duration(soonest or 0))
            elseif reading.needsFuel then
                parts[#parts + 1] = reading.crop and T("Needs fertilizer") or T("Needs fuel")
                attention = reading.crop and "fertilizer" or "fuel"
            else
                parts[#parts + 1] = T("Off")
                attention = "off"
            end
        elseif reading.on and reading.needsFuel and not reading.crop then
            parts[#parts + 1] = T("Burning fuel, nothing cooking")
            attention = "burning"
        end
        if reading.ready > 0 then
            parts[#parts + 1] = T("%d ready", reading.ready)
            attention = attention or "ready"
        end
        if #parts == 0 then return nil end
        return table.concat(parts, ", "), attention
    end
    if reading.unpowered then return T("No power"), "power" end
    local percent = math.floor(reading.share * 100 + 0.5)
    local text = device.generator and T("Fuel %d%%", percent) or T("Charge %d%%", percent)
    if reading.left then text = text .. ", " .. T("%s left", Data.duration(reading.left)) end
    if device.generator and reading.share <= 0 then return T("Out of fuel"), "fuel" end
    if device.generator and reading.share < LOW_FUEL then return text, "low" end
    return text
end

local function alertsFor(device, before, reading, T, notify)
    if not before then return end
    if device.kind == "cook" then
        if reading.active < before.active and reading.ready > before.ready and before.product then
            notify(T("%s: %s ready", device.name, Data.name(before.product)))
        elseif before.on and not reading.on and reading.active > 0 and reading.needsFuel then
            notify(T("%s: %s", device.name, reading.crop and T("Needs fertilizer") or T("Out of fuel")))
        end
    elseif device.generator and reading.battery and before.battery then
        if before.share > 0 and reading.share <= 0 then
            notify(T("%s: %s", device.name, T("Out of fuel")))
        elseif before.share >= LOW_FUEL and reading.share < LOW_FUEL then
            notify(T("%s: %s", device.name, T("Fuel %d%%", math.floor(reading.share * 100 + 0.5))))
        end
    end
end

function Base.reset()
    state.devices, state.scannedAt, state.startedAt = {}, -100, nil
end

function Base.step(T, notify)
    local now = os.clock()
    state.startedAt = state.startedAt or now
    if now - state.scannedAt > SCAN_SECONDS then
        state.scannedAt = now
        scan()
    end
    local rows, idle, unpowered = {}, 0, {}
    local quiet = now - state.startedAt < WARMUP_SECONDS
    local order = {}
    for key in pairs(state.devices) do order[#order + 1] = key end
    table.sort(order)
    local due = {}
    for step = 1, math.min(READS_PER_STEP, #order) do
        state.cursor = (state.cursor or 0) % #order + 1
        due[order[state.cursor]] = true
    end
    for key, device in pairs(state.devices) do
        if valid(device.component) then
            local reading = device.reading
            if due[key] or not reading then
                reading = device.kind == "cook" and readCook(device.component) or readPower(device, device.component)
                if reading and not quiet then alertsFor(device, device.reading, reading, T, notify) end
                device.reading = reading
            end
            if reading then
                local text, attention = describe(device, reading, T)
                if attention == "power" then
                    unpowered[#unpowered + 1] = device.name
                elseif text then
                    rows[#rows + 1] = { key = device.key, name = device.name, text = text, attention = attention, spot = device.spot }
                else
                    idle = idle + 1
                end
            else
                idle = idle + 1
            end
        end
    end
    table.sort(rows, function(a, b)
        if (a.attention ~= nil) ~= (b.attention ~= nil) then return a.attention ~= nil end
        if a.name ~= b.name then return a.name < b.name end
        return a.key < b.key
    end)
    return { rows = rows, idle = idle, unpowered = unpowered }
end

function Base.count()
    local count = 0
    for _ in pairs(state.devices) do count = count + 1 end
    return count
end

return Base
