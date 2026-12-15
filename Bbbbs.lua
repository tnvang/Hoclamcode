local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local env = getgenv and getgenv() or _G

if env.DamageD and env.DamageD.gui then
    pcall(function()
        env.DamageD.gui:Destroy()
    end)
end
if env.DamageD and env.DamageD.conns then
    for _, c in ipairs(env.DamageD.conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
end
if env.DamageD and env.DamageD.charConns then
    for _, c in ipairs(env.DamageD.charConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
end

local D = {
    fileName = "DamageTaken_" .. os.date("%Y%m%d_%H%M%S") .. ".txt",
    buffer = {},
    dirty = false,
    startClock = os.clock(),
    lines = 0,
    totalDamage = 0,
    hitCount = 0,
    maxHit = 0,
    dmgWindow = {},
    sources = {},
    stunCount = 0,
    stunTime = 0,
    stunStart = nil,
    ragdollCount = 0,
    ragdollTime = 0,
    ragdollStart = nil,
    knockCount = 0,
    fallCount = 0,
    slowCount = 0,
    deaths = 0,
    statusCount = 0,
    statusTime = 0,
    statusStart = {},
    statusKind = {},
    ccActive = {},
    attrActive = {},
    recent = {},
    charConns = {},
    conns = {},
    humSet = setmetatable({}, {__mode = "k"}),
    lastSource = "khong ro",
    lastFallDist = 0,
    lastLand = 0,
    lastKnock = 0,
    spawnTime = os.clock(),
    hum = nil
}
env.DamageD = D

local ccWords = {"stun", "freez", "frozen", "paraly", "sleep", "daze", "dizz", "knock", "ragdoll", "rooted", "trap", "immobil"}
local otherWords = {"burn", "poison", "bleed", "slow", "silence", "blind", "curse", "weak", "fear", "charm", "taunt", "debuff"}

local parent
pcall(function()
    parent = gethui and gethui() or game:GetService("CoreGui")
end)
if not parent then
    parent = player:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "DamageTakenGui"
gui.ResetOnSpawn = false
gui.Parent = parent
D.gui = gui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 390, 0, 430)
main.Position = UDim2.new(0, 20, 0.5, -215)
main.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundColor3 = Color3.fromRGB(60, 30, 40)
title.BorderSizePixel = 0
title.Text = "  Damage Taken Log"
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = main
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 8)

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -60, 0, 0)
minBtn.BackgroundTransparency = 1
minBtn.Text = "-"
minBtn.TextColor3 = Color3.new(1, 1, 1)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 18
minBtn.Parent = main

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -30, 0, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Parent = main

local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -30)
body.Position = UDim2.new(0, 0, 0, 30)
body.BackgroundTransparency = 1
body.Parent = main

local stats = Instance.new("TextLabel")
stats.Size = UDim2.new(1, -16, 0, 130)
stats.Position = UDim2.new(0, 8, 0, 6)
stats.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
stats.BorderSizePixel = 0
stats.TextXAlignment = Enum.TextXAlignment.Left
stats.TextYAlignment = Enum.TextYAlignment.Top
stats.TextWrapped = true
stats.TextColor3 = Color3.fromRGB(230, 230, 240)
stats.Font = Enum.Font.Code
stats.TextSize = 12
stats.Text = ""
stats.Parent = body
Instance.new("UICorner", stats).CornerRadius = UDim.new(0, 6)
Instance.new("UIPadding", stats).PaddingLeft = UDim.new(0, 8)

local exportBtn = Instance.new("TextButton")
exportBtn.Size = UDim2.new(0.5, -12, 0, 28)
exportBtn.Position = UDim2.new(0, 8, 0, 142)
exportBtn.BackgroundColor3 = Color3.fromRGB(70, 120, 220)
exportBtn.BorderSizePixel = 0
exportBtn.Text = "Xuat TXT"
exportBtn.TextColor3 = Color3.new(1, 1, 1)
exportBtn.Font = Enum.Font.GothamBold
exportBtn.TextSize = 13
exportBtn.Parent = body
Instance.new("UICorner", exportBtn).CornerRadius = UDim.new(0, 6)

local resetBtn = Instance.new("TextButton")
resetBtn.Size = UDim2.new(0.5, -12, 0, 28)
resetBtn.Position = UDim2.new(0.5, 4, 0, 142)
resetBtn.BackgroundColor3 = Color3.fromRGB(160, 70, 70)
resetBtn.BorderSizePixel = 0
resetBtn.Text = "Reset thong ke"
resetBtn.TextColor3 = Color3.new(1, 1, 1)
resetBtn.Font = Enum.Font.GothamBold
resetBtn.TextSize = 13
resetBtn.Parent = body
Instance.new("UICorner", resetBtn).CornerRadius = UDim.new(0, 6)

local logFrame = Instance.new("ScrollingFrame")
logFrame.Size = UDim2.new(1, -16, 1, -182)
logFrame.Position = UDim2.new(0, 8, 0, 176)
logFrame.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
logFrame.BorderSizePixel = 0
logFrame.ScrollBarThickness = 4
logFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
logFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
logFrame.Parent = body
Instance.new("UICorner", logFrame).CornerRadius = UDim.new(0, 6)

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 2)
layout.Parent = logFrame

local dragging = false
local dragStart
local startPos

table.insert(D.conns, title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end))

table.insert(D.conns, UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end))

local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.new(0, 390, 0, 30) or UDim2.new(0, 390, 0, 430)
end)

closeBtn.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

local function addLine(text, color)
    if not gui.Parent then
        return
    end
    D.lines += 1
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -8, 0, 0)
    label.AutomaticSize = Enum.AutomaticSize.Y
    label.BackgroundTransparency = 1
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextWrapped = true
    label.TextColor3 = color or Color3.fromRGB(220, 220, 230)
    label.Font = Enum.Font.Code
    label.TextSize = 12
    label.Text = text
    label.LayoutOrder = D.lines
    label.Parent = logFrame
    if D.lines > 150 then
        local first = logFrame:FindFirstChildWhichIsA("TextLabel")
        if first then
            first:Destroy()
        end
    end
    logFrame.CanvasPosition = Vector2.new(0, logFrame.AbsoluteCanvasSize.Y)
end

local function stamp()
    return os.date("[%H:%M:%S]")
end

local function formatTime(seconds)
    seconds = math.floor(seconds)
    return string.format("%02d:%02d:%02d", seconds // 3600, (seconds % 3600) // 60, seconds % 60)
end

local function vecStr(v)
    return string.format("%.1f, %.1f, %.1f", v.X, v.Y, v.Z)
end

local function save(text, color)
    table.insert(D.buffer, text)
    D.dirty = true
    addLine(text, color)
end

local function event(text, color)
    save(stamp() .. " +" .. formatTime(os.clock() - D.startClock) .. " " .. text, color)
end

local function truthy(v)
    return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v ~= "false"
end

local function classify(name)
    local n = tostring(name):lower()
    for _, w in ipairs(ccWords) do
        if n:find(w, 1, true) then
            return "cc"
        end
    end
    for _, w in ipairs(otherWords) do
        if n:find(w, 1, true) then
            return "debuff"
        end
    end
    return nil
end

local function setStatus(key, active, kind, src)
    local now = os.clock()
    if active and not D.statusStart[key] then
        D.statusStart[key] = now
        D.statusKind[key] = kind
        if kind == "cc" then
            D.ccActive[key] = true
        end
        D.statusCount += 1
        event("HIEU UNG [" .. kind .. "] " .. key .. " BAT DAU (" .. src .. ")", Color3.fromRGB(255, 170, 80))
    elseif not active and D.statusStart[key] then
        local dur = now - D.statusStart[key]
        D.statusTime += dur
        D.statusStart[key] = nil
        D.ccActive[key] = nil
        event("HIEU UNG [" .. tostring(D.statusKind[key]) .. "] " .. key .. " KET THUC sau " .. string.format("%.2f", dur) .. "s", Color3.fromRGB(180, 200, 140))
    end
end

D.addLine = addLine
D.stamp = stamp
D.formatTime = formatTime
D.vecStr = vecStr
D.save = save
D.event = event
D.truthy = truthy
D.classify = classify
D.setStatus = setStatus

local function sortedSources()
    local list = {}
    for name, s in pairs(D.sources) do
        table.insert(list, {name = name, count = s.count, total = s.total})
    end
    table.sort(list, function(a, b)
        return a.total > b.total
    end)
    return list
end

local function summaryText()
    local out = {}
    local function add(s)
        table.insert(out, s)
    end
    add("=== TONG KET NHAN SAT THUONG / HIEU UNG ===")
    add("PlaceId: " .. game.PlaceId)
    add("Thoi gian xuat: " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("Thoi gian chay: " .. formatTime(os.clock() - D.startClock))
    add("Tong sat thuong nhan: " .. string.format("%.1f", D.totalDamage))
    add("So lan bi dan: " .. D.hitCount)
    add("Sat thuong cao nhat 1 lan: " .. string.format("%.1f", D.maxHit))
    add("Sat thuong TB moi lan: " .. string.format("%.1f", D.hitCount > 0 and D.totalDamage / D.hitCount or 0))
    add("Choang: " .. D.stunCount .. " lan, tong " .. string.format("%.2f", D.stunTime) .. "s")
    add("Nga/ragdoll: " .. D.ragdollCount .. " lan, tong " .. string.format("%.2f", D.ragdollTime) .. "s")
    add("Bi day/hat: " .. D.knockCount)
    add("Te nga gay sat thuong: " .. D.fallCount)
    add("Bi lam cham: " .. D.slowCount)
    add("Hieu ung: " .. D.statusCount .. " lan, tong " .. string.format("%.2f", D.statusTime) .. "s")
    add("So lan chet: " .. D.deaths)
    add("")
    add("--- NGUON GAY SAT THUONG ---")
    for _, e in ipairs(sortedSources()) do
        add(e.name .. ": " .. e.count .. " lan, tong " .. string.format("%.1f", e.total))
    end
    add("")
    add("=== LOG QUA TRINH ===")
    for _, l in ipairs(D.buffer) do
        add(l)
    end
    return table.concat(out, "\n")
end

exportBtn.MouseButton1Click:Connect(function()
    local name = "DamageTakenExport_" .. os.date("%Y%m%d_%H%M%S") .. ".txt"
    local ok = pcall(function()
        writefile(name, summaryText())
    end)
    exportBtn.Text = ok and ("Da xuat: " .. name) or "Xuat that bai"
    if ok then
        addLine(stamp() .. " DA XUAT FILE: " .. name, Color3.fromRGB(120, 255, 150))
    end
    task.delay(2.5, function()
        exportBtn.Text = "Xuat TXT"
    end)
end)

resetBtn.MouseButton1Click:Connect(function()
    D.totalDamage = 0
    D.hitCount = 0
    D.maxHit = 0
    D.dmgWindow = {}
    D.sources = {}
    D.stunCount = 0
    D.stunTime = 0
    D.ragdollCount = 0
    D.ragdollTime = 0
    D.knockCount = 0
    D.fallCount = 0
    D.slowCount = 0
    D.deaths = 0
    D.statusCount = 0
    D.statusTime = 0
    D.startClock = os.clock()
    event("DA RESET THONG KE", Color3.fromRGB(255, 255, 255))
end)

task.spawn(function()
    local acc = 0
    while gui.Parent do
        local now = os.clock()
        while D.dmgWindow[1] and now - D.dmgWindow[1].t > 5 do
            table.remove(D.dmgWindow, 1)
        end
        local recentDamage = 0
        for _, e in ipairs(D.dmgWindow) do
            recentDamage += e.d
        end
        local list = sortedSources()
        local top = {}
        for i = 1, math.min(3, #list) do
            table.insert(top, list[i].name .. " x" .. list[i].count .. " (" .. string.format("%.0f", list[i].total) .. ")")
        end
        local active = {}
        for k in pairs(D.statusStart) do
            table.insert(active, k)
        end
        local hum = D.hum
        stats.Text = "Thoi gian: " .. formatTime(now - D.startClock)
            .. " | Mau: " .. (hum and hum.Parent and string.format("%.0f/%.0f", hum.Health, hum.MaxHealth) or "-")
            .. "\nTong ST nhan: " .. string.format("%.1f", D.totalDamage) .. " | Lan: " .. D.hitCount .. " | Cao nhat: " .. string.format("%.1f", D.maxHit)
            .. "\nST 5s gan nhat: " .. string.format("%.1f", recentDamage) .. " (" .. string.format("%.1f", recentDamage / 5) .. "/s)"
            .. "\nChoang: " .. D.stunCount .. " lan, " .. string.format("%.1f", D.stunTime + (D.stunStart and now - D.stunStart or 0)) .. "s | " .. (D.stunStart and "DANG CHOANG" or "binh thuong")
            .. "\nNga: " .. D.ragdollCount .. " (" .. string.format("%.1f", D.ragdollTime) .. "s) | Bi day: " .. D.knockCount .. " | Te nga: " .. D.fallCount .. " | Cham: " .. D.slowCount
            .. "\nHieu ung dang co: " .. (#active > 0 and table.concat(active, ", ") or "khong")
            .. "\nTop nguon: " .. (#top > 0 and table.concat(top, ", ") or "chua co")
        acc += 0.1
        if acc >= 1 then
            acc = 0
            if D.dirty then
                D.dirty = false
                pcall(function()
                    writefile(D.fileName, table.concat(D.buffer, "\n"))
                end)
            end
        end
        task.wait(0.1)
    end
end)

event("PHAN 1 SAN SANG - " .. game.PlaceId, Color3.fromRGB(255, 255, 255))
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local env = getgenv and getgenv() or _G
local D = env.DamageD

if not D or not D.gui or not D.gui.Parent then
    warn("Hay chay Phan 1 truoc")
    return
end

local event = D.event
local vecStr = D.vecStr
local truthy = D.truthy
local classify = D.classify
local setStatus = D.setStatus

local hum = nil
local root = nil
local char = nil
local lastV = nil
local lastWalk = nil
local fallMaxY = nil

local badStates = {
    [Enum.HumanoidStateType.Ragdoll] = true,
    [Enum.HumanoidStateType.FallingDown] = true,
    [Enum.HumanoidStateType.Physics] = true,
    [Enum.HumanoidStateType.PlatformStanding] = true
}

local moverClasses = {
    BodyVelocity = true,
    BodyForce = true,
    BodyPosition = true,
    BodyGyro = true,
    BodyAngularVelocity = true,
    LinearVelocity = true,
    VectorForce = true,
    AlignPosition = true
}

local function stateName(s)
    return (tostring(s):gsub("Enum.HumanoidStateType.", ""))
end

for _, obj in ipairs(workspace:GetDescendants()) do
    if obj:IsA("Humanoid") then
        D.humSet[obj] = true
    end
end

table.insert(D.conns, workspace.DescendantAdded:Connect(function(obj)
    if obj:IsA("Humanoid") then
        D.humSet[obj] = true
    elseif obj:IsA("BasePart") then
        task.defer(function()
            if not root or not obj.Parent or (char and obj:IsDescendantOf(char)) then
                return
            end
            local d = (obj.Position - root.Position).Magnitude
            if d > 30 then
                return
            end
            table.insert(D.recent, {name = obj.Name, t = os.clock(), dist = d})
            while #D.recent > 40 do
                table.remove(D.recent, 1)
            end
        end)
    end
end))

local function onDamage(diff, health)
    local now = os.clock()
    D.totalDamage += diff
    D.hitCount += 1
    if diff > D.maxHit then
        D.maxHit = diff
    end
    table.insert(D.dmgWindow, {t = now, d = diff})

    local nearby = {}
    if root then
        for h in pairs(D.humSet) do
            if h ~= hum and h.Parent and not (char and h:IsDescendantOf(char)) then
                local r = h.Parent:FindFirstChild("HumanoidRootPart")
                if r then
                    local d = (r.Position - root.Position).Magnitude
                    if d <= 40 then
                        table.insert(nearby, {name = h.Parent.Name, dist = d})
                    end
                end
            end
        end
        table.sort(nearby, function(a, b)
            return a.dist < b.dist
        end)
    end

    local objs = {}
    for i = #D.recent, 1, -1 do
        local e = D.recent[i]
        if now - e.t <= 0.6 and #objs < 3 then
            table.insert(objs, e.name .. " (" .. string.format("%.2f", now - e.t) .. "s truoc, " .. string.format("%.0f", e.dist) .. " studs)")
        end
    end

    local creatorName
    local tag = hum and hum:FindFirstChild("creator")
    if tag and typeof(tag.Value) == "Instance" then
        creatorName = tag.Value.Name
    end

    local fell = D.lastFallDist >= 10 and now - D.lastLand < 0.5
    local lastPart = D.recent[#D.recent]
    local label = creatorName or (fell and "te nga") or (nearby[1] and nearby[1].name) or (lastPart and now - lastPart.t <= 0.6 and lastPart.name) or "khong ro"
    D.lastSource = label
    local s = D.sources[label] or {count = 0, total = 0}
    s.count += 1
    s.total += diff
    D.sources[label] = s
    if fell then
        D.fallCount += 1
    end

    local parts = {"NHAN ST " .. string.format("%.1f", diff)}
    if creatorName then
        table.insert(parts, "creator: " .. creatorName)
    end
    if fell then
        table.insert(parts, "te nga " .. string.format("%.0f", D.lastFallDist) .. " studs")
    end
    if #nearby > 0 then
        local n = {}
        for i = 1, math.min(3, #nearby) do
            table.insert(n, nearby[i].name .. " " .. string.format("%.0f", nearby[i].dist) .. "m")
        end
        table.insert(parts, "gan: " .. table.concat(n, ", "))
    end
    if #objs > 0 then
        table.insert(parts, "vat the: " .. table.concat(objs, ", "))
    end
    table.insert(parts, "mau " .. string.format("%.0f", health) .. "/" .. string.format("%.0f", hum.MaxHealth))
    event(table.concat(parts, " | "), Color3.fromRGB(255, 110, 110))
end

local function clearCharConns()
    for _, c in ipairs(D.charConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    D.charConns = {}
end

local function watchInstance(obj)
    local kind = classify(obj.Name)
    if kind then
        local active = true
        if obj:IsA("ValueBase") then
            active = truthy(obj.Value)
            table.insert(D.charConns, obj:GetPropertyChangedSignal("Value"):Connect(function()
                setStatus(obj.Name, truthy(obj.Value), kind, "Value")
            end))
        end
        setStatus(obj.Name, active, kind, obj.ClassName)
        table.insert(D.charConns, obj.AncestryChanged:Connect(function(_, p)
            if not p then
                setStatus(obj.Name, false, kind, "bi xoa")
            end
        end))
    end
    if moverClasses[obj.ClassName] then
        D.knockCount += 1
        local detail = ""
        pcall(function()
            if obj:IsA("BodyVelocity") then
                detail = " v=" .. vecStr(obj.Velocity)
            elseif obj:IsA("LinearVelocity") then
                detail = " v=" .. vecStr(obj.VectorVelocity)
            elseif obj:IsA("BodyForce") then
                detail = " f=" .. vecStr(obj.Force)
            end
        end)
        event("LUC TAC DONG: " .. obj.ClassName .. " " .. obj.Name .. detail, Color3.fromRGB(255, 150, 200))
    end
end

local function bindCharacter(c)
    clearCharConns()
    for key in pairs(D.statusStart) do
        setStatus(key, false, "cc", "doi nhan vat")
    end
    if D.stunStart then
        D.stunTime += os.clock() - D.stunStart
        D.stunStart = nil
    end
    if D.ragdollStart then
        D.ragdollTime += os.clock() - D.ragdollStart
        D.ragdollStart = nil
    end
    char = c
    hum = c:WaitForChild("Humanoid", 10)
    root = c:WaitForChild("HumanoidRootPart", 10)
    D.hum = hum
    if not hum or not root then
        return
    end
    D.spawnTime = os.clock()
    lastV = nil
    lastWalk = hum.WalkSpeed
    fallMaxY = nil
    D.lastFallDist = 0
    local lastHealth = hum.Health
    event("NHAN VAT SAN SANG | mau " .. string.format("%.0f", hum.Health) .. "/" .. string.format("%.0f", hum.MaxHealth) .. " | toc do " .. string.format("%.1f", hum.WalkSpeed), Color3.fromRGB(255, 255, 255))

    table.insert(D.charConns, hum.HealthChanged:Connect(function(h)
        local diff = lastHealth - h
        lastHealth = h
        if diff > 0.01 then
            onDamage(diff, h)
        end
    end))

    table.insert(D.charConns, hum.StateChanged:Connect(function(old, new)
        local now = os.clock()
        if new == Enum.HumanoidStateType.Landed then
            local y = root.Position.Y
            local dist = (fallMaxY or y) - y
            fallMaxY = nil
            D.lastFallDist = dist
            D.lastLand = now
            if dist >= 10 then
                event("TIEP DAT: roi " .. string.format("%.0f", dist) .. " studs", Color3.fromRGB(255, 200, 120))
            end
        end
        if badStates[new] and not D.ragdollStart then
            D.ragdollStart = now
            D.ragdollCount += 1
            event("NGA/NGAT: state " .. stateName(new), Color3.fromRGB(255, 130, 200))
        elseif D.ragdollStart and not badStates[new] then
            local dur = now - D.ragdollStart
            D.ragdollTime += dur
            D.ragdollStart = nil
            event("DUNG DAY sau " .. string.format("%.2f", dur) .. "s (state " .. stateName(new) .. ")", Color3.fromRGB(180, 220, 160))
        end
    end))

    table.insert(D.charConns, hum.Died:Connect(function()
        D.deaths += 1
        event("CHET | nguon cuoi: " .. D.lastSource .. " | tong ST nhan: " .. string.format("%.1f", D.totalDamage), Color3.fromRGB(255, 60, 60))
    end))

    table.insert(D.charConns, c.DescendantAdded:Connect(watchInstance))
    for _, d in ipairs(c:GetDescendants()) do
        if classify(d.Name) then
            watchInstance(d)
        end
    end
end

table.insert(D.conns, RunService.Heartbeat:Connect(function()
    if not hum or not root or hum.Health <= 0 or not root.Parent then
        return
    end
    local now = os.clock()
    local state = hum:GetState()
    if state == Enum.HumanoidStateType.Freefall then
        local y = root.Position.Y
        fallMaxY = fallMaxY and math.max(fallMaxY, y) or y
    end
    local v = root.AssemblyLinearVelocity
    if lastV then
        local dvH = Vector3.new(v.X - lastV.X, 0, v.Z - lastV.Z).Magnitude
        local dvV = v.Y - lastV.Y
        if (dvH > 45 or dvV > 80) and state ~= Enum.HumanoidStateType.Jumping and now - D.lastKnock > 0.4 and now - D.lastLand > 0.15 and now - D.spawnTime > 1 then
            D.lastKnock = now
            D.knockCount += 1
            event("BI DAY/HAT: doi van toc " .. string.format("%.0f", math.max(dvH, dvV)) .. " | van toc " .. vecStr(v), Color3.fromRGB(255, 150, 200))
        end
    end
    lastV = v
end))

task.spawn(function()
    while D.gui and D.gui.Parent do
        local now = os.clock()
        if hum and root and hum.Parent then
            local reasons = {}
            if now - D.spawnTime > 1 and hum.Health > 0 then
                if hum.PlatformStand then
                    table.insert(reasons, "PlatformStand")
                end
                if hum.WalkSpeed < 1 and not hum.Sit then
                    table.insert(reasons, "WalkSpeed=0")
                end
                if root.Anchored then
                    table.insert(reasons, "Anchored")
                end
                for k in pairs(D.ccActive) do
                    table.insert(reasons, "status:" .. k)
                end
            end
            if #reasons > 0 and not D.stunStart then
                D.stunStart = now
                D.stunCount += 1
                event("CHOANG BAT DAU: " .. table.concat(reasons, ", "), Color3.fromRGB(255, 220, 80))
            elseif #reasons == 0 and D.stunStart then
                local dur = now - D.stunStart
                D.stunTime += dur
                D.stunStart = nil
                event("CHOANG KET THUC sau " .. string.format("%.2f", dur) .. "s", Color3.fromRGB(180, 220, 140))
            end

            if lastWalk and hum.WalkSpeed > 0.5 and hum.WalkSpeed < lastWalk * 0.8 then
                D.slowCount += 1
                event("BI CHAM: toc do " .. string.format("%.1f", lastWalk) .. " -> " .. string.format("%.1f", hum.WalkSpeed), Color3.fromRGB(255, 190, 120))
            end
            lastWalk = hum.WalkSpeed

            local seen = {}
            for _, owner in ipairs({char, hum}) do
                for k, val in pairs(owner:GetAttributes()) do
                    local kind = classify(k)
                    if kind then
                        seen[k] = true
                        D.attrActive[k] = true
                        setStatus(k, truthy(val), kind, "Attribute")
                    end
                end
            end
            for k in pairs(D.attrActive) do
                if not seen[k] then
                    D.attrActive[k] = nil
                    setStatus(k, false, "cc", "Attribute mat")
                end
            end
        end
        task.wait(0.1)
    end
end)

table.insert(D.conns, player.CharacterAdded:Connect(function(c)
    task.spawn(bindCharacter, c)
end))

event("PHAN 2 DA CHAY: theo doi sat thuong, choang, nga, day, hieu ung", Color3.fromRGB(255, 255, 255))
if player.Character then
    task.spawn(bindCharacter, player.Character)
end
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local env = getgenv and getgenv() or _G
local player = Players.LocalPlayer
local D = env.DamageD

if not D or not D.gui or not D.gui.Parent then
    warn("Hay chay Phan 1 va Phan 2 truoc")
    return
end

if env.Context10 then
    if env.Context10.gui then
        pcall(function()
            env.Context10.gui:Destroy()
        end)
    end
    for _, list in ipairs({env.Context10.conns or {}, env.Context10.charConns or {}, env.Context10.uiConns or {}}) do
        for _, c in ipairs(list) do
            pcall(function()
                c:Disconnect()
            end)
        end
    end
end

local C = {
    conns = {},
    charConns = {},
    uiConns = {},
    actions = {},
    posRing = {},
    hum = nil,
    root = nil,
    currentToolName = nil
}
env.Context10 = C

local actions = C.actions
local posRing = C.posRing
local lastByKey = {}
local downAt = {}
local hum = nil
local root = nil
local lastSample = nil

local function record(kind, text, key, window)
    local now = os.clock()
    if key then
        local e = lastByKey[key]
        if e and now - e.t2 < (window or 0.3) then
            e.n += 1
            e.t2 = now
            return
        end
    end
    local entry = {t = now, t2 = now, kind = kind, text = text, n = 1}
    if key then
        lastByKey[key] = entry
    end
    table.insert(actions, entry)
    while #actions > 800 do
        table.remove(actions, 1)
    end
    while actions[1] and now - actions[1].t > 25 do
        table.remove(actions, 1)
    end
end
C.record = record

local function vecStr(v)
    return string.format("%.1f, %.1f, %.1f", v.X, v.Y, v.Z)
end

local function summarizeArgs(packed)
    local out = {}
    for i = 1, math.min(packed.n, 3) do
        local v = packed[i]
        local tv = typeof(v)
        if tv == "string" then
            table.insert(out, '"' .. v:sub(1, 20) .. '"')
        elseif tv == "number" then
            table.insert(out, string.format("%.2f", v))
        elseif tv == "boolean" then
            table.insert(out, tostring(v))
        elseif tv == "Vector3" then
            table.insert(out, vecStr(v))
        elseif tv == "CFrame" then
            table.insert(out, vecStr(v.Position) .. " CF")
        elseif tv == "Instance" then
            table.insert(out, v.Name)
        elseif tv == "nil" then
            table.insert(out, "nil")
        else
            table.insert(out, tv)
        end
    end
    if packed.n > 3 then
        table.insert(out, "+" .. (packed.n - 3))
    end
    return table.concat(out, ", ")
end

env.Context10Remote = function(self, method, packed)
    pcall(function()
        if typeof(self) ~= "Instance" then
            return
        end
        local name = (self.Parent and (self.Parent.Name .. ".") or "") .. self.Name
        record("REMOTE", method .. " " .. name .. " (" .. summarizeArgs(packed) .. ")", "remote:" .. name, 0.5)
    end)
end

if not env.Context10HookInstalled then
    env.Context10HookInstalled = pcall(function()
        if not (hookmetamethod and getnamecallmethod) then
            error("khong ho tro")
        end
        local old
        local function wrapper(self, ...)
            local method = getnamecallmethod()
            if (method == "FireServer" or method == "InvokeServer") and not (checkcaller and checkcaller()) then
                local rec = env.Context10Remote
                if rec then
                    task.defer(rec, self, method, table.pack(...))
                end
            end
            return old(self, ...)
        end
        old = hookmetamethod(game, "__namecall", newcclosure and newcclosure(wrapper) or wrapper)
    end)
end

local function guiAt(pos, fallback)
    local pg = player:FindFirstChild("PlayerGui")
    if not pg then
        return nil
    end
    local ok, list = pcall(function()
        return pg:GetGuiObjectsAtPosition(pos.X, pos.Y)
    end)
    if not ok or not list then
        return nil
    end
    local names = {}
    for _, o in ipairs(list) do
        if o:IsA("GuiButton") then
            table.insert(names, o.Name .. "<" .. (o.Parent and o.Parent.Name or "?") .. ">")
            if #names >= 2 then
                break
            end
        end
    end
    if #names == 0 and fallback and list[1] then
        table.insert(names, list[1].Name)
    end
    if #names == 0 then
        return nil
    end
    return table.concat(names, ", ")
end

local mouseNames = {
    [Enum.UserInputType.MouseButton1] = "Chuot trai",
    [Enum.UserInputType.MouseButton2] = "Chuot phai",
    [Enum.UserInputType.MouseButton3] = "Chuot giua"
}

table.insert(C.conns, UIS.InputBegan:Connect(function(input, processed)
    if UIS:GetFocusedTextBox() then
        return
    end
    local now = os.clock()
    local t = input.UserInputType
    if t == Enum.UserInputType.Keyboard then
        local key = input.KeyCode.Name
        downAt[key] = now
        record("PHIM", "Phim " .. key .. " xuong" .. (processed and " (UI/game xu ly)" or ""), "k:" .. key, 0.15)
    elseif t == Enum.UserInputType.Gamepad1 then
        local key = input.KeyCode.Name
        downAt[key] = now
        record("PHIM", "Tay cam " .. key .. " xuong", "g:" .. key, 0.15)
    elseif mouseNames[t] then
        local name = mouseNames[t]
        downAt[name] = now
        local g = guiAt(input.Position, false)
        if g then
            record("NUT", "Bam nut: " .. g .. " (" .. name .. ")", "n:" .. g, 0.2)
        else
            local text = name .. " xuong"
            pcall(function()
                local target = player:GetMouse().Target
                if target then
                    text = text .. " -> " .. target.Name
                end
            end)
            record("CHUOT", text, "m:" .. text, 0.15)
        end
    elseif t == Enum.UserInputType.Touch then
        local g = guiAt(input.Position, true)
        if g then
            record("NUT", "Cham nut/UI: " .. g, "n:" .. g, 0.2)
        else
            record("CHAM", string.format("Cham man hinh (%.0f, %.0f)", input.Position.X, input.Position.Y))
        end
    end
end))

table.insert(C.conns, UIS.InputEnded:Connect(function(input)
    local now = os.clock()
    local t = input.UserInputType
    local name
    if t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Gamepad1 then
        name = input.KeyCode.Name
    elseif mouseNames[t] then
        name = mouseNames[t]
    end
    if name and downAt[name] then
        local hold = now - downAt[name]
        downAt[name] = nil
        if hold >= 0.3 then
            record("PHIM", name .. " nha (giu " .. string.format("%.2f", hold) .. "s)")
        end
    end
end))

local function clearCharConns()
    for _, c in ipairs(C.charConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    C.charConns = {}
end

local function bindTool(tool, announce)
    C.currentToolName = tool.Name
    record("VU KHI", (announce and "Cam vu khi: " or "Dang cam vu khi: ") .. tool.Name)
    table.insert(C.charConns, tool.Activated:Connect(function()
        record("VU KHI", "Dung vu khi (Activated): " .. tool.Name, "act:" .. tool.Name, 0.2)
    end))
end

local function hookAnimator(animator)
    table.insert(C.charConns, animator.AnimationPlayed:Connect(function(track)
        local pr = track.Priority
        if pr == Enum.AnimationPriority.Core or pr == Enum.AnimationPriority.Idle or pr == Enum.AnimationPriority.Movement then
            return
        end
        local id = ""
        pcall(function()
            id = (tostring(track.Animation.AnimationId):gsub("rbxassetid://", ""))
        end)
        local prName = (tostring(pr):gsub("Enum.AnimationPriority.", ""))
        record("ANIM", "Skill/anim: " .. track.Name .. " (id " .. id .. ", " .. prName .. ", dai " .. string.format("%.2f", track.Length) .. "s)", "a:" .. track.Name, 0.2)
    end))
end

local watchedStates = {
    [Enum.HumanoidStateType.Jumping] = "NHAY",
    [Enum.HumanoidStateType.Freefall] = "TRANG THAI",
    [Enum.HumanoidStateType.Landed] = "TRANG THAI",
    [Enum.HumanoidStateType.Climbing] = "TRANG THAI",
    [Enum.HumanoidStateType.Swimming] = "TRANG THAI",
    [Enum.HumanoidStateType.Seated] = "TRANG THAI",
    [Enum.HumanoidStateType.FallingDown] = "TRANG THAI",
    [Enum.HumanoidStateType.Ragdoll] = "TRANG THAI",
    [Enum.HumanoidStateType.PlatformStanding] = "TRANG THAI",
    [Enum.HumanoidStateType.Physics] = "TRANG THAI",
    [Enum.HumanoidStateType.GettingUp] = "TRANG THAI",
    [Enum.HumanoidStateType.Flying] = "TRANG THAI",
    [Enum.HumanoidStateType.Dead] = "TRANG THAI"
}

local function bindCharacter(c)
    clearCharConns()
    hum = c:WaitForChild("Humanoid", 10)
    root = c:WaitForChild("HumanoidRootPart", 10)
    C.hum = hum
    C.root = root
    lastSample = nil
    C.currentToolName = nil
    if not hum or not root then
        return
    end

    local moving = false
    table.insert(C.charConns, hum.Running:Connect(function(speed)
        local m = speed > 0.5
        if m ~= moving then
            moving = m
            record("DI CHUYEN", m and ("Bat dau chay/di (toc do " .. string.format("%.1f", speed) .. ")") or "Dung lai")
        end
    end))

    table.insert(C.charConns, hum.StateChanged:Connect(function(old, new)
        local kind = watchedStates[new]
        if kind then
            record(kind, "State: " .. (tostring(new):gsub("Enum.HumanoidStateType.", "")))
        end
    end))

    local lastWS = hum.WalkSpeed
    table.insert(C.charConns, hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        local ws = hum.WalkSpeed
        record("DI CHUYEN", "Toc do chay: " .. string.format("%.1f", lastWS) .. " -> " .. string.format("%.1f", ws), "ws", 0.2)
        lastWS = ws
    end))

    local lastHealth = hum.Health
    table.insert(C.charConns, hum.HealthChanged:Connect(function(h)
        local diff = h - lastHealth
        lastHealth = h
        if diff >= 5 then
            record("MAU", "Hoi mau +" .. string.format("%.0f", diff), "heal", 0.5)
        end
    end))

    local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
    if animator then
        hookAnimator(animator)
    end

    table.insert(C.charConns, c.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then
            bindTool(child, true)
        end
    end))
    table.insert(C.charConns, c.ChildRemoved:Connect(function(child)
        if child:IsA("Tool") then
            record("VU KHI", "Bo vu khi: " .. child.Name)
            if C.currentToolName == child.Name then
                C.currentToolName = nil
            end
        end
    end))
    for _, child in ipairs(c:GetChildren()) do
        if child:IsA("Tool") then
            bindTool(child, false)
        end
    end
end

task.spawn(function()
    local tick = 0
    while env.Context10 == C do
        local now = os.clock()
        if root and root.Parent and hum and hum.Health > 0 then
            local pos = root.Position
            table.insert(posRing, {t = now, pos = pos})
            while posRing[1] and now - posRing[1].t > 25 do
                table.remove(posRing, 1)
            end
            if lastSample then
                local seg = (pos - lastSample.pos).Magnitude
                local dt = now - lastSample.t
                local horiz = Vector3.new(pos.X - lastSample.pos.X, 0, pos.Z - lastSample.pos.Z).Magnitude
                if seg >= 60 then
                    record("DI CHUYEN", "Dich chuyen tuc thoi " .. string.format("%.0f", seg) .. " studs")
                elseif dt > 0 and horiz / dt > math.max(45, hum.WalkSpeed * 2.5) then
                    record("DI CHUYEN", "Toc do cao " .. string.format("%.0f", horiz / dt) .. " studs/s (lao/dash?)", "fast", 0.6)
                end
            end
            lastSample = {t = now, pos = pos}
        end
        tick += 1
        if tick % 25 == 0 then
            for k, e in pairs(lastByKey) do
                if now - e.t2 > 5 then
                    lastByKey[k] = nil
                end
            end
        end
        task.wait(0.2)
    end
end)

table.insert(C.conns, player.CharacterAdded:Connect(function(c)
    task.spawn(bindCharacter, c)
end))

if player.Character then
    task.spawn(bindCharacter, player.Character)
end

D.addLine(D.stamp() .. " PHAN 3A DA CHAY: ghi hanh dong (chay 3B de hien bang)", Color3.fromRGB(255, 255, 255))
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local env = getgenv and getgenv() or _G
local player = Players.LocalPlayer
local D = env.DamageD
local C = env.Context10

if not D or not D.gui or not D.gui.Parent then
    warn("Hay chay Phan 1 va Phan 2 truoc")
    return
end
if not C or not C.record then
    warn("Hay chay Phan 3A truoc")
    return
end

if C.gui then
    pcall(function()
        C.gui:Destroy()
    end)
end
for _, c in ipairs(C.uiConns) do
    pcall(function()
        c:Disconnect()
    end)
end
C.uiConns = {}

local record = C.record
local snapshots = C.snapshots or {}
C.snapshots = snapshots
local pending = nil
local lastSnap = 0
local autoOn = true
local shown = 0

local function buildSnapshot(t0, tEnd, reasons, label)
    local from = t0 - 10
    local sel = {}
    local counts = {}
    for _, e in ipairs(C.actions) do
        if e.t >= from and e.t <= tEnd then
            table.insert(sel, e)
            counts[e.kind] = (counts[e.kind] or 0) + e.n
        end
    end
    local dist = 0
    local maxSpeed = 0
    local tele = 0
    local prev = nil
    for _, s in ipairs(C.posRing) do
        if s.t >= from and s.t <= tEnd then
            if prev then
                local seg = (s.pos - prev.pos).Magnitude
                local dt = s.t - prev.t
                if seg >= 60 then
                    tele += 1
                else
                    dist += seg
                    if dt > 0 and seg / dt > maxSpeed then
                        maxSpeed = seg / dt
                    end
                end
            end
            prev = s
        end
    end
    local lines = {}
    table.insert(lines, "===== BOI CANH 10s " .. label .. " | " .. os.date("%Y-%m-%d %H:%M:%S") .. " =====")
    table.insert(lines, "Nguyen nhan: " .. table.concat(reasons, " ; "))
    table.insert(lines, string.format("Tom tat: phim %d | chuot %d | cham %d | nut GUI %d | anim/skill %d | remote %d | nhay %d | di chuyen %.0f studs (max %.0f/s) | dich chuyen %d | vu khi: %s", counts["PHIM"] or 0, counts["CHUOT"] or 0, counts["CHAM"] or 0, counts["NUT"] or 0, counts["ANIM"] or 0, counts["REMOTE"] or 0, counts["NHAY"] or 0, dist, maxSpeed, tele, C.currentToolName or "khong"))
    table.insert(lines, "Dong thoi gian (0s = luc xay ra su kien):")
    local startIdx = math.max(1, #sel - 119)
    if startIdx > 1 then
        table.insert(lines, "(bo bot " .. (startIdx - 1) .. " dong cu)")
    end
    for i = startIdx, #sel do
        local e = sel[i]
        table.insert(lines, string.format("%+7.2fs [%s] %s%s", e.t - t0, e.kind, e.text, e.n > 1 and (" x" .. e.n) or ""))
    end
    return lines
end

local parentGui
pcall(function()
    parentGui = gethui and gethui() or game:GetService("CoreGui")
end)
if not parentGui then
    parentGui = player:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "Context10Gui"
gui.ResetOnSpawn = false
gui.Parent = parentGui
C.gui = gui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 380, 0, 340)
main.Position = UDim2.new(0, 420, 0.5, -170)
main.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundColor3 = Color3.fromRGB(30, 50, 70)
title.BorderSizePixel = 0
title.Text = "  Boi canh 10s"
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = main
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 8)

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -60, 0, 0)
minBtn.BackgroundTransparency = 1
minBtn.Text = "-"
minBtn.TextColor3 = Color3.new(1, 1, 1)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 18
minBtn.Parent = main

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -30, 0, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Parent = main

local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -30)
body.Position = UDim2.new(0, 0, 0, 30)
body.BackgroundTransparency = 1
body.Parent = main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 20)
status.Position = UDim2.new(0, 8, 0, 4)
status.BackgroundTransparency = 1
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = Color3.fromRGB(200, 210, 230)
status.Font = Enum.Font.Code
status.TextSize = 11
status.Text = ""
status.Parent = body

local function makeButton(text, color, x, w)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(w, -8, 0, 28)
    b.Position = UDim2.new(x, 6, 0, 28)
    b.BackgroundColor3 = color
    b.BorderSizePixel = 0
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.Parent = body
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local snapBtn = makeButton("Chup 10s ngay", Color3.fromRGB(70, 120, 220), 0, 1 / 3)
local autoBtn = makeButton("Auto: BAT", Color3.fromRGB(60, 150, 90), 1 / 3, 1 / 3)
local exportBtn = makeButton("Xuat TXT", Color3.fromRGB(150, 80, 220), 2 / 3, 1 / 3)

local prevBtn = Instance.new("TextButton")
prevBtn.Size = UDim2.new(0, 30, 0, 24)
prevBtn.Position = UDim2.new(0, 8, 0, 62)
prevBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
prevBtn.BorderSizePixel = 0
prevBtn.Text = "<"
prevBtn.TextColor3 = Color3.new(1, 1, 1)
prevBtn.Font = Enum.Font.GothamBold
prevBtn.TextSize = 14
prevBtn.Parent = body

local nextBtn = Instance.new("TextButton")
nextBtn.Size = UDim2.new(0, 30, 0, 24)
nextBtn.Position = UDim2.new(1, -38, 0, 62)
nextBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
nextBtn.BorderSizePixel = 0
nextBtn.Text = ">"
nextBtn.TextColor3 = Color3.new(1, 1, 1)
nextBtn.Font = Enum.Font.GothamBold
nextBtn.TextSize = 14
nextBtn.Parent = body

local navLabel = Instance.new("TextLabel")
navLabel.Size = UDim2.new(1, -84, 0, 24)
navLabel.Position = UDim2.new(0, 42, 0, 62)
navLabel.BackgroundTransparency = 1
navLabel.TextColor3 = Color3.fromRGB(220, 220, 235)
navLabel.Font = Enum.Font.Code
navLabel.TextSize = 12
navLabel.Text = "0/0"
navLabel.Parent = body

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -16, 1, -96)
scroll.Position = UDim2.new(0, 8, 0, 90)
scroll.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.XY
scroll.Parent = body
Instance.new("UICorner", scroll).CornerRadius = UDim.new(0, 6)

local content = Instance.new("TextLabel")
content.Size = UDim2.new(0, 0, 0, 0)
content.AutomaticSize = Enum.AutomaticSize.XY
content.BackgroundTransparency = 1
content.TextXAlignment = Enum.TextXAlignment.Left
content.TextYAlignment = Enum.TextYAlignment.Top
content.TextColor3 = Color3.fromRGB(220, 225, 235)
content.Font = Enum.Font.Code
content.TextSize = 11
content.Text = "Chua co snapshot nao."
content.Parent = scroll
Instance.new("UIPadding", content).PaddingLeft = UDim.new(0, 4)

local dragging = false
local dragStart
local startPos

table.insert(C.uiConns, title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end))

table.insert(C.uiConns, UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end))

local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.new(0, 380, 0, 30) or UDim2.new(0, 380, 0, 340)
end)

closeBtn.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

local function showSnapshot(i)
    if #snapshots == 0 then
        content.Text = "Chua co snapshot nao."
        navLabel.Text = "0/0"
        return
    end
    i = math.clamp(i, 1, #snapshots)
    shown = i
    local text = table.concat(snapshots[i].lines, "\n")
    if #text > 15000 then
        text = text:sub(#text - 15000)
    end
    content.Text = text
    navLabel.Text = i .. "/" .. #snapshots .. "  " .. snapshots[i].time
    scroll.CanvasPosition = Vector2.new(0, 0)
end

local function finalize(t0, tEnd, reasons, label)
    local lines = buildSnapshot(t0, tEnd, reasons, label)
    table.insert(snapshots, {lines = lines, time = os.date("%H:%M:%S")})
    if #snapshots > 60 then
        table.remove(snapshots, 1)
    end
    for _, l in ipairs(lines) do
        table.insert(D.buffer, "10S " .. l)
    end
    D.dirty = true
    D.addLine(D.stamp() .. " BOI CANH 10s da chup (" .. #lines .. " dong): " .. (reasons[1] or "thu cong"), Color3.fromRGB(120, 220, 255))
    showSnapshot(#snapshots)
end

local function trigger(reason)
    if not autoOn then
        return
    end
    local now = os.clock()
    if pending then
        if #pending.reasons < 6 then
            table.insert(pending.reasons, reason)
        end
        return
    end
    if now - lastSnap < 4 then
        return
    end
    pending = {t0 = now, reasons = {reason}}
    task.delay(1.5, function()
        local p = pending
        pending = nil
        lastSnap = os.clock()
        if p then
            finalize(p.t0, os.clock(), p.reasons, "(+1.5s sau su kien)")
        end
    end)
end

snapBtn.MouseButton1Click:Connect(function()
    local now = os.clock()
    finalize(now, now, {"thu cong"}, "(thu cong)")
end)

autoBtn.MouseButton1Click:Connect(function()
    autoOn = not autoOn
    autoBtn.Text = autoOn and "Auto: BAT" or "Auto: TAT"
    autoBtn.BackgroundColor3 = autoOn and Color3.fromRGB(60, 150, 90) or Color3.fromRGB(120, 60, 60)
end)

prevBtn.MouseButton1Click:Connect(function()
    showSnapshot(shown - 1)
end)

nextBtn.MouseButton1Click:Connect(function()
    showSnapshot(shown + 1)
end)

exportBtn.MouseButton1Click:Connect(function()
    local out = {"=== BOI CANH 10s: " .. #snapshots .. " snapshot ===", "PlaceId: " .. game.PlaceId, "Thoi gian xuat: " .. os.date("%Y-%m-%d %H:%M:%S"), ""}
    for _, s in ipairs(snapshots) do
        for _, l in ipairs(s.lines) do
            table.insert(out, l)
        end
        table.insert(out, "")
    end
    local name = "Context10s_" .. os.date("%Y%m%d_%H%M%S") .. ".txt"
    local ok = pcall(function()
        writefile(name, table.concat(out, "\n"))
    end)
    exportBtn.Text = ok and ("Da xuat: " .. name) or "Xuat that bai"
    task.delay(2.5, function()
        exportBtn.Text = "Xuat TXT"
    end)
end)

local triggerWords = {"NHAN ST", "CHOANG BAT DAU", "NGA/NGAT", "BI DAY/HAT", "LUC TAC DONG", "CHET |"}

task.spawn(function()
    local lastIdx = #D.buffer
    local tick = 0
    while gui.Parent do
        local now = os.clock()
        local n = #D.buffer
        if n < lastIdx then
            lastIdx = n
        end
        for i = lastIdx + 1, n do
            local line = D.buffer[i]
            if line and not line:find("^10S") then
                local text = line:match("^%[%d+:%d+:%d+%]%s%+%d+:%d+:%d+%s(.*)$") or line
                record("SU KIEN", text)
                for _, w in ipairs(triggerWords) do
                    if text:find(w, 1, true) then
                        trigger(text:sub(1, 80))
                        break
                    end
                end
            end
        end
        lastIdx = n

        if tick % 5 == 0 then
            local count = 0
            for _, e in ipairs(C.actions) do
                if now - e.t <= 10 then
                    count += 1
                end
            end
            status.Text = "Dang ghi: " .. count .. " muc/10s | Snapshot: " .. #snapshots .. " | Remote hook: " .. (env.Context10HookInstalled and "bat" or "tat")
        end

        tick += 1
        task.wait(0.1)
    end
end)

showSnapshot(#snapshots)
D.addLine(D.stamp() .. " PHAN 3B DA CHAY: bang boi canh 10s san sang", Color3.fromRGB(255, 255, 255))
local Players = game:GetService("Players")
local Stats = game:GetService("Stats")
local env = getgenv and getgenv() or _G
local me = Players.LocalPlayer

if env.PlayerCheck then
    local old = env.PlayerCheck
    for _, c in ipairs(old.conns or {}) do
        pcall(function()
            c:Disconnect()
        end)
    end
    for _, d in pairs(old.data or {}) do
        for _, c in ipairs(d.charConns or {}) do
            pcall(function()
                c:Disconnect()
            end)
        end
        if d.highlight then
            pcall(function()
                d.highlight:Destroy()
            end)
        end
    end
end

local P = {
    conns = {},
    data = {},
    log = {},
    flagCount = 0,
    startClock = os.clock(),
    highlightOn = false,
    cfg = {
        speedFactor = 1.6,
        speedHold = 0.8,
        flyHold = 1.8,
        ascendHold = 1.2,
        teleportDist = 80,
        noclipHold = 1.0,
        highJumpExtra = 1.5,
        animSpam = 15,
        decay = 0.8,
        maxWalk = 40,
        maxJumpPower = 120,
        maxJumpHeight = 30,
        highScore = 60,
        midScore = 30,
        lowScore = 10
    }
}
env.PlayerCheck = P
local cfg = P.cfg

local function vecStr(v)
    return string.format("%.1f, %.1f, %.1f", v.X, v.Y, v.Z)
end

local function formatTime(seconds)
    seconds = math.floor(seconds)
    return string.format("%02d:%02d:%02d", seconds // 3600, (seconds % 3600) // 60, seconds % 60)
end

local function safe(fn, default)
    local ok, v = pcall(fn)
    if ok and v ~= nil then
        return v
    end
    return default
end

P.level = function(score)
    if score >= cfg.highScore then
        return "CAO", Color3.fromRGB(255, 90, 90)
    elseif score >= cfg.midScore then
        return "TRUNG BINH", Color3.fromRGB(255, 180, 80)
    elseif score >= cfg.lowScore then
        return "THAP", Color3.fromRGB(255, 235, 120)
    end
    return "BINH THUONG", Color3.fromRGB(170, 220, 170)
end

local function flag(d, kind, detail, points, cooldown)
    local now = os.clock()
    if d.lastFlag[kind] and now - d.lastFlag[kind] < (cooldown or 3) then
        return
    end
    d.lastFlag[kind] = now
    d.score += points
    if d.score > d.peak then
        d.peak = d.score
    end
    d.counts[kind] = (d.counts[kind] or 0) + 1
    table.insert(d.flags, {t = now, kind = kind, detail = detail, points = points, pos = d.lastPos and vecStr(d.lastPos) or "?"})
    if #d.flags > 100 then
        table.remove(d.flags, 1)
    end
    P.flagCount += 1
    local line = os.date("[%H:%M:%S]") .. " " .. d.name .. " | " .. kind .. " | " .. detail .. " | +" .. points .. " (tong " .. string.format("%.0f", d.score) .. ")"
    table.insert(P.log, line)
    if #P.log > 500 then
        table.remove(P.log, 1)
    end
    local D = env.DamageD
    if D and D.event then
        pcall(function()
            D.event("NGHI VAN " .. line, Color3.fromRGB(255, 140, 60))
        end)
    end
end

local function getData(pl)
    local d = P.data[pl]
    if d then
        return d
    end
    d = {
        player = pl,
        name = pl.Name,
        userId = pl.UserId,
        score = 0,
        peak = 0,
        flags = {},
        counts = {},
        lastFlag = {},
        charConns = {},
        animTimes = {},
        speedOver = 0,
        hover = 0,
        ascend = 0,
        noclipT = 0,
        spawnT = os.clock(),
        lastValueCheck = 0,
        speed = 0,
        left = false
    }
    P.data[pl] = d
    return d
end

local function clearCharConns(d)
    for _, c in ipairs(d.charConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    d.charConns = {}
end

local function hookCharacter(d, ch)
    clearCharConns(d)
    d.lastPos = nil
    d.spawnT = os.clock()
    d.hover = 0
    d.ascend = 0
    d.speedOver = 0
    d.noclipT = 0
    d.airStart = nil
    d.groundY = nil
    d.animTimes = {}
    task.spawn(function()
        local hum = ch:WaitForChild("Humanoid", 10)
        if not hum then
            return
        end
        local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
        if not animator then
            return
        end
        table.insert(d.charConns, animator.AnimationPlayed:Connect(function(track)
            local pr = track.Priority
            if pr == Enum.AnimationPriority.Core or pr == Enum.AnimationPriority.Idle or pr == Enum.AnimationPriority.Movement then
                return
            end
            local now = os.clock()
            table.insert(d.animTimes, now)
            while d.animTimes[1] and now - d.animTimes[1] > 3 do
                table.remove(d.animTimes, 1)
            end
            if #d.animTimes >= cfg.animSpam then
                flag(d, "ANIM_SPAM", #d.animTimes .. " anim hanh dong trong 3s (" .. track.Name .. ")", 10, 5)
            end
        end))
    end)
end

local function watchPlayer(pl)
    if pl == me then
        return
    end
    local d = getData(pl)
    table.insert(P.conns, pl.CharacterAdded:Connect(function(ch)
        hookCharacter(d, ch)
    end))
    if pl.Character then
        hookCharacter(d, pl.Character)
    end
end

for _, pl in ipairs(Players:GetPlayers()) do
    watchPlayer(pl)
end
table.insert(P.conns, Players.PlayerAdded:Connect(watchPlayer))
table.insert(P.conns, Players.PlayerRemoving:Connect(function(pl)
    local d = P.data[pl]
    if d then
        d.left = true
        d.leftAt = os.clock()
        clearCharConns(d)
        if d.highlight then
            pcall(function()
                d.highlight:Destroy()
            end)
            d.highlight = nil
        end
    end
end))

local function buildParams()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then
            table.insert(list, p.Character)
        end
    end
    local ov = OverlapParams.new()
    ov.FilterType = Enum.RaycastFilterType.Exclude
    ov.FilterDescendantsInstances = list
    ov.MaxParts = 10
    local ray = RaycastParams.new()
    ray.FilterType = Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances = list
    return ov, ray
end

local function insideSolid(pos, ov)
    local ok, parts = pcall(function()
        return workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(0.8, 1.2, 0.8), ov)
    end)
    if not ok then
        return nil
    end
    for _, p in ipairs(parts) do
        if p.CanCollide and p.Anchored and not p:IsA("Terrain") and not p:IsA("TrussPart") and p.Size.X * p.Size.Y * p.Size.Z > 1 then
            return p
        end
    end
    return nil
end

local function nearTruss(pos, ov)
    local ok, parts = pcall(function()
        return workspace:GetPartBoundsInRadius(pos, 3.5, ov)
    end)
    if not ok then
        return false
    end
    for _, p in ipairs(parts) do
        if p:IsA("TrussPart") then
            return true
        end
    end
    return false
end

local function checkPlayer(d, pl, hum, root, now, ov, ray)
    local pos = root.Position
    local seated = hum.Sit or hum.SeatPart ~= nil
    local okState, state = pcall(function()
        return hum:GetState()
    end)
    if not okState then
        state = nil
    end
    local climbing = state == Enum.HumanoidStateType.Climbing
    local swimming = state == Enum.HumanoidStateType.Swimming
    local grounded = workspace:Raycast(pos, Vector3.new(0, -(hum.HipHeight + root.Size.Y / 2 + 2.5), 0), ray) ~= nil

    if d.lastPos then
        local dt = now - d.lastT
        if dt > 0.05 and dt < 0.7 and now - d.spawnT > 3 then
            local delta = pos - d.lastPos
            local seg = delta.Magnitude
            local horiz = Vector3.new(delta.X, 0, delta.Z).Magnitude
            local vy = delta.Y / dt
            local hs = horiz / dt
            d.speed = hs

            if not seated and seg >= cfg.teleportDist then
                flag(d, "TELEPORT", string.format("nhay %.0f studs trong %.2fs", seg, dt), 40, 3)
            end

            local allowed = math.max(hum.WalkSpeed, 16) * cfg.speedFactor + 2
            if not seated and not hum.PlatformStand and seg < cfg.teleportDist and hs > allowed then
                d.speedOver += dt
            else
                d.speedOver = math.max(0, d.speedOver - dt)
            end
            if d.speedOver >= cfg.speedHold then
                flag(d, "SPEED", string.format("%.0f studs/s (cho phep ~%.0f, WalkSpeed %.0f)", hs, allowed, hum.WalkSpeed), 25, 3)
                d.speedOver = 0
            end

            if not grounded and not seated and not climbing and not swimming and not hum.PlatformStand and math.abs(vy) < 3 then
                d.hover += dt
                if d.hover >= 0.6 and nearTruss(pos, ov) then
                    d.hover = 0
                end
            else
                d.hover = 0
            end
            if d.hover >= cfg.flyHold then
                flag(d, "FLY/HOVER", string.format("lo lung tren khong %.1fs, van toc doc %.1f", d.hover, vy), 30, 3)
                d.hover = 0
            end

            if not grounded and not seated and not climbing and not swimming and vy > 12 then
                d.ascend += dt
            else
                d.ascend = 0
            end
            if d.ascend >= cfg.ascendHold and not nearTruss(pos, ov) then
                flag(d, "FLY/BAY_LEN", string.format("bay len lien tuc %.1fs, van toc doc %.1f", d.ascend, vy), 30, 3)
                d.ascend = 0
            end

            if grounded then
                if d.airStart then
                    local rise = d.maxY - d.airStart
                    local expected = hum.UseJumpPower and (hum.JumpPower * hum.JumpPower / (2 * workspace.Gravity)) or hum.JumpHeight
                    if not seated and rise > expected * 1.5 + cfg.highJumpExtra and rise > 7 then
                        flag(d, "HIGHJUMP", string.format("nhay cao %.1f studs (cho phep ~%.1f)", rise, expected), 20, 3)
                    end
                    d.airStart = nil
                end
                d.groundY = pos.Y
            else
                if not d.airStart and d.groundY then
                    d.airStart = d.groundY
                    d.maxY = pos.Y
                end
                if d.airStart and pos.Y > d.maxY then
                    d.maxY = pos.Y
                end
            end

            if not seated and hs > 3 and insideSolid(pos, ov) then
                d.noclipT += dt
            else
                d.noclipT = math.max(0, d.noclipT - dt)
            end
            if d.noclipT >= cfg.noclipHold then
                local p = insideSolid(pos, ov)
                flag(d, "NOCLIP", "dang di xuyen " .. (p and p:GetFullName() or "vat the"), 15, 5)
                d.noclipT = 0
            end
        end
    end
    d.lastPos = pos
    d.lastT = now

    if now - d.lastValueCheck > 2 then
        d.lastValueCheck = now
        if hum.WalkSpeed > cfg.maxWalk then
            flag(d, "WALKSPEED_CAO", "WalkSpeed server = " .. string.format("%.1f", hum.WalkSpeed), 15, 30)
        end
        if hum.UseJumpPower and hum.JumpPower > cfg.maxJumpPower then
            flag(d, "JUMPPOWER_CAO", "JumpPower server = " .. string.format("%.1f", hum.JumpPower), 15, 30)
        end
        if not hum.UseJumpPower and hum.JumpHeight > cfg.maxJumpHeight then
            flag(d, "JUMPHEIGHT_CAO", "JumpHeight server = " .. string.format("%.1f", hum.JumpHeight), 15, 30)
        end
        if hum.Health > hum.MaxHealth + 1 then
            flag(d, "HEALTH>MAX", string.format("mau %.0f > toi da %.0f", hum.Health, hum.MaxHealth), 15, 30)
        end
        if hum.HipHeight > 12 then
            flag(d, "HIPHEIGHT_CAO", "HipHeight = " .. string.format("%.1f", hum.HipHeight), 10, 30)
        end
    end
end

local function updateHighlight(d, ch)
    local want = P.highlightOn and d.score >= cfg.highScore and ch
    if want then
        if not d.highlight or not d.highlight.Parent then
            local h = Instance.new("Highlight")
            h.FillColor = Color3.fromRGB(255, 60, 60)
            h.OutlineColor = Color3.fromRGB(255, 255, 255)
            h.FillTransparency = 0.6
            h.Parent = ch
            d.highlight = h
        end
    elseif d.highlight then
        pcall(function()
            d.highlight:Destroy()
        end)
        d.highlight = nil
    end
end

task.spawn(function()
    while env.PlayerCheck == P do
        local now = os.clock()
        local ov, ray = buildParams()
        for pl, d in pairs(P.data) do
            if not d.left then
                local ch = pl.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                if hum and root and hum.Health > 0 then
                    pcall(checkPlayer, d, pl, hum, root, now, ov, ray)
                else
                    d.lastPos = nil
                end
                d.score = math.max(0, d.score - cfg.decay * 0.2)
                pcall(updateHighlight, d, ch)
            end
        end
        task.wait(0.2)
    end
end)

local function myRoot()
    return me.Character and me.Character:FindFirstChild("HumanoidRootPart")
end

local function playerLines(pl, d)
    local out = {}
    local function add(s)
        table.insert(out, s)
    end
    local team = safe(function()
        return pl.Team and pl.Team.Name
    end, "khong")
    local member = safe(function()
        return (tostring(pl.MembershipType):gsub("Enum.MembershipType.", ""))
    end, "?")
    add(string.format("%s (@%s) | id %d | tai khoan %d ngay | team %s | %s", pl.DisplayName, pl.Name, pl.UserId, pl.AccountAge, tostring(team), member))
    local ch = pl.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    if hum and root then
        local mr = myRoot()
        local dist = mr and (mr.Position - root.Position).Magnitude or 0
        local state = safe(function()
            return (tostring(hum:GetState()):gsub("Enum.HumanoidStateType.", ""))
        end, "?")
        add(string.format("HP %.0f/%.0f | WalkSpeed %.1f | %s %.1f | HipHeight %.1f | state %s | ngoi %s", hum.Health, hum.MaxHealth, hum.WalkSpeed, hum.UseJumpPower and "JumpPower" or "JumpHeight", hum.UseJumpPower and hum.JumpPower or hum.JumpHeight, hum.HipHeight, state, tostring(hum.Sit)))
        add("Vi tri: " .. vecStr(root.Position) .. " | cach ban: " .. string.format("%.0f", dist) .. " studs | toc do do duoc: " .. string.format("%.1f", d and d.speed or 0) .. " studs/s")
        local tools = {}
        for _, c in ipairs(ch:GetChildren()) do
            if c:IsA("Tool") then
                table.insert(tools, c.Name)
            end
        end
        add("Vu khi dang cam: " .. (#tools > 0 and table.concat(tools, ", ") or "khong"))
    else
        add("Nhan vat chua tai hoac da chet")
    end
    local ls = pl:FindFirstChild("leaderstats")
    if ls then
        local vals = {}
        for _, v in ipairs(ls:GetChildren()) do
            if v:IsA("ValueBase") then
                table.insert(vals, v.Name .. "=" .. tostring(v.Value))
            end
        end
        add("Leaderstats: " .. (#vals > 0 and table.concat(vals, ", ") or "trong"))
    end
    local attrs = {}
    for k, v in pairs(pl:GetAttributes()) do
        if #attrs < 10 then
            table.insert(attrs, k .. "=" .. tostring(v))
        end
    end
    if #attrs > 0 then
        add("Attributes: " .. table.concat(attrs, ", "))
    end
    if d then
        local lv = P.level(d.score)
        local counts = {}
        for k, n in pairs(d.counts) do
            table.insert(counts, k .. " x" .. n)
        end
        add(string.format("Diem nghi van: %.0f (cao nhat %.0f) | muc: %s | %s", d.score, d.peak, lv, #counts > 0 and table.concat(counts, ", ") or "chua co canh bao"))
    end
    return out
end

P.playerLines = playerLines

P.detailLines = function(pl)
    local d = P.data[pl]
    local out = playerLines(pl, d)
    if d and #d.flags > 0 then
        table.insert(out, "--- Canh bao gan nhat ---")
        local now = os.clock()
        for i = math.max(1, #d.flags - 11), #d.flags do
            local f = d.flags[i]
            table.insert(out, string.format("-%.0fs [%s] %s (+%d) tai %s", now - f.t, f.kind, f.detail, f.points, f.pos))
        end
    end
    return out
end

P.scan = function()
    local out = {}
    local function add(s)
        table.insert(out, s)
    end
    add("=== QUET GAME ===")
    add("PlaceId: " .. game.PlaceId .. " | GameId: " .. game.GameId)
    add("JobId: " .. game.JobId)
    add("Nguoi choi: " .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers)
    add("Gravity: " .. string.format("%.1f", workspace.Gravity) .. " | FallenPartsDestroyHeight: " .. tostring(workspace.FallenPartsDestroyHeight))
    add("StreamingEnabled: " .. tostring(workspace.StreamingEnabled) .. " | Thoi gian server: " .. formatTime(workspace.DistributedGameTime))
    local ping = safe(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end, nil)
    add("Ping cua ban: " .. (ping and string.format("%.0f ms", ping) or "khong ro"))
    add("Ngay quet: " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("")
    for _, pl in ipairs(Players:GetPlayers()) do
        add("--- " .. pl.Name .. (pl == me and " (ban)" or "") .. " ---")
        for _, l in ipairs(playerLines(pl, P.data[pl])) do
            add(l)
        end
        add("")
    end
    return out
end

P.exportText = function()
    local out = P.scan()
    table.insert(out, "=== NHAT KY NGHI VAN (" .. #P.log .. " dong) ===")
    for _, l in ipairs(P.log) do
        table.insert(out, l)
    end
    table.insert(out, "")
    table.insert(out, "=== BANG CHUNG THEO NGUOI CHOI ===")
    local list = {}
    for pl, d in pairs(P.data) do
        if #d.flags > 0 then
            table.insert(list, d)
        end
    end
    table.sort(list, function(a, b)
        return a.peak > b.peak
    end)
    for _, d in ipairs(list) do
        table.insert(out, string.format("%s (id %d)%s | diem cao nhat %.0f | %d canh bao", d.name, d.userId, d.left and " [da roi]" or "", d.peak, #d.flags))
        for _, f in ipairs(d.flags) do
            table.insert(out, string.format("  +%s [%s] %s (+%d) tai %s", formatTime(f.t - P.startClock), f.kind, f.detail, f.points, f.pos))
        end
        table.insert(out, "")
    end
    return table.concat(out, "\n")
end

P.reset = function()
    for _, d in pairs(P.data) do
        d.score = 0
        d.peak = 0
        d.flags = {}
        d.counts = {}
        d.lastFlag = {}
    end
    P.log = {}
    P.flagCount = 0
end

local D = env.DamageD
if D and D.addLine and D.stamp then
    pcall(function()
        D.addLine(D.stamp() .. " PHAN 4A DA CHAY: quet va phat hien gian lan nguoi choi", Color3.fromRGB(255, 255, 255))
    end)
end
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local env = getgenv and getgenv() or _G
local me = Players.LocalPlayer
local P = env.PlayerCheck

if not P or not P.scan then
    warn("Hay chay Phan 4A truoc")
    return
end

if P.gui then
    pcall(function()
        P.gui:Destroy()
    end)
end
for _, c in ipairs(P.uiConns or {}) do
    pcall(function()
        c:Disconnect()
    end)
end
P.uiConns = {}

local parentGui
pcall(function()
    parentGui = gethui and gethui() or game:GetService("CoreGui")
end)
if not parentGui then
    parentGui = me:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "PlayerCheckGui"
gui.ResetOnSpawn = false
gui.Parent = parentGui
P.gui = gui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 420, 0, 450)
main.Position = UDim2.new(1, -440, 0.5, -225)
main.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundColor3 = Color3.fromRGB(70, 40, 30)
title.BorderSizePixel = 0
title.Text = "  Kiem tra nguoi choi / Anti cheat"
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = main
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 8)

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -60, 0, 0)
minBtn.BackgroundTransparency = 1
minBtn.Text = "-"
minBtn.TextColor3 = Color3.new(1, 1, 1)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 18
minBtn.Parent = main

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -30, 0, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Parent = main

local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -30)
body.Position = UDim2.new(0, 0, 0, 30)
body.BackgroundTransparency = 1
body.Parent = main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 18)
status.Position = UDim2.new(0, 8, 0, 4)
status.BackgroundTransparency = 1
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = Color3.fromRGB(200, 210, 230)
status.Font = Enum.Font.Code
status.TextSize = 11
status.Text = ""
status.Parent = body

local function makeButton(text, color, index)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0.2, -6, 0, 26)
    b.Position = UDim2.new(0.2 * (index - 1), 5, 0, 24)
    b.BackgroundColor3 = color
    b.BorderSizePixel = 0
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.Parent = body
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local scanBtn = makeButton("Quet game", Color3.fromRGB(70, 120, 220), 1)
local logBtn = makeButton("Nhat ky", Color3.fromRGB(90, 100, 160), 2)
local exportBtn = makeButton("Xuat TXT", Color3.fromRGB(150, 80, 220), 3)
local hlBtn = makeButton("Danh dau: TAT", Color3.fromRGB(120, 100, 60), 4)
local resetBtn = makeButton("Reset", Color3.fromRGB(160, 70, 70), 5)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -16, 0, 130)
list.Position = UDim2.new(0, 8, 0, 56)
list.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = body
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 6)

local listLayout = Instance.new("UIListLayout")
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 2)
listLayout.Parent = list

local detail = Instance.new("ScrollingFrame")
detail.Size = UDim2.new(1, -16, 1, -198)
detail.Position = UDim2.new(0, 8, 0, 192)
detail.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
detail.BorderSizePixel = 0
detail.ScrollBarThickness = 4
detail.CanvasSize = UDim2.new(0, 0, 0, 0)
detail.AutomaticCanvasSize = Enum.AutomaticSize.XY
detail.Parent = body
Instance.new("UICorner", detail).CornerRadius = UDim.new(0, 6)

local detailText = Instance.new("TextLabel")
detailText.Size = UDim2.new(0, 0, 0, 0)
detailText.AutomaticSize = Enum.AutomaticSize.XY
detailText.BackgroundTransparency = 1
detailText.TextXAlignment = Enum.TextXAlignment.Left
detailText.TextYAlignment = Enum.TextYAlignment.Top
detailText.TextColor3 = Color3.fromRGB(220, 225, 235)
detailText.Font = Enum.Font.Code
detailText.TextSize = 11
detailText.Text = "Chon mot nguoi choi o danh sach, hoac bam Quet game."
detailText.Parent = detail
Instance.new("UIPadding", detailText).PaddingLeft = UDim.new(0, 4)

local dragging = false
local dragStart
local startPos

table.insert(P.uiConns, title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end))

table.insert(P.uiConns, UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end))

local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.new(0, 420, 0, 30) or UDim2.new(0, 420, 0, 450)
end)

closeBtn.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

local viewMode = "none"
local selected = nil
local staticText = ""
local rows = {}

local function setDetail(text)
    if #text > 15000 then
        text = text:sub(#text - 15000)
    end
    detailText.Text = text
end

scanBtn.MouseButton1Click:Connect(function()
    viewMode = "static"
    staticText = table.concat(P.scan(), "\n")
    setDetail(staticText)
    detail.CanvasPosition = Vector2.new(0, 0)
end)

logBtn.MouseButton1Click:Connect(function()
    viewMode = "static"
    staticText = #P.log > 0 and table.concat(P.log, "\n") or "Chua co canh bao nao."
    setDetail(staticText)
    detail.CanvasPosition = Vector2.new(0, 0)
end)

exportBtn.MouseButton1Click:Connect(function()
    local name = "PlayerCheck_" .. os.date("%Y%m%d_%H%M%S") .. ".txt"
    local ok = pcall(function()
        writefile(name, P.exportText())
    end)
    exportBtn.Text = ok and "Da xuat" or "That bai"
    if ok then
        setDetail("Da xuat file: " .. name)
        viewMode = "static"
    end
    task.delay(2.5, function()
        exportBtn.Text = "Xuat TXT"
    end)
end)

hlBtn.MouseButton1Click:Connect(function()
    P.highlightOn = not P.highlightOn
    hlBtn.Text = P.highlightOn and "Danh dau: BAT" or "Danh dau: TAT"
    hlBtn.BackgroundColor3 = P.highlightOn and Color3.fromRGB(180, 120, 40) or Color3.fromRGB(120, 100, 60)
end)

resetBtn.MouseButton1Click:Connect(function()
    P.reset()
    viewMode = "none"
    setDetail("Da reset diem va canh bao.")
end)

local function getRow(pl)
    local row = rows[pl]
    if row and row.Parent then
        return row
    end
    row = Instance.new("TextButton")
    row.Size = UDim2.new(1, -6, 0, 22)
    row.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
    row.BorderSizePixel = 0
    row.TextXAlignment = Enum.TextXAlignment.Left
    row.Font = Enum.Font.Code
    row.TextSize = 12
    row.Text = ""
    row.AutoButtonColor = true
    row.Parent = list
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)
    Instance.new("UIPadding", row).PaddingLeft = UDim.new(0, 6)
    row.MouseButton1Click:Connect(function()
        selected = pl
        viewMode = "player"
    end)
    rows[pl] = row
    return row
end

task.spawn(function()
    while gui.Parent do
        local total = 0
        local suspects = 0
        for pl, d in pairs(P.data) do
            total += 1
            local lvText, lvColor = P.level(d.score)
            if d.score >= P.cfg.midScore then
                suspects += 1
            end
            local row = getRow(pl)
            local last = d.flags[#d.flags]
            row.Text = string.format("%-15s %4.0f %-10s %s%s", d.name:sub(1, 15), d.score, lvText, last and last.kind or "-", d.left and " (roi)" or "")
            row.TextColor3 = lvColor
            row.LayoutOrder = -math.floor(d.score * 10)
            row.BackgroundColor3 = (selected == pl) and Color3.fromRGB(50, 50, 70) or Color3.fromRGB(28, 28, 36)
        end
        for pl, row in pairs(rows) do
            if not P.data[pl] then
                row:Destroy()
                rows[pl] = nil
            end
        end
        status.Text = "Theo doi: " .. total .. " nguoi | Nghi van: " .. suspects .. " | Canh bao: " .. P.flagCount
        if viewMode == "player" and selected and P.data[selected] then
            setDetail(table.concat(P.detailLines(selected), "\n"))
        end
        task.wait(0.5)
    end
end)

local D = env.DamageD
if D and D.addLine and D.stamp then
    pcall(function()
        D.addLine(D.stamp() .. " PHAN 4B DA CHAY: bang kiem tra nguoi choi", Color3.fromRGB(255, 255, 255))
    end)
end
