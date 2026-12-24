--[[
    Soufian Cheat Panel v4
    Opiumware Executor - Lua
    Tabs: Main | Combat | Visuals | Movement | Misc
    Toggle GUI: RightControl
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- CoreGui أولاً باش ESP يبان فوق كلشي
local CoreGui = game:GetService("CoreGui")
local GuiParent = CoreGui or LocalPlayer:WaitForChild("PlayerGui")

-- ===== CONFIG =====
local Config = {
    -- Visuals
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

    -- Combat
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
    RapidFire = false,
    NoReload = false,

    -- Movement
    Speed = false,
    SpeedValue = 60,
    Fly = false,
    FlySpeed = 50,
    InfJump = false,
    Noclip = false,

    -- Misc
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

local function worldToScreen(pos)
    local sp, onScreen = Camera:WorldToViewportPoint(pos)
    return Vector2.new(sp.X, sp.Y), onScreen, sp.Z
end

-- ===== ESP (مصلح بالكامل) =====
local ESPObjects = {}

local function createESP(plr)
    local o = {}
    o.Box = Instance.new("Frame")
    o.Box.Name = "SF_Box"
    o.Box.BackgroundTransparency = 1
    o.Box.BorderSizePixel = 0
    o.Box.Visible = false
    o.Box.ZIndex = 10
    o.Box.Parent = GuiParent

    o.BoxStroke = Instance.new("UIStroke")
    o.BoxStroke.Color = Config.ESPColor
    o.BoxStroke.Thickness = 1.5
    o.BoxStroke.Parent = o.Box

    o.HealthBg = Instance.new("Frame")
    o.HealthBg.Name = "SF_HPBg"
    o.HealthBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    o.HealthBg.BorderSizePixel = 0
    o.HealthBg.Visible = false
    o.HealthBg.ZIndex = 10
    o.HealthBg.Parent = GuiParent

    o.HealthFill = Instance.new("Frame")
    o.HealthFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    o.HealthFill.BorderSizePixel = 0
    o.HealthFill.Size = UDim2.new(1, 0, 1, 0)
    o.HealthFill.Parent = o.HealthBg

    o.Label = Instance.new("TextLabel")
    o.Label.Name = "SF_Label"
    o.Label.BackgroundTransparency = 1
    o.Label.TextColor3 = Color3.fromRGB(255, 255, 255)
    o.Label.TextStrokeTransparency = 0
    o.Label.Font = Enum.Font.SourceSansBold
    o.Label.TextSize = 13
    o.Label.Visible = false
    o.Label.ZIndex = 11
    o.Label.Parent = GuiParent

    o.Arrow = Instance.new("TextLabel")
    o.Arrow.Name = "SF_Arrow"
    o.Arrow.BackgroundTransparency = 1
    o.Arrow.Text = "▼"
    o.Arrow.TextColor3 = Config.ESPColor
    o.Arrow.TextStrokeTransparency = 0
    o.Arrow.Font = Enum.Font.SourceSansBold
    o.Arrow.TextSize = 18
    o.Arrow.Visible = false
    o.Arrow.ZIndex = 11
    o.Arrow.Parent = GuiParent

    o.Tracer = Instance.new("Frame")
    o.Tracer.Name = "SF_Tracer"
    o.Tracer.BackgroundColor3 = Config.ESPColor
    o.Tracer.BorderSizePixel = 0
    o.Tracer.Visible = false
    o.Tracer.ZIndex = 9
    o.Tracer.Parent = GuiParent

    ESPObjects[plr] = o
    return o
end

local function hideESP(o)
    o.Box.Visible = false
    o.HealthBg.Visible = false
    o.Label.Visible = false
    o.Arrow.Visible = false
    o.Tracer.Visible = false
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
        hideESP(o)
        return
    end

    local topPos = head.Position + Vector3.new(0, 1.2, 0)
    local botPos = hrp.Position - Vector3.new(0, 3, 0)
    local topScreen, topOn, topZ = worldToScreen(topPos)
    local botScreen, botOn, botZ = worldToScreen(botPos)

    if not topOn or not botOn or topZ <= 0 or botZ <= 0 then
        hideESP(o)
        return
    end

    local height = math.abs(botScreen.Y - topScreen.Y)
    local width = math.max(height * 0.55, 20)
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
        o.Label.Size = UDim2.new(0, 220, 0, 18)
        o.Label.Position = UDim2.new(0, centerX - 110, 0, topY - 20)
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
                    hideESP(o)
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
                    c.Name = "SF_Chams"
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

-- Hook آمن على __namecall
if getrawmetatable and getrawmetatable(game) then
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
end

-- ===== NO RELOAD + RAPID FIRE =====
-- نراقبو الـ Tool اللي فاليد ونبدلو الخصائص
local function updateWeaponHacks()
    local char = LocalPlayer.Character
    if not char then return end
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") then
            local gun = tool:FindFirstChildWhichIsA("Configuration", true)
                or tool:FindFirstChildWhichIsA("ModuleScript", true)
                or tool
            -- No Reload: نعبيو الـ Ammo
            if Config.NoReload then
                local stats = tool:FindFirstChild("Stats") or tool:FindFirstChild("Ammo") or tool:FindFirstChild("Config")
                if stats then
                    for _, v in ipairs(stats:GetDescendants()) do
                        if v:IsA("Value") and v.Name:lower():find("ammo") then
                            pcall(function() v.Value = 9999 end)
                        end
                    end
                end
            end
            -- Rapid Fire: نقللو الـ FireRate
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

-- ===== MOVEMENT =====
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
        fovCircle.Name = "SF_FOV"
        fovCircle.Size = UDim2.new(0, Config.AimbotFOV * 2, 0, Config.AimbotFOV * 2)
        fovCircle.Position = UDim2.new(0.5, -Config.AimbotFOV, 0.5, -Config.AimbotFOV)
        fovCircle.BackgroundTransparency = 1
        fovCircle.BorderSizePixel = 0
        fovCircle.ZIndex = 5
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
ScreenGui.Name = "SoufianPanel"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = GuiParent

-- ===== HEADER متحرك مع لون Rainbow =====
local MainFrame = Instance.new("Frame")
MainFrame.Name = "Main"
MainFrame.Size = UDim2.new(0, 320, 0, 520)
MainFrame.Position = UDim2.new(0, 20, 0, 60)
MainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
MainFrame.BackgroundTransparency = 0.05
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.ZIndex = 20
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(120, 80, 255)
MainStroke.Thickness = 1.5
MainStroke.Parent = MainFrame

-- Header
local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundColor3 = Color3.fromRGB(25, 25, 38)
Header.BorderSizePixel = 0
Header.ZIndex = 21
Header.Parent = MainFrame

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 10)
HeaderCorner.Parent = Header

local HeaderTitle = Instance.new("TextLabel")
HeaderTitle.Name = "Title"
HeaderTitle.Size = UDim2.new(1, -40, 1, 0)
HeaderTitle.Position = UDim2.new(0, 12, 0, 0)
HeaderTitle.BackgroundTransparency = 1
HeaderTitle.Text = "Soufian Cheat Panel"
HeaderTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
HeaderTitle.Font = Enum.Font.GothamBold
HeaderTitle.TextSize = 17
HeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
HeaderTitle.ZIndex = 22
HeaderTitle.Parent = Header

local HeaderGlow = Instance.new("TextLabel")
HeaderGlow.Size = UDim2.new(1, -40, 1, 0)
HeaderGlow.Position = UDim2.new(0, 12, 0, 0)
HeaderGlow.BackgroundTransparency = 1
HeaderGlow.Text = "Soufian Cheat Panel"
HeaderGlow.TextColor3 = Color3.fromRGB(255, 255, 255)
HeaderGlow.TextTransparency = 0.85
HeaderGlow.Font = Enum.Font.GothamBold
HeaderGlow.TextSize = 17
HeaderGlow.TextXAlignment = Enum.TextXAlignment.Left
HeaderGlow.ZIndex = 22
HeaderGlow.Parent = Header

-- Close / Minimize button
local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 26)
CloseBtn.Position = UDim2.new(1, -32, 0, 8)
CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
CloseBtn.BorderSizePixel = 0
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.ZIndex = 23
CloseBtn.Parent = Header

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(1, 0)
CloseCorner.Parent = CloseBtn

CloseBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
end)

-- Rainbow + حركة العنوان
task.spawn(function()
    local hue = 0
    while ScreenGui.Parent do
        hue = (hue + 0.005) % 1
        local color = Color3.fromHSV(hue, 0.85, 1)
        HeaderTitle.TextColor3 = color
        HeaderGlow.TextColor3 = color
        MainStroke.Color = color
        HeaderTitle.Position = UDim2.new(0, 12 + math.sin(tick() * 2) * 2, 0, 0)
        HeaderGlow.Position = HeaderTitle.Position
        task.wait(0.03)
    end
end)

-- ===== TABS =====
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -16, 0, 30)
TabBar.Position = UDim2.new(0, 8, 0, 48)
TabBar.BackgroundColor3 = Color3.fromRGB(28, 28, 42)
TabBar.BorderSizePixel = 0
TabBar.ZIndex = 21
TabBar.Parent = MainFrame

local TabBarCorner = Instance.new("UICorner")
TabBarCorner.CornerRadius = UDim.new(0, 6)
TabBarCorner.Parent = TabBar

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 4)
TabLayout.SortOrder = Enum.SortOrder.LayoutOrder
TabLayout.Parent = TabBar

local ContentFrame = Instance.new("Frame")
ContentFrame.Size = UDim2.new(1, -16, 1, -90)
ContentFrame.Position = UDim2.new(0, 8, 0, 84)
ContentFrame.BackgroundTransparency = 1
ContentFrame.ZIndex = 21
ContentFrame.Parent = MainFrame

local Pages = {}
local CurrentTab = nil

local function createTab(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 60, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(38, 38, 58)
    btn.BorderSizePixel = 0
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.ZIndex = 22
    btn.Parent = TabBar

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.ZIndex = 21
    page.Parent = ContentFrame

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = page

    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 6)
    padding.PaddingBottom = UDim.new(0, 6)
    padding.PaddingLeft = UDim.new(0, 2)
    padding.PaddingRight = UDim.new(0, 4)
    padding.Parent = page

    Pages[name] = page

    btn.MouseButton1Click:Connect(function()
        for _, p in pairs(Pages) do p.Visible = false end
        page.Visible = true
        if CurrentTab then CurrentTab.BackgroundColor3 = Color3.fromRGB(38, 38, 58) end
        btn.BackgroundColor3 = Color3.fromRGB(80, 50, 180)
        CurrentTab = btn
    end)

    return page
end

local MainTab = createTab("Main")
local CombatTab = createTab("Combat")
local VisualsTab = createTab("Visuals")
local MoveTab = createTab("Move")
local MiscTab = createTab("Misc")

-- اختيار Main افتراضياً
TabBar:GetChildren()[1].MouseButton1Click:Fire()
-- بديل: نضبط يدوياً
for _, child in ipairs(TabBar:GetChildren()) do
    if child:IsA("TextButton") and child.Text == "Main" then
        child.BackgroundColor3 = Color3.fromRGB(80, 50, 180)
        CurrentTab = child
    end
end
for name, page in pairs(Pages) do
    page.Visible = (name == "Main")
end

-- ===== Toggle / Input builders =====
local function addToggle(parent, text, getter, setter)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 32)
    btn.BackgroundColor3 = Color3.fromRGB(32, 32, 48)
    btn.BorderSizePixel = 0
    btn.Text = "  " .. text .. ": OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.ZIndex = 22
    btn.Parent = parent

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn

    btn.MouseButton1Click:Connect(function()
        setter(not getter())
        btn.Text = "  " .. text .. ": " .. (getter() and "ON" or "OFF")
        btn.BackgroundColor3 = getter() and Color3.fromRGB(80, 50, 180) or Color3.fromRGB(32, 32, 48)
    end)
    return btn
end

local function addInput(parent, labelText, default, callback)
    local box = Instance.new("Frame")
    box.Size = UDim2.new(1, 0, 0, 32)
    box.BackgroundColor3 = Color3.fromRGB(32, 32, 48)
    box.BorderSizePixel = 0
    box.ZIndex = 22
    box.Parent = parent

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = box

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.6, 0, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(200, 200, 255)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 23
    lbl.Parent = box

    local input = Instance.new("TextBox")
    input.Size = UDim2.new(0, 80, 0, 24)
    input.Position = UDim2.new(1, -88, 0, 4)
    input.BackgroundColor3 = Color3.fromRGB(45, 45, 65)
    input.BorderSizePixel = 0
    input.Text = tostring(default)
    input.TextColor3 = Color3.fromRGB(255, 255, 255)
    input.Font = Enum.Font.Gotham
    input.TextSize = 13
    input.ZIndex = 23
    input.Parent = box

    local ic = Instance.new("UICorner")
    ic.CornerRadius = UDim.new(0, 5)
    ic.Parent = input

    input.FocusLost:Connect(function()
        local n = tonumber(input.Text)
        if n then
            callback(n)
            input.Text = tostring(n)
        else
            input.Text = tostring(default)
        end
    end)
    return box
end

-- ===== MAIN TAB =====
addToggle(MainTab, "Anti AFK", function() return Config.AntiAFK end, function(v) Config.AntiAFK = v end)
addToggle(MainTab, "ESP Team Check", function() return Config.ESPTeamCheck end, function(v) Config.ESPTeamCheck = v end)
addToggle(MainTab, "Aimbot Team Check", function() return Config.AimbotTeamCheck end, function(v) Config.AimbotTeamCheck = v end)

-- ===== COMBAT TAB =====
addToggle(CombatTab, "Aimbot", function() return Config.Aimbot end, function(v) Config.Aimbot = v end)
addToggle(CombatTab, "Silent Aim", function() return Config.SilentAim end, function(v) Config.SilentAim = v end)
addToggle(CombatTab, "Show FOV Circle", function() return Config.ShowFOV end, function(v)
    Config.ShowFOV = v
    updateFOVCircle()
end)
addToggle(CombatTab, "Rapid Fire", function() return Config.RapidFire end, function(v) Config.RapidFire = v end)
addToggle(CombatTab, "No Reload", function() return Config.NoReload end, function(v) Config.NoReload = v end)
addInput(CombatTab, "Aimbot Smooth", Config.AimbotSmooth, function(n) Config.AimbotSmooth = math.clamp(n, 0.01, 1) end)
addInput(CombatTab, "Aimbot FOV", Config.AimbotFOV, function(n) Config.AimbotFOV = math.clamp(n, 10, 1000) end)
addInput(CombatTab, "Silent Aim FOV", Config.SilentAimFOV, function(n) Config.SilentAimFOV = math.clamp(n, 10, 1000) end)

-- ===== VISUALS TAB =====
addToggle(VisualsTab, "ESP", function() return Config.ESP end, function(v) Config.ESP = v end)
addToggle(VisualsTab, "ESP Box", function() return Config.ESPBox end, function(v) Config.ESPBox = v end)
addToggle(VisualsTab, "ESP Health", function() return Config.ESPHealth end, function(v) Config.ESPHealth = v end)
addToggle(VisualsTab, "ESP Name", function() return Config.ESPName end, function(v) Config.ESPName = v end)
addToggle(VisualsTab, "ESP Distance", function() return Config.ESPDistance end, function(v) Config.ESPDistance = v end)
addToggle(VisualsTab, "ESP Tracer", function() return Config.ESPTracer end, function(v) Config.
