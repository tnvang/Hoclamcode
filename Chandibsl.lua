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

local getgenv = getgenv or function() return _G end
for _, key in ipairs({ "UnifiedBounty_Cleanup", "ShinBounty_Cleanup" }) do
    if getgenv()[key] then pcall(getgenv()[key]) end
end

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

local FONT = Enum.Font.SourceSans
local FONTB = Enum.Font.SourceSansBold
local FONTS = Enum.Font.SourceSansSemibold
local LOGO_ID = "rbxassetid://115603165979013"
local WHITE = Color3.new(1, 1, 1)

local Theme = {
    Glass = Color3.fromRGB(10, 14, 28),
    GlassLight = Color3.fromRGB(40, 56, 96),
    Accent = Color3.fromRGB(104, 176, 255),
    Cyan = Color3.fromRGB(120, 232, 255),
    Violet = Color3.fromRGB(164, 132, 255),
    Text = Color3.fromRGB(240, 245, 255),
    Sub = Color3.fromRGB(168, 180, 208),
    On = Color3.fromRGB(70, 210, 150),
    Off = Color3.fromRGB(74, 84, 110),
    Red = Color3.fromRGB(240, 96, 108),
    Gold = Color3.fromRGB(255, 214, 110),
}

local function New(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do
        obj[k] = v
    end
    if parent then obj.Parent = parent end
    return obj
end

local function Corner(obj, radius)
    return New("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

local function Stroke(obj, color, transparency, thickness)
    return New("UIStroke", {
        Color = color,
        Transparency = transparency,
        Thickness = thickness,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, obj)
end


-- Viền kính: sáng ở góc trên trái, mờ dần về góc dưới phải
local function GlassEdge(obj, thickness, strong, weak)
    local s = New("UIStroke", {
        Color = WHITE,
        Transparency = 0,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, obj)
    New("UIGradient", {
        Color = ColorSequence.new(WHITE, Theme.Accent),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, strong or 0.35),
            NumberSequenceKeypoint.new(0.5, 0.82),
            NumberSequenceKeypoint.new(1, weak or 0.6),
        }),
        Rotation = 45,
    }, s)
    return s
end

-- Thanh màu chuyển Accent -> Violet -> Cyan
local function RainbowGradient(parent, fade)
    return New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Theme.Accent),
            ColorSequenceKeypoint.new(0.5, Theme.Violet),
            ColorSequenceKeypoint.new(1, Theme.Cyan),
        }),
        Transparency = fade and NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 1),
        }) or NumberSequence.new(0),
    }, parent)
end

local function ParentTop(obj)
    pcall(function() obj.Parent = (gethui and gethui()) or CoreGui end)
    if not obj.Parent then obj.Parent = LocalPlayer:WaitForChild("PlayerGui") end
end

local function ParentCore(obj)
    pcall(function() obj.Parent = CoreGui end)
    if not obj.Parent then obj.Parent = LocalPlayer:WaitForChild("PlayerGui") end
end

local Intro = {}
do
    local camera = Workspace.CurrentCamera
    local view = camera and camera.ViewportSize or Vector2.new(800, 450)
    local finished = false

    local gui = New("ScreenGui", {
        Name = "ShinIntro_" .. math.random(1000, 9999),
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 100000,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    ParentTop(gui)
    TrackObj(gui)

    local veil = New("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(3, 6, 14),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = true,
    }, gui)

    local CARD_W, CARD_H = 380, 206
    local fitScale = math.clamp(math.min(view.X / (CARD_W + 40), view.Y / (CARD_H + 40)), 0.55, 1)

    local card = New("CanvasGroup", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(CARD_W, CARD_H),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        GroupTransparency = 1,
    }, veil)
    Corner(card, 18)
    local cardScale = New("UIScale", { Scale = fitScale * 0.92 }, card)

    -- nền kính
    local back = New("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 0,
    }, card)
    New("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(44, 62, 106), Color3.fromRGB(8, 12, 26)),
        Transparency = NumberSequence.new(0.1, 0.3),
        Rotation = 40,
    }, back)

    local sheen = New("Frame", {
        Size = UDim2.new(1, 0, 0, 64),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, card)
    New("UIGradient", {
        Transparency = NumberSequence.new(0.88, 1),
        Rotation = 90,
    }, sheen)

    local border = New("Frame", {
        Position = UDim2.fromOffset(1, 1),
        Size = UDim2.new(1, -2, 1, -2),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 20,
    }, card)
    Corner(border, 17)
    GlassEdge(border, 1.2, 0.3, 0.55)

    -- logo + quầng sáng
    local glow = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 38),
        Size = UDim2.fromOffset(50, 50),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.82,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, card)
    Corner(glow, 30)
    Stroke(glow, Theme.Cyan, 0.6, 1.2)

    local logo = New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 38),
        Size = UDim2.fromOffset(30, 30),
        BackgroundTransparency = 1,
        Image = LOGO_ID,
        ImageColor3 = WHITE,
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 3,
    }, card)
    New("UIAspectRatioConstraint", { AspectRatio = 1 }, logo)

    -- S H I N   R O B L O X
    local holder = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 68),
        Size = UDim2.fromOffset(CARD_W, 40),
        BackgroundTransparency = 1,
        ZIndex = 3,
    }, card)
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, holder)

    local letters = {}
    local phrase = "SHIN ROBLOX"
    for i = 1, #phrase do
        local ch = string.sub(phrase, i, i)
        if ch == " " then
            New("Frame", {
                Size = UDim2.fromOffset(18, 10),
                BackgroundTransparency = 1,
                LayoutOrder = i,
            }, holder)
        else
            letters[#letters + 1] = New("TextLabel", {
                Size = UDim2.fromOffset(24, 40),
                BackgroundTransparency = 1,
                Text = ch,
                Font = FONTB,
                TextSize = 14,
                TextColor3 = Theme.Text,
                TextTransparency = 1,
                TextStrokeColor3 = Theme.Accent,
                TextStrokeTransparency = 1,
                LayoutOrder = i,
                ZIndex = 3,
            }, holder)
        end
    end

    local tagline = New("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 110),
        Size = UDim2.fromOffset(CARD_W - 20, 14),
        BackgroundTransparency = 1,
        Font = FONTS,
        Text = "A U T O   B O U N T Y   H U B",
        TextSize = 11,
        TextColor3 = Theme.Gold,
        TextTransparency = 1,
        ZIndex = 3,
    }, card)

    local line = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 130),
        Size = UDim2.fromOffset(0, 2),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, card)
    RainbowGradient(line, true)

    local curLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 142),
        Size = UDim2.fromOffset(CARD_W - 24, 18),
        BackgroundTransparency = 1,
        Font = FONTB,
        Text = "Đang khởi động...",
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextTransparency = 1,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 3,
    }, card)

    local nextLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 160),
        Size = UDim2.fromOffset(CARD_W - 24, 15),
        BackgroundTransparency = 1,
        Font = FONT,
        Text = "",
        TextSize = 12,
        TextColor3 = Theme.Sub,
        TextTransparency = 1,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 3,
    }, card)

    local track = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 183),
        Size = UDim2.fromOffset(280, 4),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, card)
    Corner(track, 2)

    local fill = New("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, track)
    Corner(fill, 2)
    RainbowGradient(fill, false)

    local stepLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 190),
        Size = UDim2.fromOffset(280, 14),
        BackgroundTransparency = 1,
        Font = FONTS,
        Text = "",
        TextSize = 11,
        TextColor3 = Theme.Sub,
        TextTransparency = 1,
        ZIndex = 3,
    }, card)

    function Intro.Play()
        TweenService:Create(veil, TweenInfo.new(0.35), { BackgroundTransparency = 0.25 }):Play()
        TweenService:Create(card, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            GroupTransparency = 0,
        }):Play()
        TweenService:Create(cardScale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Scale = fitScale,
        }):Play()
        TweenService:Create(logo, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            ImageTransparency = 0,
            Size = UDim2.fromOffset(40, 40),
        }):Play()
        -- quầng sáng thở nhẹ quanh logo
        TweenService:Create(glow, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
            Size = UDim2.fromOffset(62, 62),
            BackgroundTransparency = 0.92,
        }):Play()
        for _, l in ipairs({ curLbl, nextLbl, stepLbl }) do
            TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
        end
        TweenService:Create(track, TweenInfo.new(0.4), { BackgroundTransparency = 0.85 }):Play()
        TweenService:Create(fill, TweenInfo.new(0.4), { BackgroundTransparency = 0 }):Play()

        task.spawn(function()
            task.wait(0.25)
            for _, l in ipairs(letters) do
                if Unloaded then return end
                TweenService:Create(l, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                    TextTransparency = 0,
                    TextStrokeTransparency = 0.65,
                    TextSize = 30,
                }):Play()
                task.wait(0.06)
            end
            TweenService:Create(line, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                Size = UDim2.fromOffset(190, 2),
            }):Play()
            TweenService:Create(tagline, TweenInfo.new(0.5), { TextTransparency = 0.1 }):Play()
            task.wait(0.35)
            -- sóng sáng chạy qua từng chữ
            while not finished and not Unloaded do
                for _, l in ipairs(letters) do
                    if finished or Unloaded then break end
                    TweenService:Create(l, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, true), {
                        TextColor3 = Theme.Cyan,
                        TextStrokeTransparency = 0.25,
                    }):Play()
                    task.wait(0.08)
                end
                task.wait(0.9)
            end
        end)
    end

    function Intro.Set(current, upcoming, index, total)
        curLbl.TextColor3 = Theme.Text
        curLbl.Text = "Đang chuẩn bị: " .. current
        nextLbl.Text = upcoming and ("Tiếp theo: " .. upcoming) or "Tiếp theo: Mở giao diện"
        stepLbl.Text = index .. " / " .. total .. "  •  " .. math.floor(((index - 1) / total) * 100) .. "%"
        TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(math.clamp((index - 1) / total, 0, 1), 0, 1, 0),
        }):Play()
    end

    function Intro.Warn(text)
        curLbl.TextColor3 = Theme.Gold
        curLbl.Text = text
    end

    function Intro.Finish()
        finished = true
        curLbl.TextColor3 = Theme.On
        curLbl.Text = "Hoàn tất! Mọi phần đã được nạp"
        nextLbl.Text = "Đang mở giao diện..."
        stepLbl.Text = "100%"
        TweenService:Create(fill, TweenInfo.new(0.25), { Size = UDim2.new(1, 0, 1, 0) }):Play()
        task.wait(0.7)
        local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        TweenService:Create(card, info, { GroupTransparency = 1 }):Play()
        TweenService:Create(cardScale, info, { Scale = fitScale * 1.05 }):Play()
        TweenService:Create(veil, info, { BackgroundTransparency = 1 }):Play()
        task.wait(0.5)
        pcall(function() gui:Destroy() end)
    end

    Intro.Play()
end

local State = {

    MainSection = false,
    AutoBounty = false,
    HuntMode = "method1",
    Team = (getgenv().Team == "Marines") and "Marines" or "Pirates",
    AutoEnablePvP = true,
    SingleTargetEnabled = false,
    SingleTargetName = "",
    OnlySelected = true,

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

    BuffSection = false,
    AutoBuso = false,
    AutoKen = false,
    AutoV3 = false,
    AutoV4 = false,
    AutoDracoSoru = false,
    AutoTransform = false,

    VisualSection = false,
    HighlightESP = false,
    BillboardESP = false,
    BoostFPS = false,
    BlackScreen = false,

    MiscSection = false,
    AutoServerHop = false,
    HopLowPing = false,
    MaxPingMs = 350,
    KillChatMsg = false,
    WebhookEnabled = false,
    WebhookUrl = "",
}

getgenv().Config = getgenv().Config or {}
getgenv().Config["Melee"] = getgenv().Config["Melee"] or { Enable = true, Z = { Enable = true, Priority = 1, HoldTime = 0.05 }, X = { Enable = true, Priority = 2, HoldTime = 0.05 }, C = { Enable = true, Priority = 3, HoldTime = 0.05 } }
getgenv().Config["Sword"] = getgenv().Config["Sword"] or { Enable = true, Z = { Enable = true, Priority = 4, HoldTime = 0.05 }, X = { Enable = true, Priority = 5, HoldTime = 0.05 } }
getgenv().Config["Fruit"] = getgenv().Config["Fruit"] or { Enable = true, Z = { Enable = true, Priority = 6, HoldTime = 0.1 }, X = { Enable = true, Priority = 7, HoldTime = 0.1 }, C = { Enable = true, Priority = 8, HoldTime = 0.1 }, V = { Enable = true, Priority = 9, HoldTime = 0.1 } }
getgenv().Config["Gun"] = getgenv().Config["Gun"] or { Enable = false, Z = { Enable = true, Priority = 10, HoldTime = 0.05 }, X = { Enable = true, Priority = 11, HoldTime = 0.05 } }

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
    return (s:reverse():gsub("%d%d%d", "%1,"):reverse():gsub("^,", ""))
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

local function IsInSafeZoneRaw(p)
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

-- Cache 0.25s: tránh quét SafeZones liên tục (mỗi frame / mỗi người chơi)
local safeCache = setmetatable({}, { __mode = "k" })
local function IsInSafeZone(p)
    if not p or not p.Character then return false end
    local now = os.clock()
    local c = safeCache[p]
    local char = p.Character
    if c and c.char == char and now - c.t < 0.25 then return c.v end
    local v = IsInSafeZoneRaw(p)
    if c then
        c.t, c.v, c.char = now, v, char
    else
        safeCache[p] = { t = now, v = v, char = char }
    end
    return v
end

local riskCache, riskAt = false, -10
local function IsRisky()
    if os.clock() - riskAt < 0.5 then return riskCache end
    riskAt = os.clock()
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
    riskCache = (ok and val) and true or false
    return riskCache
end

local waterYCache, waterYAt = 15, -10
local function GetWaterSafeY()
    local now = os.clock()
    if now - waterYAt < 1 then return waterYCache end
    waterYAt = now
    local mapFolder = Workspace:FindFirstChild("Map")
    local waterPlane = mapFolder and mapFolder:FindFirstChild("WaterBase-Plane")
    if waterPlane then
        waterYCache = waterPlane.Position.Y + (waterPlane.Size.Y / 2) + 2
    else
        waterYCache = 15
    end
    return waterYCache
end

local NotifyGui = New("ScreenGui", {
    Name = "ShinNotify_" .. math.random(1000, 9999),
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 99999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
ParentTop(NotifyGui)
TrackObj(NotifyGui)

local activeNotifs = {}
local NOTIF_W, NOTIF_GAP, NOTIF_TOP = 236, 6, 12

local function RestackNotifs()
    local y = NOTIF_TOP
    for _, nf in ipairs(activeNotifs) do
        if nf.frame and nf.frame.Parent then
            TweenService:Create(nf.frame, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                Position = UDim2.new(1, -12, 0, y),
            }):Play()
        end
        y = y + nf.h + NOTIF_GAP
    end
end

local function InferNotifKind(title, msg)
    local s = string.lower(tostring(title) .. " " .. tostring(msg))
    local function has(w) return string.find(s, w, 1, true) ~= nil end
    if has("lỗi") then return "err" end
    if has("cảnh báo") or has("không") or has("ping cao") or has("combat") then return "warn" end
    if has("đã ") or has("hoàn tất") or has("xong") then return "ok" end
    return "info"
end

local NotifColors = {
    info = Theme.Accent,
    ok = Theme.On,
    warn = Theme.Gold,
    err = Theme.Red,
}

local function Notify(title, msg, duration, kind)
    if Unloaded then return end
    duration = duration or 3
    kind = kind or InferNotifKind(title, msg)
    local color = NotifColors[kind] or Theme.Accent
    pcall(function()
        local text = tostring(msg)
        local len = utf8.len(text) or #text
        local lines = math.clamp(math.ceil(len * 5.8 / (NOTIF_W - 28)), 1, 3)
        local h = 30 + lines * 14

        local y = NOTIF_TOP
        for _, nf in ipairs(activeNotifs) do y = y + nf.h + NOTIF_GAP end

        local frame = New("CanvasGroup", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, NOTIF_W + 20, 0, y),
            Size = UDim2.fromOffset(NOTIF_W, h),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, NotifyGui)
        Corner(frame, 11)

        local back = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = WHITE,
            BorderSizePixel = 0,
        }, frame)
        New("UIGradient", {
            Color = ColorSequence.new(Color3.fromRGB(46, 64, 108), Color3.fromRGB(8, 12, 26)),
            Transparency = NumberSequence.new(0.14, 0.34),
            Rotation = 35,
        }, back)

        local sheen = New("Frame", {
            Size = UDim2.new(1, 0, 0, 22),
            BackgroundColor3 = WHITE,
            BorderSizePixel = 0,
        }, frame)
        New("UIGradient", { Transparency = NumberSequence.new(0.9, 1), Rotation = 90 }, sheen)

        local edge = New("Frame", {
            Position = UDim2.fromOffset(1, 1),
            Size = UDim2.new(1, -2, 1, -2),
            BackgroundTransparency = 1,
            ZIndex = 10,
        }, frame)
        Corner(edge, 10)
        GlassEdge(edge, 1, 0.4, 0.65)

        local dot = New("Frame", {
            Position = UDim2.fromOffset(11, 10),
            Size = UDim2.fromOffset(7, 7),
            BackgroundColor3 = color,
            BorderSizePixel = 0,
            ZIndex = 3,
        }, frame)
        Corner(dot, 4)
        Stroke(dot, color, 0.6, 2)

        New("TextLabel", {
            Position = UDim2.fromOffset(25, 4),
            Size = UDim2.new(1, -36, 0, 18),
            BackgroundTransparency = 1,
            Font = FONTB,
            Text = tostring(title),
            TextSize = 14,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 3,
        }, frame)

        New("TextLabel", {
            Position = UDim2.fromOffset(12, 23),
            Size = UDim2.new(1, -24, 0, h - 30),
            BackgroundTransparency = 1,
            Font = FONT,
            Text = text,
            TextSize = 12,
            TextColor3 = Theme.Sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            ZIndex = 3,
        }, frame)

        -- thanh đếm ngược
        local bar = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 2),
            BackgroundColor3 = color,
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            ZIndex = 4,
        }, frame)
        TweenService:Create(bar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
            Size = UDim2.new(0, 0, 0, 2),
        }):Play()

        local entry = { frame = frame, h = h }
        table.insert(activeNotifs, entry)
        RestackNotifs()

        task.delay(duration, function()
            for i, nf in ipairs(activeNotifs) do
                if nf == entry then
                    table.remove(activeNotifs, i)
                    break
                end
            end
            RestackNotifs()
            if frame and frame.Parent then
                local tw = TweenService:Create(frame, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                    Position = UDim2.new(1, NOTIF_W + 20, 0, frame.Position.Y.Offset),
                    GroupTransparency = 1,
                })
                tw:Play()
                tw.Completed:Connect(function() frame:Destroy() end)
            end
        end)
    end)
end

local function EnsureTeam()
    if LocalPlayer.Team then return end
    pcall(function()
        if not LocalPlayer.Team then
            ReplicatedStorage.Remotes.CommF_:InvokeServer("SetTeam", State.Team)
        end
    end)
end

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

local SelectedOrder = {}

local function GetNearestTarget()
    local localHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not localHrp then return nil end

    if #SelectedOrder > 0 then
        for _, uid in ipairs(SelectedOrder) do
            local sp = Players:GetPlayerByUserId(uid)
            if sp and sp ~= LocalPlayer and IsValidTarget(sp) then
                return sp
            end
        end
        if State.OnlySelected then return nil end
    end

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

        if #candidates > 0 then
            local pick = candidates[math.random(1, #candidates)]
            Notify("Server Hop", "Đang chuyển sang server mới...", 3)
            if sb then
                pcall(function() sb:InvokeServer("teleport", pick) end)
            else
                pcall(function() Services.TeleportService:TeleportToPlaceInstance(game.PlaceId, pick, LocalPlayer) end)
            end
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
        if State.AutoServerHop and State.AutoBounty and #SelectedOrder == 0 then
            HopServer()
        end
    end
end

local ApplyBoostFPS
local function BootVisuals()

local ESPhighlight = Instance.new("Highlight")
ESPhighlight.Name = "UnifiedMacroESP"
ESPhighlight.FillColor = Color3.fromRGB(255, 50, 50)
ESPhighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
ESPhighlight.FillTransparency = 0.5
ESPhighlight.Enabled = false
ParentCore(ESPhighlight)
TrackObj(ESPhighlight)

local TracerLine = Instance.new("LineHandleAdornment")
TracerLine.Name = "UnifiedMacroTracer"
TracerLine.Color3 = Color3.fromRGB(255, 60, 60)
TracerLine.Thickness = 4
TracerLine.ZIndex = 10
TracerLine.AlwaysOnTop = true
TracerLine.Visible = false
ParentCore(TracerLine)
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
bsTitle.Text = "SHIN ROBLOX - MÀN HÌNH ĐEN"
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

function ApplyBoostFPS()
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

local lastEspText, lastBsText = 0, 0
TrackConn(RunService.RenderStepped:Connect(function()
    if Unloaded then return end
    local Camera = Workspace.CurrentCamera
    if not Camera then return end
    local G = getgenv()
    local now = os.clock()

    local targetPlayer = currentTarget
    local tChar = targetPlayer and targetPlayer.Parent and targetPlayer.Character
    local tRoot = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("UpperTorso"))
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    G.CurrentTargetPart = tRoot

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

    local alive = tRoot ~= nil and tHum ~= nil and tHum.Health > 0

    if alive then
        local ok, pPos = pcall(GetPredictedPosition, targetPlayer)
        if ok and pPos and pPos.Magnitude < 1e7 then
            G.LatestPredictedPos = pPos
            G.SilentAimPlayer = pPos
            local camPos = Camera.CFrame.Position
            if (pPos - camPos).Magnitude > 0.01 then
                G.MacroAimPos = CFrame.lookAt(pPos, pPos + (pPos - camPos).Unit)
            end
        else
            G.LatestPredictedPos = nil
            G.MacroAimPos = nil
            G.SilentAimPlayer = tRoot.Position
        end
    else
        G.LatestPredictedPos = nil
        G.MacroAimPos = nil
        G.SilentAimPlayer = nil
    end

    -- ESP: chỉ ghi thuộc tính khi thật sự thay đổi
    if State.HighlightESP and alive and tChar and myRoot then
        if ESPhighlight.Adornee ~= tChar then ESPhighlight.Adornee = tChar end
        if not ESPhighlight.Enabled then ESPhighlight.Enabled = true end
        TracerLine.Adornee = myRoot
        TracerLine.Length = (myRoot.Position - tRoot.Position).Magnitude
        TracerLine.CFrame = CFrame.lookAt(Vector3.zero, myRoot.CFrame:PointToObjectSpace(tRoot.Position))
        TracerLine.Visible = true
        if G.LatestPredictedPos then
            PredVisual.Position = G.LatestPredictedPos
            PredVisual.Transparency = 0.25
        else
            PredVisual.Transparency = 1
        end
    elseif ESPhighlight.Enabled or TracerLine.Visible or PredVisual.Transparency < 1 then
        ESPhighlight.Enabled = false
        ESPhighlight.Adornee = nil
        TracerLine.Visible = false
        PredVisual.Transparency = 1
    end

    if State.BillboardESP and alive and tChar then
        local head = tChar:FindFirstChild("Head") or tRoot
        if BillboardESP.Adornee ~= head then BillboardESP.Adornee = head end
        if not BillboardESP.Enabled then BillboardESP.Enabled = true end
        if now - lastEspText > 0.15 then
            lastEspText = now
            local dist = myRoot and math.floor((myRoot.Position - tRoot.Position).Magnitude + 0.5) or 0
            local hp = math.max(0, math.floor(tHum.Health))
            local maxHp = math.max(1, math.floor(tHum.MaxHealth))
            BillboardLabel.Text = string.format("%s\n%dm | HP: %d/%d (%.0f%%)", targetPlayer.Name, dist, hp, maxHp, (hp / maxHp) * 100)
        end
    elseif BillboardESP.Enabled then
        BillboardESP.Enabled = false
        BillboardESP.Adornee = nil
    end

    if State.CameraLock and alive and myHum and myHum.Health > 0 then
        local aimTarget = tChar:FindFirstChild("Head") or tRoot
        local camPos = Camera.CFrame.Position
        if (aimTarget.Position - camPos).Magnitude > 0.1 then
            Camera.CFrame = CFrame.lookAt(camPos, aimTarget.Position)
        end
    end

    if BlackScreenGui.Enabled ~= State.BlackScreen then
        BlackScreenGui.Enabled = State.BlackScreen
    end
    if State.BlackScreen and now - lastBsText > 0.5 then
        lastBsText = now
        local tStr = targetPlayer and (targetPlayer.Name .. " (" .. FormatNumber(GetBounty(targetPlayer)) .. "$)") or "Đang tìm mục tiêu..."
        bsStats.Text = string.format(
            "Target: %s\nBounty Earned: +%s$ | Kills: %d\nTime Elapsed: %s",
            tStr, FormatNumber(sessionBountyEarned), totalKills, FormatTime(os.time() - startTime)
        )
    end
end))
end

local aimInstalled = false
local function BootAim()
    if aimInstalled then return end
    aimInstalled = true

local okAim = pcall(function()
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
    if not okAim then aimInstalled = false end
end

local function BootCombat()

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
                            if model ~= char and model:IsA("Model") and (model:GetPivot().Position - root.Position).Magnitude <= 100 then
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
                        local tHrp = npc:FindFirstChild("HumanoidRootPart")
                        if tHrp and (tHrp.Position - myHRP.Position).Magnitude < 500 and IsAlive(npc) then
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
    end
end))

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
end

local function BootMove()

local noclipParts, noclipChar, noclipAt = {}, nil, 0
TrackConn(RunService.Stepped:Connect(function()
    if Unloaded then return end
    if State.Noclip or State.AutoBounty then
        local char = LocalPlayer.Character
        if char then
            local now = os.clock()
            if char ~= noclipChar or now - noclipAt > 0.5 then
                noclipChar, noclipAt = char, now
                table.clear(noclipParts)
                for _, v in ipairs(char:GetDescendants()) do
                    if v:IsA("BasePart") then noclipParts[#noclipParts + 1] = v end
                end
            end
            for i = 1, #noclipParts do
                local v = noclipParts[i]
                if v.CanCollide then v.CanCollide = false end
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
end

local function BootBuff()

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
end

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

local function BootBounty()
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

                if not hum.PlatformStand then hum.PlatformStand = true end

                local bg = hrp:FindFirstChild("UnifiedBodyGyro")
                if not bg then
                    bg = Instance.new("BodyGyro")
                    bg.Name = "UnifiedBodyGyro"
                    bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
                    bg.P = 50000
                    bg.D = 500
                    bg.Parent = hrp
                end

                local tAtt = Workspace.Terrain:FindFirstChild("UnifiedTargetAtt")
                if not tAtt then
                    tAtt = Instance.new("Attachment")
                    tAtt.Name = "UnifiedTargetAtt"
                    tAtt.Parent = Workspace.Terrain
                end

                local rAtt = hrp:FindFirstChild("UnifiedRootAtt")
                if not rAtt then
                    rAtt = Instance.new("Attachment")
                    rAtt.Name = "UnifiedRootAtt"
                    rAtt.Parent = hrp
                end

                local align = hrp:FindFirstChild("UnifiedAlign")
                if not align then
                    align = Instance.new("AlignPosition")
                    align.Name = "UnifiedAlign"
                    align.Mode = Enum.PositionAlignmentMode.TwoAttachment
                    align.MaxForce = 9e99
                    align.Responsiveness = 200
                    align.ApplyAtCenterOfMass = true
                    align.Parent = hrp
                end
                if align.Attachment0 ~= rAtt then align.Attachment0 = rAtt end
                if align.Attachment1 ~= tAtt then align.Attachment1 = tAtt end
                if align.MaxVelocity ~= State.TweenSpeed then align.MaxVelocity = State.TweenSpeed end
                if not align.Enabled then align.Enabled = true end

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
end

local function BootTrack()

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
end

local WIN_W, WIN_H = 508, 262
local UI = { Open = false }
local Caps = {}
local GameInfo = {}

local function OnSelectionChanged()
    if not State.AutoBounty then return end
    if #SelectedOrder == 0 then return end
    local cur = currentTarget
    local keep = cur and table.find(SelectedOrder, cur.UserId)
    if not keep then
        currentTarget = nil
        CleanAlignObjects()
    end
end

local function ShortNum(n)
    n = tonumber(n) or 0
    if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
    if n >= 1000 then return string.format("%.1fK", n / 1000) end
    return tostring(math.floor(n))
end

local function TargetStatus(p)
    if Blacklist[p.Name] then return "Bị bỏ qua", Theme.Gold end
    if not p.Character or not IsAlive(p.Character) then return "Chưa hồi sinh", Theme.Sub end
    if IsInSafeZone(p) then return "Khu an toàn", Theme.Gold end
    if p:GetAttribute("PvpDisabled") == true then return "PvP tắt", Theme.Gold end
    if LocalPlayer.Team and LocalPlayer.Team.Name == "Marines" and p.Team and p.Team.Name == "Marines" then
        return "Cùng phe", Theme.Gold
    end
    local myData = LocalPlayer:FindFirstChild("Data")
    local pData = p:FindFirstChild("Data")
    local myLv = myData and myData:FindFirstChild("Level") and myData.Level.Value or 0
    local pLv = pData and pData:FindFirstChild("Level") and pData.Level.Value or 0
    if math.abs(myLv - pLv) > 550 then return "Lệch level", Theme.Gold end
    if IsValidTarget(p) then return "Sẵn sàng", Theme.On end
    return "Không hợp lệ", Theme.Red
end

local function ClampVector(gui, target, v)
    local s = gui.AbsoluteSize
    if s.X < 50 then
        local cam = Workspace.CurrentCamera
        s = cam and cam.ViewportSize or Vector2.new(800, 450)
    end
    local half = target.AbsoluteSize / 2
    local x = math.clamp(v.X, half.X + 4, math.max(half.X + 4, s.X - half.X - 4))
    local y = math.clamp(v.Y, half.Y + 4, math.max(half.Y + 4, s.Y - half.Y - 4))
    return Vector2.new(x, y)
end

local function MakeSmoothDrag(gui, target, handle, onTap)
    local dragging = false
    local dragInput, startMouse, startPos
    local travelled = 0
    local goal = nil

    TrackConn(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragInput = input
            travelled = 0
            startMouse = input.Position
            startPos = Vector2.new(target.Position.X.Offset, target.Position.Y.Offset)
            goal = startPos
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if travelled < 6 and onTap then
                        onTap()
                    end
                end
            end)
        end
    end))

    TrackConn(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = input.Position - startMouse
            local delta = Vector2.new(d.X, d.Y)
            travelled = math.max(travelled, delta.Magnitude)
            goal = ClampVector(gui, target, startPos + delta)
        end
    end))

    TrackConn(RunService.RenderStepped:Connect(function(dt)
        if not goal then return end
        local cur = Vector2.new(target.Position.X.Offset, target.Position.Y.Offset)
        local alpha = 1 - math.exp(-dt * 24)
        local nxt = cur:Lerp(goal, alpha)
        if (nxt - goal).Magnitude < 0.3 then
            nxt = goal
            if not dragging then goal = nil end
        end
        target.Position = UDim2.fromOffset(nxt.X, nxt.Y)
    end))
end

local function CellBase(api)
    api.Order = api.Order + 1
    local cell = New("Frame", {
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.92,
        BorderSizePixel = 0,
        LayoutOrder = api.Order,
    }, api.Scroll)
    Corner(cell, 8)
    local cellStroke = Stroke(cell, WHITE, 0.9, 1)
    cell.MouseEnter:Connect(function()
        TweenService:Create(cell, TweenInfo.new(0.15), { BackgroundTransparency = 0.86 }):Play()
        TweenService:Create(cellStroke, TweenInfo.new(0.15), { Transparency = 0.78 }):Play()
    end)
    cell.MouseLeave:Connect(function()
        TweenService:Create(cell, TweenInfo.new(0.2), { BackgroundTransparency = 0.92 }):Play()
        TweenService:Create(cellStroke, TweenInfo.new(0.2), { Transparency = 0.9 }):Play()
    end)
    return cell
end

local function BuildToggleIn(cell, label, key, onChange, setters)
    New("TextLabel", {
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -54, 1, 0),
        BackgroundTransparency = 1,
        Font = FONTS,
        Text = label,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
    }, cell)
    local pill = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(36, 18),
        BackgroundColor3 = State[key] and Theme.On or Theme.Off,
        BorderSizePixel = 0,
    }, cell)
    Corner(pill, 9)
    local knob = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = State[key] and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
    }, pill)
    Corner(knob, 7)
    local hit = New("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 5,
    }, cell)

    local function set(val)
        State[key] = val
        TweenService:Create(pill, TweenInfo.new(0.16), {
            BackgroundColor3 = val and Theme.On or Theme.Off,
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = val and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        }):Play()
        if onChange then pcall(onChange, val) end
    end

    hit.MouseButton1Click:Connect(function()
        set(not State[key])
    end)
    if setters then table.insert(setters, set) end
    return set
end

local function AddToggle(api, label, key, onChange)
    return BuildToggleIn(CellBase(api), label, key, onChange, api.Setters)
end

local function AddCycle(api, label, key, options)
    local cell = CellBase(api)
    New("TextLabel", {
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -88, 1, 0),
        BackgroundTransparency = 1,
        Font = FONTS,
        Text = label,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
    }, cell)
    local valBtn = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(74, 22),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.65,
        Font = FONTB,
        Text = tostring(State[key]),
        TextSize = 12,
        TextColor3 = Theme.Text,
        AutoButtonColor = false,
    }, cell)
    Corner(valBtn, 8)
    valBtn.MouseButton1Click:Connect(function()
        local idx = table.find(options, State[key]) or 1
        idx = (idx % #options) + 1
        State[key] = options[idx]
        valBtn.Text = tostring(State[key])
    end)
end

local function AddInput(api, label, key, placeholder)
    local cell = CellBase(api)
    New("TextLabel", {
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(0.5, -10, 1, 0),
        BackgroundTransparency = 1,
        Font = FONTS,
        Text = label,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
    }, cell)
    local box = New("TextBox", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.new(0.5, -14, 0, 22),
        BackgroundColor3 = Color3.fromRGB(6, 10, 22),
        BackgroundTransparency = 0.35,
        Font = FONT,
        PlaceholderText = placeholder or "Nhập...",
        PlaceholderColor3 = Theme.Sub,
        Text = tostring(State[key] or ""),
        TextSize = 12,
        TextColor3 = WHITE,
        ClearTextOnFocus = false,
    }, cell)
    Corner(box, 7)
    box.FocusLost:Connect(function()
        local v = box.Text
        if type(State[key]) == "number" then
            State[key] = tonumber(v) or State[key]
            box.Text = tostring(State[key])
        else
            State[key] = v
        end
    end)
end

local function AddButton(api, label, callback)
    api.Order = api.Order + 1
    local btn = New("TextButton", {
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.6,
        BorderSizePixel = 0,
        Font = FONTB,
        Text = label,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextWrapped = true,
        AutoButtonColor = false,
        LayoutOrder = api.Order,
    }, api.Scroll)
    Corner(btn, 8)
    Stroke(btn, Theme.Accent, 0.55, 1)
    btn.MouseButton1Down:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.08), { BackgroundTransparency = 0.35 }):Play()
    end)
    btn.MouseButton1Up:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.6 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.6 }):Play()
    end)
    btn.MouseButton1Click:Connect(function()
        pcall(callback)
    end)
end

local function BuildUI()
    local MainGui = New("ScreenGui", {
        Name = "ShinRobloxHub_" .. math.random(1000, 9999),
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 9999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    ParentTop(MainGui)
    TrackObj(MainGui)
    getgenv().MainUI = MainGui
    UI.Gui = MainGui

    local function viewSize()
        local s = MainGui.AbsoluteSize
        if s.X < 50 then
            local cam = Workspace.CurrentCamera
            return cam and cam.ViewportSize or Vector2.new(800, 450)
        end
        return s
    end

    local vp = viewSize()

    local Window = New("CanvasGroup", {
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(vp.X / 2, vp.Y / 2),
        Size = UDim2.fromOffset(WIN_W, WIN_H),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        Visible = false,
    }, MainGui)
    Corner(Window, 14)
    local winScale = New("UIScale", { Scale = 1 }, Window)

    local Backdrop = New("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 0,
    }, Window)
    New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(46, 64, 108)),
            ColorSequenceKeypoint.new(0.55, Color3.fromRGB(18, 26, 52)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 12, 26)),
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.1),
            NumberSequenceKeypoint.new(1, 0.26),
        }),
        Rotation = 40,
    }, Backdrop)

    -- vệt phản chiếu chéo như mặt kính
    local Streak = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.72, 0.4),
        Size = UDim2.fromOffset(110, 460),
        Rotation = 24,
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, Window)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0.95),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, Streak)

    local Sheen = New("Frame", {
        Size = UDim2.new(1, 0, 0, 60),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, Window)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.9),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Rotation = 90,
    }, Sheen)

    local Border = New("Frame", {
        Position = UDim2.fromOffset(1, 1),
        Size = UDim2.new(1, -2, 1, -2),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 20,
    }, Window)
    Corner(Border, 13)
    GlassEdge(Border, 1.4, 0.3, 0.6)

    local Header = New("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        ZIndex = 3,
    }, Window)
    New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.88,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, Header)

    local headerLogo = New("ImageLabel", {
        Position = UDim2.fromOffset(10, 6),
        Size = UDim2.fromOffset(24, 24),
        BackgroundTransparency = 1,
        Image = LOGO_ID,
        ImageColor3 = WHITE,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 4,
    }, Header)
    New("UIAspectRatioConstraint", { AspectRatio = 1 }, headerLogo)

    local titleLbl = New("TextLabel", {
        Position = UDim2.fromOffset(42, 2),
        Size = UDim2.fromOffset(150, 18),
        BackgroundTransparency = 1,
        Font = FONTB,
        Text = "S H I N   R O B L O X",
        TextSize = 14,
        TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
    }, Header)
    local titleGrad = New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Theme.Text),
            ColorSequenceKeypoint.new(0.4, Theme.Cyan),
            ColorSequenceKeypoint.new(0.6, Theme.Violet),
            ColorSequenceKeypoint.new(1, Theme.Text),
        }),
        Offset = Vector2.new(-1, 0),
    }, titleLbl)
    local titleTween = TweenService:Create(titleGrad, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
        Offset = Vector2.new(1, 0),
    })
    New("TextLabel", {
        Position = UDim2.fromOffset(42, 18),
        Size = UDim2.fromOffset(150, 14),
        BackgroundTransparency = 1,
        Font = FONT,
        Text = "Auto Bounty Hub",
        TextSize = 11,
        TextColor3 = Theme.Gold,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
    }, Header)

    local StatusLbl = New("TextLabel", {
        Position = UDim2.fromOffset(196, 0),
        Size = UDim2.new(1, -236, 1, 0),
        BackgroundTransparency = 1,
        Font = FONTS,
        Text = "Mục tiêu: chưa có | +0$ | Hạ: 0",
        TextSize = 12,
        TextColor3 = Color3.fromRGB(150, 205, 255),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 4,
    }, Header)

    local CollapseBtn = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -9, 0.5, 0),
        Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.86,
        Font = FONTB,
        Text = "-",
        TextSize = 20,
        TextColor3 = Theme.Text,
        AutoButtonColor = false,
        ZIndex = 5,
    }, Header)
    Corner(CollapseBtn, 11)
    Stroke(CollapseBtn, WHITE, 0.78, 1)

    local Body = New("Frame", {
        Position = UDim2.fromOffset(0, 36),
        Size = UDim2.new(1, 0, 1, -36),
        BackgroundTransparency = 1,
        ZIndex = 2,
    }, Window)

    local Sidebar = New("Frame", {
        Position = UDim2.fromOffset(8, 6),
        Size = UDim2.new(0, 104, 1, -14),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.93,
        BorderSizePixel = 0,
    }, Body)
    Corner(Sidebar, 11)
    Stroke(Sidebar, WHITE, 0.9, 1)
    New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, Sidebar)
    New("UIPadding", {
        PaddingTop = UDim.new(0, 5),
        PaddingLeft = UDim.new(0, 5),
        PaddingRight = UDim.new(0, 5),
        PaddingBottom = UDim.new(0, 5),
    }, Sidebar)

    local Content = New("Frame", {
        Position = UDim2.fromOffset(120, 6),
        Size = UDim2.new(1, -128, 1, -14),
        BackgroundTransparency = 1,
    }, Body)

    local Tabs = {}
    local Pages = {}
    local activeKey = nil

    local function SelectTab(key)
        if activeKey == key then return end
        local oldKey = activeKey
        local old = oldKey and Pages[oldKey]
        activeKey = key
        for k, t in pairs(Tabs) do
            local on = (k == key)
            TweenService:Create(t.Bg, TweenInfo.new(0.18), { BackgroundTransparency = on and 0.68 or 1 }):Play()
            TweenService:Create(t.Bar, TweenInfo.new(0.18), { BackgroundTransparency = on and 0 or 1 }):Play()
            t.Label.TextColor3 = on and Theme.Text or Theme.Sub
        end
        for k, p in pairs(Pages) do
            if p ~= Pages[key] and p ~= old then p.Visible = false end
        end
        local newPage = Pages[key]
        newPage.Visible = true
        newPage.GroupTransparency = 1
        newPage.Position = UDim2.fromOffset(14, 0)
        TweenService:Create(newPage, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            GroupTransparency = 0,
            Position = UDim2.fromOffset(0, 0),
        }):Play()
        if old then
            TweenService:Create(old, TweenInfo.new(0.12), { GroupTransparency = 1 }):Play()
            task.delay(0.14, function()
                if activeKey ~= oldKey then old.Visible = false end
            end)
        end
    end

    local function CreatePage(def, order)
        local page = New("CanvasGroup", {
            Name = "Page_" .. def.id,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Visible = false,
            GroupTransparency = 1,
        }, Content)
        Pages[def.id] = page

        local api = { Frame = page, Order = 0, Setters = {} }

        New("TextLabel", {
            Position = UDim2.fromOffset(4, 0),
            Size = UDim2.new(1, -140, 0, 26),
            BackgroundTransparency = 1,
            Font = FONTB,
            Text = def.title,
            TextSize = 15,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, page)

        if not def.custom then
            local scroll = New("ScrollingFrame", {
                Position = UDim2.fromOffset(0, 30),
                Size = UDim2.new(1, 0, 1, -30),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                ScrollBarImageColor3 = Theme.Accent,
                CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y,
            }, page)
            New("UIGridLayout", {
                CellSize = UDim2.new(0.5, -4, 0, 33),
                CellPadding = UDim2.fromOffset(6, 5),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, scroll)
            New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, scroll)
            api.Scroll = scroll

            New("TextLabel", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -48, 0, 0),
                Size = UDim2.fromOffset(80, 26),
                BackgroundTransparency = 1,
                Font = FONTS,
                Text = "Bật tất cả",
                TextSize = 12,
                TextColor3 = Theme.Sub,
                TextXAlignment = Enum.TextXAlignment.Right,
            }, page)
            local mPill = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -6, 0, 4),
                Size = UDim2.fromOffset(36, 18),
                BackgroundColor3 = Theme.Off,
                Text = "",
                AutoButtonColor = false,
            }, page)
            Corner(mPill, 9)
            local mKnob = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = WHITE,
                BorderSizePixel = 0,
            }, mPill)
            Corner(mKnob, 7)
            mPill.MouseButton1Click:Connect(function()
                local v = not State[def.stateKey]
                State[def.stateKey] = v
                TweenService:Create(mPill, TweenInfo.new(0.16), {
                    BackgroundColor3 = v and Theme.On or Theme.Off,
                }):Play()
                TweenService:Create(mKnob, TweenInfo.new(0.16), {
                    Position = v and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
                }):Play()
                for _, setter in ipairs(api.Setters) do
                    setter(v)
                end
            end)
        end

        local btn = New("TextButton", {
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = order,
        }, Sidebar)
        local bg = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Theme.Accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, btn)
        Corner(bg, 8)
        local bar = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 3, 0.5, 0),
            Size = UDim2.fromOffset(3, 13),
            BackgroundColor3 = Theme.Accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, btn)
        Corner(bar, 2)
        local lbl = New("TextLabel", {
            Position = UDim2.fromOffset(13, 0),
            Size = UDim2.new(1, -14, 1, 0),
            BackgroundTransparency = 1,
            Font = FONTB,
            Text = def.name,
            TextSize = 13,
            TextColor3 = Theme.Sub,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, btn)
        Tabs[def.id] = { Bg = bg, Bar = bar, Label = lbl }
        btn.MouseButton1Click:Connect(function()
            SelectTab(def.id)
        end)

        return api
    end

    local TabDefs = {
        { id = "main", name = "Chính", title = "Auto Bounty và mục tiêu", stateKey = "MainSection" },
        { id = "combat", name = "Chiến đấu", title = "Chiến đấu và ngắm", stateKey = "CombatSection" },
        { id = "move", name = "Di chuyển", title = "Di chuyển và phòng thủ", stateKey = "MovementSection" },
        { id = "buff", name = "Tộc và Haki", title = "Tộc, Haki và buff", stateKey = "BuffSection" },
        { id = "visual", name = "Hiển thị", title = "Hiển thị và tối ưu FPS", stateKey = "VisualSection" },
        { id = "misc", name = "Server", title = "Server hop và khác", stateKey = "MiscSection" },
        { id = "players", name = "Người chơi", title = "Danh sách người chơi", custom = true },
    }

    local P = {}
    for i, def in ipairs(TabDefs) do
        P[def.id] = CreatePage(def, i)
    end
    UI.PlayersPage = P.players.Frame

    AddToggle(P.main, "Bật Auto Bounty Hunt", "AutoBounty", function(v)
        if not v then
            currentTarget = nil
            CleanAlignObjects()
        end
    end)
    AddCycle(P.main, "Team", "Team", { "Pirates", "Marines" })
    AddToggle(P.main, "Tự động bật PvP", "AutoEnablePvP")
    AddToggle(P.main, "Khoá 1 mục tiêu (theo tên)", "SingleTargetEnabled")
    AddInput(P.main, "Tên mục tiêu", "SingleTargetName", "Tên người chơi")
    AddButton(P.main, "Đổi / Bỏ qua mục tiêu hiện tại", function()
        if currentTarget then Blacklist[currentTarget.Name] = true end
        PickNewTarget("bỏ qua thủ công")
    end)

    AddToggle(P.combat, "Fast Attack (đánh nhanh)", "FastAttack")
    AddToggle(P.combat, "Auto Fruit M1", "FruitM1")
    AddToggle(P.combat, "Fruit Instant Kill (M1)", "FruitInstantKill")
    AddToggle(P.combat, "Auto Skill (Melee/Sword/Fruit)", "AutoSkill")
    AddToggle(P.combat, "Auto Shoot (súng)", "AutoShoot")
    AddToggle(P.combat, "Silent Aim (tự ngắm)", "SilentAim", function(v)
        if v then
            if Caps.SilentAim then
                BootAim()
            else
                Notify("Silent Aim", "Executor không hỗ trợ hook metatable nên không hoạt động", 4)
            end
        end
    end)
    AddToggle(P.combat, "Prediction Aim (đoán hướng)", "PredictionAim")
    AddToggle(P.combat, "Camera Lock (khoá góc nhìn)", "CameraLock")

    AddToggle(P.move, "Noclip (đi xuyên vật thể)", "Noclip")
    AddToggle(P.move, "Zero Gravity (chống rơi)", "ZeroGravity")
    AddToggle(P.move, "Sky Hop (bay lên khi máu dưới 40%)", "SkyHop")
    AddToggle(P.move, "Safe Cooldown (né khi hồi chiêu)", "SafeCoolDown")
    AddToggle(P.move, "Tự trang bị đồ tăng tốc", "AutoCape")
    AddToggle(P.move, "Water Walker (đi trên nước)", "WaterWalker")
    AddInput(P.move, "Tốc độ Tween", "TweenSpeed", "250")
    AddInput(P.move, "Khoảng cách xoay", "SpinDistance", "10")
    AddInput(P.move, "Độ cao Y", "YHeight", "5")

    AddToggle(P.buff, "Auto Buso Haki", "AutoBuso")
    AddToggle(P.buff, "Auto Observation (Ken)", "AutoKen")
    AddToggle(P.buff, "Auto Race V3", "AutoV3")
    AddToggle(P.buff, "Auto Race V4 (Awakening)", "AutoV4")
    AddToggle(P.buff, "Auto Draco Soru (phím R)", "AutoDracoSoru")
    AddToggle(P.buff, "Auto Transform (phím V)", "AutoTransform")

    AddToggle(P.visual, "ESP Highlight + Tracer", "HighlightESP")
    AddToggle(P.visual, "ESP bảng tên, máu, khoảng cách", "BillboardESP")
    AddToggle(P.visual, "Boost FPS (tắt hiệu ứng)", "BoostFPS", function(v)
        if v and ApplyBoostFPS then ApplyBoostFPS() end
    end)
    AddToggle(P.visual, "Màn hình đen (treo máy)", "BlackScreen")

    AddToggle(P.misc, "Hop khi hết mục tiêu", "AutoServerHop")
    AddToggle(P.misc, "Hop khi ping cao", "HopLowPing")
    AddInput(P.misc, "Giới hạn ping (ms)", "MaxPingMs", "350")
    AddToggle(P.misc, "Chat báo khi hạ mục tiêu", "KillChatMsg")
    AddToggle(P.misc, "Gửi Discord Webhook khi hạ", "WebhookEnabled", function(v)
        if v and not Caps.Request then
            Notify("Webhook", "Executor không có hàm request nên không gửi được", 4)
        end
    end)
    AddInput(P.misc, "Webhook URL", "WebhookUrl", "https://discord.com/api/webhooks/...")
    AddButton(P.misc, "Hop Server ngay", function()
        HopServer()
    end)

    local LogoRoot = New("Frame", {
        Name = "LogoRoot",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(38, math.floor(vp.Y * 0.42)),
        Size = UDim2.fromOffset(52, 52),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 30,
    }, MainGui)
    local logoScale = New("UIScale", { Scale = 1 }, LogoRoot)

    local Glow = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(52, 52),
        BackgroundColor3 = Color3.fromRGB(210, 228, 255),
        BackgroundTransparency = 0.8,
        BorderSizePixel = 0,
        ZIndex = 30,
    }, LogoRoot)
    Corner(Glow, 26)
    Stroke(Glow, Theme.Accent, 0.3, 1.6)

    local Logo = New("ImageButton", {
        Name = "Logo",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(40, 40),
        BackgroundTransparency = 1,
        Image = LOGO_ID,
        ImageColor3 = WHITE,
        ImageTransparency = 0,
        ScaleType = Enum.ScaleType.Fit,
        AutoButtonColor = false,
        ZIndex = 31,
    }, LogoRoot)
    New("UIAspectRatioConstraint", { AspectRatio = 1 }, Logo)

    local Dot = New("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -1, 1, -1),
        Size = UDim2.fromOffset(11, 11),
        BackgroundColor3 = Theme.On,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 32,
    }, LogoRoot)
    Corner(Dot, 6)
    Stroke(Dot, WHITE, 0.2, 1.2)

    TrackConn(Logo.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            TweenService:Create(logoScale, TweenInfo.new(0.1), { Scale = 0.92 }):Play()
        end
    end))
    TrackConn(Logo.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            TweenService:Create(logoScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        end
    end))

    local animVal = New("NumberValue", { Value = 0.9 })
    TrackObj(animVal)
    local fit = 1
    local function ApplyScale()
        winScale.Scale = fit * animVal.Value
    end
    TrackConn(animVal.Changed:Connect(ApplyScale))

    local function UpdateFit()
        local s = viewSize()
        fit = math.clamp(math.min((s.X - 16) / WIN_W, (s.Y - 16) / WIN_H), 0.5, 1)
        ApplyScale()
        local w = ClampVector(MainGui, Window, Vector2.new(Window.Position.X.Offset, Window.Position.Y.Offset))
        Window.Position = UDim2.fromOffset(w.X, w.Y)
        local l = ClampVector(MainGui, LogoRoot, Vector2.new(LogoRoot.Position.X.Offset, LogoRoot.Position.Y.Offset))
        LogoRoot.Position = UDim2.fromOffset(l.X, l.Y)
    end
    UpdateFit()
    TrackConn(MainGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateFit))

    local openToken = 0
    local function SetOpen(open)
        if UI.Open == open then return end
        UI.Open = open
        openToken = openToken + 1
        local token = openToken
        if open then
            Window.Visible = true
            pcall(function() titleTween:Play() end)
            TweenService:Create(Window, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                GroupTransparency = 0,
            }):Play()
            TweenService:Create(animVal, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Value = 1,
            }):Play()
        else
            TweenService:Create(Window, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                GroupTransparency = 1,
            }):Play()
            TweenService:Create(animVal, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                Value = 0.9,
            }):Play()
            task.delay(0.2, function()
                if openToken == token and not UI.Open then
                    Window.Visible = false
                    pcall(function() titleTween:Pause() end)
                end
            end)
        end
    end
    UI.SetOpen = SetOpen

    MakeSmoothDrag(MainGui, Window, Header, nil)
    MakeSmoothDrag(MainGui, LogoRoot, Logo, function()
        SetOpen(not UI.Open)
    end)

    CollapseBtn.MouseButton1Click:Connect(function()
        SetOpen(false)
    end)

    TrackConn(UserInputService.InputBegan:Connect(function(input, gp)
        if not gp and input.KeyCode == Enum.KeyCode.RightControl then
            SetOpen(not UI.Open)
        end
    end))

    TrackThread(task.spawn(function()
        while not Unloaded do
            task.wait(0.35)
            pcall(function()
                local tText = "chưa có"
                if currentTarget and currentTarget.Character then
                    local hum = currentTarget.Character:FindFirstChildOfClass("Humanoid")
                    local tHrp = currentTarget.Character:FindFirstChild("HumanoidRootPart")
                    local mHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    local hp = hum and math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100) or 0
                    local dist = (tHrp and mHrp) and math.floor((tHrp.Position - mHrp.Position).Magnitude) or 0
                    tText = string.format("%s (%d%% | %dm)", currentTarget.Name, hp, dist)
                end
                StatusLbl.Text = string.format("Mục tiêu: %s | +%s$ | Hạ: %d", tText, FormatNumber(sessionBountyEarned), totalKills)
                Dot.Visible = State.AutoBounty == true
            end)
        end
    end))

    UI.Reveal = function()
        SelectTab("main")
        LogoRoot.Visible = true
        SetOpen(true)
    end
end

local function BuildPlayers()
    local page = UI.PlayersPage
    if not page then return end

    local listScroll = New("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 30),
        Size = UDim2.new(0, 226, 1, -30),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.93,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, page)
    Corner(listScroll, 10)
    Stroke(listScroll, WHITE, 0.9, 1)
    New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, listScroll)
    New("UIPadding", {
        PaddingTop = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 4),
        PaddingLeft = UDim.new(0, 4),
        PaddingRight = UDim.new(0, 6),
    }, listScroll)

    local emptyLbl = New("TextLabel", {
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundTransparency = 1,
        Font = FONT,
        Text = "Chưa có người chơi nào khác trong server",
        TextSize = 12,
        TextColor3 = Theme.Sub,
        TextWrapped = true,
        Visible = false,
    }, listScroll)

    local side = New("Frame", {
        Position = UDim2.new(0, 234, 0, 30),
        Size = UDim2.new(1, -234, 1, -30),
        BackgroundTransparency = 1,
    }, page)

    local queueBox = New("Frame", {
        Size = UDim2.new(1, 0, 0, 64),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.93,
        BorderSizePixel = 0,
    }, side)
    Corner(queueBox, 9)
    Stroke(queueBox, WHITE, 0.88, 1)
    local queueLbl = New("TextLabel", {
        Position = UDim2.fromOffset(8, 4),
        Size = UDim2.new(1, -16, 1, -8),
        BackgroundTransparency = 1,
        Font = FONT,
        Text = "",
        TextSize = 11,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
    }, queueBox)

    local function sideButton(text, y)
        local b = New("TextButton", {
            Position = UDim2.fromOffset(0, y),
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundColor3 = Theme.Accent,
            BackgroundTransparency = 0.6,
            BorderSizePixel = 0,
            Font = FONTB,
            Text = text,
            TextSize = 12,
            TextColor3 = Theme.Text,
            AutoButtonColor = false,
        }, side)
        Corner(b, 8)
        Stroke(b, Theme.Accent, 0.55, 1)
        return b
    end

    local nextBtn = sideButton("Chọn tiếp  >", 68)
    local clearBtn = sideButton("Bỏ chọn tất cả", 96)

    local onlyCell = New("Frame", {
        Position = UDim2.fromOffset(0, 124),
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
    }, side)
    Corner(onlyCell, 9)
    Stroke(onlyCell, WHITE, 0.88, 1)
    BuildToggleIn(onlyCell, "Chỉ đánh người đã chọn", "OnlySelected", nil, nil)

    local blBtn = sideButton("Xoá danh sách bỏ qua", 158)
    blBtn.Size = UDim2.new(1, 0, 0, 22)
    blBtn.TextSize = 11

    local refreshBtn = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -4, 0, 2),
        Size = UDim2.fromOffset(72, 22),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        Font = FONTB,
        Text = "Làm mới",
        TextSize = 12,
        TextColor3 = Theme.Text,
        AutoButtonColor = false,
    }, page)
    Corner(refreshBtn, 8)
    Stroke(refreshBtn, WHITE, 0.78, 1)

    local countLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -80, 0, 2),
        Size = UDim2.fromOffset(58, 22),
        BackgroundTransparency = 1,
        Font = FONTS,
        Text = "0 người",
        TextSize = 12,
        TextColor3 = Theme.Sub,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, page)

    local rows = {}

    local function paintRow(entry)
        local idx = table.find(SelectedOrder, entry.Player.UserId)
        entry.Badge.Text = idx and tostring(idx) or "+"
        entry.Badge.BackgroundColor3 = idx and Theme.Accent or WHITE
        entry.Badge.BackgroundTransparency = idx and 0.15 or 0.88
        entry.Row.BackgroundColor3 = idx and Theme.Accent or WHITE
        entry.Row.BackgroundTransparency = idx and 0.72 or 0.92
        entry.Stroke.Color = idx and Theme.Accent or WHITE
        entry.Stroke.Transparency = idx and 0.35 or 0.88
    end

    local function refreshQueue()
        local lines = { "Thứ tự đánh (" .. #SelectedOrder .. "):" }
        if #SelectedOrder == 0 then
            lines[#lines + 1] = "Chưa chọn ai, tự đánh người gần nhất"
        else
            for i, uid in ipairs(SelectedOrder) do
                if i > 3 then
                    lines[#lines + 1] = "... +" .. (#SelectedOrder - 3)
                    break
                end
                local p = Players:GetPlayerByUserId(uid)
                lines[#lines + 1] = i .. ". " .. (p and p.DisplayName or "đã thoát")
            end
        end
        queueLbl.Text = table.concat(lines, "\n")
        for _, e in pairs(rows) do paintRow(e) end
    end

    local function selectionChanged()
        OnSelectionChanged()
        refreshQueue()
    end

    local function reorder()
        local list = {}
        for _, e in pairs(rows) do table.insert(list, e) end
        table.sort(list, function(a, b)
            return a.Player.DisplayName:lower() < b.Player.DisplayName:lower()
        end)
        for i, e in ipairs(list) do
            e.Row.LayoutOrder = i
        end
        emptyLbl.Visible = #list == 0
        countLbl.Text = #list .. " người"
    end

    local function updateRow(entry)
        local p = entry.Player
        local lv = "?"
        local data = p:FindFirstChild("Data")
        if data and data:FindFirstChild("Level") then lv = tostring(data.Level.Value) end
        local dist = "?"
        local mHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local tHrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if mHrp and tHrp then dist = tostring(math.floor((mHrp.Position - tHrp.Position).Magnitude)) end
        entry.Sub.Text = string.format("Lv %s | %s$ | %sm", lv, ShortNum(GetBounty(p)), dist)
        entry.Name.Text = p.DisplayName
        local text, color
        if currentTarget == p and State.AutoBounty then
            text, color = "Đang đánh", Theme.Gold
        else
            text, color = TargetStatus(p)
        end
        entry.Chip.Text = text
        entry.Chip.TextColor3 = color
    end

    local function makeRow(p)
        if rows[p] or p == LocalPlayer then return end
        local row = New("TextButton", {
            Size = UDim2.new(1, 0, 0, 40),
            BackgroundColor3 = WHITE,
            BackgroundTransparency = 0.92,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
        }, listScroll)
        Corner(row, 9)
        local rowStroke = Stroke(row, WHITE, 0.88, 1)

        local avatar = New("ImageLabel", {
            Position = UDim2.fromOffset(7, 7),
            Size = UDim2.fromOffset(26, 26),
            BackgroundColor3 = Theme.GlassLight,
            BackgroundTransparency = 0.3,
            Image = "",
            ScaleType = Enum.ScaleType.Fit,
        }, row)
        Corner(avatar, 13)

        local nameLbl = New("TextLabel", {
            Position = UDim2.fromOffset(40, 3),
            Size = UDim2.new(1, -128, 0, 16),
            BackgroundTransparency = 1,
            Font = FONTB,
            Text = p.DisplayName,
            TextSize = 13,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        local chip = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -36, 0, 3),
            Size = UDim2.fromOffset(76, 16),
            BackgroundTransparency = 1,
            Font = FONTB,
            Text = "",
            TextSize = 11,
            TextColor3 = Theme.Sub,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, row)

        local subLbl = New("TextLabel", {
            Position = UDim2.fromOffset(40, 20),
            Size = UDim2.new(1, -80, 0, 14),
            BackgroundTransparency = 1,
            Font = FONT,
            Text = "",
            TextSize = 11,
            TextColor3 = Theme.Sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        local badge = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -6, 0.5, 0),
            Size = UDim2.fromOffset(24, 24),
            BackgroundColor3 = WHITE,
            BackgroundTransparency = 0.88,
            BorderSizePixel = 0,
            Font = FONTB,
            Text = "+",
            TextSize = 13,
            TextColor3 = Theme.Text,
        }, row)
        Corner(badge, 12)

        local entry = {
            Player = p, Row = row, Stroke = rowStroke, Name = nameLbl,
            Sub = subLbl, Chip = chip, Badge = badge,
        }
        rows[p] = entry

        task.spawn(function()
            local ok, img = pcall(function()
                return Players:GetUserThumbnailAsync(p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
            end)
            if ok and img and avatar.Parent then avatar.Image = img end
        end)

        row.MouseButton1Click:Connect(function()
            local i = table.find(SelectedOrder, p.UserId)
            if i then
                table.remove(SelectedOrder, i)
            else
                table.insert(SelectedOrder, p.UserId)
            end
            selectionChanged()
        end)

        updateRow(entry)
        paintRow(entry)
        reorder()
    end

    local function removeRow(p)
        local entry = rows[p]
        if entry then
            rows[p] = nil
            pcall(function() entry.Row:Destroy() end)
        end
        local i = table.find(SelectedOrder, p.UserId)
        if i then
            table.remove(SelectedOrder, i)
            selectionChanged()
        end
        reorder()
    end

    local function rebuildAll()
        for p in pairs(rows) do removeRow(p) end
        for _, p in ipairs(Players:GetPlayers()) do makeRow(p) end
        refreshQueue()
    end

    nextBtn.MouseButton1Click:Connect(function()
        local list = {}
        for _, e in pairs(rows) do table.insert(list, e.Player) end
        table.sort(list, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
        if #list == 0 then return end
        local cur = SelectedOrder[1]
        local pos = 0
        for i, p in ipairs(list) do
            if p.UserId == cur then pos = i break end
        end
        local nxt = list[(pos % #list) + 1]
        SelectedOrder = {}
        table.insert(SelectedOrder, nxt.UserId)
        selectionChanged()
        Notify("Đã chọn", nxt.DisplayName, 2)
    end)

    clearBtn.MouseButton1Click:Connect(function()
        SelectedOrder = {}
        selectionChanged()
    end)

    blBtn.MouseButton1Click:Connect(function()
        Blacklist = {}
        Notify("Danh sách bỏ qua", "Đã xoá, có thể đánh lại mọi người", 2)
    end)

    refreshBtn.MouseButton1Click:Connect(rebuildAll)

    TrackConn(Players.PlayerAdded:Connect(function(p)
        task.wait(0.5)
        makeRow(p)
        refreshQueue()
    end))
    TrackConn(Players.PlayerRemoving:Connect(removeRow))

    TrackThread(task.spawn(function()
        while not Unloaded do
            task.wait(1)
            pcall(function()
                if not UI.Open then return end
                for _, e in pairs(rows) do updateRow(e) end
            end)
        end
    end))

    rebuildAll()
end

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
    getgenv().ShinBounty_Cleanup = nil
end

getgenv().ShinBounty_Cleanup = CleanupAll

local Stages = {
    {
        name = "Kiểm tra game và nhân vật",
        run = function()
            local t0 = os.clock()
            while not LocalPlayer.Character and os.clock() - t0 < 10 do
                task.wait(0.2)
            end
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            GameInfo.IsBlox = remotes ~= nil and remotes:FindFirstChild("CommF_") ~= nil
            if not GameInfo.IsBlox then
                Notify("Cảnh báo", "Không thấy Remotes của Blox Fruits, nhiều chức năng có thể không chạy", 6, "warn")
            end
        end,
    },
    {
        name = "Kiểm tra khả năng của executor",
        run = function()
            Caps.SilentAim = (getrawmetatable and setreadonly and newcclosure and checkcaller and getnamecallmethod) ~= nil
            Caps.Request = (request or http_request or (syn and syn.request)) ~= nil
        end,
    },
    { name = "Nạp ESP, dự đoán và màn hình đen", run = function() BootVisuals() end },
    {
        name = "Nạp Silent Aim",
        run = function()
            -- Hook metatable chỉ nạp khi bật Silent Aim, tránh chậm mọi truy cập Instance
            if Caps.SilentAim and State.SilentAim then
                BootAim()
            end
        end,
    },
    { name = "Nạp chiến đấu, kỹ năng và súng", run = function() BootCombat() end },
    { name = "Nạp di chuyển và phòng thủ", run = function() BootMove() end },
    { name = "Nạp Haki, tộc và buff", run = function() BootBuff() end },
    { name = "Nạp vòng lặp Auto Bounty", run = function() BootBounty() end },
    { name = "Nạp theo dõi bounty, webhook và ping", run = function() BootTrack() end },
    { name = "Dựng giao diện glass", run = function() BuildUI() end },
    { name = "Tải danh sách người chơi", run = function() BuildPlayers() end },
}

local function RunBoot()
    local total = #Stages
    local failed = {}
    for i, stage in ipairs(Stages) do
        if Unloaded then return end
        local upcoming = Stages[i + 1] and Stages[i + 1].name or nil
        Intro.Set(stage.name, upcoming, i, total)
        local t0 = os.clock()
        local ok, err = pcall(stage.run)
        if not ok then
            table.insert(failed, stage.name)
            warn("[SHIN ROBLOX] Lỗi ở bước '" .. stage.name .. "': " .. tostring(err))
            Intro.Warn("Bước này lỗi, bỏ qua: " .. stage.name)
            task.wait(0.6)
        end
        local elapsed = os.clock() - t0
        if elapsed < 0.32 then task.wait(0.32 - elapsed) end
    end
    if Unloaded then return end
    Intro.Finish()
    if UI.Reveal then UI.Reveal() end
    if #failed > 0 then
        Notify("Một số phần lỗi", table.concat(failed, ", "), 6, "err")
    else
        Notify("S H I N   R O B L O X", "Đã tải xong. Chạm logo hoặc RightControl để ẩn/hiện", 4, "ok")
    end
end

TrackThread(task.spawn(RunBoot))
