--[[
    ===========================================================================
    UNIFIED AUTO BOUNTY HUB (MEYY HUB + VAPE HUB INTEGRATED)
    ===========================================================================
    - Tích hợp đầy đủ chức năng từ AutoBounty-FULLMeyyhub & AutoBounty (Vape Hub)
    - Giao diện hiện đại, kéo thả được (hỗ trợ cả PC & Mobile)
    - Nút Bật/Tắt UI nổi (Floating Toggle) + phím tắt RightControl
    - Nút Thu gọn (-) / Mở rộng (+) toàn bộ cửa sổ & từng phần (Section)
    - Nút Xoá (X) dọn sạch toàn bộ vòng lặp, kết nối, ESP, khôi phục trọng lực & xoá UI
    - Nút Bật/Tắt riêng cho TỪNG PHẦN (Master Switch) và TỪNG CHỨC NĂNG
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
local VirtualUser = Services.VirtualUser
local HttpService = Services.HttpService
local CollectionService = Services.CollectionService
local Lighting = Services.Lighting
local CoreGui = Services.CoreGui
local Workspace = Services.Workspace
local Camera = Workspace.CurrentCamera

-- Dọn dẹp instance cũ nếu chạy lại script
if getgenv().UnifiedBounty_Cleanup then
    pcall(getgenv().UnifiedBounty_Cleanup)
end

-- ============================================================================
-- TRẠNG THÁI & CẤU HÌNH HỆ THỐNG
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

local State = {
    -- Section: Main
    MainSection = false,
    AutoBounty = false,
    HuntMode = "method1", -- "method1" | "method2"
    Team = (getgenv().Team == "Marines") and "Marines" or "Pirates",
    AutoEnablePvP = true,
    SingleTargetEnabled = false,
    SingleTargetName = "",

    -- Section: Combat
    CombatSection = false,
    FastAttack = false,
    FruitM1 = false,
    FruitInstantKill = false,
    AutoSkill = false,
    AutoShoot = false,
    SilentAim = false,
    PredictionAim = true,
    CameraLock = false,
    ModeGhost = false,

    -- Section: Movement & Defense
    MovementSection = false,
    Noclip = false,
    ZeroGravity = false,
    SkyHop = false,
    SafeCoolDown = false,
    AutoCape = false,
    WaterWalker = false,
    TweenSpeed = 250,
    SpinDistance = 10,
    YHeight = 5,

    -- Section: Race & Haki
    BuffSection = false,
    AutoBuso = false,
    AutoKen = false,
    AutoV3 = false,
    AutoV4 = false,
    AutoDracoSoru = false,
    AutoTransform = false,

    -- Section: Visuals & FPS
    VisualSection = false,
    HighlightESP = false,
    BillboardESP = false,
    BoostFPS = false,
    BlackScreen = false,

    -- Section: Server & Misc
    MiscSection = false,
    AutoServerHop = false,
    HopLowPing = false,
    MaxPingMs = 350,
    KillChatMsg = false,
    WebhookEnabled = false,
    WebhookUrl = "",
}

-- Đồng bộ với getgenv().Config cho các hàm tương thích
getgenv().Config = getgenv().Config or {}
getgenv().Config["Melee"] = getgenv().Config["Melee"] or { Enable = true, Z = { Enable = true, Priority = 1, HoldTime = 0.05 }, X = { Enable = true, Priority = 2, HoldTime = 0.05 }, C = { Enable = true, Priority = 3, HoldTime = 0.05 } }
getgenv().Config["Sword"] = getgenv().Config["Sword"] or { Enable = true, Z = { Enable = true, Priority = 4, HoldTime = 0.05 }, X = { Enable = true, Priority = 5, HoldTime = 0.05 } }
getgenv().Config["Fruit"] = getgenv().Config["Fruit"] or { Enable = true, Z = { Enable = true, Priority = 6, HoldTime = 0.1 }, X = { Enable = true, Priority = 7, HoldTime = 0.1 }, C = { Enable = true, Priority = 8, HoldTime = 0.1 }, V = { Enable = true, Priority = 9, HoldTime = 0.1 } }
getgenv().Config["Gun"] = getgenv().Config["Gun"] or { Enable = false, Z = { Enable = true, Priority = 10, HoldTime = 0.05 }, X = { Enable = true, Priority = 11, HoldTime = 0.05 } }

-- Biến runtime
local currentTarget = nil
local Blacklist = {}
local Whitelist = {}
local ScanCompleted = false
local IsScanning = false
local isHopping = false
local lastTargetHealth = 0
local lastDamageTime = tick()
local sessionBountyEarned = 0
local totalKills = 0
local startTime = os.time()
local BoostFPSApplied = false

-- ============================================================================
-- HÀM TIỆN ÍCH CHUNG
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
            for _, v in ipairs(mainGui:GetDescendants()) do
                if v:IsA("TextLabel") and v.Visible and (v.Text:find("risk") or v.Text:find("Risk")) then
                    return true
                end
            end
        end
        return false
    end)
    return ok and val
end

local function GetWaterSafeY()
    local mapFolder = Workspace:FindFirstChild("Map")
    local waterPlane = mapFolder and mapFolder:FindFirstChild("WaterBase-Plane")
    if waterPlane then
        return waterPlane.Position.Y + (waterPlane.Size.Y / 2) + 2
    end
    return 15
end

-- ============================================================================
-- HỆ THỐNG THÔNG BÁO GỌN NHẸ
-- ============================================================================
local NotifyGui = Instance.new("ScreenGui")
NotifyGui.Name = "UnifiedNotify_" .. math.random(1000, 9999)
NotifyGui.ResetOnSpawn = false
NotifyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() NotifyGui.Parent = gethui and gethui() or CoreGui end)
if not NotifyGui.Parent then NotifyGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
TrackObj(NotifyGui)

local activeNotifs = {}
local function Notify(title, msg, duration)
    if Unloaded then return end
    duration = duration or 3
    pcall(function()
        local frame = Instance.new("Frame", NotifyGui)
        frame.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
        frame.BackgroundTransparency = 0.12
        frame.Size = UDim2.new(0, 240, 0, 52)
        frame.Position = UDim2.new(1, 260, 1, -15)
        frame.AnchorPoint = Vector2.new(1, 1)
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
        local stroke = Instance.new("UIStroke", frame)
        stroke.Color = Color3.fromRGB(90, 170, 255)
        stroke.Thickness = 1.2

        local tLbl = Instance.new("TextLabel", frame)
        tLbl.Size = UDim2.new(1, -16, 0, 20)
        tLbl.Position = UDim2.new(0, 10, 0, 6)
        tLbl.BackgroundTransparency = 1
        tLbl.Font = Enum.Font.GothamBold
        tLbl.Text = tostring(title)
        tLbl.TextSize = 12
        tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        tLbl.TextXAlignment = Enum.TextXAlignment.Left

        local mLbl = Instance.new("TextLabel", frame)
        mLbl.Size = UDim2.new(1, -16, 0, 18)
        mLbl.Position = UDim2.new(0, 10, 0, 26)
        mLbl.BackgroundTransparency = 1
        mLbl.Font = Enum.Font.Gotham
        mLbl.Text = tostring(msg)
        mLbl.TextSize = 11
        mLbl.TextColor3 = Color3.fromRGB(185, 195, 210)
        mLbl.TextXAlignment = Enum.TextXAlignment.Left

        table.insert(activeNotifs, frame)
        for i, nf in ipairs(activeNotifs) do
            if nf and nf.Parent then
                TweenService:Create(nf, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                    Position = UDim2.new(1, -15, 1, -15 - ((i - 1) * 60))
                }):Play()
            end
        end

        task.delay(duration, function()
            for i, nf in ipairs(activeNotifs) do
                if nf == frame then table.remove(activeNotifs, i) break end
            end
            if frame and frame.Parent then
                local tw = TweenService:Create(frame, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                    Position = UDim2.new(1, 260, frame.Position.Y.Scale, frame.Position.Y.Offset)
                })
                tw:Play()
                tw.Completed:Connect(function() frame:Destroy() end)
            end
        end)
    end)
end

-- ============================================================================
-- CHỌN TEAM TỰ ĐỘNG KHI VÀO GAME
-- ============================================================================
local function EnsureTeam()
    pcall(function()
        if not LocalPlayer.Team then
            ReplicatedStorage.Remotes.CommF_:InvokeServer("SetTeam", State.Team)
        end
    end)
end

-- ============================================================================
-- MỤC TIÊU (TARGETING) & PREDICTION
-- ============================================================================
local enemyHistory = {}
local PREDICT_RATIO = 65 / 140

local function GetPredictedPosition(target)
    if not target or not target.Character then return nil end
    local tChar = target.Character
    local tPart = tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("UpperTorso") or tChar:FindFirstChild("Head")
    local tHum = tChar:FindFirstChildOfClass("Humanoid")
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

    if dT > 0.01 then
        local distMoved = (curPos - data.lastPos).Magnitude
        local currentSpeed = math.min(distMoved / dT, 350)
        table.insert(data.speeds, currentSpeed)
        if #data.speeds > 10 then table.remove(data.speeds, 1) end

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
    if p == LocalPlayer then return false end
    if Blacklist[p.Name] then return false end
    if LocalPlayer.Team and LocalPlayer.Team.Name == "Marines" and p.Team and p.Team.Name == "Marines" then
        return false
    end
    if not p.Character or not IsAlive(p.Character) then return false end
    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    if IsInSafeZone(p) then return false end
    if p:GetAttribute("PvpDisabled") == true then return false end

    local myData = LocalPlayer:FindFirstChild("Data")
    local pData = p:FindFirstChild("Data")
    local myLv = myData and myData:FindFirstChild("Level") and myData.Level.Value or 0
    local pLv = pData and pData:FindFirstChild("Level") and pData.Level.Value or 0
    if math.abs(myLv - pLv) > 550 then return false end

    local localHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if localHrp and (localHrp.Position - hrp.Position).Magnitude > 50000 then
        return false
    end

    return true
end

local function GetNearestTarget()
    local localHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not localHrp then return nil end

    if State.SingleTargetEnabled and State.SingleTargetName ~= "" then
        local q = State.SingleTargetName:lower()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and (p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)) then
                if IsAlive(p.Character) then return p end
            end
        end
        return nil
    end

    local best, bestDist = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if IsValidTarget(p) then
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local d = (localHrp.Position - hrp.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = p
                end
            end
        end
    end
    return best
end

-- ============================================================================
-- SERVER HOP (MEYY HUB + VAPE HUB FALLBACK)
-- ============================================================================
local function HopServer()
    if isHopping or Unloaded then return end
    isHopping = true
    Notify("Server Hop", "Đang tìm server phù hợp...", 4)

    task.spawn(function()
        if IsRisky() then
            Notify("Server Hop", "Đang trong combat, đợi hết combat...", 4)
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                hrp.CFrame = hrp.CFrame + Vector3.new(0, 1500, 0)
            end
            while IsRisky() and not Unloaded do
                task.wait(1)
            end
        end

        if Unloaded then isHopping = false return end

        local sb = ReplicatedStorage:FindFirstChild("__ServerBrowser")
        local candidates = {}

        if sb then
            for page = 1, 25 do
                if Unloaded then break end
                local ok, servers = pcall(function() return sb:InvokeServer(page) end)
                if ok and type(servers) == "table" then
                    for jobId, info in pairs(servers) do
                        if jobId ~= game.JobId and type(info) == "table" and (info.Count or 0) >= 6 and (info.Count or 0) <= 11 then
                            table.insert(candidates, jobId)
                        end
                    end
                end
                if #candidates >= 5 then break end
                task.wait(0.1)
            end
        end

        if #candidates == 0 then
            pcall(function()
                local raw = game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100")
                local data = HttpService:JSONDecode(raw)
                if data and data.data then
                    for _, srv in ipairs(data.data) do
                        if srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 12) then
                            table.insert(candidates, srv.id)
                        end
                    end
                end
            end)
        end

        if #candidates > 0 and sb then
            local pick = candidates[math.random(1, #candidates)]
            Notify("Server Hop", "Đang chuyển sang server mới...", 3)
            pcall(function() sb:InvokeServer("teleport", pick) end)
        else
            Notify("Server Hop", "Không tìm thấy server khả dụng", 3)
        end

        task.wait(5)
        isHopping = false
    end)
end

local function PickNewTarget(reason)
    currentTarget = GetNearestTarget()
    getgenv().CurrentTarget = currentTarget
    getgenv().targ = currentTarget
    lastTargetHealth = 0
    lastDamageTime = tick()

    if currentTarget then
        Notify("Mục tiêu mới", currentTarget.Name .. " (" .. tostring(reason or "auto") .. ")", 2)
    else
        if State.AutoServerHop and State.AutoBounty then
            HopServer()
        end
    end
end

-- ============================================================================
-- VISUALS & ESP (HIGHLIGHT + TRACER + BILLBOARD + BLACK SCREEN + BOOST FPS)
-- ============================================================================
local ESPhighlight = Instance.new("Highlight")
ESPhighlight.Name = "UnifiedMacroESP"
ESPhighlight.FillColor = Color3.fromRGB(255, 50, 50)
ESPhighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
ESPhighlight.FillTransparency = 0.5
ESPhighlight.Enabled = false
ESPhighlight.Parent = CoreGui
TrackObj(ESPhighlight)

local TracerLine = Instance.new("LineHandleAdornment")
TracerLine.Name = "UnifiedMacroTracer"
TracerLine.Color3 = Color3.fromRGB(255, 60, 60)
TracerLine.Thickness = 4
TracerLine.ZIndex = 10
TracerLine.AlwaysOnTop = true
TracerLine.Visible = false
TracerLine.Parent = CoreGui
TrackObj(TracerLine)

local PredVisual = Instance.new("Part")
PredVisual.Name = "UnifiedPredVisual"
PredVisual.Size = Vector3.new(1.2, 1.2, 1.2)
PredVisual.Shape = Enum.PartType.Ball
PredVisual.Material = Enum.Material.Neon
PredVisual.Color = Color3.fromRGB(0, 255, 255)
PredVisual.CanCollide = false
PredVisual.Anchored = true
PredVisual.Transparency = 1
PredVisual.Parent = Workspace
TrackObj(PredVisual)

-- Billboard ESP (từ Vape Hub)
local BillboardESP = Instance.new("BillboardGui")
BillboardESP.Name = "UnifiedBillboardESP"
BillboardESP.AlwaysOnTop = true
BillboardESP.Size = UDim2.fromOffset(250, 56)
BillboardESP.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
BillboardESP.Enabled = false
BillboardESP.ResetOnSpawn = false
BillboardESP.Parent = LocalPlayer:WaitForChild("PlayerGui")
TrackObj(BillboardESP)

local BillboardLabel = Instance.new("TextLabel", BillboardESP)
BillboardLabel.Size = UDim2.fromScale(1, 1)
BillboardLabel.BackgroundColor3 = Color3.fromRGB(15, 18, 24)
BillboardLabel.BackgroundTransparency = 0.25
BillboardLabel.TextColor3 = Color3.fromRGB(255, 220, 100)
BillboardLabel.TextStrokeTransparency = 0.4
BillboardLabel.Font = Enum.Font.GothamBold
BillboardLabel.TextSize = 13
Instance.new("UICorner", BillboardLabel).CornerRadius = UDim.new(0, 6)

-- Black Screen Overlay
local BlackScreenGui = Instance.new("ScreenGui")
BlackScreenGui.Name = "UnifiedBlackScreen"
BlackScreenGui.ResetOnSpawn = false
BlackScreenGui.Enabled = false
BlackScreenGui.DisplayOrder = 5
pcall(function() BlackScreenGui.Parent = CoreGui end)
if not BlackScreenGui.Parent then BlackScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
TrackObj(BlackScreenGui)

local bsFrame = Instance.new("Frame", BlackScreenGui)
bsFrame.Size = UDim2.new(1.5, 0, 1.5, 0)
bsFrame.Position = UDim2.new(-0.25, 0, -0.25, 0)
bsFrame.BackgroundColor3 = Color3.fromRGB(6, 6, 8)
bsFrame.BorderSizePixel = 0

local bsTitle = Instance.new("TextLabel", BlackScreenGui)
bsTitle.Size = UDim2.new(0, 500, 0, 50)
bsTitle.Position = UDim2.new(0.5, 0, 0.25, 0)
bsTitle.AnchorPoint = Vector2.new(0.5, 0.5)
bsTitle.BackgroundTransparency = 1
bsTitle.Font = Enum.Font.GothamBold
bsTitle.Text = "UNIFIED AUTO BOUNTY - BLACK SCREEN"
bsTitle.TextSize = 24
bsTitle.TextColor3 = Color3.fromRGB(255, 255, 255)

local bsStats = Instance.new("TextLabel", BlackScreenGui)
bsStats.Size = UDim2.new(0, 600, 0, 120)
bsStats.Position = UDim2.new(0.5, 0, 0.45, 0)
bsStats.AnchorPoint = Vector2.new(0.5, 0.5)
bsStats.BackgroundTransparency = 1
bsStats.Font = Enum.Font.Gotham
bsStats.Text = "Đang chờ dữ liệu..."
bsStats.TextSize = 18
bsStats.TextColor3 = Color3.fromRGB(200, 210, 225)

local function ApplyBoostFPS()
    if BoostFPSApplied then return end
    BoostFPSApplied = true
    pcall(function()
        UserSettings():GetService("UserGameSettings").MasterVolume = 0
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
            if count % 250 == 0 then task.wait() end
        end
    end)
    Notify("Boost FPS", "Đã bật tối ưu FPS & tắt hiệu ứng!", 3)
end

-- RenderStepped cho ESP, Prediction, Camera Lock & Black Screen
TrackConn(RunService.RenderStepped:Connect(function()
    if Unloaded then return end

    local targetPlayer = currentTarget
    local tChar = targetPlayer and targetPlayer.Parent and targetPlayer.Character
    local tRoot = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("UpperTorso"))
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    getgenv().CurrentTargetPart = tRoot

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

    -- Prediction update
    if tRoot and tHum and tHum.Health > 0 then
        local ok, pPos = pcall(GetPredictedPosition, targetPlayer)
        if ok and pPos and pPos.Magnitude < 1e7 then
            getgenv().LatestPredictedPos = pPos
            getgenv().SilentAimPlayer = pPos
            local camPos = Camera.CFrame.Position
            if (pPos - camPos).Magnitude > 0.01 then
                getgenv().MacroAimPos = CFrame.lookAt(pPos, pPos + (pPos - camPos).Unit)
            end
        else
            getgenv().LatestPredictedPos = nil
            getgenv().MacroAimPos = nil
            getgenv().SilentAimPlayer = tRoot.Position
        end
    else
        getgenv().LatestPredictedPos = nil
        getgenv().MacroAimPos = nil
        getgenv().SilentAimPlayer = nil
    end

    -- Highlight & Tracer ESP
    if State.HighlightESP and tChar and tRoot and myRoot and tHum and tHum.Health > 0 then
        ESPhighlight.Adornee = tChar
        ESPhighlight.Enabled = true
        TracerLine.Adornee = myRoot
        TracerLine.Length = (myRoot.Position - tRoot.Position).Magnitude
        TracerLine.CFrame = CFrame.lookAt(Vector3.zero, myRoot.CFrame:PointToObjectSpace(tRoot.Position))
        TracerLine.Visible = true
        if getgenv().LatestPredictedPos then
            PredVisual.Position = getgenv().LatestPredictedPos
            PredVisual.Transparency = 0.25
        else
            PredVisual.Transparency = 1
        end
    else
        ESPhighlight.Enabled = false
        ESPhighlight.Adornee = nil
        TracerLine.Visible = false
        PredVisual.Transparency = 1
    end

    -- Billboard ESP
    if State.BillboardESP and tChar and tRoot and tHum and tHum.Health > 0 then
        BillboardESP.Adornee = tChar:FindFirstChild("Head") or tRoot
        BillboardESP.Enabled = true
        local dist = myRoot and math.floor((myRoot.Position - tRoot.Position).Magnitude + 0.5) or 0
        local hp = math.max(0, math.floor(tHum.Health))
        local maxHp = math.max(1, math.floor(tHum.MaxHealth))
        BillboardLabel.Text = string.format("%s\n%dm | HP: %d/%d (%.0f%%)", targetPlayer.Name, dist, hp, maxHp, (hp / maxHp) * 100)
    else
        BillboardESP.Enabled = false
        BillboardESP.Adornee = nil
    end

    -- Camera Lock
    if State.CameraLock and tRoot and tHum and tHum.Health > 0 and myHum and myHum.Health > 0 then
        local aimTarget = tChar:FindFirstChild("Head") or tRoot
        local camPos = Camera.CFrame.Position
        if (aimTarget.Position - camPos).Magnitude > 0.1 then
            Camera.CFrame = CFrame.lookAt(camPos, aimTarget.Position)
        end
    end

    -- Black Screen
    BlackScreenGui.Enabled = State.BlackScreen
    if State.BlackScreen then
        local tStr = targetPlayer and (targetPlayer.Name .. " (" .. FormatNumber(GetBounty(targetPlayer)) .. "$)") or "Đang tìm mục tiêu..."
        bsStats.Text = string.format(
            "Target: %s\nBounty Earned: +%s$ | Kills: %d\nTime Elapsed: %s",
            tStr, FormatNumber(sessionBountyEarned), totalKills, FormatTime(os.time() - startTime)
        )
    end
end))

-- ============================================================================
-- SILENT AIM HOOK (CHỈ HOẠT ĐỘNG KHI BẬT State.SilentAim)
-- ============================================================================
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
                local firePos = (State.PredictionAim and getgenv().MacroAimPos) and getgenv().MacroAimPos.Position or rawTarget.Position
                local fireCF = (State.PredictionAim and getgenv().MacroAimPos) and getgenv().MacroAimPos or rawTarget.CFrame

                if Method == "FireServer" and typeof(self) == "Instance" and (self.Name == "RemoteEvent" or self.ClassName == "RemoteEvent") then
                    local arg1str = tostring(Args[1])
                    if arg1str ~= "true" and arg1str ~= "false" then
                        for i, v in ipairs(Args) do
                            local tv = typeof(v)
                            if tv == "Vector3" then
                                Args[i] = firePos
                            elseif tv == "CFrame" then
                                Args[i] = fireCF
                            end
                        end
                        return OldNameCall(self, unpack(Args))
                    end
                elseif Method == "InvokeServer" and typeof(self) == "Instance" and self.ClassName == "RemoteFunction" then
                    for i, v in ipairs(Args) do
                        local tv = typeof(v)
                        if tv == "Vector3" then
                            Args[i] = firePos
                        elseif tv == "CFrame" then
                            Args[i] = fireCF
                        elseif tv == "Instance" and (v:IsA("BasePart") or v:IsA("Model")) then
                            Args[i] = rawTarget
                        end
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
-- CHIẾN ĐẤU: FAST ATTACK, FRUIT M1, AUTO SHOOT, AUTO SKILL
-- ============================================================================
TrackThread(task.spawn(function()
    local Modules = ReplicatedStorage:FindFirstChild("Modules")
    local Net = Modules and Modules:FindFirstChild("Net")
    local RegisterAttack = Net and Net:FindFirstChild("RE/RegisterAttack")
    local RegisterHit = Net and Net:FindFirstChild("RE/RegisterHit")

    while not Unloaded do
        task.wait(0.08)
        if State.FastAttack then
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
                                    if #hits >= 5 then break end
                                end
                            end
                        end
                    end
                    if #hits >= 5 then break end
                end

                if #hits > 0 and RegisterAttack and RegisterHit then
                    RegisterAttack:FireServer(-math.huge)
                    RegisterHit:FireServer(hits[1][2], hits)
                end
            end)
        end
    end
end))

-- Fruit M1 & Fruit Instant Kill
TrackThread(task.spawn(function()
    local maxVec = Vector3.new(-9e30, -9e30, -9e30)
    while not Unloaded do
        task.wait(0.08)
        if State.FruitM1 or State.FruitInstantKill then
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

                local targets = {}
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character and IsAlive(p.Character) then
                        local tHrp = p.Character:FindFirstChild("HumanoidRootPart")
                        if tHrp and (tHrp.Position - myHRP.Position).Magnitude < 500 then
                            table.insert(targets, tHrp)
                        end
                    end
                end
                local enemies = Workspace:FindFirstChild("Enemies")
                if enemies then
                    for _, npc in ipairs(enemies:GetChildren()) do
                        if IsAlive(npc) then
                            local tHrp = npc:FindFirstChild("HumanoidRootPart")
                            if tHrp and (tHrp.Position - myHRP.Position).Magnitude < 500 then
                                table.insert(targets, tHrp)
                            end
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
    end
end))

-- Auto Shoot Gun
TrackThread(task.spawn(function()
    local Modules = ReplicatedStorage:FindFirstChild("Modules")
    local Net = Modules and Modules:FindFirstChild("Net")
    local ShootGunEvent = Net and Net:FindFirstChild("RE/ShootGunEvent")
    local lastShoot = 0

    while not Unloaded do
        task.wait(0.04)
        if State.AutoShoot then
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
    end
end))

-- Auto Skill Queue
TrackThread(task.spawn(function()
    local function pressKey(k, hold)
        pcall(function()
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                VirtualInputManager:SendKeyEvent(true, k, false, char.HumanoidRootPart)
                task.wait(hold or 0.05)
                VirtualInputManager:SendKeyEvent(false, k, false, char.HumanoidRootPart)
            end
        end)
    end

    local function equipType(typeCheck)
        local tooltip = (typeCheck == "Fruit") and "Blox Fruit" or typeCheck
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return nil end
        for _, item in ipairs(char:GetChildren()) do
            if item:IsA("Tool") and item.ToolTip == tooltip then return item.Name end
        end
        for _, item in ipairs(LocalPlayer.Backpack:GetChildren()) do
            if item:IsA("Tool") and item.ToolTip == tooltip then
                hum:EquipTool(item)
                return item.Name
            end
        end
        return nil
    end

    while not Unloaded do
        task.wait(0.08)
        if State.AutoSkill and currentTarget and IsAlive(currentTarget.Character) and IsAlive(LocalPlayer.Character) and not _G.IsSkyHopping then
            pcall(function()
                local myPos = LocalPlayer.Character.HumanoidRootPart.Position
                local tPos = (State.PredictionAim and getgenv().LatestPredictedPos) or currentTarget.Character.HumanoidRootPart.Position
                local distXZ = (Vector3.new(tPos.X, 0, tPos.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude
                if distXZ > 45 then return end

                local queue = {}
                for typeName, typeData in pairs(getgenv().Config) do
                    if type(typeData) == "table" and typeData.Enable then
                        for skillKey, skillData in pairs(typeData) do
                            if type(skillData) == "table" and skillData.Enable and skillData.Priority then
                                table.insert(queue, { Type = typeName, Key = skillKey, Data = skillData, Priority = skillData.Priority })
                            end
                        end
                    end
                end
                table.sort(queue, function(a, b) return a.Priority < b.Priority end)

                local allOnCd = true
                for _, item in ipairs(queue) do
                    if not State.AutoSkill or Unloaded then break end
                    local toolName = equipType(item.Type)
                    if toolName then
                        local skillsFolder = LocalPlayer.PlayerGui:FindFirstChild("Main") and LocalPlayer.PlayerGui.Main:FindFirstChild("Skills")
                        local skillGui = skillsFolder and skillsFolder:FindFirstChild(toolName)
                        local cdGui = skillGui and skillGui:FindFirstChild(item.Key) and skillGui[item.Key]:FindFirstChild("Cooldown")
                        if not cdGui or cdGui.AbsoluteSize.X <= 0 then
                            allOnCd = false
                            pressKey(item.Key, item.Data.HoldTime or 0.05)
                            getgenv()._LastSkillTick = tick()
                            break
                        end
                    end
                end
                getgenv().SkillsOnCooldown = allOnCd
            end)
        end
    end
end))

-- ============================================================================
-- DI CHUYỂN & PHÒNG THỦ: NOCLIP, ZERO GRAVITY, SKY HOP, CAPE, WATER WALKER
-- ============================================================================
TrackConn(RunService.Stepped:Connect(function()
    if Unloaded then return end
    if State.Noclip or State.AutoBounty then
        local char = LocalPlayer.Character
        if char then
            for _, v in ipairs(char:GetDescendants()) do
                if v:IsA("BasePart") and v.CanCollide then
                    v.CanCollide = false
                end
            end
        end
    end
end))

TrackConn(RunService.Heartbeat:Connect(function()
    if Unloaded then return end
    if State.ZeroGravity then
        Workspace.Gravity = 0
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hum and hrp and hum.Health > 0 then
            local vel = hrp.AssemblyLinearVelocity
            if vel.Y < 0 then
                hrp.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z)
            end
        end
    elseif Workspace.Gravity == 0 then
        Workspace.Gravity = 196.2
    end
end))

-- Sky Hop Safe Mode
_G.IsSkyHopping = false
TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(0.15)
        if State.SkyHop then
            pcall(function()
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 and hum.MaxHealth > 0 then
                    local hpRatio = hum.Health / hum.MaxHealth
                    if hpRatio < 0.4 and not _G.IsSkyHopping then
                        _G.IsSkyHopping = true
                        local baseY = hrp.Position.Y
                        hrp.CFrame = CFrame.new(hrp.Position.X, baseY + 2000, hrp.Position.Z)
                        Notify("Sky Hop", "Máu thấp (<40%), bay lên trời hồi máu!", 3)
                    elseif hpRatio >= 0.7 and _G.IsSkyHopping then
                        _G.IsSkyHopping = false
                        if currentTarget and IsAlive(currentTarget.Character) then
                            local tHrp = currentTarget.Character.HumanoidRootPart
                            hrp.CFrame = CFrame.new(hrp.Position.X, tHrp.Position.Y + State.YHeight, hrp.Position.Z)
                        end
                    end
                end
            end)
        else
            _G.IsSkyHopping = false
        end
    end
end))

-- Auto Equip Best Speed Cape (Vape Hub)
local SpeedAccessories = {
    { Name = "Pilot Helmet", Bonus = 130 },
    { Name = "Hunter Cape (Black)", Bonus = 80 },
    { Name = "Hunter Cape (Green)", Bonus = 80 },
    { Name = "Hunter Cape (Red)", Bonus = 80 },
    { Name = "Bandanna (Black)", Bonus = 80 },
    { Name = "Dojo Belt (Black)", Bonus = 80 },
    { Name = "Swan Glasses", Bonus = 25 },
}

TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(2)
        if State.AutoCape then
            pcall(function()
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local bp = LocalPlayer:FindFirstChild("Backpack")
                if not hum or hum.Health <= 0 or not bp then return end
                for _, acc in ipairs(SpeedAccessories) do
                    local tool = bp:FindFirstChild(acc.Name)
                    if tool and tool:IsA("Tool") then
                        hum:EquipTool(tool)
                        break
                    end
                end
            end)
        end
    end
end))

-- Water Walker
TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(1)
        pcall(function()
            local water = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("WaterBase-Plane")
            if water then
                if State.WaterWalker then
                    water.Size = Vector3.new(2048, 112, 2048)
                else
                    water.Size = Vector3.new(1000, 112, 1000)
                end
            end
        end)
    end
end))

-- ============================================================================
-- TỘC, HAKI & BUFF: BUSO, KEN, V3, V4, DRACO SORU, TRANSFORM
-- ============================================================================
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
                local dist = (char.HumanoidRootPart.Position - currentTarget.Character.HumanoidRootPart.Position).Magnitude
                if dist < 60 then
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
                local dist = (char.HumanoidRootPart.Position - currentTarget.Character.HumanoidRootPart.Position).Magnitude
                if dist < 150 then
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

-- Auto Enable PvP
TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(2)
        if State.AutoEnablePvP then
            pcall(function()
                if LocalPlayer:GetAttribute("PvpDisabled") == true then
                    ReplicatedStorage.Remotes.CommF_:InvokeServer("EnablePvp")
                end
            end)
        end
    end
end))

-- ============================================================================
-- AUTO BOUNTY HUNT LOOP & TWEEN DI CHUYỂN TỚI MỤC TIÊU
-- ============================================================================
local orbitOffsets = {
    Vector3.new(0.707, 0, 0.707), Vector3.new(-0.707, 0, 0.707),
    Vector3.new(0.707, 0, -0.707), Vector3.new(-0.707, 0, -0.707),
    Vector3.new(0, 0, 1), Vector3.new(0, 0, -1),
    Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0)
}
local offsetIdx = 1
local lastOffsetTick = tick()

local function CleanAlignObjects()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = false end
    if hrp then
        for _, n in ipairs({ "UnifiedAlign", "UnifiedRootAtt", "UnifiedBodyGyro" }) do
            local obj = hrp:FindFirstChild(n)
            if obj then obj:Destroy() end
        end
    end
    local tAtt = Workspace.Terrain:FindFirstChild("UnifiedTargetAtt")
    if tAtt then tAtt:Destroy() end
end

TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait()
        if State.AutoBounty and not _G.IsSkyHopping and not isHopping then
            EnsureTeam()
            if not currentTarget or not IsAlive(currentTarget.Character) or IsInSafeZone(currentTarget) or currentTarget:GetAttribute("PvpDisabled") == true then
                CleanAlignObjects()
                PickNewTarget("tìm mục tiêu")
                task.wait(0.5)
                continue
            end

            pcall(function()
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local tHrp = currentTarget.Character and currentTarget.Character:FindFirstChild("HumanoidRootPart")
                if not hrp or not hum or hum.Health <= 0 or not tHrp then return end

                hum.PlatformStand = true

                local bg = hrp:FindFirstChild("UnifiedBodyGyro") or Instance.new("BodyGyro")
                bg.Name = "UnifiedBodyGyro"
                bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
                bg.P = 50000
                bg.D = 500
                bg.Parent = hrp

                local tAtt = Workspace.Terrain:FindFirstChild("UnifiedTargetAtt") or Instance.new("Attachment")
                tAtt.Name = "UnifiedTargetAtt"
                tAtt.Parent = Workspace.Terrain

                local rAtt = hrp:FindFirstChild("UnifiedRootAtt") or Instance.new("Attachment")
                rAtt.Name = "UnifiedRootAtt"
                rAtt.Parent = hrp

                local align = hrp:FindFirstChild("UnifiedAlign") or Instance.new("AlignPosition")
                align.Name = "UnifiedAlign"
                align.Mode = Enum.PositionAlignmentMode.TwoAttachment
                align.Attachment0 = rAtt
                align.Attachment1 = tAtt
                align.MaxForce = 9e99
                align.MaxVelocity = State.TweenSpeed
                align.Responsiveness = 200
                align.ApplyAtCenterOfMass = true
                align.Parent = hrp
                align.Enabled = true

                local rawTargetPos = (State.PredictionAim and getgenv().LatestPredictedPos) or tHrp.Position
                local yOff = State.YHeight
                if State.SafeCoolDown and getgenv().SkillsOnCooldown then
                    yOff = yOff + 120
                end
                local baseTargetPos = rawTargetPos + Vector3.new(0, yOff, 0)
                local dist = (hrp.Position - baseTargetPos).Magnitude

                if dist > 60 then
                    tAtt.WorldPosition = baseTargetPos
                    bg.CFrame = CFrame.lookAt(hrp.Position, baseTargetPos)
                else
                    if tick() - lastOffsetTick >= 0.45 then
                        offsetIdx = (offsetIdx % #orbitOffsets) + 1
                        lastOffsetTick = tick()
                    end
                    local off = orbitOffsets[offsetIdx]
                    local orbitPos = baseTargetPos + Vector3.new(off.X * State.SpinDistance, math.random(-3, 5), off.Z * State.SpinDistance)
                    orbitPos = Vector3.new(orbitPos.X, math.max(orbitPos.Y, GetWaterSafeY()), orbitPos.Z)
                    tAtt.WorldPosition = orbitPos
                    bg.CFrame = CFrame.lookAt(hrp.Position, baseTargetPos)
                end

                hrp.AssemblyLinearVelocity = Vector3.new(0, 0.01, 0)
                hrp.AssemblyAngularVelocity = Vector3.zero
            end)
        else
            CleanAlignObjects()
            task.wait(0.2)
        end
    end
end))

-- ============================================================================
-- THEO DÕI BOUNTY KIẾM ĐƯỢC, CHAT MESSAGE, WEBHOOK & LOW PING HOP
-- ============================================================================
local lastBounty = GetBounty(LocalPlayer)
TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(0.5)
        pcall(function()
            local cur = GetBounty(LocalPlayer)
            if lastBounty > 0 and cur > lastBounty then
                local gained = cur - lastBounty
                sessionBountyEarned = sessionBountyEarned + gained
                totalKills = totalKills + 1
                local tName = currentTarget and currentTarget.Name or "Unknown"

                if State.KillChatMsg then
                    local msg = "Earned +" .. FormatNumber(gained) .. " Bounty from " .. tName
                    pcall(function()
                        local tcs = Services.TextChatService
                        if tcs and tcs.ChatVersion == Enum.ChatVersion.TextChatService then
                            tcs.TextChannels.RBXGeneral:SendAsync(msg)
                        else
                            ReplicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer(msg, "All")
                        end
                    end)
                end

                if State.WebhookEnabled and State.WebhookUrl ~= "" then
                    local req = (syn and syn.request) or http_request or request
                    if type(req) == "function" then
                        pcall(function()
                            req({
                                Url = State.WebhookUrl,
                                Method = "POST",
                                Headers = { ["Content-Type"] = "application/json" },
                                Body = HttpService:JSONEncode({
                                    embeds = {{
                                        title = "Auto Bounty - Kill",
                                        color = 5763719,
                                        fields = {
                                            { name = "Target", value = tName, inline = true },
                                            { name = "Earned", value = "+" .. FormatNumber(gained), inline = true },
                                            { name = "Total Session", value = FormatNumber(sessionBountyEarned), inline = true },
                                            { name = "Current Bounty", value = FormatNumber(cur), inline = true },
                                        }
                                    }}
                                })
                            })
                        end)
                    end
                end
            end
            lastBounty = cur
        end)

        if State.HopLowPing and State.AutoBounty then
            pcall(function()
                local pingMs = math.round(LocalPlayer:GetNetworkPing() * 1000)
                if pingMs > State.MaxPingMs then
                    Notify("Ping Monitor", "Ping cao (" .. pingMs .. "ms), chuyển server!", 3)
                    HopServer()
                end
            end)
        end
    end
end))

-- ============================================================================
-- XÂY DỰNG GIAO DIỆN TÍCH HỢP (BẬT/TẮT, THU GỌN, XOÁ, TỪNG PHẦN & CHỨC NĂNG)
-- ============================================================================
local MainGui = Instance.new("ScreenGui")
MainGui.Name = "UnifiedAutoBountyUI_" .. math.random(1000, 9999)
MainGui.ResetOnSpawn = false
MainGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
MainGui.DisplayOrder = 9999
pcall(function() MainGui.Parent = gethui and gethui() or CoreGui end)
if not MainGui.Parent then MainGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
TrackObj(MainGui)
getgenv().MainUI = MainGui

-- Nút nổi Bật/Tắt UI (Floating Toggle Button)
local FloatBtn = Instance.new("TextButton", MainGui)
FloatBtn.Name = "FloatingToggle"
FloatBtn.Size = UDim2.new(0, 46, 0, 46)
FloatBtn.Position = UDim2.new(0, 16, 0.5, -23)
FloatBtn.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
FloatBtn.Text = "AB"
FloatBtn.Font = Enum.Font.GothamBold
FloatBtn.TextSize = 15
FloatBtn.TextColor3 = Color3.fromRGB(100, 185, 255)
FloatBtn.AutoButtonColor = false
Instance.new("UICorner", FloatBtn).CornerRadius = UDim.new(1, 0)
local floatStroke = Instance.new("UIStroke", FloatBtn)
floatStroke.Color = Color3.fromRGB(90, 170, 255)
floatStroke.Thickness = 1.6

-- Cửa sổ chính
local MainFrame = Instance.new("Frame", MainGui)
MainFrame.Name = "MainWindow"
MainFrame.Size = UDim2.new(0, 430, 0, 500)
MainFrame.Position = UDim2.new(0.5, -215, 0.5, -250)
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 17, 23)
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)
local mainStroke = Instance.new("UIStroke", MainFrame)
mainStroke.Color = Color3.fromRGB(55, 65, 85)
mainStroke.Thickness = 1.4

-- Hàm kéo thả mượt (PC & Mobile)
local function MakeDraggable(frame, handle)
    local dragging, dragStart, startPos
    TrackConn(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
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

-- Header Bar
local Header = Instance.new("Frame", MainFrame)
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
Header.BorderSizePixel = 0
MakeDraggable(MainFrame, Header)

local HeaderCorner = Instance.new("UICorner", Header)
HeaderCorner.CornerRadius = UDim.new(0, 12)

local TitleLbl = Instance.new("TextLabel", Header)
TitleLbl.Size = UDim2.new(1, -140, 1, 0)
TitleLbl.Position = UDim2.new(0, 14, 0, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.Text = "AUTO BOUNTY HUB"
TitleLbl.TextSize = 14
TitleLbl.TextColor3 = Color3.fromRGB(240, 244, 255)
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left

local function CreateHeaderBtn(text, offsetX, bgColor)
    local btn = Instance.new("TextButton", Header)
    btn.Size = UDim2.new(0, 28, 0, 28)
    btn.Position = UDim2.new(1, offsetX, 0.5, -14)
    btn.BackgroundColor3 = bgColor
    btn.Font = Enum.Font.GothamBold
    btn.Text = text
    btn.TextSize = 14
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.AutoButtonColor = false
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
    return btn
end

-- 3 Nút điều khiển cửa sổ: Ẩn/Hiện (_), Thu gọn (-), Xoá (X)
local HideBtn = CreateHeaderBtn("👁", -104, Color3.fromRGB(45, 52, 70))
local CollapseBtn = CreateHeaderBtn("-", -70, Color3.fromRGB(52, 88, 145))
local DestroyBtn = CreateHeaderBtn("X", -36, Color3.fromRGB(185, 55, 65))

-- Thanh trạng thái Live Stats
local StatusBar = Instance.new("Frame", MainFrame)
StatusBar.Size = UDim2.new(1, -20, 0, 32)
StatusBar.Position = UDim2.new(0, 10, 0, 48)
StatusBar.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
StatusBar.BorderSizePixel = 0
Instance.new("UICorner", StatusBar).CornerRadius = UDim.new(0, 8)

local StatusLbl = Instance.new("TextLabel", StatusBar)
StatusLbl.Size = UDim2.new(1, -16, 1, 0)
StatusLbl.Position = UDim2.new(0, 8, 0, 0)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Font = Enum.Font.GothamSemibold
StatusLbl.Text = "Target: Chờ bật | Bounty: +0$ | Kills: 0"
StatusLbl.TextSize = 11.5
StatusLbl.TextColor3 = Color3.fromRGB(145, 200, 255)
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left

-- Scrolling Container cho các phần
local Scroll = Instance.new("ScrollingFrame", MainFrame)
Scroll.Size = UDim2.new(1, -16, 1, -92)
Scroll.Position = UDim2.new(0, 8, 0, 86)
Scroll.BackgroundTransparency = 1
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 4
Scroll.ScrollBarImageColor3 = Color3.fromRGB(90, 140, 220)
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)

local ScrollLayout = Instance.new("UIListLayout", Scroll)
ScrollLayout.Padding = UDim.new(0, 8)
ScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder

local ScrollPad = Instance.new("UIPadding", Scroll)
ScrollPad.PaddingRight = UDim.new(0, 4)
ScrollPad.PaddingBottom = UDim.new(0, 8)

-- ============================================================================
-- COMPONENT BUILDER: SECTION (CÓ THU GỌN + MASTER TOGGLE) & FEATURE TOGGLES
-- ============================================================================
local SectionOrder = 0

local function CreateSection(title, stateKey)
    SectionOrder = SectionOrder + 1
    local secFrame = Instance.new("Frame", Scroll)
    secFrame.Name = "Section_" .. stateKey
    secFrame.Size = UDim2.new(1, 0, 0, 0)
    secFrame.AutomaticSize = Enum.AutomaticSize.Y
    secFrame.BackgroundColor3 = Color3.fromRGB(21, 24, 33)
    secFrame.BorderSizePixel = 0
    secFrame.LayoutOrder = SectionOrder
    Instance.new("UICorner", secFrame).CornerRadius = UDim.new(0, 9)

    local secStroke = Instance.new("UIStroke", secFrame)
    secStroke.Color = Color3.fromRGB(45, 52, 70)
    secStroke.Thickness = 1

    local secLayout = Instance.new("UIListLayout", secFrame)
    secLayout.SortOrder = Enum.SortOrder.LayoutOrder
    secLayout.Padding = UDim.new(0, 0)

    -- Header của Phần
    local secHeader = Instance.new("Frame", secFrame)
    secHeader.Size = UDim2.new(1, 0, 0, 36)
    secHeader.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
    secHeader.BorderSizePixel = 0
    secHeader.LayoutOrder = 1
    Instance.new("UICorner", secHeader).CornerRadius = UDim.new(0, 9)

    local collapseArrow = Instance.new("TextButton", secHeader)
    collapseArrow.Size = UDim2.new(0, 28, 1, 0)
    collapseArrow.Position = UDim2.new(0, 4, 0, 0)
    collapseArrow.BackgroundTransparency = 1
    collapseArrow.Font = Enum.Font.GothamBold
    collapseArrow.Text = "▼"
    collapseArrow.TextSize = 11
    collapseArrow.TextColor3 = Color3.fromRGB(160, 175, 200)

    local secTitle = Instance.new("TextLabel", secHeader)
    secTitle.Size = UDim2.new(1, -100, 1, 0)
    secTitle.Position = UDim2.new(0, 32, 0, 0)
    secTitle.BackgroundTransparency = 1
    secTitle.Font = Enum.Font.GothamBold
    secTitle.Text = title
    secTitle.TextSize = 12.5
    secTitle.TextColor3 = Color3.fromRGB(230, 236, 250)
    secTitle.TextXAlignment = Enum.TextXAlignment.Left

    -- Nút Bật/Tắt cho cả Phần (Master Toggle)
    local masterBtn = Instance.new("TextButton", secHeader)
    masterBtn.Size = UDim2.new(0, 48, 0, 22)
    masterBtn.Position = UDim2.new(1, -58, 0.5, -11)
    masterBtn.BackgroundColor3 = Color3.fromRGB(50, 56, 72)
    masterBtn.Font = Enum.Font.GothamBold
    masterBtn.Text = "OFF"
    masterBtn.TextSize = 10.5
    masterBtn.TextColor3 = Color3.fromRGB(210, 215, 225)
    masterBtn.AutoButtonColor = false
    Instance.new("UICorner", masterBtn).CornerRadius = UDim.new(1, 0)

    -- Container chứa các chức năng con
    local itemsContainer = Instance.new("Frame", secFrame)
    itemsContainer.Size = UDim2.new(1, 0, 0, 0)
    itemsContainer.AutomaticSize = Enum.AutomaticSize.Y
    itemsContainer.BackgroundTransparency = 1
    itemsContainer.LayoutOrder = 2

    local itemsLayout = Instance.new("UIListLayout", itemsContainer)
    itemsLayout.SortOrder = Enum.SortOrder.LayoutOrder
    itemsLayout.Padding = UDim.new(0, 5)

    local itemsPad = Instance.new("UIPadding", itemsContainer)
    itemsPad.PaddingTop = UDim.new(0, 6)
    itemsPad.PaddingBottom = UDim.new(0, 8)
    itemsPad.PaddingLeft = UDim.new(0, 8)
    itemsPad.PaddingRight = UDim.new(0, 8)

    local isCollapsed = false
    collapseArrow.MouseButton1Click:Connect(function()
        isCollapsed = not isCollapsed
        itemsContainer.Visible = not isCollapsed
        collapseArrow.Text = isCollapsed and "►" or "▼"
    end)

    local childSetters = {}
    local itemOrder = 0

    local function UpdateMasterVisual(on)
        masterBtn.Text = on and "ON" or "OFF"
        TweenService:Create(masterBtn, TweenInfo.new(0.18), {
            BackgroundColor3 = on and Color3.fromRGB(46, 160, 100) or Color3.fromRGB(50, 56, 72)
        }):Play()
    end

    masterBtn.MouseButton1Click:Connect(function()
        local newVal = not State[stateKey]
        State[stateKey] = newVal
        UpdateMasterVisual(newVal)
        for _, setter in ipairs(childSetters) do
            setter(newVal)
        end
    end)

    local api = {}

    function api:AddToggle(label, cfgKey, onChange)
        itemOrder = itemOrder + 1
        local row = Instance.new("Frame", itemsContainer)
        row.Size = UDim2.new(1, 0, 0, 32)
        row.BackgroundColor3 = Color3.fromRGB(28, 32, 43)
        row.BorderSizePixel = 0
        row.LayoutOrder = itemOrder
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

        local lbl = Instance.new("TextLabel", row)
        lbl.Size = UDim2.new(1, -68, 1, 0)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Gotham
        lbl.Text = label
        lbl.TextSize = 12
        lbl.TextColor3 = Color3.fromRGB(220, 226, 240)
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local pill = Instance.new("TextButton", row)
        pill.Size = UDim2.new(0, 44, 0, 22)
        pill.Position = UDim2.new(1, -52, 0.5, -11)
        pill.BackgroundColor3 = State[cfgKey] and Color3.fromRGB(60, 145, 235) or Color3.fromRGB(52, 58, 74)
        pill.Text = ""
        pill.AutoButtonColor = false
        Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

        local knob = Instance.new("Frame", pill)
        knob.Size = UDim2.new(0, 16, 0, 16)
        knob.Position = State[cfgKey] and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

        local function SetState(val)
            State[cfgKey] = val
            TweenService:Create(pill, TweenInfo.new(0.16), {
                BackgroundColor3 = val and Color3.fromRGB(60, 145, 235) or Color3.fromRGB(52, 58, 74)
            }):Play()
            TweenService:Create(knob, TweenInfo.new(0.16), {
                Position = val and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
            }):Play()
            if onChange then pcall(onChange, val) end
        end

        pill.MouseButton1Click:Connect(function()
            SetState(not State[cfgKey])
        end)

        table.insert(childSetters, SetState)
        return SetState
    end

    function api:AddButton(label, callback)
        itemOrder = itemOrder + 1
        local btn = Instance.new("TextButton", itemsContainer)
        btn.Size = UDim2.new(1, 0, 0, 30)
        btn.BackgroundColor3 = Color3.fromRGB(45, 85, 145)
        btn.Font = Enum.Font.GothamSemibold
        btn.Text = label
        btn.TextSize = 12
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.LayoutOrder = itemOrder
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
        btn.MouseButton1Click:Connect(function()
            pcall(callback)
        end)
    end

    function api:AddCycle(label, cfgKey, options)
        itemOrder = itemOrder + 1
        local row = Instance.new("Frame", itemsContainer)
        row.Size = UDim2.new(1, 0, 0, 32)
        row.BackgroundColor3 = Color3.fromRGB(28, 32, 43)
        row.LayoutOrder = itemOrder
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

        local lbl = Instance.new("TextLabel", row)
        lbl.Size = UDim2.new(0.55, -10, 1, 0)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Gotham
        lbl.Text = label
        lbl.TextSize = 12
        lbl.TextColor3 = Color3.fromRGB(220, 226, 240)
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local valBtn = Instance.new("TextButton", row)
        valBtn.Size = UDim2.new(0.45, -10, 0, 22)
        valBtn.Position = UDim2.new(0.55, 2, 0.5, -11)
        valBtn.BackgroundColor3 = Color3.fromRGB(42, 48, 64)
        valBtn.Font = Enum.Font.GothamBold
        valBtn.Text = tostring(State[cfgKey])
        valBtn.TextSize = 11
        valBtn.TextColor3 = Color3.fromRGB(145, 200, 255)
        Instance.new("UICorner", valBtn).CornerRadius = UDim.new(0, 6)

        valBtn.MouseButton1Click:Connect(function()
            local idx = table.find(options, State[cfgKey]) or 1
            idx = (idx % #options) + 1
            State[cfgKey] = options[idx]
            valBtn.Text = tostring(State[cfgKey])
        end)
    end

    function api:AddInput(label, cfgKey, placeholder)
        itemOrder = itemOrder + 1
        local row = Instance.new("Frame", itemsContainer)
        row.Size = UDim2.new(1, 0, 0, 34)
        row.BackgroundColor3 = Color3.fromRGB(28, 32, 43)
        row.LayoutOrder = itemOrder
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

        local lbl = Instance.new("TextLabel", row)
        lbl.Size = UDim2.new(0.42, -8, 1, 0)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Gotham
        lbl.Text = label
        lbl.TextSize = 11.5
        lbl.TextColor3 = Color3.fromRGB(220, 226, 240)
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local box = Instance.new("TextBox", row)
        box.Size = UDim2.new(0.58, -10, 0, 24)
        box.Position = UDim2.new(0.42, 2, 0.5, -12)
        box.BackgroundColor3 = Color3.fromRGB(18, 21, 29)
        box.Font = Enum.Font.Gotham
        box.PlaceholderText = placeholder or "Nhập..."
        box.Text = tostring(State[cfgKey] or "")
        box.TextSize = 11
        box.TextColor3 = Color3.fromRGB(255, 255, 255)
        box.ClearTextOnFocus = false
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

        box.FocusLost:Connect(function()
            local v = box.Text
            if type(State[cfgKey]) == "number" then
                State[cfgKey] = tonumber(v) or State[cfgKey]
            else
                State[cfgKey] = v
            end
        end)
    end

    return api
end

-- ============================================================================
-- KHỞI TẠO CÁC PHẦN & CHỨC NĂNG TRONG GIAO DIỆN
-- ============================================================================

-- PHẦN 1: MAIN / AUTO BOUNTY
local SecMain = CreateSection("1. Chính (Auto Bounty)", "MainSection")
SecMain:AddToggle("Bật Auto Bounty Hunt", "AutoBounty", function(v)
    if not v then
        currentTarget = nil
        CleanAlignObjects()
    end
end)
SecMain:AddCycle("Team", "Team", { "Pirates", "Marines" })
SecMain:AddToggle("Tự động bật PvP", "AutoEnablePvP")
SecMain:AddToggle("Khoá 1 mục tiêu (Single Target)", "SingleTargetEnabled")
SecMain:AddInput("Tên mục tiêu", "SingleTargetName", "Nhập tên người chơi...")
SecMain:AddButton("Đổi / Bỏ qua mục tiêu hiện tại", function()
    if currentTarget then Blacklist[currentTarget.Name] = true end
    PickNewTarget("bỏ qua thủ công")
end)

-- PHẦN 2: COMBAT & ATTACK
local SecCombat = CreateSection("2. Chiến đấu (Combat & Aim)", "CombatSection")
SecCombat:AddToggle("Fast Attack (Đánh nhanh)", "FastAttack")
SecCombat:AddToggle("Auto Fruit M1", "FruitM1")
SecCombat:AddToggle("Fruit Instant Kill (M1)", "FruitInstantKill")
SecCombat:AddToggle("Auto Skill (Melee/Sword/Fruit)", "AutoSkill")
SecCombat:AddToggle("Auto Shoot (Súng)", "AutoShoot")
SecCombat:AddToggle("Silent Aim (Tự ngắm)", "SilentAim")
SecCombat:AddToggle("Prediction Aim (Đoán hướng)", "PredictionAim")
SecCombat:AddToggle("Camera Lock (Khoá góc nhìn)", "CameraLock")

-- PHẦN 3: MOVEMENT & DEFENSE
local SecMove = CreateSection("3. Di chuyển & Phòng thủ", "MovementSection")
SecMove:AddToggle("Noclip (Đi xuyên vật thể)", "Noclip")
SecMove:AddToggle("Zero Gravity (Chống rơi)", "ZeroGravity")
SecMove:AddToggle("Sky Hop (Bay lên khi máu < 40%)", "SkyHop")
SecMove:AddToggle("Safe Cooldown (Né khi hồi chiêu)", "SafeCoolDown")
SecMove:AddToggle("Tự trang bị Cape/Helmet tăng tốc", "AutoCape")
SecMove:AddToggle("Water Walker (Đi trên nước)", "WaterWalker")
SecMove:AddInput("Tốc độ Tween", "TweenSpeed", "250")
SecMove:AddInput("Khoảng cách xoay (Spin)", "SpinDistance", "10")
SecMove:AddInput("Độ cao Y", "YHeight", "5")

-- PHẦN 4: RACE & HAKI
local SecBuff = CreateSection("4. Tộc & Haki (Buffs)", "BuffSection")
SecBuff:AddToggle("Auto Buso Haki", "AutoBuso")
SecBuff:AddToggle("Auto Observation (Ken)", "AutoKen")
SecBuff:AddToggle("Auto Race V3", "AutoV3")
SecBuff:AddToggle("Auto Race V4 (Awakening)", "AutoV4")
SecBuff:AddToggle("Auto Draco Soru (Phím R)", "AutoDracoSoru")
SecBuff:AddToggle("Auto Transform (Phím V)", "AutoTransform")

-- PHẦN 5: VISUALS & FPS
local SecVisual = CreateSection("5. Hiển thị & Tối ưu (Visuals)", "VisualSection")
SecVisual:AddToggle("ESP Highlight + Tracer", "HighlightESP")
SecVisual:AddToggle("ESP Bảng tên + Máu + Khoảng cách", "BillboardESP")
SecVisual:AddToggle("Boost FPS (Giảm lag, tắt hiệu ứng)", "BoostFPS", function(v)
    if v then ApplyBoostFPS() end
end)
SecVisual:AddToggle("Black Screen (Màn hình đen treo máy)", "BlackScreen")

-- PHẦN 6: SERVER HOP & MISC
local SecMisc = CreateSection("6. Server Hop & Khác", "MiscSection")
SecMisc:AddToggle("Tự động Hop Server khi hết mục tiêu", "AutoServerHop")
SecMisc:AddToggle("Hop Server khi Ping cao", "HopLowPing")
SecMisc:AddInput("Giới hạn Ping (ms)", "MaxPingMs", "350")
SecMisc:AddToggle("Chat thông báo khi hạ mục tiêu", "KillChatMsg")
SecMisc:AddToggle("Gửi Discord Webhook khi hạ", "WebhookEnabled")
SecMisc:AddInput("Webhook URL", "WebhookUrl", "https://discord.com/api/webhooks/...")
SecMisc:AddButton("Hop Server ngay lập tức", function()
    HopServer()
end)

-- ============================================================================
-- LOGIC NÚT BẬT/TẮT UI, THU GỌN CỬA SỔ, XOÁ HOÀN TOÀN SCRIPT
-- ============================================================================
local uiVisible = true
local uiCollapsed = false
local normalSize = UDim2.new(0, 430, 0, 500)
local collapsedSize = UDim2.new(0, 430, 0, 42)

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
    StatusBar.Visible = not uiCollapsed
    Scroll.Visible = not uiCollapsed
    TweenService:Create(MainFrame, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Size = uiCollapsed and collapsedSize or normalSize
    }):Play()
end)

-- Cập nhật thanh trạng thái trên UI
TrackThread(task.spawn(function()
    while not Unloaded do
        task.wait(0.35)
        pcall(function()
            local tText = "Chưa có"
            if currentTarget and currentTarget.Character then
                local hum = currentTarget.Character:FindFirstChildOfClass("Humanoid")
                local tHrp = currentTarget.Character:FindFirstChild("HumanoidRootPart")
                local mHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                local hp = hum and math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100) or 0
                local dist = (tHrp and mHrp) and math.floor((tHrp.Position - mHrp.Position).Magnitude) or 0
                tText = string.format("%s (%d%% | %dm)", currentTarget.Name, hp, dist)
            end
            StatusLbl.Text = string.format("Target: %s | +%s$ | Kills: %d", tText, FormatNumber(sessionBountyEarned), totalKills)
        end)
    end
end))

-- Hàm xoá sạch hoàn toàn (Clean Destroy)
local function CleanupAll()
    if Unloaded then return end
    Unloaded = true
    for k, v in pairs(State) do
        if type(v) == "boolean" then State[k] = false end
    end
    currentTarget = nil
    getgenv().CurrentTarget = nil
    getgenv().CurrentTargetPart = nil
    getgenv().LatestPredictedPos = nil
    getgenv().MacroAimPos = nil
    getgenv().SilentAimPlayer = nil
    _G.IsSkyHopping = false

    pcall(CleanAlignObjects)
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

Notify("Auto Bounty Hub", "Đã tải thành công! Nhấn RightControl hoặc nút AB để ẩn/hiện.", 4)
