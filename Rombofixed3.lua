--[[
    Ammar.exe Universal Panel v2 (FULL)
    Opiumware Executor - Lua
    Features:
      - ESP ورا الجدران (Highlight + Billboard + Distance + Name)
      - Chams (Highlight متعدد الطبقات)
      - Aimbot (Camera Lerp)
      - Silent Aim (Hook __namecall)
      - Rapid Fire + No Reload
      - Speed Hack + Fly + Infinite Jump + Noclip
      - Anti AFK + FOV Circle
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
    ESPTeamCheck = true,

    Chams = false,
    ChamsFill = Color3.fromRGB(255, 0, 0),
    ChamsOutline = Color3.fromRGB(255, 255, 255),

    SilentAim = false,
    SilentAimFOV = 200,
    SilentAimPart = "Head",

    RapidFire = false,
    NoReload = false,

    Speed = false,
    SpeedValue = 60,
    Fly = false,
    FlySpeed = 50,
    InfJump = false,
    Noclip = false,

    AntiAFK = false,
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

local function getGuiParent()
    local ok, core = pcall(function() return game:GetService("CoreGui") end)
    if ok and core then return core end
    return LocalPlayer:WaitForChild("PlayerGui")
end
local GuiParent = getGuiParent()

-- ===== ESP (ورا الجدران) =====
local ESPObjects = {}

local function createESP(plr)
    if plr == LocalPlayer then return nil end
    local o = {}

    -- Highlight = كيبان ورا الجدران
    o.Highlight = Instance.new("Highlight")
    o.Highlight.Name = "AmmarESP"
    o.Highlight.FillColor = Config.ESPColor
    o.Highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    o.Highlight.FillTransparency = 0.5
    o.Highlight.OutlineTransparency = 0
    o.Highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    o.Highlight.Enabled = false
    o.Highlight.Parent = GuiParent

    -- Billboard = الاسم + المسافة فوق اللاعب
    o.Billboard = Instance.new("BillboardGui")
    o.Billboard.Name = "AmmarESP_Label"
    o.Billboard.Size = UDim2.new(0, 140, 0, 30)
    o.Billboard.StudsOffset = Vector3.new(0, 3, 0)
    o.Billboard.AlwaysOnTop = true
    o.Billboard.Enabled = false
    o.Billboard.Parent = GuiParent

    o.Label = Instance.new("TextLabel")
    o.Label.Size = UDim2.new(1, 0, 1, 0)
    o.Label.BackgroundTransparency = 1
    o.Label.TextColor3 = Color3.fromRGB(255, 255, 255)
    o.Label.TextStrokeTransparency = 0
    o.Label.Font = Enum.Font.SourceSansBold
    o.Label.TextSize = 14
    o.Label.Parent = o.Billboard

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
                if Config.ESP and char and hrp and hum and hum.Health > 0 and isEnemy(plr) then
                    -- Highlight كيتعلق بالـ Character مباشرة (كيخدم حتى ورا الجدران)
                    if o.Highlight.Parent ~= char then
                        o.Highlight.Parent = char
                    end
                    o.Highlight.Enabled = true

                    -- Billboard كيتعلق بالـ Head باش يبان فوق الرأس
                    local head = char:FindFirstChild("Head") or hrp
                    if o.Billboard.Parent ~= head then
                        o.Billboard.Parent = head
                    end
                    o.Billboard.Enabled = true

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
                    c.FillTransparency = 0.3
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
    local target = getClosestTarget(Config.AimbotPart, Config.AimbotFOV, true)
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
    SilentAimTarget = getClosestTarget(Config.SilentAimPart, Config.SilentAimFOV, true)
end

pcall(function()
    local mt = getrawmetatable(game)
    local oldNamecall = mt.__namecall
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if Config.SilentAim and SilentAimTarget and SilentAimTarget.Parent then
            if method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRay" then
                local args = {...}
                if args[2] and typeof(args[2]) == "Vector3" then
                    args[2] = SilentAimTarget.Position
                end
                return oldNamecall(self, table.unpack(args))
            end
        end
        return oldNamecall(self, ...)
    end)
    setreadonly(mt, true)
end)

-- ===== WEAPON HACKS =====
local function updateWeaponHacks()
    local char = LocalPlayer.Character
    if not char then return end
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") then
            if Config.NoReload then
                for _, v in ipairs(tool:GetDescendants()) do
                    if v:IsA("Value") and v.Name:lower():find("ammo") then
                        pcall(function() v.Value = 9999 end)
                    end
                end
            end
            if Config.RapidFire then
                for _, v in ipairs(tool:GetDescendants()) do
                    if v:IsA("NumberValue") and (v.Name:lower():find("fire") or v.Name:lower():find("rate") or v.Name:lower():find("cooldown")) then
                        pcall(function() v.Value = 0.01 end)
                    end
                end
            end
        end
    end
end

-- ===== SPEED / FLY / NOCLIP =====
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
    if Config.Noclip and char then
        for _, v in ipairs(char:GetDescendants()) do
            if v:IsA("BasePart") and v.CanCollide then
                v.CanCollide = false
            end
        end
    end
end

UserInputService.JumpRequest:Connect(function()
    if Config.InfJump then
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

-- ===== ANTI AFK =====
task.spawn(function()
    while task.wait(60) do
        if Config.AntiAFK then
            pcall(function()
                local vim = game:GetService("VirtualUser")
                vim:CaptureController()
                vim:ClickButton2(Vector2.new(0, 0))
            end)
        end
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
        fovCircle.Parent = GuiParent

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
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = GuiParent

local MainFrame = Instance.new("Frame")
MainFrame.Name = "Main"
MainFrame.Size = UDim2.new(0, 300, 0, 520)
MainFrame.Position = UDim2.new(0, 20, 0, 60)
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

-- Toggles
createToggle("Aimbot", 45, function() return Config.Aimbot end, function(v) Config.Aimbot = v end)
createToggle("ESP", 85, function() return Config.ESP end, function(v) Config.ESP = v end)
createToggle("Chams", 125, function() return Config.Chams end, function(v) Config.Chams = v end)
createToggle("Silent Aim", 165, function() return Config.SilentAim end, function(v) Config.SilentAim = v end)
createToggle("Rapid Fire", 205, function() return Config.RapidFire end, function(v) Config.RapidFire = v end)
createToggle("No Reload", 245, function() return Config.NoReload end, function(v) Config.NoReload = v end)
createToggle("Speed Hack", 285, function() return Config.Speed end, function(v) Config.Speed = v end)
createToggle("Fly", 325, function() return Config.Fly end, function(v) Config.Fly = v end)
createToggle("Infinite Jump", 365, function() return Config.InfJump end, function(v) Config.InfJump = v end)
createToggle("Noclip", 405, function() return Config.Noclip end, function(v) Config.Noclip = v end)
createToggle("Anti AFK", 445, function() return Config.AntiAFK end, function(v) Config.AntiAFK = v end)
createToggle("Show FOV Circle", 485, function() return Config.ShowFOV end, function(v) Config.ShowFOV = v; updateFOVCircle() end)

-- Speed input
local speedInput = Instance.new("TextBox")
speedInput.Size = UDim2.new(0, 80, 0, 28)
speedInput.Position = UDim2.new(1, -95, 0, 520)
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

-- ===== MAIN LOOP =====
RunService.RenderStepped:Connect(function()
    updateESP()
    updateChams()
    runAimbot()
    updateSilentAimTarget()
    applyMovement()
    updateWeaponHacks()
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

print("[Ammar.exe] Panel v2 Loaded | RightCtrl = Toggle GUI")
