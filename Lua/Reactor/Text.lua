
-- ZARCS v1.0
-- HBM Nuclear Tech + OpenComputers
-- ZIRNOX Advanced Reactor Control System

local component = require("component")
local event = require("event")
local term = require("term")

local gpu = component.gpu
local reactor = nil

-- =========================
-- CONFIGURATION
-- =========================

local TEMP_ALARM = 700
local PRESSURE_ALARM = 25
local WATER_ALARM = 4000

local CO2_LOW = 10000
local CO2_HIGH = 15000

local REFRESH = 0.5

-- SCRAM latch
local scram = false
local scramReason = "NONE"

-- =========================
-- FIND REACTOR
-- =========================

for address in component.list("zirnox_reactor") do
    reactor = component.proxy(address)
    break
end

if not reactor then
    print("ERROR: ZIRNOX NOT FOUND")
    return
end

if not gpu then
    print("ERROR: GPU NOT FOUND")
    return
end

-- =========================
-- COLORS
-- =========================

local BLACK = 0x000000
local WHITE = 0xFFFFFF
local GREEN = 0x00FF00
local YELLOW = 0xFFFF00
local RED = 0xFF0000
local CYAN = 0x00FFFF
local GRAY = 0x777777

local function write(x, y, str, color)
    gpu.setForeground(color or WHITE)
    gpu.set(x, y, tostring(str))
end

local function bar(x, y, width, percent, color)
    percent = math.max(0, math.min(100, percent))

    local filled = math.floor(width * percent / 100)

    gpu.setBackground(GRAY)
    gpu.fill(x, y, width, 1, " ")

    gpu.setBackground(color)
    if filled > 0 then
        gpu.fill(x, y, filled, 1, " ")
    end

    gpu.setBackground(BLACK)
end

local function safeRead(method)
    local ok, value = pcall(reactor[method])

    if ok and type(value) == "number" then
        return value
    end

    return nil
end

-- =========================
-- DISPLAY
-- =========================

local function draw(data)
    gpu.setBackground(BLACK)
    gpu.setForeground(WHITE)
    gpu.fill(1, 1, 50, 22, " ")

    write(2, 1, "ZIRNOX ADVANCED CONTROL SYSTEM", CYAN)
    write(2, 2, "================================", CYAN)

    if scram then
        write(2, 4, "!!! AUTOMATIC SCRAM !!!", RED)
        write(2, 5, scramReason, RED)
    else
        write(2, 4, "REACTOR STATUS: " ..
            (data.active and "ACTIVE" or "INACTIVE"),
            data.active and GREEN or YELLOW)
    end

    write(2, 7, "TEMPERATURE", WHITE)
    write(20, 7, string.format("%.1f C", data.temp), 
        data.temp >= TEMP_ALARM and RED or GREEN)

    bar(2, 8, 30, data.temp / 800 * 100,
        data.temp >= TEMP_ALARM and RED or GREEN)

    write(2, 10, "PRESSURE", WHITE)
    write(20, 10, string.format("%.2f BAR", data.pressure),
        data.pressure >= PRESSURE_ALARM and RED or GREEN)

    bar(2, 11, 30, data.pressure / 30 * 100,
        data.pressure >= PRESSURE_ALARM and RED or GREEN)

    write(2, 13, "WATER", CYAN)
    write(20, 13, data.water .. " mB", 
        data.water <= WATER_ALARM and RED or GREEN)

    bar(2, 14, 30, data.water / 32000 * 100,
        data.water <= WATER_ALARM and RED or GREEN)

    write(2, 16, "CARBON DIOXIDE", CYAN)
    write(20, 16, data.co2 .. " mB",
        (data.co2 < CO2_LOW or data.co2 > CO2_HIGH)
        and YELLOW or GREEN)

    bar(2, 17, 30, data.co2 / 16000 * 100,
        (data.co2 < CO2_LOW or data.co2 > CO2_HIGH)
        and YELLOW or GREEN)

    write(2, 19, "STEAM: " .. data.steam .. " mB", WHITE)

    write(2, 21, "ZARCS v1.0 | Q: EXIT", CYAN)

    if scram then
        write(2, 22, "MANUAL INSPECTION REQUIRED", RED)
    else
        write(2, 22, "AUTOMATIC MONITORING ENABLED", GREEN)
    end
end

-- =========================
-- AUTOMATIC SCRAM
-- =========================

local function doScram(reason)
    if scram then
        return
    end

    scram = true
    scramReason = reason

    -- Retract reactor control rods
    local ok, err = pcall(reactor.setActive, false)

    if not ok then
        scramReason = reason .. " / SHUTDOWN ERROR"
    end
end

-- =========================
-- MAIN LOOP
-- =========================

while true do

    local rawTemp = safeRead("getTemp")
    local rawPressure = safeRead("getPressure")
    local water = safeRead("getWater")
    local co2 = safeRead("getCarbonDioxide")
    local steam = safeRead("getSteam")

    local activeOK, active = pcall(reactor.isActive)

    -- Convert abstract values to game units.
    -- Verify calibration against your in-game gauges.
    local temp = rawTemp and (rawTemp * 0.0078 + 20)
    local pressure = rawPressure and (rawPressure * 0.003)

    local data = {
        temp = temp or 0,
        pressure = pressure or 0,
        water = water or 0,
        co2 = co2 or 0,
        steam = steam or 0,
        active = activeOK and active == true
    }

    -- SENSOR FAILSAFE
    if not rawTemp or not rawPressure or
       not water or not co2 or not steam or not activeOK then

        doScram("SENSOR FAILURE")

    -- TEMPERATURE
    elseif temp >= TEMP_ALARM then

        doScram("HIGH TEMPERATURE")

    -- PRESSURE
    elseif pressure >= PRESSURE_ALARM then

        doScram("HIGH PRESSURE")

    -- WATER
    elseif water <= WATER_ALARM then

        doScram("LOW WATER LEVEL")

    end

    draw(data)

    -- CO2 warnings (no automatic SCRAM)
    if not scram and (co2 < CO2_LOW or co2 > CO2_HIGH) then
        write(35, 16, "CO2 WARNING", YELLOW)
    end

    local _, _, char = event.pull(REFRESH, "key_down")

    if char == string.byte("q") then
        break
    end
end

gpu.setBackground(BLACK)
gpu.setForeground(WHITE)
gpu.fill(1, 1, 50, 22, " ")
term.clear()
print("ZARCS CLOSED")
print("SCRAM state remains unchanged.")
