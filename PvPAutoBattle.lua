local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
    DefaultAttackRange = 9,
    DefaultCooldown = 0.65,
    PathRefresh = 0.85,
    TargetRefresh = 1.5,
    DodgeInterval = 1.15,
    DodgeDistance = 5,
    RetreatDistance = 26,
    OrbitDistance = 4.5,
    JumpInterval = 1.4,
}

local COLORS = {
    Background = Color3.fromRGB(12, 17, 29),
    Panel = Color3.fromRGB(21, 29, 45),
    Panel2 = Color3.fromRGB(29, 41, 61),
    Blue = Color3.fromRGB(56, 166, 255),
    Gold = Color3.fromRGB(244, 197, 91),
    Text = Color3.fromRGB(237, 243, 252),
    Muted = Color3.fromRGB(148, 164, 187),
    Green = Color3.fromRGB(83, 213, 148),
    Red = Color3.fromRGB(255, 105, 105),
    Orange = Color3.fromRGB(255, 174, 82),
}

local state = {
    Enabled = false,
    SelectedTarget = nil,
    Retreating = false,
    RetreatHP = 25,
    RecoverHP = 70,
    DefaultRange = CONFIG.DefaultAttackRange,
    LastAttack = 0,
    LastPath = 0,
    LastDodge = 0,
    LastJump = 0,
    DodgeSide = 1,
    LastListRefresh = 0,
    LastStatusRefresh = 0,
    LastHealth = nil,
    PathBusy = false,
    PathToken = 0,
    Destroyed = false,
}

local connections = {}
local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function addCorner(parent, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 9)}, parent)
end

local function addStroke(parent, color, thickness)
    make("UIStroke", {
        Color = color or COLORS.Blue,
        Thickness = thickness or 1,
        Transparency = 0.12,
    }, parent)
end

local function makeLabel(parent, text, size, position, textSize, color)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = position,
        Font = Enum.Font.Gotham,
        Text = text or "",
        TextSize = textSize or 11,
        TextColor3 = color or COLORS.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true,
    }, parent)
end

local previous = PlayerGui:FindFirstChild("PvPAutoBattleClient")
if previous then
    previous:Destroy()
end

local gui = make("ScreenGui", {
    Name = "PvPAutoBattleClient",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)

local main = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(342, 548),
    Position = UDim2.new(0.5, -171, 0.5, -274),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
}, gui)
addCorner(main, 14)
addStroke(main, COLORS.Blue, 1.5)

local header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
}, main)
addCorner(header, 14)
local title = makeLabel(header, "PVP AUTO BATTLE  /  PLAYER CLIENT", UDim2.new(1, -54, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.Gold)
title.Font = Enum.Font.GothamBold

local closeButton = make("TextButton", {
    Name = "Close",
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -36, 0, 7),
    BackgroundColor3 = Color3.fromRGB(126, 48, 60),
    Text = "×",
    TextColor3 = COLORS.Text,
    TextSize = 20,
    Font = Enum.Font.GothamBold,
    BorderSizePixel = 0,
}, header)
addCorner(closeButton, 8)

local dragging = false
local dragInput
local dragStart
local startPosition
connect(header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
connect(header.InputChanged, function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
connect(UserInputService.InputChanged, function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

local statusCard = make("Frame", {
    Size = UDim2.new(1, -20, 0, 62),
    Position = UDim2.fromOffset(10, 51),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
}, main)
addCorner(statusCard, 9)
local selfHP = makeLabel(statusCard, "HP của bạn: --", UDim2.new(1, -16, 0, 20), UDim2.fromOffset(8, 5), 12, COLORS.Text)
selfHP.Font = Enum.Font.GothamSemibold
local targetStatus = makeLabel(statusCard, "Mục tiêu: chưa chọn", UDim2.new(1, -16, 0, 17), UDim2.fromOffset(8, 25), 10, COLORS.Muted)
local statusText = makeLabel(statusCard, "Trạng thái: đang chờ", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(8, 42), 10, COLORS.Orange)

local thresholdTitle = makeLabel(main, "RÚT LUI KHI HP THẤP  ·  HỒI ĐỦ RỒI TIẾP TỤC", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(11, 118), 9, COLORS.Gold)
thresholdTitle.Font = Enum.Font.GothamBold

local retreatBox = make("TextBox", {
    Size = UDim2.fromOffset(70, 27),
    Position = UDim2.fromOffset(12, 139),
    BackgroundColor3 = COLORS.Panel2,
    Text = "25",
    PlaceholderText = "HP rút %",
    TextColor3 = COLORS.Text,
    PlaceholderColor3 = COLORS.Muted,
    Font = Enum.Font.GothamSemibold,
    TextSize = 11,
    ClearTextOnFocus = false,
    BorderSizePixel = 0,
}, main)
addCorner(retreatBox, 7)
local recoverBox = make("TextBox", {
    Size = UDim2.fromOffset(70, 27),
    Position = UDim2.fromOffset(91, 139),
    BackgroundColor3 = COLORS.Panel2,
    Text = "70",
    PlaceholderText = "HP hồi %",
    TextColor3 = COLORS.Text,
    PlaceholderColor3 = COLORS.Muted,
    Font = Enum.Font.GothamSemibold,
    TextSize = 11,
    ClearTextOnFocus = false,
    BorderSizePixel = 0,
}, main)
addCorner(recoverBox, 7)
local applyHP = make("TextButton", {
    Size = UDim2.fromOffset(88, 27),
    Position = UDim2.fromOffset(170, 139),
    BackgroundColor3 = Color3.fromRGB(35, 103, 148),
    Text = "ÁP DỤNG HP",
    TextColor3 = COLORS.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    BorderSizePixel = 0,
}, main)
addCorner(applyHP, 7)
local hpHelp = makeLabel(main, "Rút lui ở ngưỡng thấp; chỉ tiếp tục khi HP đạt ngưỡng hồi.", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(12, 167), 9, COLORS.Muted)

local searchBox = make("TextBox", {
    Size = UDim2.new(1, -20, 0, 28),
    Position = UDim2.fromOffset(10, 190),
    BackgroundColor3 = COLORS.Panel,
    Text = "",
    PlaceholderText = "Tìm người chơi theo tên...",
    PlaceholderColor3 = COLORS.Muted,
    TextColor3 = COLORS.Text,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
    BorderSizePixel = 0,
}, main)
addCorner(searchBox, 8)

local listTitle = makeLabel(main, "NGƯỜI CHƠI  ·  CHẠM ĐỂ CHỌN MỤC TIÊU", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(11, 220), 9, COLORS.Gold)
listTitle.Font = Enum.Font.GothamBold
local playerList = make("ScrollingFrame", {
    Name = "PlayerList",
    Size = UDim2.new(1, -20, 0, 112),
    Position = UDim2.fromOffset(10, 242),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = COLORS.Blue,
    CanvasSize = UDim2.new(),
}, main)
addCorner(playerList, 8)
local playerLayout = make("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, playerList)
make("UIPadding", {
    PaddingTop = UDim.new(0, 5),
    PaddingBottom = UDim.new(0, 5),
    PaddingLeft = UDim.new(0, 5),
    PaddingRight = UDim.new(0, 5),
}, playerList)

local selectedCard = make("Frame", {
    Size = UDim2.new(1, -20, 0, 46),
    Position = UDim2.fromOffset(10, 360),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
}, main)
addCorner(selectedCard, 8)
local selectedTitle = makeLabel(selectedCard, "Mục tiêu: chưa chọn", UDim2.new(1, -14, 0, 20), UDim2.fromOffset(8, 3), 10, COLORS.Gold)
selectedTitle.Font = Enum.Font.GothamSemibold
local selectedDetails = makeLabel(selectedCard, "HP: --  |  Khoảng cách: --", UDim2.new(1, -14, 0, 18), UDim2.fromOffset(8, 24), 9, COLORS.Muted)

local weaponTitle = makeLabel(main, "VŨ KHÍ  ·  TOOL VÀ ATTRIBUTE ĐỌC ĐƯỢC", UDim2.new(1, -110, 0, 18), UDim2.fromOffset(11, 411), 9, COLORS.Gold)
weaponTitle.Font = Enum.Font.GothamBold
local scanButton = make("TextButton", {
    Size = UDim2.fromOffset(86, 23),
    Position = UDim2.new(1, -96, 0, 408),
    BackgroundColor3 = Color3.fromRGB(35, 103, 148),
    Text = "QUÉT TOOL",
    TextColor3 = COLORS.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    BorderSizePixel = 0,
}, main)
addCorner(scanButton, 7)
local weaponInfo = makeLabel(main, "Chưa quét Tool.", UDim2.new(1, -20, 0, 34), UDim2.fromOffset(11, 432), 9, COLORS.Muted)

local startButton = make("TextButton", {
    Size = UDim2.new(0.5, -15, 0, 34),
    Position = UDim2.fromOffset(10, 475),
    BackgroundColor3 = Color3.fromRGB(29, 126, 88),
    Text = "BẬT AUTO PVP",
    TextColor3 = COLORS.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    BorderSizePixel = 0,
}, main)
addCorner(startButton, 8)
local stopButton = make("TextButton", {
    Size = UDim2.new(0.5, -15, 0, 34),
    Position = UDim2.new(0.5, 5, 0, 475),
    BackgroundColor3 = Color3.fromRGB(135, 54, 62),
    Text = "DỪNG",
    TextColor3 = COLORS.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    BorderSizePixel = 0,
}, main)
addCorner(stopButton, 8)
local footer = makeLabel(main, "Client điều khiển di chuyển + Tool:Activate(); server vẫn xác thực sát thương.", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(11, 513), 8, COLORS.Muted)

local function getCharacterInfo(player)
    local character = player and player.Character
    if not character then
        return nil, nil, nil
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    return character, humanoid, root
end

local function getDistance(player)
    local _, _, myRoot = getCharacterInfo(LocalPlayer)
    local _, _, theirRoot = getCharacterInfo(player)
    if myRoot and theirRoot then
        return (myRoot.Position - theirRoot.Position).Magnitude
    end
    return nil
end

local function clearRows(container, layout)
    for _, child in ipairs(container:GetChildren()) do
        if child ~= layout and not child:IsA("UIPadding") then
            child:Destroy()
        end
    end
end

local function setStatus(message, color)
    statusText.Text = "Trạng thái: " .. message
    statusText.TextColor3 = color or COLORS.Muted
end

local function refreshPlayerList()
    if state.Destroyed then return end
    clearRows(playerList, playerLayout)
    local query = string.lower(searchBox.Text or "")
    local order = 0

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local display = player.DisplayName .. "  (@" .. player.Name .. ")"
            local searchable = string.lower(player.DisplayName .. " " .. player.Name)
            if query == "" or string.find(searchable, query, 1, true) then
                order += 1
                local _, humanoid = getCharacterInfo(player)
                local hp = humanoid and math.floor(humanoid.Health + 0.5) or 0
                local maxHP = humanoid and math.floor(humanoid.MaxHealth + 0.5) or 0
                local distance = getDistance(player)
                local suffix = distance and ("  ·  " .. math.floor(distance) .. " st") or ""
                local row = make("TextButton", {
                    Name = "Player_" .. player.UserId,
                    Size = UDim2.new(1, -2, 0, 26),
                    BackgroundColor3 = player == state.SelectedTarget and Color3.fromRGB(39, 83, 119) or COLORS.Panel2,
                    Text = display .. "  ·  HP " .. hp .. "/" .. maxHP .. suffix,
                    TextColor3 = COLORS.Text,
                    Font = Enum.Font.Gotham,
                    TextSize = 9,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BorderSizePixel = 0,
                    LayoutOrder = order,
                }, playerList)
                addCorner(row, 6)
                row.MouseButton1Click:Connect(function()
                    state.SelectedTarget = player
                    selectedTitle.Text = "Mục tiêu: " .. player.DisplayName .. " (@" .. player.Name .. ")"
                    refreshPlayerList()
                end)
            end
        end
    end

    playerList.CanvasSize = UDim2.new(0, 0, 0, playerLayout.AbsoluteContentSize.Y + 10)
    if state.SelectedTarget and state.SelectedTarget.Parent ~= Players then
        state.SelectedTarget = nil
        selectedTitle.Text = "Mục tiêu: người chơi đã rời server"
        selectedDetails.Text = "HP: --  |  Khoảng cách: --"
        if state.Enabled then
            state.Enabled = false
            startButton.Text = "BẬT AUTO PVP"
            setStatus("mục tiêu đã rời server · đã dừng", COLORS.Orange)
        end
    end
end

local function getAllLocalTools()
    local result = {}
    local seen = {}
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local character = LocalPlayer.Character
    for _, container in ipairs({backpack, character}) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and not seen[item] then
                    seen[item] = true
                    table.insert(result, item)
                end
            end
        end
    end
    return result
end

local function getEquippedTool()
    local character = LocalPlayer.Character
    if not character then return nil end
    for _, item in ipairs(character:GetChildren()) do
        if item:IsA("Tool") then
            return item
        end
    end
    return nil
end

local function chooseTool()
    local equipped = getEquippedTool()
    if equipped then return equipped end
    local tools = getAllLocalTools()
    if #tools == 0 then return nil end
    local _, humanoid = getCharacterInfo(LocalPlayer)
    if not humanoid then return nil end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack and tools[1].Parent == backpack then
        pcall(function()
            humanoid:EquipTool(tools[1])
        end)
    end
    return getEquippedTool()
end

local function getToolNumber(tool, names)
    if not tool then return nil end
    for _, name in ipairs(names) do
        local value = tool:GetAttribute(name)
        if typeof(value) == "number" and value > 0 then
            return value
        end
    end
    return nil
end

local function getAttackRange(tool)
    return getToolNumber(tool, {"AttackRange", "Range"}) or state.DefaultRange
end

local function getAttackCooldown(tool)
    return getToolNumber(tool, {"Cooldown", "AttackCooldown", "SwingCooldown"}) or CONFIG.DefaultCooldown
end

local function scanTools()
    local tools = getAllLocalTools()
    if #tools == 0 then
        weaponInfo.Text = "Không tìm thấy Tool trong Backpack/Character."
        return
    end
    local lines = {}
    for _, tool in ipairs(tools) do
        local damage = tool:GetAttribute("Damage")
        local range = getToolNumber(tool, {"AttackRange", "Range"})
        local cooldown = getToolNumber(tool, {"Cooldown", "AttackCooldown", "SwingCooldown"})
        local hitbox = tool:GetAttribute("HitboxSize")
        local details = {
            tool.Name,
            "DMG=" .. (damage ~= nil and tostring(damage) or "?") ,
            "Range=" .. (range and string.format("%.1f", range) or "?") ,
            "CD=" .. (cooldown and string.format("%.2f", cooldown) or "?") ,
            "Hitbox=" .. (hitbox ~= nil and tostring(hitbox) or "?") ,
        }
        table.insert(lines, table.concat(details, "  |  "))
    end
    weaponInfo.Text = table.concat(lines, "\n")
end

local function getCurrentHealthPercent()
    local _, humanoid = getCharacterInfo(LocalPlayer)
    if not humanoid or humanoid.MaxHealth <= 0 then return nil end
    return math.clamp((humanoid.Health / humanoid.MaxHealth) * 100, 0, 100)
end

local function stopMovement()
    local _, humanoid, root = getCharacterInfo(LocalPlayer)
    if humanoid and root then
        humanoid:MoveTo(root.Position)
        humanoid:Move(Vector3.zero, false)
    end
end

local function requestMove(destination, force)
    local _, humanoid, root = getCharacterInfo(LocalPlayer)
    if not humanoid or not root or humanoid.Health <= 0 then return end
    local now = os.clock()
    if state.PathBusy or (not force and now - state.LastPath < CONFIG.PathRefresh) then return end

    state.PathBusy = true
    state.LastPath = now
    state.PathToken += 1
    local token = state.PathToken
    local origin = root.Position

    task.spawn(function()
        local ok, path = pcall(function()
            local newPath = PathfindingService:CreatePath({
                AgentRadius = 2,
                AgentHeight = 5,
                AgentCanJump = true,
                AgentCanClimb = true,
                WaypointSpacing = 5,
            })
            newPath:ComputeAsync(origin, destination)
            return newPath
        end)

        if state.Destroyed or not state.Enabled or token ~= state.PathToken then
            state.PathBusy = false
            return
        end

        local _, currentHumanoid, currentRoot = getCharacterInfo(LocalPlayer)
        if not currentHumanoid or not currentRoot or currentHumanoid.Health <= 0 then
            state.PathBusy = false
            return
        end

        if ok and path and path.Status == Enum.PathStatus.Success then
            local waypoints = path:GetWaypoints()
            local waypoint = waypoints[math.min(2, #waypoints)]
            if waypoint then
                if waypoint.Action == Enum.PathWaypointAction.Jump then
                    currentHumanoid.Jump = true
                end
                currentHumanoid:MoveTo(waypoint.Position)
            end
        else
            currentHumanoid:MoveTo(destination)
        end

        state.PathBusy = false
    end)
end

local function cancelPath()
    state.PathToken += 1
    state.PathBusy = false
end

local function getHorizontalAwayVector(myPosition, targetPosition)
    local direction = Vector3.new(myPosition.X - targetPosition.X, 0, myPosition.Z - targetPosition.Z)
    if direction.Magnitude < 0.05 then
        return Vector3.new(1, 0, 0)
    end
    return direction.Unit
end

local function faceTarget(myRoot, targetRoot)
    local lookAt = Vector3.new(targetRoot.Position.X, myRoot.Position.Y, targetRoot.Position.Z)
    if (lookAt - myRoot.Position).Magnitude > 0.05 then
        myRoot.CFrame = CFrame.lookAt(myRoot.Position, lookAt)
    end
end

local function doRetreat(targetRoot)
    local _, humanoid, root = getCharacterInfo(LocalPlayer)
    if not humanoid or not root then return end
    local away
    if targetRoot then
        away = getHorizontalAwayVector(root.Position, targetRoot.Position)
    else
        away = Vector3.new(-root.CFrame.LookVector.X, 0, -root.CFrame.LookVector.Z)
        if away.Magnitude < 0.05 then away = Vector3.new(1, 0, 0) end
        away = away.Unit
    end
    requestMove(root.Position + away * CONFIG.RetreatDistance, false)
    if os.clock() - state.LastJump >= CONFIG.JumpInterval then
        state.LastJump = os.clock()
        humanoid.Jump = true
    end
end

local function doApproach(targetRoot, distance, attackRange)
    local _, humanoid, root = getCharacterInfo(LocalPlayer)
    if not humanoid or not root then return end

    if distance > math.max(4, attackRange - 1.5) then
        local desired = targetRoot.Position
        if os.clock() - state.LastDodge >= CONFIG.DodgeInterval then
            state.LastDodge = os.clock()
            state.DodgeSide *= -1
            local toward = Vector3.new(targetRoot.Position.X - root.Position.X, 0, targetRoot.Position.Z - root.Position.Z)
            if toward.Magnitude > 0.05 then
                local side = Vector3.new(-toward.Unit.Z, 0, toward.Unit.X) * state.DodgeSide
                desired += side * CONFIG.DodgeDistance
            end
            if os.clock() - state.LastJump >= CONFIG.JumpInterval then
                state.LastJump = os.clock()
                humanoid.Jump = true
            end
        end
        requestMove(desired, false)
    else
        local toward = Vector3.new(targetRoot.Position.X - root.Position.X, 0, targetRoot.Position.Z - root.Position.Z)
        if toward.Magnitude > 0.05 then
            local side = Vector3.new(-toward.Unit.Z, 0, toward.Unit.X) * state.DodgeSide
            requestMove(targetRoot.Position + side * CONFIG.OrbitDistance, false)
        end
    end
end

local function runAttack(targetHumanoid, targetRoot, distance)
    local tool = chooseTool()
    if not tool then
        setStatus("không có Tool để đánh", COLORS.Orange)
        return
    end

    local range = getAttackRange(tool)
    if distance > range then return end

    local _, _, myRoot = getCharacterInfo(LocalPlayer)
    if myRoot then faceTarget(myRoot, targetRoot) end

    local cooldown = getAttackCooldown(tool)
    if os.clock() - state.LastAttack >= cooldown then
        state.LastAttack = os.clock()
        pcall(function()
            tool:Activate()
        end)
    end
end

local function stopAuto(message)
    state.Enabled = false
    state.Retreating = false
    cancelPath()
    stopMovement()
    startButton.Text = "BẬT AUTO PVP"
    startButton.BackgroundColor3 = Color3.fromRGB(29, 126, 88)
    if message then
        setStatus(message, COLORS.Orange)
    else
        setStatus("đã dừng", COLORS.Muted)
    end
end

local function startAuto()
    if not state.SelectedTarget or state.SelectedTarget.Parent ~= Players then
        setStatus("hãy chọn một người chơi trước", COLORS.Orange)
        return
    end
    local _, myHumanoid = getCharacterInfo(LocalPlayer)
    if not myHumanoid or myHumanoid.Health <= 0 then
        setStatus("nhân vật của bạn chưa sẵn sàng", COLORS.Orange)
        return
    end
    state.Enabled = true
    state.Retreating = false
    state.LastAttack = 0
    state.LastPath = 0
    state.LastDodge = 0
    state.LastJump = 0
    startButton.Text = "AUTO PVP: ĐANG BẬT"
    startButton.BackgroundColor3 = Color3.fromRGB(35, 145, 100)
    setStatus("đang theo dõi mục tiêu", COLORS.Green)
end

local function applyHealthSettings()
    local retreat = tonumber(retreatBox.Text)
    local recover = tonumber(recoverBox.Text)
    if not retreat or not recover then
        retreatBox.Text = tostring(state.RetreatHP)
        recoverBox.Text = tostring(state.RecoverHP)
        setStatus("giá trị HP không hợp lệ", COLORS.Orange)
        return
    end
    retreat = math.clamp(math.floor(retreat), 5, 90)
    recover = math.clamp(math.floor(recover), 10, 100)
    if recover <= retreat then
        recover = math.min(100, retreat + 10)
    end
    state.RetreatHP = retreat
    state.RecoverHP = recover
    retreatBox.Text = tostring(retreat)
    recoverBox.Text = tostring(recover)
    setStatus(string.format("rút ở %d%% · hồi ở %d%%", retreat, recover), COLORS.Green)
end

connect(applyHP.MouseButton1Click, applyHealthSettings)
connect(scanButton.MouseButton1Click, scanTools)
connect(startButton.MouseButton1Click, function()
    if state.Enabled then
        stopAuto("đã tắt auto PvP")
    else
        startAuto()
    end
end)
connect(stopButton.MouseButton1Click, function()
    stopAuto("đã dừng theo yêu cầu")
end)
connect(closeButton.MouseButton1Click, function()
    stopAuto("đã đóng giao diện")
    state.Destroyed = true
    for _, connection in ipairs(connections) do
        if connection.Connected then connection:Disconnect() end
    end
    gui:Destroy()
end)
connect(searchBox:GetPropertyChangedSignal("Text"), refreshPlayerList)
connect(Players.PlayerAdded, refreshPlayerList)
connect(Players.PlayerRemoving, function(player)
    if state.SelectedTarget == player then
        state.SelectedTarget = nil
        selectedTitle.Text = "Mục tiêu: người chơi đã rời server"
        selectedDetails.Text = "HP: --  |  Khoảng cách: --"
        if state.Enabled then stopAuto("mục tiêu đã rời server") end
    end
    refreshPlayerList()
end)
connect(LocalPlayer.CharacterAdded, function()
    task.wait(1)
    if state.Destroyed then return end
    scanTools()
    if state.Enabled then
        local _, humanoid = getCharacterInfo(LocalPlayer)
        if not humanoid or humanoid.Health <= 0 then
            stopAuto("nhân vật đang hồi sinh")
        end
    end
end)

local heartbeatConnection
heartbeatConnection = connect(RunService.Heartbeat, function()
    if state.Destroyed or not gui.Parent then
        return
    end

    local now = os.clock()
    local _, myHumanoid, myRoot = getCharacterInfo(LocalPlayer)
    local healthPercent = getCurrentHealthPercent()
    local currentHealth = myHumanoid and myHumanoid.Health or nil
    local tookDamage = currentHealth and state.LastHealth and currentHealth < state.LastHealth - 0.1
    state.LastHealth = currentHealth

    if healthPercent and myHumanoid then
        selfHP.Text = string.format("HP của bạn: %d / %d  (%.0f%%)", math.floor(myHumanoid.Health + 0.5), math.floor(myHumanoid.MaxHealth + 0.5), healthPercent)
        if healthPercent <= state.RetreatHP then
            state.Retreating = true
        elseif state.Retreating and healthPercent >= state.RecoverHP then
            state.Retreating = false
        end
    else
        selfHP.Text = "HP của bạn: chưa có nhân vật"
    end

    if state.SelectedTarget then
        local _, targetHumanoid = getCharacterInfo(state.SelectedTarget)
        local distance = getDistance(state.SelectedTarget)
        if targetHumanoid then
            selectedDetails.Text = string.format("HP: %d / %d  |  Khoảng cách: %s",
                math.floor(targetHumanoid.Health + 0.5),
                math.floor(targetHumanoid.MaxHealth + 0.5),
                distance and string.format("%.1f studs", distance) or "--")
        else
            selectedDetails.Text = "Mục tiêu chưa có nhân vật  |  Khoảng cách: --"
        end
    end

    if now - state.LastListRefresh >= CONFIG.TargetRefresh then
        state.LastListRefresh = now
        refreshPlayerList()
    end

    if not state.Enabled then return end

    local target = state.SelectedTarget
    local _, targetHumanoid, targetRoot = getCharacterInfo(target)
    if not myHumanoid or not myRoot or myHumanoid.Health <= 0 then
        stopAuto("nhân vật chưa sẵn sàng")
        return
    end
    if not target or target.Parent ~= Players or not targetHumanoid or not targetRoot or targetHumanoid.Health <= 0 then
        stopAuto("mục tiêu không còn hợp lệ")
        return
    end

    local distance = (myRoot.Position - targetRoot.Position).Magnitude
    local tool = getEquippedTool()
    local attackRange = getAttackRange(tool)

    if tookDamage and not state.Retreating then
        state.DodgeSide *= -1
        state.LastDodge = now
        myHumanoid.Jump = true
        local away = getHorizontalAwayVector(myRoot.Position, targetRoot.Position)
        local side = Vector3.new(-away.Z, 0, away.X) * state.DodgeSide
        requestMove(myRoot.Position + side * (CONFIG.DodgeDistance * 1.5) + away * 3, true)
    end

    if state.Retreating then
        targetStatus.Text = "Mục tiêu: " .. target.DisplayName .. "  ·  ĐANG RÚT LUI"
        targetStatus.TextColor3 = COLORS.Red
        setStatus(string.format("HP thấp · rút lui đến khi đạt %d%%", state.RecoverHP), COLORS.Red)
        doRetreat(targetRoot)
        return
    end

    targetStatus.Text = "Mục tiêu: " .. target.DisplayName .. "  ·  " .. string.format("%.1f studs", distance)
    targetStatus.TextColor3 = COLORS.Green
    doApproach(targetRoot, distance, attackRange)
    runAttack(targetHumanoid, targetRoot, distance)
    if distance <= attackRange then
        setStatus("trong tầm · đang sử dụng Tool", COLORS.Green)
    else
        setStatus("đang tiếp cận · né ngang và nhảy theo chu kỳ", COLORS.Blue)
    end
end)

refreshPlayerList()
scanTools()
applyHealthSettings()
setStatus("chọn mục tiêu rồi bật Auto PvP", COLORS.Muted)

script.Destroying:Connect(function()
    if state.Destroyed then return end
    state.Destroyed = true
    state.Enabled = false
    for _, connection in ipairs(connections) do
        if connection.Connected then connection:Disconnect() end
    end
end)
