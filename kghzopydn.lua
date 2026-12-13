local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local PathfindingService = game:GetService("PathfindingService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
    GuiName = "PvPAutoBattleSmartV4",
    Width = 380,
    Height = 220,

    ThinkRate = 0.08,
    MoveReissueInterval = 0.2,
    MovePointThreshold = 2.8,
    MaxTargetDistance = 450,

    RetreatHP = 25,
    ResumeHP = 70,
    FinishTargetHP = 30,

    DefaultMeleeRange = 5.5,
    HitRangeOverride = 0,
    DefaultRangedRange = 26,
    DefaultCooldown = 0.42,
    MinimumCooldown = 0.18,
    AutoEquip = true,

    TargetAttackAttributeNames = {
        "IsAttacking", "Attacking", "InAttack", "IsSwinging", "AttackActive",
        "IsUsingSkill", "PerformingAttack", "IsM1", "InCombatAttack"
    },
    TargetAttackNameHints = {
        "attack", "swing", "slash", "punch", "kick", "strike", "combat",
        "skill", "m1", "hit", "combo", "heavy", "light", "sword", "blade",
        "uppercut", "jab", "cast", "fist"
    },
    TargetSwingAnimationIds = {},
    DetectAnyActionPriority = true,

    PunishWindow = 1.05,
    PunishMaxHits = 1,
    PunishRetreatDuration = 0.35,
    DisengageDistance = 10,
    EvadeDistance = 10,
    EvadeSideDistance = 6,
    JumpCooldown = 0.82,
    PokeRetreatDuration = 0.48,
    PokeRetreatExtraDistance = 3.5,
    StrafeFlipInterval = 1.7,

    BoostSpeed = 32,
    ProbeDistance = 4.5,
    MaxDropDepth = 20,
    DodgeTriggerRange = 22,
    DodgeJumpChance = 0.45,
    LeapMaxRange = 16,
    LeapCooldown = 0.45,
    PokeHoldDistance = 13,
    DiveTimeout = 1.6,
    LeapSpeed = 32,
    LongJumpSpeed = 48,
    SideJumpSpeed = 30,
    BackJumpSpeed = 22,
    SafeRetreatDistance = 40,
    PathTriggerDistance = 7,
    PathRefresh = 1.2,

    DeepScanInterval = 5,
    AutoScanOnlyWhenPanelOpen = true,
}

local oldGui = PlayerGui:FindFirstChild(CONFIG.GuiName)
if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = CONFIG.GuiName
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = PlayerGui

local frame = Instance.new("Frame")
frame.Name = "Main"
frame.Size = UDim2.fromOffset(CONFIG.Width, CONFIG.Height)
frame.Position = UDim2.new(0.5, -CONFIG.Width / 2, 0.08, 0)
frame.BackgroundColor3 = Color3.fromRGB(14, 19, 30)
frame.BorderSizePixel = 0
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
local frameStroke = Instance.new("UIStroke", frame)
frameStroke.Color = Color3.fromRGB(55, 150, 255)
frameStroke.Thickness = 1.35

local function makeLabel(parent, text, size, position, color, font, textSize)
    local object = Instance.new("TextLabel")
    object.BackgroundTransparency = 1
    object.Size = size
    object.Position = position
    object.Text = text
    object.TextColor3 = color or Color3.fromRGB(230, 237, 248)
    object.Font = font or Enum.Font.Gotham
    object.TextSize = textSize or 10
    object.TextXAlignment = Enum.TextXAlignment.Left
    object.TextYAlignment = Enum.TextYAlignment.Center
    object.Parent = parent
    return object
end

local function makeButton(parent, text, size, position, bg, textSize)
    local button = Instance.new("TextButton")
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = bg or Color3.fromRGB(29, 40, 59)
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(245, 248, 255)
    button.Font = Enum.Font.GothamBold
    button.TextSize = textSize or 10
    button.AutoButtonColor = true
    button.Parent = parent
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
    return button
end

local title = makeLabel(frame, "PVP  /  SMART AUTO BATTLE V8", UDim2.fromOffset(205, 22), UDim2.fromOffset(10, 3), Color3.fromRGB(115, 195, 255), Enum.Font.GothamBold, 11)
local status = makeLabel(frame, "● IDLE", UDim2.fromOffset(104, 20), UDim2.fromOffset(219, 4), Color3.fromRGB(255, 196, 85), Enum.Font.GothamBold, 9)
status.TextXAlignment = Enum.TextXAlignment.Right
local minimizeButton = makeButton(frame, "−", UDim2.fromOffset(19, 20), UDim2.fromOffset(337, 4), Color3.fromRGB(47, 66, 91), 14)
local closeButton = makeButton(frame, "×", UDim2.fromOffset(19, 20), UDim2.fromOffset(359, 4), Color3.fromRGB(112, 43, 54), 14)

local targetButton = makeButton(frame, "CHỌN NGƯỜI CHƠI  ▼", UDim2.fromOffset(220, 26), UDim2.fromOffset(10, 29), Color3.fromRGB(29, 40, 59), 10)
targetButton.Font = Enum.Font.Gotham
local autoButton = makeButton(frame, "AUTO: OFF", UDim2.fromOffset(138, 26), UDim2.fromOffset(232, 29), Color3.fromRGB(20, 88, 74), 10)

local info = makeLabel(frame, "MỤC TIÊU: —  |  ĐỊCH HP: —  |  BẠN HP: —  |  — studs", UDim2.fromOffset(360, 16), UDim2.fromOffset(10, 59), Color3.fromRGB(193, 205, 222), Enum.Font.Gotham, 9)
local weaponInfo = makeLabel(frame, "CÔNG CỤ: —", UDim2.fromOffset(360, 16), UDim2.fromOffset(10, 77), Color3.fromRGB(142, 185, 224), Enum.Font.Gotham, 9)

local retreatLabel = makeLabel(frame, "RÚT HP%", UDim2.fromOffset(51, 20), UDim2.fromOffset(10, 101), Color3.fromRGB(202, 212, 226), Enum.Font.Gotham, 9)
local retreatBox = Instance.new("TextBox")
retreatBox.Size = UDim2.fromOffset(39, 21)
retreatBox.Position = UDim2.fromOffset(61, 100)
retreatBox.BackgroundColor3 = Color3.fromRGB(31, 42, 61)
retreatBox.BorderSizePixel = 0
retreatBox.TextColor3 = Color3.new(1, 1, 1)
retreatBox.Font = Enum.Font.GothamBold
retreatBox.TextSize = 10
retreatBox.Text = tostring(CONFIG.RetreatHP)
retreatBox.ClearTextOnFocus = false
retreatBox.Parent = frame
Instance.new("UICorner", retreatBox).CornerRadius = UDim.new(0, 5)

local resumeLabel = makeLabel(frame, "HỒI HP%", UDim2.fromOffset(54, 20), UDim2.fromOffset(110, 101), Color3.fromRGB(202, 212, 226), Enum.Font.Gotham, 9)
local resumeBox = Instance.new("TextBox")
resumeBox.Size = UDim2.fromOffset(39, 21)
resumeBox.Position = UDim2.fromOffset(164, 100)
resumeBox.BackgroundColor3 = Color3.fromRGB(31, 42, 61)
resumeBox.BorderSizePixel = 0
resumeBox.TextColor3 = Color3.new(1, 1, 1)
resumeBox.Font = Enum.Font.GothamBold
resumeBox.TextSize = 10
resumeBox.Text = tostring(CONFIG.ResumeHP)
resumeBox.ClearTextOnFocus = false
resumeBox.Parent = frame
Instance.new("UICorner", resumeBox).CornerRadius = UDim.new(0, 5)

local scanButton = makeButton(frame, "QUÉT ĐỊCH", UDim2.fromOffset(79, 22), UDim2.fromOffset(212, 100), Color3.fromRGB(36, 78, 128), 9)
local boostButton = makeButton(frame, "⚡ TỐC ĐỘ: OFF", UDim2.fromOffset(102, 23), UDim2.fromOffset(10, 130), Color3.fromRGB(117, 83, 25), 9)
local scanSummary = makeLabel(frame, "SCAN: Chưa quét", UDim2.fromOffset(250, 18), UDim2.fromOffset(120, 132), Color3.fromRGB(115, 190, 255), Enum.Font.Gotham, 8)

local selfScanButton = makeButton(frame, "QUÉT BẢN THÂN", UDim2.fromOffset(102, 23), UDim2.fromOffset(10, 158), Color3.fromRGB(36, 78, 128), 9)
local rangeLabel = makeLabel(frame, "TẦM CẬN CHIẾN (0 = TỰ ĐỘNG)", UDim2.fromOffset(170, 20), UDim2.fromOffset(122, 160), Color3.fromRGB(202, 212, 226), Enum.Font.Gotham, 9)
local rangeBox = Instance.new("TextBox")
rangeBox.Size = UDim2.fromOffset(48, 21)
rangeBox.Position = UDim2.fromOffset(300, 159)
rangeBox.BackgroundColor3 = Color3.fromRGB(31, 42, 61)
rangeBox.BorderSizePixel = 0
rangeBox.TextColor3 = Color3.new(1, 1, 1)
rangeBox.Font = Enum.Font.GothamBold
rangeBox.TextSize = 10
rangeBox.Text = tostring(CONFIG.HitRangeOverride)
rangeBox.ClearTextOnFocus = false
rangeBox.Parent = frame
Instance.new("UICorner", rangeBox).CornerRadius = UDim.new(0, 5)

local longJumpButton = makeButton(frame, "NHẢY XA: OFF", UDim2.fromOffset(165, 23), UDim2.fromOffset(10, 186), Color3.fromRGB(94, 62, 130), 9)
local sideJumpButton = makeButton(frame, "NHẢY NÉ: ON", UDim2.fromOffset(165, 23), UDim2.fromOffset(183, 186), Color3.fromRGB(36, 112, 96), 9)

local scanPanel = Instance.new("Frame")
scanPanel.Size = UDim2.fromOffset(360, 118)
scanPanel.Position = UDim2.fromOffset(10, 222)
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

local playerList = Instance.new("ScrollingFrame")
playerList.Size = UDim2.fromOffset(220, 104)
playerList.Position = UDim2.fromOffset(10, 59)
playerList.BackgroundColor3 = Color3.fromRGB(21, 29, 44)
playerList.BorderSizePixel = 0
playerList.ScrollBarThickness = 3
playerList.Visible = false
playerList.CanvasSize = UDim2.new()
playerList.ZIndex = 15
playerList.Parent = frame
Instance.new("UICorner", playerList).CornerRadius = UDim.new(0, 6)
local playerListLayout = Instance.new("UIListLayout", playerList)
playerListLayout.Padding = UDim.new(0, 3)
playerListLayout.SortOrder = Enum.SortOrder.LayoutOrder

local contentObjects = {
    targetButton, autoButton, info, weaponInfo, retreatLabel, retreatBox,
    resumeLabel, resumeBox, scanButton, boostButton, scanSummary, scanPanel, playerList,
    selfScanButton, rangeLabel, rangeBox,
    longJumpButton, sideJumpButton
}

local selectedPlayer
local running = false
local retreating = false
local destroyed = false
local minimized = false
local lastThink = 0
local lastEquip = 0
local activeTool
local nextAttackAt = {}
local currentState = "IDLE"
local strafeSign = 1
local lastStrafeFlip = 0
local lastMoveAt = 0
local lastMovePoint
local lastMoveMode = ""
local lastJumpAt = 0
local lastPokeRetreatUntil = 0
local pokePhase = "WAIT"
local pokePhaseAt = 0
local pokeBackoffDistance = 0
local punishUntil = 0
local punishHitsLeft = 0
local disengageUntil = 0
local handledRecoverySerial = 0
local targetRecoverySerial = 0
local targetRecoveryUntil = 0
local targetSwinging = false
local targetAttributeActive = false
local activeSwingTracks = {}
local targetAnimatorConnection
local targetAnimator
local targetCharacter
local detectorToken = 0
local lastRecoveryMark = -math.huge
local lastDeepScan = 0
local scanGeneration = 0
local scanCache = {}
local speedEnabled = false
local evadeUntil = 0
local evadeJump = false
local escapeDirection
local nextStrafeInterval = CONFIG.StrafeFlipInterval
local stuckCheckAt = 0
local stuckPosition
local pathPoints
local pathIndex = 1
local pathAt = 0
local pathBusy = false
local pathForceUntil = 0
local detourSign = 1
local detourUntil = 0
local stuckCount = 0
local scanMode = "ENEMY"
local longJumpEnabled = false
local sideJumpEnabled = true
local leap
local lastLeapAt = 0
local backLeapUntil = 0
local lastHumanoidState
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
local lastErrorAt = 0

local function setState(text, color)
    currentState = text
    status.Text = "● " .. text
    status.TextColor3 = color or Color3.fromRGB(105, 220, 160)
end

local function getCharacter(player)
    local character = player and player.Character
    if not character then return nil end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if humanoid and root and humanoid.Health > 0 then
        return character, humanoid, root
    end
    return nil
end

local function getSelf()
    return getCharacter(LocalPlayer)
end

local function updateRayFilter()
    local characters = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character then table.insert(characters, player.Character) end
    end
    rayParams.FilterDescendantsInstances = characters
end

local function applySpeed()
    if not speedEnabled then return end
    local _, humanoid = getSelf()
    if not humanoid then return end
    if humanoid.WalkSpeed >= StarterPlayer.CharacterWalkSpeed - 0.1 and humanoid.WalkSpeed < CONFIG.BoostSpeed then
        humanoid.WalkSpeed = CONFIG.BoostSpeed
    end
end

local function getNumberAttribute(instance, names, fallback)
    if not instance then return fallback end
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

local function getStringAttribute(instance, names)
    if not instance then return "" end
    for _, name in ipairs(names) do
        local value = instance:GetAttribute(name)
        if typeof(value) == "string" and value ~= "" then
            return string.lower(value)
        end
    end
    return ""
end

local function hasHint(value, hints)
    value = string.lower(value or "")
    for _, hint in ipairs(hints) do
        if string.find(value, hint, 1, true) then return true end
    end
    return false
end

local function getToolInfo(tool)
    local name = string.lower(tool.Name)
    local declaredType = getStringAttribute(tool, {"WeaponType", "CombatType", "Category", "Style", "ToolType"})
    local combined = name .. " " .. declaredType
    local ranged = hasHint(combined, {"ranged", "gun", "bow", "rifle", "pistol", "blaster", "projectile", "magic", "staff"})
    local sword = hasHint(combined, {"sword", "blade", "katana", "saber", "cutlass", "greatsword"})
    local fighting = hasHint(combined, {"combat", "fist", "martial", "boxing", "karate", "kung", "fight", "fighting", "style", "vo", "võ"})
    local consumable = tool:GetAttribute("IsConsumable") == true or hasHint(name, {"potion", "medkit", "heal", "food", "drink", "bandage"})
    local estimate = CONFIG.DefaultRangedRange
    if not ranged then
        local handle = tool:FindFirstChild("Handle")
        estimate = 4.5
        if handle and handle:IsA("BasePart") then
            estimate = math.clamp(math.max(handle.Size.X, handle.Size.Y, handle.Size.Z) + 2.5, 4.5, 7)
        end
    end
    local range = getNumberAttribute(tool, {"AttackRange", "Range", "Reach"}, estimate)
    if not ranged and CONFIG.HitRangeOverride > 0 then range = CONFIG.HitRangeOverride end
    local damage = getNumberAttribute(tool, {"Damage", "BaseDamage", "AttackDamage"}, 8)
    local cooldown = getNumberAttribute(tool, {"AttackCooldown", "Cooldown", "HitCooldown"}, CONFIG.DefaultCooldown)
    local priority = getNumberAttribute(tool, {"PvPPriority", "Priority"}, 0)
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
    local result = {}
    local seen = {}
    local character = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local function read(container)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Tool") and not seen[child] then
                seen[child] = true
                local data = getToolInfo(child)
                if not data.consumable and child:GetAttribute("DisableAutoPvP") ~= true then
                    table.insert(result, data)
                end
            end
        end
    end
    read(character)
    read(backpack)
    return result
end

local function chooseTool(mode)
    local bestData
    local bestScore = -math.huge
    for _, data in ipairs(getAllTools()) do
        local score = data.priority + data.damage * 0.22 - data.cooldown * 5
        if mode == "POKE" then
            score += data.range * 1.5
            if data.ranged then score += 42 end
        elseif mode == "PUNISH" then
            score += data.damage * 1.1 + data.range * 0.45
            if data.sword or data.fighting then score += 16 end
        else
            score += data.damage * 1.25 + data.range * 0.55
            if data.sword or data.fighting then score += 12 end
        end
        if score > bestScore then
            bestScore = score
            bestData = data
        end
    end
    return bestData
end

local function updateWeaponText(data)
    if not data then
        weaponInfo.Text = "CÔNG CỤ: Không tìm thấy Tool có thể sử dụng"
        return
    end
    local category = data.ranged and "TẦM XA" or (data.sword and "KIẾM" or (data.fighting and "VÕ" or "CẬN CHIẾN"))
    weaponInfo.Text = string.format("CÔNG CỤ: %s | %s | TẦM %.0f | CD %.2fs", data.name, category, data.range, data.cooldown)
end

local function equipTool(data, humanoid)
    if not data or not humanoid or not CONFIG.AutoEquip then return end
    local tool = data.tool
    if not tool or not tool.Parent then return end
    local character = LocalPlayer.Character
    if character and tool.Parent == character then
        activeTool = tool
        return
    end
    if os.clock() - lastEquip < 0.35 then return end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack and tool.Parent == backpack then
        lastEquip = os.clock()
        pcall(function() humanoid:EquipTool(tool) end)
        activeTool = tool
    end
end

local function getFlatUnit(vector, fallback)
    local flat = Vector3.new(vector.X, 0, vector.Z)
    if flat.Magnitude < 0.05 then
        local other = fallback or Vector3.new(1, 0, 0)
        other = Vector3.new(other.X, 0, other.Z)
        if other.Magnitude < 0.05 then return Vector3.new(1, 0, 0) end
        return other.Unit
    end
    return flat.Unit
end

local function getAwayAndSide(myRoot, targetRoot)
    local away = getFlatUnit(myRoot.Position - targetRoot.Position, -targetRoot.CFrame.LookVector)
    local side = Vector3.new(-away.Z, 0, away.X) * strafeSign
    return away, side
end

local function pointAroundTarget(myRoot, targetRoot, radius, sideOffset)
    local away, side = getAwayAndSide(myRoot, targetRoot)
    local targetVelocity = targetRoot.AssemblyLinearVelocity
    local lead = Vector3.new(targetVelocity.X, 0, targetVelocity.Z) * 0.12
    return targetRoot.Position + away * radius + side * (sideOffset or 0) + lead
end

local function stopMovement(humanoid)
    if not humanoid then return end
    if lastMoveMode ~= "STOP" then
        local _, _, root = getSelf()
        if root then humanoid:MoveTo(root.Position) end
        humanoid:Move(Vector3.zero, false)
        lastMovePoint = nil
        lastMoveMode = "STOP"
        lastMoveAt = os.clock()
    end
end

local function rotateFlat(direction, degrees)
    return CFrame.Angles(0, math.rad(degrees), 0):VectorToWorldSpace(direction)
end

local function probeDirection(root, direction, distance)
    distance = distance or CONFIG.ProbeDistance
    local position = root.Position
    local ahead = position + direction * distance
    if not workspace:Raycast(ahead, Vector3.new(0, -CONFIG.MaxDropDepth, 0), rayParams) then
        return "ledge"
    end
    local reach = direction * distance
    local low = workspace:Raycast(position - Vector3.new(0, 1.8, 0), reach, rayParams)
    local middle = workspace:Raycast(position, reach, rayParams)
    if low or middle then
        if workspace:Raycast(position + Vector3.new(0, 3.5, 0), reach, rayParams) then
            return "blocked"
        end
        return "jump"
    end
    return "clear"
end

local function steer(root, destination)
    local offset = Vector3.new(destination.X - root.Position.X, 0, destination.Z - root.Position.Z)
    if offset.Magnitude < 1.5 then return destination, false end
    local forward = offset.Unit
    local now = os.clock()
    local sign = now < detourUntil and detourSign or strafeSign
    local reach = math.min(CONFIG.ProbeDistance, offset.Magnitude)
    for _, angle in ipairs({0, 35, 70, 110, -35, -70, -110, 150, -150}) do
        local direction = rotateFlat(forward, angle * sign)
        local result = probeDirection(root, direction, reach)
        if result == "clear" or result == "jump" then
            if angle == 0 then return destination, result == "jump" end
            detourSign = angle > 0 and sign or -sign
            detourUntil = now + 1.2
            return root.Position + direction * 8, result == "jump"
        end
    end
    detourSign = -sign
    detourUntil = now + 1.2
    return root.Position - forward * 6, true
end

local function pathWaypoint(root, targetRoot)
    local offset = targetRoot.Position - root.Position
    local now = os.clock()
    local blocked = now < pathForceUntil or workspace:Raycast(root.Position, offset, rayParams) ~= nil
    if offset.Magnitude < CONFIG.PathTriggerDistance or not blocked then
        pathPoints = nil
        return nil
    end
    if not pathBusy and now - pathAt >= CONFIG.PathRefresh then
        pathBusy = true
        pathAt = now
        local from, to = root.Position, targetRoot.Position
        task.spawn(function()
            local path = PathfindingService:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true})
            local ok = pcall(function() path:ComputeAsync(from, to) end)
            if ok and path.Status == Enum.PathStatus.Success then
                pathPoints = path:GetWaypoints()
                pathIndex = 2
            else
                pathPoints = nil
            end
            pathBusy = false
        end)
    end
    if not pathPoints then return nil end
    while pathIndex < #pathPoints do
        local delta = pathPoints[pathIndex].Position - root.Position
        if Vector3.new(delta.X, 0, delta.Z).Magnitude >= 4 then break end
        pathIndex += 1
    end
    return pathPoints[pathIndex]
end

local function checkStuck(humanoid, root, now)
    local heading = humanoid.MoveDirection
    if heading.Magnitude > 0.1 and humanoid.FloorMaterial ~= Enum.Material.Air then
        if probeDirection(root, heading.Unit) == "jump" then humanoid.Jump = true end
    end
    if now - stuckCheckAt < 0.6 then return end
    if stuckPosition and now - stuckCheckAt < 1 and lastMoveMode ~= "STOP" and lastMovePoint then
        local moved = root.Position - stuckPosition
        local remaining = lastMovePoint - root.Position
        if Vector3.new(moved.X, 0, moved.Z).Magnitude < 1.2 and Vector3.new(remaining.X, 0, remaining.Z).Magnitude > 3 then
            stuckCount += 1
            strafeSign *= -1
            detourSign = strafeSign
            detourUntil = now + 1.2
            humanoid.Jump = true
            if stuckCount >= 2 then
                pathForceUntil = now + 4
                pathAt = 0
            end
        else
            stuckCount = 0
        end
    end
    stuckCheckAt = now
    stuckPosition = root.Position
end

local function moveToPoint(destination, mode, force)
    local _, humanoid, root = getSelf()
    if not humanoid or not root then return end
    local now = os.clock()
    local modeChanged = mode ~= lastMoveMode or not lastMovePoint
    local due = now - lastMoveAt >= CONFIG.MoveReissueInterval
    if force or modeChanged or due then
        local point, needsJump = steer(root, destination)
        humanoid:MoveTo(point)
        if needsJump and humanoid.FloorMaterial ~= Enum.Material.Air then humanoid.Jump = true end
        lastMovePoint = point
        lastMoveMode = mode
        lastMoveAt = now
    end
end

local function approach(targetRoot, destination, mode)
    local _, humanoid, root = getSelf()
    if not humanoid or not root then return end
    local waypoint = pathWaypoint(root, targetRoot)
    if waypoint then
        humanoid:MoveTo(waypoint.Position)
        if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
        lastMovePoint = waypoint.Position
        lastMoveMode = mode
        lastMoveAt = os.clock()
    else
        moveToPoint(destination, mode)
    end
end

local function faceTarget(targetRoot)
    local _, humanoid, root = getSelf()
    if not humanoid or not root then return end
    local targetPosition = Vector3.new(targetRoot.Position.X, root.Position.Y, targetRoot.Position.Z)
    if (targetPosition - root.Position).Magnitude > 0.15 then
        local oldPosition = root.Position
        root.CFrame = CFrame.lookAt(oldPosition, targetPosition)
    end
end

local function canLand(root, direction, travel)
    for _, fraction in ipairs({0.5, 1}) do
        local point = root.Position + direction * travel * fraction + Vector3.new(0, 3, 0)
        if not workspace:Raycast(point, Vector3.new(0, -CONFIG.MaxDropDepth - 3, 0), rayParams) then
            return false
        end
    end
    return true
end

local function getAirTime(humanoid)
    local gravity = math.max(workspace.Gravity, 1)
    local power = humanoid.UseJumpPower and humanoid.JumpPower or math.sqrt(2 * gravity * humanoid.JumpHeight)
    return math.clamp(2 * power / gravity, 0, 0.9)
end

local function startLeap(direction, speed, duration)
    local _, humanoid, root = getSelf()
    if not humanoid or not root then return false end
    local now = os.clock()
    local flat = Vector3.new(direction.X, 0, direction.Z)
    if flat.Magnitude < 0.1 then return false end
    flat = flat.Unit
    duration = math.min(duration or getAirTime(humanoid), getAirTime(humanoid))
    if duration <= 0.05 or humanoid.WalkSpeed <= 0 or humanoid.Sit then return false end
    if humanoid.FloorMaterial == Enum.Material.Air or now - lastLeapAt < CONFIG.LeapCooldown then return false end
    if not canLand(root, flat, speed * duration) then return false end
    lastLeapAt = now
    lastJumpAt = now
    leap = {direction = flat, speed = speed, started = now, finish = now + duration}
    humanoid.Jump = true
    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    return true
end

local function updateLeap()
    local _, humanoid, root = getSelf()
    if not humanoid or not root then
        leap = nil
        return
    end
    local now = os.clock()
    local state = humanoid:GetState()
    local jumped = state == Enum.HumanoidStateType.Jumping and lastHumanoidState ~= state
    lastHumanoidState = state
    if jumped and longJumpEnabled and not leap and humanoid.MoveDirection.Magnitude > 0.1 then
        local _, _, targetRoot = getCharacter(selectedPlayer)
        local nearTarget = running and targetRoot and (targetRoot.Position - root.Position).Magnitude < 14
        local direction = humanoid.MoveDirection.Unit
        local duration = getAirTime(humanoid)
        if not nearTarget and canLand(root, direction, CONFIG.LongJumpSpeed * duration) then
            leap = {direction = direction, speed = CONFIG.LongJumpSpeed, started = now, finish = now + duration}
        end
    end
    if not leap then return end
    local landed = now - leap.started > 0.15 and humanoid.FloorMaterial ~= Enum.Material.Air
    if now >= leap.finish or landed then
        local velocity = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(leap.direction.X * humanoid.WalkSpeed, velocity.Y, leap.direction.Z * humanoid.WalkSpeed)
        leap = nil
        return
    end
    local velocity = root.AssemblyLinearVelocity
    root.AssemblyLinearVelocity = Vector3.new(leap.direction.X * leap.speed, velocity.Y, leap.direction.Z * leap.speed)
end

local function leapAttack(myRoot, targetRoot, distance, standDistance)
    local _, humanoid = getSelf()
    if not humanoid then return false end
    local airTime = getAirTime(humanoid)
    local travel = distance - standDistance
    if airTime <= 0.05 or travel < 2 then return false end
    local cap = longJumpEnabled and CONFIG.LongJumpSpeed or CONFIG.LeapSpeed
    local speed = math.clamp(travel / airTime, 12, cap)
    return startLeap(targetRoot.Position - myRoot.Position, speed, travel / speed)
end

local function tryBackLeap(targetRoot)
    if os.clock() > backLeapUntil then return end
    local _, _, myRoot = getSelf()
    if not myRoot then return end
    local away = getFlatUnit(myRoot.Position - targetRoot.Position, -myRoot.CFrame.LookVector)
    local speed = longJumpEnabled and CONFIG.LongJumpSpeed or CONFIG.BackJumpSpeed
    for _, angle in ipairs({0, 40, -40}) do
        if startLeap(rotateFlat(away, angle), speed) then
            backLeapUntil = 0
            return
        end
    end
end

local function sideLeap(myRoot, targetRoot)
    local away = getFlatUnit(myRoot.Position - targetRoot.Position, -targetRoot.CFrame.LookVector)
    local side = Vector3.new(-away.Z, 0, away.X) * strafeSign
    local speed = longJumpEnabled and CONFIG.LongJumpSpeed or CONFIG.SideJumpSpeed
    if startLeap(side, speed) then return true end
    if startLeap(-side, speed) then
        strafeSign *= -1
        return true
    end
    return false
end

local function doJumpDodge(humanoid, now)
    if not humanoid or now - lastJumpAt < CONFIG.JumpCooldown then return end
    if humanoid.FloorMaterial ~= Enum.Material.Air then
        humanoid.Jump = true
        lastJumpAt = now
    end
end

local function retreatFrom(targetRoot, distance, mode, sideDistance)
    local _, _, myRoot = getSelf()
    if not myRoot or not targetRoot then return end
    local point = pointAroundTarget(myRoot, targetRoot, distance, sideDistance or 4)
    moveToPoint(point, mode or "RETREAT")
end

local function evadeFrom(targetRoot, humanoid, now)
    local _, _, myRoot = getSelf()
    if not myRoot or not targetRoot then return end
    local distance = (targetRoot.Position - myRoot.Position).Magnitude
    if now > evadeUntil and not leap then
        strafeSign = math.random() < 0.5 and -1 or 1
        evadeJump = math.random() < CONFIG.DodgeJumpChance
    end
    evadeUntil = now + 0.3
    local radius = distance <= 10 and CONFIG.EvadeDistance or distance + 1
    moveToPoint(pointAroundTarget(myRoot, targetRoot, radius, CONFIG.EvadeSideDistance), "EVADE")
    if sideJumpEnabled then
        sideLeap(myRoot, targetRoot)
    elseif evadeJump then
        doJumpDodge(humanoid, now)
    end
    evadeJump = false
end

local function getEscapePoint(myRoot, targetRoot)
    local away = getFlatUnit(myRoot.Position - targetRoot.Position, -targetRoot.CFrame.LookVector)
    local bestDirection
    local bestScore = -math.huge
    for index = 0, 7 do
        local direction = rotateFlat(away, index * 45)
        local result = probeDirection(myRoot, direction)
        if result == "clear" or result == "jump" then
            local score = (myRoot.Position + direction * 14 - targetRoot.Position).Magnitude
            if result == "jump" then score -= 2 end
            if escapeDirection then score += direction:Dot(escapeDirection) * 3 end
            if score > bestScore then
                bestScore = score
                bestDirection = direction
            end
        end
    end
    if not bestDirection then return myRoot.Position end
    escapeDirection = bestDirection
    local side = Vector3.new(-bestDirection.Z, 0, bestDirection.X)
    return myRoot.Position + bestDirection * 12 + side * math.sin(os.clock() * 4) * 3
end

local function getAttackRange(data)
    if not data then return CONFIG.DefaultMeleeRange end
    if data.ranged then return math.max(3.5, data.range - 0.65) end
    return math.max(3, data.range)
end

local function tryAttack(data, distance)
    if not data then return false end
    local tool = data.tool
    local character = LocalPlayer.Character
    if not tool or not character or tool.Parent ~= character or not tool.Enabled then return false end
    local now = os.clock()
    if now < (nextAttackAt[tool] or 0) then return false end
    if distance > getAttackRange(data) then return false end
    local ok = pcall(function() tool:Activate() end)
    if not ok then return false end
    nextAttackAt[tool] = now + data.cooldown
    return true
end

local function getPokeDistance(data)
    local attackRange = getAttackRange(data)
    if data and data.ranged then
        return math.max(7, math.min(attackRange * 0.78, data.range - 1.8))
    end
    return math.max(4.5, attackRange * 0.78)
end

local function markTargetRecovery()
    local now = os.clock()
    if now - lastRecoveryMark < 0.18 then return end
    lastRecoveryMark = now
    targetRecoverySerial += 1
    targetRecoveryUntil = now + CONFIG.PunishWindow
end

local function isAttackAnimation(track)
    local animation = track.Animation
    local animationId = animation and animation.AnimationId or ""
    for _, knownId in ipairs(CONFIG.TargetSwingAnimationIds) do
        if knownId ~= "" and (animationId == knownId or string.find(animationId, knownId, 1, true)) then
            return true
        end
    end
    local animationName = string.lower((animation and animation.Name) or track.Name or "")
    if hasHint(animationName, CONFIG.TargetAttackNameHints) then return true end
    local nonAttackHints = {
        "idle", "walk", "run", "jump", "fall", "land", "equip", "draw", "sheath",
        "block", "guard", "parry", "dodge", "roll", "dash", "dance", "emote",
        "swim", "climb", "sit", "death", "stun"
    }
    if CONFIG.DetectAnyActionPriority
        and targetCharacter
        and track.Priority
        and track.Priority.Value >= Enum.AnimationPriority.Action.Value
        and not track.Looped
        and not hasHint(animationName, nonAttackHints) then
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
    punishHitsLeft = 0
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
    end)
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        if isAttackAnimation(track) then
            activeSwingTracks[track] = true
        end
    end
end

local function updateTargetAttackState()
    local character = selectedPlayer and selectedPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local wasSwinging = targetSwinging
    local attrActive = false
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local attributeSources = {selectedPlayer, character, humanoid, root}
    if character then
        for _, child in ipairs(character:GetChildren()) do
            if child:IsA("Tool") then table.insert(attributeSources, child) end
        end
    end
    for _, instance in ipairs(attributeSources) do
        if instance then
            for _, attributeName in ipairs(CONFIG.TargetAttackAttributeNames) do
                if instance:GetAttribute(attributeName) == true then
                    attrActive = true
                    break
                end
            end
        end
        if attrActive then break end
    end
    targetAttributeActive = attrActive

    for track in pairs(activeSwingTracks) do
        if not track.IsPlaying then
            activeSwingTracks[track] = nil
        end
    end
    targetSwinging = targetAttributeActive or next(activeSwingTracks) ~= nil
    if wasSwinging and not targetSwinging then
        markTargetRecovery()
    end
end

local function setTarget(player)
    selectedPlayer = player
    targetButton.Text = player and ("MỤC TIÊU: " .. player.DisplayName) or "CHỌN NGƯỜI CHƠI  ▼"
    playerList.Visible = false
    lastMovePoint = nil
    lastMoveMode = ""
    lastPokeRetreatUntil = 0
    pokePhase = "WAIT"
    disconnectTargetDetector()
end

targetButton.MouseButton1Click:Connect(function()
    playerList.Visible = not playerList.Visible
    if playerList.Visible then scanPanel.Visible = false end
end)

local function rebuildPlayerList()
    for _, child in ipairs(playerList:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local count = 0
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            count += 1
            local button = makeButton(playerList, player.DisplayName .. "  (@" .. player.Name .. ")", UDim2.new(1, -6, 0, 23), UDim2.new(), Color3.fromRGB(34, 46, 67), 9)
            button.Font = Enum.Font.Gotham
            button.TextXAlignment = Enum.TextXAlignment.Left
            button.LayoutOrder = count
            button.ZIndex = 16
            button.MouseButton1Click:Connect(function() setTarget(player) end)
        end
    end
    playerList.CanvasSize = UDim2.fromOffset(0, count * 26)
end

rebuildPlayerList()

local function parsePercent(box, fallback)
    local number = tonumber(box.Text)
    if not number then number = fallback end
    number = math.clamp(number, 1, 99)
    box.Text = tostring(math.floor(number))
    return math.floor(number)
end

retreatBox.FocusLost:Connect(function()
    CONFIG.RetreatHP = parsePercent(retreatBox, CONFIG.RetreatHP)
    if CONFIG.ResumeHP <= CONFIG.RetreatHP then
        CONFIG.ResumeHP = math.min(99, CONFIG.RetreatHP + 10)
        resumeBox.Text = tostring(CONFIG.ResumeHP)
    end
end)
resumeBox.FocusLost:Connect(function()
    CONFIG.ResumeHP = parsePercent(resumeBox, CONFIG.ResumeHP)
    if CONFIG.ResumeHP <= CONFIG.RetreatHP then
        CONFIG.ResumeHP = math.min(99, CONFIG.RetreatHP + 10)
        resumeBox.Text = tostring(CONFIG.ResumeHP)
    end
end)

autoButton.MouseButton1Click:Connect(function()
    running = not running
    autoButton.Text = running and "AUTO: ON" or "AUTO: OFF"
    autoButton.BackgroundColor3 = running and Color3.fromRGB(20, 145, 95) or Color3.fromRGB(20, 88, 74)
    if not running then
        setState("IDLE", Color3.fromRGB(255, 196, 85))
        stopMovement(select(2, getSelf()))
    end
end)

boostButton.MouseButton1Click:Connect(function()
    speedEnabled = not speedEnabled
    boostButton.Text = speedEnabled and "⚡ TỐC ĐỘ: ON" or "⚡ TỐC ĐỘ: OFF"
    boostButton.BackgroundColor3 = speedEnabled and Color3.fromRGB(190, 130, 25) or Color3.fromRGB(117, 83, 25)
    if speedEnabled then
        applySpeed()
    else
        local _, humanoid = getSelf()
        if humanoid and math.abs(humanoid.WalkSpeed - CONFIG.BoostSpeed) < 0.1 then
            humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed
        end
    end
end)

local function scanOpponent(player, myRoot)
    local result = {
        player = player,
        name = player.DisplayName .. " (@" .. player.Name .. ")",
        distance = math.huge,
        alive = false,
        health = 0,
        maxHealth = 0,
        healthPercent = 0,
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
        result.healthPercent = humanoid.Health / math.max(humanoid.MaxHealth, 1) * 100
        result.state = humanoid.Health > 0 and "ALIVE" or "DEFEATED"
    end
    if root and myRoot then result.distance = (root.Position - myRoot.Position).Magnitude end

    local seenTools = {}
    local containers = {character, player:FindFirstChildOfClass("Backpack")}
    for _, container in ipairs(containers) do
        if container then
            for _, descendant in ipairs(container:GetDescendants()) do
                result.descendants += 1
                if descendant:IsA("Tool") and not seenTools[descendant] then
                    seenTools[descendant] = true
                    local data = getToolInfo(descendant)
                    table.insert(result.tools, string.format("%s [R %.0f | DMG %.0f | CD %.2f]", data.name, data.range, data.damage, data.cooldown))
                end
            end
        end
    end

    for _, instance in ipairs(character:GetDescendants()) do
        local attributes = instance:GetAttributes()
        for key, value in pairs(attributes) do
            local keyLower = string.lower(key)
            local relevant = string.find(keyLower, "attack", 1, true)
                or string.find(keyLower, "combat", 1, true)
                or string.find(keyLower, "weapon", 1, true)
                or string.find(keyLower, "stun", 1, true)
                or string.find(keyLower, "block", 1, true)
                or string.find(keyLower, "dodge", 1, true)
                or string.find(keyLower, "skill", 1, true)
            if relevant and #result.attributes < 30 then
                table.insert(result.attributes, key .. "=" .. tostring(value))
            end
            if value == true and (keyLower == "isattacking" or keyLower == "attacking" or keyLower == "inswing" or keyLower == "isstunned" or keyLower == "isblocking") then
                table.insert(result.attackFlags, key)
            end
        end
    end

    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    if animator then
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            local animation = track.Animation
            local animationId = animation and animation.AnimationId or "?"
            local animationName = animation and animation.Name or track.Name or "Animation"
            table.insert(result.animations, string.format("%s (%s, %s)", animationName, animationId, tostring(track.Priority)))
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
        table.insert(lines, string.format("\n[%d] %s | %.1f STUDS | %s | HP %.0f/%.0f (%.0f%%) | DESC %d", index, data.name, data.distance, data.state, data.health, data.maxHealth, data.healthPercent, data.descendants))
        table.insert(lines, "  TOOL: " .. (#data.tools > 0 and table.concat(data.tools, "; ") or "không thấy Tool"))
        if #data.attackFlags > 0 then table.insert(lines, "  FLAGS: " .. table.concat(data.attackFlags, ", ")) end
        if #data.attributes > 0 then table.insert(lines, "  ATTR: " .. table.concat(data.attributes, "; ")) end
        if #data.animations > 0 then table.insert(lines, "  ANIM: " .. table.concat(data.animations, "; ")) end
    end
    scanText.Text = table.concat(lines, "\n")
    scanSummary.Text = string.format("SCAN: %d đối thủ | #%d", #results, scanGeneration)
    return results
end

scanButton.MouseButton1Click:Connect(function()
    local show = not (scanPanel.Visible and scanMode == "ENEMY")
    scanMode = "ENEMY"
    scanPanel.Visible = show
    playerList.Visible = false
    if scanPanel.Visible then
        runDeepScan()
        lastDeepScan = os.clock()
    end
end)

local function runSelfScan()
    local character, humanoid, root = getSelf()
    if not character then
        scanText.Text = "Nhân vật chưa sẵn sàng."
        return
    end
    local lines = {
        "QUÉT BẢN THÂN | " .. LocalPlayer.DisplayName,
        string.format("HP %.0f/%.0f | TỐC ĐỘ %.1f", humanoid.Health, humanoid.MaxHealth, humanoid.WalkSpeed),
        string.format("NHẢY: %s %.1f", humanoid.UseJumpPower and "Power" or "Height", humanoid.UseJumpPower and humanoid.JumpPower or humanoid.JumpHeight),
        string.format("RIG %s | STATE %s", humanoid.RigType.Name, humanoid:GetState().Name),
        string.format("VỊ TRÍ %.0f, %.0f, %.0f", root.Position.X, root.Position.Y, root.Position.Z),
        "\nCÔNG CỤ:",
    }
    local tools = getAllTools()
    for _, data in ipairs(tools) do
        table.insert(lines, string.format("  %s | %s | TẦM %.1f | DMG %.0f | CD %.2f", data.name, data.ranged and "XA" or "GẦN", getAttackRange(data), data.damage, data.cooldown))
    end
    if #tools == 0 then table.insert(lines, "  không thấy Tool") end
    table.insert(lines, "\nTHUỘC TÍNH:")
    for _, instance in ipairs({LocalPlayer, character, humanoid}) do
        for key, value in pairs(instance:GetAttributes()) do
            table.insert(lines, string.format("  %s.%s = %s", instance.ClassName, key, tostring(value)))
        end
    end
    table.insert(lines, "\nANIMATION:")
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if animator then
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            table.insert(lines, string.format("  %s (%s)", track.Name, track.Animation and track.Animation.AnimationId or "?"))
        end
    end
    scanText.Text = table.concat(lines, "\n")
    scanSummary.Text = "SCAN: Bản thân"
end

selfScanButton.MouseButton1Click:Connect(function()
    local show = not (scanPanel.Visible and scanMode == "SELF")
    scanMode = "SELF"
    scanPanel.Visible = show
    playerList.Visible = false
    if show then
        runSelfScan()
        lastDeepScan = os.clock()
    end
end)

rangeBox.FocusLost:Connect(function()
    local number = tonumber(rangeBox.Text) or 0
    if number > 0 then number = math.clamp(number, 3, 30) else number = 0 end
    CONFIG.HitRangeOverride = number
    rangeBox.Text = tostring(number)
end)

longJumpButton.MouseButton1Click:Connect(function()
    longJumpEnabled = not longJumpEnabled
    longJumpButton.Text = longJumpEnabled and "NHẢY XA: ON" or "NHẢY XA: OFF"
    longJumpButton.BackgroundColor3 = longJumpEnabled and Color3.fromRGB(150, 85, 215) or Color3.fromRGB(94, 62, 130)
end)

sideJumpButton.MouseButton1Click:Connect(function()
    sideJumpEnabled = not sideJumpEnabled
    sideJumpButton.Text = sideJumpEnabled and "NHẢY NÉ: ON" or "NHẢY NÉ: OFF"
    sideJumpButton.BackgroundColor3 = sideJumpEnabled and Color3.fromRGB(36, 112, 96) or Color3.fromRGB(65, 70, 82)
end)

local oldEsp = PlayerGui:FindFirstChild(CONFIG.GuiName .. "_ESP")
if oldEsp then oldEsp:Destroy() end
local esp = Instance.new("BillboardGui")
esp.Name = CONFIG.GuiName .. "_ESP"
esp.Size = UDim2.fromOffset(84, 20)
esp.StudsOffset = Vector3.new(0, 2.2, 0)
esp.AlwaysOnTop = true
esp.ResetOnSpawn = false
esp.Enabled = false
esp.Parent = PlayerGui
local espText = makeLabel(esp, "", UDim2.new(1, 0, 0, 13), UDim2.new(), Color3.new(1, 1, 1), Enum.Font.GothamBold, 9)
espText.TextXAlignment = Enum.TextXAlignment.Center
espText.TextStrokeTransparency = 0.3
local espBack = Instance.new("Frame")
espBack.Size = UDim2.new(1, -20, 0, 4)
espBack.Position = UDim2.fromOffset(10, 14)
espBack.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
espBack.BorderSizePixel = 0
espBack.Parent = esp
local espFill = Instance.new("Frame")
espFill.Size = UDim2.fromScale(1, 1)
espFill.BorderSizePixel = 0
espFill.Parent = espBack

local function updateEsp()
    local character, humanoid, root = getCharacter(selectedPlayer)
    if not character then
        esp.Enabled = false
        return
    end
    local ratio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
    local _, _, myRoot = getSelf()
    esp.Adornee = character:FindFirstChild("Head") or root
    espText.Text = string.format("%.0f HP | %.0f st", humanoid.Health, myRoot and (root.Position - myRoot.Position).Magnitude or 0)
    espFill.Size = UDim2.fromScale(ratio, 1)
    espFill.BackgroundColor3 = Color3.fromRGB(235, 70, 70):Lerp(Color3.fromRGB(80, 220, 110), ratio)
    esp.Enabled = true
end

local function toggleMinimized()
    minimized = not minimized
    if minimized then
        for _, object in ipairs(contentObjects) do object.Visible = false end
        frame.Size = UDim2.fromOffset(CONFIG.Width, 28)
        minimizeButton.Text = "+"
    else
        frame.Size = UDim2.fromOffset(CONFIG.Width, CONFIG.Height)
        for _, object in ipairs(contentObjects) do object.Visible = true end
        scanPanel.Visible = false
        playerList.Visible = false
        minimizeButton.Text = "−"
    end
end
minimizeButton.MouseButton1Click:Connect(toggleMinimized)

local dragging = false
local dragInput
local dragStart
local startPosition
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
title.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
local dragConnection = UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end)

local heartbeatConnection
local playerAddedConnection
local playerRemovingConnection
local characterAddedConnection

closeButton.MouseButton1Click:Connect(function()
    destroyed = true
    running = false
    if speedEnabled then
        speedEnabled = false
        local _, humanoid = getSelf()
        if humanoid then humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed end
    end
    if heartbeatConnection then heartbeatConnection:Disconnect() end
    if dragConnection then dragConnection:Disconnect() end
    if playerAddedConnection then playerAddedConnection:Disconnect() end
    if playerRemovingConnection then playerRemovingConnection:Disconnect() end
    if characterAddedConnection then characterAddedConnection:Disconnect() end
    disconnectTargetDetector()
    esp:Destroy()
    gui:Destroy()
end)

playerAddedConnection = Players.PlayerAdded:Connect(rebuildPlayerList)
playerRemovingConnection = Players.PlayerRemoving:Connect(function(player)
    if selectedPlayer == player then setTarget(nil) end
    task.defer(rebuildPlayerList)
end)

local function beginPunish(now)
    punishUntil = now + CONFIG.PunishWindow
    punishHitsLeft = CONFIG.PunishMaxHits
    disengageUntil = 0
    lastPokeRetreatUntil = 0
    pokePhase = "WAIT"
end

local function strike(data, myRoot, targetRoot, humanoid, distance, mode)
    local attackRange = getAttackRange(data)
    local standDistance = data.ranged and attackRange * 0.75 or math.max(2.8, attackRange * 0.65)
    local ready = os.clock() >= (nextAttackAt[data.tool] or 0)
    if not data.ranged and ready and distance > attackRange + 0.5 and distance <= CONFIG.LeapMaxRange then
        if not workspace:Raycast(myRoot.Position, targetRoot.Position - myRoot.Position, rayParams) then
            leapAttack(myRoot, targetRoot, distance, standDistance)
        end
    end
    if distance > standDistance + 0.5 then
        approach(targetRoot, pointAroundTarget(myRoot, targetRoot, standDistance, 0), mode)
    else
        stopMovement(humanoid)
    end
    if distance <= attackRange then
        faceTarget(targetRoot)
        return tryAttack(data, distance)
    end
    return false
end

local function setPokePhase(phase)
    pokePhase = phase
    pokePhaseAt = os.clock()
end

local function meleePoke(data, myRoot, targetRoot, humanoid, distance, now)
    local attackRange = getAttackRange(data)
    local standDistance = math.max(2.8, attackRange * 0.65)
    local hold = math.max(CONFIG.PokeHoldDistance, attackRange + 5)
    local ready = now >= (nextAttackAt[data.tool] or 0)

    if pokePhase == "WAIT" and ready and distance <= CONFIG.LeapMaxRange + 1 and now - lastLeapAt >= CONFIG.LeapCooldown then
        setPokePhase("DIVE")
    end

    if pokePhase == "DIVE" then
        setState("NHẢY VÀO ĐÁNH", Color3.fromRGB(105, 220, 160))
        if distance > attackRange + 0.5 and not workspace:Raycast(myRoot.Position, targetRoot.Position - myRoot.Position, rayParams) then
            leapAttack(myRoot, targetRoot, distance, standDistance)
        end
        if distance > standDistance + 0.5 then
            approach(targetRoot, pointAroundTarget(myRoot, targetRoot, standDistance, 0), "POKE_DIVE")
        end
        local hit = false
        if distance <= attackRange then
            faceTarget(targetRoot)
            hit = tryAttack(data, distance)
        end
        if hit or now - pokePhaseAt > CONFIG.DiveTimeout then
            setPokePhase("BACK")
            backLeapUntil = now + 1
        end
        return
    end

    if pokePhase == "BACK" then
        setState("NHẢY LÙI RA", Color3.fromRGB(150, 190, 255))
        tryBackLeap(targetRoot)
        if not leap then
            retreatFrom(targetRoot, hold, "POKE_BACKOFF", 0)
        end
        if (not leap and distance >= hold - 2) or now - pokePhaseAt > 1.4 then
            setPokePhase("WAIT")
        end
        return
    end

    setState("CẤU RỈA / CHỜ NHỊP", Color3.fromRGB(105, 190, 255))
    if distance > hold + 2 then
        approach(targetRoot, pointAroundTarget(myRoot, targetRoot, hold, 0), "POKE_APPROACH")
    elseif distance < hold - 2 then
        retreatFrom(targetRoot, hold, "POKE_SPACING", 3)
    else
        moveToPoint(pointAroundTarget(myRoot, targetRoot, hold, 4), "POKE_ORBIT")
        faceTarget(targetRoot)
    end
end

local function handleRetreat(myHumanoid, targetRoot, now)
    setState("RÚT LUI / HỒI MÁU", Color3.fromRGB(255, 170, 90))
    local _, _, myRoot = getSelf()
    if not myRoot then return end
    local distance = (targetRoot.Position - myRoot.Position).Magnitude
    if distance >= CONFIG.SafeRetreatDistance then
        stopMovement(myHumanoid)
        faceTarget(targetRoot)
        return
    end
    moveToPoint(getEscapePoint(myRoot, targetRoot), "LOW_HP_RETREAT")
    if distance < 14 then doJumpDodge(myHumanoid, now) end
end

local function combatThink(now)
    if destroyed or not gui.Parent then return end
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
        stopMovement(myHumanoid)
        return
    end

    attachTargetDetector()
    updateTargetAttackState()
    updateRayFilter()
    checkStuck(myHumanoid, myRoot, now)

    local distance = (targetRoot.Position - myRoot.Position).Magnitude
    local myHP = myHumanoid.Health / math.max(myHumanoid.MaxHealth, 1) * 100
    local targetHP = targetHumanoid.Health / math.max(targetHumanoid.MaxHealth, 1) * 100
    info.Text = string.format("%s | ĐỊCH %.0f%% | BẠN %.0f%% | %.1f studs", selectedPlayer.DisplayName, targetHP, myHP, distance)

    if myHP <= CONFIG.RetreatHP then retreating = true end
    if myHP >= CONFIG.ResumeHP then retreating = false end
    if retreating then
        handleRetreat(myHumanoid, targetRoot, now)
        return
    end

    if distance > CONFIG.MaxTargetDistance then
        setState("MỤC TIÊU QUÁ XA", Color3.fromRGB(255, 196, 85))
        stopMovement(myHumanoid)
        return
    end

    if now - lastStrafeFlip >= nextStrafeInterval then
        strafeSign *= -1
        lastStrafeFlip = now
        nextStrafeInterval = CONFIG.StrafeFlipInterval * (0.5 + math.random())
    end

    if targetRecoverySerial > handledRecoverySerial and now <= targetRecoveryUntil then
        handledRecoverySerial = targetRecoverySerial
        beginPunish(now)
    end

    if targetSwinging and distance <= CONFIG.DodgeTriggerRange then
        setState("NÉ ĐÒN / CHẠY NHẢY", Color3.fromRGB(255, 190, 90))
        evadeFrom(targetRoot, myHumanoid, now)
        return
    end

    if punishUntil > now and punishHitsLeft > 0 then
        local punishTool = chooseTool("PUNISH")
        updateWeaponText(punishTool)
        if not punishTool then
            setState("KHÔNG CÓ TOOL PHẢN CÔNG", Color3.fromRGB(255, 196, 85))
            stopMovement(myHumanoid)
            return
        end
        equipTool(punishTool, myHumanoid)
        setState("PHẢN CÔNG", Color3.fromRGB(105, 235, 160))
        if strike(punishTool, myRoot, targetRoot, myHumanoid, distance, "PUNISH_APPROACH") then
            punishHitsLeft -= 1
            if punishHitsLeft <= 0 then
                punishUntil = 0
                disengageUntil = now + CONFIG.PunishRetreatDuration
                backLeapUntil = now + 0.7
            end
        end
        return
    elseif punishUntil > 0 and now >= punishUntil then
        punishUntil = 0
        punishHitsLeft = 0
        disengageUntil = now + CONFIG.PunishRetreatDuration
    end

    if disengageUntil > now then
        setState("ĐÁNH XONG / LÙI RA", Color3.fromRGB(150, 190, 255))
        retreatFrom(targetRoot, CONFIG.DisengageDistance, "POST_PUNISH_RETREAT", 5)
        tryBackLeap(targetRoot)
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
        strike(finishTool, myRoot, targetRoot, myHumanoid, distance, "FINISH_APPROACH")
        setState("DỒN ÉP MỤC TIÊU YẾU", Color3.fromRGB(255, 105, 115))
        return
    end

    local pokeTool = chooseTool("POKE")
    if not pokeTool then
        updateWeaponText(nil)
        setState("KHÔNG CÓ TOOL", Color3.fromRGB(255, 196, 85))
        stopMovement(myHumanoid)
        return
    end
    updateWeaponText(pokeTool)
    equipTool(pokeTool, myHumanoid)

    local attackRange = getAttackRange(pokeTool)

    if now < lastPokeRetreatUntil then
        setState("LÙI SAU ĐÒN", Color3.fromRGB(150, 190, 255))
        local backoff = pokeTool.ranged and getPokeDistance(pokeTool) + 3 or attackRange + 2
        retreatFrom(targetRoot, backoff, "POKE_BACKOFF", pokeTool.ranged and 3 or 0)
        tryBackLeap(targetRoot)
        return
    end

    if not pokeTool.ranged then
        meleePoke(pokeTool, myRoot, targetRoot, myHumanoid, distance, now)
        return
    end

    local preferredDistance = getPokeDistance(pokeTool)
    if distance <= attackRange then
        faceTarget(targetRoot)
        if tryAttack(pokeTool, distance) then
            lastPokeRetreatUntil = now + CONFIG.PokeRetreatDuration
        end
    end
    if distance > preferredDistance + 2 then
        setState("GIỮ TẦM / CẤU RỈA", Color3.fromRGB(105, 190, 255))
        approach(targetRoot, pointAroundTarget(myRoot, targetRoot, preferredDistance, 3), "POKE_APPROACH")
    elseif distance < preferredDistance - 2 then
        setState("LÙI VỀ GIỮ KHOẢNG CÁCH", Color3.fromRGB(150, 190, 255))
        retreatFrom(targetRoot, preferredDistance, "POKE_SPACING", 4)
    else
        setState("DI CHUYỂN VÒNG", Color3.fromRGB(105, 190, 255))
        moveToPoint(pointAroundTarget(myRoot, targetRoot, preferredDistance, 5), "POKE_ORBIT")
    end
end

heartbeatConnection = RunService.Heartbeat:Connect(function()
    if destroyed or not gui.Parent then return end
    applySpeed()
    updateLeap()
    local now = os.clock()
    if now - lastThink < CONFIG.ThinkRate then return end
    lastThink = now

    if CONFIG.AutoScanOnlyWhenPanelOpen then
        if scanPanel.Visible and now - lastDeepScan >= CONFIG.DeepScanInterval then
            lastDeepScan = now
            if scanMode == "SELF" then runSelfScan() else runDeepScan() end
        end
    elseif now - lastDeepScan >= CONFIG.DeepScanInterval then
        lastDeepScan = now
        runDeepScan()
    end

    updateEsp()
    local ok, errorMessage = pcall(combatThink, now)
    if not ok and now - lastErrorAt > 2 then
        lastErrorAt = now
        setState("AI ERROR - KIỂM TRA GAME", Color3.fromRGB(255, 105, 115))
        warn("PvP AutoBattle V8: " .. tostring(errorMessage))
    end
end)

characterAddedConnection = LocalPlayer.CharacterAdded:Connect(function()
    retreating = false
    pathPoints = nil
    leap = nil
    backLeapUntil = 0
    lastHumanoidState = nil
    stuckPosition = nil
    escapeDirection = nil
    lastMovePoint = nil
    lastMoveMode = ""
    lastMoveAt = 0
    lastPokeRetreatUntil = 0
    pokePhase = "WAIT"
    task.wait(0.5)
    if running then setState("ĐANG KHỞI ĐỘNG LẠI", Color3.fromRGB(255, 196, 85)) end
end)

setState("IDLE", Color3.fromRGB(255, 196, 85))
