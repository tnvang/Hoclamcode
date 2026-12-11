local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
    GUI_NAME = "ClientScannerV4",
    FILE_PREFIX = "ClientScanner",
    MAX_DEPTH = 80,
    YIELD_EVERY = 500,
    MAX_STRING = 1200,
    MAX_DISPLAY = 180000,
    INCLUDE_DESCENDANTS = true,
    TOGGLE_KEY = Enum.KeyCode.RightControl,
}

local function safeGet(object, property)
    local ok, value = pcall(function()
        return object[property]
    end)
    if ok then return value end
    return nil
end

local function safeCall(callback, ...)
    if type(callback) ~= "function" then
        return false, "unavailable"
    end
    return pcall(callback, ...)
end

local function clean(value)
    local text = tostring(value)
    text = text:gsub("\r", "\\r"):gsub("\n", "\\n"):gsub("\t", "\\t")
    if #text > CONFIG.MAX_STRING then
        text = text:sub(1, CONFIG.MAX_STRING) .. "...[truncated]"
    end
    return text
end

local function serialize(value, depth, seen)
    depth = depth or 0
    seen = seen or {}
    local kind = typeof(value)

    if kind == "nil" then return "nil" end
    if kind == "string" then return string.format("%q", clean(value)) end
    if kind == "number" or kind == "boolean" then return tostring(value) end
    if kind == "Vector3" then
        return ("Vector3(%.3f, %.3f, %.3f)"):format(value.X, value.Y, value.Z)
    end
    if kind == "Vector2" then
        return ("Vector2(%.3f, %.3f)"):format(value.X, value.Y)
    end
    if kind == "Color3" then
        return ("Color3(%d, %d, %d)"):format(
            math.round(value.R * 255),
            math.round(value.G * 255),
            math.round(value.B * 255)
        )
    end
    if kind == "CFrame" then
        local p = value.Position
        return ("CFrame(Position=%s)"):format(serialize(p))
    end
    if kind == "UDim2" then
        return ("UDim2(%s, %s, %s, %s)"):format(
            value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset
        )
    end
    if kind == "EnumItem" then return tostring(value) end
    if kind == "Instance" then
        local ok, fullName = safeCall(value.GetFullName, value)
        return ("<%s %s>"):format(value.ClassName, ok and fullName or value.Name)
    end
    if kind == "table" then
        if seen[value] then return "{<cycle>}" end
        if depth >= 4 then return "{...}" end
        seen[value] = true
        local entries, count = {}, 0
        for key, item in pairs(value) do
            count += 1
            if count > 40 then
                table.insert(entries, "... [more keys]")
                break
            end
            table.insert(entries, "[" .. clean(key) .. "]=" .. serialize(item, depth + 1, seen))
        end
        seen[value] = nil
        table.sort(entries)
        return "{" .. table.concat(entries, ", ") .. "}"
    end
    return clean(value)
end

local function getParent()
    local candidates = {}
    if type(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok and result then table.insert(candidates, result) end
    end
    table.insert(candidates, CoreGui)
    table.insert(candidates, PlayerGui)

    for _, parent in ipairs(candidates) do
        local ok = pcall(function()
            local test = Instance.new("Folder")
            test.Name = "_ClientScannerTest"
            test.Parent = parent
            test:Destroy()
        end)
        if ok then return parent end
    end
    return PlayerGui
end

local UI_PARENT = getParent()
for _, old in ipairs(UI_PARENT:GetChildren()) do
    if old.Name == CONFIG.GUI_NAME then
        old:Destroy()
    end
end

local COLORS = {
    background = Color3.fromRGB(18, 21, 29),
    panel = Color3.fromRGB(29, 34, 45),
    header = Color3.fromRGB(13, 16, 23),
    accent = Color3.fromRGB(55, 135, 255),
    text = Color3.fromRGB(238, 242, 250),
    muted = Color3.fromRGB(155, 166, 185),
    green = Color3.fromRGB(42, 155, 104),
    red = Color3.fromRGB(190, 65, 75),
}

local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        pcall(function() object[key] = value end)
    end
    object.Parent = parent
    return object
end

local function addCorner(object, radius)
    create("UICorner", {CornerRadius = UDim.new(0, radius or 7)}, object)
end

local function addStroke(object)
    create("UIStroke", {Color = Color3.fromRGB(65, 78, 100), Thickness = 1}, object)
end

local gui = create("ScreenGui", {
    Name = CONFIG.GUI_NAME,
    ResetOnSpawn = false,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, UI_PARENT)

local main = create("Frame", {
    Size = UDim2.fromOffset(570, 410),
    Position = UDim2.new(0.5, -285, 0.5, -205),
    BackgroundColor3 = COLORS.background,
    BorderSizePixel = 0,
}, gui)
addCorner(main, 10)
addStroke(main)

local header = create("Frame", {
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = COLORS.header,
    BorderSizePixel = 0,
}, main)
addCorner(header, 10)

local title = create("TextLabel", {
    Size = UDim2.new(1, -100, 1, 0),
    Position = UDim2.fromOffset(12, 0),
    BackgroundTransparency = 1,
    Text = "CLIENT SCANNER V4  |  READ-ONLY",
    TextColor3 = COLORS.text,
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local function makeButton(text, parent, width, color)
    local button = create("TextButton", {
        Size = UDim2.fromOffset(width, 28),
        BackgroundColor3 = color or COLORS.panel,
        Text = text,
        TextColor3 = COLORS.text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        AutoButtonColor = true,
        BorderSizePixel = 0,
    }, parent)
    addCorner(button, 6)
    return button
end

local minimize = makeButton("—", header, 30)
minimize.Position = UDim2.new(1, -70, 0, 5)
local close = makeButton("X", header, 30, COLORS.red)
close.Position = UDim2.new(1, -36, 0, 5)

local body = create("Frame", {
    Position = UDim2.fromOffset(10, 48),
    Size = UDim2.new(1, -20, 1, -58),
    BackgroundTransparency = 1,
}, main)

local controls = create("Frame", {
    Size = UDim2.new(1, 0, 0, 34),
    BackgroundTransparency = 1,
}, body)

local scanButton = makeButton("SCAN CLIENT", controls, 112, COLORS.accent)
local exportButton = makeButton("EXPORT TXT", controls, 100, COLORS.green)
exportButton.Position = UDim2.fromOffset(120, 0)
local copyButton = makeButton("COPY", controls, 75)
copyButton.Position = UDim2.fromOffset(228, 0)
local clearButton = makeButton("CLEAR", controls, 70)
clearButton.Position = UDim2.fromOffset(311, 0)
local prevButton = makeButton("PREV", controls, 62)
prevButton.Position = UDim2.fromOffset(390, 0)
local nextButton = makeButton("NEXT", controls, 62)
nextButton.Position = UDim2.fromOffset(458, 0)

local status = create("TextLabel", {
    Position = UDim2.fromOffset(0, 40),
    Size = UDim2.new(1, 0, 0, 22),
    BackgroundTransparency = 1,
    Text = "Ready. Scan reads client-visible instances only.",
    TextColor3 = COLORS.muted,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, body)

local output = create("TextBox", {
    Position = UDim2.fromOffset(0, 66),
    Size = UDim2.new(1, 0, 1, -66),
    BackgroundColor3 = Color3.fromRGB(10, 13, 19),
    TextColor3 = COLORS.text,
    PlaceholderText = "Scan results will appear here...",
    PlaceholderColor3 = COLORS.muted,
    Text = "",
    ClearTextOnFocus = false,
    MultiLine = true,
    TextWrapped = false,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    Font = Enum.Font.Code,
    TextSize = 11,
    BorderSizePixel = 0,
}, body)
addCorner(output, 7)
create("UIPadding", {
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
    PaddingTop = UDim.new(0, 8),
}, output)

local fullReport = ""
local reportPages = {}
local currentPage = 1

local function buildReportPages(report)
    reportPages = {}
    if report == "" then return end

    local startIndex = 1
    while startIndex <= #report do
        local endIndex = math.min(startIndex + CONFIG.MAX_DISPLAY - 1, #report)
        if endIndex < #report then
            local boundary = endIndex
            while boundary > startIndex and string.byte(report, boundary) ~= 10 do
                boundary -= 1
            end
            if boundary > startIndex then endIndex = boundary end
        end
        table.insert(reportPages, string.sub(report, startIndex, endIndex))
        startIndex = endIndex + 1
    end
end

local function renderReportPage()
    if #reportPages == 0 then
        output.Text = ""
        return
    end
    currentPage = math.clamp(currentPage, 1, #reportPages)
    output.Text = reportPages[currentPage] or ""
end

local openButton = makeButton("SCANNER", gui, 100, COLORS.accent)
openButton.Position = UDim2.new(0, 12, 0.5, -15)
openButton.Visible = false

local minimized = false
local fullSize = main.Size
local dragging, dragStart, startPosition

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local function setVisible(value)
    main.Visible = value
    openButton.Visible = not value
end

close.Activated:Connect(function() setVisible(false) end)
openButton.Activated:Connect(function() setVisible(true) end)

minimize.Activated:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.fromOffset(570, 38) or fullSize
    minimize.Text = minimized and "+" or "—"
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == CONFIG.TOGGLE_KEY then
        setVisible(not main.Visible)
    end
end)

local SCOPES = {
    {"Workspace", function() return workspace end},
    {"ReplicatedStorage", function() return game:GetService("ReplicatedStorage") end},
    {"ReplicatedFirst", function() return game:GetService("ReplicatedFirst") end},
    {"Players", function() return Players end},
    {"LocalPlayerGui", function() return PlayerGui end},
    {"Backpack", function() return LocalPlayer:FindFirstChildOfClass("Backpack") end},
    {"Character", function() return LocalPlayer.Character end},
    {"PlayerScripts", function() return LocalPlayer:FindFirstChild("PlayerScripts") end},
    {"Lighting", function() return game:GetService("Lighting") end},
    {"SoundService", function() return game:GetService("SoundService") end},
    {"Teams", function() return game:GetService("Teams") end},
}

local function appendProperties(instance, lines)
    local properties = {}

    local function add(name, value)
        if value ~= nil then
            table.insert(properties, name .. "=" .. serialize(value))
        end
    end

    add("Name", instance.Name)
    add("ClassName", instance.ClassName)
    add("FullName", safeCall(instance.GetFullName, instance) and instance:GetFullName() or instance.Name)
    add("Archivable", safeGet(instance, "Archivable"))

    if instance:IsA("BasePart") then
        add("Position", instance.Position)
        add("Size", instance.Size)
        add("Anchored", instance.Anchored)
        add("CanCollide", instance.CanCollide)
        add("CanTouch", instance.CanTouch)
        add("CanQuery", instance.CanQuery)
        add("Transparency", instance.Transparency)
        add("Material", instance.Material)
        add("Color", instance.Color)
        add("AssemblyLinearVelocity", instance.AssemblyLinearVelocity)
    end

    if instance:IsA("Model") then
        add("PrimaryPart", instance.PrimaryPart)
        local ok, pivot = safeCall(instance.GetPivot, instance)
        if ok then add("Pivot", pivot) end
    end

    if instance:IsA("Humanoid") then
        add("Health", instance.Health)
        add("MaxHealth", instance.MaxHealth)
        add("WalkSpeed", instance.WalkSpeed)
        add("JumpPower", instance.JumpPower)
        add("HipHeight", instance.HipHeight)
        add("RigType", instance.RigType)
        add("DisplayName", instance.DisplayName)
    end

    if instance:IsA("ValueBase") then
        add("Value", instance.Value)
    end

    if instance:IsA("GuiObject") then
        add("Visible", instance.Visible)
        add("Position", instance.Position)
        add("Size", instance.Size)
        add("AbsolutePosition", instance.AbsolutePosition)
        add("AbsoluteSize", instance.AbsoluteSize)
        add("BackgroundColor3", instance.BackgroundColor3)
    end

    if instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox") then
        add("Text", instance.Text)
        add("TextColor3", instance.TextColor3)
        add("TextSize", instance.TextSize)
        add("Font", instance.Font)
    end

    if instance:IsA("ImageLabel") or instance:IsA("ImageButton") then
        add("Image", instance.Image)
        add("ImageRectOffset", instance.ImageRectOffset)
        add("ImageRectSize", instance.ImageRectSize)
    end

    if instance:IsA("Sound") then
        add("SoundId", instance.SoundId)
        add("Volume", instance.Volume)
        add("PlaybackSpeed", instance.PlaybackSpeed)
        add("Looped", instance.Looped)
        add("IsPlaying", instance.IsPlaying)
    end

    if instance:IsA("Animation") then
        add("AnimationId", instance.AnimationId)
    end

    if instance:IsA("Tool") then
        add("ToolTip", instance.ToolTip)
        add("RequiresHandle", instance.RequiresHandle)
    end

    if instance:IsA("ProximityPrompt") then
        add("ActionText", instance.ActionText)
        add("ObjectText", instance.ObjectText)
        add("HoldDuration", instance.HoldDuration)
        add("MaxActivationDistance", instance.MaxActivationDistance)
        add("Enabled", instance.Enabled)
    end

    if instance:IsA("ClickDetector") then
        add("MaxActivationDistance", instance.MaxActivationDistance)
    end

    if instance:IsA("RemoteEvent") or instance:IsA("UnreliableRemoteEvent")
        or instance:IsA("RemoteFunction") or instance:IsA("BindableEvent")
        or instance:IsA("BindableFunction") then
        add("RemoteType", instance.ClassName)
        add("Path", instance:GetFullName())
        add("Note", "Metadata only; scanner does not invoke or intercept this endpoint")
    end

    table.sort(properties)
    table.insert(lines, "  Properties: " .. table.concat(properties, " | "))

    local attributes = safeGet(instance, "GetAttributes")
    if type(attributes) == "function" then
        local ok, values = safeCall(attributes, instance)
        if ok and next(values) then
            local keys = {}
            for key in pairs(values) do table.insert(keys, key) end
            table.sort(keys)
            for _, key in ipairs(keys) do
                table.insert(lines, "  Attribute: " .. clean(key) .. "=" .. serialize(values[key]))
            end
        end
    end

    local tagOk, tags = safeCall(CollectionService.GetTags, CollectionService, instance)
    if tagOk and #tags > 0 then
        table.sort(tags)
        table.insert(lines, "  Tags: " .. table.concat(tags, ", "))
    end

    if instance:IsA("LuaSourceContainer") then
        table.insert(lines, "  ScriptInfo: source text is not read or decompiled by this scanner")
        local disabled = safeGet(instance, "Disabled")
        if disabled ~= nil then table.insert(lines, "  Disabled: " .. tostring(disabled)) end
    end
end

local function runScan()
    scanButton.Text = "SCANNING..."
    scanButton.Active = false
    local lines = {}
    local stats = {instances = 0, remotes = 0, scripts = 0, modules = 0, values = 0, errors = 0}
    local started = os.clock()

    table.insert(lines, "CLIENT SCANNER V4 - READ ONLY REPORT")
    table.insert(lines, "PlaceId: " .. tostring(game.PlaceId))
    table.insert(lines, "GameId: " .. tostring(game.GameId))
    table.insert(lines, "JobId: " .. tostring(game.JobId))
    table.insert(lines, "LocalPlayer: " .. LocalPlayer.Name .. " | UserId: " .. tostring(LocalPlayer.UserId))
    table.insert(lines, "Timestamp: " .. os.date("%Y-%m-%d %H:%M:%S"))
    table.insert(lines, "Security: client-visible metadata only; no source decompilation, remote calls, or server extraction.")
    table.insert(lines, string.rep("=", 78))

    local visited = {}
    local function visit(instance, scopeName, depth)
        if not instance or visited[instance] or depth > CONFIG.MAX_DEPTH then return end
        visited[instance] = true
        stats.instances += 1

        local ok, err = pcall(function()
            local indent = string.rep("  ", math.min(depth, 12))
            table.insert(lines, indent .. "[" .. scopeName .. "] " .. instance.Name .. " <" .. instance.ClassName .. ">")
            appendProperties(instance, lines)

            if instance:IsA("LuaSourceContainer") then stats.scripts += 1 end
            if instance:IsA("ModuleScript") then stats.modules += 1 end
            if instance:IsA("ValueBase") then stats.values += 1 end
            if instance:IsA("RemoteEvent") or instance:IsA("UnreliableRemoteEvent")
                or instance:IsA("RemoteFunction") or instance:IsA("BindableEvent")
                or instance:IsA("BindableFunction") then
                stats.remotes += 1
            end
        end)
        if not ok then
            stats.errors += 1
            table.insert(lines, "  [READ ERROR] " .. clean(err))
        end

        if CONFIG.INCLUDE_DESCENDANTS then
            local childrenOk, children = safeCall(instance.GetChildren, instance)
            if childrenOk then
                for _, child in ipairs(children) do
                    visit(child, scopeName, depth + 1)
                    if stats.instances % CONFIG.YIELD_EVERY == 0 then
                        status.Text = ("Scanning: %d instances | %d remotes"):format(stats.instances, stats.remotes)
                        RunService.Heartbeat:Wait()
                    end
                end
            end
        end
    end

    for _, scope in ipairs(SCOPES) do
        local ok, root = pcall(scope[2])
        if ok and root then
            table.insert(lines, "")
            table.insert(lines, "######## " .. scope[1] .. " ########")
            visit(root, scope[1], 0)
        else
            table.insert(lines, "")
            table.insert(lines, "######## " .. scope[1] .. " [NOT AVAILABLE] ########")
        end
    end

    table.insert(lines, "")
    table.insert(lines, string.rep("=", 78))
    table.insert(lines, ("SUMMARY: %d instances | %d remotes/bindables | %d scripts | %d modules | %d values | %d errors"):format(
        stats.instances, stats.remotes, stats.scripts, stats.modules, stats.values, stats.errors
    ))
    table.insert(lines, ("Duration: %.2f seconds"):format(os.clock() - started))

    fullReport = table.concat(lines, "\n")
    buildReportPages(fullReport)
    currentPage = 1
    renderReportPage()
    status.Text = ("Done: %d objects | %d remotes | %d scripts | %d errors | Page 1/%d | %d chars"):format(
        stats.instances, stats.remotes, stats.scripts, stats.errors, #reportPages, #fullReport
    )
    scanButton.Text = "SCAN CLIENT"
    scanButton.Active = true
end

scanButton.Activated:Connect(function()
    task.spawn(function()
        local ok, err = pcall(runScan)
        if not ok then
            status.Text = "Scan error: " .. clean(err)
            scanButton.Text = "SCAN CLIENT"
            scanButton.Active = true
        end
    end)
end)

local function getOutput()
    return fullReport or ""
end

copyButton.Activated:Connect(function()
    local text = getOutput()
    if text == "" then
        status.Text = "No report to copy."
        return
    end
    if type(setclipboard) == "function" then
        local ok, err = pcall(setclipboard, text)
        status.Text = ok and "Copied report to clipboard." or ("Clipboard error: " .. clean(err))
    else
        status.Text = "Executor has no setclipboard; use Export TXT."
    end
end)

exportButton.Activated:Connect(function()
    local text = getOutput()
    if text == "" then
        status.Text = "Scan first."
        return
    end

    local filename = ("%s_%s_%s.txt"):format(
        CONFIG.FILE_PREFIX,
        tostring(game.PlaceId),
        os.date("%Y%m%d_%H%M%S")
    )

    if type(writefile) == "function" then
        local ok, err = pcall(writefile, filename, text)
        status.Text = ok and ("Saved: " .. filename) or ("Save error: " .. clean(err))
    elseif type(setclipboard) == "function" then
        local ok = pcall(setclipboard, text)
        status.Text = ok and "writefile unavailable; report copied instead." or "Export unavailable."
    else
        status.Text = "Executor does not expose writefile or setclipboard."
    end
end)

prevButton.Activated:Connect(function()
    if #reportPages == 0 then
        status.Text = "No report to browse."
        return
    end
    currentPage = math.max(1, currentPage - 1)
    renderReportPage()
    status.Text = ("Page %d/%d | Full report: %d characters"):format(
        currentPage, #reportPages, #fullReport
    )
end)

nextButton.Activated:Connect(function()
    if #reportPages == 0 then
        status.Text = "No report to browse."
        return
    end
    currentPage = math.min(#reportPages, currentPage + 1)
    renderReportPage()
    status.Text = ("Page %d/%d | Full report: %d characters"):format(
        currentPage, #reportPages, #fullReport
    )
end)

clearButton.Activated:Connect(function()
    fullReport = ""
    reportPages = {}
    currentPage = 1
    output.Text = ""
    status.Text = "Report cleared."
end)

status.Text = "Ready | RightControl toggles UI | Read-only client scanner"
