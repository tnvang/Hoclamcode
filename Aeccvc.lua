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
local HttpService = Services.HttpService
local SoundService = Services.SoundService
local Lighting = Services.Lighting
local Debris = Services.Debris
local CoreGui = Services.CoreGui
local Workspace = Services.Workspace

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

local IMAGE = "rbxassetid://115603165979013"

local VOICE = {
    { soundId = "", tts = "Shin Roblox" },
    { soundId = "", tts = "Tahk yah, Tun Vahng, dep chai" },
}

local SOUND_POOLS = {
    click = { "rbxasset://sounds/clickfast.wav", "rbxassetid://6895079853", "rbxassetid://4590662766", "rbxasset://sounds/button.wav", "rbxassetid://138081500" },
    ping  = { "rbxasset://sounds/electronicpingshort.wav", "rbxassetid://6895079853", "rbxasset://sounds/clickfast.wav" },
    press = { "rbxasset://sounds/button.wav", "rbxasset://sounds/clickfast.wav", "rbxassetid://6895079853" },
}

local SFX = {
    tick  = { pool = "click", speed = 1.4,  vol = 0.45 },
    tap   = { pool = "click", speed = 1.0,  vol = 1.0 },
    tab   = { pool = "click", speed = 1.25, vol = 0.8 },
    on    = { pool = "ping",  speed = 1.3,  vol = 0.6 },
    off   = { pool = "ping",  speed = 0.8,  vol = 0.5 },
    open  = { pool = "press", speed = 1.25, vol = 0.9 },
    close = { pool = "press", speed = 0.85, vol = 0.8 },
}

local Settings = { sound = true, volume = 1.0, loud = 3, musicVol = 4, blur = true, shine = true }

local C = {
    black  = Color3.fromRGB(0, 0, 0),
    bg     = Color3.fromRGB(9, 5, 18),
    mid    = Color3.fromRGB(28, 12, 52),
    bg2    = Color3.fromRGB(72, 32, 124),
    accent = Color3.fromRGB(160, 90, 255),
    pink   = Color3.fromRGB(224, 108, 255),
    light  = Color3.fromRGB(218, 188, 255),
    text   = Color3.fromRGB(246, 241, 255),
    sub    = Color3.fromRGB(176, 158, 208),
    off    = Color3.fromRGB(60, 46, 86),
    on     = Color3.fromRGB(70, 210, 150),
    gold   = Color3.fromRGB(255, 214, 110),
    red    = Color3.fromRGB(240, 96, 108),
    white  = Color3.new(1, 1, 1),
}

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
    OrbitDodge = true,
    OrbitSpeed = 4,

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

    ESPSection = false,
    ESPName = false,
    ESPHealth = false,
    ESPBounty = false,
    ESPLevel = false,
    ESPDistance = false,
    ESPMaxDist = 5000,

    MiscSection = false,
    AutoServerHop = false,
    HopLowPing = false,
    MaxPingMs = 350,
    KillChatMsg = false,
    WebhookEnabled = false,
    WebhookUrl = "",

    ShowHUD = true,
    ShowQuick = true,
    AutoExec = true,
    AutoExecURL = "",
    MusicSource = "",
    MusicLoop = true,
}

getgenv().Config = getgenv().Config or {}
getgenv().Config["Melee"] = getgenv().Config["Melee"] or { Enable = true, Z = { Enable = true, Priority = 1, HoldTime = 0.05 }, X = { Enable = true, Priority = 2, HoldTime = 0.05 }, C = { Enable = true, Priority = 3, HoldTime = 0.05 } }
getgenv().Config["Sword"] = getgenv().Config["Sword"] or { Enable = true, Z = { Enable = true, Priority = 4, HoldTime = 0.05 }, X = { Enable = true, Priority = 5, HoldTime = 0.05 } }
getgenv().Config["Fruit"] = getgenv().Config["Fruit"] or { Enable = true, Z = { Enable = true, Priority = 6, HoldTime = 0.1 }, X = { Enable = true, Priority = 7, HoldTime = 0.1 }, C = { Enable = true, Priority = 8, HoldTime = 0.1 }, V = { Enable = true, Priority = 9, HoldTime = 0.1 } }
getgenv().Config["Gun"] = getgenv().Config["Gun"] or { Enable = false, Z = { Enable = true, Priority = 10, HoldTime = 0.05 }, X = { Enable = true, Priority = 11, HoldTime = 0.05 } }

local currentTarget = nil
local Blacklist = {}
local Whitelist = {}
local SelectedOrder = {}
local isHopping = false
local lastTargetHealth = 0
local lastDamageTime = tick()
local sessionBountyEarned = 0
local totalKills = 0
local startTime = os.time()
local BoostFPSApplied = false
local Caps = {}
local GameInfo = {}
local UI = { Open = false, Hidden = false, Scale = 0.85, Device = "PC" }

local function New(class, props, parent)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    if o:IsA("GuiButton") then o.AutoButtonColor = false end
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function Corner(o, r)
    return New("UICorner", { CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0) }, o)
end

local function Stroke(o, color, transparency, thickness)
    return New("UIStroke", {
        Color = color,
        Transparency = transparency,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
end

local function Tween(o, time, props, style, direction, repeats, reverses)
    local t = TweenService:Create(o, TweenInfo.new(time,
        style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out,
        repeats or 0, reverses or false), props)
    t:Play()
    return t
end

local function Loop(o, time, props, style, reverses)
    return Tween(o, time, props, style or Enum.EasingStyle.Linear,
        Enum.EasingDirection.InOut, -1, reverses)
end

local function Label(parent, text, size, pos, dim, color, font)
    return New("TextLabel", {
        BackgroundTransparency = 1,
        Font = font or Enum.Font.GothamBold,
        Text = text,
        TextSize = size,
        TextColor3 = color or C.text,
        Position = pos,
        Size = dim,
    }, parent)
end

local function Clear(parent, zindex)
    return New("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = zindex or 1,
    }, parent)
end

local function Round(parent, size, pos, color, transparency)
    local f = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = pos,
        Size = size,
        BackgroundColor3 = color,
        BackgroundTransparency = transparency,
    }, parent)
    Corner(f)
    return f
end

local function IsPress(input)
    return input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function ParentTop(obj)
    pcall(function() obj.Parent = (gethui and gethui()) or CoreGui end)
    if not obj.Parent then obj.Parent = LocalPlayer:WaitForChild("PlayerGui") end
end

local function ParentCore(obj)
    pcall(function() obj.Parent = CoreGui end)
    if not obj.Parent then obj.Parent = LocalPlayer:WaitForChild("PlayerGui") end
end

local function Press(handle, onStart, onMove, onEnd)
    local active
    handle.InputBegan:Connect(function(input)
        if active or not IsPress(input) then return end
        active = input
        onStart(input)
    end)
    TrackConn(UserInputService.InputChanged:Connect(function(input)
        if not active then return end
        if input == active or (active.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement) then
            onMove(input)
        end
    end))
    TrackConn(UserInputService.InputEnded:Connect(function(input)
        if not active then return end
        if input == active or (active.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseButton1) then
            active = nil
            onEnd()
        end
    end))
end

local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("ShinGlassDemo")
if oldGui then oldGui:Destroy() end
local oldBlur = Lighting:FindFirstChild("ShinGlassBlur")
if oldBlur then oldBlur:Destroy() end

local gui = New("ScreenGui", {
    Name = "ShinGlassDemo",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
ParentTop(gui)
TrackObj(gui)
getgenv().MainUI = gui
UI.Gui = gui

local blur = New("BlurEffect", { Name = "ShinGlassBlur", Size = 0 }, Lighting)
TrackObj(blur)

local ContentProvider = Services.ContentProvider
local Resolved = {}

local function RestoreGameVolume()
    local fixed = false
    pcall(function()
        local gs = UserSettings():GetService("UserGameSettings")
        if gs.MasterVolume < 0.05 then
            gs.MasterVolume = 0.5
            fixed = true
        end
    end)
    return fixed
end

local function ProbeSound(id)
    local loaded = false
    pcall(function()
        local s = Instance.new("Sound")
        s.SoundId = id
        s.Volume = 0
        s.Parent = SoundService
        task.spawn(function()
            pcall(function() ContentProvider:PreloadAsync({ s }) end)
        end)
        local t0 = os.clock()
        while os.clock() - t0 < 2 do
            if s.IsLoaded or s.TimeLength > 0 then
                loaded = true
                break
            end
            task.wait(0.05)
        end
        s:Destroy()
    end)
    return loaded
end

local function ResolveSounds()
    local result, left = {}, 0
    for _, list in pairs(SOUND_POOLS) do
        for _, id in ipairs(list) do
            if result[id] == nil then
                result[id] = false
                left = left + 1
                task.spawn(function()
                    result[id] = ProbeSound(id)
                    left = left - 1
                end)
            end
        end
    end
    local t0 = os.clock()
    while left > 0 and os.clock() - t0 < 3 and not Unloaded do
        task.wait(0.05)
    end
    local any = false
    for name, list in pairs(SOUND_POOLS) do
        Resolved[name] = nil
        for _, id in ipairs(list) do
            if result[id] then
                Resolved[name] = id
                any = true
                break
            end
        end
    end
    if not any then
        warn("[SHIN] Không tải được âm thanh hiệu ứng nào, kiểm tra loa hoặc âm lượng game")
    end
    return any
end

local function PlaySfx(name, speed)
    if not Settings.sound or Unloaded or UI.Hidden then return end
    local def = SFX[name]
    if not def then return end
    local id = Resolved[def.pool] or SOUND_POOLS[def.pool][1]
    pcall(function()
        local s = New("Sound", {
            SoundId = id,
            PlaybackSpeed = speed or def.speed,
            Volume = math.min(10, def.vol * Settings.volume * Settings.loud),
        }, SoundService)
        s:Play()
        Debris:AddItem(s, 4)
    end)
end

local function Chime()
    task.spawn(function()
        for _, pitch in ipairs({ 1, 1.26, 1.5 }) do
            if Unloaded then break end
            PlaySfx("on", pitch)
            task.wait(0.09)
        end
    end)
end

local function PlayAndWait(item, shouldSkip)
    if not Settings.sound or UI.QuietIntro then task.wait(0.3) return end
    local made = {}
    local ok, err = pcall(function()
        local audio
        if item.soundId ~= "" then
            audio = New("Sound", { SoundId = item.soundId, Volume = math.min(10, Settings.volume * Settings.loud * 1.5) }, SoundService)
            made[#made + 1] = audio
        else
            audio = New("AudioTextToSpeech", {
                Text = item.tts, VoiceId = "1", Volume = math.min(3, Settings.volume * Settings.loud * 1.5),
            }, SoundService)
            made[#made + 1] = audio
            pcall(function() audio.AutoLocalize = false end)
            local out = New("AudioDeviceOutput", {}, SoundService)
            made[#made + 1] = out
            made[#made + 1] = New("Wire", { SourceInstance = audio, TargetInstance = out }, SoundService)
        end
        local done = false
        pcall(function()
            audio.Ended:Connect(function() done = true end)
        end)
        audio:Play()
        local start = os.clock()
        local sawPlaying = false
        while not done and os.clock() - start < 8 and not Unloaded and not (shouldSkip and shouldSkip()) do
            local playing = false
            pcall(function() playing = audio.IsPlaying end)
            if playing then
                sawPlaying = true
            elseif sawPlaying then
                done = true
            elseif os.clock() - start > 4 then
                done = true
            end
            task.wait(0.05)
        end
    end)
    if not ok then
        warn("[SHIN] Không phát được giọng đọc: " .. tostring(err))
        task.wait(0.8)
    end
    for _, o in pairs(made) do pcall(function() o:Destroy() end) end
end

local function Equalizer(parent, pos, anchor)
    local box = New("Frame", {
        AnchorPoint = anchor,
        Position = pos,
        Size = UDim2.fromOffset(68, 18),
        BackgroundTransparency = 1,
        Visible = false,
    }, parent)
    local bars = {}
    for i = 1, 9 do
        bars[i] = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, (i - 1) * 8, 1, 0),
            Size = UDim2.fromOffset(4, 4),
            BackgroundColor3 = i % 2 == 0 and C.pink or C.light,
        }, box)
        Corner(bars[i], 2)
    end
    local running = false
    return function(on)
        box.Visible = on
        if not on or running then return end
        running = true
        task.spawn(function()
            while box.Visible and gui.Parent and not Unloaded do
                for _, bar in ipairs(bars) do
                    Tween(bar, 0.12, { Size = UDim2.fromOffset(4, math.random(4, 18)) })
                end
                task.wait(0.12)
            end
            running = false
        end)
    end
end

local function GlassPanel(panel, radius)
    panel.BackgroundTransparency = 1

    for _, g in ipairs({ { 2, 0.7 }, { 5, 0.85 }, { 11, 0.94 } }) do
        local halo = Clear(panel, 0)
        Corner(halo, radius)
        Stroke(halo, C.accent, g[2], g[1])
    end

    local backdrop = New("CanvasGroup", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 1,
    }, panel)
    Corner(backdrop, radius)
    local base = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.white }, backdrop)
    local tint = New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C.bg2),
            ColorSequenceKeypoint.new(0.45, C.mid),
            ColorSequenceKeypoint.new(1, C.bg),
        }),
        Transparency = NumberSequence.new(0.18, 0.3),
        Rotation = 55,
    }, base)

    local sheen = New("Frame", {
        Size = UDim2.fromScale(1, 0.42),
        BackgroundColor3 = C.white,
        ZIndex = 4,
    }, backdrop)
    New("UIGradient", { Transparency = NumberSequence.new(0.9, 1), Rotation = 90 }, sheen)

    local inner = New("Frame", {
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.new(1, -4, 1, -4),
        BackgroundTransparency = 1,
        ZIndex = 9,
    }, panel)
    Corner(inner, radius - 2)
    Stroke(inner, C.white, 0.91)

    local edge = Clear(panel, 10)
    Corner(edge, radius)
    local edgeStroke = Stroke(edge, C.white, 0, 1.5)
    local edgeGradient = New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C.white),
            ColorSequenceKeypoint.new(0.5, C.accent),
            ColorSequenceKeypoint.new(1, C.pink),
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.05),
            NumberSequenceKeypoint.new(0.35, 0.75),
            NumberSequenceKeypoint.new(0.65, 0.8),
            NumberSequenceKeypoint.new(1, 0.1),
        }),
    }, edgeStroke)
    local spin = Loop(edgeGradient, 6, { Rotation = 360 })

    return backdrop, tint, spin
end

local function Orb(parent, color, size, from, to, time)
    local orb = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = from,
        Size = UDim2.fromOffset(size, size),
        BackgroundTransparency = 1,
    }, parent)
    for i = 1, 6 do
        Round(orb, UDim2.fromScale(i / 6, i / 6), UDim2.fromScale(0.5, 0.5), color, 0.945)
    end
    Loop(orb, time, { Position = to }, Enum.EasingStyle.Sine, true)
end

local toasts = New("Frame", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 0, 12),
    Size = UDim2.fromOffset(236, 300),
    BackgroundTransparency = 1,
    ZIndex = 50,
}, gui)
New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, toasts)
local toastCount = 0

local NotifColors = {
    info = C.pink,
    ok   = C.on,
    warn = C.gold,
    err  = C.red,
}

local function InferNotifKind(title, msg)
    local s = string.lower(tostring(title) .. " " .. tostring(msg))
    local function has(w) return string.find(s, w, 1, true) ~= nil end
    if has("lỗi") then return "err" end
    if has("cảnh báo") or has("không") or has("ping cao") or has("combat") then return "warn" end
    if has("đã ") or has("hoàn tất") or has("xong") then return "ok" end
    return "info"
end

local function Notify(heading, message, duration, kind)
    if Unloaded or UI.Hidden then return end
    duration = duration or 3
    kind = kind or InferNotifKind(heading, message)
    local barColor = NotifColors[kind] or C.pink
    toastCount = toastCount + 1
    pcall(function()
        local holder = New("Frame", {
            Size = UDim2.new(1, 0, 0, 50),
            BackgroundTransparency = 1,
            LayoutOrder = toastCount,
        }, toasts)
        local card = New("Frame", {
            Position = UDim2.fromScale(1.2, 0),
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = C.white,
        }, holder)
        Corner(card, 12)
        New("UIGradient", {
            Color = ColorSequence.new(C.bg2, C.bg),
            Transparency = NumberSequence.new(0.1, 0.22),
            Rotation = 35,
        }, card)
        Stroke(card, C.light, 0.55)
        local a = Label(card, tostring(heading), 13, UDim2.fromOffset(12, 6), UDim2.new(1, -20, 0, 18))
        local b = Label(card, tostring(message), 11, UDim2.fromOffset(12, 24), UDim2.new(1, -20, 0, 16),
            C.sub, Enum.Font.GothamMedium)
        a.TextXAlignment = Enum.TextXAlignment.Left
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.TextTruncate = Enum.TextTruncate.AtEnd
        local bar = New("Frame", {
            Position = UDim2.new(0, 12, 1, -4),
            Size = UDim2.new(1, -24, 0, 2),
            BackgroundColor3 = barColor,
        }, card)
        Tween(bar, duration, { Size = UDim2.fromOffset(0, 2) }, Enum.EasingStyle.Linear)
        Tween(card, 0.4, { Position = UDim2.new() }, Enum.EasingStyle.Back)
        Chime()
        task.delay(duration, function()
            if not card.Parent then return end
            Tween(card, 0.25, { Position = UDim2.fromScale(1.2, 0) },
                Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.26, function() pcall(function() holder:Destroy() end) end)
        end)
    end)
end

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

local function ShortNum(n)
    n = tonumber(n) or 0
    if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
    if n >= 1000 then return string.format("%.1fK", n / 1000) end
    return tostring(math.floor(n))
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

local function TargetStatus(p)
    if Blacklist[p.Name] then return "Bị bỏ qua", C.gold end
    if not p.Character or not IsAlive(p.Character) then return "Chưa hồi sinh", C.sub end
    if IsInSafeZone(p) then return "Khu an toàn", C.gold end
    if p:GetAttribute("PvpDisabled") == true then return "PvP tắt", C.gold end
    if LocalPlayer.Team and LocalPlayer.Team.Name == "Marines" and p.Team and p.Team.Name == "Marines" then
        return "Cùng phe", C.gold
    end
    local myData = LocalPlayer:FindFirstChild("Data")
    local pData = p:FindFirstChild("Data")
    local myLv = myData and myData:FindFirstChild("Level") and myData.Level.Value or 0
    local pLv = pData and pData:FindFirstChild("Level") and pData.Level.Value or 0
    if math.abs(myLv - pLv) > 550 then return "Lệch level", C.gold end
    if IsValidTarget(p) then return "Sẵn sàng", C.on end
    return "Không hợp lệ", C.red
end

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
    Notify("Server Hop", "Đang tìm server phù hợp...", 4, "info")

    task.spawn(function()
        if IsRisky() then
            Notify("Server Hop", "Đang trong combat, đợi hết combat...", 4, "warn")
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
            Notify("Server Hop", "Đang chuyển sang server mới...", 3, "ok")
            if sb then
                pcall(function() sb:InvokeServer("teleport", pick) end)
            else
                pcall(function() Services.TeleportService:TeleportToPlaceInstance(game.PlaceId, pick, LocalPlayer) end)
            end
        else
            Notify("Server Hop", "Không tìm thấy server khả dụng", 3, "warn")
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
        Notify("Mục tiêu mới", currentTarget.Name .. " (" .. tostring(reason or "auto") .. ")", 2, "info")
    else
        if State.AutoServerHop and State.AutoBounty and #SelectedOrder == 0 then
            HopServer()
        end
    end
end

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
    ParentCore(BlackScreenGui)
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
                if e ~= blur and (e:IsA("BlurEffect") or e:IsA("SunRaysEffect") or e:IsA("ColorCorrectionEffect") or e:IsA("BloomEffect") or e:IsA("DepthOfFieldEffect")) then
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
        Notify("Boost FPS", "Đã bật tối ưu FPS & tắt hiệu ứng!", 3, "ok")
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

local function BootESP()
    local folder = Instance.new("Folder")
    folder.Name = "ShinPlayerESP"
    ParentTop(folder)
    TrackObj(folder)

    local entries = {}

    local function Hex(c)
        return string.format("%02X%02X%02X",
            math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
    end

    local function EscapeRich(str)
        return (tostring(str):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&apos;"))
    end

    local HEX_NAME = "FFFFFF"
    local HEX_BOUNTY = Hex(C.gold)
    local HEX_LEVEL = Hex(C.light)
    local HEX_DIST = "78DCFF"
    local HP_LOW = Color3.fromRGB(240, 70, 70)
    local HP_HIGH = Color3.fromRGB(80, 235, 120)

    local function destroyEntry(p)
        local e = entries[p]
        if e then
            entries[p] = nil
            pcall(function() e.gui:Destroy() end)
        end
    end

    local function makeEntry(p)
        local g = Instance.new("BillboardGui")
        g.Name = "ESP_" .. tostring(p.UserId)
        g.AlwaysOnTop = true
        g.Size = UDim2.fromOffset(190, 76)
        g.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
        g.LightInfluence = 0
        g.ResetOnSpawn = false
        g.Enabled = false

        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, 0, 0, 66)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 12
        label.RichText = true
        label.Text = ""
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextStrokeTransparency = 0.3
        label.TextYAlignment = Enum.TextYAlignment.Bottom
        label.Parent = g

        local barBg = Instance.new("Frame")
        barBg.AnchorPoint = Vector2.new(0.5, 0)
        barBg.Position = UDim2.new(0.5, 0, 0, 69)
        barBg.Size = UDim2.fromOffset(96, 5)
        barBg.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
        barBg.BackgroundTransparency = 0.1
        barBg.BorderSizePixel = 0
        barBg.Visible = false
        barBg.Parent = g
        Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)
        local bgStroke = Instance.new("UIStroke", barBg)
        bgStroke.Color = Color3.new(0, 0, 0)
        bgStroke.Thickness = 1
        bgStroke.Transparency = 0.2

        local fill = Instance.new("Frame")
        fill.Size = UDim2.fromScale(1, 1)
        fill.BackgroundColor3 = HP_HIGH
        fill.BorderSizePixel = 0
        fill.Parent = barBg
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

        g.Parent = folder
        local e = { gui = g, label = label, barBg = barBg, fill = fill, text = "" }
        entries[p] = e
        return e
    end

    local function updatePlayer(p, origin, maxDist)
        local char = p.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and (char:FindFirstChild("Head") or root)
        local e = entries[p]

        if not (hum and root and head and hum.Health > 0) then
            if e and e.gui.Enabled then e.gui.Enabled = false end
            return
        end

        local dist = origin and (origin - root.Position).Magnitude or 0
        if dist > maxDist then
            if e and e.gui.Enabled then e.gui.Enabled = false end
            return
        end

        if not e then e = makeEntry(p) end
        if e.gui.Adornee ~= head then e.gui.Adornee = head end

        local maxHp = math.max(1, hum.MaxHealth)
        local hp = math.max(0, hum.Health)
        local ratio = math.clamp(hp / maxHp, 0, 1)
        local hpColor = HP_LOW:Lerp(HP_HIGH, ratio)

        local parts = {}
        if State.ESPName then
            parts[#parts + 1] = '<font color="#' .. HEX_NAME .. '">' .. EscapeRich(p.DisplayName) .. "</font>"
        end
        if State.ESPHealth then
            parts[#parts + 1] = string.format('<font color="#%s">HP %s/%s (%d%%)</font>',
                Hex(hpColor), FormatNumber(hp), FormatNumber(maxHp), math.floor(ratio * 100 + 0.5))
        end
        if State.ESPBounty then
            parts[#parts + 1] = string.format('<font color="#%s">Bounty %s</font>', HEX_BOUNTY, ShortNum(GetBounty(p)))
        end
        if State.ESPLevel then
            local data = p:FindFirstChild("Data")
            local lvObj = data and data:FindFirstChild("Level")
            local lv = lvObj and tonumber(lvObj.Value) or nil
            parts[#parts + 1] = string.format('<font color="#%s">Lv %s</font>', HEX_LEVEL, lv and tostring(math.floor(lv)) or "?")
        end
        if State.ESPDistance then
            parts[#parts + 1] = string.format('<font color="#%s">%d m</font>', HEX_DIST, math.floor(dist + 0.5))
        end

        local txt = table.concat(parts, "\n")
        if e.text ~= txt then
            e.text = txt
            e.label.Text = txt
        end

        local showBar = State.ESPHealth == true
        if e.barBg.Visible ~= showBar then e.barBg.Visible = showBar end
        if showBar then
            e.fill.Size = UDim2.fromScale(ratio, 1)
            e.fill.BackgroundColor3 = hpColor
        end

        if not e.gui.Enabled then e.gui.Enabled = true end
    end

    TrackConn(Players.PlayerRemoving:Connect(destroyEntry))

    TrackThread(task.spawn(function()
        while not Unloaded do
            task.wait(0.1)
            pcall(function()
                local any = State.ESPName or State.ESPHealth or State.ESPBounty or State.ESPLevel or State.ESPDistance
                if not any then
                    for p in pairs(entries) do destroyEntry(p) end
                    return
                end
                local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                local cam = Workspace.CurrentCamera
                local origin = myRoot and myRoot.Position or (cam and cam.CFrame.Position) or nil
                local maxDist = math.max(tonumber(State.ESPMaxDist) or 5000, 50)
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer then
                        pcall(updatePlayer, p, origin, maxDist)
                    end
                end
            end)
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
                            Notify("Sky Hop", "Máu thấp (<40%), bay lên trời hồi máu!", 3, "warn")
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

local function BootBounty()
    local orbitOffsets = {
        Vector3.new(0.707, 0, 0.707), Vector3.new(-0.707, 0, 0.707),
        Vector3.new(0.707, 0, -0.707), Vector3.new(-0.707, 0, -0.707),
        Vector3.new(0, 0, 1), Vector3.new(0, 0, -1),
        Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0),
    }
    local offsetIdx = 1
    local lastOffsetTick = tick()
    local orbit = {
        angle = 0, dir = 1,
        radiusMul = 1, radiusGoal = 1,
        speedMul = 1, speedGoal = 1,
        nextChange = 0, last = os.clock(), target = nil,
    }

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

                    if State.OrbitDodge then
                        local now = os.clock()
                        local rawDt = now - orbit.last
                        orbit.last = now
                        local dt = math.clamp(rawDt, 0, 0.1)

                        local yOffset = State.YHeight
                        if State.SafeCoolDown and getgenv().SkillsOnCooldown then
                            yOffset = yOffset + 120
                        end

                        local center = tHrp.Position
                        local vel = tHrp.AssemblyLinearVelocity
                        local lead = Vector3.new(vel.X, 0, vel.Z) * 0.1
                        if lead.X ~= lead.X or lead.Z ~= lead.Z then
                            lead = Vector3.zero
                        elseif lead.Magnitude > 12 then
                            lead = lead.Unit * 12
                        end
                        center = center + lead

                        local baseRadius = math.clamp(tonumber(State.SpinDistance) or 10, 3, 80)
                        local omega = math.clamp(tonumber(State.OrbitSpeed) or 4, 0.5, 20)

                        if now >= orbit.nextChange then
                            orbit.nextChange = now + 0.7 + math.random() * 1.1
                            orbit.radiusGoal = 0.75 + math.random() * 0.6
                            orbit.speedGoal = 0.8 + math.random() * 0.7
                            if math.random() < 0.35 then orbit.dir = -orbit.dir end
                        end
                        local k = math.min(1, dt * 4)
                        orbit.radiusMul = orbit.radiusMul + (orbit.radiusGoal - orbit.radiusMul) * k
                        orbit.speedMul = orbit.speedMul + (orbit.speedGoal - orbit.speedMul) * k
                        local radius = baseRadius * orbit.radiusMul

                        local flat = Vector3.new(hrp.Position.X - center.X, 0, hrp.Position.Z - center.Z)
                        local hDist = flat.Magnitude
                        local angleToMe = hDist > 0.5 and math.atan2(flat.Z, flat.X) or orbit.angle
                        if orbit.target ~= currentTarget or rawDt > 0.3 then
                            orbit.target = currentTarget
                            orbit.angle = angleToMe
                        end
                        if hDist > radius + 35 then
                            orbit.angle = angleToMe
                        else
                            orbit.angle = (orbit.angle + orbit.dir * omega * orbit.speedMul * dt) % (math.pi * 2)
                        end

                        local wobble = math.sin(now * 2.3) * 3 + math.sin(now * 5.1) * 1.5
                        tAtt.WorldPosition = Vector3.new(
                            center.X + math.cos(orbit.angle) * radius,
                            math.max(center.Y + yOffset + wobble, GetWaterSafeY()),
                            center.Z + math.sin(orbit.angle) * radius
                        )

                        local aim = Vector3.new(center.X, hrp.Position.Y, center.Z)
                        if (aim - hrp.Position).Magnitude > 0.5 then
                            bg.CFrame = CFrame.lookAt(hrp.Position, aim)
                        end

                        hrp.AssemblyLinearVelocity = Vector3.new(0, 0.01, 0)
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        return
                    end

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
                                            color = 10509055,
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
                        Notify("Ping Monitor", "Ping cao (" .. pingMs .. "ms), chuyển server!", 3, "warn")
                        HopServer()
                    end
                end)
            end
        end
    end))
end

-- ============================================================
-- SHIN EXTRAS v5: tu chay lai khi vao server, phat nhac, HUD cau vong
-- ============================================================
local Extra = {
    SettingsFile = "ShinBounty_Settings.json",
    ScriptFile = "Aeccvc.lua", -- ten file script trong thu muc workspace cua executor
    MusicFolder = "ShinMusic",
    HudName = "Tấn Vàng",
    autoRun = getgenv().ShinAutoExecuted == true,
    Music = { sound = nil, index = 1, srcSig = nil },
    -- Danh sach nhac co san (tu dien). Moi bai: { name = "Ten", src = "..." }
    -- src co the la: ID audio Roblox (chi so), link .mp3 truc tiep, hoac ten file mp3 trong workspace/ShinMusic/
    Playlist = {
        -- { name = "Bai 1", src = "123456789" },
        -- { name = "Bai 2", src = "nhac1.mp3" },
        -- { name = "Bai 3", src = "https://example.com/bai.mp3" },
    },
}
getgenv().ShinAutoExecuted = nil

Extra.fs = {
    write = writefile,
    read = readfile,
    isfile = isfile,
    isfolder = isfolder,
    makefolder = makefolder,
    asset = getcustomasset or getsynasset,
    queue = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport),
}

-- ---------- Luu / khoi phuc cai dat ----------
function Extra.Snapshot()
    local data = { _device = UI.Device }
    for k, v in pairs(State) do
        local t = type(v)
        if (t == "boolean" or t == "number" or t == "string") and k:sub(-7) ~= "Section" then
            data[k] = v
        end
    end
    return data
end

function Extra.LoadSettings()
    if not (Extra.fs.read and Extra.fs.isfile) then return nil end
    local ok, data = pcall(function()
        if not Extra.fs.isfile(Extra.SettingsFile) then return nil end
        return HttpService:JSONDecode(Extra.fs.read(Extra.SettingsFile))
    end)
    if ok and type(data) == "table" then return data end
    return nil
end

function Extra.ApplySettings(data)
    for k, v in pairs(data) do
        if type(k) == "string" and k:sub(1, 1) ~= "_" and State[k] ~= nil and type(State[k]) == type(v) then
            State[k] = v
        end
    end
end

function Extra.SaveSettings()
    if Unloaded or not Extra.fs.write then return end
    local ok, json = pcall(function() return HttpService:JSONEncode(Extra.Snapshot()) end)
    if ok and json ~= Extra.lastJson then
        Extra.lastJson = json
        pcall(Extra.fs.write, Extra.SettingsFile, json)
    end
end

Extra.savedData = Extra.LoadSettings()
if Extra.autoRun and Extra.savedData then
    Extra.ApplySettings(Extra.savedData)
    Extra.restored = true
end

-- ---------- Tu chay lai khi vao server moi ----------
function Extra.BuildQueueCode()
    local url = tostring(State.AutoExecURL or "")
    local src
    if url:match("^https?://") then
        src = ("game:HttpGet(%q)"):format(url)
    else
        src = ("readfile(%q)"):format(Extra.ScriptFile)
    end
    return table.concat({
        "repeat task.wait() until game:IsLoaded()",
        "local HS = game:GetService('HttpService')",
        "local okc, cfg = pcall(function() return HS:JSONDecode(readfile(" .. ("%q"):format(Extra.SettingsFile) .. ")) end)",
        "if okc and type(cfg) == 'table' and cfg.AutoExec == false then return end",
        "getgenv().ShinAutoExecuted = true",
        "getgenv().Team = " .. ("%q"):format(tostring(State.Team)),
        "local okl, err = pcall(function() loadstring(" .. src .. ")() end)",
        "if not okl then warn('[SHIN] Auto-exec loi: ' .. tostring(err)) end",
    }, "\n")
end

function Extra.SourceInfo()
    local url = tostring(State.AutoExecURL or "")
    if url:match("^https?://") then return true, "link" end
    if Extra.fs.isfile then
        local ok, res = pcall(Extra.fs.isfile, Extra.ScriptFile)
        if ok and res == true then return true, "file " .. Extra.ScriptFile end
    end
    return false, "chưa có"
end

function Extra.QueueAutoExec(silent)
    if Extra.queued or not State.AutoExec then return end
    if not Extra.fs.queue then
        if not silent then Notify("Tự chạy lại", "Executor không hỗ trợ queue_on_teleport", 5, "warn") end
        return
    end
    local okSrc = Extra.SourceInfo()
    if not okSrc then
        if not silent then
            Notify("Tự chạy lại", "Cần dán link script (tab Server) hoặc lưu file " .. Extra.ScriptFile .. " vào workspace", 7, "warn")
        end
        return
    end
    local ok, err = pcall(Extra.fs.queue, Extra.BuildQueueCode())
    if ok then
        Extra.queued = true
        if not silent then Notify("Tự chạy lại", "Đã bật: script sẽ tự chạy ở server mới", 4, "ok") end
    else
        warn("[SHIN] queue_on_teleport loi: " .. tostring(err))
    end
end

function Extra.CheckAutoExec()
    local okSrc, srcName = Extra.SourceInfo()
    local msg = string.format("queue_on_teleport: %s | nguồn: %s | đã xếp hàng: %s",
        Extra.fs.queue and "có" or "KHÔNG", srcName, Extra.queued and "rồi" or "chưa")
    Notify("Kiểm tra tự chạy lại", msg, 7, (Extra.fs.queue and okSrc) and "ok" or "warn")
end

function Extra.Boot()
    if Extra.booted then return end
    Extra.booted = true
    if Extra.restored then
        Notify("Tự chạy lại", "Đã khôi phục cài đặt trước khi chuyển server", 4, "ok")
    end
    Extra.QueueAutoExec(false)
    pcall(Extra.SaveSettings)
    TrackConn(LocalPlayer.OnTeleport:Connect(function()
        pcall(Extra.SaveSettings)
    end))
    TrackThread(task.spawn(function()
        while not Unloaded do
            task.wait(5)
            pcall(Extra.SaveSettings)
        end
    end))
end

-- ---------- Phat nhac ----------
function Extra.Hash(s)
    local h = 5381
    for i = 1, #s do
        h = (h * 33 + s:byte(i)) % 4294967296
    end
    return string.format("%08x", h)
end

function Extra.EnsureFolder()
    pcall(function()
        if Extra.fs.makefolder and Extra.fs.isfolder and not Extra.fs.isfolder(Extra.MusicFolder) then
            Extra.fs.makefolder(Extra.MusicFolder)
        end
    end)
end

function Extra.ResolveSource(src)
    src = tostring(src or ""):match("^%s*(.-)%s*$")
    if src == "" then return nil, "Chưa nhập nguồn nhạc" end
    if src:match("^%d+$") then return "rbxassetid://" .. src end
    if src:match("^rbxassetid://") or src:match("^rbxasset://") then return src end

    if src:match("^https?://") then
        if not (Extra.fs.write and Extra.fs.asset and Extra.fs.isfile) then
            return nil, "Executor không hỗ trợ tải file nhạc"
        end
        Extra.EnsureFolder()
        local path = Extra.MusicFolder .. "/url_" .. Extra.Hash(src) .. ".mp3"
        local okf, exists = pcall(Extra.fs.isfile, path)
        if not (okf and exists) then
            local okg, data = pcall(function() return game:HttpGet(src) end)
            if not okg or type(data) ~= "string" or #data < 1024 then
                return nil, "Không tải được link nhạc"
            end
            local okw = pcall(Extra.fs.write, path, data)
            if not okw then return nil, "Không ghi được file nhạc" end
        end
        local oka, asset = pcall(Extra.fs.asset, path)
        if oka and asset then return asset end
        return nil, "Executor không đọc được file nhạc"
    end

    if Extra.fs.asset and Extra.fs.isfile then
        for _, p in ipairs({ Extra.MusicFolder .. "/" .. src, src }) do
            local okf, exists = pcall(Extra.fs.isfile, p)
            if okf and exists then
                local oka, asset = pcall(Extra.fs.asset, p)
                if oka and asset then return asset end
            end
        end
    end
    return nil, "Không thấy file " .. src .. " trong workspace/" .. Extra.MusicFolder
end

function Extra.MusicQueue()
    local src = tostring(State.MusicSource or "")
    if src:match("%S") then
        return { { name = "Nhạc tùy chọn", src = src } }
    end
    return Extra.Playlist
end

function Extra.SetNow(text)
    local lbl = Extra.NowLabel
    if lbl and lbl.Parent then lbl.Text = text end
end

function Extra.MusicStop()
    local m = Extra.Music
    if m.sound then
        local s = m.sound
        m.sound = nil
        pcall(function() s:Stop() end)
        pcall(function() s:Destroy() end)
    end
    Extra.SetNow("Chưa phát nhạc")
end

function Extra.MusicPlay(startIdx)
    local m = Extra.Music
    local q = Extra.MusicQueue()
    if #q == 0 then
        Notify("Nhạc", "Chưa có bài nào: dán ID/link/tên file vào ô Nguồn nhạc", 5, "warn")
        return
    end
    local idx = startIdx or m.index or 1
    if idx > #q then idx = 1 end
    if idx < 1 then idx = #q end
    m.index = idx
    local item = q[idx]
    local sig = tostring(State.MusicSource or "")
    task.spawn(function()
        Extra.SetNow("Đang tải: " .. item.name)
        local id, err = Extra.ResolveSource(item.src)
        if not id then
            Extra.SetNow("Chưa phát nhạc")
            Notify("Nhạc", err or "Không phát được", 5, "warn")
            return
        end
        Extra.MusicStop()
        local s = New("Sound", {
            Name = "ShinMusic",
            SoundId = id,
            Volume = math.clamp(Settings.musicVol, 0, 10),
            Looped = (#q == 1) and State.MusicLoop or false,
        }, SoundService)
        TrackObj(s)
        m.sound = s
        m.srcSig = sig
        local t0 = os.clock()
        while not s.IsLoaded and os.clock() - t0 < 8 and not Unloaded and m.sound == s do
            task.wait(0.1)
        end
        if Unloaded or m.sound ~= s then return end
        if not s.IsLoaded then
            Extra.MusicStop()
            Notify("Nhạc", "Không tải được (ID sai hoặc bị Roblox chặn). Thử link .mp3 hoặc file", 6, "warn")
            return
        end
        s:Play()
        Extra.SetNow("♪ " .. item.name)
        TrackConn(s.Ended:Connect(function()
            if Unloaded or m.sound ~= s then return end
            local queue = Extra.MusicQueue()
            if #queue <= 1 then
                if State.MusicLoop then Extra.MusicPlay(1) else Extra.MusicStop() end
            elseif m.index >= #queue and not State.MusicLoop then
                Extra.MusicStop()
            else
                Extra.MusicPlay(m.index + 1)
            end
        end))
    end)
end

function Extra.MusicToggle()
    local m = Extra.Music
    local s = m.sound
    if s and m.srcSig == tostring(State.MusicSource or "") then
        if s.IsPlaying then
            s:Pause()
            Extra.SetNow("⏸ Tạm dừng")
        else
            s:Resume()
            Extra.SetNow("♪ Đang phát")
        end
    else
        Extra.MusicPlay(1)
    end
end

function Extra.MusicStep(delta)
    local m = Extra.Music
    Extra.MusicPlay((m.index or 1) + delta)
end

function Extra.SetMusicVolume(vol)
    Settings.musicVol = vol
    local s = Extra.Music.sound
    if s then pcall(function() s.Volume = math.clamp(vol, 0, 10) end) end
end

-- ---------- HUD chu cau vong goc tren trai ----------
function Extra.Rainbow(shift)
    local kps = {}
    local n = 8
    for i = 0, n do
        kps[#kps + 1] = ColorSequenceKeypoint.new(i / n, Color3.fromHSV((shift + i / n * 0.8) % 1, 0.85, 1))
    end
    return ColorSequence.new(kps)
end

function Extra.BuildHUD()
    if Extra.HUD then return end
    local hud = New("ScreenGui", {
        Name = "ShinHUD",
        ResetOnSpawn = false,
        IgnoreGuiInset = false,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Enabled = State.ShowHUD,
    })
    ParentTop(hud)
    TrackObj(hud)
    Extra.HUD = hud

    local mobile = UI.Device == "Mobile"
    local lbl = New("TextLabel", {
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, mobile and 14 or 16),
        Position = UDim2.fromOffset(8, 2),
        Font = Enum.Font.GothamBold,
        TextSize = mobile and 11 or 12,
        TextColor3 = C.white,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextStrokeColor3 = C.black,
        TextStrokeTransparency = 0.55,
        Text = "",
    }, hud)
    local grad = New("UIGradient", { Color = Extra.Rainbow(0) }, lbl)

    local function clock()
        local ok, s = pcall(function()
            return DateTime.now():FormatLocalTime("HH:mm:ss", "vi-vn")
        end)
        if ok and s then return s end
        return os.date("%H:%M:%S")
    end

    local frames, acc, hueAcc, fps = 0, 0, 0, 60
    local function refresh()
        lbl.Text = string.format("%s • %s • %s • %d FPS", Extra.HudName, UI.Device, clock(), fps)
    end
    refresh()

    TrackConn(RunService.RenderStepped:Connect(function(dt)
        if not hud.Enabled then return end
        frames = frames + 1
        acc = acc + dt
        hueAcc = hueAcc + dt
        if hueAcc >= 0.04 then
            hueAcc = 0
            grad.Color = Extra.Rainbow((os.clock() * 0.25) % 1)
        end
        if acc >= 0.5 then
            fps = math.floor(frames / acc + 0.5)
            frames, acc = 0, 0
            refresh()
        end
    end))
end

-- ---------- Nut bat/tat nhanh Auto Bounty (ngoai menu) ----------
function Extra.SetAutoBounty(v)
    local setter = Extra.AutoBountySet
    if setter then
        setter(v, false)
    else
        State.AutoBounty = v
        if not v then
            currentTarget = nil
            pcall(CleanAlignObjects)
        end
    end
    Extra.RefreshQuick()
end

function Extra.RefreshQuick()
    local q = Extra.Quick
    if not (q and q.btn and q.btn.Parent) then return end
    local on = State.AutoBounty == true
    if q.last == on then return end
    q.last = on
    q.btn.Text = on and "AUTO • ON" or "AUTO • OFF"
    Tween(q.btn, 0.2, { BackgroundColor3 = on and C.on or C.off })
    Tween(q.stroke, 0.2, { Color = on and C.white or C.light, Transparency = on and 0.35 or 0.6 })
end

function Extra.BuildQuick()
    if Extra.Quick then return end
    local sg = New("ScreenGui", {
        Name = "ShinQuick",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 101,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    ParentTop(sg)
    TrackObj(sg)

    local btn = New("TextButton", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 44, 0.4, 58),
        Size = UDim2.fromOffset(74, 24),
        BackgroundColor3 = C.off,
        Font = Enum.Font.GothamBold,
        Text = "AUTO • OFF",
        TextSize = 11,
        TextColor3 = C.white,
        TextStrokeColor3 = C.black,
        TextStrokeTransparency = 0.7,
        AutoButtonColor = false,
        Visible = State.ShowQuick,
    }, sg)
    Corner(btn)
    local stroke = Stroke(btn, C.light, 0.6, 1.5)
    Extra.Quick = { gui = sg, btn = btn, stroke = stroke, last = nil }

    -- keo tha de doi cho, cham de bat/tat
    local startInput, startCenter, moved
    Press(btn, function(input)
        local screen, p = sg.AbsoluteSize, btn.Position
        startInput, moved = input.Position, 0
        startCenter = Vector2.new(p.X.Scale * screen.X + p.X.Offset, p.Y.Scale * screen.Y + p.Y.Offset)
    end, function(input)
        if not startInput then return end
        local d = input.Position - startInput
        moved = math.max(moved, math.abs(d.X) + math.abs(d.Y))
        if moved < 8 then return end
        local screen, half = sg.AbsoluteSize, btn.AbsoluteSize / 2
        btn.Position = UDim2.fromOffset(
            math.clamp(startCenter.X + d.X, half.X, math.max(half.X, screen.X - half.X)),
            math.clamp(startCenter.Y + d.Y, half.Y, math.max(half.Y, screen.Y - half.Y)))
    end, function()
        if startInput and moved < 8 then
            Extra.SetAutoBounty(not State.AutoBounty)
        end
        startInput = nil
    end)

    Extra.RefreshQuick()

    -- dong bo trang thai + an khi giao dien dang bi an
    TrackThread(task.spawn(function()
        while not Unloaded do
            task.wait(0.25)
            pcall(function()
                btn.Visible = State.ShowQuick == true and not UI.Hidden
                Extra.RefreshQuick()
            end)
        end
    end))
end

local function BuildUI()
    local W, H = 480, 340

    local window = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(W, H),
        Active = true,
        Visible = false,
    }, gui)
    local backdrop, tint, spinTween = GlassPanel(window, 20)

    local orbLayer = Clear(backdrop, 2)
    Orb(orbLayer, C.accent, 210, UDim2.fromScale(0.05, 0.2), UDim2.fromScale(0.45, 0.85), 9)
    Orb(orbLayer, C.pink, 170, UDim2.fromScale(0.95, 0.9), UDim2.fromScale(0.7, 0.2), 11)

    local shine = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(-0.3, 0.5),
        Size = UDim2.new(0, 68, 2, 0),
        Rotation = 22,
        BackgroundColor3 = C.white,
        ZIndex = 3,
    }, backdrop)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0.88),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, shine)
    TrackThread(task.spawn(function()
        while gui.Parent and not Unloaded do
            if Settings.shine and window.Visible then
                shine.Position = UDim2.fromScale(-0.3, 0.5)
                Tween(shine, 1.3, { Position = UDim2.fromScale(1.3, 0.5) },
                    Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            end
            task.wait(4.5)
        end
    end))

    local body = Clear(window, 3)

    local scale = New("UIScale", {}, window)
    local pop = New("NumberValue", { Value = 0.6 }, gui)
    local fit = 1
    local function ApplyScale()
        scale.Scale = fit * pop.Value
    end
    local function Fit()
        local s = gui.AbsoluteSize
        if s.X > 0 and s.Y > 0 then
            local room = math.clamp(math.min((s.X - 30) / W, (s.Y - 30) / H), 0.4, 1.2)
            fit = math.min(room, UI.Scale or 1)
        end
        ApplyScale()
    end
    TrackConn(pop.Changed:Connect(ApplyScale))
    TrackConn(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit))
    Fit()

    local openToken = 0
    local function ApplyBlur()
        Tween(blur, 0.3, { Size = (UI.Open and Settings.blur) and 12 or 0 })
    end
    local function SetOpen(open)
        if UI.Open == open then return end
        UI.Open = open
        openToken = openToken + 1
        local mine = openToken
        PlaySfx(open and "open" or "close")
        ApplyBlur()
        if open then
            window.Visible = true
            Tween(pop, 0.4, { Value = 1 }, Enum.EasingStyle.Back)
        else
            Tween(pop, 0.18, { Value = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.18, function()
                if mine == openToken and not UI.Open then window.Visible = false end
            end)
        end
    end
    UI.SetOpen = SetOpen

    local header = New("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundTransparency = 1,
        Active = true,
    }, body)

    local headLogo = New("ImageLabel", {
        Position = UDim2.fromOffset(11, 8),
        Size = UDim2.fromOffset(32, 32),
        BackgroundColor3 = C.black,
        Image = IMAGE,
        ScaleType = Enum.ScaleType.Crop,
    }, header)
    Corner(headLogo)
    Stroke(headLogo, C.accent, 0.2, 1.5)

    local title = Label(header, "SHIN ROBLOX", 21, UDim2.fromOffset(52, 4),
        UDim2.fromOffset(180, 26), C.white, Enum.Font.GothamBlack)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextStrokeColor3 = C.accent
    title.TextStrokeTransparency = 0.7
    local shimmer = New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C.white),
            ColorSequenceKeypoint.new(0.4, C.light),
            ColorSequenceKeypoint.new(0.6, C.pink),
            ColorSequenceKeypoint.new(1, C.white),
        }),
        Offset = Vector2.new(-0.8, 0),
    }, title)
    Loop(shimmer, 2.8, { Offset = Vector2.new(0.8, 0) }, Enum.EasingStyle.Sine, true)

    local author = Label(header, "tác giả Tấn Vàng dz • Auto Bounty", 10, UDim2.fromOffset(53, 30),
        UDim2.fromOffset(220, 12), C.sub, Enum.Font.GothamMedium)
    author.TextXAlignment = Enum.TextXAlignment.Left

    local statusLbl = Label(header, "Mục tiêu: chưa có | +0$ | Hạ: 0", 11, UDim2.fromOffset(235, 6),
        UDim2.new(1, -280, 0, 20), C.light, Enum.Font.GothamSemibold)
    statusLbl.TextXAlignment = Enum.TextXAlignment.Right
    statusLbl.TextTruncate = Enum.TextTruncate.AtEnd

    local close = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -11, 0.5, 0),
        Size = UDim2.fromOffset(28, 28),
        BackgroundColor3 = C.accent,
        BackgroundTransparency = 0.7,
        Font = Enum.Font.GothamBold,
        Text = "-",
        TextSize = 20,
        TextColor3 = C.text,
    }, header)
    Corner(close)
    Stroke(close, C.light, 0.65)
    close.Activated:Connect(function() SetOpen(false) end)

    local banner = New("ImageLabel", {
        Position = UDim2.fromOffset(10, 48),
        Size = UDim2.new(1, -20, 0, 58),
        BackgroundColor3 = C.black,
        Image = IMAGE,
        ScaleType = Enum.ScaleType.Crop,
    }, body)
    Corner(banner, 13)
    Stroke(banner, C.accent, 0.35, 1.2)
    local bannerEq = Equalizer(banner, UDim2.new(1, -10, 1, -8), Vector2.new(1, 1))

    local TOP, TAB_H, TAB_GAP, FOOT = 114, 26, 4, 30

    local tabScroll = New("ScrollingFrame", {
        Position = UDim2.fromOffset(10, TOP),
        Size = UDim2.new(0, 112, 0, H - TOP - 8 - FOOT),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, body)
    New("UIPadding", { PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 2) }, tabScroll)

    local indicator = New("Frame", {
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, -2, 0, TAB_H),
        BackgroundColor3 = C.accent,
        BackgroundTransparency = 0.5,
        ZIndex = 1,
    }, tabScroll)
    Corner(indicator, 9)
    Stroke(indicator, C.light, 0.5)

    local content = New("Frame", {
        Position = UDim2.fromOffset(128, TOP),
        Size = UDim2.new(1, -136, 0, H - TOP - 8 - FOOT),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, body)

    local footer = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 10, 1, -6),
        Size = UDim2.new(1, -20, 0, 22),
        BackgroundTransparency = 1,
    }, body)
    local hintLbl = Label(footer, "Đã ẩn: chạm 3 lần vào màn hình để hiện lại", 10, UDim2.new(),
        UDim2.new(1, -112, 1, 0), C.sub, Enum.Font.GothamMedium)
    hintLbl.TextXAlignment = Enum.TextXAlignment.Left
    hintLbl.TextTruncate = Enum.TextTruncate.AtEnd
    local hideBtn = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(104, 22),
        BackgroundColor3 = C.accent,
        BackgroundTransparency = 0.55,
        Font = Enum.Font.GothamBold,
        Text = "🙈 Ẩn giao diện",
        TextSize = 11,
        TextColor3 = C.text,
    }, footer)
    Corner(hideBtn, 8)
    Stroke(hideBtn, C.light, 0.6)

    local tabs, current = {}, nil

    local function SelectTab(tab, silent)
        if current == tab then return end
        current = tab
        if not silent then PlaySfx("tab") end
        Tween(indicator, 0.3, {
            Position = UDim2.fromOffset(0, (tab.index - 1) * (TAB_H + TAB_GAP)),
        }, Enum.EasingStyle.Back)
        for _, t in ipairs(tabs) do
            t.page.Visible = t == tab
            t.button.TextColor3 = t == tab and C.white or C.sub
        end
        tab.page.Position = UDim2.fromOffset(22, 0)
        Tween(tab.page, 0.28, { Position = UDim2.new() })
    end

    local function AddTab(name, titleText, stateKey, custom)
        local index = #tabs + 1
        local button = New("TextButton", {
            Position = UDim2.fromOffset(0, (index - 1) * (TAB_H + TAB_GAP)),
            Size = UDim2.new(1, -2, 0, TAB_H),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            Text = name,
            TextSize = 11,
            TextColor3 = C.sub,
            ZIndex = 2,
        }, tabScroll)

        local container = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Visible = false,
        }, content)

        local page
        local setters = {}

        if custom then
            local hdr = Label(container, titleText or name, 13, UDim2.fromOffset(2, 0), UDim2.new(1, -140, 0, 22), C.light)
            hdr.TextXAlignment = Enum.TextXAlignment.Left
            page = container
        else
            if stateKey then
                local hdr = Label(container, titleText or name, 12, UDim2.fromOffset(2, 0), UDim2.new(1, -120, 0, 22), C.light)
                hdr.TextXAlignment = Enum.TextXAlignment.Left
                hdr.TextTruncate = Enum.TextTruncate.AtEnd

                local allLbl = Label(container, "Bật tất cả", 11, UDim2.new(1, -108, 0, 0), UDim2.fromOffset(64, 22), C.sub, Enum.Font.GothamMedium)
                allLbl.TextXAlignment = Enum.TextXAlignment.Right

                local mPill = New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.new(1, -4, 0, 2),
                    Size = UDim2.fromOffset(36, 18),
                    BackgroundColor3 = C.off,
                    Text = "",
                }, container)
                Corner(mPill)
                local mGlow = Stroke(mPill, C.pink, 1, 2)
                local mKnob = New("Frame", {
                    Position = UDim2.fromOffset(2, 2),
                    Size = UDim2.fromOffset(14, 14),
                    BackgroundColor3 = C.white,
                }, mPill)
                Corner(mKnob)

                mPill.Activated:Connect(function()
                    local v = not State[stateKey]
                    State[stateKey] = v
                    Tween(mPill, 0.22, { BackgroundColor3 = v and C.accent or C.off })
                    Tween(mGlow, 0.22, { Transparency = v and 0.55 or 1 })
                    Tween(mKnob, 0.22, { Position = UDim2.fromOffset(v and 20 or 2, 2) }, Enum.EasingStyle.Back)
                    PlaySfx(v and "on" or "off")
                    for _, setter in ipairs(setters) do
                        setter(v)
                    end
                end)
            end

            local topOffset = stateKey and 25 or 0
            page = New("ScrollingFrame", {
                Position = UDim2.fromOffset(0, topOffset),
                Size = UDim2.new(1, 0, 1, -topOffset),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                ScrollBarImageColor3 = C.accent,
                CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y,
            }, container)
            New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, page)
            New("UIPadding", {
                PaddingTop = UDim.new(0, 1),
                PaddingLeft = UDim.new(0, 1),
                PaddingBottom = UDim.new(0, 2),
            }, page)
        end

        local tab = { button = button, page = container, scroll = page, index = index, count = 0, setters = setters }
        tabs[index] = tab
        button.Activated:Connect(function() SelectTab(tab) end)
        return tab
    end

    local function Row(tab, height, class)
        tab.count = tab.count + 1
        local row = New(class or "Frame", {
            Size = UDim2.new(1, -8, 0, height),
            BackgroundColor3 = C.white,
            BackgroundTransparency = 0.93,
            LayoutOrder = tab.count,
        }, tab.scroll)
        if class == "TextButton" then row.Text = "" end
        Corner(row, 9)
        Stroke(row, C.light, 0.84)
        return row
    end

    local function Ripple(button, input)
        local s = math.max(scale.Scale, 0.1)
        local dot = Round(button, UDim2.fromOffset(0, 0), UDim2.fromOffset(
            (input.Position.X - button.AbsolutePosition.X) / s,
            (input.Position.Y - button.AbsolutePosition.Y) / s), C.white, 0.65)
        Tween(dot, 0.45, { Size = UDim2.fromOffset(200, 200), BackgroundTransparency = 1 },
            Enum.EasingStyle.Quad)
        Debris:AddItem(dot, 0.5)
    end

    local function AddButton(tab, text, callback)
        local row = Row(tab, 30, "TextButton")
        row.BackgroundColor3 = C.accent
        row.BackgroundTransparency = 0.6
        row.ClipsDescendants = true
        Label(row, text, 12, UDim2.new(), UDim2.fromScale(1, 1))
        row.InputBegan:Connect(function(input)
            if IsPress(input) then Ripple(row, input) end
        end)
        row.Activated:Connect(function()
            PlaySfx("tap")
            pcall(callback)
        end)
    end

    local function BuildToggleIn(row, text, defaultVal, callback, setters)
        local name = Label(row, text, 12, UDim2.fromOffset(10, 0), UDim2.new(1, -58, 1, 0))
        name.TextXAlignment = Enum.TextXAlignment.Left
        name.TextTruncate = Enum.TextTruncate.AtEnd
        local pill = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(36, 18),
            BackgroundColor3 = C.off,
        }, row)
        Corner(pill)
        local glow = Stroke(pill, C.pink, 1, 2)
        local knob = New("Frame", {
            Position = UDim2.fromOffset(2, 2),
            Size = UDim2.fromOffset(14, 14),
            BackgroundColor3 = C.white,
        }, pill)
        Corner(knob)
        local state = defaultVal
        local function paint(time)
            Tween(pill, time, { BackgroundColor3 = state and C.accent or C.off })
            Tween(glow, time, { Transparency = state and 0.55 or 1 })
            Tween(knob, time, { Position = UDim2.fromOffset(state and 20 or 2, 2) }, Enum.EasingStyle.Back)
        end
        paint(0)
        local function set(val, silent)
            state = val
            paint(0.22)
            if callback then pcall(callback, val) end
            if not silent then PlaySfx(val and "on" or "off") end
        end
        row.Activated:Connect(function()
            set(not state, false)
        end)
        if setters then table.insert(setters, function(v) set(v, true) end) end
        return set
    end

    local function AddToggle(tab, text, defaultOrKey, callback)
        local row = Row(tab, 30, "TextButton")
        if type(defaultOrKey) == "string" then
            local key = defaultOrKey
            return BuildToggleIn(row, text, State[key], function(v)
                State[key] = v
                if callback then callback(v) end
            end, tab.setters)
        else
            return BuildToggleIn(row, text, defaultOrKey, callback, nil)
        end
    end

    local function AddCycle(tab, text, key, options)
        local row = Row(tab, 30)
        local name = Label(row, text, 12, UDim2.fromOffset(10, 0), UDim2.new(1, -96, 1, 0))
        name.TextXAlignment = Enum.TextXAlignment.Left
        local valBtn = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(78, 22),
            BackgroundColor3 = C.accent,
            BackgroundTransparency = 0.55,
            Font = Enum.Font.GothamBold,
            Text = tostring(State[key]),
            TextSize = 11,
            TextColor3 = C.text,
        }, row)
        Corner(valBtn, 7)
        Stroke(valBtn, C.light, 0.65)
        valBtn.Activated:Connect(function()
            PlaySfx("tap")
            local idx = table.find(options, State[key]) or 1
            idx = (idx % #options) + 1
            State[key] = options[idx]
            valBtn.Text = tostring(State[key])
        end)
    end

    local function AddInput(tab, text, key, placeholder)
        local row = Row(tab, 30)
        local name = Label(row, text, 12, UDim2.fromOffset(10, 0), UDim2.new(0.48, -10, 1, 0))
        name.TextXAlignment = Enum.TextXAlignment.Left
        name.TextTruncate = Enum.TextTruncate.AtEnd
        local box = New("TextBox", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.new(0.52, -12, 0, 22),
            BackgroundColor3 = C.bg,
            BackgroundTransparency = 0.35,
            Font = Enum.Font.GothamMedium,
            PlaceholderText = placeholder or "Nhập...",
            PlaceholderColor3 = C.sub,
            Text = tostring(State[key] or ""),
            TextSize = 11,
            TextColor3 = C.white,
            ClearTextOnFocus = false,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
        Corner(box, 7)
        Stroke(box, C.light, 0.78)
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

    local function AddSlider(tab, text, default, callback)
        local row = Row(tab, 42)
        local name = Label(row, text, 12, UDim2.fromOffset(10, 4), UDim2.new(1, -62, 0, 16))
        name.TextXAlignment = Enum.TextXAlignment.Left
        local number = Label(row, "", 12, UDim2.new(1, -52, 0, 4), UDim2.fromOffset(42, 16), C.light)
        number.TextXAlignment = Enum.TextXAlignment.Right
        local hit = New("TextButton", {
            Position = UDim2.fromOffset(12, 20),
            Size = UDim2.new(1, -24, 0, 20),
            BackgroundTransparency = 1,
            Text = "",
        }, row)
        local track = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.new(1, 0, 0, 5),
            BackgroundColor3 = C.off,
        }, hit)
        Corner(track)
        local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent }, track)
        Corner(fill)
        local knob = Round(track, UDim2.fromOffset(14, 14), UDim2.fromScale(0, 0.5), C.white, 0)
        Stroke(knob, C.accent, 0.3, 2)

        local value
        local function set(v)
            v = math.clamp(math.floor(v + 0.5), 0, 100)
            if v == value then return end
            value = v
            fill.Size = UDim2.fromScale(v / 100, 1)
            knob.Position = UDim2.fromScale(v / 100, 0.5)
            number.Text = v .. "%"
            callback(v)
        end
        set(default)

        local function fromInput(input)
            local width = math.max(hit.AbsoluteSize.X, 1)
            set(100 * (input.Position.X - hit.AbsolutePosition.X) / width)
        end
        Press(hit, function(input)
            tab.scroll.ScrollingEnabled = false
            fromInput(input)
        end, fromInput, function()
            tab.scroll.ScrollingEnabled = true
            PlaySfx("tap")
        end)
    end

    local function AddText(tab, text, color)
        local row = Row(tab, 28)
        local lbl = Label(row, text, 12, UDim2.new(), UDim2.fromScale(1, 1), color)
        return lbl
    end

    local speaking = false
    local function Speak()
        if speaking then return end
        if not Settings.sound then
            Notify("Âm thanh đang tắt", "Bật âm thanh để nghe", 3, "warn")
            return
        end
        speaking = true
        bannerEq(true)
        PlayAndWait(VOICE[1])
        task.wait(0.2)
        PlayAndWait(VOICE[2])
        bannerEq(false)
        speaking = false
    end
    UI.Speak = Speak

    local tabMain    = AddTab("✨ Chính", "Auto Bounty và mục tiêu", "MainSection")
    local tabCombat  = AddTab("⚔️ Chiến đấu", "Chiến đấu và ngắm", "CombatSection")
    local tabMove    = AddTab("💨 Di chuyển", "Di chuyển và phòng thủ", "MovementSection")
    local tabBuff    = AddTab("🧬 Tộc & Haki", "Tộc, Haki và buff", "BuffSection")
    local tabVisual  = AddTab("👁️ Hiển thị", "Hiển thị và tối ưu FPS", "VisualSection")
    local tabESP     = AddTab("🎯 ESP", "ESP người chơi", "ESPSection")
    local tabMisc    = AddTab("🌐 Server", "Server hop và khác", "MiscSection")
    local tabPlayers = AddTab("👥 Người chơi", "Danh sách người chơi", nil, true)
    local tabEffects = AddTab("🎨 Hiệu ứng", "Hiệu ứng kính", nil)
    local tabAudio   = AddTab("🔊 Âm thanh", "Cài đặt âm thanh", nil)
    local tabMusic   = AddTab("🎵 Nhạc", "Phát nhạc nền", nil)
    local tabInfo    = AddTab("📌 Thông tin", "Thông tin & thống kê", nil)

    UI.PlayersPage = tabPlayers.page

    Extra.AutoBountySet = AddToggle(tabMain, "Bật Auto Bounty Hunt", "AutoBounty", function(v)
        if not v then
            currentTarget = nil
            CleanAlignObjects()
        end
        Extra.RefreshQuick()
    end)
    AddCycle(tabMain, "Team", "Team", { "Pirates", "Marines" })
    AddToggle(tabMain, "Tự động bật PvP", "AutoEnablePvP")
    AddToggle(tabMain, "Khoá 1 mục tiêu (theo tên)", "SingleTargetEnabled")
    AddInput(tabMain, "Tên mục tiêu", "SingleTargetName", "Tên người chơi")
    AddButton(tabMain, "Đổi / Bỏ qua mục tiêu hiện tại", function()
        if currentTarget then Blacklist[currentTarget.Name] = true end
        PickNewTarget("bỏ qua thủ công")
    end)

    AddToggle(tabCombat, "Fast Attack (đánh nhanh)", "FastAttack")
    AddToggle(tabCombat, "Auto Fruit M1", "FruitM1")
    AddToggle(tabCombat, "Fruit Instant Kill (M1)", "FruitInstantKill")
    AddToggle(tabCombat, "Auto Skill (Melee/Sword/Fruit)", "AutoSkill")
    AddToggle(tabCombat, "Auto Shoot (súng)", "AutoShoot")
    AddToggle(tabCombat, "Silent Aim (tự ngắm)", "SilentAim", function(v)
        if v then
            if Caps.SilentAim then
                BootAim()
            else
                Notify("Silent Aim", "Executor không hỗ trợ hook metatable nên không hoạt động", 4, "warn")
            end
        end
    end)
    AddToggle(tabCombat, "Prediction Aim (đoán hướng)", "PredictionAim")
    AddToggle(tabCombat, "Camera Lock (khoá góc nhìn)", "CameraLock")

    AddToggle(tabMove, "Noclip (đi xuyên vật thể)", "Noclip")
    AddToggle(tabMove, "Zero Gravity (chống rơi)", "ZeroGravity")
    AddToggle(tabMove, "Sky Hop (bay lên khi máu dưới 40%)", "SkyHop")
    AddToggle(tabMove, "Safe Cooldown (né khi hồi chiêu)", "SafeCoolDown")
    AddToggle(tabMove, "Bay vòng quanh né đòn liên tục", "OrbitDodge")
    AddInput(tabMove, "Tốc độ bay vòng", "OrbitSpeed", "4")
    AddToggle(tabMove, "Tự trang bị đồ tăng tốc", "AutoCape")
    AddToggle(tabMove, "Water Walker (đi trên nước)", "WaterWalker")
    AddInput(tabMove, "Tốc độ Tween", "TweenSpeed", "250")
    AddInput(tabMove, "Khoảng cách xoay", "SpinDistance", "10")
    AddInput(tabMove, "Độ cao Y", "YHeight", "5")

    AddToggle(tabBuff, "Auto Buso Haki", "AutoBuso")
    AddToggle(tabBuff, "Auto Observation (Ken)", "AutoKen")
    AddToggle(tabBuff, "Auto Race V3", "AutoV3")
    AddToggle(tabBuff, "Auto Race V4 (Awakening)", "AutoV4")
    AddToggle(tabBuff, "Auto Draco Soru (phím R)", "AutoDracoSoru")
    AddToggle(tabBuff, "Auto Transform (phím V)", "AutoTransform")

    AddToggle(tabVisual, "ESP Highlight + Tracer", "HighlightESP")
    AddToggle(tabVisual, "ESP mục tiêu hiện tại (tên, máu, mét)", "BillboardESP")
    AddToggle(tabVisual, "Boost FPS (tắt hiệu ứng)", "BoostFPS", function(v)
        if v and ApplyBoostFPS then ApplyBoostFPS() end
    end)
    AddToggle(tabVisual, "Màn hình đen (treo máy)", "BlackScreen")

    AddToggle(tabESP, "ESP tên", "ESPName")
    AddToggle(tabESP, "ESP máu (số máu + thanh máu)", "ESPHealth")
    AddToggle(tabESP, "ESP bounty", "ESPBounty")
    AddToggle(tabESP, "ESP level", "ESPLevel")
    AddToggle(tabESP, "ESP khoảng cách", "ESPDistance")
    AddInput(tabESP, "Tầm xa ESP", "ESPMaxDist", "5000")

    AddToggle(tabMisc, "Hop khi hết mục tiêu", "AutoServerHop")
    AddToggle(tabMisc, "Hop khi ping cao", "HopLowPing")
    AddInput(tabMisc, "Giới hạn ping (ms)", "MaxPingMs", "350")
    AddToggle(tabMisc, "Chat báo khi hạ mục tiêu", "KillChatMsg")
    AddToggle(tabMisc, "Gửi Discord Webhook khi hạ", "WebhookEnabled", function(v)
        if v and not Caps.Request then
            Notify("Webhook", "Executor không có hàm request nên không gửi được", 4, "warn")
        end
    end)
    AddInput(tabMisc, "Webhook URL", "WebhookUrl", "https://discord.com/api/webhooks/...")
    AddButton(tabMisc, "Hop Server ngay", function()
        HopServer()
    end)
    AddToggle(tabMisc, "Tự chạy lại khi vào server mới", "AutoExec", function(v)
        if v then Extra.QueueAutoExec(false) end
        Extra.SaveSettings()
    end)
    AddInput(tabMisc, "Link script (raw)", "AutoExecURL", "để trống = dùng file")
    AddButton(tabMisc, "Kiểm tra tự chạy lại", function() Extra.CheckAutoExec() end)

    AddToggle(tabEffects, "Nút bật nhanh Auto Bounty", "ShowQuick", function(v)
        if Extra.Quick and Extra.Quick.btn then Extra.Quick.btn.Visible = v and not UI.Hidden end
    end)
    AddToggle(tabEffects, "Bảng thông tin góc trái (FPS, giờ)", "ShowHUD", function(v)
        if Extra.HUD then Extra.HUD.Enabled = v end
    end)
    AddToggle(tabEffects, "Làm mờ cảnh nền", true, function(v)
        Settings.blur = v
        ApplyBlur()
    end)
    AddToggle(tabEffects, "Đốm sáng trôi", true, function(v) orbLayer.Visible = v end)
    AddToggle(tabEffects, "Vệt sáng lướt", true, function(v)
        Settings.shine = v
        shine.Position = UDim2.fromScale(-0.3, 0.5)
    end)
    AddToggle(tabEffects, "Viền sáng chạy", true, function(v)
        if v then spinTween:Play() else spinTween:Pause() end
    end)
    AddSlider(tabEffects, "Độ trong của kính", 29, function(v)
        local t = 0.02 + v / 100 * 0.55
        tint.Transparency = NumberSequence.new(t, t + 0.12)
    end)

    AddSlider(tabEffects, "Kích thước giao diện", math.floor((UI.Scale - 0.5) / 0.6 * 100 + 0.5), function(v)
        UI.Scale = 0.5 + v / 100 * 0.6
        Fit()
    end)

    AddToggle(tabAudio, "Âm thanh", true, function(v) Settings.sound = v end)
    AddSlider(tabAudio, "Âm lượng", 100, function(v) Settings.volume = v / 100 end)
    AddSlider(tabAudio, "Độ to hiệu ứng", 40, function(v) Settings.loud = 1 + v / 100 * 5 end)
    AddButton(tabAudio, "Âm lượng game lên 100%", function()
        local ok = pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 1 end)
        Notify("Âm thanh", ok and "Đã đặt âm lượng game 100%" or "Không đổi được âm lượng game", 3, ok and "ok" or "warn")
    end)

    Extra.NowLabel = AddText(tabMusic, "Chưa phát nhạc", C.gold)
    Extra.NowLabel.TextTruncate = Enum.TextTruncate.AtEnd
    AddInput(tabMusic, "Nguồn nhạc", "MusicSource", "ID / link / file")
    AddButton(tabMusic, "▶ Phát / ⏸ Tạm dừng", function() Extra.MusicToggle() end)
    AddButton(tabMusic, "⏮ Bài trước", function() Extra.MusicStep(-1) end)
    AddButton(tabMusic, "⏭ Bài sau", function() Extra.MusicStep(1) end)
    AddButton(tabMusic, "⏹ Dừng", function() Extra.MusicStop() end)
    AddToggle(tabMusic, "Lặp lại", "MusicLoop", function(v)
        local s = Extra.Music.sound
        if s and #Extra.MusicQueue() <= 1 then pcall(function() s.Looped = v end) end
    end)
    AddSlider(tabMusic, "Âm lượng nhạc", 40, function(v) Extra.SetMusicVolume(v / 10) end)
    AddText(tabMusic, "Nguồn: ID số • link .mp3 • tên file", C.sub)
    AddText(tabMusic, "File mp3 đặt trong workspace/ShinMusic/", C.sub)
    AddButton(tabAudio, "Nghe lại lời chào", function() task.spawn(Speak) end)
    AddButton(tabAudio, "Thử âm thanh", function() Chime() end)
    AddButton(tabAudio, "Sửa lỗi mất tiếng game", function()
        local fixed = RestoreGameVolume()
        Notify("Âm thanh", fixed and "Đã khôi phục âm lượng game lên 50%" or "Âm lượng game đang bình thường", 3, fixed and "ok" or "info")
    end)

    AddText(tabInfo, "Tác giả: Tấn Vàng dz", C.light)
    AddText(tabInfo, "SHIN ROBLOX • Glass UI v2 + Auto Bounty")
    local statsRowLbl = AddText(tabInfo, "Bounty: +0$ | Hạ: 0 | 00h 00m 00s", C.gold)
    AddText(tabInfo, "Nút Ẩn giao diện nằm ở góc dưới cửa sổ", C.sub)
    AddText(tabInfo, "Đã ẩn: chạm 3 lần vào màn hình để hiện", C.sub)
    AddText(tabInfo, "Chạm logo tròn hoặc RightControl để ẩn / hiện", C.sub)
    AddText(tabInfo, "Thiết bị: " .. UI.Device, C.sub)

    SelectTab(tabMain, true)

    local logoRoot = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 44, 0.4, 0),
        Size = UDim2.fromOffset(52, 52),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 20,
    }, gui)
    local logoBase = UI.Device == "Mobile" and 0.85 or 1
    local logoScale = New("UIScale", { Scale = logoBase }, logoRoot)
    local halo = Round(logoRoot, UDim2.fromOffset(52, 52), UDim2.fromScale(0.5, 0.5), C.accent, 0.55)
    Loop(halo, 1.4, { Size = UDim2.fromOffset(74, 74), BackgroundTransparency = 0.95 },
        Enum.EasingStyle.Sine, true)
    local logo = New("ImageButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = C.black,
        Image = IMAGE,
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 2,
    }, logoRoot)
    Corner(logo)
    local ring = Stroke(logo, C.white, 0, 2.4)
    local ringGradient = New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C.pink),
            ColorSequenceKeypoint.new(0.5, C.bg2),
            ColorSequenceKeypoint.new(1, C.light),
        }),
    }, ring)
    Loop(ringGradient, 3, { Rotation = 360 })

    local activeDot = New("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -1, 1, -1),
        Size = UDim2.fromOffset(12, 12),
        BackgroundColor3 = C.on,
        Visible = false,
        ZIndex = 5,
    }, logoRoot)
    Corner(activeDot)
    Stroke(activeDot, C.white, 0.2, 1.4)

    local function Draggable(handle, target, onTap, onDown, onUp)
        local startInput, startCenter, moved
        Press(handle, function(input)
            local screen, p = gui.AbsoluteSize, target.Position
            startInput, moved = input.Position, 0
            startCenter = Vector2.new(p.X.Scale * screen.X + p.X.Offset, p.Y.Scale * screen.Y + p.Y.Offset)
            if onDown then onDown() end
        end, function(input)
            local d = input.Position - startInput
            moved = math.max(moved, math.abs(d.X) + math.abs(d.Y))
            if moved < 8 then return end
            local screen, half = gui.AbsoluteSize, target.AbsoluteSize / 2
            target.Position = UDim2.fromOffset(
                math.clamp(startCenter.X + d.X, half.X, math.max(half.X, screen.X - half.X)),
                math.clamp(startCenter.Y + d.Y, half.Y, math.max(half.Y, screen.Y - half.Y)))
        end, function()
            if onUp then onUp() end
            if moved < 8 and onTap then onTap() end
        end)
    end

    Draggable(header, window)
    Draggable(logo, logoRoot,
        function() SetOpen(not UI.Open) end,
        function() Tween(logoScale, 0.1, { Scale = 0.88 * logoBase }) end,
        function() Tween(logoScale, 0.3, { Scale = logoBase }, Enum.EasingStyle.Back) end)

    local tapTimes = {}
    local TAP_WINDOW = 0.6

    local function Unhide()
        if not UI.Hidden then return end
        UI.Hidden = false
        table.clear(tapTimes)
        logoRoot.Visible = true
        SetOpen(true)
        Notify("Giao diện", "Đã hiện lại giao diện", 2, "ok")
    end

    local function HideUI()
        if UI.Hidden then return end
        Notify("Đã ẩn giao diện", "Chạm 3 lần vào màn hình để hiện lại", 3, "info")
        UI.Hidden = true
        table.clear(tapTimes)
        SetOpen(false)
        logoRoot.Visible = false
    end
    UI.Hide = HideUI
    UI.Unhide = Unhide

    hideBtn.Activated:Connect(function()
        PlaySfx("tap")
        HideUI()
    end)

    TrackConn(UserInputService.InputBegan:Connect(function(input, processed)
        if UI.Hidden then
            if input.KeyCode == Enum.KeyCode.RightControl then
                Unhide()
            elseif IsPress(input) then
                local now = os.clock()
                local last = tapTimes[#tapTimes]
                if last and now - last > TAP_WINDOW then
                    table.clear(tapTimes)
                    last = nil
                end
                if not last or now - last > 0.05 then
                    tapTimes[#tapTimes + 1] = now
                    if #tapTimes >= 3 then Unhide() end
                end
            end
            return
        end
        if not processed and input.KeyCode == Enum.KeyCode.RightControl then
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
                statusLbl.Text = string.format("Mục tiêu: %s | +%s$ | Hạ: %d", tText, FormatNumber(sessionBountyEarned), totalKills)
                statsRowLbl.Text = string.format("Bounty: +%s$ | Hạ: %d | %s", FormatNumber(sessionBountyEarned), totalKills, FormatTime(os.time() - startTime))
                activeDot.Visible = State.AutoBounty == true
            end)
        end
    end))

    UI.Reveal = function()
        logoRoot.Visible = true
        SetOpen(true)
    end
end

local function BuildPlayers()
    local page = UI.PlayersPage
    if not page then return end

    local listScroll = New("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 26),
        Size = UDim2.new(0, 200, 1, -26),
        BackgroundColor3 = C.white,
        BackgroundTransparency = 0.94,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, page)
    Corner(listScroll, 10)
    Stroke(listScroll, C.light, 0.85, 1)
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
        Font = Enum.Font.GothamMedium,
        Text = "Chưa có người chơi nào khác trong server",
        TextSize = 11,
        TextColor3 = C.sub,
        TextWrapped = true,
        Visible = false,
    }, listScroll)

    local side = New("Frame", {
        Position = UDim2.new(0, 206, 0, 26),
        Size = UDim2.new(1, -206, 1, -26),
        BackgroundTransparency = 1,
    }, page)

    local queueBox = New("Frame", {
        Size = UDim2.new(1, 0, 0, 54),
        BackgroundColor3 = C.white,
        BackgroundTransparency = 0.94,
        BorderSizePixel = 0,
    }, side)
    Corner(queueBox, 9)
    Stroke(queueBox, C.light, 0.85, 1)
    local queueLbl = New("TextLabel", {
        Position = UDim2.fromOffset(7, 3),
        Size = UDim2.new(1, -14, 1, -6),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        Text = "",
        TextSize = 10,
        TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
    }, queueBox)

    local function sideButton(text, y, h)
        local b = New("TextButton", {
            Position = UDim2.fromOffset(0, y),
            Size = UDim2.new(1, 0, 0, h or 22),
            BackgroundColor3 = C.accent,
            BackgroundTransparency = 0.6,
            BorderSizePixel = 0,
            Font = Enum.Font.GothamBold,
            Text = text,
            TextSize = 11,
            TextColor3 = C.text,
        }, side)
        Corner(b, 8)
        Stroke(b, C.light, 0.65, 1)
        return b
    end

    local nextBtn = sideButton("Chọn tiếp  >", 58, 22)
    local clearBtn = sideButton("Bỏ chọn tất cả", 83, 22)

    local onlyCell = New("TextButton", {
        Position = UDim2.fromOffset(0, 108),
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundColor3 = C.white,
        BackgroundTransparency = 0.93,
        BorderSizePixel = 0,
        Text = "",
    }, side)
    Corner(onlyCell, 8)
    Stroke(onlyCell, C.light, 0.84, 1)
    do
        local lbl = Label(onlyCell, "Chỉ đánh đã chọn", 11, UDim2.fromOffset(7, 0), UDim2.new(1, -46, 1, 0))
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        local pill = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -6, 0.5, 0),
            Size = UDim2.fromOffset(32, 16),
            BackgroundColor3 = State.OnlySelected and C.accent or C.off,
        }, onlyCell)
        Corner(pill)
        local knob = New("Frame", {
            Position = UDim2.fromOffset(State.OnlySelected and 18 or 2, 2),
            Size = UDim2.fromOffset(12, 12),
            BackgroundColor3 = C.white,
        }, pill)
        Corner(knob)
        onlyCell.Activated:Connect(function()
            State.OnlySelected = not State.OnlySelected
            Tween(pill, 0.2, { BackgroundColor3 = State.OnlySelected and C.accent or C.off })
            Tween(knob, 0.2, { Position = UDim2.fromOffset(State.OnlySelected and 18 or 2, 2) }, Enum.EasingStyle.Back)
            PlaySfx(State.OnlySelected and "on" or "off")
        end)
    end

    local blBtn = sideButton("Xoá danh sách bỏ qua", 137, 22)

    local refreshBtn = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -2, 0, 0),
        Size = UDim2.fromOffset(66, 21),
        BackgroundColor3 = C.accent,
        BackgroundTransparency = 0.65,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        Text = "Làm mới",
        TextSize = 11,
        TextColor3 = C.text,
    }, page)
    Corner(refreshBtn, 7)
    Stroke(refreshBtn, C.light, 0.65, 1)

    local countLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -72, 0, 0),
        Size = UDim2.fromOffset(58, 21),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        Text = "0 người",
        TextSize = 11,
        TextColor3 = C.sub,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, page)

    local rows = {}

    local function paintRow(entry)
        local idx = table.find(SelectedOrder, entry.Player.UserId)
        entry.Badge.Text = idx and tostring(idx) or "+"
        entry.Badge.BackgroundColor3 = idx and C.accent or C.white
        entry.Badge.BackgroundTransparency = idx and 0.15 or 0.88
        entry.Row.BackgroundColor3 = idx and C.accent or C.white
        entry.Row.BackgroundTransparency = idx and 0.72 or 0.93
        entry.Stroke.Color = idx and C.pink or C.light
        entry.Stroke.Transparency = idx and 0.35 or 0.84
    end

    local function refreshQueue()
        local lines = { "Thứ tự đánh (" .. #SelectedOrder .. "):" }
        if #SelectedOrder == 0 then
            lines[#lines + 1] = "Chưa chọn ai, tự đánh gần nhất"
        else
            for i, uid in ipairs(SelectedOrder) do
                if i > 2 then
                    lines[#lines + 1] = "... +" .. (#SelectedOrder - 2)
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
            text, color = "Đang đánh", C.gold
        else
            text, color = TargetStatus(p)
        end
        entry.Chip.Text = text
        entry.Chip.TextColor3 = color
    end

    local function makeRow(p)
        if rows[p] or p == LocalPlayer then return end
        local row = New("TextButton", {
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = C.white,
            BackgroundTransparency = 0.93,
            BorderSizePixel = 0,
            Text = "",
        }, listScroll)
        Corner(row, 8)
        local rowStroke = Stroke(row, C.light, 0.84, 1)

        local avatar = New("ImageLabel", {
            Position = UDim2.fromOffset(6, 7),
            Size = UDim2.fromOffset(24, 24),
            BackgroundColor3 = C.mid,
            BackgroundTransparency = 0.3,
            Image = "",
            ScaleType = Enum.ScaleType.Fit,
        }, row)
        Corner(avatar, 12)

        local nameLbl = New("TextLabel", {
            Position = UDim2.fromOffset(35, 3),
            Size = UDim2.new(1, -110, 0, 15),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            Text = p.DisplayName,
            TextSize = 11,
            TextColor3 = C.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        local chip = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -30, 0, 3),
            Size = UDim2.fromOffset(68, 15),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            Text = "",
            TextSize = 10,
            TextColor3 = C.sub,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, row)

        local subLbl = New("TextLabel", {
            Position = UDim2.fromOffset(35, 19),
            Size = UDim2.new(1, -68, 0, 14),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium,
            Text = "",
            TextSize = 10,
            TextColor3 = C.sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        local badge = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -5, 0.5, 0),
            Size = UDim2.fromOffset(22, 22),
            BackgroundColor3 = C.white,
            BackgroundTransparency = 0.88,
            BorderSizePixel = 0,
            Font = Enum.Font.GothamBold,
            Text = "+",
            TextSize = 12,
            TextColor3 = C.text,
        }, row)
        Corner(badge, 11)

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

        row.Activated:Connect(function()
            PlaySfx("tap")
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

    nextBtn.Activated:Connect(function()
        PlaySfx("tap")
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
        Notify("Đã chọn", nxt.DisplayName, 2, "info")
    end)

    clearBtn.Activated:Connect(function()
        PlaySfx("tap")
        SelectedOrder = {}
        selectionChanged()
    end)

    blBtn.Activated:Connect(function()
        PlaySfx("tap")
        Blacklist = {}
        Notify("Danh sách bỏ qua", "Đã xoá, có thể đánh lại mọi người", 2, "ok")
    end)

    refreshBtn.Activated:Connect(function()
        PlaySfx("tap")
        rebuildAll()
    end)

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

local function DetectDevice()
    if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
        return "Mobile"
    end
    return "PC"
end

local function ChooseDevice()
    local detected = DetectDevice()
    local choice
    local CW, CH = 340, 204

    local card = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(CW, CH),
        Active = true,
    }, gui)
    UI.PickerCard = card
    local back = GlassPanel(card, 22)
    local orbs = Clear(back, 2)
    Orb(orbs, C.accent, 170, UDim2.fromScale(0.15, 0.2), UDim2.fromScale(0.6, 0.8), 4)
    Orb(orbs, C.pink, 130, UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.5, 0.15), 5)
    local front = Clear(card, 3)

    local screen = gui.AbsoluteSize
    local base = 1
    if screen.X > 0 and screen.Y > 0 then
        base = math.clamp(math.min((screen.X - 30) / CW, (screen.Y - 30) / CH), 0.5, 1)
    end
    local cardScale = New("UIScale", { Scale = 0.6 * base }, card)

    local mark = New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 30),
        Size = UDim2.fromOffset(38, 38),
        BackgroundColor3 = C.black,
        Image = IMAGE,
        ScaleType = Enum.ScaleType.Crop,
    }, front)
    Corner(mark)
    local markRing = Stroke(mark, C.white, 0, 2)
    local markGradient = New("UIGradient", { Color = ColorSequence.new(C.pink, C.bg2) }, markRing)
    Loop(markGradient, 1.6, { Rotation = 360 })

    Label(front, "CHỌN THIẾT BỊ", 17, UDim2.fromOffset(0, 54), UDim2.new(1, 0, 0, 22), C.white, Enum.Font.GothamBlack)
    Label(front, "Để giao diện vừa với màn hình của bạn", 11, UDim2.fromOffset(0, 76),
        UDim2.new(1, 0, 0, 14), C.sub, Enum.Font.GothamMedium)
    local hint = Label(front, "", 10, UDim2.fromOffset(0, 178), UDim2.new(1, 0, 0, 14), C.sub, Enum.Font.GothamMedium)

    local defs = {
        { key = "PC", icon = "💻", name = "PC", desc = "Bàn phím và chuột", x = 16 },
        { key = "Mobile", icon = "📱", name = "Mobile", desc = "Màn hình cảm ứng", x = 176 },
    }
    for _, d in ipairs(defs) do
        local isHint = d.key == detected
        local btn = New("TextButton", {
            Position = UDim2.fromOffset(d.x, 98),
            Size = UDim2.fromOffset(148, 72),
            BackgroundColor3 = C.accent,
            BackgroundTransparency = 0.6,
            Text = "",
        }, front)
        Corner(btn, 14)
        Stroke(btn, isHint and C.pink or C.light, isHint and 0.1 or 0.6, isHint and 2 or 1)
        Label(btn, d.icon, 24, UDim2.fromOffset(0, 4), UDim2.new(1, 0, 0, 28))
        Label(btn, d.name, 15, UDim2.fromOffset(0, 31), UDim2.new(1, 0, 0, 18), C.white, Enum.Font.GothamBlack)
        Label(btn, d.desc, 10, UDim2.fromOffset(0, 50), UDim2.new(1, 0, 0, 14), C.sub, Enum.Font.GothamMedium)
        btn.MouseEnter:Connect(function() Tween(btn, 0.2, { BackgroundTransparency = 0.4 }) end)
        btn.MouseLeave:Connect(function() Tween(btn, 0.2, { BackgroundTransparency = 0.6 }) end)
        btn.Activated:Connect(function()
            if choice then return end
            choice = d.key
            PlaySfx("tap")
        end)
    end

    PlaySfx("open")
    Tween(cardScale, 0.45, { Scale = base }, Enum.EasingStyle.Back)
    Tween(blur, 0.4, { Size = 14 })

    local t0 = os.clock()
    while not choice and not Unloaded do
        local remain = 20 - math.floor(os.clock() - t0)
        if remain <= 0 then
            choice = detected
            break
        end
        hint.Text = string.format("Gợi ý: %s • tự chọn sau %ds", detected, remain)
        task.wait(0.2)
    end
    choice = choice or detected

    Tween(cardScale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    task.wait(0.27)
    pcall(function() card:Destroy() end)
    UI.PickerCard = nil
    return choice
end

local function PlayIntro()
    local skipped = false
    local function isSkipped() return skipped end

    local card = New("TextButton", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(360, 190),
        Text = "",
    }, gui)
    local back = GlassPanel(card, 24)
    local orbs = Clear(back, 2)
    Orb(orbs, C.accent, 170, UDim2.fromScale(0.15, 0.2), UDim2.fromScale(0.6, 0.8), 4)
    Orb(orbs, C.pink, 130, UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.5, 0.15), 5)
    local front = Clear(card, 3)
    local introScale = New("UIScale", { Scale = 0.6 }, card)
    card.Activated:Connect(function() skipped = true end)

    local mark = New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 34),
        Size = UDim2.fromOffset(42, 42),
        BackgroundColor3 = C.black,
        Image = IMAGE,
        ScaleType = Enum.ScaleType.Crop,
    }, front)
    Corner(mark)
    local markRing = Stroke(mark, C.white, 0, 2)
    local markGradient = New("UIGradient", { Color = ColorSequence.new(C.pink, C.bg2) }, markRing)
    Loop(markGradient, 1.6, { Rotation = 360 })

    local line = New("Frame", {
        Position = UDim2.fromOffset(0, 60),
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
    }, front)
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, line)
    local letters = {}
    local word = "SHIN ROBLOX"
    for i = 1, #word do
        local ch = word:sub(i, i)
        local l = New("TextLabel", {
            Size = UDim2.fromOffset(ch == " " and 14 or 25, 34),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBlack,
            Text = ch,
            TextSize = 27,
            TextColor3 = C.text,
            TextTransparency = 1,
            TextStrokeColor3 = C.accent,
            TextStrokeTransparency = 1,
            LayoutOrder = i,
        }, line)
        letters[i] = { label = l, scale = New("UIScale", { Scale = 2 }, l), char = ch }
    end

    local sub = Label(front, "Tác giả: Tấn Vàng dz • Auto Bounty", 12, UDim2.fromOffset(0, 98),
        UDim2.new(1, 0, 0, 18), C.light)
    sub.TextTransparency = 1

    local statusText = Label(front, "Đang khởi động...", 11, UDim2.fromOffset(0, 118),
        UDim2.new(1, 0, 0, 16), C.sub, Enum.Font.GothamMedium)

    local eq = Equalizer(front, UDim2.new(0.5, 0, 0, 148), Vector2.new(0.5, 0.5))
    Label(front, "chạm để bỏ qua", 10, UDim2.new(0, 0, 1, -16), UDim2.new(1, 0, 0, 12),
        C.sub, Enum.Font.GothamMedium)

    Tween(introScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
    Tween(blur, 0.4, { Size = 14 })
    PlaySfx("open")

    task.spawn(function()
        for i, item in ipairs(letters) do
            if not card.Parent then return end
            Tween(item.label, 0.25, { TextTransparency = 0, TextStrokeTransparency = 0.5 })
            Tween(item.scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
            if item.char ~= " " then PlaySfx("tick", 1 + i * 0.07) end
            task.wait(0.06)
        end
    end)

    eq(true)
    local voiceDone = false
    task.spawn(function()
        PlayAndWait(VOICE[1], isSkipped)
        if not skipped then
            task.wait(0.15)
            Tween(sub, 0.3, { TextTransparency = 0 })
            PlayAndWait(VOICE[2], isSkipped)
        end
        voiceDone = true
    end)

    return {
        Set = function(msg)
            if statusText and statusText.Parent then
                statusText.Text = msg
            end
        end,
        Finish = function()
            while not voiceDone and not skipped and not Unloaded do
                task.wait(0.05)
            end
            eq(false)
            if card.Parent then
                Tween(introScale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
                Tween(blur, 0.25, { Size = 0 })
                task.wait(0.27)
                pcall(function() card:Destroy() end)
            end
        end,
    }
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
gui.Destroying:Connect(CleanupAll)

local Stages = {
    { name = "Kiểm tra âm thanh", run = function() ResolveSounds() end },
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
        name = "Kiểm tra khả năng executor",
        run = function()
            Caps.SilentAim = (getrawmetatable and setreadonly and newcclosure and checkcaller and getnamecallmethod) ~= nil
            Caps.Request = (request or http_request or (syn and syn.request)) ~= nil
        end,
    },
    { name = "Nạp ESP, dự đoán và màn hình đen", run = function() BootVisuals() end },
    { name = "Nạp ESP người chơi", run = function() BootESP() end },
    {
        name = "Nạp Silent Aim",
        run = function()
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
    { name = "Dựng giao diện Glass UI v2", run = function() BuildUI() end },
    { name = "Dựng bảng thông tin góc trái", run = function() Extra.BuildHUD() end },
    { name = "Dựng nút bật nhanh Auto Bounty", run = function() Extra.BuildQuick() end },
    { name = "Bật tự chạy lại và lưu cài đặt", run = function() Extra.Boot() end },
    { name = "Tải danh sách người chơi", run = function() BuildPlayers() end },
}

TrackThread(task.spawn(function()
    local volumeFixed = RestoreGameVolume()
    local savedDevice = Extra.autoRun and Extra.savedData and Extra.savedData._device
    local okPick, picked
    if savedDevice == "Mobile" or savedDevice == "PC" then
        okPick, picked = true, savedDevice
    else
        okPick, picked = pcall(ChooseDevice)
    end
    if not okPick then
        warn("[SHIN ROBLOX] Lỗi bảng chọn thiết bị: " .. tostring(picked))
        if UI.PickerCard then
            pcall(function() UI.PickerCard:Destroy() end)
            UI.PickerCard = nil
        end
    end
    if Unloaded then return end
    UI.Device = (okPick and (picked == "Mobile" or picked == "PC")) and picked or DetectDevice()
    UI.Scale = UI.Device == "Mobile" and 0.74 or 0.88
    UI.QuietIntro = Extra.autoRun == true
    local intro = PlayIntro()
    local total = #Stages
    local failed = {}
    for i, stage in ipairs(Stages) do
        if Unloaded then return end
        intro.Set(string.format("[%d/%d] %s", i, total, stage.name))
        local ok, err = pcall(stage.run)
        if not ok then
            table.insert(failed, stage.name)
            warn("[SHIN ROBLOX] Lỗi ở bước '" .. stage.name .. "': " .. tostring(err))
        end
        task.wait(0.05)
    end
    if Unloaded then return end
    intro.Set("Hoàn tất! Đang mở giao diện...")
    intro.Finish()
    UI.QuietIntro = false
    if UI.Reveal then UI.Reveal() end
    if volumeFixed then
        Notify("Âm thanh", "Âm lượng game đang bằng 0, đã khôi phục lên 50%", 5, "ok")
    end
    if #failed > 0 then
        Notify("Một số phần lỗi", table.concat(failed, ", "), 6, "err")
    else
        Notify("SHIN ROBLOX", "Đã tải xong! Chạm logo hoặc RightControl để ẩn/hiện", 4, "ok")
    end
end))
