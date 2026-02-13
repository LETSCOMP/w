local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local Settings = {
    Enabled = false,
    Range = 60,   
    RangeSq = 3600, 
    Hitbox = 40,  
    Targets = {} 
}

local HitRemote = nil

-- [[ GHOST UI ]]
local ScreenGui = Instance.new("ScreenGui", LocalPlayer:WaitForChild("PlayerGui"))
ScreenGui.ResetOnSpawn = false

local Main = Instance.new("Frame", ScreenGui)
Main.Size = UDim2.new(0, 180, 0, 250); Main.Position = UDim2.new(0, 50, 0.5, -125)
Main.BackgroundColor3 = Color3.fromRGB(0, 0, 0); Main.BackgroundTransparency = 0.4
Main.Active = true; Main.Draggable = true
Instance.new("UICorner", Main)

local Status = Instance.new("TextLabel", Main)
Status.Size = UDim2.new(1, 0, 0, 30); Status.Text = "AUTO-PRIORITY: OFF [Q]"
Status.TextColor3 = Color3.new(1,0,0); Status.BackgroundTransparency = 1; Status.Font = "GothamBold"

local Scroll = Instance.new("ScrollingFrame", Main)
Scroll.Size = UDim2.new(1, -10, 1, -40); Scroll.Position = UDim2.new(0, 5, 0, 35)
Scroll.BackgroundTransparency = 1; Scroll.AutomaticCanvasSize = "Y"; Scroll.ScrollBarThickness = 0
Instance.new("UIListLayout", Scroll)

local function UpdateList()
    for _, v in pairs(Scroll:GetChildren()) do if v:IsA("TextButton") then v:Destroy() end end
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local b = Instance.new("TextButton", Scroll)
            b.Size = UDim2.new(1, 0, 0, 25); b.Text = p.Name; b.Font = "Gotham"
            local k = p.Name:lower()
            b.BackgroundColor3 = Settings.Targets[k] and Color3.new(0, 1, 0.4) or Color3.new(0.1, 0.1, 0.1)
            b.TextColor3 = Color3.new(1, 1, 1)
            b.MouseButton1Click:Connect(function()
                Settings.Targets[k] = not Settings.Targets[k]
                UpdateList()
            end)
        end
    end
end

task.spawn(function()
    while not HitRemote do
        pcall(function() HitRemote = game:GetService("ReplicatedStorage").Packages.Knit.Services.CombatService.RF.Hit end)
        task.wait(0.1)
    end
    Status.Text = "READY [Q]"
end)

-- Balanced firing to stop the "Teleporting" glitch
local function FireHitbox(targetHum, myPos)
    -- Firing once per frame is the 60Hz limit. 
    -- task.spawn ensures it doesn't wait for a response, preventing the freeze.
    task.spawn(function() 
        pcall(function() HitRemote:InvokeServer(targetHum, myPos) end) 
    end)
end

RunService.RenderStepped:Connect(function()
    if not Settings.Enabled or not HitRemote or not LocalPlayer.Character then return end
    
    local myHRP = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myHRP then return end
    
    local myPos = myHRP.Position
    local hasSelected = false
    for _, val in pairs(Settings.Targets) do if val == true then hasSelected = true break end end

    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local k = p.Name:lower()
            if not hasSelected or Settings.Targets[k] then
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                
                if hrp and hum and hum.Health > 0 then
                    local diff = hrp.Position - myPos
                    local distSq = (diff.X * diff.X + diff.Y * diff.Y + diff.Z * diff.Z)
                    
                    if distSq <= Settings.RangeSq then
                        -- Set hitbox and fire immediately
                        hrp.Size = Vector3.new(Settings.Hitbox, Settings.Hitbox, Settings.Hitbox)
                        hrp.CanCollide = false 
                        FireHitbox(hum, myPos)
                    else
                        -- Only reset if size is modified to save CPU
                        if hrp.Size.X ~= 2 then
                            hrp.Size = Vector3.new(2, 2, 1)
                            hrp.CanCollide = true
                        end
                    end
                end
            end
        end
    end
end)

UserInputService.InputBegan:Connect(function(i, g)
    if not g then
        if i.KeyCode == Enum.KeyCode.Q then
            Settings.Enabled = not Settings.Enabled
            Status.Text = Settings.Enabled and "PRIORITY: ACTIVE" or "AUTO-PRIORITY: OFF [Q]"
            Status.TextColor3 = Settings.Enabled and Color3.new(0,1,0) or Color3.new(1,0,0)
        elseif i.KeyCode == Enum.KeyCode.K then
            Main.Visible = not Main.Visible
        end
    end
end)

UpdateList()
task.spawn(function() while task.wait(5) do UpdateList() end end)
