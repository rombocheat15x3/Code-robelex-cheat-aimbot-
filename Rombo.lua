--[[
    Ammar.exe Universal Panel
    Opiumware Executor - Lua
    Features: Aimbot + ESP + Speed Hack
    Toggle Key: RightControl
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- ===== STATE =====
local Config = {
    Aimbot = false,
    AimbotSmooth = 0.15,
    AimbotFOV = 150,
    AimbotPart = "Head",
    ShowFOV = false,
    ESP = false,
    ESPColor = Color3.fromRGB(255, 60, 60),
    Speed = false,
    SpeedValue = 60,
}

-- ===== ESP OBJECTS =====
local ESPObjects = {}

local function createESP(plr)
    if plr == LocalPlayer then return nil end
    local o = {}
    o.Highlight = Instance.new("Highlight")
    o.Highlight.Name = "AmmarESP"
    o.Highlight.FillColor = Config.ESPColor
    o.Highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    o.Highlight.FillTransparency = 0.5
    o.Highlight.OutlineTransparency = 0
    o.Highlight.Enabled = false

    o.Billboard = Instance.new("BillboardGui")
    o.Billboard.Name = "AmmarESP_Label"
    o.Billboard.Size = UDim2.new(0, 120, 0, 30)
    o.Billboard.StudsOffset = Vector3.new(0, 3, 0)
    o.Billboard.AlwaysOnTop = true
    o.Billboard.Enabled = false

    o.Label = Instance.new("TextLabel")
    o.Label.Size = UDim2.new(1, 0, 1, 0)
    o.Label.BackgroundTransparency = 1
    o.Label.TextColor3 = Color3.fromRGB(255, 255, 255)
    o.Label.TextStrokeTransparency = 0
    o.Label.Font = Enum.Font.SourceSansBold
    o.Label.TextSize = 14
    o.Label.Parent = o.Billboard

    o.Highlight.Parent = plr.Character or workspace
    o.Billboard.Parent = plr.Character or workspace
    ESPObjects[plr] = o
    return o
end

local function removeESP(plr)
    local o = ESPObjects[plr]
    if o then
        if o.Highlight then o.Highlight:Destroy() end
        if o.Billboard then o.Billboard:Destroy() end
        ESPObjects[plr] = nil
    end
end

local function updateESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local o = ESPObjects[plr]
            if not o then o = createESP(plr) end
            if o then
                local char = plr.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if char and hrp and hum and hum.Health > 0 then
                    o.Highlight.Parent = char
                    o.Highlight.Enabled = Config.ESP
                    o.Billboard.Parent = char
                    o.Billboard.Enabled = Config.ESP
                    local dist = (hrp.Position - Camera.CFrame.Position).Magnitude
                    o.Label.Text = string.format("%s [%d]", plr.Name, math.floor(dist))
                else
                    o.Highlight.Enabled = false
                    o.Billboard.Enabled = false
                end
            end
        end
    end
end

-- ===== AIMBOT =====
local function getClosestTarget()
    local closest = nil
    local shortest = math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local part = char and char:FindFirstChild(Config.AimbotPart)
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if part and hum and hum.Health > 0 then
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local dist = (Vector2.new(screenPos.X, screenPos.Y) - Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)).Magnitude
                    if dist < Config.AimbotFOV and dist < shortest then
                        shortest = dist
                        closest = part
                    end
                end
            end
        end
    end
    return closest
end

local function runAimbot()
    if not Config.Aimbot then return end
    local target = getClosestTarget()
    if target then
        local current = Camera.CFrame
        local desired = CFrame.new(current.Position, target.Position)
        Camera.CFrame = current:Lerp(desired, Config.AimbotSmooth)
    end
end

-- ===== SPEED =====
local function applySpeed()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = Config.Speed and Config.SpeedValue or 16
    end
end

-- ===== FOV CIRCLE =====
local fovCircle = nil
local function updateFOVCircle()
    if Config.ShowFOV and not fovCircle then
        fovCircle = Instance.new("Frame")
        fovCircle.Name = "AmmarFOV"
        fovCircle.Size = UDim2.new(0, Config.AimbotFOV * 2, 0, Config.AimbotFOV * 2)
        fovCircle.Position = UDim2.new(0.5, -Config.AimbotFOV, 0.5, -Config.AimbotFOV)
        fovCircle.BackgroundTransparency = 1
        fovCircle.BorderSizePixel = 0
        fovCircle.Parent = LocalPlayer:WaitForChild("PlayerGui")

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = fovCircle

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(255, 60, 60)
        stroke.Thickness = 2
        stroke.Parent = fovCircle
    elseif not Config.ShowFOV and fovCircle then
        fovCircle:Destroy()
        fovCircle = nil
    end
end

-- ===== GUI =====
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AmmarPanel"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local MainFrame = Instance.new("Frame")
MainFrame.Name = "Main"
MainFrame.Size = UDim2.new(0, 260, 0, 340)
MainFrame.Position = UDim2.new(0, 20, 0, 100)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
MainFrame.BackgroundTransparency = 0.1
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 10)
UICorner.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 35)
Title.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
Title.BackgroundTransparency = 0.2
Title.BorderSizePixel = 0
Title.Text = "  Ammar.exe Panel"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.SourceSansBold
Title.TextSize = 16
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = MainFrame

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 10)
TitleCorner.Parent = Title

-- زر التبديل (Toggle)
local function createToggle(text, yPos, getter, setter)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 34)
    btn.Position = UDim2.new(0, 10, 0, yPos)
    btn.BackgroundColor3 = Color3.fromRGB(35, 35, 55)
    btn.BorderSizePixel = 0
    btn.Text = text .. ": OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.SourceSans
    btn.TextSize = 14
    btn.Parent = MainFrame

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn

    btn.MouseButton1Click:Connect(function()
        setter(not getter())
        btn.Text = text .. ": " .. (getter() and "ON" or "OFF")
        btn.BackgroundColor3 = getter() and Color3.fromRGB(80, 50, 180) or Color3.fromRGB(35, 35, 55)
    end)
    return btn
end

-- ===== بناء اللوحة =====
local btnAimbot = createToggle("Aimbot", 45, function() return Config.Aimbot end, function(v) Config.Aimbot = v end)
local btnESP = createToggle("ESP", 85, function() return Config.ESP end, function(v) Config.ESP = v end)
local btnSpeed = createToggle("Speed Hack", 125, function() return Config.Speed end, function(v) Config.Speed = v end)
local btnFOV = createToggle("Show FOV Circle", 165, function() return Config.ShowFOV end, function(v) Config.ShowFOV = v; updateFOVCircle() end)

-- شريط تمرير سرعة الحركة
local speedSlider = Instance.new("TextLabel")
speedSlider.Size = UDim2.new(1, -20, 0, 28)
speedSlider.Position = UDim2.new(0, 10, 0, 205)
speedSlider.BackgroundColor3 = Color3.fromRGB(25, 25, 40)
speedSlider.BorderSizePixel = 0
speedSlider.Text = "Speed: 60"
speedSlider.TextColor3 = Color3.fromRGB(200, 200, 255)
speedSlider.Font = Enum.Font.SourceSans
speedSlider.TextSize = 13
speedSlider.Parent = MainFrame

local speedCorner = Instance.new("UICorner")
speedCorner.CornerRadius = UDim.new(0, 6)
speedCorner.Parent = speedSlider

local speedBar = Instance.new("Frame")
speedBar.Size = UDim2.new(0, 200, 0, 4)
speedBar.Position = UDim2.new(0, 15, 0, 235)
speedBar.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
speedBar.BorderSizePixel = 0
speedBar.Parent = MainFrame

local speedFill = Instance.new("Frame")
speedFill.Size = UDim2.new(0, 60, 1, 0)
speedFill.BackgroundColor3 = Color3.fromRGB(120, 80, 255)
speedFill.BorderSizePixel = 0
speedFill.Parent = speedBar

local function updateSpeedFill()
    speedFill.Size = UDim2.new(math.clamp(Config.SpeedValue / 200, 0, 1), 0, 1, 0)
    speedSlider.Text = "Speed: " .. Config.SpeedValue
end

local speedInput = Instance.new("TextBox")
speedInput.Size = UDim2.new(0, 80, 0, 28)
speedInput.Position = UDim2.new(1, -95, 0, 250)
speedInput.BackgroundColor3 = Color3.fromRGB(35, 35, 55)
speedInput.BorderSizePixel = 0
speedInput.Text = "60"
speedInput.TextColor3 = Color3.fromRGB(255, 255, 255)
speedInput.Font = Enum.Font.SourceSans
speedInput.TextSize = 14
speedInput.Parent = MainFrame

local inputCorner = Instance.new("UICorner")
inputCorner.CornerRadius = UDim.new(0, 6)
inputCorner.Parent = speedInput

speedInput.FocusLost:Connect(function()
    local n = tonumber(speedInput.Text)
    if n then
        Config.SpeedValue = math.clamp(n, 16, 300)
        speedInput.Text = tostring(Config.SpeedValue)
        updateSpeedFill()
    end
end)

-- ===== MAIN LOOP =====
RunService.RenderStepped:Connect(function()
    updateESP()
    runAimbot()
    applySpeed()
end)

-- ===== TOGGLE KEY =====
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
        MainFrame.Visible = not MainFrame.Visible
    end
end)

-- ===== CLEANUP =====
Players.PlayerRemoving:Connect(function(plr)
    removeESP(plr)
end)

print("[Ammar.exe] Panel Loaded | RightCtrl = Toggle GUI")
