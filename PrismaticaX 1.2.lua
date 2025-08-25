-- PrismaticaX 1.2
-- Optimized and fixed version (Unified Visual tab, WallHack tab with Players ESP, Name ESP, Distance ESP, fixed text overlap, added text size control, fixed nil index error, changed toggle key to Insert)
-- Authors: @el_catiraaa & @zood3llotgk

local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua", true))() or error("Failed to load Fluent library")
local Window = Fluent:CreateWindow({
    Title = "PrismaticaX 1.2",
    SubTitle = "By @el_catiraaa & @zood3llotgk",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = false,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.Insert
})

local Tabs = {
    Visual = Window:AddTab({ Title = "Visual", Icon = "palette" }),
    Player = Window:AddTab({ Title = "Player", Icon = "user" }),
    WallHack = Window:AddTab({ Title = "WallHack", Icon = "eye" })
}

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

-- Centralized effect management for JumpEffect only
local EffectManager = {
    Effects = {},
    Connections = {},
    Objects = {},
    Active = {}
}

-- Register effect with enable and disable functions
function EffectManager:RegisterEffect(name, enableFunc, disableFunc)
    self.Effects[name] = { Enable = enableFunc, Disable = disableFunc }
end

-- Enable effect
function EffectManager:EnableEffect(name)
    if self.Effects[name] and not self.Active[name] then
        pcall(function()
            self.Effects[name].Enable()
            self.Active[name] = true
        end)
    end
end

-- Disable effect
function EffectManager:DisableEffect(name)
    if self.Effects[name] and self.Active[name] then
        pcall(function()
            self.Effects[name].Disable()
            self.Active[name] = false
        end)
    end
end

-- Clear only remaining effects
function EffectManager:ClearVisual()
    for name, _ in pairs(self.Active) do
        self:DisableEffect(name)
    end
    for _, conn in pairs(self.Connections) do
        pcall(function() conn:Disconnect() end)
    end
    for _, obj in pairs(self.Objects) do
        pcall(function() obj:Destroy() end)
    end
    self.Connections = {}
    self.Objects = {}
    self.Active = {}
end

-- Rainbow color function using HSV for smoother transitions
local function rainbowColor(time)
    local hue = (time * 0.3) % 1
    return Color3.fromHSV(hue, 1, 1)
end

-- Global rainbow update loop
local rainbow_updaters = {}
local rainbowConnection
local function startRainbowLoop()
    if rainbowConnection then return end
    rainbowConnection = RunService.RenderStepped:Connect(function()
        local t = tick()
        for name, updater in pairs(rainbow_updaters) do
            pcall(updater, t)
        end
    end)
end

local function stopRainbowLoop()
    if rainbowConnection and next(rainbow_updaters) == nil then
        pcall(function() rainbowConnection:Disconnect() end)
        rainbowConnection = nil
    end
end

-- Rainbow UI Gradient
local uiGradientConnections = {}
task.spawn(function()
    task.wait(0.5)
    local CoreGui = game:GetService("CoreGui")
    local screenGui = CoreGui:FindFirstChild("Fluent")
    if not screenGui then return end

    local function applyGradient(obj)
        if not (obj:IsA("Frame") or obj:IsA("TextLabel") or obj:IsA("TextButton")) then return end
        obj.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        if not obj:FindFirstChild("UIGradient") then
            local gradient = Instance.new("UIGradient")
            gradient.Rotation = 45
            gradient.Parent = obj
            local conn
            conn = RunService.RenderStepped:Connect(function()
                if not obj or not obj.Parent or not gradient.Parent then
                    pcall(function() conn:Disconnect() end)
                    return
                end
                local t = tick() * 0.3
                local color1 = Color3.fromRGB(120 + math.sin(t*1.2)*20, 90 + math.sin(t)*15, 150 + math.sin(t*0.8)*20)
                local color2 = Color3.fromRGB(255, 180 + math.sin(t*0.5)*20, 200 + math.sin(t*0.7)*20)
                local color3 = Color3.fromRGB(10, 10, 20)
                gradient.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, color1),
                    ColorSequenceKeypoint.new(0.5, color2),
                    ColorSequenceKeypoint.new(1, color3)
                })
            end)
            table.insert(uiGradientConnections, conn)
        end
        if obj.BorderSizePixel and obj.BorderSizePixel > 0 then
            obj.BorderColor3 = Color3.fromRGB(255, 140, 180)
        end
    end

    for _, obj in pairs(screenGui:GetDescendants()) do
        applyGradient(obj)
    end

    local descendantConn = screenGui.DescendantAdded:Connect(applyGradient)
    table.insert(uiGradientConnections, descendantConn)
end)

-- Player variables
local CurrentWalkSpeed = 16
local CurrentJumpPower = 50
local InfiniteJumpEnabled = false
local NoclipEnabled = false
local FlyEnabled = false
local FlySpeed = 50
local flyBodyVelocity
local flyConnection
local noclipConnection
local speedConnection
local jumpConnection
local trails = {}
local trailsCharConn
local particleEmitter
local particlesCharConn
local chinaHat
local chinaHatConn
local starTrailEmitter
local starTrailConn
local espPlayers = {}
local textSize = 25 -- Переменная для размера текста (по умолчанию 25)

-- Jump Effect
EffectManager:RegisterEffect("JumpEffect", function()
    local char = player.Character or player.CharacterAdded:Wait()
    local humanoid = char:WaitForChild("Humanoid", 10)
    local root = char:WaitForChild("HumanoidRootPart", 10)
    if not humanoid or not root then return end

    local function createJumpEffect()
        local wave = Instance.new("Part")
        wave.Anchored = true
        wave.CanCollide = false
        wave.Size = Vector3.new(1, 0.2, 1)
        wave.Transparency = 0.5
        wave.Material = Enum.Material.Neon
        wave.Color = rainbowColor(tick())
        wave.Parent = workspace
        
        local mesh = Instance.new("CylinderMesh", wave)
        mesh.Scale = Vector3.new(0.1, 1, 0.1)
        
        local startPos = root.Position - Vector3.new(0, root.Size.Y/2 + 0.1, 0)
        wave.CFrame = CFrame.new(startPos) * CFrame.Angles(math.rad(90), 0, 0)
        
        local startTime = tick()
        local waveConn = RunService.RenderStepped:Connect(function()
            local t = tick() - startTime
            mesh.Scale = Vector3.new(2 + t * 8, 0.05, 2 + t * 8)
            wave.Transparency = math.clamp(0.3 + t*2, 0, 1)
            
            if t > 1 then
                waveConn:Disconnect()
                wave:Destroy()
            end
        end)
        table.insert(EffectManager.Connections, waveConn)
    end

    local conn = humanoid.Jumping:Connect(createJumpEffect)
    table.insert(EffectManager.Connections, conn)
    
    if humanoid:GetState() == Enum.HumanoidStateType.Jumping then
        createJumpEffect()
    end
end, function()
    for _, conn in pairs(EffectManager.Connections) do
        pcall(function() conn:Disconnect() end)
    end
    EffectManager.Connections = {}
end)

-- Visual Effects Module (static effects)
local VisualEffects = {}

function VisualEffects:FireAura()
    self:ClearEffectByName("FireAura")
    local char = player.Character or player.CharacterAdded:Wait()
    local root = char:WaitForChild("HumanoidRootPart", 10)
    if not root then return end
    
    local fire = Instance.new("Fire")
    fire.Name = "FireAura"
    fire.Size = 8
    fire.Heat = 5
    fire.Color = Color3.fromRGB(255, 100, 0)
    fire.SecondaryColor = Color3.fromRGB(255, 255, 0)
    fire.Parent = root
end

function VisualEffects:SmokeTrail()
    self:ClearEffectByName("SmokeTrail")
    local char = player.Character or player.CharacterAdded:Wait()
    local root = char:WaitForChild("HumanoidRootPart", 10)
    if not root then return end
    
    local smoke = Instance.new("Smoke")
    smoke.Name = "SmokeTrail"
    smoke.Size = 2
    smoke.Color = Color3.fromRGB(200, 200, 200)
    smoke.RiseVelocity = 2
    smoke.Opacity = 0.3
    smoke.Parent = root
end

function VisualEffects:SparkleBody()
    self:ClearEffectByName("BodySparkles")
    local char = player.Character or player.CharacterAdded:Wait()
    local root = char:WaitForChild("HumanoidRootPart", 10)
    if not root then return end
    
    local sparkles = Instance.new("Sparkles")
    sparkles.Name = "BodySparkles"
    sparkles.SparkleColor = Color3.fromRGB(255, 255, 0)
    sparkles.Parent = root
end

function VisualEffects:ColorShift()
    self:ClearEffectByName("ColorShift")
    local char = player.Character or player.CharacterAdded:Wait()
    if not char then return end
    
    local highlight = Instance.new("Highlight")
    highlight.Name = "ColorShift"
    highlight.FillTransparency = 0.7
    highlight.OutlineTransparency = 0.3
    highlight.Parent = char
    
    task.spawn(function()
        while highlight and highlight.Parent do
            for hue = 0, 1, 0.05 do
                if not highlight or not highlight.Parent then break end
                local color = Color3.fromHSV(hue, 1, 1)
                highlight.FillColor = color
                highlight.OutlineColor = color
                task.wait(0.2)
            end
        end
    end)
end

function VisualEffects:NeonGlow()
    self:ClearEffectByName("NeonGlow")
    local char = player.Character or player.CharacterAdded:Wait()
    if not char then return end
    
    local highlight = Instance.new("Highlight")
    highlight.Name = "NeonGlow"
    highlight.Adornee = char
    highlight.FillTransparency = 0.9
    highlight.OutlineTransparency = 0
    highlight.OutlineColor = rainbowColor(tick())
    highlight.Parent = char
    
    rainbow_updaters["NeonGlow"] = function(t)
        if highlight and highlight.Parent then
            highlight.OutlineColor = rainbowColor(t)
        end
    end
    startRainbowLoop()
end

function VisualEffects:StarTrail()
    self:ClearEffectByName("StarTrail")
    local char = player.Character or player.CharacterAdded:Wait()
    local root = char:WaitForChild("HumanoidRootPart", 10)
    if not root then return end
    
    starTrailEmitter = Instance.new("ParticleEmitter")
    starTrailEmitter.Name = "StarTrail"
    starTrailEmitter.Parent = root
    starTrailEmitter.Size = NumberSequence.new(0.3)
    starTrailEmitter.Transparency = NumberSequence.new(0.2)
    starTrailEmitter.Lifetime = NumberRange.new(1)
    starTrailEmitter.Rate = 10
    starTrailEmitter.Speed = NumberRange.new(5)
    starTrailEmitter.VelocitySpread = 180
    starTrailEmitter.Rotation = NumberRange.new(0, 360)
    starTrailEmitter.Texture = "rbxassetid://243660364" -- Star texture
    starTrailEmitter.Color = ColorSequence.new(rainbowColor(tick()))
    starTrailEmitter.Enabled = true
    
    rainbow_updaters["StarTrail"] = function(t)
        if starTrailEmitter and starTrailEmitter.Parent then
            starTrailEmitter.Color = ColorSequence.new(rainbowColor(t))
        end
    end
    startRainbowLoop()
end

function VisualEffects:ClearEffectByName(name)
    local char = player.Character
    if char then
        for _, effect in pairs(char:GetDescendants()) do
            if effect.Name == name then
                pcall(function() effect:Destroy() end)
            end
        end
    end
end

-- WallHack Effects Module
local WallHackEffects = {}
local espPlayers = {} -- Хранит эффекты для каждого игрока
local textSize = 25 -- Переменная для размера текста (по умолчанию 25)
local toggles = {} -- Таблица для переключателей

-- Players ESP: Подсветка игроков
function WallHackEffects:PlayersESP()
    if not toggles.PlayersESP or not toggles.PlayersESP.Value then return end
    
    local connection
    connection = RunService.RenderStepped:Connect(function()
        if not toggles.PlayersESP or not toggles.PlayersESP.Value then
            connection:Disconnect()
            for plr, data in pairs(espPlayers) do
                if data.Highlight then
                    pcall(function() data.Highlight:Destroy() end)
                    data.Highlight = nil
                end
            end
            return
        end
        
        for _, plr in pairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local char = plr.Character
                local root = char:FindFirstChild("HumanoidRootPart")
                if not root then continue end
                
                if not espPlayers[plr] then
                    espPlayers[plr] = {}
                end
                
                if not espPlayers[plr].Highlight then
                    local highlight = Instance.new("Highlight")
                    highlight.Name = "ESPHighlight"
                    highlight.Adornee = char
                    highlight.FillColor = Color3.fromRGB(255, 255, 255)
                    highlight.FillTransparency = 0.8
                    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                    highlight.OutlineTransparency = 0
                    highlight.Parent = char
                    espPlayers[plr].Highlight = highlight
                end
            end
        end
    end)
end

-- Name ESP: Отображение имени игрока
function WallHackEffects:NameESP()
    if not toggles.NameESP or not toggles.NameESP.Value then return end
    
    local connection
    connection = RunService.RenderStepped:Connect(function()
        if not toggles.NameESP or not toggles.NameESP.Value then
            connection:Disconnect()
            for plr, data in pairs(espPlayers) do
                if data.NameBillboard then
                    pcall(function() data.NameBillboard:Destroy() end)
                    data.NameBillboard = nil
                end
            end
            return
        end
        
        for _, plr in pairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local char = plr.Character
                local root = char:FindFirstChild("HumanoidRootPart")
                if not root then continue end
                
                if not espPlayers[plr] then
                    espPlayers[plr] = {}
                end
                
                if not espPlayers[plr].NameBillboard then
                    local billboard = Instance.new("BillboardGui")
                    billboard.Name = "ESPNameBillboard"
                    billboard.Adornee = root
                    billboard.Size = UDim2.new(0, textSize * 4, 0, textSize)
                    billboard.StudsOffset = Vector3.new(0, 3, 0)
                    billboard.AlwaysOnTop = true
                    billboard.Parent = char
                    
                    local nameLabel = Instance.new("TextLabel")
                    nameLabel.Size = UDim2.new(1, 0, 1, 0)
                    nameLabel.BackgroundTransparency = 1
                    nameLabel.Text = plr.Name
                    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                    nameLabel.TextStrokeTransparency = 0
                    nameLabel.TextScaled = true
                    nameLabel.Parent = billboard
                    
                    espPlayers[plr].NameBillboard = billboard
                end
            end
        end
    end)
end

-- Distance ESP: Отображение дистанции до игрока
function WallHackEffects:DistanceESP()
    if not toggles.ESPDistance or not toggles.ESPDistance.Value then return end
    
    local connection
    connection = RunService.RenderStepped:Connect(function()
        if not toggles.ESPDistance or not toggles.ESPDistance.Value then
            connection:Disconnect()
            for plr, data in pairs(espPlayers) do
                if data.DistanceBillboard then
                    pcall(function() data.DistanceBillboard:Destroy() end)
                    data.DistanceBillboard = nil
                    data.DistanceLabel = nil
                end
            end
            return
        end
        
        local localRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        for _, plr in pairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local char = plr.Character
                local root = char:FindFirstChild("HumanoidRootPart")
                if not root then continue end
                
                if not espPlayers[plr] then
                    espPlayers[plr] = {}
                end
                
                if not espPlayers[plr].DistanceBillboard then
                    local billboard = Instance.new("BillboardGui")
                    billboard.Name = "ESPDistanceBillboard"
                    billboard.Adornee = root
                    billboard.Size = UDim2.new(0, textSize * 4, 0, textSize)
                    billboard.StudsOffset = Vector3.new(0, 1.5, 0)
                    billboard.AlwaysOnTop = true
                    billboard.Parent = char
                    
                    local distanceLabel = Instance.new("TextLabel")
                    distanceLabel.Size = UDim2.new(1, 0, 1, 0)
                    distanceLabel.BackgroundTransparency = 1
                    distanceLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                    distanceLabel.TextStrokeTransparency = 0
                    distanceLabel.TextScaled = true
                    distanceLabel.Parent = billboard
                    
                    espPlayers[plr].DistanceBillboard = billboard
                    espPlayers[plr].DistanceLabel = distanceLabel
                end
                
                if localRoot and espPlayers[plr].DistanceLabel then
                    local distance = math.floor((localRoot.Position - root.Position).Magnitude)
                    espPlayers[plr].DistanceLabel.Text = tostring(distance)
                end
            end
        end
    end)
end

-- Очистка всех эффектов WallHack
function WallHackEffects:ClearAll()
    for plr, data in pairs(espPlayers) do
        if data.Highlight then
            pcall(function() data.Highlight:Destroy() end)
        end
        if data.NameBillboard then
            pcall(function() data.NameBillboard:Destroy() end)
        end
        if data.DistanceBillboard then
            pcall(function() data.DistanceBillboard:Destroy() end)
        end
        espPlayers[plr] = nil
    end
end

-- Обновление размера текста
function WallHackEffects:UpdateTextSize()
    for plr, data in pairs(espPlayers) do
        if data.NameBillboard and data.NameBillboard.Parent then
            data.NameBillboard.Size = UDim2.new(0, textSize * 4, 0, textSize)
        end
        if data.DistanceBillboard and data.DistanceBillboard.Parent then
            data.DistanceBillboard.Size = UDim2.new(0, textSize * 4, 0, textSize)
        end
    end
end

-- UI Setup
local VisualSection = Tabs.Visual:AddSection("Visual")
local ClearSection = Tabs.Visual:AddSection("Clear")
local PlayerSection = Tabs.Player:AddSection("Player")
local WallHackSection = Tabs.WallHack:AddSection("WallHack")

-- WallHack toggles (определяем до использования в функциях)
toggles.PlayersESP = WallHackSection:AddToggle("PlayersESP", {Title = "Players ESP", Default = false})
toggles.PlayersESP:OnChanged(function(val)
    if val then
        WallHackEffects:PlayersESP()
    else
        WallHackEffects:ClearAll()
    end
end)

toggles.NameESP = WallHackSection:AddToggle("NameESP", {Title = "Name ESP", Default = false})
toggles.NameESP:OnChanged(function(val)
    if val then
        WallHackEffects:NameESP()
    else
        WallHackEffects:ClearAll()
    end
end)

toggles.ESPDistance = WallHackSection:AddToggle("ESPDistance", {Title = "Distance ESP", Default = false})
toggles.ESPDistance:OnChanged(function(val)
    if val then
        WallHackEffects:DistanceESP()
    else
        WallHackEffects:ClearAll()
    end
end)

-- Text Size Slider
WallHackSection:AddSlider("TextSize", {
    Title = "Text Size",
    Description = "Set text size for Name ESP and Distance ESP (10-50)",
    Default = 25,
    Min = 10,
    Max = 50,
    Rounding = 0,
    Callback = function(val)
        textSize = val
        WallHackEffects:UpdateTextSize()
    end
})

-- Visual effects toggles
toggles.ChinaHat = VisualSection:AddToggle("ChinaHat", {Title = "China hat", Default = false})
toggles.ChinaHat:OnChanged(function(val)
    if val then
        local function addChinaHat(char)
            local head = char:WaitForChild("Head", 10)
            if not head then return end
            if chinaHat then
                pcall(function() chinaHat:Destroy() end)
            end
            chinaHat = Instance.new("Part")
            chinaHat.Name = "ChinaHat"
            chinaHat.Size = Vector3.new(3, 0.3, 3)
            chinaHat.Anchored = true
            chinaHat.CanCollide = false
            chinaHat.Transparency = 0.3
            chinaHat.Material = Enum.Material.Neon
            chinaHat.Color = rainbowColor(tick())
            chinaHat.Parent = workspace
            
            local mesh = Instance.new("SpecialMesh", chinaHat)
            mesh.MeshType = Enum.MeshType.FileMesh
            mesh.MeshId = "rbxassetid://1033714"
            mesh.Scale = Vector3.new(2, 0.5, 2)
            
            local updateConn
            updateConn = RunService.RenderStepped:Connect(function()
                if not toggles.ChinaHat.Value or not chinaHat or not chinaHat.Parent or not head or not head.Parent then
                    if updateConn then
                        updateConn:Disconnect()
                    end
                    if chinaHat then
                        pcall(function() chinaHat:Destroy() end)
                        chinaHat = nil
                    end
                    rainbow_updaters["ChinaHat"] = nil
                    stopRainbowLoop()
                    return
                end
                chinaHat.Color = rainbowColor(tick())
                chinaHat.CFrame = head.CFrame * CFrame.new(0, 1, 0) * CFrame.Angles(0, math.rad(tick() * 20), 0)
            end)
            
            rainbow_updaters["ChinaHat"] = function(t)
                if chinaHat and chinaHat.Parent then
                    chinaHat.Color = rainbowColor(t)
                end
            end
            startRainbowLoop()
        end
        
        local char = player.Character
        if char then
            addChinaHat(char)
        end
        
        if not chinaHatConn then
            chinaHatConn = player.CharacterAdded:Connect(function(newChar)
                if toggles.ChinaHat.Value then
                    task.wait(1)
                    addChinaHat(newChar)
                end
            end)
        end
    else
        if chinaHatConn then
            chinaHatConn:Disconnect()
            chinaHatConn = nil
        end
        if chinaHat then
            pcall(function() chinaHat:Destroy() end)
            chinaHat = nil
        end
        rainbow_updaters["ChinaHat"] = nil
        stopRainbowLoop()
    end
end)

toggles.Trails = VisualSection:AddToggle("Trails", {Title = "Rainbow trails", Default = false})
toggles.Trails:OnChanged(function(val)
    if val then
        local function addTrails(char)
            trails = {}
            for _, part in pairs(char:GetDescendants()) do
                if part:IsA("BasePart") and (part.Name:match("Hand") or part.Name:match("Arm")) then
                    for _, child in pairs(part:GetChildren()) do
                        if child:IsA("Attachment") and (child.Name == "TrailAttachment0" or child.Name == "TrailAttachment1") or child:IsA("Trail") then
                            pcall(function() child:Destroy() end)
                        end
                    end
                    
                    local att0 = Instance.new("Attachment", part)
                    att0.Name = "TrailAttachment0"
                    local att1 = Instance.new("Attachment", part)
                    att1.Name = "TrailAttachment1"
                    att1.Position = Vector3.new(0, -0.5, 0)
                    
                    local trail = Instance.new("Trail")
                    trail.Name = "RainbowTrail"
                    trail.Attachment0 = att0
                    trail.Attachment1 = att1
                    trail.Lifetime = 0.5
                    trail.WidthScale = NumberSequence.new(0.5)
                    trail.Transparency = NumberSequence.new(0)
                    trail.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, rainbowColor(tick())),
                        ColorSequenceKeypoint.new(0.5, rainbowColor(tick() + 2*math.pi/3)),
                        ColorSequenceKeypoint.new(1, rainbowColor(tick() + 4*math.pi/3))
                    })
                    trail.Parent = part
                    
                    table.insert(trails, trail)
                end
            end
        end
        
        local char = player.Character
        if char then
            addTrails(char)
        end
        
        if not trailsCharConn then
            trailsCharConn = player.CharacterAdded:Connect(function(newChar)
                if toggles.Trails.Value then
                    task.wait(1)
                    addTrails(newChar)
                end
            end)
        end
        
        rainbow_updaters["Trails"] = function(t)
            local color1 = rainbowColor(t)
            local color2 = rainbowColor(t + 2*math.pi/3)
            local color3 = rainbowColor(t + 4*math.pi/3)
            for _, tr in ipairs(trails) do
                if tr and tr.Parent then
                    tr.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, color1),
                        ColorSequenceKeypoint.new(0.5, color2),
                        ColorSequenceKeypoint.new(1, color3)
                    })
                else
                    for i = #trails, 1, -1 do
                        if not trails[i] or not trails[i].Parent then
                            table.remove(trails, i)
                        end
                    end
                end
            end
        end
        startRainbowLoop()
    else
        if trailsCharConn then
            trailsCharConn:Disconnect()
            trailsCharConn = nil
        end
        local char = player.Character
        if char then
            for _, part in pairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    for _, child in pairs(part:GetChildren()) do
                        if child.Name == "RainbowTrail" or child.Name == "TrailAttachment0" or child.Name == "TrailAttachment1" then
                            pcall(function() child:Destroy() end)
                        end
                    end
                end
            end
        end
        trails = {}
        rainbow_updaters["Trails"] = nil
        stopRainbowLoop()
    end
end)

toggles.JumpEffect = VisualSection:AddToggle("JumpEffect", {Title = "Jump effect", Default = false})
toggles.JumpEffect:OnChanged(function(val)
    if val then EffectManager:EnableEffect("JumpEffect") else EffectManager:DisableEffect("JumpEffect") end
end)

toggles.Particles = VisualSection:AddToggle("Particles", {Title = "Floating particles", Default = false})
toggles.Particles:OnChanged(function(val)
    if val then
        local function addParticles(char)
            local head = char:WaitForChild("Head", 10)
            if not head then return end
            if particleEmitter then
                pcall(function() particleEmitter:Destroy() end)
            end
            particleEmitter = Instance.new("ParticleEmitter")
            particleEmitter.Parent = head
            particleEmitter.Size = NumberSequence.new(0.5)
            particleEmitter.Transparency = NumberSequence.new(0.5)
            particleEmitter.Lifetime = NumberRange.new(2)
            particleEmitter.Rate = 20
            particleEmitter.Speed = NumberRange.new(2)
            particleEmitter.VelocitySpread = 180
            particleEmitter.Rotation = NumberRange.new(0, 360)
            particleEmitter.Enabled = true
        end
        
        local char = player.Character
        if char then
            addParticles(char)
        end
        
        if not particlesCharConn then
            particlesCharConn = player.CharacterAdded:Connect(function(newChar)
                if toggles.Particles.Value then
                    task.wait(1)
                    addParticles(newChar)
                end
            end)
        end
        
        rainbow_updaters["Particles"] = function(t)
            local color1 = rainbowColor(t)
            local color2 = rainbowColor(t + 2*math.pi/3)
            local color3 = rainbowColor(t + 4*math.pi/3)
            if particleEmitter and particleEmitter.Parent then
                particleEmitter.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, color1),
                    ColorSequenceKeypoint.new(0.5, color2),
                    ColorSequenceKeypoint.new(1, color3)
                })
            end
        end
        startRainbowLoop()
    else
        if particlesCharConn then
            particlesCharConn:Disconnect()
            particlesCharConn = nil
        end
        if particleEmitter then
            pcall(function() particleEmitter:Destroy() end)
            particleEmitter = nil
        end
        rainbow_updaters["Particles"] = nil
        stopRainbowLoop()
    end
end)

toggles.NeonGlow = VisualSection:AddToggle("NeonGlow", {Title = "Neon glow", Default = false})
toggles.NeonGlow:OnChanged(function(val)
    if val then
        VisualEffects:NeonGlow()
        local char = player.Character
        if char then
            VisualEffects:NeonGlow()
        end
        if not starTrailConn then
            starTrailConn = player.CharacterAdded:Connect(function(newChar)
                if toggles.NeonGlow.Value then
                    task.wait(1)
                    VisualEffects:NeonGlow()
                end
            end)
        end
    else
        if starTrailConn then
            starTrailConn:Disconnect()
            starTrailConn = nil
        end
        VisualEffects:ClearEffectByName("NeonGlow")
        rainbow_updaters["NeonGlow"] = nil
        stopRainbowLoop()
    end
end)

toggles.StarTrail = VisualSection:AddToggle("StarTrail", {Title = "Star trail", Default = false})
toggles.StarTrail:OnChanged(function(val)
    if val then
        VisualEffects:StarTrail()
        local char = player.Character
        if char then
            VisualEffects:StarTrail()
        end
        if not starTrailConn then
            starTrailConn = player.CharacterAdded:Connect(function(newChar)
                if toggles.StarTrail.Value then
                    task.wait(1)
                    VisualEffects:StarTrail()
                end
            end)
        end
    else
        if starTrailConn then
            starTrailConn:Disconnect()
            starTrailConn = nil
        end
        VisualEffects:ClearEffectByName("StarTrail")
        if starTrailEmitter then
            pcall(function() starTrailEmitter:Destroy() end)
            starTrailEmitter = nil
        end
        rainbow_updaters["StarTrail"] = nil
        stopRainbowLoop()
    end
end)

toggles.FireAura = VisualSection:AddToggle("FireAura", {Title = "Fire aura", Default = false})
toggles.FireAura:OnChanged(function(val)
    if val then VisualEffects:FireAura() else VisualEffects:ClearEffectByName("FireAura") end
end)

toggles.SmokeTrail = VisualSection:AddToggle("SmokeTrail", {Title = "Smoke trail", Default = false})
toggles.SmokeTrail:OnChanged(function(val)
    if val then VisualEffects:SmokeTrail() else VisualEffects:ClearEffectByName("SmokeTrail") end
end)

toggles.SparkleBody = VisualSection:AddToggle("SparkleBody", {Title = "Body sparkles", Default = false})
toggles.SparkleBody:OnChanged(function(val)
    if val then VisualEffects:SparkleBody() else VisualEffects:ClearEffectByName("BodySparkles") end
end)

toggles.ColorShift = VisualSection:AddToggle("ColorShift", {Title = "Color shift", Default = false})
toggles.ColorShift:OnChanged(function(val)
    if val then VisualEffects:ColorShift() else VisualEffects:ClearEffectByName("ColorShift") end
end)

-- Clear button
ClearSection:AddButton({
    Title = "Clear",
    Description = "Remove all visual effects",
    Callback = function()
        EffectManager:ClearVisual()
        for name, toggle in pairs(toggles) do
            if name ~= "Speed" and name ~= "Jump" and name ~= "InfiniteJump" and name ~= "Noclip" and name ~= "Fly" and name ~= "PlayersESP" and name ~= "NameESP" and name ~= "ESPDistance" then
                toggle:SetValue(false)
            end
        end
    end
})

-- Player modification toggles and sliders
toggles.Speed = PlayerSection:AddToggle("Speed", {Title = "Speed changer", Default = false})
toggles.Speed:OnChanged(function(val)
    if val then
        if not speedConnection then
            speedConnection = RunService.Heartbeat:Connect(function()
                local char = player.Character
                local humanoid = char and char:FindFirstChild("Humanoid")
                if humanoid then
                    humanoid.WalkSpeed = CurrentWalkSpeed
                end
            end)
        end
    else
        if speedConnection then
            speedConnection:Disconnect()
            speedConnection = nil
        end
        local char = player.Character
        local humanoid = char and char:FindFirstChild("Humanoid")
        if humanoid then
            humanoid.WalkSpeed = 16
        end
    end
end)

local SpeedSlider = PlayerSection:AddSlider("SpeedChanger", {
    Title = "Speed value",
    Description = "Set walk speed (16-100)",
    Default = 16,
    Min = 16,
    Max = 100,
    Rounding = 0,
    Callback = function(val)
        CurrentWalkSpeed = val
    end
})

toggles.Jump = PlayerSection:AddToggle("Jump", {Title = "Jump changer", Default = false})
toggles.Jump:OnChanged(function(val)
    if val then
        if not jumpConnection then
            jumpConnection = RunService.Heartbeat:Connect(function()
                local char = player.Character
                local humanoid = char and char:FindFirstChild("Humanoid")
                if humanoid then
                    humanoid.JumpPower = CurrentJumpPower
                end
            end)
        end
    else
        if jumpConnection then
            jumpConnection:Disconnect()
            jumpConnection = nil
        end
        local char = player.Character
        local humanoid = char and char:FindFirstChild("Humanoid")
        if humanoid then
            humanoid.JumpPower = 50
        end
    end
end)

local JumpSlider = PlayerSection:AddSlider("JumpChanger", {
    Title = "Jump value",
    Description = "Set jump power (50-100)",
    Default = 50,
    Min = 50,
    Max = 100,
    Rounding = 0,
    Callback = function(val)
        CurrentJumpPower = val
    end
})

toggles.InfiniteJump = PlayerSection:AddToggle("InfiniteJump", {Title = "Infinite jump", Default = false})
toggles.InfiniteJump:OnChanged(function(val)
    InfiniteJumpEnabled = val
end)

toggles.Noclip = PlayerSection:AddToggle("Noclip", {Title = "Noclip", Default = false})
toggles.Noclip:OnChanged(function(val)
    NoclipEnabled = val
    if val then
        if not noclipConnection then
            noclipConnection = RunService.Stepped:Connect(function()
                if NoclipEnabled and player.Character then
                    for _, part in pairs(player.Character:GetDescendants()) do
                        if part:IsA("BasePart") and part.CanCollide then
                            part.CanCollide = false
                        end
                    end
                end
            end)
        end
    else
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        if player.Character then
            for _, part in pairs(player.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
    end
end)

toggles.Fly = PlayerSection:AddToggle("Fly", {Title = "Fly", Default = false})
toggles.Fly:OnChanged(function(val)
    FlyEnabled = val
    if val then
        if not flyConnection then
            flyConnection = RunService.Heartbeat:Connect(function()
                if not FlyEnabled then return end
                local char = player.Character
                if not char then return end
                local root = char:FindFirstChild("HumanoidRootPart")
                if not root then return end
                if not flyBodyVelocity or not flyBodyVelocity.Parent then
                    flyBodyVelocity = Instance.new("BodyVelocity")
                    flyBodyVelocity.Velocity = Vector3.new(0, 0, 0)
                    flyBodyVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
                    flyBodyVelocity.Parent = root
                end
                local camera = workspace.CurrentCamera
                local direction = Vector3.new()
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then
                    direction = direction + camera.CFrame.LookVector * FlySpeed
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then
                    direction = direction - camera.CFrame.LookVector * FlySpeed
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then
                    direction = direction - camera.CFrame.RightVector * FlySpeed
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then
                    direction = direction + camera.CFrame.RightVector * FlySpeed
                end
                flyBodyVelocity.Velocity = direction
            end)
        end
    else
        if flyConnection then
            flyConnection:Disconnect()
            flyConnection = nil
        end
        if flyBodyVelocity then
            pcall(function() flyBodyVelocity:Destroy() end)
            flyBodyVelocity = nil
        end
    end
end)

local FlySpeedSlider = PlayerSection:AddSlider("FlySpeedSlider", {
    Title = "Fly speed",
    Description = "Set fly speed (1-100)",
    Default = 50,
    Min = 1,
    Max = 100,
    Rounding = 0,
    Callback = function(val)
        FlySpeed = val
    end
})

-- Insert key notification handler
UserInputService.InputBegan:Connect(function(input, gameProcessedEvent)
    if not gameProcessedEvent and input.KeyCode == Enum.KeyCode.Insert then
        Fluent:Notify({
            Title = "PrismaticaX 1.2",
            Content = "Press Insert to show/hide menu",
            Duration = 3
        })
    end
end)

-- Infinite Jump handler
UserInputService.JumpRequest:Connect(function()
    if InfiniteJumpEnabled and player.Character then
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            pcall(function() humanoid:ChangeState("Jumping") end)
        end
    end
end)

-- Cleanup on player leaving
game:GetService("Players").PlayerRemoving:Connect(function(leavingPlayer)
    if leavingPlayer == player then
        EffectManager:ClearVisual()
        WallHackEffects:ClearAll()
        for _, conn in pairs(uiGradientConnections) do
            pcall(function() conn:Disconnect() end)
        end
        uiGradientConnections = {}
        if speedConnection then
            speedConnection:Disconnect()
            speedConnection = nil
        end
        if jumpConnection then
            jumpConnection:Disconnect()
            jumpConnection = nil
        end
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        if flyConnection then
            flyConnection:Disconnect()
            flyConnection = nil
        end
        if flyBodyVelocity then
            pcall(function() flyBodyVelocity:Destroy() end)
            flyBodyVelocity = nil
        end
        if trailsCharConn then
            trailsCharConn:Disconnect()
            trailsCharConn = nil
        end
        if particlesCharConn then
            particlesCharConn:Disconnect()
            particlesCharConn = nil
        end
        if chinaHatConn then
            chinaHatConn:Disconnect()
            chinaHatConn = nil
        end
        if starTrailConn then
            starTrailConn:Disconnect()
            starTrailConn = nil
        end
        if rainbowConnection then
            pcall(function() rainbowConnection:Disconnect() end)
            rainbowConnection = nil
        end
        local char = player.Character
        if char then
            local humanoid = char:FindFirstChild("Humanoid")
            if humanoid then
                humanoid.WalkSpeed = 16
                humanoid.JumpPower = 50
            end
            for _, part in pairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
            for _, effect in pairs(char:GetDescendants()) do
                if effect.Name == "FireAura" or effect.Name == "SmokeTrail" or effect.Name == "BodySparkles" or effect.Name == "ColorShift" or effect.Name == "RainbowTrail" or effect.Name == "TrailAttachment0" or effect.Name == "TrailAttachment1" or effect.Name == "NeonGlow" or effect.Name == "StarTrail" or effect:IsA("ParticleEmitter") then
                    pcall(function() effect:Destroy() end)
                end
            end
        end
        if chinaHat then
            pcall(function() chinaHat:Destroy() end)
            chinaHat = nil
        end
        trails = {}
        particleEmitter = nil
        starTrailEmitter = nil
        espPlayers = {}
        rainbow_updaters = {}
    else
        if espPlayers[leavingPlayer] then
            if espPlayers[leavingPlayer].Highlight then
                pcall(function() espPlayers[leavingPlayer].Highlight:Destroy() end)
            end
            if espPlayers[leavingPlayer].NameBillboard then
                pcall(function() espPlayers[leavingPlayer].NameBillboard:Destroy() end)
            end
            if espPlayers[leavingPlayer].DistanceBillboard then
                pcall(function() espPlayers[leavingPlayer].DistanceBillboard:Destroy() end)
            end
            espPlayers[leavingPlayer] = nil
        end
    end
end)

-- Initial notification
Window:SelectTab(1)
Fluent:Notify({
    Title = "PrismaticaX 1.2",
    Content = "Script loaded successfully! Press Insert to show/hide menu.",
    Duration = 8
})
