--[[
    ===========================================================================
    UNIFIED AUTO COMBO HUB - HORIZONTAL GLASS EDITION (FIXED COMBO & AIM)
    ===========================================================================
    - Giao diện ngang (Horizontal) phong cách Glassmorphism hiện đại
    - Kéo thả mượt mà (PC & Mobile), nút nổi ẩn/hiện (RightControl / nút AC)
    - Nút Thu gọn (-), Ẩn/Hiện (👁), Xoá hoàn toàn (X)
    - Bỏ hoàn toàn Webhook & tối ưu chống lag (giảm tần suất quét, không loop thừa)
    - Bỏ tự động bay tới người chơi -> Bạn tự do di chuyển
    - Tự động Combo khi bạn di chuyển lại gần mục tiêu (chọn tối đa 5 người)
    - Fix triệt để Auto Combo (SendKeyEvent chuẩn Enum.KeyCode + game, chờ equip & Busy)
    - Fix triệt để Silent Aim (hỗ trợ Vector3, native Luau vector, CFrame & nested table)
    ===========================================================================
]]

repeat task.wait() until game:IsLoaded() and game.Players and game.Players.LocalPlayer

local Services = setmetatable({}, {
    __index = function(self, name)
        local ok, svc = pcall(function()
            return cloneref and cloneref(game:GetService(name)) or game:GetService(name)
        end)
        if ok and svc then
            rawset(self, name, svc)
            return svc
        end
        return game:GetService(name)
    end
})

local Players = Services.Players
local LocalPlayer = Players.LocalPlayer
local ReplicatedStorage = Services.ReplicatedStorage
local RunService = Services.RunService
local TweenService = Services.TweenService
local UserInputService = Services.UserInputService
local VirtualInputManager = Services.VirtualInputManager
local Lighting = Services.Lighting
local CoreGui = Services.CoreGui
local Workspace = Services.Workspace
local Camera = Workspace.CurrentCamera

if getgenv().UnifiedBounty_Cleanup then
    pcall(getgenv().UnifiedBounty_Cleanup)
end

-- ============================================================================
-- TRẠNG THÁI & CẤU HÌNH
-- ============================================================================
local Unloaded = false
local Connections = {}
local Threads = {}
local CreatedObjects = {}

local function TrackConn(conn)
    if conn then table.insert(Connections, conn) end
    return conn
end

local function TrackThread(th)
    if th then table.insert(Threads, th) end
    return th
end

local function TrackObj(obj)
    if obj then table.insert(CreatedObjects, obj) end
    return obj
end

local MAX_SELECTED_TARGETS = 5
local SelectedTargets = {} -- [UserId] = Player

local function GetSelectedCount()
    local c = 0
    for uid, plr in pairs(SelectedTargets) do
        if plr and plr.Parent == Players then
            c = c + 1
        else
            SelectedTargets[uid] = nil
        end
    end
    return c
end

local State = {
    -- Section 1: Auto Combo & Target List
    ComboSection = false,
    AutoCombo = false,
    ComboRange = 65,
    ComboMelee = true,
    ComboSword = true,
    ComboFruit = true,
    ComboGun = false,
    AutoEnablePvP = true,
    Team = (getgenv().Team == "Marines") and "Marines" or "Pirates",

    -- Section 2: Combat & Aim
    CombatSection = false,
    FastAttack = false,
    FruitM1 = false,
    FruitInstantKill = false,
    AutoShoot = false,
    SilentAim = false,
    PredictionAim = true,
    CameraLock = false,

    -- Section 3: Movement & Buffs
    MovementSection = false,
    Noclip = false,
    ZeroGravity = false,
    SkyHop = false,
    AutoCape = false,
    WaterWalker = false,
    BuffSection = false,
    AutoBuso = false,
    AutoKen = false,
    AutoV3 = false,
    AutoV4 = false,
    AutoDracoSoru = false,
    AutoTransform = false,

    -- Section 4: Visuals & Misc
    VisualSection = false,
    HighlightESP = false,
    BillboardESP = false,
    BoostFPS = false,
    BlackScreen = false,
    MiscSection = false,
    KillChatMsg = false,
    HopLowPing = false,
    MaxPingMs = 350,
}

local ComboSkills = {
    Melee = { "Z", "X", "C" },
    Sword = { "Z", "X" },
    ["Blox Fruit"] = { "Z", "X", "C", "V" },
    Gun = { "Z", "X" },
}

local currentTarget = nil
local sessionBountyEarned = 0
local totalKills = 0
local startTime = os.time()
local BoostFPSApplied = false
local isHopping = false

-- ============================================================================
-- HÀM TIỆN ÍCH NHẸ, KHÔNG GÂY LAG
-- ============================================================================
local function GetBounty(p)
    local ok, val = pcall(function()
        local ls = p:FindFirstChild("leaderstats")
        if ls then
            local b = ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty") or ls:FindFirstChild("Honor")
            if b then return tonumber(b.Value) or 0 end
        end
        return 0
    end)
    return ok and val or 0
end

local function FormatNumber(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    return s:reverse():gsub("%d%d%d", "%1,"):reverse():gsub("^,", "")
end

local function FormatTime(seconds)
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    return string.format("%02dh %02dm %02ds", h, m, s)
end

local function IsAlive(char)
    if not char or not char.Parent then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hrp ~= nil and hum ~= nil and hum.Health > 0
end

local function IsInSafeZone(p)
    if not p or not p.Character then return false end
    local char = p.Character
    if char:FindFirstChild("TempSafeZone") then return true end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local safeZones = Workspace:FindFirstChild("_WorldOrigin") and Workspace._WorldOrigin:FindFirstChild("SafeZones")
    if safeZones then
        for _, v in ipairs(safeZones:GetChildren()) do
            if v:IsA("BasePart") then
                local mesh = v:FindFirstChildOfClass("SpecialMesh")
                local radius = mesh and (mesh.Scale.X * 0.5) or (v.Size.X * 0.5)
                if (v.Position - hrp.Position).Magnitude <= math.max(radius, 50) then
                    return true
                end
            end
        end
    end
    return false
end

local function IsRisky()
    local ok, val = pcall(function()
        local mainGui = LocalPlayer.PlayerGui:FindFirstChild("Main")
        if mainGui then
            local bottom = mainGui:FindFirstChild("BottomHUDList")
            if bottom and bottom:FindFirstChild("InCombat") and bottom.InCombat.Visible then
                return true
            end
        end
        return false
    end)
    return ok and val
end

-- ============================================================================
-- HỆ THỐNG THÔNG BÁO GLASS NHẸ
-- ============================================================================
local NotifyGui = Instance.new("ScreenGui")
NotifyGui.Name = "GlassNotify_" .. math.random(1000, 9999)
NotifyGui.ResetOnSpawn = false
NotifyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() NotifyGui.Parent = gethui and gethui() or CoreGui end)
if not NotifyGui.Parent then NotifyGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
TrackObj(NotifyGui)

local activeNotifs = {}
local function Notify(title, msg, duration)
    if Unloaded then return end
    duration = duration or 2.5
    pcall(function()
        local frame = Instance.new("Frame", NotifyGui)
        frame.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
        frame.BackgroundTransparency = 0.2
        frame.Size = UDim2.new(0, 235, 0, 48)
        frame.Position = UDim2.new(1, 250, 1, -14)
        frame.AnchorPoint = Vector2.new(1, 1)
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
        local stroke = Instance.new("UIStroke", frame)
        stroke.Color = Color3.fromRGB(140, 195, 255)
        stroke.Transparency = 0.45
        stroke.Thickness = 1.1

        local tLbl = Instance.new("TextLabel", frame)
        tLbl.Size = UDim2.new(1, -16, 0, 18)
        tLbl.Position = UDim2.new(0, 10, 0, 5)
        tLbl.BackgroundTransparency = 1
        tLbl.Font = Enum.Font.GothamBold
        tLbl.Text = tostring(title)
        tLbl.TextSize = 11.5
        tLbl.TextColor3 = Color3.fromRGB(240, 246, 255)
        tLbl.TextXAlignment = Enum.TextXAlignment.Left

        local mLbl = Instance.new("TextLabel", frame)
        mLbl.Size = UDim2.new(1, -16, 0, 18)
        mLbl.Position = UDim2.new(0, 10, 0, 23)
        mLbl.BackgroundTransparency = 1
        mLbl.Font = Enum.Font.Gotham
        mLbl.Text = tostring(msg)
        mLbl.TextSize = 10.5
        mLbl.TextColor3 = Color3.fromRGB(185, 205, 230)
        mLbl.TextXAlignment = Enum.TextXAlignment.Left

        table.insert(activeNotifs, frame)
        for i, nf in ipairs(activeNotifs) do
            if nf and nf.Parent then
                TweenService:Create(nf, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                    Position = UDim2.new(1, -14, 1, -14 - ((i - 1) * 56))
                }):Play()
            end
        end

        task.delay(duration, function()
            for i, nf in ipairs(activeNotifs) do
                if nf == frame then table.remove(activeNotifs, i) break end
            end
            if frame and frame.Parent then
                local tw = TweenService:Create(frame, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                    Position = UDim2.new(1, 250, frame.Position.Y.Scale, frame.Position.Y.Offset)
                })
                tw:Play()
                tw.Completed:Connect(function() frame:Destroy() end)
            end
        end)
    end)
end

-- ============================================================================
-- TÌM MỤC TIÊU TỪ DANH SÁCH CHỌN (TỐI ĐA 5 NGƯỜI) HOẶC GẦN NHẤT
-- ============================================================================
local enemyHistory = {}
local PREDICT_RATIO = 65 / 140

local function GetPredictedPosition(target)
    if not target or not target.Character then return nil end
    local tPart = target.Character:FindFirstChild("HumanoidRootPart") or target.Character:FindFirstChild("Head")
    local tHum = target.Character:FindFirstChildOfClass("Humanoid")
    if not tPart then return nil end

    local curTime = tick()
    local curPos = tPart.Position
    if not enemyHistory[target.Name] then
        enemyHistory[target.Name] = { lastPos = curPos, lastTime = curTime, speeds = {} }
        return curPos
    end

    local data = enemyHistory[target.Name]
    local dT = curTime - data.lastTime
    local predictedPos = curPos

    if dT > 0.04 then
        local distMoved = (curPos - data.lastPos).Magnitude
        local currentSpeed = math.min(distMoved / dT, 350)
        table.insert(data.speeds, currentSpeed)
        if #data.speeds > 6 then table.remove(data.speeds, 1) end

        local sum = 0
        for _, s in ipairs(data.speeds) do sum = sum + s end
        local avgSpd = sum / #data.speeds

        local moveDir = distMoved > 0 and (curPos - data.lastPos).Unit or Vector3.zero
        data.lastPos = curPos
        data.lastTime = curTime

        local horizontalDir = Vector3.zero
        if avgSpd > 0.5 then
            if tHum and tHum.MoveDirection.Magnitude > 0 then
                horizontalDir = Vector3.new(tHum.MoveDirection.X, 0, tHum.MoveDirection.Z).Unit
            else
                local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
                if flat.Magnitude > 0 then horizontalDir = flat.Unit end
            end
        end

        local px = curPos.X + (horizontalDir.X * avgSpd * PREDICT_RATIO)
        local pz = curPos.Z + (horizontalDir.Z * avgSpd * PREDICT_RATIO)
        local py = curPos.Y
        if tHum and tHum.FloorMaterial == Enum.Material.Air then
            local vy = math.clamp(tPart.AssemblyLinearVelocity.Y, -250, 250)
            py = curPos.Y + (vy * PREDICT_RATIO) + (0.5 * (-Workspace.Gravity) * (PREDICT_RATIO ^ 2))
        end

        if px == px and py == py and pz == pz then
            predictedPos = Vector3.new(px, py, pz)
        end
    end

    return predictedPos
end

local function IsValidTarget(p)
    if not p or p == LocalPlayer or p.Parent ~= Players then return false end
    if LocalPlayer.Team and LocalPlayer.Team.Name == "Marines" and p.Team and p.Team.Name == "Marines" then
        return false
    end
    if not p.Character or not IsAlive(p.Character) then return false end
    if IsInSafeZone(p) then return false end
    if p:GetAttribute("PvpDisabled") == true then return false end
    return true
end

local function GetActiveTarget(maxRange)
    local localHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not localHrp then return nil, math.huge end

    local hasSelected = GetSelectedCount() > 0
    local best, bestDist = nil, math.huge

    if hasSelected then
        for _, plr in pairs(SelectedTargets) do
            if IsValidTarget(plr) then
                local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local d = (localHrp.Position - hrp.Position).Magnitude
                    if d < bestDist and (not maxRange or d <= maxRange) then
                        bestDist = d
                        best = plr
                    end
                end
            end
        end
    else
        for _, plr in ipairs(Players:GetPlayers()) do
            if IsValidTarget(plr) then
                local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local d = (localHrp.Position - hrp.Position).Magnitude
                    if d < bestDist and (not maxRange or d <= maxRange) then
                        bestDist = d
                        best = plr
                    end
                end
            end
        end
    end

    return best, bestDist
end

-- ============================================================================
-- VISUALS & ESP (CHỐNG LAG: CHỈ CẬP NHẬT KHI BẬT & TIẾT KIỆM CPU)
-- ============================================================================
local ESPhighlight = Instance.new("Highlight")
ESPhighlight.Name = "GlassMacroESP"
ESPhighlight.FillColor = Color3.fromRGB(255, 70, 90)
ESPhighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
ESPhighlight.FillTransparency = 0.55
ESPhighlight.Enabled = false
ESPhighlight.Parent = CoreGui
TrackObj(ESPhighlight)

local TracerLine = Instance.new("LineHandleAdornment")
TracerLine.Name = "GlassMacroTracer"
TracerLine.Color3 = Color3.fromRGB(110, 195, 255)
TracerLine.Thickness = 3
TracerLine.ZIndex = 10
TracerLine.AlwaysOnTop = true
TracerLine.Visible = false
TracerLine.Parent = CoreGui
TrackObj(TracerLine)

local BillboardESP = Instance.new("BillboardGui")
BillboardESP.Name = "GlassBillboardESP"
BillboardESP.AlwaysOnTop = true
BillboardESP.Size = UDim2.fromOffset(220, 48)
BillboardESP.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
BillboardESP.Enabled = false
BillboardESP.ResetOnSpawn = false
BillboardESP.Parent = LocalPlayer:WaitForChild("PlayerGui")
TrackObj(BillboardESP)

local BillboardLabel = Instance.new("TextLabel", BillboardESP)
BillboardLabel.Size = UDim2.fromScale(1, 1)
BillboardLabel.BackgroundColor3 = Color3.fromRGB(15, 20, 30)
BillboardLabel.BackgroundTransparency = 0.25
BillboardLabel.TextColor3 = Color3.fromRGB(255, 225, 115)
BillboardLabel.TextStrokeTransparency = 0.4
BillboardLabel.Font = Enum.Font.GothamBold
BillboardLabel.TextSize = 12
Instance.new("UICorner", BillboardLabel).CornerRadius = UDim.new(0, 8)

local BlackScreenGui = Instance.new("ScreenGui")
BlackScreenGui.Name = "GlassBlackScreen"
BlackScreenGui.ResetOnSpawn = false
BlackScreenGui.Enabled = false
BlackScreenGui.DisplayOrder = 5
pcall(function() BlackScreenGui.Parent = CoreGui end)
if not BlackScreenGui.Parent then BlackScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
TrackObj(BlackScreenGui)

local bsFrame = Instance.new("Frame", BlackScreenGui)
bsFrame.Size = UDim2.new(1.5, 0, 1.5, 0)
bsFrame.Position = UDim2.new(-0.25, 0, -0.25, 0)
bsFrame.BackgroundColor3 = Color3.fromRGB(8, 10, 15)
bsFrame.BorderSizePixel = 0

local bsTitle = Instance.new("TextLabel", BlackScreenGui)
bsTitle.Size = UDim2.new(0, 500, 0, 45)
bsTitle.Position = UDim2.new(0.5, 0, 0.3, 0)
bsTitle.AnchorPoint = Vector2.new(0.5, 0.5)
bsTitle.BackgroundTransparency = 1
bsTitle.Font = Enum.Font.GothamBold
bsTitle.Text = "AUTO COMBO HUB - BLACK SCREEN"
bsTitle.TextSize = 22
bsTitle.TextColor3 = Color3.fromRGB(220, 235, 255)

local bsStats = Instance.new("TextLabel", BlackScreenGui)
bsStats.Size = UDim2.new(0, 600, 0, 90)
bsStats.Position = UDim2.new(0.5, 0, 0.48, 0)
bsStats.AnchorPoint = Vector2.new(0.5, 0.5)
bsStats.BackgroundTransparency = 1
bsStats.Font = Enum.Font.Gotham
bsStats.Text = ""
bsStats.TextSize = 16
bsStats.TextColor3 = Color3.fromRGB(185, 200, 220)

local function ApplyBoostFPS()
    if BoostFPSApplied then return end
    BoostFPSApplied = true
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    pcall(function()
        local t = Workspace.Terrain
        t.WaterWaveSize, t.WaterWaveSpeed = 0, 0
        t.WaterReflectance = 0
        t.WaterTransparency = 1
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        for _, e in ipairs(Lighting:GetChildren()) do
            if e:IsA("BlurEffect") or e:IsA("SunRaysEffect") or e:IsA("ColorCorrectionEffect") or e:IsA("BloomEffect") or e:IsA("DepthOfFieldEffect") then
                e.Enabled = false
            end
        end
    end)
    task.spawn(function()
        local count = 0
        for _, inst in ipairs(Workspace:GetDescendants()) do
            if Unloaded or not State.BoostFPS then break end
            if inst:IsA("BasePart") and inst.Transparency < 1 then
                inst.CastShadow = false
                inst.Reflectance = 0
                inst.Material = Enum.Material.SmoothPlastic
            elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
                inst.Enabled = false
            elseif inst:IsA("Decal") or inst:IsA("Texture") then
                inst.Transparency = 1
            end
            count = count + 1
            if count % 120 == 0 then task.wait(0.03) end
        end
    end)
    Notify("Boost FPS", "Đã bật tối ưu đồ hoạ mượt!", 2.5)
end

-- Vòng lặp cập nhật mục tiêu & Prediction (20Hz - siêu nhẹ, không gây lag)
TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(0.05)
        local tgt = GetActiveTarget(nil)
        currentTarget = tgt
        getgenv().CurrentTarget = tgt
        getgenv().targ = tgt

        local tChar = tgt and tgt.Parent and tgt.Character
        local tRoot = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("UpperTorso") or tChar:FindFirstChild("Head"))
        local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
        getgenv().CurrentTargetPart = tRoot

        if tRoot and tHum and tHum.Health > 0 and (State.SilentAim or State.PredictionAim or State.AutoCombo or State.AutoShoot) then
            local ok, pPos = pcall(GetPredictedPosition, tgt)
            if ok and pPos and pPos.Magnitude < 1e7 then
                getgenv().LatestPredictedPos = pPos
                getgenv().SilentAimPlayer = pPos
                local camPos = Camera.CFrame.Position
                if (pPos - camPos).Magnitude > 0.01 then
                    getgenv().MacroAimPos = CFrame.lookAt(pPos, pPos + (pPos - camPos).Unit)
                else
                    getgenv().MacroAimPos = CFrame.new(pPos)
                end
            else
                getgenv().LatestPredictedPos = tRoot.Position
                getgenv().MacroAimPos = tRoot.CFrame
                getgenv().SilentAimPlayer = tRoot.Position
            end
        else
            getgenv().LatestPredictedPos = nil
            getgenv().MacroAimPos = nil
            getgenv().SilentAimPlayer = nil
        end

        -- Billboard ESP
        if State.BillboardESP and tChar and tRoot and tHum and tHum.Health > 0 then
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local dist = myRoot and math.floor((myRoot.Position - tRoot.Position).Magnitude + 0.5) or 0
            local hp = math.max(0, math.floor(tHum.Health))
            local maxHp = math.max(1, math.floor(tHum.MaxHealth))
            BillboardESP.Adornee = tChar:FindFirstChild("Head") or tRoot
            BillboardESP.Enabled = true
            BillboardLabel.Text = string.format("%s\n%dm | HP: %d/%d (%.0f%%)", tgt.Name, dist, hp, maxHp, (hp / maxHp) * 100)
        else
            BillboardESP.Enabled = false
            BillboardESP.Adornee = nil
        end

        -- Black Screen stats
        BlackScreenGui.Enabled = State.BlackScreen
        if State.BlackScreen then
            local tStr = tgt and (tgt.Name .. " (" .. FormatNumber(GetBounty(tgt)) .. "$)") or "Đang chờ..."
            bsStats.Text = string.format(
                "Target: %s\nBounty Earned: +%s$ | Kills: %d\nTime: %s",
                tStr, FormatNumber(sessionBountyEarned), totalKills, FormatTime(os.time() - startTime)
            )
        end
    end
end))

-- RenderStepped chỉ xử lý Camera Lock & Tracer khi được bật
TrackConn(RunService.RenderStepped:Connect(function()
    if Unloaded then return end
    if not State.CameraLock and not State.HighlightESP then
        if ESPhighlight.Enabled then ESPhighlight.Enabled = false end
        if TracerLine.Visible then TracerLine.Visible = false end
        return
    end

    local tgt = currentTarget
    local tChar = tgt and tgt.Parent and tgt.Character
    local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")

    if State.HighlightESP and tChar and tRoot and tHum and tHum.Health > 0 then
        local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        ESPhighlight.Adornee = tChar
        ESPhighlight.Enabled = true
        if myRoot then
            TracerLine.Adornee = myRoot
            TracerLine.Length = (myRoot.Position - tRoot.Position).Magnitude
            TracerLine.CFrame = CFrame.lookAt(Vector3.zero, myRoot.CFrame:PointToObjectSpace(tRoot.Position))
            TracerLine.Visible = true
        else
            TracerLine.Visible = false
        end
    else
        ESPhighlight.Enabled = false
        ESPhighlight.Adornee = nil
        TracerLine.Visible = false
    end

    if State.CameraLock and tRoot and tHum and tHum.Health > 0 then
        local myHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if myHum and myHum.Health > 0 then
            local aimPart = tChar:FindFirstChild("Head") or tRoot
            local camPos = Camera.CFrame.Position
            if (aimPart.Position - camPos).Magnitude > 0.1 then
                Camera.CFrame = CFrame.lookAt(camPos, aimPart.Position)
            end
        end
    end
end))

-- ============================================================================
-- SILENT AIM HOOK (HỖ TRỢ ĐẦY ĐỦ Vector3, Luau vector, CFrame & TABLE)
-- ============================================================================
local function toNativeVector(pos)
    if vector and type(vector.create) == "function" then
        return vector.create(pos.X, pos.Y, pos.Z)
    end
    return pos
end

pcall(function()
    local MT = getrawmetatable(game)
    if not MT then return end
    local OldNameCall = MT.__namecall
    local OldIndex = MT.__index
    local PlayerMouse = LocalPlayer:GetMouse()

    setreadonly(MT, false)

    MT.__index = newcclosure(function(self, key)
        if not Unloaded and State.SilentAim and (key == "Hit" or key == "Target") and not checkcaller() and self == PlayerMouse then
            local targetPart = getgenv().CurrentTargetPart
            if targetPart then
                if key == "Hit" then
                    if State.PredictionAim and getgenv().MacroAimPos then
                        return getgenv().MacroAimPos
                    end
                    return targetPart.CFrame
                elseif key == "Target" then
                    return targetPart
                end
            end
        end
        return OldIndex(self, key)
    end)

    MT.__namecall = newcclosure(function(self, ...)
        local Method = getnamecallmethod()
        if not Unloaded and State.SilentAim and (Method == "FireServer" or Method == "InvokeServer") and not checkcaller() then
            local rawTarget = getgenv().CurrentTargetPart
            if rawTarget then
                local Args = { ... }
                local firePos = (State.PredictionAim and getgenv().LatestPredictedPos) or rawTarget.Position
                local fireCF = (State.PredictionAim and getgenv().MacroAimPos) or rawTarget.CFrame

                local function rewriteTable(tbl)
                    for k, v in pairs(tbl) do
                        local tv = typeof(v)
                        if tv == "Vector3" then
                            tbl[k] = firePos
                        elseif tv == "vector" then
                            tbl[k] = toNativeVector(firePos)
                        elseif tv == "CFrame" then
                            tbl[k] = fireCF
                        elseif tv == "table" then
                            rewriteTable(v)
                        end
                    end
                end

                if Method == "FireServer" and typeof(self) == "Instance" and (self.Name == "RemoteEvent" or self.ClassName == "RemoteEvent") then
                    local arg1str = tostring(Args[1])
                    if arg1str ~= "true" and arg1str ~= "false" then
                        for i, v in ipairs(Args) do
                            local tv = typeof(v)
                            if tv == "Vector3" then
                                Args[i] = firePos
                            elseif tv == "vector" then
                                Args[i] = toNativeVector(firePos)
                            elseif tv == "CFrame" then
                                Args[i] = fireCF
                            elseif tv == "table" then
                                rewriteTable(v)
                            end
                        end
                        return OldNameCall(self, unpack(Args))
                    end
                elseif Method == "InvokeServer" and typeof(self) == "Instance" and self.ClassName == "RemoteFunction" then
                    local skill = tostring(Args[1])
                    local isSkill = (type(skill) == "string" and #skill == 1 and skill:match("%u") ~= nil)
                    for i, v in ipairs(Args) do
                        local tv = typeof(v)
                        if tv == "Vector3" then
                            Args[i] = firePos
                        elseif tv == "vector" then
                            Args[i] = toNativeVector(firePos)
                        elseif tv == "CFrame" then
                            Args[i] = fireCF
                        elseif tv == "Instance" and (v:IsA("BasePart") or v:IsA("Model")) then
                            Args[i] = rawTarget
                        elseif tv == "table" then
                            rewriteTable(v)
                        end
                    end
                    if isSkill and (typeof(Args[2]) == "Vector3" or typeof(Args[2]) == "vector" or typeof(Args[2]) == "CFrame") then
                        Args[3] = rawTarget
                    end
                    return OldNameCall(self, unpack(Args))
                end
            end
        end
        return OldNameCall(self, ...)
    end)

    setreadonly(MT, true)
end)

-- ============================================================================
-- TỰ ĐỘNG COMBO KHI DI CHUYỂN LẠI GẦN NGƯỜI CHƠI (CHỈ DÙNG KHI ĐẾN GẦN)
-- ============================================================================
TrackThread(task.spawn(function()
    local function pressKey(k, hold)
        pcall(function()
            local kc = Enum.KeyCode[k] or k
            VirtualInputManager:SendKeyEvent(true, kc, false, game)
            task.wait(hold or 0.06)
            VirtualInputManager:SendKeyEvent(false, kc, false, game)
        end)
    end

    local function equipType(tooltip)
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return nil end
        for _, item in ipairs(char:GetChildren()) do
            if item:IsA("Tool") and item.ToolTip == tooltip then return item.Name end
        end
        for _, item in ipairs(LocalPlayer.Backpack:GetChildren()) do
            if item:IsA("Tool") and item.ToolTip == tooltip then
                hum:EquipTool(item)
                task.wait(0.08)
                return item.Name
            end
        end
        return nil
    end

    local function isSkillReady(toolName, key)
        local skillsFolder = LocalPlayer.PlayerGui:FindFirstChild("Main") and LocalPlayer.PlayerGui.Main:FindFirstChild("Skills")
        local skillGui = skillsFolder and skillsFolder:FindFirstChild(toolName)
        if not skillGui then return true end
        local keyFrame = skillGui:FindFirstChild(key)
        local cdGui = keyFrame and keyFrame:FindFirstChild("Cooldown")
        if not cdGui then return true end
        return cdGui.AbsoluteSize.X <= 1
    end

    local function waitNotBusy()
        local char = LocalPlayer.Character
        if not char then return end
        local busy = char:FindFirstChild("Busy")
        local t0 = tick()
        while busy and busy.Value and (tick() - t0 < 0.45) and not Unloaded and State.AutoCombo do
            task.wait(0.03)
        end
    end

    while not Unloaded do
        if not State.AutoCombo then
            task.wait(0.25)
            continue
        end

        task.wait(0.06)
        local range = tonumber(State.ComboRange) or 65
        local tgt, dist = GetActiveTarget(range)
        if tgt and IsAlive(LocalPlayer.Character) and not _G.IsSkyHopping then
            currentTarget = tgt
            getgenv().CurrentTarget = tgt
            getgenv().targ = tgt

            local tChar = tgt.Character
            local tRoot = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Head"))
            if tRoot then
                getgenv().CurrentTargetPart = tRoot
            end

            local order = {}
            if State.ComboMelee then table.insert(order, "Melee") end
            if State.ComboSword then table.insert(order, "Sword") end
            if State.ComboFruit then table.insert(order, "Blox Fruit") end
            if State.ComboGun then table.insert(order, "Gun") end

            for _, weaponType in ipairs(order) do
                if Unloaded or not State.AutoCombo then break end
                local checkTgt, checkDist = GetActiveTarget(range)
                if not checkTgt or checkDist > range then break end

                local toolName = equipType(weaponType)
                if toolName and ComboSkills[weaponType] then
                    for _, key in ipairs(ComboSkills[weaponType]) do
                        if Unloaded or not State.AutoCombo then break end
                        local stillTgt, stillDist = GetActiveTarget(range)
                        if not stillTgt or stillDist > range then break end

                        if isSkillReady(toolName, key) then
                            waitNotBusy()
                            pressKey(key, weaponType == "Blox Fruit" and 0.08 or 0.05)
                            task.wait(0.14)
                        end
                    end
                end
            end
        end
    end
end))

-- ============================================================================
-- FAST ATTACK, FRUIT M1, AUTO SHOOT (CHỈ CHẠY KHI BẬT, KHÔNG SPAM KHI TẮT)
-- ============================================================================
TrackThread(task.spawn(function()
    local Modules = ReplicatedStorage:FindFirstChild("Modules")
    local Net = Modules and Modules:FindFirstChild("Net")
    local RegisterAttack = Net and Net:FindFirstChild("RE/RegisterAttack")
    local RegisterHit = Net and Net:FindFirstChild("RE/RegisterHit")

    while not Unloaded do
        if not State.FastAttack then
            task.wait(0.25)
            continue
        end
        task.wait(0.1)
        pcall(function()
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local tool = char and char:FindFirstChildOfClass("Tool")
            if not root or not hum or hum.Health <= 0 or not tool then return end

            local hits = {}
            for _, folderName in ipairs({ "Characters", "Enemies" }) do
                local folder = Workspace:FindFirstChild(folderName)
                if folder then
                    for _, model in ipairs(folder:GetChildren()) do
                        if model ~= char and model:IsA("Model") then
                            local mHum = model:FindFirstChildOfClass("Humanoid")
                            local mPart = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
                            if mHum and mHum.Health > 0 and mPart and (mPart.Position - root.Position).Magnitude <= 85 then
                                table.insert(hits, { model, mPart })
                                if #hits >= 4 then break end
                            end
                        end
                    end
                end
                if #hits >= 4 then break end
            end

            if #hits > 0 and RegisterAttack and RegisterHit then
                RegisterAttack:FireServer(-math.huge)
                RegisterHit:FireServer(hits[1][2], hits)
            end
        end)
    end
end))

TrackThread(task.spawn(function()
    local maxVec = Vector3.new(-9e30, -9e30, -9e30)
    while not Unloaded do
        if not (State.FruitM1 or State.FruitInstantKill) then
            task.wait(0.25)
            continue
        end
        task.wait(0.1)
        pcall(function()
            local char = LocalPlayer.Character
            local myHRP = char and char:FindFirstChild("HumanoidRootPart")
            if not myHRP then return end

            local fruit
            for _, t in ipairs(char:GetChildren()) do
                if t:IsA("Tool") and t.ToolTip == "Blox Fruit" then fruit = t break end
            end
            if not fruit then
                for _, t in ipairs(LocalPlayer.Backpack:GetChildren()) do
                    if t:IsA("Tool") and t.ToolTip == "Blox Fruit" then fruit = t break end
                end
            end
            local remote = fruit and fruit:FindFirstChild("LeftClickRemote")
            if not fruit or not remote then return end

            local hasSelected = GetSelectedCount() > 0
            local targets = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and (not hasSelected or SelectedTargets[p.UserId]) and IsAlive(p.Character) then
                    local tHrp = p.Character:FindFirstChild("HumanoidRootPart")
                    if tHrp and (tHrp.Position - myHRP.Position).Magnitude < 400 then
                        table.insert(targets, tHrp)
                    end
                end
            end

            for _, tHrp in ipairs(targets) do
                local dir = (tHrp.Position - myHRP.Position).Unit
                local fireDir = State.FruitInstantKill and maxVec or dir
                pcall(function() remote:FireServer(fireDir, 4, true) end)
            end
        end)
    end
end))

TrackThread(task.spawn(function()
    local Modules = ReplicatedStorage:FindFirstChild("Modules")
    local Net = Modules and Modules:FindFirstChild("Net")
    local ShootGunEvent = Net and Net:FindFirstChild("RE/ShootGunEvent")
    local lastShoot = 0

    while not Unloaded do
        if not State.AutoShoot then
            task.wait(0.25)
            continue
        end
        task.wait(0.05)
        pcall(function()
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local tool = char and char:FindFirstChildOfClass("Tool")
            if not hum or hum.Health <= 0 or not tool or tool.ToolTip ~= "Gun" then return end

            local targetPart = getgenv().CurrentTargetPart
            if not targetPart then return end

            local cd = (tool:FindFirstChild("Cooldown") and tool.Cooldown.Value) or 0.25
            if tick() - lastShoot < cd then return end
            lastShoot = tick()

            local targetPos = getgenv().LatestPredictedPos or targetPart.Position
            if tool:FindFirstChild("RemoteEvent") then
                tool.RemoteEvent:FireServer("TAP", targetPos)
            end
            if ShootGunEvent then
                ShootGunEvent:FireServer(targetPos, { targetPart })
            end
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
            task.wait(0.01)
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
        end)
    end
end))

-- ============================================================================
-- DI CHUYỂN, PHÒNG THỦ, TỘC & HAKI
-- ============================================================================
TrackConn(RunService.Stepped:Connect(function()
    if Unloaded or not State.Noclip then return end
    local char = LocalPlayer.Character
    if char then
        for _, v in ipairs(char:GetDescendants()) do
            if v:IsA("BasePart") and v.CanCollide then
                v.CanCollide = false
            end
        end
    end
end))

TrackConn(RunService.Heartbeat:Connect(function()
    if Unloaded then return end
    if State.ZeroGravity then
        Workspace.Gravity = 0
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            local vel = hrp.AssemblyLinearVelocity
            if vel.Y < 0 then
                hrp.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z)
            end
        end
    elseif Workspace.Gravity == 0 then
        Workspace.Gravity = 196.2
    end
end))

_G.IsSkyHopping = false
TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(0.2)
        if State.SkyHop then
            pcall(function()
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 and hum.MaxHealth > 0 then
                    local hpRatio = hum.Health / hum.MaxHealth
                    if hpRatio < 0.4 and not _G.IsSkyHopping then
                        _G.IsSkyHopping = true
                        hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y + 1800, hrp.Position.Z)
                        Notify("Sky Hop", "Máu thấp (<40%), bay lên hồi máu!", 2.5)
                    elseif hpRatio >= 0.7 and _G.IsSkyHopping then
                        _G.IsSkyHopping = false
                    end
                end
            end)
        else
            _G.IsSkyHopping = false
        end
    end
end))

local SpeedAccessories = {
    "Pilot Helmet", "Hunter Cape (Black)", "Hunter Cape (Green)",
    "Hunter Cape (Red)", "Bandanna (Black)", "Dojo Belt (Black)", "Swan Glasses"
}

TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(1.5)
        if State.AutoCape then
            pcall(function()
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local bp = LocalPlayer:FindFirstChild("Backpack")
                if not hum or hum.Health <= 0 or not bp then return end
                for _, name in ipairs(SpeedAccessories) do
                    local tool = bp:FindFirstChild(name)
                    if tool and tool:IsA("Tool") then
                        hum:EquipTool(tool)
                        break
                    end
                end
            end)
        end

        if State.WaterWalker then
            pcall(function()
                local water = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("WaterBase-Plane")
                if water then water.Size = Vector3.new(2048, 112, 2048) end
            end)
        end
    end
end))

TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(0.6)
        local char = LocalPlayer.Character
        if not IsAlive(char) then continue end

        if State.AutoBuso and not char:FindFirstChild("HasBuso") then
            pcall(function() ReplicatedStorage.Remotes.CommF_:InvokeServer("Buso") end)
        end
        if State.AutoKen and not char:FindFirstChild("HasObservation") then
            pcall(function() ReplicatedStorage.Remotes.CommE:FireServer("Ken", true) end)
        end
        if State.AutoV3 and currentTarget and IsAlive(currentTarget.Character) then
            pcall(function()
                if (char.HumanoidRootPart.Position - currentTarget.Character.HumanoidRootPart.Position).Magnitude <= (tonumber(State.ComboRange) or 65) then
                    ReplicatedStorage.Remotes.CommE:FireServer("ActivateAbility")
                end
            end)
        end
        if State.AutoV4 and char:FindFirstChild("RaceEnergy") and char.RaceEnergy.Value >= 1 then
            pcall(function()
                local awk = LocalPlayer.Backpack:FindFirstChild("Awakening") or char:FindFirstChild("Awakening")
                if awk and awk:FindFirstChild("RemoteFunction") then
                    awk.RemoteFunction:InvokeServer(true)
                end
            end)
        end
        if State.AutoDracoSoru and currentTarget and IsAlive(currentTarget.Character) then
            pcall(function()
                if (char.HumanoidRootPart.Position - currentTarget.Character.HumanoidRootPart.Position).Magnitude < 150 then
                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.R, false, game)
                    task.wait(0.05)
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.R, false, game)
                end
            end)
        end
        if State.AutoTransform then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.V, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.V, false, game)
            end)
        end
    end
end))

-- Auto Enable PvP + Bounty Counter + Low Ping Hop (Không có Webhook!)
local function HopServer()
    if isHopping or Unloaded then return end
    isHopping = true
    Notify("Server Hop", "Đang tìm server mới...", 3)
    task.spawn(function()
        if IsRisky() then
            while IsRisky() and not Unloaded do task.wait(1) end
        end
        if Unloaded then isHopping = false return end
        local sb = ReplicatedStorage:FindFirstChild("__ServerBrowser")
        if sb then
            for page = 1, 15 do
                local ok, servers = pcall(function() return sb:InvokeServer(page) end)
                if ok and type(servers) == "table" then
                    for jobId, info in pairs(servers) do
                        if jobId ~= game.JobId and type(info) == "table" and (info.Count or 0) >= 6 and (info.Count or 0) <= 11 then
                            pcall(function() sb:InvokeServer("teleport", jobId) end)
                            isHopping = false
                            return
                        end
                    end
                end
                task.wait(0.1)
            end
        end
        isHopping = false
    end)
end

local lastBounty = GetBounty(LocalPlayer)
TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(1.5)
        if State.AutoEnablePvP then
            pcall(function()
                if LocalPlayer:GetAttribute("PvpDisabled") == true then
                    ReplicatedStorage.Remotes.CommF_:InvokeServer("EnablePvp")
                end
            end)
        end

        pcall(function()
            local cur = GetBounty(LocalPlayer)
            if lastBounty > 0 and cur > lastBounty then
                local gained = cur - lastBounty
                sessionBountyEarned = sessionBountyEarned + gained
                totalKills = totalKills + 1
                if State.KillChatMsg then
                    local tName = currentTarget and currentTarget.Name or "Target"
                    local msg = "GG " .. tName .. " (+" .. FormatNumber(gained) .. ")"
                    local tcs = Services.TextChatService
                    if tcs and tcs.ChatVersion == Enum.ChatVersion.TextChatService then
                        tcs.TextChannels.RBXGeneral:SendAsync(msg)
                    end
                end
            end
            lastBounty = cur
        end)

        if State.HopLowPing then
            pcall(function()
                local pingMs = math.round(LocalPlayer:GetNetworkPing() * 1000)
                if pingMs > (tonumber(State.MaxPingMs) or 350) then
                    HopServer()
                end
            end)
        end
    end
end))

-- ============================================================================
-- GIAO DIỆN NGANG KIỂU GLASS (HORIZONTAL GLASSMORPHISM UI)
-- ============================================================================
local MainGui = Instance.new("ScreenGui")
MainGui.Name = "GlassAutoComboUI_" .. math.random(1000, 9999)
MainGui.ResetOnSpawn = false
MainGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
MainGui.DisplayOrder = 9999
pcall(function() MainGui.Parent = gethui and gethui() or CoreGui end)
if not MainGui.Parent then MainGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
TrackObj(MainGui)
getgenv().MainUI = MainGui

-- Nút nổi Glass Bật/Tắt UI
local FloatBtn = Instance.new("TextButton", MainGui)
FloatBtn.Name = "GlassFloatingToggle"
FloatBtn.Size = UDim2.new(0, 44, 0, 44)
FloatBtn.Position = UDim2.new(0, 16, 0.5, -22)
FloatBtn.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
FloatBtn.BackgroundTransparency = 0.2
FloatBtn.Text = "AC"
FloatBtn.Font = Enum.Font.GothamBold
FloatBtn.TextSize = 14
FloatBtn.TextColor3 = Color3.fromRGB(145, 205, 255)
FloatBtn.AutoButtonColor = false
Instance.new("UICorner", FloatBtn).CornerRadius = UDim.new(1, 0)
local floatStroke = Instance.new("UIStroke", FloatBtn)
floatStroke.Color = Color3.fromRGB(150, 205, 255)
floatStroke.Transparency = 0.35
floatStroke.Thickness = 1.4

-- Cửa sổ chính nằm ngang (680 x 370)
local MainFrame = Instance.new("Frame", MainGui)
MainFrame.Name = "GlassMainWindow"
MainFrame.Size = UDim2.new(0, 680, 0, 370)
MainFrame.Position = UDim2.new(0.5, -340, 0.5, -185)
MainFrame.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
MainFrame.BackgroundTransparency = 0.22
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 14)

local glassGrad = Instance.new("UIGradient", MainFrame)
glassGrad.Rotation = 135
glassGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(32, 42, 65)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(16, 20, 32)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(22, 28, 44))
})

local mainStroke = Instance.new("UIStroke", MainFrame)
mainStroke.Color = Color3.fromRGB(175, 210, 255)
mainStroke.Transparency = 0.55
mainStroke.Thickness = 1.2

local function MakeDraggable(frame, handle)
    local dragging, dragStart, startPos
    TrackConn(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end))
    TrackConn(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end

MakeDraggable(FloatBtn, FloatBtn)

-- Header ngang
local Header = Instance.new("Frame", MainFrame)
Header.Size = UDim2.new(1, 0, 0, 40)
Header.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Header.BackgroundTransparency = 0.92
Header.BorderSizePixel = 0
MakeDraggable(MainFrame, Header)

local HeaderLine = Instance.new("Frame", Header)
HeaderLine.Size = UDim2.new(1, 0, 0, 1)
HeaderLine.Position = UDim2.new(0, 0, 1, -1)
HeaderLine.BackgroundColor3 = Color3.fromRGB(175, 210, 255)
HeaderLine.BackgroundTransparency = 0.75
HeaderLine.BorderSizePixel = 0

local TitleLbl = Instance.new("TextLabel", Header)
TitleLbl.Size = UDim2.new(0, 220, 1, 0)
TitleLbl.Position = UDim2.new(0, 14, 0, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.Text = "AUTO COMBO • GLASS UI"
TitleLbl.TextSize = 13.5
TitleLbl.TextColor3 = Color3.fromRGB(240, 246, 255)
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left

local StatusPill = Instance.new("TextLabel", Header)
StatusPill.Size = UDim2.new(1, -350, 0, 24)
StatusPill.Position = UDim2.new(0, 232, 0.5, -12)
StatusPill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
StatusPill.BackgroundTransparency = 0.92
StatusPill.Font = Enum.Font.GothamSemibold
StatusPill.Text = "Target: Chưa có | Đã chọn: 0/5"
StatusPill.TextSize = 11
StatusPill.TextColor3 = Color3.fromRGB(165, 215, 255)
Instance.new("UICorner", StatusPill).CornerRadius = UDim.new(1, 0)

local function CreateHeaderBtn(text, offsetX, bgColor)
    local btn = Instance.new("TextButton", Header)
    btn.Size = UDim2.new(0, 26, 0, 26)
    btn.Position = UDim2.new(1, offsetX, 0.5, -13)
    btn.BackgroundColor3 = bgColor
    btn.BackgroundTransparency = 0.25
    btn.Font = Enum.Font.GothamBold
    btn.Text = text
    btn.TextSize = 13
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.AutoButtonColor = false
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
    return btn
end

local HideBtn = CreateHeaderBtn("👁", -98, Color3.fromRGB(65, 80, 110))
local CollapseBtn = CreateHeaderBtn("-", -66, Color3.fromRGB(60, 115, 190))
local DestroyBtn = CreateHeaderBtn("X", -34, Color3.fromRGB(205, 65, 80))

-- Body ngang: Sidebar (Trái) + Content (Phải)
local Body = Instance.new("Frame", MainFrame)
Body.Size = UDim2.new(1, -16, 1, -48)
Body.Position = UDim2.new(0, 8, 0, 44)
Body.BackgroundTransparency = 1

local Sidebar = Instance.new("Frame", Body)
Sidebar.Size = UDim2.new(0, 152, 1, 0)
Sidebar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Sidebar.BackgroundTransparency = 0.94
Sidebar.BorderSizePixel = 0
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 10)
local sideStroke = Instance.new("UIStroke", Sidebar)
sideStroke.Color = Color3.fromRGB(175, 210, 255)
sideStroke.Transparency = 0.78
sideStroke.Thickness = 1

local SideLayout = Instance.new("UIListLayout", Sidebar)
SideLayout.Padding = UDim.new(0, 6)
SideLayout.SortOrder = Enum.SortOrder.LayoutOrder
local SidePad = Instance.new("UIPadding", Sidebar)
SidePad.PaddingTop = UDim.new(0, 8)
SidePad.PaddingLeft = UDim.new(0, 7)
SidePad.PaddingRight = UDim.new(0, 7)

local ContentArea = Instance.new("Frame", Body)
ContentArea.Size = UDim2.new(1, -160, 1, 0)
ContentArea.Position = UDim2.new(0, 160, 0, 0)
ContentArea.BackgroundTransparency = 1

-- ============================================================================
-- HỆ THỐNG TAB + SECTION (CÓ MASTER TOGGLE + THU GỌN + ĐỒNG BỘ TOGGLE)
-- ============================================================================
local Tabs = {}
local TabBtns = {}
local ToggleSyncCallbacks = {} -- [cfgKey] = { syncFn1, syncFn2, ... }

local function SyncKeyUI(cfgKey, val)
    State[cfgKey] = val
    if ToggleSyncCallbacks[cfgKey] then
        for _, fn in ipairs(ToggleSyncCallbacks[cfgKey]) do
            pcall(fn, val)
        end
    end
end

local function SelectTab(name)
    for k, page in pairs(Tabs) do
        page.Visible = (k == name)
    end
    for k, btn in pairs(TabBtns) do
        local isSel = (k == name)
        TweenService:Create(btn, TweenInfo.new(0.18), {
            BackgroundTransparency = isSel and 0.72 or 0.94
        }):Play()
        btn.TextColor3 = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(175, 195, 220)
    end
end

local tabOrder = 0
local function CreateTab(name, isSplitLayout)
    tabOrder = tabOrder + 1
    local btn = Instance.new("TextButton", Sidebar)
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Color3.fromRGB(120, 180, 255)
    btn.BackgroundTransparency = 0.94
    btn.Font = Enum.Font.GothamSemibold
    btn.Text = name
    btn.TextSize = 11.5
    btn.TextColor3 = Color3.fromRGB(175, 195, 220)
    btn.AutoButtonColor = false
    btn.LayoutOrder = tabOrder
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    TabBtns[name] = btn

    local page = Instance.new("Frame", ContentArea)
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Visible = false
    Tabs[name] = page

    btn.MouseButton1Click:Connect(function() SelectTab(name) end)

    if isSplitLayout then
        return page
    else
        local scroll = Instance.new("ScrollingFrame", page)
        scroll.Size = UDim2.new(1, 0, 1, 0)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 3
        scroll.ScrollBarImageColor3 = Color3.fromRGB(140, 190, 255)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        local lay = Instance.new("UIListLayout", scroll)
        lay.Padding = UDim.new(0, 8)
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        local pad = Instance.new("UIPadding", scroll)
        pad.PaddingRight = UDim.new(0, 4)
        pad.PaddingBottom = UDim.new(0, 6)
        return scroll
    end
end

local function CreateSection(parent, title, stateKey)
    local sec = Instance.new("Frame", parent)
    sec.Size = UDim2.new(1, 0, 0, 0)
    sec.AutomaticSize = Enum.AutomaticSize.Y
    sec.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sec.BackgroundTransparency = 0.93
    sec.BorderSizePixel = 0
    Instance.new("UICorner", sec).CornerRadius = UDim.new(0, 10)
    local st = Instance.new("UIStroke", sec)
    st.Color = Color3.fromRGB(175, 210, 255)
    st.Transparency = 0.78
    st.Thickness = 1

    local lay = Instance.new("UIListLayout", sec)
    lay.SortOrder = Enum.SortOrder.LayoutOrder

    local hdr = Instance.new("Frame", sec)
    hdr.Size = UDim2.new(1, 0, 0, 32)
    hdr.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hdr.BackgroundTransparency = 0.92
    hdr.LayoutOrder = 1
    Instance.new("UICorner", hdr).CornerRadius = UDim.new(0, 10)

    local arrow = Instance.new("TextButton", hdr)
    arrow.Size = UDim2.new(0, 26, 1, 0)
    arrow.Position = UDim2.new(0, 4, 0, 0)
    arrow.BackgroundTransparency = 1
    arrow.Font = Enum.Font.GothamBold
    arrow.Text = "▼"
    arrow.TextSize = 10
    arrow.TextColor3 = Color3.fromRGB(180, 205, 235)

    local titleLbl = Instance.new("TextLabel", hdr)
    titleLbl.Size = UDim2.new(1, -90, 1, 0)
    titleLbl.Position = UDim2.new(0, 30, 0, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.Text = title
    titleLbl.TextSize = 12
    titleLbl.TextColor3 = Color3.fromRGB(235, 242, 255)
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left

    local masterBtn = Instance.new("TextButton", hdr)
    masterBtn.Size = UDim2.new(0, 44, 0, 20)
    masterBtn.Position = UDim2.new(1, -52, 0.5, -10)
    masterBtn.BackgroundColor3 = Color3.fromRGB(60, 70, 92)
    masterBtn.BackgroundTransparency = 0.2
    masterBtn.Font = Enum.Font.GothamBold
    masterBtn.Text = "OFF"
    masterBtn.TextSize = 10
    masterBtn.TextColor3 = Color3.fromRGB(220, 230, 245)
    masterBtn.AutoButtonColor = false
    Instance.new("UICorner", masterBtn).CornerRadius = UDim.new(1, 0)

    local box = Instance.new("Frame", sec)
    box.Size = UDim2.new(1, 0, 0, 0)
    box.AutomaticSize = Enum.AutomaticSize.Y
    box.BackgroundTransparency = 1
    box.LayoutOrder = 2

    local boxLay = Instance.new("UIListLayout", box)
    boxLay.SortOrder = Enum.SortOrder.LayoutOrder
    boxLay.Padding = UDim.new(0, 5)
    local boxPad = Instance.new("UIPadding", box)
    boxPad.PaddingTop = UDim.new(0, 5)
    boxPad.PaddingBottom = UDim.new(0, 7)
    boxPad.PaddingLeft = UDim.new(0, 7)
    boxPad.PaddingRight = UDim.new(0, 7)

    local collapsed = false
    arrow.MouseButton1Click:Connect(function()
        collapsed = not collapsed
        box.Visible = not collapsed
        arrow.Text = collapsed and "►" or "▼"
    end)

    local childKeys = {}
    masterBtn.MouseButton1Click:Connect(function()
        local nv = not State[stateKey]
        State[stateKey] = nv
        masterBtn.Text = nv and "ON" or "OFF"
        TweenService:Create(masterBtn, TweenInfo.new(0.16), {
            BackgroundColor3 = nv and Color3.fromRGB(50, 175, 115) or Color3.fromRGB(60, 70, 92)
        }):Play()
        for _, k in ipairs(childKeys) do
            SyncKeyUI(k, nv)
        end
    end)

    local api = {}
    local itemIdx = 0

    function api:AddToggle(label, cfgKey, onChange)
        itemIdx = itemIdx + 1
        local row = Instance.new("Frame", box)
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        row.BackgroundTransparency = 0.94
        row.LayoutOrder = itemIdx
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

        local lbl = Instance.new("TextLabel", row)
        lbl.Size = UDim2.new(1, -56, 1, 0)
        lbl.Position = UDim2.new(0, 9, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Gotham
        lbl.Text = label
        lbl.TextSize = 11.5
        lbl.TextColor3 = Color3.fromRGB(225, 235, 250)
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local pill = Instance.new("TextButton", row)
        pill.Size = UDim2.new(0, 40, 0, 20)
        pill.Position = UDim2.new(1, -46, 0.5, -10)
        pill.BackgroundColor3 = State[cfgKey] and Color3.fromRGB(70, 155, 245) or Color3.fromRGB(60, 70, 90)
        pill.Text = ""
        pill.AutoButtonColor = false
        Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

        local knob = Instance.new("Frame", pill)
        knob.Size = UDim2.new(0, 14, 0, 14)
        knob.Position = State[cfgKey] and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

        local function UpdateVisual(v)
            TweenService:Create(pill, TweenInfo.new(0.15), {
                BackgroundColor3 = v and Color3.fromRGB(70, 155, 245) or Color3.fromRGB(60, 70, 90)
            }):Play()
            TweenService:Create(knob, TweenInfo.new(0.15), {
                Position = v and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
            }):Play()
            if onChange then pcall(onChange, v) end
        end

        ToggleSyncCallbacks[cfgKey] = ToggleSyncCallbacks[cfgKey] or {}
        table.insert(ToggleSyncCallbacks[cfgKey], UpdateVisual)

        pill.MouseButton1Click:Connect(function()
            SyncKeyUI(cfgKey, not State[cfgKey])
        end)
        table.insert(childKeys, cfgKey)
    end

    function api:AddInput(label, cfgKey, placeholder)
        itemIdx = itemIdx + 1
        local row = Instance.new("Frame", box)
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        row.BackgroundTransparency = 0.94
        row.LayoutOrder = itemIdx
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

        local lbl = Instance.new("TextLabel", row)
        lbl.Size = UDim2.new(0.55, -8, 1, 0)
        lbl.Position = UDim2.new(0, 9, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Gotham
        lbl.Text = label
        lbl.TextSize = 11
        lbl.TextColor3 = Color3.fromRGB(225, 235, 250)
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local tb = Instance.new("TextBox", row)
        tb.Size = UDim2.new(0.45, -8, 0, 20)
        tb.Position = UDim2.new(0.55, 2, 0.5, -10)
        tb.BackgroundColor3 = Color3.fromRGB(12, 16, 24)
        tb.BackgroundTransparency = 0.25
        tb.Font = Enum.Font.GothamSemibold
        tb.PlaceholderText = placeholder or ""
        tb.Text = tostring(State[cfgKey] or "")
        tb.TextSize = 11
        tb.TextColor3 = Color3.fromRGB(165, 215, 255)
        tb.ClearTextOnFocus = false
        Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 6)

        tb.FocusLost:Connect(function()
            local v = tb.Text
            if type(State[cfgKey]) == "number" then
                State[cfgKey] = tonumber(v) or State[cfgKey]
            else
                State[cfgKey] = v
            end
        end)
    end

    function api:AddButton(label, cb)
        itemIdx = itemIdx + 1
        local btn = Instance.new("TextButton", box)
        btn.Size = UDim2.new(1, 0, 0, 28)
        btn.BackgroundColor3 = Color3.fromRGB(65, 125, 210)
        btn.BackgroundTransparency = 0.25
        btn.Font = Enum.Font.GothamSemibold
        btn.Text = label
        btn.TextSize = 11.5
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.LayoutOrder = itemIdx
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
        btn.MouseButton1Click:Connect(function() pcall(cb) end)
    end

    return api
end

-- ============================================================================
-- TAB 1: AUTO COMBO + DANH SÁCH CHỌN TỐI ĐA 5 NGƯỜI (CHIA 2 CỘT NGANG)
-- ============================================================================
local TabComboPage = CreateTab("Combo & Target", true)

local LeftComboScroll = Instance.new("ScrollingFrame", TabComboPage)
LeftComboScroll.Size = UDim2.new(0.52, -4, 1, 0)
LeftComboScroll.BackgroundTransparency = 1
LeftComboScroll.BorderSizePixel = 0
LeftComboScroll.ScrollBarThickness = 3
LeftComboScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
local lcLay = Instance.new("UIListLayout", LeftComboScroll)
lcLay.Padding = UDim.new(0, 6)

local SecCombo = CreateSection(LeftComboScroll, "Tự động Combo khi lại gần", "ComboSection")
SecCombo:AddToggle("Bật Auto Combo (Tự di chuyển)", "AutoCombo")
SecCombo:AddToggle("Silent Aim (Tự ngắm chiêu)", "SilentAim")
SecCombo:AddInput("Tầm kích hoạt (studs)", "ComboRange", "65")
SecCombo:AddToggle("Dùng Melee (Z, X, C)", "ComboMelee")
SecCombo:AddToggle("Dùng Sword (Z, X)", "ComboSword")
SecCombo:AddToggle("Dùng Blox Fruit (Z, X, C, V)", "ComboFruit")
SecCombo:AddToggle("Dùng Gun (Z, X)", "ComboGun")
SecCombo:AddToggle("Tự động bật PvP", "AutoEnablePvP")

-- Cột Phải: Danh sách người chơi chọn tối đa 5 người
local RightListFrame = Instance.new("Frame", TabComboPage)
RightListFrame.Size = UDim2.new(0.48, -4, 1, 0)
RightListFrame.Position = UDim2.new(0.52, 4, 0, 0)
RightListFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
RightListFrame.BackgroundTransparency = 0.93
RightListFrame.BorderSizePixel = 0
Instance.new("UICorner", RightListFrame).CornerRadius = UDim.new(0, 10)
local rlStroke = Instance.new("UIStroke", RightListFrame)
rlStroke.Color = Color3.fromRGB(175, 210, 255)
rlStroke.Transparency = 0.78
rlStroke.Thickness = 1

local ListHdr = Instance.new("Frame", RightListFrame)
ListHdr.Size = UDim2.new(1, 0, 0, 32)
ListHdr.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
ListHdr.BackgroundTransparency = 0.92
Instance.new("UICorner", ListHdr).CornerRadius = UDim.new(0, 10)

local ListTitle = Instance.new("TextLabel", ListHdr)
ListTitle.Size = UDim2.new(1, -110, 1, 0)
ListTitle.Position = UDim2.new(0, 10, 0, 0)
ListTitle.BackgroundTransparency = 1
ListTitle.Font = Enum.Font.GothamBold
ListTitle.Text = "Mục tiêu (0/5)"
ListTitle.TextSize = 11.5
ListTitle.TextColor3 = Color3.fromRGB(235, 242, 255)
ListTitle.TextXAlignment = Enum.TextXAlignment.Left

local ClearSelBtn = Instance.new("TextButton", ListHdr)
ClearSelBtn.Size = UDim2.new(0, 48, 0, 20)
ClearSelBtn.Position = UDim2.new(1, -104, 0.5, -10)
ClearSelBtn.BackgroundColor3 = Color3.fromRGB(185, 70, 85)
ClearSelBtn.BackgroundTransparency = 0.25
ClearSelBtn.Font = Enum.Font.GothamBold
ClearSelBtn.Text = "Xoá"
ClearSelBtn.TextSize = 10
ClearSelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", ClearSelBtn).CornerRadius = UDim.new(0, 6)

local RefreshListBtn = Instance.new("TextButton", ListHdr)
RefreshListBtn.Size = UDim2.new(0, 48, 0, 20)
RefreshListBtn.Position = UDim2.new(1, -52, 0.5, -10)
RefreshListBtn.BackgroundColor3 = Color3.fromRGB(65, 130, 215)
RefreshListBtn.BackgroundTransparency = 0.25
RefreshListBtn.Font = Enum.Font.GothamBold
RefreshListBtn.Text = "Làm mới"
RefreshListBtn.TextSize = 10
RefreshListBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", RefreshListBtn).CornerRadius = UDim.new(0, 6)

local PlayerListScroll = Instance.new("ScrollingFrame", RightListFrame)
PlayerListScroll.Size = UDim2.new(1, -10, 1, -38)
PlayerListScroll.Position = UDim2.new(0, 5, 0, 35)
PlayerListScroll.BackgroundTransparency = 1
PlayerListScroll.BorderSizePixel = 0
PlayerListScroll.ScrollBarThickness = 3
PlayerListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
local plLay = Instance.new("UIListLayout", PlayerListScroll)
plLay.Padding = UDim.new(0, 4)

local function RefreshPlayerListUI()
    for _, ch in ipairs(PlayerListScroll:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
    end
    local count = GetSelectedCount()
    ListTitle.Text = string.format("Mục tiêu (%d/%d)", count, MAX_SELECTED_TARGETS)

    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local isSel = SelectedTargets[plr.UserId] ~= nil
            local pRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            local distStr = (myRoot and pRoot) and (tostring(math.floor((myRoot.Position - pRoot.Position).Magnitude)) .. "m") or "--"

            local item = Instance.new("TextButton", PlayerListScroll)
            item.Size = UDim2.new(1, -4, 0, 28)
            item.BackgroundColor3 = isSel and Color3.fromRGB(55, 145, 225) or Color3.fromRGB(255, 255, 255)
            item.BackgroundTransparency = isSel and 0.45 or 0.93
            item.Font = Enum.Font.GothamSemibold
            item.Text = string.format(" %s %s (%s)", isSel and "[✓]" or "[  ]", plr.Name, distStr)
            item.TextSize = 11
            item.TextColor3 = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(215, 225, 240)
            item.TextXAlignment = Enum.TextXAlignment.Left
            item.AutoButtonColor = false
            Instance.new("UICorner", item).CornerRadius = UDim.new(0, 7)

            item.MouseButton1Click:Connect(function()
                if SelectedTargets[plr.UserId] then
                    SelectedTargets[plr.UserId] = nil
                else
                    if GetSelectedCount() >= MAX_SELECTED_TARGETS then
                        Notify("Danh sách mục tiêu", "Chỉ được chọn tối đa 5 người!", 2.5)
                        return
                    end
                    SelectedTargets[plr.UserId] = plr
                end
                RefreshPlayerListUI()
            end)
        end
    end
end

ClearSelBtn.MouseButton1Click:Connect(function()
    SelectedTargets = {}
    RefreshPlayerListUI()
end)
RefreshListBtn.MouseButton1Click:Connect(RefreshPlayerListUI)
TrackConn(Players.PlayerAdded:Connect(function() task.wait(0.5) if not Unloaded then RefreshPlayerListUI() end end))
TrackConn(Players.PlayerRemoving:Connect(function(p) SelectedTargets[p.UserId] = nil if not Unloaded then RefreshPlayerListUI() end end))
RefreshPlayerListUI()

-- ============================================================================
-- TAB 2: CHIẾN ĐẤU & AIM
-- ============================================================================
local TabCombat = CreateTab("Chiến đấu & Aim", false)
local SecCombat = CreateSection(TabCombat, "Tấn công & Hỗ trợ ngắm", "CombatSection")
SecCombat:AddToggle("Fast Attack (Đánh nhanh)", "FastAttack")
SecCombat:AddToggle("Auto Fruit M1", "FruitM1")
SecCombat:AddToggle("Fruit Instant Kill (M1)", "FruitInstantKill")
SecCombat:AddToggle("Auto Shoot (Súng)", "AutoShoot")
SecCombat:AddToggle("Silent Aim (Tự ngắm vào mục tiêu)", "SilentAim")
SecCombat:AddToggle("Prediction Aim (Đoán hướng di chuyển)", "PredictionAim")
SecCombat:AddToggle("Camera Lock (Khoá góc nhìn)", "CameraLock")

-- ============================================================================
-- TAB 3: DI CHUYỂN & BUFF
-- ============================================================================
local TabMoveBuff = CreateTab("Di chuyển & Buff", false)
local SecMove = CreateSection(TabMoveBuff, "Di chuyển & Phòng thủ", "MovementSection")
SecMove:AddToggle("Noclip (Đi xuyên vật thể)", "Noclip")
SecMove:AddToggle("Zero Gravity (Chống rơi)", "ZeroGravity")
SecMove:AddToggle("Sky Hop (Bay lên khi máu < 40%)", "SkyHop")
SecMove:AddToggle("Tự trang bị Cape/Helmet tăng tốc", "AutoCape")
SecMove:AddToggle("Water Walker (Đi trên mặt nước)", "WaterWalker")

local SecBuff = CreateSection(TabMoveBuff, "Tộc & Haki", "BuffSection")
SecBuff:AddToggle("Auto Buso Haki", "AutoBuso")
SecBuff:AddToggle("Auto Observation (Ken)", "AutoKen")
SecBuff:AddToggle("Auto Race V3", "AutoV3")
SecBuff:AddToggle("Auto Race V4 (Awakening)", "AutoV4")
SecBuff:AddToggle("Auto Draco Soru (Phím R)", "AutoDracoSoru")
SecBuff:AddToggle("Auto Transform (Phím V)", "AutoTransform")

-- ============================================================================
-- TAB 4: HIỂN THỊ & KHÁC (KHÔNG WEBHOOK)
-- ============================================================================
local TabVisualMisc = CreateTab("Hiển thị & Khác", false)
local SecVisual = CreateSection(TabVisualMisc, "Hiển thị & Tối ưu", "VisualSection")
SecVisual:AddToggle("ESP Highlight + Tracer", "HighlightESP")
SecVisual:AddToggle("ESP Bảng tên + Máu + Khoảng cách", "BillboardESP")
SecVisual:AddToggle("Boost FPS (Giảm lag, tắt hiệu ứng)", "BoostFPS", function(v)
    if v then ApplyBoostFPS() end
end)
SecVisual:AddToggle("Black Screen (Màn hình đen treo máy)", "BlackScreen")

local SecMisc = CreateSection(TabVisualMisc, "Tiện ích Server", "MiscSection")
SecMisc:AddToggle("Chat GG khi hạ mục tiêu", "KillChatMsg")
SecMisc:AddToggle("Tự Hop Server khi Ping cao", "HopLowPing")
SecMisc:AddInput("Giới hạn Ping (ms)", "MaxPingMs", "350")
SecMisc:AddButton("Hop Server ngay", HopServer)

SelectTab("Combo & Target")

-- ============================================================================
-- ĐIỀU KHIỂN CỬA SỔ: ẨN/HIỆN, THU GỌN, XOÁ & CẬP NHẬT TRẠNG THÁI
-- ============================================================================
local uiVisible = true
local uiCollapsed = false
local normalSize = UDim2.new(0, 680, 0, 370)
local collapsedSize = UDim2.new(0, 680, 0, 40)

local function ToggleWindowVisibility()
    uiVisible = not uiVisible
    MainFrame.Visible = uiVisible
end

FloatBtn.MouseButton1Click:Connect(ToggleWindowVisibility)
HideBtn.MouseButton1Click:Connect(ToggleWindowVisibility)

TrackConn(UserInputService.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.RightControl then
        ToggleWindowVisibility()
    end
end))

CollapseBtn.MouseButton1Click:Connect(function()
    uiCollapsed = not uiCollapsed
    CollapseBtn.Text = uiCollapsed and "+" or "-"
    Body.Visible = not uiCollapsed
    TweenService:Create(MainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Size = uiCollapsed and collapsedSize or normalSize
    }):Play()
end)

TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(0.5)
        pcall(function()
            local selCount = GetSelectedCount()
            local tText = "Chưa có"
            if currentTarget and currentTarget.Character then
                local tHrp = currentTarget.Character:FindFirstChild("HumanoidRootPart")
                local mHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                local dist = (tHrp and mHrp) and math.floor((tHrp.Position - mHrp.Position).Magnitude) or 0
                tText = string.format("%s (%dm)", currentTarget.Name, dist)
            end
            StatusPill.Text = string.format("Target: %s | Chọn: %d/5 | +%s$", tText, selCount, FormatNumber(sessionBountyEarned))
        end)
    end
end))

local function CleanupAll()
    if Unloaded then return end
    Unloaded = true
    for k, v in pairs(State) do
        if type(v) == "boolean" then State[k] = false end
    end
    SelectedTargets = {}
    currentTarget = nil
    getgenv().CurrentTarget = nil
    getgenv().CurrentTargetPart = nil
    getgenv().LatestPredictedPos = nil
    getgenv().MacroAimPos = nil
    getgenv().SilentAimPlayer = nil
    _G.IsSkyHopping = false

    pcall(function() Workspace.Gravity = 196.2 end)

    for _, conn in ipairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    for _, th in ipairs(Threads) do
        pcall(function() task.cancel(th) end)
    end
    for _, obj in ipairs(CreatedObjects) do
        pcall(function() obj:Destroy() end)
    end
    getgenv().UnifiedBounty_Cleanup = nil
end

getgenv().UnifiedBounty_Cleanup = CleanupAll
DestroyBtn.MouseButton1Click:Connect(CleanupAll)

Notify("Glass Auto Combo", "Đã sửa Auto Combo & Silent Aim! Nhấn RightControl hoặc AC để ẩn/hiện.", 3.5)
