-- PvP AutoBattle SMART | LocalScript
-- Place in StarterPlayer > StarterPlayerScripts.
-- Client controls target selection, movement, tool selection and Tool:Activate().
-- The server must validate every hit, cooldown, range and damage event.

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
    Width = 356,
    Height = 164,
    ThinkRate = 0.12,
    RefreshPlayers = 1,
    DeepScanInterval = 1.5,
    MaxTargetDistance = 450,

    RetreatHP = 25,
    ResumeHP = 70,
    FinishTargetHP = 30,

    DefaultMeleeRange = 9,
    DefaultRangedRange = 26,
    DefaultCooldown = 0.42,
    MinimumCooldown = 0.18,

    TargetSwingAnimationIds = {},
    TargetAttackAttributeNames = {
        "IsAttacking", "Attacking", "InAttack", "IsSwinging", "AttackActive"
    },
    TargetAttackNameHints = {
        "attack", "swing", "slash", "punch", "strike", "combat", "skill", "m1", "hit"
    },

    PunishWindow = 1.05,
    PunishDuration = 0.95,
    DisengageDuration = 0.58,
    DisengageDistance = 15,
    EvadeDistance = 13,
    PokeRetreatDuration = 0.38,
    PokeRetreatDistance = 6,

    PathRefresh = 0.85,
    WaypointReachDistance = 3.5,
    AutoEquip = true,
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
frame.Position = UDim2.new(0.5, -CONFIG.Width / 2, 0.08, 0)
frame.BackgroundColor3 = Color3.fromRGB(15, 19, 30)
frame.BorderSizePixel = 0
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", frame)
stroke.Color = Color3.fromRGB(50, 145, 255)
stroke.Thickness = 1.4

local function makeLabel(parent, text, size, pos, color, font)
    local object = Instance.new("TextLabel")
    object.BackgroundTransparency = 1
    object.Size = size
    object.Position = pos
    object.Text = text
    object.TextColor3 = color or Color3.fromRGB(235, 240, 250)
    object.Font = font or Enum.Font.Gotham
    object.TextSize = 10
    object.TextXAlignment = Enum.TextXAlignment.Left
    object.Parent = parent
    return object
end

local title = makeLabel(frame, "PVP  /  SMART AUTO BATTLE", UDim2.fromOffset(245, 22), UDim2.fromOffset(10, 5), Color3.fromRGB(105, 190, 255), Enum.Font.GothamBold)
title.TextSize = 12
local status = makeLabel(frame, "● IDLE", UDim2.fromOffset(88, 20), UDim2.fromOffset(255, 6), Color3.fromRGB(255, 196, 85), Enum.Font.GothamBold)
status.TextXAlignment = Enum.TextXAlignment.Right

local targetButton = Instance.new("TextButton")
targetButton.Size = UDim2.fromOffset(214, 27)
targetButton.Position = UDim2.fromOffset(10, 32)
targetButton.BackgroundColor3 = Color3.fromRGB(28, 37, 55)
targetButton.TextColor3 = Color3.fromRGB(240, 245, 255)
targetButton.Font = Enum.Font.Gotham
targetButton.TextSize = 10
targetButton.Text = "CHỌN NGƯỜI CHƠI  ▼"
targetButton.Parent = frame
Instance.new("UICorner", targetButton).CornerRadius = UDim.new(0, 6)

local autoButton = Instance.new("TextButton")
autoButton.Size = UDim2.fromOffset(112, 27)
autoButton.Position = UDim2.fromOffset(234, 32)
autoButton.BackgroundColor3 = Color3.fromRGB(20, 90, 75)
autoButton.TextColor3 = Color3.new(1, 1, 1)
autoButton.Font = Enum.Font.GothamBold
autoButton.TextSize = 10
autoButton.Text = "AUTO: OFF"
autoButton.Parent = frame
Instance.new("UICorner", autoButton).CornerRadius = UDim.new(0, 6)

local info = makeLabel(frame, "MỤC TIÊU: —  |  ĐỊCH HP: —  |  BẠN HP: —  |  — studs", UDim2.fromOffset(336, 17), UDim2.fromOffset(10, 65), Color3.fromRGB(190, 202, 220))
local weaponInfo = makeLabel(frame, "CÔNG CỤ: —", UDim2.fromOffset(336, 17), UDim2.fromOffset(10, 84), Color3.fromRGB(145, 180, 215))
weaponInfo.TextSize = 9

local retreatLabel = makeLabel(frame, "RÚT LUI HP %", UDim2.fromOffset(82, 18), UDim2.fromOffset(10, 112), Color3.fromRGB(200, 210, 225))
retreatLabel.TextSize = 9
local retreatBox = Instance.new("TextBox")
retreatBox.Size = UDim2.fromOffset(42, 22)
retreatBox.Position = UDim2.fromOffset(94, 109)
retreatBox.BackgroundColor3 = Color3.fromRGB(30, 40, 58)
retreatBox.TextColor3 = Color3.new(1, 1, 1)
retreatBox.Font = Enum.Font.GothamBold
retreatBox.TextSize = 10
retreatBox.Text = tostring(CONFIG.RetreatHP)
retreatBox.ClearTextOnFocus = false
retreatBox.Parent = frame
Instance.new("UICorner", retreatBox).CornerRadius = UDim.new(0, 5)

local resumeLabel = makeLabel(frame, "HỒI ĐÁNH %", UDim2.fromOffset(72, 18), UDim2.fromOffset(151, 112), Color3.fromRGB(200, 210, 225))
resumeLabel.TextSize = 9
local resumeBox = Instance.new("TextBox")
resumeBox.Size = UDim2.fromOffset(42, 22)
resumeBox.Position = UDim2.fromOffset(222, 109)
resumeBox.BackgroundColor3 = Color3.fromRGB(30, 40, 58)
resumeBox.TextColor3 = Color3.new(1, 1, 1)
resumeBox.Font = Enum.Font.GothamBold
resumeBox.TextSize = 10
resumeBox.Text = tostring(CONFIG.ResumeHP)
resumeBox.ClearTextOnFocus = false
resumeBox.Parent = frame
Instance.new("UICorner", resumeBox).CornerRadius = UDim.new(0, 5)

local scanButton = Instance.new("TextButton")
scanButton.Size = UDim2.fromOffset(76, 22)
scanButton.Position = UDim2.fromOffset(270, 109)
scanButton.BackgroundColor3 = Color3.fromRGB(35, 75, 125)
scanButton.TextColor3 = Color3.new(1, 1, 1)
scanButton.Font = Enum.Font.GothamBold
scanButton.TextSize = 9
scanButton.Text = "QUÉT ĐỊCH"
scanButton.Parent = frame
Instance.new("UICorner", scanButton).CornerRadius = UDim.new(0, 5)

local scanSummary = makeLabel(frame, "SCAN: Chưa quét", UDim2.fromOffset(336, 14), UDim2.fromOffset(10, 139), Color3.fromRGB(115, 190, 255))
scanSummary.TextSize = 8

local scanPanel = Instance.new("Frame")
scanPanel.Size = UDim2.fromOffset(336, 118)
scanPanel.Position = UDim2.fromOffset(10, 168)
scanPanel.BackgroundColor3 = Color3.fromRGB(18, 25, 39)
scanPanel.BorderSizePixel = 0
scanPanel.Visible = false
scanPanel.ZIndex = 8
scanPanel.Parent = frame
Instance.new("UICorner", scanPanel).CornerRadius = UDim.new(0, 6)
local scanScroll = Instance.new("ScrollingFrame")
scanScroll.Size = UDim2.new(1, -10, 1, -10)
scanScroll.Position = UDim2.fromOffset(5, 5)
scanScroll.BackgroundTransparency = 1
scanScroll.BorderSizePixel = 0
scanScroll.ScrollBarThickness = 3
scanScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scanScroll.CanvasSize = UDim2.new()
scanScroll.ZIndex = 9
scanScroll.Parent = scanPanel
local scanText = Instance.new("TextLabel")
scanText.Size = UDim2.new(1, -6, 0, 20)
scanText.AutomaticSize = Enum.AutomaticSize.Y
scanText.BackgroundTransparency = 1
scanText.TextColor3 = Color3.fromRGB(220, 230, 245)
scanText.Font = Enum.Font.Code
scanText.TextSize = 9
scanText.TextXAlignment = Enum.TextXAlignment.Left
scanText.TextYAlignment = Enum.TextYAlignment.Top
scanText.TextWrapped = true
scanText.Text = "Chưa có dữ liệu quét."
scanText.ZIndex = 10
scanText.Parent = scanScroll

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.fromOffset(25, 22)
closeButton.Position = UDim2.fromOffset(321, 5)
closeButton.BackgroundColor3 = Color3.fromRGB(110, 38, 48)
closeButton.Text = "×"
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.Parent = frame
Instance.new("UICorner", closeButton).CornerRadius = UDim.new(0, 5)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.fromOffset(214, 105)
list.Position = UDim2.fromOffset(10, 62)
list.BackgroundColor3 = Color3.fromRGB(22, 29, 43)
list.BorderSizePixel = 0
list.ScrollBarThickness = 3
list.Visible = false
list.CanvasSize = UDim2.new()
list.ZIndex = 5
list.Parent = frame
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 6)
local listLayout = Instance.new("UIListLayout", list)
listLayout.Padding = UDim.new(0, 3)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder

local selectedPlayer
local running = false
local retreating = false
local destroyed = false
local lastThink = 0
local lastEquip = 0
local lastPath = 0
local currentPath
local waypoints
local waypointIndex = 2
local lastDestination
local strafeSign = 1
local lastStrafeFlip = 0
local lastPokeRetreatUntil = 0
local punishUntil = 0
local handledRecoverySerial = 0
local disengageUntil = 0
local activeTool
local nextAttackAt = {}
local currentState = "IDLE"
local lastDeepScan = 0
local scanCache = {}
local scanGeneration = 0

local targetAnimatorConnection
local targetAnimator
local targetCharacter
local detectorToken = 0
local activeSwingTracks = {}
local targetAttributeActive = false
local targetSwinging = false
local targetRecoverySerial = 0
local targetRecoveryUntil = 0
local lastRecoveryMark = -math.huge

local function getCharacter(player)
    local character = player and player.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if humanoid and root and humanoid.Health > 0 then
        return character, humanoid, root
    end
end

local function getSelf()
    return getCharacter(LocalPlayer)
end

local function getAttributeNumber(instance, names, fallback)
    for _, name in ipairs(names) do
        local value = instance:GetAttribute(name)
        if typeof(value) == "number" then return value end
        if typeof(value) == "string" then
            local number = tonumber(value)
            if number then return number end
        end
    end
    return fallback
end

local function getAttributeString(instance, names)
    for _, name in ipairs(names) do
        local value = instance:GetAttribute(name)
        if typeof(value) == "string" and value ~= "" then
            return string.lower(value)
        end
    end
    return ""
end

local function hasAny(text, hints)
    for _, hint in ipairs(hints) do
        if string.find(text, hint, 1, true) then return true end
    end
    return false
end

local function getToolInfo(tool)
    local name = string.lower(tool.Name)
    local declaredType = getAttributeString(tool, {"WeaponType", "CombatType", "Category", "Style", "ToolType"})
    local combined = name .. " " .. declaredType
    local ranged = hasAny(combined, {"ranged", "gun", "bow", "rifle", "pistol", "blaster", "projectile", "magic", "staff"})
    local sword = hasAny(combined, {"sword", "blade", "katana", "saber", "cutlass", "greatsword"})
    local fighting = hasAny(combined, {"combat", "fist", "martial", "boxing", "karate", "kung", "fight", "fighting", "style", "võ", "vo"})
    local consumable = tool:GetAttribute("IsConsumable") == true or hasAny(name, {"potion", "medkit", "heal", "food", "drink", "bandage"})
    local range = getAttributeNumber(tool, {"AttackRange", "Range", "Reach"}, ranged and CONFIG.DefaultRangedRange or CONFIG.DefaultMeleeRange)
    local damage = getAttributeNumber(tool, {"Damage", "BaseDamage", "AttackDamage"}, 8)
    local cooldown = getAttributeNumber(tool, {"AttackCooldown", "Cooldown", "HitCooldown"}, CONFIG.DefaultCooldown)
    local priority = getAttributeNumber(tool, {"PvPPriority", "Priority"}, 0)
    return {
        tool = tool,
        name = tool.Name,
        range = math.clamp(range, 3, 100),
        damage = math.max(0, damage),
        cooldown = math.max(CONFIG.MinimumCooldown, cooldown),
        priority = priority,
        ranged = ranged,
        sword = sword,
        fighting = fighting,
        consumable = consumable,
    }
end

local function getAllTools()
    local tools = {}
    local seen = {}
    local character = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local function addFrom(container)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Tool") and not seen[child] then
                seen[child] = true
                local toolInfo = getToolInfo(child)
                if not toolInfo.consumable and child:GetAttribute("DisableAutoPvP") ~= true then
                    table.insert(tools, toolInfo)
                end
            end
        end
    end
    addFrom(character)
    addFrom(backpack)
    return tools
end

local function chooseTool(mode)
    local tools = getAllTools()
    local bestInfo
    local bestScore = -math.huge
    for _, data in ipairs(tools) do
        local score = data.priority
        if mode == "POKE" then
            score += data.range * (data.ranged and 2.2 or 0.65)
            score += data.damage * 0.35
            score -= data.cooldown * 5
            if data.ranged then score += 22 end
        elseif mode == "PUNISH" then
            score += data.damage * 1.6 + data.range * 0.65
            score -= data.cooldown * 7
            if data.sword or data.fighting then score += 18 end
        else
            score += data.damage * 1.9 + data.range * 0.5
            score -= data.cooldown * 6
            if data.sword or data.fighting then score += 14 end
        end
        if score > bestScore then
            bestScore = score
            bestInfo = data
        end
    end
    return bestInfo
end

local function equipTool(data, humanoid)
    if not data or not humanoid or not CONFIG.AutoEquip then return end
    local tool = data.tool
    if not tool or not tool.Parent then return end
    if LocalPlayer.Character and tool.Parent == LocalPlayer.Character then
        activeTool = tool
        return
    end
    if os.clock() - lastEquip < 0.55 then return end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack and tool.Parent == backpack then
        lastEquip = os.clock()
        pcall(function() humanoid:EquipTool(tool) end)
        activeTool = tool
    end
end

local function getEquippedTool()
    local character = LocalPlayer.Character
    if not character then return end
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Tool") then return child end
    end
end

local function updateWeaponText(data)
    if not data then
        weaponInfo.Text = "CÔNG CỤ: Không tìm thấy Tool có thể dùng"
        return
    end
    local category = data.ranged and "TẦM XA" or (data.sword and "KIẾM" or (data.fighting and "VÕ" or "CẬN CHIẾN"))
    weaponInfo.Text = string.format("CÔNG CỤ: %s  |  %s  |  TẦM %.0f  |  CD %.2fs", data.name, category, data.range, data.cooldown)
end

local function markTargetRecovery()
    local now = os.clock()
    if now - lastRecoveryMark < 0.16 then return end
    lastRecoveryMark = now
    targetRecoverySerial += 1
    targetRecoveryUntil = now + CONFIG.PunishWindow
end

local function isAttackAnimation(track)
    local animation = track.Animation
    local animationId = animation and animation.AnimationId or ""
    for _, knownId in ipairs(CONFIG.TargetSwingAnimationIds) do
        if animationId == knownId or string.find(animationId, knownId, 1, true) then
            return true
        end
    end
    local animationName = string.lower((animation and animation.Name) or track.Name or "")
    if hasAny(animationName, CONFIG.TargetAttackNameHints) then return true end
    local priority = track.Priority
    local isActionPriority = priority == Enum.AnimationPriority.Action
        or priority == Enum.AnimationPriority.Action2
        or priority == Enum.AnimationPriority.Action3
        or priority == Enum.AnimationPriority.Action4
    if isActionPriority and targetCharacter then
        for _, child in ipairs(targetCharacter:GetChildren()) do
            if child:IsA("Tool") then return true end
        end
    end
    return false
end

local function disconnectTargetDetector()
    detectorToken += 1
    if targetAnimatorConnection then
        targetAnimatorConnection:Disconnect()
        targetAnimatorConnection = nil
    end
    targetAnimator = nil
    targetCharacter = nil
    table.clear(activeSwingTracks)
    targetAttributeActive = false
    targetSwinging = false
    targetRecoveryUntil = 0
    targetRecoverySerial = 0
    lastRecoveryMark = -math.huge
    handledRecoverySerial = 0
    punishUntil = 0
    disengageUntil = 0
end

local function attachTargetDetector()
    local character = selectedPlayer and selectedPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    if not animator then return end
    if animator == targetAnimator and character == targetCharacter then return end

    disconnectTargetDetector()
    targetAnimator = animator
    targetCharacter = character
    local token = detectorToken
    targetAnimatorConnection = animator.AnimationPlayed:Connect(function(track)
        if token ~= detectorToken or not isAttackAnimation(track) then return end
        activeSwingTracks[track] = true
        targetSwinging = true
        track.Stopped:Connect(function()
            if token ~= detectorToken then return end
            activeSwingTracks[track] = nil
            local anyActive = next(activeSwingTracks) ~= nil
            targetSwinging = targetAttributeActive or anyActive
            if not targetSwinging then markTargetRecovery() end
        end)
    end)
end

local function updateTargetAttackAttributes()
    local character = selectedPlayer and selectedPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local wasActive = targetAttributeActive
    local isActive = false
    for _, instance in ipairs({character, selectedPlayer, humanoid}) do
        if instance then
            for _, attributeName in ipairs(CONFIG.TargetAttackAttributeNames) do
                if instance:GetAttribute(attributeName) == true then
                    isActive = true
                    break
                end
            end
        end
        if isActive then break end
    end
    targetAttributeActive = isActive
    local anyAnimationActive = next(activeSwingTracks) ~= nil
    targetSwinging = isActive or anyAnimationActive
    if wasActive and not isActive and not anyAnimationActive then
        markTargetRecovery()
    end
end

local function setTarget(player)
    selectedPlayer = player
    targetButton.Text = player and ("MỤC TIÊU: " .. player.DisplayName) or "CHỌN NGƯỜI CHƠI  ▼"
    list.Visible = false
    currentPath = nil
    waypoints = nil
    disconnectTargetDetector()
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
            button.ZIndex = 6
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
    if not running then
        status.Text = "● IDLE"
        currentState = "IDLE"
    end
end)

local function parsePercent(box, fallback)
    local number = tonumber(box.Text)
    if not number then number = fallback end
    number = math.clamp(number, 1, 99)
    box.Text = tostring(math.floor(number))
    return number
end

local function horizontalUnit(vector, fallback)
    local flat = Vector3.new(vector.X, 0, vector.Z)
    if flat.Magnitude < 0.05 then return fallback or Vector3.new(1, 0, 0) end
    return flat.Unit
end

local function computePath(destination)
    local character, humanoid, root = getSelf()
    if not root or not humanoid then return end
    local path = PathfindingService:CreatePath({
        AgentRadius = 2,
        AgentHeight = 5,
        AgentCanJump = true,
        AgentCanClimb = true,
        WaypointSpacing = 4,
    })
    local success = pcall(function()
        path:ComputeAsync(root.Position, destination)
    end)
    lastPath = os.clock()
    lastDestination = destination
    if success and path.Status == Enum.PathStatus.Success then
        currentPath = path
        waypoints = path:GetWaypoints()
        waypointIndex = math.min(2, #waypoints)
    else
        currentPath = nil
        waypoints = nil
        humanoid:MoveTo(destination)
    end
end

local function navigateTo(destination, usePath)
    local character, humanoid, root = getSelf()
    if not root or not humanoid then return end
    if usePath then
        local destinationChanged = not lastDestination or (destination - lastDestination).Magnitude > 5
        if not currentPath or destinationChanged or os.clock() - lastPath >= CONFIG.PathRefresh then
            computePath(destination)
        end
        if waypoints and waypoints[waypointIndex] then
            local waypoint = waypoints[waypointIndex]
            if (root.Position - waypoint.Position).Magnitude <= CONFIG.WaypointReachDistance then
                waypointIndex += 1
                waypoint = waypoints[waypointIndex]
            end
            if waypoint then
                if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
                humanoid:MoveTo(waypoint.Position)
                return
            end
        end
    end
    humanoid:MoveTo(destination)
end

local function retreatFrom(targetRoot, distance)
    local character, humanoid, root = getSelf()
    if not root or not humanoid then return end
    local away = horizontalUnit(root.Position - targetRoot.Position, -root.CFrame.LookVector)
    local side = Vector3.new(-away.Z, 0, away.X) * strafeSign
    navigateTo(root.Position + away * distance + side * 3, false)
end

local function getAttackRange(data)
    return data and math.max(4, data.range - 1.2) or CONFIG.DefaultMeleeRange - 1
end

local function tryAttack(data, distance)
    if not data then return false end
    local tool = data.tool
    local character = LocalPlayer.Character
    if not tool or not character or tool.Parent ~= character or not tool.Enabled then return false end
    local now = os.clock()
    if now < (nextAttackAt[tool] or 0) then return false end
    if distance > getAttackRange(data) then return false end
    local activated = pcall(function() tool:Activate() end)
    if not activated then return false end
    nextAttackAt[tool] = now + data.cooldown
    return true
end

local function getPokeDistance(data)
    local range = data and data.range or CONFIG.DefaultMeleeRange
    local safeMaximum = math.max(5, getAttackRange(data) - 1)
    return math.clamp(range * 0.68, 5, math.min(22, safeMaximum))
end

local function doEvade(targetRoot)
    local character, humanoid, root = getSelf()
    if not root or not humanoid then return end
    local away = horizontalUnit(root.Position - targetRoot.Position, -root.CFrame.LookVector)
    local side = Vector3.new(-away.Z, 0, away.X) * strafeSign
    navigateTo(root.Position + away * CONFIG.EvadeDistance + side * 7, false)
end

local function faceTarget(targetRoot)
    local character, humanoid, root = getSelf()
    if not root or not humanoid then return end
    local lookPosition = Vector3.new(targetRoot.Position.X, root.Position.Y, targetRoot.Position.Z)
    if (lookPosition - root.Position).Magnitude > 0.1 then
        root.CFrame = CFrame.lookAt(root.Position, lookPosition)
    end
end

local function scanOpponent(player, myRoot)
    local result = {
        player = player,
        name = player.DisplayName .. " (@" .. player.Name .. ")",
        distance = math.huge,
        alive = false,
        health = 0,
        maxHealth = 0,
        tools = {},
        attributes = {},
        animations = {},
        descendants = 0,
        attackFlags = {},
        state = "NO CHARACTER",
    }

    local character = player.Character
    if not character then return result end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if humanoid then
        result.health = humanoid.Health
        result.maxHealth = humanoid.MaxHealth
        result.alive = humanoid.Health > 0
        result.state = humanoid.Health > 0 and "ALIVE" or "DEFEATED"
        result.healthPercent = humanoid.Health / math.max(humanoid.MaxHealth, 1) * 100
    end
    if root and myRoot then result.distance = (root.Position - myRoot.Position).Magnitude end

    local containers = {character, player:FindFirstChildOfClass("Backpack")}
    local seenTools = {}
    for _, container in ipairs(containers) do
        if container then
            for _, descendant in ipairs(container:GetDescendants()) do
                result.descendants += 1
                if descendant:IsA("Tool") and not seenTools[descendant] then
                    seenTools[descendant] = true
                    local data = getToolInfo(descendant)
                    table.insert(result.tools, string.format("%s [RANGE %.0f | DMG %.0f | CD %.2f | %s]", data.name, data.range, data.damage, data.cooldown, data.ranged and "RANGED" or (data.sword and "SWORD" or (data.fighting and "FIGHT" or "MELEE"))))
                end
            end
        end
    end

    if character then
        for _, instance in ipairs(character:GetDescendants()) do
            local attrs = instance:GetAttributes()
            for key, value in pairs(attrs) do
                local lowerKey = string.lower(key)
                if #result.attributes < 32 and (string.find(lowerKey, "attack", 1, true) or string.find(lowerKey, "combat", 1, true) or string.find(lowerKey, "weapon", 1, true) or string.find(lowerKey, "stun", 1, true) or string.find(lowerKey, "block", 1, true) or string.find(lowerKey, "dodge", 1, true) or string.find(lowerKey, "skill", 1, true)) then
                    table.insert(result.attributes, key .. "=" .. tostring(value))
                end
                if value == true and (lowerKey == "isattacking" or lowerKey == "attacking" or lowerKey == "inswing" or lowerKey == "isstunned" or lowerKey == "isblocking") then
                    table.insert(result.attackFlags, key)
                end
            end
        end
        local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
        if animator then
            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                local anim = track.Animation
                local id = anim and anim.AnimationId or "?"
                local name = anim and anim.Name or track.Name or "Animation"
                table.insert(result.animations, string.format("%s (%s, %s)", name, id, tostring(track.Priority)))
            end
        end
    end
    table.sort(result.tools)
    table.sort(result.attributes)
    table.sort(result.attackFlags)
    return result
end

local function runDeepScan()
    local _, _, myRoot = getSelf()
    local results = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(results, scanOpponent(player, myRoot))
        end
    end
    table.sort(results, function(a, b) return a.distance < b.distance end)
    scanCache = results
    scanGeneration += 1

    local lines = {string.format("DEEP SCAN #%d | NGƯỜI CHƠI: %d", scanGeneration, #results)}
    for index, data in ipairs(results) do
        table.insert(lines, string.format("\n[%d] %s | %.1f STUDS | %s | HP %.0f/%.0f (%.0f%%) | DESC %d", index, data.name, data.distance, data.state, data.health, data.maxHealth, data.healthPercent or 0, data.descendants))
        table.insert(lines, "  TOOL: " .. (#data.tools > 0 and table.concat(data.tools, "; ") or "không thấy Tool"))
        if #data.attackFlags > 0 then table.insert(lines, "  FLAGS: " .. table.concat(data.attackFlags, ", ")) end
        if #data.attributes > 0 then table.insert(lines, "  ATTR: " .. table.concat(data.attributes, "; ")) end
        if #data.animations > 0 then table.insert(lines, "  ANIM: " .. table.concat(data.animations, "; ")) end
    end
    scanText.Text = table.concat(lines, "\n")
    scanSummary.Text = string.format("SCAN: %d đối thủ | %s", #results, os.date("%H:%M:%S"))
    return results
end

scanButton.MouseButton1Click:Connect(function()
    scanPanel.Visible = not scanPanel.Visible
    if scanPanel.Visible then
        runDeepScan()
    end
end)

local function dragify(object)
    local dragging = false
    local dragInput
    local dragStart
    local startPosition
    object.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    object.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)
end
dragify(title)

closeButton.MouseButton1Click:Connect(function()
    destroyed = true
    running = false
    disconnectTargetDetector()
    gui:Destroy()
end)

local function setState(stateText, color)
    currentState = stateText
    status.Text = "● " .. stateText
    status.TextColor3 = color or Color3.fromRGB(105, 220, 160)
end

RunService.Heartbeat:Connect(function()
    if destroyed or not gui.Parent then return end
    local now = os.clock()
    if now - lastThink < CONFIG.ThinkRate then return end
    lastThink = now

    if now - lastDeepScan >= CONFIG.DeepScanInterval then
        lastDeepScan = now
        runDeepScan()
    end

    if not running then return end
    if not selectedPlayer then
        setState("CHỌN MỤC TIÊU", Color3.fromRGB(255, 196, 85))
        return
    end

    local myCharacter, myHumanoid, myRoot = getSelf()
    local targetCharacterNow, targetHumanoid, targetRoot = getCharacter(selectedPlayer)
    if not myHumanoid or not myRoot then
        setState("ĐANG HỒI SINH", Color3.fromRGB(255, 196, 85))
        return
    end
    if not targetCharacterNow or not targetHumanoid or not targetRoot then
        setState("MẤT MỤC TIÊU", Color3.fromRGB(255, 110, 110))
        info.Text = "MỤC TIÊU KHÔNG TỒN TẠI / ĐÃ BỊ HẠ"
        return
    end

    attachTargetDetector()
    updateTargetAttackAttributes()

    local distance = (targetRoot.Position - myRoot.Position).Magnitude
    local myHP = myHumanoid.Health / math.max(myHumanoid.MaxHealth, 1) * 100
    local targetHP = targetHumanoid.Health / math.max(targetHumanoid.MaxHealth, 1) * 100
    local retreatAt = parsePercent(retreatBox, CONFIG.RetreatHP)
    local resumeAt = parsePercent(resumeBox, CONFIG.ResumeHP)
    if resumeAt <= retreatAt then
        resumeAt = math.min(99, retreatAt + 10)
        resumeBox.Text = tostring(resumeAt)
    end

    info.Text = string.format("%s  |  ĐỊCH %.0f%%  |  BẠN %.0f%%  |  %.1f studs", selectedPlayer.DisplayName, targetHP, myHP, distance)

    if myHP <= retreatAt then retreating = true end
    if myHP >= resumeAt then retreating = false end
    if retreating then
        setState("RÚT LUI / HỒI MÁU", Color3.fromRGB(255, 170, 90))
        retreatFrom(targetRoot, 22)
        return
    end

    if distance > CONFIG.MaxTargetDistance then
        setState("MỤC TIÊU QUÁ XA", Color3.fromRGB(255, 196, 85))
        return
    end

    if now - lastStrafeFlip > 2.8 then
        strafeSign *= -1
        lastStrafeFlip = now
    end

    if targetRecoverySerial > handledRecoverySerial and now <= targetRecoveryUntil then
        handledRecoverySerial = targetRecoverySerial
        punishUntil = now + CONFIG.PunishDuration
        disengageUntil = 0
    end
    if punishUntil > 0 and now >= punishUntil then
        punishUntil = 0
        disengageUntil = now + CONFIG.DisengageDuration
    end

    if targetSwinging then
        local evadeTool = chooseTool("POKE")
        updateWeaponText(evadeTool)
        setState("NÉ ĐÒN ĐỐI THỦ", Color3.fromRGB(255, 190, 90))
        doEvade(targetRoot)
        return
    end

    if punishUntil > 0 then
        local punishTool = chooseTool("PUNISH")
        updateWeaponText(punishTool)
        if not punishTool then
            setState("KHÔNG CÓ TOOL PHẢN CÔNG", Color3.fromRGB(255, 196, 85))
            return
        end
        equipTool(punishTool, myHumanoid)
        local attackRange = getAttackRange(punishTool)
        local toTarget = horizontalUnit(myRoot.Position - targetRoot.Position, -myRoot.CFrame.LookVector)
        local approachDistance = math.clamp(attackRange * 0.68, 3, 7)
        local approachPoint = targetRoot.Position + toTarget * approachDistance
        if distance > attackRange then
            setState("CHỚP THỜI CƠ / ÁP SÁT", Color3.fromRGB(95, 205, 255))
            navigateTo(approachPoint, true)
        else
            faceTarget(targetRoot)
            setState("PHẢN CÔNG", Color3.fromRGB(105, 235, 160))
            if tryAttack(punishTool, distance) then
                lastPokeRetreatUntil = 0
            end
        end
        return
    end

    if disengageUntil > now then
        local disengageTool = chooseTool("POKE")
        updateWeaponText(disengageTool)
        setState("ĐÁNH XONG / LÙI RA", Color3.fromRGB(150, 190, 255))
        retreatFrom(targetRoot, CONFIG.DisengageDistance)
        return
    end

    if targetHP <= CONFIG.FinishTargetHP then
        local finishTool = chooseTool("FINISH")
        updateWeaponText(finishTool)
        if not finishTool then
            setState("KHÔNG CÓ TOOL KẾT THÚC", Color3.fromRGB(255, 196, 85))
            return
        end
        equipTool(finishTool, myHumanoid)
        local attackRange = getAttackRange(finishTool)
        local away = horizontalUnit(myRoot.Position - targetRoot.Position, -myRoot.CFrame.LookVector)
        local approachPoint = targetRoot.Position + away * math.clamp(attackRange * 0.65, 3, 6)
        if distance > attackRange then
            setState("ĐỐI THỦ YẾU / DỒN ÉP", Color3.fromRGB(255, 105, 115))
            navigateTo(approachPoint, true)
        else
            faceTarget(targetRoot)
            setState("KẾT THÚC GIAO TRANH", Color3.fromRGB(255, 105, 115))
            tryAttack(finishTool, distance)
        end
        return
    end

    local pokeTool = chooseTool("POKE")
    if not pokeTool then
        updateWeaponText(nil)
        setState("KHÔNG CÓ TOOL", Color3.fromRGB(255, 196, 85))
        return
    end
    updateWeaponText(pokeTool)
    equipTool(pokeTool, myHumanoid)

    if now < lastPokeRetreatUntil then
        setState("CẤU RỈA / LÙI NHẸ", Color3.fromRGB(150, 190, 255))
        retreatFrom(targetRoot, CONFIG.PokeRetreatDistance)
        return
    end

    local attackRange = getAttackRange(pokeTool)
    local preferredDistance = getPokeDistance(pokeTool)
    if distance <= attackRange then
        faceTarget(targetRoot)
        if tryAttack(pokeTool, distance) then
            lastPokeRetreatUntil = now + CONFIG.PokeRetreatDuration
            setState("CẤU RỈA / ĐÃ ĐÁNH", Color3.fromRGB(105, 220, 160))
        else
            setState("GIỮ TẦM / CANH NHỊP", Color3.fromRGB(105, 190, 255))
            local away = horizontalUnit(myRoot.Position - targetRoot.Position, -myRoot.CFrame.LookVector)
            local side = Vector3.new(-away.Z, 0, away.X) * strafeSign
            navigateTo(targetRoot.Position + away * preferredDistance + side * 4, true)
        end
    else
        local away = horizontalUnit(myRoot.Position - targetRoot.Position, -myRoot.CFrame.LookVector)
        local side = Vector3.new(-away.Z, 0, away.X) * strafeSign
        local orbitPoint = targetRoot.Position + away * preferredDistance + side * 4
        setState("GIỮ KHOẢNG CÁCH / CANH ĐÁNH", Color3.fromRGB(105, 190, 255))
        navigateTo(orbitPoint, true)
    end
end)
