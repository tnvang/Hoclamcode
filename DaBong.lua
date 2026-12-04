local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local State = {
    AutoReceive = false,
    ReceiveRange = 14,
    AutoMove = false,
    MoveSpeed = 120,
    AutoSlide = false,
    SlideRange = 9,
    ShotControl = false,
    SteerTime = 1.2,
    SteerStrength = 6,
    SteerMode = "camera",
    Keeper = false,
    KeeperRange = 70,
    KeeperSpeed = 90,
}

local Alive = true
local connections = {}
local hooks = {
    SlideArgs = nil,
    ShotAt = 0,
    Keeper = {},
}
local Remotes = nil
local Toggles = {}
local setStatus = function() end

local function track(connection)
    table.insert(connections, connection)
    return connection
end

task.spawn(function()
    local ok, folder = pcall(function()
        return ReplicatedStorage:WaitForChild("Packages", 10)
            :WaitForChild("Knit", 10)
            :WaitForChild("Services", 10)
            :WaitForChild("BallService", 10)
            :WaitForChild("RE", 10)
    end)
    if ok then
        Remotes = folder
    end
end)

local function remote(name)
    return Remotes and Remotes:FindFirstChild(name)
end

local function getRoot(model)
    return model and model:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid(model)
    return model and model:FindFirstChildOfClass("Humanoid")
end

local function looseBall()
    local ball = Workspace:FindFirstChild("Football")
    if ball and ball:IsA("BasePart") then
        return ball
    end
    return nil
end

local function holdsBall(model)
    return model ~= nil and model:FindFirstChild("PlrFootball") ~= nil
end

local function teamOf(target)
    if target.Team then
        return target.Team.Name
    end
    local value = target:GetAttribute("Team") or target:GetAttribute("TeamName")
    if value then
        return tostring(value)
    end
    local character = target.Character
    if character then
        local fromCharacter = character:GetAttribute("Team")
        if fromCharacter then
            return tostring(fromCharacter)
        end
        local values = character:FindFirstChild("Values")
        local teamValue = values and values:FindFirstChild("Team")
        if teamValue and teamValue.Value ~= nil then
            return tostring(teamValue.Value)
        end
    end
    return nil
end

local function isOpponent(other)
    if other == player then
        return false
    end
    local mine = teamOf(player)
    local theirs = teamOf(other)
    if mine and theirs then
        return mine ~= theirs
    end
    return true
end

local goalCache = { time = 0, list = {} }

local function goalPositions()
    if os.clock() - goalCache.time < 2 then
        return goalCache.list
    end
    local list = {}
    local folder = Workspace:FindFirstChild("Goals")
    if folder then
        for _, child in ipairs(folder:GetChildren()) do
            if child:IsA("Model") then
                table.insert(list, child:GetPivot().Position)
            elseif child:IsA("BasePart") then
                table.insert(list, child.Position)
            end
        end
    end
    goalCache.time = os.clock()
    goalCache.list = list
    return list
end

local function nearestGoal(position)
    local best, bestDistance = nil, math.huge
    for _, goal in ipairs(goalPositions()) do
        local distance = (goal - position).Magnitude
        if distance < bestDistance then
            best, bestDistance = goal, distance
        end
    end
    return best
end

local function touchBall(character, ball)
    if not firetouchinterest then
        return
    end
    for _, name in ipairs({ "HumanoidRootPart", "Hitbox", "DiveHitbox", "Right Leg", "Left Leg", "Right Arm", "Left Arm" }) do
        local part = character:FindFirstChild(name)
        if part and part:IsA("BasePart") then
            pcall(function()
                firetouchinterest(part, ball, 0)
                firetouchinterest(part, ball, 1)
            end)
        end
    end
end

local keeperWords = { "dive", "catch", "save", "keeper", "gk", "grab" }

local function installHook()
    if not (hookmetamethod and getnamecallmethod) then
        return false
    end
    local original
    local handler = function(self, ...)
        if Alive and getnamecallmethod() == "FireServer" and typeof(self) == "Instance"
            and not (checkcaller and checkcaller()) then
            local name = self.Name
            if name == "Slide" then
                hooks.SlideArgs = table.pack(...)
            elseif name == "Shoot" then
                hooks.ShotAt = os.clock()
            elseif Remotes and self.Parent == Remotes then
                local lowered = name:lower()
                for _, word in ipairs(keeperWords) do
                    if lowered:find(word, 1, true) then
                        hooks.Keeper[self] = table.pack(...)
                        break
                    end
                end
            end
        end
        return original(self, ...)
    end
    local ok = pcall(function()
        original = hookmetamethod(game, "__namecall", newcclosure and newcclosure(handler) or handler)
    end)
    return ok
end

local hookOk = installHook()

local function Phan1_TuNhanBong()
    local last = 0
    return function(now)
        if not State.AutoReceive or now - last < 0.12 then
            return
        end
        local character = player.Character
        local root = getRoot(character)
        local ball = looseBall()
        if not (character and root and ball) or holdsBall(character) then
            return
        end
        local offset = ball.Position - root.Position
        if offset.Magnitude > State.ReceiveRange then
            return
        end
        last = now
        touchBall(character, ball)
        local flat = Vector3.new(offset.X, 0, offset.Z)
        if flat.Magnitude > 2 then
            root.CFrame = root.CFrame + flat.Unit * math.min(flat.Magnitude - 1.5, 3)
        end
    end
end

local function Phan2_DiChuyenToiBong()
    return function(dt)
        if not State.AutoMove then
            return
        end
        local finish = function(message)
            State.AutoMove = false
            if Toggles.AutoMove then
                Toggles.AutoMove.Set(false)
            end
            setStatus(message)
        end
        local character = player.Character
        local root = getRoot(character)
        if not root then
            return
        end
        if holdsBall(character) then
            finish("Đã có bóng, tự tắt di chuyển")
            return
        end
        local ball = looseBall()
        if not ball or ball.Position.Y > 500 then
            finish("Bóng chưa vào sân, tự tắt")
            return
        end
        local target = Vector3.new(ball.Position.X, root.Position.Y, ball.Position.Z)
        local delta = target - root.Position
        local distance = delta.Magnitude
        if distance <= 3.5 then
            finish("Đã tới bóng, tự tắt di chuyển")
            return
        end
        local step = math.min(distance, State.MoveSpeed * dt)
        local nextPosition = root.Position + delta.Unit * step
        root.CFrame = CFrame.lookAt(nextPosition, Vector3.new(target.X, nextPosition.Y, target.Z))
        root.AssemblyLinearVelocity = Vector3.zero
    end
end

local function Phan3_TuDongTruot()
    local last = 0
    return function(now)
        if not State.AutoSlide or now - last < 1.2 then
            return
        end
        local character = player.Character
        local root = getRoot(character)
        if not root or holdsBall(character) then
            return
        end
        for _, other in ipairs(Players:GetPlayers()) do
            local otherCharacter = other.Character
            if isOpponent(other) and otherCharacter and holdsBall(otherCharacter) then
                local otherRoot = getRoot(otherCharacter)
                if otherRoot and (otherRoot.Position - root.Position).Magnitude <= State.SlideRange then
                    local slide = remote("Slide")
                    if slide then
                        root.CFrame = CFrame.lookAt(root.Position, Vector3.new(otherRoot.Position.X, root.Position.Y, otherRoot.Position.Z))
                        local args = hooks.SlideArgs or table.pack(nil, "6bbce2fbea914035a245c936db531774")
                        slide:FireServer(table.unpack(args, 1, args.n))
                        last = now
                        setStatus("Đã trượt giành bóng từ " .. other.Name)
                    end
                    return
                end
            end
        end
    end
end

local function Phan4_DieuKhienBongKhiSut()
    local wasHolding = false
    local shotGoal = nil
    local lastShot = 0
    return function(dt, now)
        local holding = holdsBall(player.Character)
        if wasHolding and not holding and now - hooks.ShotAt > 0.5 then
            hooks.ShotAt = now
        end
        wasHolding = holding
        if hooks.ShotAt ~= lastShot then
            lastShot = hooks.ShotAt
            local ball = looseBall()
            shotGoal = ball and nearestGoal(ball.Position) or nil
        end
        if not State.ShotControl or now - hooks.ShotAt > State.SteerTime then
            return
        end
        local ball = looseBall()
        if not ball then
            return
        end
        local velocity = ball.AssemblyLinearVelocity
        local flat = Vector3.new(velocity.X, 0, velocity.Z)
        if flat.Magnitude < 8 then
            return
        end
        local want
        if State.SteerMode == "goal" and shotGoal then
            local toGoal = Vector3.new(shotGoal.X - ball.Position.X, 0, shotGoal.Z - ball.Position.Z)
            if toGoal.Magnitude > 1 then
                want = toGoal.Unit
            end
        end
        if not want then
            local look = camera.CFrame.LookVector
            local flatLook = Vector3.new(look.X, 0, look.Z)
            if flatLook.Magnitude < 0.05 then
                return
            end
            want = flatLook.Unit
        end
        local blend = math.clamp(State.SteerStrength * dt, 0, 1)
        local blended = flat.Unit:Lerp(want, blend)
        if blended.Magnitude < 0.01 then
            return
        end
        ball.AssemblyLinearVelocity = blended.Unit * flat.Magnitude + Vector3.new(0, velocity.Y, 0)
    end
end

local function Phan5_ThuMonTuBat()
    local lastCatch = 0
    return function(dt, now)
        if not State.Keeper then
            return
        end
        local character = player.Character
        local root = getRoot(character)
        local ball = looseBall()
        if not (character and root and ball) or holdsBall(character) then
            return
        end
        local goal = nearestGoal(root.Position)
        if not goal then
            return
        end
        if (ball.Position - goal).Magnitude > State.KeeperRange then
            return
        end
        local velocity = ball.AssemblyLinearVelocity
        local speed = velocity.Magnitude
        if speed < 15 then
            return
        end
        local toGoal = goal - ball.Position
        if toGoal:Dot(velocity.Unit) <= 0 then
            return
        end
        local travel = math.clamp(toGoal:Dot(velocity.Unit) / speed, 0, 1.5)
        local intercept = ball.Position + velocity * travel
        local offset = Vector3.new(intercept.X - goal.X, 0, intercept.Z - goal.Z)
        if offset.Magnitude > 22 then
            offset = offset.Unit * 22
        end
        local target = Vector3.new(goal.X + offset.X, root.Position.Y, goal.Z + offset.Z)
        local delta = target - root.Position
        if delta.Magnitude > 1 then
            local step = math.min(delta.Magnitude, State.KeeperSpeed * dt)
            local nextPosition = root.Position + delta.Unit * step
            root.CFrame = CFrame.lookAt(nextPosition, Vector3.new(ball.Position.X, nextPosition.Y, ball.Position.Z))
            root.AssemblyLinearVelocity = Vector3.zero
        end
        if (ball.Position - root.Position).Magnitude < 18 and now - lastCatch > 0.6 then
            lastCatch = now
            local humanoid = getHumanoid(character)
            if humanoid and ball.Position.Y > root.Position.Y + 3 then
                humanoid.Jump = true
            end
            touchBall(character, ball)
            for keeperRemote, args in pairs(hooks.Keeper) do
                pcall(function()
                    keeperRemote:FireServer(table.unpack(args, 1, args.n))
                end)
            end
            setStatus("Thủ môn: đang bắt bóng")
        end
    end
end

local parts = {
    Phan1_TuNhanBong(),
    Phan2_DiChuyenToiBong(),
    Phan3_TuDongTruot(),
    Phan4_DieuKhienBongKhiSut(),
    Phan5_ThuMonTuBat(),
}

track(RunService.Heartbeat:Connect(function(dt)
    if not Alive then
        return
    end
    local now = os.clock()
    pcall(parts[1], now)
    pcall(parts[2], dt)
    pcall(parts[3], now)
    pcall(parts[4], dt, now)
    pcall(parts[5], dt, now)
end))

local Theme = {
    window = Color3.fromRGB(22, 27, 36),
    card = Color3.fromRGB(34, 41, 54),
    accent = Color3.fromRGB(46, 160, 110),
    off = Color3.fromRGB(78, 86, 102),
    text = Color3.fromRGB(235, 240, 245),
    sub = Color3.fromRGB(150, 160, 175),
}

local function round(object, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 8)
    corner.Parent = object
end

local gui = Instance.new("ScreenGui")
gui.Name = "DaBongHub"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
pcall(function()
    if syn and syn.protect_gui then
        syn.protect_gui(gui)
    end
end)
local okParent = pcall(function()
    gui.Parent = (gethui and gethui()) or CoreGui
end)
if not okParent or not gui.Parent then
    gui.Parent = player:WaitForChild("PlayerGui")
end

local window = Instance.new("Frame")
window.Size = UDim2.fromOffset(320, 360)
window.Position = UDim2.new(0, 16, 0, 60)
window.BackgroundColor3 = Theme.window
window.BorderSizePixel = 0
window.Parent = gui
round(window, 12)

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 36)
titleBar.BackgroundTransparency = 1
titleBar.Parent = window

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.Position = UDim2.new(0, 12, 0, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Theme.text
title.Text = "Đá Bóng Hub"
title.Parent = titleBar

local function headerButton(text, offset)
    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(30, 26)
    button.Position = UDim2.new(1, offset, 0, 5)
    button.BackgroundColor3 = Theme.card
    button.BorderSizePixel = 0
    button.Font = Enum.Font.GothamBold
    button.TextSize = 16
    button.TextColor3 = Theme.text
    button.Text = text
    button.Parent = titleBar
    round(button, 6)
    return button
end

local minimize = headerButton("-", -70)
local close = headerButton("x", -36)

local dragging, dragStart, startPosition = false, nil, nil
track(titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = window.Position
    end
end))
track(UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        window.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end))
track(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end))

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -16, 0, 30)
tabBar.Position = UDim2.new(0, 8, 0, 38)
tabBar.BackgroundTransparency = 1
tabBar.Parent = window

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 4)
tabLayout.Parent = tabBar

local body = Instance.new("Frame")
body.Size = UDim2.new(1, -16, 1, -104)
body.Position = UDim2.new(0, 8, 0, 74)
body.BackgroundTransparency = 1
body.ClipsDescendants = true
body.Parent = window

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 22)
statusLabel.Position = UDim2.new(0, 8, 1, -26)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextColor3 = Theme.sub
statusLabel.Text = hookOk and "Sẵn sàng" or "Executor không hỗ trợ hook, một số tính năng bị giới hạn"
statusLabel.Parent = window

setStatus = function(text)
    statusLabel.Text = text
end

minimize.MouseButton1Click:Connect(function()
    local hidden = not body.Visible
    body.Visible = hidden
    tabBar.Visible = hidden
    statusLabel.Visible = hidden
    window.Size = hidden and UDim2.fromOffset(320, 360) or UDim2.fromOffset(320, 36)
end)

close.MouseButton1Click:Connect(function()
    Alive = false
    for key in pairs(State) do
        if type(State[key]) == "boolean" then
            State[key] = false
        end
    end
    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
    gui:Destroy()
end)

local pages, tabButtons = {}, {}

local function newPage(name, label)
    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.CanvasSize = UDim2.new()
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = body
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.Parent = page
    pages[name] = page

    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0.2, -4, 1, 0)
    button.BackgroundColor3 = Theme.card
    button.BorderSizePixel = 0
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.TextColor3 = Theme.text
    button.Text = label
    button.Parent = tabBar
    round(button, 6)
    tabButtons[name] = button
    button.MouseButton1Click:Connect(function()
        for key, other in pairs(pages) do
            other.Visible = key == name
            tabButtons[key].BackgroundColor3 = key == name and Theme.accent or Theme.card
        end
    end)
    return page
end

local function addToggle(page, text, key)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, -6, 0, 38)
    holder.BackgroundColor3 = Theme.card
    holder.BorderSizePixel = 0
    holder.Parent = page
    round(holder)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -80, 1, 0)
    label.Position = UDim2.new(0, 10, 0, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextColor3 = Theme.text
    label.Text = text
    label.Parent = holder

    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(56, 24)
    button.Position = UDim2.new(1, -66, 0.5, -12)
    button.BorderSizePixel = 0
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.TextColor3 = Theme.text
    button.Parent = holder
    round(button, 12)

    local function set(value)
        State[key] = value
        button.Text = value and "BẬT" or "TẮT"
        button.BackgroundColor3 = value and Theme.accent or Theme.off
    end
    set(State[key])
    button.MouseButton1Click:Connect(function()
        set(not State[key])
    end)
    Toggles[key] = { Set = set }
end

local function addSlider(page, text, key, minValue, maxValue, unit)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, -6, 0, 50)
    holder.BackgroundColor3 = Theme.card
    holder.BorderSizePixel = 0
    holder.Parent = page
    round(holder)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -20, 0, 22)
    label.Position = UDim2.new(0, 10, 0, 4)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextColor3 = Theme.text
    label.Parent = holder

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 0, 36)
    bar.BackgroundColor3 = Theme.off
    bar.BorderSizePixel = 0
    bar.Parent = holder
    round(bar, 3)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = Theme.accent
    fill.BorderSizePixel = 0
    fill.Parent = bar
    round(fill, 3)

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 0, 26)
    hit.Position = UDim2.new(0, 0, 0, 24)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Parent = holder

    local function render()
        local ratio = (State[key] - minValue) / (maxValue - minValue)
        fill.Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 1, 0)
        label.Text = text .. ": " .. tostring(State[key]) .. unit
    end
    render()

    local active = false
    local function apply(x)
        local ratio = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        State[key] = math.floor((minValue + (maxValue - minValue) * ratio) * 10 + 0.5) / 10
        render()
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            active = true
            apply(input.Position.X)
        end
    end)
    track(UserInputService.InputChanged:Connect(function(input)
        if active and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            apply(input.Position.X)
        end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            active = false
        end
    end))
end

local function addButton(page, text, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, -6, 0, 38)
    button.BackgroundColor3 = Theme.card
    button.BorderSizePixel = 0
    button.Font = Enum.Font.GothamMedium
    button.TextSize = 13
    button.TextColor3 = Theme.text
    button.Text = text
    button.Parent = page
    round(button)
    button.MouseButton1Click:Connect(function()
        callback(button)
    end)
    return button
end

local function addNote(page, text)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -6, 0, 32)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.Gotham
    label.TextSize = 11
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    label.TextColor3 = Theme.sub
    label.Text = text
    label.Parent = page
end

local page1 = newPage("nhan", "1. Nhận")
addToggle(page1, "Tự nhận bóng", "AutoReceive")
addSlider(page1, "Tầm nhận bóng", "ReceiveRange", 6, 30, " stud")
addNote(page1, "Bóng lại gần trong tầm thì tự chạm bóng để có được bóng.")

local page2 = newPage("chay", "2. Chạy")
addToggle(page2, "Tự chạy tới bóng", "AutoMove")
addSlider(page2, "Tốc độ chạy", "MoveSpeed", 40, 250, " stud/s")
addNote(page2, "Chạy nhanh tới bóng, tới nơi hoặc có bóng thì tự tắt.")

local page3 = newPage("truot", "3. Trượt")
addToggle(page3, "Tự trượt giành bóng", "AutoSlide")
addSlider(page3, "Tầm trượt", "SlideRange", 4, 20, " stud")
addNote(page3, "Đối thủ giữ bóng vào tầm thì tự quay mặt và trượt. Trượt tay 1 lần để script học mã Slide.")

local page4 = newPage("sut", "4. Sút")
addToggle(page4, "Điều khiển bóng khi sút", "ShotControl")
addSlider(page4, "Thời gian điều khiển", "SteerTime", 0.3, 3, " s")
addSlider(page4, "Độ bẻ bóng", "SteerStrength", 1, 15, "")
addButton(page4, "Chế độ: theo camera", function(button)
    State.SteerMode = State.SteerMode == "camera" and "goal" or "camera"
    button.Text = State.SteerMode == "camera" and "Chế độ: theo camera" or "Chế độ: tự ngắm vào gôn"
end)

local page5 = newPage("thumon", "5. Thủ môn")
addToggle(page5, "Thủ môn tự bắt bóng", "Keeper")
addSlider(page5, "Tầm phản ứng", "KeeperRange", 30, 150, " stud")
addSlider(page5, "Tốc độ di chuyển", "KeeperSpeed", 40, 200, " stud/s")
addNote(page5, "Bắt bóng thủ công 1 lần để script học thao tác bắt và tự lặp lại.")

tabButtons.nhan.BackgroundColor3 = Theme.accent
pages.nhan.Visible = true
