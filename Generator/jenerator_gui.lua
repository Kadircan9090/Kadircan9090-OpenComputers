local component = require("component")
local term = require("term")
local event = require("event")
local gpu = component.gpu
local rs = component.redstone

-- Ayarlar
local controlSide = "back" -- Redstone çıkışı yapılacak yön
local width, height = gpu.getResolution()
local genOn = false

-- Renkler
local bgColor = 0x1E1E1E
local textColor = 0xFFFFFF
local onColor = 0x00FF00
local offColor = 0xFF0000

-- Yardımcı fonksiyonlar
function drawBackground()
  gpu.setBackground(bgColor)
  gpu.setForeground(textColor)
  term.clear()
end

function drawButton()
  local buttonLabel = genOn and "KAPAT" or "AÇ"
  local buttonColor = genOn and offColor or onColor

  gpu.setBackground(buttonColor)
  gpu.setForeground(0x000000)

  local buttonWidth = 10
  local buttonHeight = 3
  local bx = math.floor((width - buttonWidth) / 2)
  local by = math.floor(height / 2)

  -- Düğme çiz
  for y = 0, buttonHeight - 1 do
    gpu.set(bx, by + y, string.rep(" ", buttonWidth))
  end

  -- Ortaya yaz
  local labelX = bx + math.floor((buttonWidth - #buttonLabel) / 2)
  local labelY = by + 1
  gpu.set(labelX, labelY, buttonLabel)
end

function drawStatus()
  gpu.setBackground(bgColor)
  gpu.setForeground(textColor)
  local statusText = "Jeneratör Durumu: " .. (genOn and "AÇIK" or "KAPALI")
  gpu.set(2, 2, statusText)
end

function updateScreen()
  drawBackground()
  drawStatus()
  drawButton()
end

function toggleGenerator()
  genOn = not genOn
  rs.setOutput(controlSide, genOn and 15 or 0)
  updateScreen()
end

-- Başlat
rs.setOutput(controlSide, 0) -- Başlangıçta jeneratörü kapalı başlat
updateScreen()

print("Jeneratör kontrol paneli çalışıyor. Dokunmatik ekranı kullanabilirsiniz.")

-- Olay döngüsü
while true do
  local _, _, x, y = event.pull("touch") -- dokunmatik ekran bekleniyor

  local buttonX = math.floor((width - 10) / 2)
  local buttonY = math.floor(height / 2)

  if x >= buttonX and x <= buttonX + 9 and y >= buttonY and y <= buttonY + 2 then
    toggleGenerator()
  end
end
