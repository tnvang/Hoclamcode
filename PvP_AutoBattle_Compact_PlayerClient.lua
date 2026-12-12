-- PvP AutoBattle Compact | LocalScript
-- Place in StarterPlayer > StarterPlayerScripts
-- Client handles selection, movement and Tool activation. Server must validate all damage.

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
    Width = 340,
    Height = 154,
    RefreshPlayers = 1,
    ThinkRate = 0.18,
    AttackDistance = 8,
    StopDistance = 5.5,
    RetreatHP = 25,
    ResumeHP = 70,
    MoveRefresh = 0.65,
    MaxTargetDistance = 500,
    AttackInterval = 0.35,
}

local old = PlayerGui:FindFirstChild("PvPAutoBattleCompact")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "PvPAutoBattleCompact"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = PlayerGui

local frame = Instance.new("Frame")
frame.Name = "Main"
frame.Size = UDim2.fromOffset(CONFIG.Width, CONFIG.Height)
frame.Position = UDim2.new(0.5, -CONFIG.Width/2, 0.08, 0)
frame.BackgroundColor3 = Color3.fromRGB(15, 19, 30)
frame.BorderSizePixel = 0
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", frame)
stroke.Color = Color3.fromRGB(50, 145, 255)
stroke.Thickness = 1.4

local function label(parent, text, size, pos, color, font)
    local x = Instance.new("TextLabel")
    x.BackgroundTransparency = 1
    x.Size = size
    x.Position = pos
    x.Text = text
    x.TextColor3 = color or Color3.fromRGB(235, 240, 250)
    x.Font = font or Enum.Font.Gotham
    x.TextSize = 11
    x.TextXAlignment = Enum.TextXAlignment.Left
    x.Parent = parent
    return x
end

local title = label(frame, "PVP  /  AUTO BATTLE", UDim2.fromOffset(220, 22), UDim2.fromOffset(10, 5), Color3.fromRGB(105, 190, 255), Enum.Font.GothamBold)
title.TextSize = 12
local status = label(frame, "● IDLE", UDim2.fromOffset(90, 20), UDim2.fromOffset(240, 6), Color3.fromRGB(255, 196, 85), Enum.Font.GothamBold)
status.TextXAlignment = Enum.TextXAlignment.Right

local targetButton = Instance.new("TextButton")
targetButton.Size = UDim2.fromOffset(205, 27)
targetButton.Position = UDim2.fromOffset(10, 32)
targetButton.BackgroundColor3 = Color3.fromRGB(28, 37, 55)
targetButton.TextColor3 = Color3.fromRGB(240, 245, 255)
targetButton.Font = Enum.Font.Gotham
targetButton.TextSize = 10
targetButton.Text = "CHỌN NGƯỜI CHƠI  ▼"
targetButton.Parent = frame
Instance.new("UICorner", targetButton).CornerRadius = UDim.new(0, 6)

local autoButton = Instance.new("TextButton")
autoButton.Size = UDim2.fromOffset(105, 27)
autoButton.Position = UDim2.fromOffset(225, 32)
autoButton.BackgroundColor3 = Color3.fromRGB(20, 115, 85)
autoButton.TextColor3 = Color3.new(1,1,1)
autoButton.Font = Enum.Font.GothamBold
autoButton.TextSize = 10
autoButton.Text = "AUTO: OFF"
autoButton.Parent = frame
Instance.new("UICorner", autoButton).CornerRadius = UDim.new(0, 6)

local info = label(frame, "Mục tiêu: —     HP: —     Khoảng cách: —", UDim2.fromOffset(320, 18), UDim2.fromOffset(10, 65), Color3.fromRGB(190, 202, 220))
local weaponInfo = label(frame, "Vũ khí: —     Damage/Range: đọc Attribute nếu có", UDim2.fromOffset(320, 17), UDim2.fromOffset(10, 83), Color3.fromRGB(145, 160, 183))
weaponInfo.TextSize = 9

local retreatLabel = label(frame, "RÚT LUI HP %", UDim2.fromOffset(85, 18), UDim2.fromOffset(10, 108), Color3.fromRGB(200, 210, 225))
retreatLabel.TextSize = 9
local retreatBox = Instance.new("TextBox")
retreatBox.Size = UDim2.fromOffset(42, 22)
retreatBox.Position = UDim2.fromOffset(95, 105)
retreatBox.BackgroundColor3 = Color3.fromRGB(30, 40, 58)
retreatBox.TextColor3 = Color3.new(1,1,1)
retreatBox.Font = Enum.Font.GothamBold
retreatBox.TextSize = 10
retreatBox.Text = tostring(CONFIG.RetreatHP)
retreatBox.ClearTextOnFocus = false
retreatBox.Parent = frame
Instance.new("UICorner", retreatBox).CornerRadius = UDim.new(0, 5)

local resumeLabel = label(frame, "HỒI ĐÁNH %", UDim2.fromOffset(72, 18), UDim2.fromOffset(150, 108), Color3.fromRGB(200, 210, 225))
resumeLabel.TextSize = 9
local resumeBox = Instance.new("TextBox")
resumeBox.Size = UDim2.fromOffset(42, 22)
resumeBox.Position = UDim2.fromOffset(220, 105)
resumeBox.BackgroundColor3 = Color3.fromRGB(30, 40, 58)
resumeBox.TextColor3 = Color3.new(1,1,1)
resumeBox.Font = Enum.Font.GothamBold
resumeBox.TextSize = 10
resumeBox.Text = tostring(CONFIG.ResumeHP)
resumeBox.ClearTextOnFocus = false
resumeBox.Parent = frame
Instance.new("UICorner", resumeBox).CornerRadius = UDim.new(0, 5)

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.fromOffset(25, 22)
closeButton.Position = UDim2.fromOffset(305, 5)
closeButton.BackgroundColor3 = Color3.fromRGB(110, 38, 48)
closeButton.Text = "×"
closeButton.TextColor3 = Color3.new(1,1,1)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.Parent = frame
Instance.new("UICorner", closeButton).CornerRadius = UDim.new(0, 5)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.fromOffset(205, 105)
list.Position = UDim2.fromOffset(10, 62)
list.BackgroundColor3 = Color3.fromRGB(22, 29, 43)
list.BorderSizePixel = 0
list.ScrollBarThickness = 3
list.Visible = false
list.CanvasSize = UDim2.new()
list.Parent = frame
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 6)
local layout = Instance.new("UIListLayout", list)
layout.Padding = UDim.new(0, 3)
layout.SortOrder = Enum.SortOrder.LayoutOrder

local selectedPlayer
local running = false
local retreating = false
local lastMove = 0
local lastAttack = 0
local lastPath = 0
local waypoints = nil
local waypointIndex = 2
local destroyed = false

local function getCharacter(player)
    local char = player and player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return char, hum, root end
end

local function getSelf()
    return getCharacter(LocalPlayer)
end

local function getEquippedTool()
    local char = LocalPlayer.Character
    if not char then return end
    for _, item in ipairs(char:GetChildren()) do
        if item:IsA("Tool") then return item end
    end
end

local function updateWeapon()
    local tool = getEquippedTool()
    if not tool then
        weaponInfo.Text = "Vũ khí: Chưa trang bị"
        return
    end
    local damage = tool:GetAttribute("Damage") or tool:GetAttribute("BaseDamage")
    local range = tool:GetAttribute("Range") or tool:GetAttribute("AttackRange")
    weaponInfo.Text = string.format("Vũ khí: %s   DMG: %s   RANGE: %s", tool.Name, tostring(damage or "?"), tostring(range or "?"))
end

local function setTarget(player)
    selectedPlayer = player
    targetButton.Text = player and ("MỤC TIÊU: " .. player.DisplayName) or "CHỌN NGƯỜI CHƠI  ▼"
    list.Visible = false
    waypoints = nil
end

targetButton.MouseButton1Click:Connect(function()
    list.Visible = not list.Visible
end)

local function rebuildList()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local count = 0
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            count += 1
            local button = Instance.new("TextButton")
            button.Size = UDim2.new(1, -6, 0, 23)
            button.BackgroundColor3 = Color3.fromRGB(34, 45, 65)
            button.TextColor3 = Color3.fromRGB(235, 240, 250)
            button.Font = Enum.Font.Gotham
            button.TextSize = 10
            button.Text = player.DisplayName .. "  (@" .. player.Name .. ")"
            button.LayoutOrder = count
            button.Parent = list
            Instance.new("UICorner", button).CornerRadius = UDim.new(0, 4)
            button.MouseButton1Click:Connect(function() setTarget(player) end)
        end
    end
    list.CanvasSize = UDim2.fromOffset(0, count * 26)
end

Players.PlayerAdded:Connect(rebuildList)
Players.PlayerRemoving:Connect(function(player)
    if selectedPlayer == player then setTarget(nil) end
    task.defer(rebuildList)
end)
rebuildList()

autoButton.MouseButton1Click:Connect(function()
    running = not running
    autoButton.Text = running and "AUTO: ON" or "AUTO: OFF"
    autoButton.BackgroundColor3 = running and Color3.fromRGB(20, 145, 95) or Color3.fromRGB(20, 90, 75)
    status.Text = running and "● ACTIVE" or "● IDLE"
end)

local function parsePercent(box, fallback)
    local n = tonumber(box.Text)
    if not n then n = fallback end
    n = math.clamp(n, 1, 99)
    box.Text = tostring(math.floor(n))
    return n
end

local function computePath(destination)
    local char, hum, root = getSelf()
    if not root then return false end
    local path = PathfindingService:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 5})
    local ok = pcall(function() path:ComputeAsync(root.Position, destination) end)
    if ok and path.Status == Enum.PathStatus.Success then
        waypoints = path:GetWaypoints()
        waypointIndex = 2
        lastPath = os.clock()
        return true
    end
    waypoints = nil
    lastPath = os.clock()
    hum:MoveTo(destination)
    return false
end

local function moveToward(targetRoot)
    local char, hum, root = getSelf()
    if not root or not hum then return end
    local offset = root.Position - targetRoot.Position
    local distance = offset.Magnitude
    if distance <= CONFIG.StopDistance then
        hum:MoveTo(root.Position)
        return
    end
    local destination = targetRoot.Position + offset.Unit * CONFIG.StopDistance
    if os.clock() - lastPath >= CONFIG.MoveRefresh then
        computePath(destination)
    end
    if waypoints and waypoints[waypointIndex] then
        local waypoint = waypoints[waypointIndex]
        if waypoint.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
        hum:MoveTo(waypoint.Position)
        if (root.Position - waypoint.Position).Magnitude < 3 then waypointIndex += 1 end
    else
        hum:MoveTo(destination)
    end
end

local function retreatFrom(targetRoot)
    local char, hum, root = getSelf()
    if not root or not hum then return end
    local away = root.Position - targetRoot.Position
    if away.Magnitude < 0.1 then away = -root.CFrame.LookVector end
    local destination = root.Position + away.Unit * 22
    hum:MoveTo(destination)
end

local function attack()
    if os.clock() - lastAttack < CONFIG.AttackInterval then return end
    local tool = getEquippedTool()
    if tool then
        lastAttack = os.clock()
        pcall(function() tool:Activate() end)
    end
end

local function dragify(obj)
    local dragging, dragInput, dragStart, startPos
    obj.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    obj.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end
dragify(title)

closeButton.MouseButton1Click:Connect(function()
    destroyed = true
    running = false
    gui:Destroy()
end)

local accumulator = 0
RunService.Heartbeat:Connect(function(dt)
    if destroyed or not gui.Parent then return end
    accumulator += dt
    if accumulator < CONFIG.ThinkRate then return end
    accumulator = 0
    updateWeapon()
    if not running then return end

    local myChar, myHum, myRoot = getSelf()
    local targetChar, targetHum, targetRoot = getCharacter(selectedPlayer)
    if not myHum or not myRoot then status.Text = "● RESPAWN" return end
    if not targetChar or not targetHum or not targetRoot then
        status.Text = "● TARGET LOST"
        info.Text = "Mục tiêu không tồn tại hoặc đã bị hạ"
        return
    end

    local distance = (targetRoot.Position - myRoot.Position).Magnitude
    local hpPercent = (myHum.Health / math.max(myHum.MaxHealth, 1)) * 100
    local retreatAt = parsePercent(retreatBox, CONFIG.RetreatHP)
    local resumeAt = parsePercent(resumeBox, CONFIG.ResumeHP)
    if resumeAt <= retreatAt then resumeAt = math.min(99, retreatAt + 10); resumeBox.Text = tostring(resumeAt) end

    if hpPercent <= retreatAt then retreating = true end
    if hpPercent >= resumeAt then retreating = false end

    info.Text = string.format("%s  |  HP %.0f%%  |  %.1f studs", selectedPlayer.DisplayName, hpPercent, distance)
    if retreating then
        status.Text = "● RETREAT / HEAL"
        retreatFrom(targetRoot)
        return
    end

    if distance > CONFIG.MaxTargetDistance then
        status.Text = "● TOO FAR"
        return
    end

    status.Text = "● ENGAGING"
    if distance > CONFIG.AttackDistance then
        moveToward(targetRoot)
    else
        local lookAt = Vector3.new(targetRoot.Position.X, myRoot.Position.Y, targetRoot.Position.Z)
        myRoot.CFrame = CFrame.lookAt(myRoot.Position, lookAt)
        myHum:Move(Vector3.zero, false)
        attack()
    end
end)
