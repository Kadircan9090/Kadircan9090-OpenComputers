local component = require("component")
local term = require("term")
local event = require("event")
local sides = require("sides")

local cap = component.capacitor_bank
local redstone = component.redstone
local gpu = component.gpu

gpu.setResolution(50, 16)
term.clear()

local startThreshold = 0.25
local stopThreshold  = 0.90
local side = sides.back

local mode = "auto"   -- "auto" veya "manual"
local running = false

local function draw(percent, running)
  term.clear()

  gpu.setForeground(0x00FF00)
  term.setCursor(15, 1)
  term.write("ENDER IO GENERATOR CONTROL")

  gpu.setForeground(0xFFFFFF)
  term.setCursor(5, 3)
  term.write(string.format("Energy: %d%%", math.floor(percent * 100)))

  local barWidth = 40
  local filled = math.floor(barWidth * percent)
  gpu.setForeground(0x00AAFF)
  term.setCursor(5, 5)
  term.write("[" .. string.rep("=", filled) .. string.rep(" ", barWidth - filled) .. "]")

  term.setCursor(5, 7)
  if running then
    gpu.setForeground(0xFFAA00)
    term.write("Generators: RUNNING")
  else
    gpu.setForeground(0xAAAAAA)
    term.write("Generators: STOPPED")
  end

  gpu.setForeground(0xFFFFFF)
  term.setCursor(5, 9)
  term.write("Mode: " .. mode:upper() .. "   (Press A=Auto, M=Manual)")

  if mode == "manual" then
    term.setCursor(5, 11)
    term.write("Manual Control: O=ON, C=OFF")
  end
end

while true do
  local stored = cap.getEnergyStored()
  local max = cap.getMaxEnergyStored()
  local percent = stored / max

  if mode == "auto" then
    if percent < startThreshold then
      redstone.setOutput(side, 15)
      running = true
    elseif percent > stopThreshold then
      redstone.setOutput(side, 0)
      running = false
    else
      running = (redstone.getOutput(side) > 0)
    end
  end

  draw(percent, running)

  -- Kullanıcı girişini bekle
  local _, _, _, key = event.pull(0.5, "key_down")
  if key then
    if key == 0x1E then -- A tuşu
      mode = "auto"
    elseif key == 0x32 then -- M tuşu
      mode = "manual"
    elseif mode == "manual" then
      if key == 0x18 then -- O tuşu
        redstone.setOutput(side, 15)
        running = true
      elseif key == 0x2E then -- C tuşu
        redstone.setOutput(side, 0)
        running = false
      end
    end
  end
end
