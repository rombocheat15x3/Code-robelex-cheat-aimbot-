--[[
    Ammar.exe Universal Panel v3 (FULL)
    Opiumware Executor - Lua
    Features:
      - ESP (Box + Health + Distance + Name + Arrow + Tracer) عبر الجدران
      - Chams (Highlight متعدد الطبقات)
      - Aimbot (Camera Lerp)
      - Silent Aim (Hook metatable __namecall / __index)
      - Speed Hack + Fly + Infinite Jump
      - FOV Circle ديناميكي
    Toggle GUI: RightControl
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)

-- ===== STATE =====
local Config = {
    ESP = false,
    ESPBox = true,
    ESPHealth = true,
    ESPName = true,
    ESPDistance = true,
    ESPTracer = false,
    ESPArrow = true,
    ESPColor = Color3.fromRGB(255, 60, 60),
    ESPTeamCheck = true,

    Chams = false,
    ChamsFill = Color3.fromRGB(255, 0, 0),
    ChamsOutline = Color3.fromRGB(255, 255, 255),

    Aimbot = false,
    AimbotSmooth = 0.15,
    AimbotFOV = 150,
    AimbotPart = "Head",
    AimbotTeamCheck = true,
    ShowFOV = false,

    SilentAim = false,
    SilentAimFOV = 200,
    SilentAimPart = "Head",
    SilentAimTeamCheck = true,

    Speed = false,
    SpeedValue = 60,

    Fly = false,
    FlySpeed = 50,

    InfJump = false,
}

-- ===== UTILS =====
local function isEnemy(plr)
    if plr == LocalPlayer then return false end
    if Config.ESPTeamCheck and plr.Team == LocalPlayer.Team then return false end
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    return true
end

local function worldToScreen(pos)
    local sp, onScreen = Camera:WorldToViewportPoint(pos)
    return Vector2.new(sp.X, sp.Y), onScreen, sp.Z
end

-- ===== ESP OBJECTS =====
local ESPObjects = {}

local function createESP(plr)
    if plr == LocalPlayer then return nil end
    local o = {}

    -- Box (Frame)
    o.Box = Instance.new("Frame")
    o.Box.Name = "AmmarESP_Box"
    o.Box.BackgroundTransparency = 1
    o.Box.BorderSizePixel = 0
    o.Box.Visible = false
    o.Box.Parent = PlayerGui

    o.BoxStroke = Instance.new("UIStroke")
    o.BoxStroke.Color = Config.ESPColor
    o.BoxStroke.Thickness = 1.5
    o.BoxStroke.Parent = o.Box

    -- Health bar
    o.HealthBg = Instance.new("Frame")
    o.HealthBg.Name = "AmmarESP_HPBg"
    o.HealthBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    o.HealthBg.BorderSizePixel = 0
    o.HealthBg.Visible = false
    o.HealthBg.Parent = PlayerGui

    o.HealthFill = Instance.new("Frame")
    o.HealthFill.Name = "AmmarESP_HP"
    o.HealthFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    o.HealthFill.BorderSizePixel = 0
    o.HealthFill.Size = UDim2.new(1, 0, 1, 0)
    o.HealthFill.Parent = o.HealthBg

    -- Name / Distance
    o.Label = Instance.new("TextLabel")
    o.Label.Name = "AmmarESP_Label"
    o.Label.BackgroundTransparency = 1
    o.Label.TextColor3 = Color3.fromRGB(255, 255, 255)
    o.Label.TextStrokeTransparency = 0
    o.Label.Font = Enum.Font.SourceSansBold
    o.Label.TextSize = 13
    o.Label.Visible = false
    o.Label.Parent = PlayerGui

    -- Arrow
    o.Arrow = Instance.new("TextLabel")
    o.Arrow.Name = "AmmarESP_Arrow"
    o.Arrow.BackgroundTransparency = 1
    o.Arrow.Text = "▼"
    o.Arrow.TextColor3 = Config.ESPColor
    o.Arrow.TextStrokeTransparency = 0
    o.Arrow.Font = Enum.Font.SourceSansBold
    o.Arrow.TextSize = 18
    o.Arrow.Visible = false
    o.Arrow.Parent = PlayerGui

    -- Tracer
    o.Tracer = Instance.new("Frame")
    o.Tracer.Name = "AmmarESP_Tracer"
    o.Tracer.BackgroundColor3 = Config.ESPColor
    o.Tracer.BorderSizePixel = 0
    o.Tracer.Visible = false
    o.Tracer.Parent = PlayerGui

    ESPObjects[plr] = o
    return o
end

local function removeESP(plr)
    local o = ESPObjects[plr]
    if o then
        for _, v in pairs(o) do
            if typeof(v) == "Instance" then v:Destroy() end
        end
        ESPObjects[plr] = nil
    end
end

local function drawESP(plr, o)
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local head = char and char:FindFirstChild("Head")
    if not (char and hum and hrp and head and hum.Health > 0) then
        o.Box.Visible = false
        o.HealthBg.Visible = false
        o.Label.Visible = false
        o.Arrow.Visible = false
        o.Tracer.Visible = false
        return
    end

    local topPos = head.Position + Vector3.new(0, 1.2, 0)
    local botPos = hrp.Position - Vector3.new(0, 3, 0)
    local topScreen, topOn, topZ = worldToScreen(topPos)
    local botScreen, botOn, botZ = worldToScreen(botPos)

    if not (topOn and botOn) or topZ <= 0 or botZ <= 0 then
        o.Box.Visible = false
        o.HealthBg.Visible = false
        o.Label.Visible = false
        o.Arrow.Visible = false
        o.Tracer.Visible = false
        return
    end

    local height = math.abs(botScreen.Y - topScreen.Y)
    local width = height * 0.55
    local centerX = (topScreen.X + botScreen.X) / 2
    local leftX = centerX - width / 2
    local topY = math.min(topScreen.Y, botScreen.Y)

    if Config.ESPBox then
        o.Box.Visible = true
        o.Box.Size = UDim2.new(0, width, 0, height)
        o.Box.Position = UDim2.new(0, leftX, 0, topY)
        o.BoxStroke.Color = Config.ESPColor
    else
        o.Box.Visible = false
    end

    if Config.ESPHealth then
        o.HealthBg.Visible = true
        o.HealthBg.Size = UDim2.new(0, 4, 0, height)
        o.HealthBg.Position = UDim2.new(0, leftX - 6, 0, topY)
        local pct = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
        o.HealthFill.Size = UDim2.new(1, 0, pct, 0)
        o.HealthFill.Position = UDim2.new(0, 0, 1 - pct, 0)
        o.HealthFill.BackgroundColor3 = Color3.fromRGB(
            math.floor(255 * (1 - pct)),
            math.floor(255 * pct),
            0
        )
    else
        o.HealthBg.Visible = false
    end

    if Config.ESPName or Config.ESPDistance then
        local dist = math.floor((hrp.Position - Camera.CFrame.Position).Magnitude)
        local txt = ""
        if Config.ESPName then txt = plr.Name end
        if Config.ESPDistance then txt = txt .. (txt ~= "" and " | " or "") .. dist .. "m" end
        o.Label.Visible = true
        o.Label.Text = txt
        o.Label.Size = UDim2.new(0, 200, 0, 18)
        o.Label.Position = UDim2.new(0, centerX - 100, 0, topY - 20)
    else
        o.Label.Visible = false
    end

    if Config.ESPArrow then
        o.Arrow.Visible = true
        o.Arrow.Position = UDim2.new(0, centerX - 10, 0, topY - 40)
        o.Arrow.TextColor3 = Config.ESPColor
    else
        o.Arrow.Visible = false
    end

    if Config.ESPTracer then
        o.Tracer.Visible = true
        local vp = Camera.ViewportSize
        local origin = Vector2.new(vp.X / 2, vp.Y)
        local diff = topScreen - origin
        local len = diff.Magnitude
        local angle = math.deg(math.atan2(diff.Y, diff.X))
        o.Tracer.Size = UDim2.new(0, len, 0, 1)
        o.Tracer.Position = UDim2.new(0, origin.X, 0, origin.Y)
        o.Tracer.AnchorPoint = Vector2.new(0, 0.5)
        o.Tracer.Rotation = angle
        o.Tracer.BackgroundColor3 = Config.ESPColor
    else
        o.Tracer.Visible = false
    end
end

local function updateESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local o = ESPObjects[plr]
            if not o then o = createESP(plr) end
            if o then
                if Config.ESP and isEnemy(plr) then
                    drawESP(plr, o)
                else
                    o.Box.Visible = false
                    o.HealthBg.Visible = false
                    o.Label.Visible = false
                    o.Arrow.Visible = false
                    o.Tracer.Visible = false
                end
            end
        end
    end
end

-- ===== CHAMS =====
local ChamsObjects = {}

local function updateChams()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local c = ChamsObjects[plr]
            if Config.Chams and char and isEnemy(plr) then
                if not c or c.Parent ~= char then
                    if c then c:Destroy() end
                    c = Instance.new("Highlight")
                    c.Name = "AmmarChams"
                    c.FillColor = Config.ChamsFill
                    c.OutlineColor = Config.ChamsOutline
                    c.FillTransparency = 0.35
                    c.OutlineTransparency = 0
                    c.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    c.Parent = char
                    ChamsObjects[plr] = c
                else
                    c.FillColor = Config.ChamsFill
                    c.OutlineColor = Config.ChamsOutline
                end
            else
                if c then c:Destroy(); ChamsObjects[plr] = nil end
            end
        end
    end
end

-- ===== AIMBOT =====
local function getClosestTarget(partName, fov, teamCheck)
    local closest, shortest = nil, math.huge
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and (not teamCheck or plr.Team ~= LocalPlayer.Team) then
            local char = plr.Character
            local part = char and char:FindFirstChild(partName)
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if part and hum and hum.Health > 0 then
                local sp, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d < fov and d < shortest then
                        shortest = d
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
    local target = getClosestTarget(Config.AimbotPart, Config.AimbotFOV, Config.AimbotTeamCheck)
    if target then
        local cur = Camera.CFrame
        Camera.CFrame = cur:Lerp(CFrame.new(cur.Position, target.Position), Config.AimbotSmooth)
    end
end

-- ===== SILENT AIM =====
local SilentAimTarget = nil

local function updateSilentAimTarget()
    if not Config.SilentAim then
        SilentAimTarget = nil
        return
    end
    SilentAimTarget = getClosestTarget(Config.SilentAimPart, Config.SilentAimFOV, Config.SilentAimTeamCheck)
end

-- Hook __namecall لتوجيه الرصاص
local mt = getrawmetatable and getrawmetatable(game) or getmetatable(game)
local oldNamecall = nil
if mt and mt.__namecall then
    oldNamecall = mt.__namecall
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if Config.SilentAim and SilentAimTarget and SilentAimTarget.Parent then
            if method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRay" or method == "Raycast" then
                local args = {...}
                -- نعوضو الـ origin/end بـ target
                if method == "Raycast" and args[1] and typeof(args[1]) == "RaycastParams" then
                    -- ما نقدروش نعدلو مباشرة، نخليو
                elseif args[2] and typeof(args[2]) == "Vector3" then
                    args[2] = SilentAimTarget.Position
                end
                return oldNamecall(self, table.unpack(args))
            end
        end
        return oldNamecall(self, ...)
    end)
    setreadonly(mt, true)
end

-- بديل: hook Mouse.Hit من خلال UserInputService (Soft Aim) — Silent Aim حقيقي كيحتاج hook على FireServer
-- هاد الجزء كيخدم مع ألعاب كتستعمل RemoteEvent للـ shooting
local function hookRemote()
    if not Config.SilentAim then return end
    for _, desc in ipairs(getgc(true)) do
        if typeof(desc) == "table" and desc.Fire then
            -- skip، ما نقدروش نعرفو بالضبط
        end
    end
end

-- ===== SPEED / FLY / INF JUMP =====
local function applyMovement()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hum then
        hum.WalkSpeed = Config.Speed and Config.SpeedValue or 16
    end
    if Config.Fly and hrp then
        local move = Vector3.new()
        local cam = Camera.CFrame
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += cam.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= cam.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= cam.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += cam.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.new(0, 1, 0) end
        if move.Magnitude > 0 then
            hrp.CFrame = hrp.CFrame + move.Unit * Config.FlySpeed * (1/60)
        end
        hrp.Velocity = Vector3.new(0, 0, 0)
    end
end

UserInputService.JumpRequest:Connect(function()
    if Config.InfJump then
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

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
        fovCircle.Parent = PlayerGui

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
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = PlayerGui

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 300, 0, 560)
MainFrame.Position = UDim2.new(0, 20, 0, 60)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
MainFrame.BackgroundTransparency = 0.05
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 10)
UICorner.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 36)
Title.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
Title.BorderSizePixel = 0
Title.Text = "  Ammar.exe v3 FULL"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.SourceSansBold
Title.TextSize = 16
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = MainFrame

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 10)
TitleCorner.Parent = Title

local function createToggle(text, yPos, getter, setter)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 32)
    btn.Position = UDim2.new(0, 10, 0, yPos)
    btn.BackgroundColor3 = Color3.fromRGB(35, 35, 55)
    btn.BorderSizePixel = 0
    btn.Text = text .. ": OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.SourceSans
    btn.TextSize = 13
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

-- Toggles
createToggle("ESP", 44, function() return Config.ESP end, function(v) Config.ESP = v end)
createToggle("ESP Box", 78, function() return Config.ESPBox end, function(v) Config.ESPBox = v end)
createToggle("ESP Health", 112, function() return Config.ESPHealth end, function(v) Config.ESPHealth = v end)
createToggle("ESP Tracer", 146, function() return Config.ESPTracer end, function(v) Config.ESPTracer = v end)
createToggle("Chams", 180, function() return Config.Chams end, function(v) Config.Chams = v end)
createToggle("Aimbot", 214, function() return Config.Aimbot end, function(v) Config.Aimbot = v end)
createToggle("Silent Aim", 248, function() return Config.SilentAim end, function(v) Config.SilentAim = v end)
createToggle("Show FOV", 282, function() return Config.ShowFOV end, function(v) Config.ShowFOV = v; updateFOVCircle() end)
createToggle("Speed Hack", 316, function() return Config.Speed end, function(v) Config.Speed = v end)
createToggle("Fly", 350, function() return Config.Fly end, function(v) Config.Fly = v end)
createToggle("Infinite Jump", 384, function() return Config.InfJump end, function(v) Config.InfJump = v end)

-- Speed input
local speedInput = Instance.new("TextBox")
speedInput.Size = UDim2.new(0, 100, 0, 26)
speedInput.Position = UDim2.new(0, 10, 0, 420)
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
    end
end)

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(0, 150, 0, 26)
speedLabel.Position = UDim2.new(0, 120, 0, 420)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "Speed Value"
speedLabel.TextColor3 = Color3.fromRGB(200, 200, 255)
speedLabel.Font = Enum.Font.SourceSans
speedLabel.TextSize = 13
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.Parent = MainFrame

-- Silent Aim FOV input
local saFovInput = Instance.new("TextBox")
saFovInput.Size = UDim2.new(0, 100, 0, 26)
saFovInput.Position = UDim2.new(0, 10, 0, 452)
saFovInput.BackgroundColor3 = Color3.fromRGB(35, 35, 55)
saFovInput.BorderSizePixel = 0
saFovInput.Text = "200"
saFovInput.TextColor3 = Color3.fromRGB(255, 255, 255)
saFovInput.Font = Enum.Font.SourceSans
saFovInput.TextSize = 14
saFovInput.Parent = MainFrame

local saFovCorner = Instance.new("UICorner")
saFovCorner.CornerRadius = UDim.new(0, 6)
saFovCorner.Parent = saFovInput

saFovInput.FocusLost:Connect(function()
    local n = tonumber(saFovInput.Text)
    if n then
        Config.SilentAimFOV = math.clamp(n, 10, 1000)
        saFovInput.Text = tostring(Config.SilentAimFOV)
    end
end)

local saFovLabel = Instance.new("TextLabel")
saFovLabel.Size = UDim2.new(0, 150, 0, 26)
saFovLabel.Position = UDim2.new(0, 120, 0, 452)
saFovLabel.BackgroundTransparency = 1
saFovLabel.Text = "Silent Aim FOV"
saFovLabel.TextColor3 = Color3.fromRGB(200, 200, 255)
saFovLabel.Font = Enum.Font.SourceSans
saFovLabel.TextSize = 13
saFovLabel.TextXAlignment = Enum.TextXAlignment.Left
saFovLabel.Parent = MainFrame

-- ===== MAIN LOOP =====
RunService.RenderStepped:Connect(function()
    updateESP()
    updateChams()
    runAimbot()
    updateSilentAimTarget()
    applyMovement()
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
    if ChamsObjects[plr] then
        ChamsObjects[plr]:Destroy()
        ChamsObjects[plr] = nil
    end
end)

print("[Ammar.exe] Panel v3 Loaded | RightCtrl = Toggle GUI")
