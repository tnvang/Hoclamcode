-- SHIN ROBLOX - Glass UI tím đen v2 (bản demo để học làm giao diện)
-- Roblox Studio: StarterPlayer > StarterPlayerScripts > tạo LocalScript > dán vào

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

---------------- TUỲ CHỈNH ----------------
local IMAGE = "rbxassetid://115603165979013"

-- Roblox TTS chưa có tiếng Việt. Muốn giọng chuẩn: tự ghi âm, tải lên Roblox
-- rồi điền ID vào soundId, ví dụ "rbxassetid://123456".
local VOICE = {
    { soundId = "", tts = "Shin Roblox" },
    { soundId = "", tts = "Tahk yah, Tun Vahng, dep chai" }, -- phiên âm gần đúng
}

-- Âm thanh có sẵn của Roblox. speed càng cao thì tiếng càng thanh.
local SFX = {
    tick  = { id = "rbxasset://sounds/clickfast.wav",           speed = 1.4,  vol = 0.25 },
    tap   = { id = "rbxasset://sounds/clickfast.wav",           speed = 1.0,  vol = 0.7 },
    tab   = { id = "rbxasset://sounds/clickfast.wav",           speed = 1.25, vol = 0.55 },
    on    = { id = "rbxasset://sounds/electronicpingshort.wav", speed = 1.3,  vol = 0.3 },
    off   = { id = "rbxasset://sounds/electronicpingshort.wav", speed = 0.8,  vol = 0.25 },
    open  = { id = "rbxasset://sounds/button.wav",              speed = 1.25, vol = 0.5 },
    close = { id = "rbxasset://sounds/button.wav",              speed = 0.85, vol = 0.45 },
}

local Settings = { sound = true, volume = 0.7, blur = true, shine = true }

local C = {
    black = Color3.fromRGB(0, 0, 0),
    bg = Color3.fromRGB(9, 5, 18),
    mid = Color3.fromRGB(28, 12, 52),
    bg2 = Color3.fromRGB(72, 32, 124),
    accent = Color3.fromRGB(160, 90, 255),
    pink = Color3.fromRGB(224, 108, 255),
    light = Color3.fromRGB(218, 188, 255),
    text = Color3.fromRGB(246, 241, 255),
    sub = Color3.fromRGB(176, 158, 208),
    off = Color3.fromRGB(60, 46, 86),
    white = Color3.new(1, 1, 1),
}

---------------- HÀM DÙNG CHUNG ----------------
local function New(class, props, parent)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    if o:IsA("GuiButton") then o.AutoButtonColor = false end
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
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

---------------- KHỞI TẠO + DỌN DẸP ----------------
local old = playerGui:FindFirstChild("ShinGlassDemo")
if old then old:Destroy() end

local gui = New("ScreenGui", {
    Name = "ShinGlassDemo",
    ResetOnSpawn = false,
    DisplayOrder = 100,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local blur = New("BlurEffect", { Name = "ShinGlassBlur", Size = 0 }, Lighting)

local connections = {}
local function Track(c)
    connections[#connections + 1] = c
    return c
end
gui.Destroying:Connect(function()
    for _, c in ipairs(connections) do c:Disconnect() end
    blur:Destroy()
end)

-- Theo dõi ngón tay / chuột từ lúc nhấn đến lúc thả (dùng cho kéo và thanh trượt)
local function Press(handle, onStart, onMove, onEnd)
    local active
    handle.InputBegan:Connect(function(input)
        if active or not IsPress(input) then return end
        active = input
        onStart(input)
    end)
    Track(UserInputService.InputChanged:Connect(function(input)
        if not active then return end
        if input == active or (active.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement) then
            onMove(input)
        end
    end))
    Track(UserInputService.InputEnded:Connect(function(input)
        if not active then return end
        if input == active or (active.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseButton1) then
            active = nil
            onEnd()
        end
    end))
end

---------------- ÂM THANH ----------------
local function PlaySfx(name, speed)
    if not Settings.sound then return end
    local def = SFX[name]
    local s = New("Sound", {
        SoundId = def.id,
        PlaybackSpeed = speed or def.speed,
        Volume = def.vol * Settings.volume,
    }, SoundService)
    s:Play()
    Debris:AddItem(s, 3)
end

local function Chime()
    task.spawn(function()
        for _, pitch in ipairs({ 1, 1.26, 1.5 }) do
            PlaySfx("on", pitch)
            task.wait(0.09)
        end
    end)
end

local function PlayAndWait(item, shouldSkip)
    if not Settings.sound then task.wait(0.8) return end
    local made = {}
    local ok, err = pcall(function()
        local audio
        if item.soundId ~= "" then
            audio = New("Sound", { SoundId = item.soundId, Volume = Settings.volume }, SoundService)
            made[1] = audio
        else
            audio = New("AudioTextToSpeech", {
                Text = item.tts, VoiceId = "1", Volume = Settings.volume,
            }, SoundService)
            made[1] = audio
            pcall(function() audio.AutoLocalize = false end)
            made[2] = New("AudioDeviceOutput", {}, SoundService)
            made[3] = New("Wire", { SourceInstance = audio, TargetInstance = made[2] }, SoundService)
        end
        local done = false
        audio.Ended:Connect(function() done = true end)
        audio:Play()
        local start = os.clock()
        while not done and os.clock() - start < 8 and not (shouldSkip and shouldSkip()) do
            task.wait(0.05)
        end
    end)
    if not ok then
        warn("[SHIN] Không phát được giọng đọc: " .. tostring(err))
        task.wait(0.8)
    end
    for _, o in pairs(made) do o:Destroy() end
end

-- Cột sóng âm nhảy khi đang đọc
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
            while box.Visible and gui.Parent do
                for _, bar in ipairs(bars) do
                    Tween(bar, 0.12, { Size = UDim2.fromOffset(4, math.random(4, 18)) })
                end
                task.wait(0.12)
            end
            running = false
        end)
    end
end

---------------- HIỆU ỨNG KÍNH ----------------
local function GlassPanel(panel, radius)
    panel.BackgroundTransparency = 1

    -- 1. quầng sáng tím bên ngoài
    for _, g in ipairs({ { 2, 0.7 }, { 5, 0.85 }, { 11, 0.94 } }) do
        local halo = Clear(panel, 0)
        Corner(halo, radius)
        Stroke(halo, C.accent, g[2], g[1])
    end

    -- 2. thân kính (CanvasGroup để hiệu ứng bên trong bo theo góc)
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

    -- 3. ánh phản chiếu nửa trên
    local sheen = New("Frame", {
        Size = UDim2.fromScale(1, 0.42),
        BackgroundColor3 = C.white,
        ZIndex = 4,
    }, backdrop)
    New("UIGradient", { Transparency = NumberSequence.new(0.9, 1), Rotation = 90 }, sheen)

    -- 4. viền trong mảnh tạo độ dày
    local inner = New("Frame", {
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.new(1, -4, 1, -4),
        BackgroundTransparency = 1,
        ZIndex = 9,
    }, panel)
    Corner(inner, radius - 2)
    Stroke(inner, C.white, 0.91)

    -- 5. viền sáng chạy vòng quanh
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

-- Đốm sáng mềm trôi chậm phía sau kính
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

---------------- THÔNG BÁO ----------------
local toasts = New("Frame", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 0, 12),
    Size = UDim2.fromOffset(220, 240),
    BackgroundTransparency = 1,
    ZIndex = 50,
}, gui)
New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, toasts)
local toastCount = 0

local function Notify(heading, message)
    toastCount = toastCount + 1
    local holder = New("Frame", {
        Size = UDim2.new(1, 0, 0, 48),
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
    local a = Label(card, heading, 13, UDim2.fromOffset(12, 6), UDim2.new(1, -20, 0, 18))
    local b = Label(card, message, 11, UDim2.fromOffset(12, 24), UDim2.new(1, -20, 0, 16),
        C.sub, Enum.Font.GothamMedium)
    a.TextXAlignment = Enum.TextXAlignment.Left
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.TextTruncate = Enum.TextTruncate.AtEnd
    local bar = New("Frame", {
        Position = UDim2.new(0, 12, 1, -4),
        Size = UDim2.new(1, -24, 0, 2),
        BackgroundColor3 = C.pink,
    }, card)
    Tween(bar, 3, { Size = UDim2.fromOffset(0, 2) }, Enum.EasingStyle.Linear)
    Tween(card, 0.4, { Position = UDim2.new() }, Enum.EasingStyle.Back)
    Chime()
    task.delay(3, function()
        Tween(card, 0.25, { Position = UDim2.fromScale(1.2, 0) },
            Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        task.delay(0.26, function() holder:Destroy() end)
    end)
end

---------------- CỬA SỔ CHÍNH ----------------
local W, H = 400, 248

local window = New("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(W, H),
    Active = true,
    Visible = false,
}, gui)
local backdrop, tint, spinTween = GlassPanel(window, 20)

local orbLayer = Clear(backdrop, 2)
Orb(orbLayer, C.accent, 190, UDim2.fromScale(0.05, 0.2), UDim2.fromScale(0.45, 0.85), 9)
Orb(orbLayer, C.pink, 150, UDim2.fromScale(0.95, 0.9), UDim2.fromScale(0.7, 0.2), 11)

local shine = New("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(-0.3, 0.5),
    Size = UDim2.new(0, 64, 2, 0),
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
task.spawn(function()
    while gui.Parent do
        if Settings.shine and window.Visible then
            shine.Position = UDim2.fromScale(-0.3, 0.5)
            Tween(shine, 1.3, { Position = UDim2.fromScale(1.3, 0.5) },
                Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
        end
        task.wait(4.5)
    end
end)

local body = Clear(window, 3)

-- co giãn theo màn hình + hiệu ứng bật mở
local scale = New("UIScale", {}, window)
local pop = New("NumberValue", { Value = 0.6 }, gui)
local fit = 1
local function ApplyScale()
    scale.Scale = fit * pop.Value
end
local function Fit()
    local s = gui.AbsoluteSize
    if s.X > 0 and s.Y > 0 then
        fit = math.clamp(math.min((s.X - 30) / W, (s.Y - 30) / H), 0.5, 1)
    end
    ApplyScale()
end
pop.Changed:Connect(ApplyScale)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit)
Fit()

local isOpen, openToken = false, 0
local function ApplyBlur()
    Tween(blur, 0.3, { Size = (isOpen and Settings.blur) and 12 or 0 })
end
local function SetOpen(open)
    if isOpen == open then return end
    isOpen = open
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
            if mine == openToken then window.Visible = false end
        end)
    end
end

---------------- ĐẦU TRANG + KHUNG ẢNH ----------------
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

local title = Label(header, "SHIN ROBLOX", 23, UDim2.fromOffset(52, 4),
    UDim2.fromOffset(280, 27), C.white, Enum.Font.GothamBlack)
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

local author = Label(header, "tác giả Tấn Vàng dz", 10, UDim2.fromOffset(53, 31),
    UDim2.fromOffset(200, 12), C.sub, Enum.Font.GothamMedium)
author.TextXAlignment = Enum.TextXAlignment.Left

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
    Size = UDim2.new(1, -20, 0, 62),
    BackgroundColor3 = C.black,
    Image = IMAGE,
    ScaleType = Enum.ScaleType.Crop,
}, body)
Corner(banner, 13)
Stroke(banner, C.accent, 0.35, 1.2)
local bannerEq = Equalizer(banner, UDim2.new(1, -10, 1, -8), Vector2.new(1, 1))

---------------- TAB ----------------
local TOP, TAB_H, TAB_GAP = 118, 27, 4

local indicator = New("Frame", {
    Position = UDim2.fromOffset(10, TOP),
    Size = UDim2.fromOffset(104, TAB_H),
    BackgroundColor3 = C.accent,
    BackgroundTransparency = 0.5,
}, body)
Corner(indicator, 9)
Stroke(indicator, C.light, 0.5)

local content = New("Frame", {
    Position = UDim2.fromOffset(121, TOP),
    Size = UDim2.new(1, -129, 0, H - TOP - 8),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
}, body)

local tabs, current = {}, nil

local function SelectTab(tab, silent)
    if current == tab then return end
    current = tab
    if not silent then PlaySfx("tab") end
    Tween(indicator, 0.3, {
        Position = UDim2.fromOffset(10, TOP + (tab.index - 1) * (TAB_H + TAB_GAP)),
    }, Enum.EasingStyle.Back)
    for _, t in ipairs(tabs) do
        t.page.Visible = t == tab
        t.button.TextColor3 = t == tab and C.white or C.sub
    end
    tab.page.Position = UDim2.fromOffset(22, 0)
    Tween(tab.page, 0.28, { Position = UDim2.new() })
end

local function AddTab(name)
    local index = #tabs + 1
    local button = New("TextButton", {
        Position = UDim2.fromOffset(10, TOP + (index - 1) * (TAB_H + TAB_GAP)),
        Size = UDim2.fromOffset(104, TAB_H),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = name,
        TextSize = 12,
        TextColor3 = C.sub,
        ZIndex = 2,
    }, body)
    local page = New("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = false,
    }, content)
    New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    New("UIPadding", {
        PaddingTop = UDim.new(0, 1),
        PaddingLeft = UDim.new(0, 1),
        PaddingBottom = UDim.new(0, 2),
    }, page)
    local tab = { button = button, page = page, index = index, count = 0 }
    tabs[index] = tab
    button.Activated:Connect(function() SelectTab(tab) end)
    return tab
end

---------------- THÀNH PHẦN ----------------
local function Row(tab, height, class)
    tab.count = tab.count + 1
    local row = New(class or "Frame", {
        Size = UDim2.new(1, -8, 0, height),
        BackgroundColor3 = C.white,
        BackgroundTransparency = 0.93,
        LayoutOrder = tab.count,
    }, tab.page)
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
    local row = Row(tab, 32, "TextButton")
    row.BackgroundColor3 = C.accent
    row.BackgroundTransparency = 0.6
    row.ClipsDescendants = true
    Label(row, text, 12, UDim2.new(), UDim2.fromScale(1, 1))
    row.InputBegan:Connect(function(input)
        if IsPress(input) then Ripple(row, input) end
    end)
    row.Activated:Connect(function()
        PlaySfx("tap")
        callback()
    end)
end

local function AddToggle(tab, text, default, callback)
    local row = Row(tab, 32, "TextButton")
    local name = Label(row, text, 12, UDim2.fromOffset(10, 0), UDim2.new(1, -58, 1, 0))
    name.TextXAlignment = Enum.TextXAlignment.Left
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
    local state = default
    local function paint(time)
        Tween(pill, time, { BackgroundColor3 = state and C.accent or C.off })
        Tween(glow, time, { Transparency = state and 0.55 or 1 })
        Tween(knob, time, { Position = UDim2.fromOffset(state and 20 or 2, 2) }, Enum.EasingStyle.Back)
    end
    paint(0)
    row.Activated:Connect(function()
        state = not state
        paint(0.22)
        if callback then callback(state) end
        PlaySfx(state and "on" or "off")
    end)
end

local function AddSlider(tab, text, default, callback)
    local row = Row(tab, 44)
    local name = Label(row, text, 12, UDim2.fromOffset(10, 4), UDim2.new(1, -62, 0, 18))
    name.TextXAlignment = Enum.TextXAlignment.Left
    local number = Label(row, "", 12, UDim2.new(1, -52, 0, 4), UDim2.fromOffset(42, 18), C.light)
    number.TextXAlignment = Enum.TextXAlignment.Right
    local hit = New("TextButton", {
        Position = UDim2.fromOffset(12, 22),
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
        tab.page.ScrollingEnabled = false -- không cuộn trang khi đang kéo thanh
        fromInput(input)
    end, fromInput, function()
        tab.page.ScrollingEnabled = true
        PlaySfx("tap")
    end)
end

local function AddText(tab, text, color)
    local row = Row(tab, 30)
    Label(row, text, 12, UDim2.new(), UDim2.fromScale(1, 1), color)
end

---------------- NỘI DUNG ----------------
local speaking = false
local function Speak()
    if speaking then return end
    if not Settings.sound then
        Notify("Âm thanh đang tắt", "Bật âm thanh để nghe")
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

local main = AddTab("✨ Chính")
local effects = AddTab("🎨 Hiệu ứng")
local audio = AddTab("🔊 Âm thanh")
local info = AddTab("📌 Thông tin")

AddButton(main, "Hiện thông báo thử", function()
    Notify("SHIN ROBLOX", "Thông báo kính hoạt động")
end)
AddToggle(main, "Công tắc mẫu", false, function(v)
    Notify("Công tắc mẫu", v and "Đã bật" or "Đã tắt")
end)
AddButton(main, "Thu gọn về logo", function() SetOpen(false) end)

AddToggle(effects, "Làm mờ cảnh nền", true, function(v)
    Settings.blur = v
    ApplyBlur()
end)
AddToggle(effects, "Đốm sáng trôi", true, function(v) orbLayer.Visible = v end)
AddToggle(effects, "Vệt sáng lướt", true, function(v)
    Settings.shine = v
    shine.Position = UDim2.fromScale(-0.3, 0.5)
end)
AddToggle(effects, "Viền sáng chạy", true, function(v)
    if v then spinTween:Play() else spinTween:Pause() end
end)
AddSlider(effects, "Độ trong của kính", 29, function(v)
    local t = 0.02 + v / 100 * 0.55
    tint.Transparency = NumberSequence.new(t, t + 0.12)
end)

AddToggle(audio, "Âm thanh", true, function(v) Settings.sound = v end)
AddSlider(audio, "Âm lượng", 70, function(v) Settings.volume = v / 100 end)
AddButton(audio, "Nghe lại lời chào", function() task.spawn(Speak) end)

AddText(info, "Tác giả: Tấn Vàng dz", C.light)
AddText(info, "SHIN ROBLOX • Glass UI v2")
AddText(info, "Chạm logo tròn để ẩn / hiện", C.sub)

SelectTab(main, true)

---------------- LOGO TRÒN NỔI ----------------
local logoRoot = New("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0, 44, 0.4, 0),
    Size = UDim2.fromOffset(52, 52),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 20,
}, gui)
local logoScale = New("UIScale", {}, logoRoot)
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

---------------- KÉO THẢ ----------------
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
    function() SetOpen(not isOpen) end,
    function() Tween(logoScale, 0.1, { Scale = 0.88 }) end,
    function() Tween(logoScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)

---------------- INTRO ----------------
local function Intro()
    local skipped = false
    local function isSkipped() return skipped end

    local card = New("TextButton", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(340, 172),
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
        Position = UDim2.new(0.5, 0, 0, 36),
        Size = UDim2.fromOffset(44, 44),
        BackgroundColor3 = C.black,
        Image = IMAGE,
        ScaleType = Enum.ScaleType.Crop,
    }, front)
    Corner(mark)
    local markRing = Stroke(mark, C.white, 0, 2)
    local markGradient = New("UIGradient", { Color = ColorSequence.new(C.pink, C.bg2) }, markRing)
    Loop(markGradient, 1.6, { Rotation = 360 })

    local line = New("Frame", {
        Position = UDim2.fromOffset(0, 64),
        Size = UDim2.new(1, 0, 0, 36),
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
            Size = UDim2.fromOffset(ch == " " and 14 or 26, 36),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBlack,
            Text = ch,
            TextSize = 28,
            TextColor3 = C.text,
            TextTransparency = 1,
            TextStrokeColor3 = C.accent,
            TextStrokeTransparency = 1,
            LayoutOrder = i,
        }, line)
        letters[i] = { label = l, scale = New("UIScale", { Scale = 2 }, l), char = ch }
    end

    local sub = Label(front, "Tác giả: Tấn Vàng dz", 14, UDim2.fromOffset(0, 104),
        UDim2.new(1, 0, 0, 20), C.light)
    sub.TextTransparency = 1
    local eq = Equalizer(front, UDim2.new(0.5, 0, 0, 138), Vector2.new(0.5, 0.5))
    Label(front, "chạm để bỏ qua", 10, UDim2.new(0, 0, 1, -18), UDim2.new(1, 0, 0, 12),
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
            task.wait(0.07)
        end
    end)

    eq(true)
    PlayAndWait(VOICE[1], isSkipped)
    if not skipped then
        task.wait(0.2)
        Tween(sub, 0.3, { TextTransparency = 0 })
        PlayAndWait(VOICE[2], isSkipped)
        task.wait(0.4)
    end
    eq(false)

    Tween(introScale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    Tween(blur, 0.25, { Size = 0 })
    task.wait(0.27)
    card:Destroy()
end

task.spawn(function()
    Intro()
    logoRoot.Visible = true
    SetOpen(true)
    Notify("SHIN ROBLOX", "Đã tải xong giao diện")
    Track(UserInputService.InputBegan:Connect(function(input, processed)
        if not processed and input.KeyCode == Enum.KeyCode.RightControl then
            SetOpen(not isOpen)
        end
    end))
end)
