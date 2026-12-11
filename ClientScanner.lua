local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local TOGGLE_KEY = Enum.KeyCode.RightControl
local PREVIEW_MAX = 200000
local PAGE_SIZE = 16000
local MAX_TABLE_DEPTH = 50
local MAX_TABLE_KEYS = 600
local SOURCE_MAX = 150000
local GUI_NAME = "ClientScannerV3Gui"

local EX = {
	getnilinstances = type(getnilinstances) == "function" and getnilinstances or nil,
	getgc = type(getgc) == "function" and getgc or nil,
	getconnections = type(getconnections) == "function" and getconnections or nil,
	setclipboard = type(setclipboard) == "function" and setclipboard or nil,
	writefile = type(writefile) == "function" and writefile or nil,
	getscriptclosure = type(getscriptclosure) == "function" and getscriptclosure or nil,
	decompile = type(decompile) == "function" and decompile or nil,
}

local function getUiParent()
	local ok, res = pcall(function()
		if gethui then
			return gethui()
		end
		return CoreGui
	end)
	if ok and res then
		local testOk = pcall(function()
			local f = Instance.new("Folder")
			f.Parent = res
			f:Destroy()
		end)
		if testOk then
			return res
		end
	end
	return playerGui
end

local uiParent = getUiParent()

local SCOPES = {
	{ "Workspace", function() return workspace end, true },
	{ "ReplicatedStorage", function() return game:GetService("ReplicatedStorage") end, true },
	{ "ReplicatedFirst", function() return game:GetService("ReplicatedFirst") end, false },
	{ "Players", function() return Players end, true },
	{ "PlayerGui", function() return playerGui end, true },
	{ "Backpack", function() return player:FindFirstChildOfClass("Backpack") end, true },
	{ "Character", function() return player.Character end, true },
	{ "PlayerScripts", function() return player:FindFirstChild("PlayerScripts") end, false },
	{ "Lighting", function() return game:GetService("Lighting") end, false },
	{ "SoundService", function() return game:GetService("SoundService") end, false },
	{ "Teams", function() return game:GetService("Teams") end, false },
	{ "StarterPack", function() return game:GetService("StarterPack") end, false },
	{ "StarterGui", function() return game:GetService("StarterGui") end, false },
	{ "NilInstances", function() return EX.getnilinstances and EX.getnilinstances() or nil end, false },
}

local COLORS = {
	bg = Color3.fromRGB(24, 26, 32),
	panel = Color3.fromRGB(36, 40, 48),
	title = Color3.fromRGB(18, 20, 25),
	border = Color3.fromRGB(64, 70, 84),
	text = Color3.fromRGB(235, 238, 245),
	dim = Color3.fromRGB(150, 156, 172),
	accent = Color3.fromRGB(72, 138, 255),
	danger = Color3.fromRGB(220, 72, 72),
	success = Color3.fromRGB(46, 160, 98),
	on = Color3.fromRGB(48, 96, 184),
	code = Color3.fromRGB(15, 17, 21),
}

local function new(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	if parent then
		obj.Parent = parent
	end
	return obj
end

local function corner(parent, r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 6) }, parent)
end

local function stroke(parent, color)
	return new("UIStroke", {
		Color = color or COLORS.border,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function button(text, parent, width, bg)
	local b = new("TextButton", {
		Text = text,
		Size = UDim2.fromOffset(width or 90, 28),
		BackgroundColor3 = bg or COLORS.panel,
		TextColor3 = COLORS.text,
		Font = Enum.Font.BuilderSansBold,
		TextSize = 14,
		AutoButtonColor = true,
	}, parent)
	corner(b)
	stroke(b)
	return b
end

local function toggle(text, parent, default, onChange)
	local state = default
	local b = new("TextButton", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 24),
		Font = Enum.Font.BuilderSans,
		TextSize = 13,
		TextColor3 = COLORS.text,
		AutoButtonColor = false,
	}, parent)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	corner(b, 4)
	stroke(b)
	local function render()
		b.Text = (state and "[x] " or "[ ] ") .. text
		b.BackgroundColor3 = state and COLORS.on or COLORS.panel
	end
	render()
	b.Activated:Connect(function()
		state = not state
		render()
		if onChange then
			onChange(state)
		end
	end)
	return function()
		return state
	end
end

local function makeDraggable(handle, target)
	local dragging = false
	local dragStart, startPos, activeInput

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			activeInput = input
			dragStart = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					if activeInput == input then
						dragging = false
						activeInput = nil
					end
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and input == activeInput then
			local delta = input.Position - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
end

for _, old in ipairs(uiParent:GetChildren()) do
	if old.Name == GUI_NAME then
		old:Destroy()
	end
end

local gui = new("ScreenGui", {
	Name = GUI_NAME,
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 100,
}, uiParent)

local main = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.92, 0.84),
	BackgroundColor3 = COLORS.bg,
	ClipsDescendants = true,
}, gui)
corner(main, 8)
stroke(main)

local sizeLimit = new("UISizeConstraint", {
	MaxSize = Vector2.new(680, 540),
	MinSize = Vector2.new(300, 34),
}, main)

local titleBar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundColor3 = COLORS.title,
}, main)
corner(titleBar, 8)

new("TextLabel", {
	Text = "  Client Scanner v3 [Fast / Exec Ready]",
	Size = UDim2.new(1, -80, 1, 0),
	BackgroundTransparency = 1,
	TextColor3 = COLORS.text,
	Font = Enum.Font.BuilderSansBold,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local minBtn = button("–", titleBar, 30)
minBtn.AnchorPoint = Vector2.new(1, 0.5)
minBtn.Position = UDim2.new(1, -40, 0.5, 0)
minBtn.Size = UDim2.fromOffset(28, 24)

local closeBtn = button("X", titleBar, 30, COLORS.danger)
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -6, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(28, 24)

makeDraggable(titleBar, main)

local body = new("Frame", {
	Position = UDim2.fromOffset(0, 34),
	Size = UDim2.new(1, 0, 1, -34),
	BackgroundTransparency = 1,
}, main)
new("UIPadding", {
	PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
	PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
}, body)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)

local function row(order, height)
	local f = new("Frame", {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height or 0),
		AutomaticSize = height and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
	}, body)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		Wraps = true,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, f)
	return f
end

local function label(text, parent)
	return new("TextLabel", {
		Text = text,
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 24),
		TextColor3 = COLORS.dim,
		Font = Enum.Font.BuilderSansBold,
		TextSize = 13,
	}, parent)
end

local actions = row(1, 28)
local scanBtn = button("Quét nhanh", actions, 96, COLORS.accent)
local exportBtn = button("Xuất TXT", actions, 88)
local copyBtn = button("Copy All", actions, 86, EX.setclipboard and COLORS.success or COLORS.panel)
local saveFileBtn = button("Lưu .txt", actions, 86, EX.writefile and COLORS.success or COLORS.panel)
local clearBtn = button("Xóa", actions, 66)

local optRow = row(2)
label("Lấy:", optRow)
local optProps = toggle("Thuộc tính", optRow, true)
local optAttrs = toggle("Attributes", optRow, true)
local optTags = toggle("Tags", optRow, true)
local optModule = toggle("Module Data", optRow, false)
local optSource = toggle("Code/Decomp", optRow, true)
local optRemotesOnly = toggle("Chỉ Remote/Bindable", optRow, false)
local optFastBatch = toggle("Turbo (ít yield)", optRow, true)

local scopeRow = row(3)
label("Phạm vi:", scopeRow)
local scopeToggles = {}
for _, s in ipairs(SCOPES) do
	local available = s[2]() ~= nil
	table.insert(scopeToggles, {
		name = s[1],
		getRoot = s[2],
		available = available,
		on = toggle(available and s[1] or (s[1] .. " (N/A)"), scopeRow, s[3] and available),
	})
end

local filterRow = row(4, 28)
local searchBox = new("TextBox", {
	Size = UDim2.new(0.68, -3, 1, 0),
	Text = "",
	PlaceholderText = "Lọc tên / Class / Attribute / Remote...",
	PlaceholderColor3 = COLORS.dim,
	ClearTextOnFocus = false,
	BackgroundColor3 = COLORS.panel,
	TextColor3 = COLORS.text,
	Font = Enum.Font.BuilderSans,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
}, filterRow)
new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, searchBox)
corner(searchBox, 4)
stroke(searchBox)

local classPresetBox = new("TextBox", {
	Size = UDim2.new(0.32, -3, 1, 0),
	Text = "",
	PlaceholderText = "Class chính xác (VD: RemoteEvent)",
	PlaceholderColor3 = COLORS.dim,
	ClearTextOnFocus = false,
	BackgroundColor3 = COLORS.panel,
	TextColor3 = COLORS.text,
	Font = Enum.Font.BuilderSans,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
}, filterRow)
new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, classPresetBox)
corner(classPresetBox, 4)
stroke(classPresetBox)

local status = new("TextLabel", {
	LayoutOrder = 5,
	Size = UDim2.new(1, 0, 0, 18),
	BackgroundTransparency = 1,
	Text = "Sẵn sàng. Chọn phạm vi và bấm Quét nhanh.",
	TextColor3 = COLORS.dim,
	Font = Enum.Font.BuilderSans,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, body)

local function setStatus(t)
	status.Text = t
end

local previewFrame = new("ScrollingFrame", {
	LayoutOrder = 6,
	Size = UDim2.new(1, 0, 0, 100),
	BackgroundColor3 = COLORS.code,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.XY,
	ScrollingDirection = Enum.ScrollingDirection.XY,
	ScrollBarThickness = 6,
	BorderSizePixel = 0,
}, body)
new("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, previewFrame)
new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4) }, previewFrame)
corner(previewFrame, 4)

local preview = new("TextLabel", {
	Size = UDim2.new(),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = COLORS.text,
	Font = Enum.Font.RobotoMono,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
}, previewFrame)

local exportPanel = new("Frame", {
	Visible = false,
	Position = UDim2.fromOffset(0, 34),
	Size = UDim2.new(1, 0, 1, -34),
	BackgroundColor3 = COLORS.bg,
	ZIndex = 10,
}, main)
new("UIPadding", {
	PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
	PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
}, exportPanel)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, exportPanel)

local exportBar = new("Frame", {
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 28),
	BackgroundTransparency = 1,
	ZIndex = 10,
}, exportPanel)
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6),
	VerticalAlignment = Enum.VerticalAlignment.Center,
}, exportBar)

local prevBtn = button("<", exportBar, 34)
local pageLabel = label("Trang 1/1", exportBar)
local nextBtn = button(">", exportBar, 34)
local selectBtn = button("Chọn hết", exportBar, 90, COLORS.accent)
local exportCopyBtn = button("Copy trang", exportBar, 94, COLORS.success)
local backBtn = button("Đóng", exportBar, 70)
for _, o in ipairs({ prevBtn, pageLabel, nextBtn, selectBtn, exportCopyBtn, backBtn }) do
	o.ZIndex = 11
end

new("TextLabel", {
	LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, 18),
	BackgroundTransparency = 1,
	Text = "Dùng Copy trang / Copy All / Lưu .txt hoặc Chọn hết để sao chép thủ công",
	TextColor3 = COLORS.dim,
	Font = Enum.Font.BuilderSans,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 10,
}, exportPanel)

local exportScroll = new("ScrollingFrame", {
	LayoutOrder = 3,
	Size = UDim2.new(1, 0, 0, 100),
	BackgroundColor3 = COLORS.code,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.XY,
	ScrollingDirection = Enum.ScrollingDirection.XY,
	ScrollBarThickness = 6,
	BorderSizePixel = 0,
	ZIndex = 10,
}, exportPanel)
new("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, exportScroll)
corner(exportScroll, 4)

local exportBox = new("TextBox", {
	Size = UDim2.new(),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundTransparency = 1,
	Text = "",
	MultiLine = true,
	ClearTextOnFocus = false,
	TextEditable = true,
	TextColor3 = COLORS.text,
	Font = Enum.Font.RobotoMono,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	ZIndex = 11,
}, exportScroll)

local openBtn = button("Scanner", gui, 92, COLORS.accent)
openBtn.Position = UDim2.new(0, 12, 0.5, -14)
openBtn.Visible = false
makeDraggable(openBtn, openBtn)

local minimized = false
local fullSize = main.Size

local function setOpen(open)
	main.Visible = open
	openBtn.Visible = not open
end

closeBtn.Activated:Connect(function()
	setOpen(false)
end)

openBtn.Activated:Connect(function()
	setOpen(true)
end)

minBtn.Activated:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	exportPanel.Visible = false
	if minimized then
		fullSize = main.Size
		sizeLimit.MaxSize = Vector2.new(680, 34)
		main.Size = UDim2.new(fullSize.X.Scale, fullSize.X.Offset, 0, 34)
	else
		sizeLimit.MaxSize = Vector2.new(680, 540)
		main.Size = fullSize
	end
	minBtn.Text = minimized and "+" or "–"
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == TOGGLE_KEY then
		setOpen(not main.Visible)
	end
end)

local function safeGet(inst, prop)
	local ok, v = pcall(function()
		return inst[prop]
	end)
	return ok and v or nil
end

local function safeCall(fn, ...)
	local ok, res = pcall(fn, ...)
	return ok and res or nil
end

local function fmtV3(v)
	return ("(%.2f, %.2f, %.2f)"):format(v.X, v.Y, v.Z)
end

local function fmtColor3(c)
	return ("rgb(%d,%d,%d)"):format(
		math.round(c.R * 255),
		math.round(c.G * 255),
		math.round(c.B * 255)
	)
end

local function oneLine(s)
	return (tostring(s):gsub("\r?\n", "\\n"))
end

local function serializeValue(val, depth, visited)
	depth = depth or 0
	visited = visited or {}

	local t = typeof(val)
	if t == "nil" then
		return "nil"
	elseif t == "boolean" or t == "number" then
		return tostring(val)
	elseif t == "string" then
		local s = oneLine(val)
		if #s > 220 then
			s = s:sub(1, 220) .. "..."
		end
		return '"' .. s .. '"'
	elseif t == "Vector3" then
		return "V3" .. fmtV3(val)
	elseif t == "Vector2" then
		return ("V2(%.2f, %.2f)"):format(val.X, val.Y)
	elseif t == "Color3" then
		return fmtColor3(val)
	elseif t == "BrickColor" then
		return "BrickColor(" .. val.Name .. ")"
	elseif t == "CFrame" then
		return "CF" .. fmtV3(val.Position)
	elseif t == "UDim2" then
		return ("UDim2(%.2f,%d, %.2f,%d)"):format(val.X.Scale, val.X.Offset, val.Y.Scale, val.Y.Offset)
	elseif t == "Instance" then
		local full = safeCall(val.GetFullName, val)
		return "<" .. val.ClassName .. ":" .. (full or val.Name) .. ">"
	elseif t == "EnumItem" then
		return tostring(val)
	elseif t == "function" then
		local info = debug and safeCall(debug.info, val, "sl")
		return info and ("<fn:" .. tostring(info) .. ">") or "<function>"
	elseif t == "table" then
		if visited[val] then
			return "<circular>"
		end
		if depth >= MAX_TABLE_DEPTH then
			return "{...}"
		end
		visited[val] = true
		local parts = {}
		local count = 0
		for k, v in pairs(val) do
			count += 1
			if count > MAX_TABLE_KEYS then
				table.insert(parts, "...(+more)")
				break
			end
			local ks = type(k) == "string" and k or ("[" .. tostring(k) .. "]")
			table.insert(parts, ks .. "=" .. serializeValue(v, depth + 1, visited))
		end
		visited[val] = nil
		return "{" .. table.concat(parts, ", ") .. "}"
	end

	return oneLine(tostring(val))
end

local function describeProps(inst)
	local out = {}
	local function add(k, v)
		if v ~= nil and v ~= "" then
			table.insert(out, k .. "=" .. tostring(v))
		end
	end

	if inst:IsA("ValueBase") then
		local v = safeGet(inst, "Value")
		add("Value", v ~= nil and serializeValue(v) or nil)
	end
	if inst:IsA("BasePart") then
		add("Pos", fmtV3(inst.Position))
		add("Size", fmtV3(inst.Size))
		add("Anchored", inst.Anchored)
		add("CanCollide", inst.CanCollide)
		add("Color", fmtColor3(inst.Color))
		if inst.Transparency > 0 then
			add("Trans", ("%.2f"):format(inst.Transparency))
		end
		add("Mat", inst.Material.Name)
	end
	if inst:IsA("MeshPart") then
		add("MeshId", inst.MeshId)
		add("TexId", inst.TextureID)
	elseif inst:IsA("SpecialMesh") then
		add("MeshType", inst.MeshType.Name)
		add("MeshId", inst.MeshId)
		add("TexId", inst.TextureId)
	end
	if inst:IsA("Model") and inst.PrimaryPart then
		add("PrimaryPart", inst.PrimaryPart.Name)
	end
	if inst:IsA("Humanoid") then
		add("HP", ("%.0f/%.0f"):format(inst.Health, inst.MaxHealth))
		add("Speed", inst.WalkSpeed)
		add("Jump", inst.JumpPower)
	end
	if inst:IsA("Player") then
		add("UserId", inst.UserId)
		add("Display", inst.DisplayName)
		add("Team", inst.Team and inst.Team.Name or nil)
	end
	if inst:IsA("Team") then
		add("Color", inst.TeamColor.Name)
		add("Auto", inst.AutoAssignable)
	end
	if inst:IsA("GuiObject") then
		add("Visible", inst.Visible)
		add("Pos2D", ("(%.0f,%.0f)"):format(inst.AbsolutePosition.X, inst.AbsolutePosition.Y))
		add("Size2D", ("(%.0f,%.0f)"):format(inst.AbsoluteSize.X, inst.AbsoluteSize.Y))
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		add("Text", '"' .. oneLine(inst.Text) .. '"')
	end
	if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
		add("Image", inst.Image)
	end
	if inst:IsA("Decal") or inst:IsA("Texture") then
		add("Texture", inst.Texture)
	end
	if inst:IsA("Sound") then
		add("SoundId", inst.SoundId)
		add("Vol", ("%.2f"):format(inst.Volume))
		add("Loop", inst.Looped)
		if inst.IsPlaying then
			add("Playing", true)
		end
	end
	if inst:IsA("Animation") then
		add("AnimId", inst.AnimationId)
	end
	if inst:IsA("Tool") then
		add("Tip", safeGet(inst, "ToolTip"))
	end
	if inst:IsA("ProximityPrompt") then
		add("Action", '"' .. oneLine(inst.ActionText) .. '"')
		add("Obj", '"' .. oneLine(inst.ObjectText) .. '"')
		add("Hold", inst.HoldDuration)
		add("Dist", inst.MaxActivationDistance)
	end
	if inst:IsA("ClickDetector") then
		add("Dist", inst.MaxActivationDistance)
	end
	if inst:IsA("Light") then
		add("Bright", inst.Brightness)
		add("Color", fmtColor3(inst.Color))
		add("On", inst.Enabled)
	end
	if inst:IsA("ParticleEmitter") then
		add("On", inst.Enabled)
		add("Rate", inst.Rate)
		add("Tex", inst.Texture)
	end

	return table.concat(out, "  ")
end

local function describeAttrs(inst)
	local attrs = safeCall(inst.GetAttributes, inst)
	if not attrs or next(attrs) == nil then
		return ""
	end
	local out = {}
	for k, v in pairs(attrs) do
		table.insert(out, "@" .. k .. "=" .. serializeValue(v))
	end
	table.sort(out)
	return table.concat(out, "  ")
end

local function describeTags(inst)
	local tags = safeCall(CollectionService.GetTags, CollectionService, inst)
	if not tags or #tags == 0 then
		return ""
	end
	local out = {}
	for _, t in ipairs(tags) do
		table.insert(out, "#" .. t)
	end
	table.sort(out)
	return table.concat(out, " ")
end

local function readScriptSource(inst)
	local ok, src = pcall(function()
		return inst.Source
	end)
	if ok and type(src) == "string" then
		if src == "" then
			return true, "<empty>"
		end
		if SOURCE_MAX > 0 and #src > SOURCE_MAX then
			return true, src:sub(1, SOURCE_MAX) .. "\n... (truncated at SOURCE_MAX)"
		end
		return true, src
	end

	if EX.decompile then
		local dOk, dOut = pcall(EX.decompile, inst)
		if dOk and type(dOut) == "string" and dOut ~= "" then
			if SOURCE_MAX > 0 and #dOut > SOURCE_MAX then
				dOut = dOut:sub(1, SOURCE_MAX) .. "\n... (truncated at SOURCE_MAX)"
			end
			return true, dOut
		end
	end

	return false, "<no .Source access in runtime context>"
end

local function readModuleData(inst)
	local ok, result = pcall(require, inst)
	if not ok then
		return false, "<require err: " .. oneLine(result) .. ">"
	end
	return true, serializeValue(result, 0, {})
end

local REMOTE_CLASSES = {
	RemoteEvent = true,
	RemoteFunction = true,
	UnreliableRemoteEvent = true,
	BindableEvent = true,
	BindableFunction = true,
}

local function matchesFilter(inst, filterText, exactClass, attrText)
	if exactClass ~= "" and inst.ClassName:lower() ~= exactClass then
		return false
	end
	if filterText ~= "" then
		local nameMatch = inst.Name:lower():find(filterText, 1, true) ~= nil
		local classMatch = inst.ClassName:lower():find(filterText, 1, true) ~= nil
		local attrMatch = false
		if not nameMatch and not classMatch then
			local attrs = safeCall(inst.GetAttributes, inst)
			if attrs then
				for k, v in pairs(attrs) do
					if tostring(k):lower():find(filterText, 1, true)
						or tostring(v):lower():find(filterText, 1, true) then
						attrMatch = true
						break
					end
				end
			end
		end
		if not (nameMatch or classMatch or attrMatch) then
			return false
		end
	end
	if attrText ~= "" then
		local attrs = safeCall(inst.GetAttributes, inst)
		local found = false
		if attrs then
			for k, v in pairs(attrs) do
				if tostring(k):lower():find(attrText, 1, true)
					or tostring(v):lower():find(attrText, 1, true) then
					found = true
					break
				end
			end
		end
		if not found then
			return false
		end
	end
	return true
end

local function scan(opts, onProgress)
	local buf = {}
	local stats = {
		instances = 0,
		matched = 0,
		scripts = 0,
		modules = 0,
		remotes = 0,
		sourcesRead = 0,
	}

	local filter = opts.filter:lower()
	local exactClass = opts.exactClass:lower()
	local hasFilter = (filter ~= "" or exactClass ~= "" or opts.remotesOnly)
	local yieldStep = opts.fastBatch and 1400 or 350

	local function emit(s)
		buf[#buf + 1] = s
	end

	local function processNode(inst, depth, forceFlatPath)
		if inst == gui then
			return
		end

		stats.instances += 1
		if stats.instances % yieldStep == 0 then
			onProgress(stats)
			if opts.fastBatch then
				RunService.Heartbeat:Wait()
			else
				task.wait()
			end
		end

		if opts.remotesOnly and not REMOTE_CLASSES[inst.ClassName] then
			return
		end

		if not matchesFilter(inst, filter, exactClass, "") then
			return
		end

		stats.matched += 1
		if inst:IsA("LuaSourceContainer") then
			stats.scripts += 1
		end
		if inst:IsA("ModuleScript") then
			stats.modules += 1
		end
		if REMOTE_CLASSES[inst.ClassName] then
			stats.remotes += 1
		end

		local flat = hasFilter or forceFlatPath
		local indent = flat and "" or string.rep("  ", depth)
		local fullName = safeCall(inst.GetFullName, inst) or inst.Name
		local labelName = flat and fullName or inst.Name
		local line = indent .. labelName .. "  [" .. inst.ClassName .. "]"

		if opts.props then
			local p = describeProps(inst)
			if p ~= "" then
				line = line .. "  " .. p
			end
		end
		if opts.attrs then
			local a = describeAttrs(inst)
			if a ~= "" then
				line = line .. "  " .. a
			end
		end
		if opts.tags then
			local t = describeTags(inst)
			if t ~= "" then
				line = line .. "  " .. t
			end
		end
		emit(line)

		if opts.moduleData and inst:IsA("ModuleScript") then
			local _, dataStr = readModuleData(inst)
			emit(indent .. "  ↳ [ModuleData]: " .. dataStr)
		end

		if opts.source and inst:IsA("LuaSourceContainer") then
			local hasAccess, srcText = readScriptSource(inst)
			if hasAccess then
				stats.sourcesRead += 1
				emit(indent .. "  --- BEGIN SOURCE: " .. fullName .. " ---")
				for srcLine in (srcText .. "\n"):gmatch("(.-)\r?\n") do
					emit(indent .. "  | " .. srcLine)
				end
				emit(indent .. "  --- END SOURCE ---")
			else
				emit(indent .. "  ↳ [Source]: " .. srcText)
			end
		end
	end

	local function visitTree(inst, depth)
		if inst == gui then
			return
		end
		local ok, err = pcall(processNode, inst, depth, false)
		if not ok then
			emit(string.rep("  ", depth) .. "<err: " .. tostring(err) .. ">")
		end

		local children = safeCall(inst.GetChildren, inst)
		if children then
			for _, child in ipairs(children) do
				visitTree(child, depth + 1)
			end
		end
	end

	local scopeNames = {}
	for _, s in ipairs(opts.scopes) do
		local root = s.getRoot()
		if root then
			table.insert(scopeNames, s.name)
			emit("")
			emit("==================== " .. s.name .. " ====================")
			if typeof(root) == "Instance" then
				visitTree(root, 0)
			elseif type(root) == "table" then
				for _, item in ipairs(root) do
					if typeof(item) == "Instance" then
						local ok, err = pcall(processNode, item, 0, true)
						if not ok then
							emit("<nil_err: " .. tostring(err) .. ">")
						end
					end
				end
			end
		end
	end

	local header = table.concat({
		"CLIENT SCANNER DUMP v3",
		"Place     : PlaceId " .. tostring(game.PlaceId) .. "  JobId " .. tostring(game.JobId),
		"Player    : " .. player.Name .. " (" .. tostring(player.UserId) .. ")",
		"Time      : " .. os.date("%Y-%m-%d %H:%M:%S"),
		"Scopes    : " .. table.concat(scopeNames, ", "),
		"Filter    : " .. (filter ~= "" and ('"' .. opts.filter .. '"') or "(none)")
			.. (exactClass ~= "" and (" | Class=" .. opts.exactClass) or "")
			.. (opts.remotesOnly and " | RemotesOnly" or ""),
		("Stats     : %d scanned, %d matched, %d scripts (%d modules, %d sources), %d remotes/bindables"):format(
			stats.instances, stats.matched, stats.scripts, stats.modules, stats.sourcesRead, stats.remotes),
		string.rep("-", 64),
	}, "\n")

	return header .. "\n" .. table.concat(buf, "\n"), stats
end

local function utf8SafeEnd(s, j)
	while j > 0 and j < #s do
		local b = s:byte(j + 1)
		if b < 0x80 or b >= 0xC0 then
			break
		end
		j -= 1
	end
	return j
end

local function splitPages(text, max)
	local pages, i, n = {}, 1, #text
	while i <= n do
		local j = math.min(i + max - 1, n)
		if j < n then
			local lastNl = text:sub(i, j):find("\n[^\n]*$")
			if lastNl and lastNl > 1 then
				j = i + lastNl - 1
			else
				j = utf8SafeEnd(text, j)
			end
		end
		table.insert(pages, text:sub(i, j))
		i = j + 1
	end
	return pages
end

local lastDump = ""
local scanning = false
local pages, pageIndex = {}, 1

local function runScan()
	if scanning then
		return
	end

	local scopes = {}
	for _, s in ipairs(scopeToggles) do
		if s.on() then
			table.insert(scopes, s)
		end
	end
	if #scopes == 0 then
		setStatus("Chọn ít nhất 1 phạm vi khả dụng.")
		return
	end

	scanning = true
	scanBtn.Text = "Đang quét..."
	local t0 = os.clock()

	local ok, result, stats = pcall(scan, {
		scopes = scopes,
		props = optProps(),
		attrs = optAttrs(),
		tags = optTags(),
		moduleData = optModule(),
		source = optSource(),
		remotesOnly = optRemotesOnly(),
		fastBatch = optFastBatch(),
		filter = searchBox.Text,
		exactClass = classPresetBox.Text,
	}, function(st)
		setStatus(("Đang quét... %d object (%d khớp)"):format(st.instances, st.matched))
	end)

	scanning = false
	scanBtn.Text = "Quét nhanh"

	if not ok then
		setStatus("Lỗi quét: " .. tostring(result))
		return
	end

	lastDump = result
	if #result > PREVIEW_MAX then
		preview.Text = result:sub(1, utf8SafeEnd(result, PREVIEW_MAX))
			.. "\n\n... (đã rút gọn xem trước — dùng Xuất TXT / Copy All / Lưu .txt để lấy toàn bộ)"
	else
		preview.Text = result
	end
	previewFrame.CanvasPosition = Vector2.zero

	setStatus(("Xong %.2fs: %d obj, %d khớp, %d script (%d src), %d remote, %d KB"):format(
		os.clock() - t0,
		stats.instances,
		stats.matched,
		stats.scripts,
		stats.sourcesRead,
		stats.remotes,
		math.ceil(#result / 1024)
	))
end

scanBtn.Activated:Connect(runScan)

local function showPage(i)
	if #pages == 0 then
		return
	end
	pageIndex = math.clamp(i, 1, #pages)
	exportBox.Text = pages[pageIndex]
	pageLabel.Text = ("Trang %d/%d"):format(pageIndex, #pages)
	exportScroll.CanvasPosition = Vector2.zero
end

exportBtn.Activated:Connect(function()
	if lastDump == "" then
		setStatus("Chưa có dữ liệu — bấm Quét nhanh trước.")
		return
	end
	pages = splitPages(lastDump, PAGE_SIZE)
	showPage(1)
	exportPanel.Visible = true
end)

prevBtn.Activated:Connect(function()
	showPage(pageIndex - 1)
end)

nextBtn.Activated:Connect(function()
	showPage(pageIndex + 1)
end)

backBtn.Activated:Connect(function()
	exportPanel.Visible = false
end)

selectBtn.Activated:Connect(function()
	exportBox:CaptureFocus()
	exportBox.SelectionStart = 1
	exportBox.CursorPosition = #exportBox.Text + 1
end)

exportCopyBtn.Activated:Connect(function()
	if not EX.setclipboard then
		setStatus("Executor không hỗ trợ setclipboard.")
		return
	end
	local txt = exportBox.Text
	if txt == "" then
		return
	end
	local ok, err = pcall(EX.setclipboard, txt)
	setStatus(ok and ("Đã copy trang %d/%d vào clipboard."):format(pageIndex, #pages) or ("Lỗi copy: " .. tostring(err)))
end)

copyBtn.Activated:Connect(function()
	if lastDump == "" then
		setStatus("Chưa có dữ liệu để copy.")
		return
	end
	if not EX.setclipboard then
		setStatus("Executor không hỗ trợ setclipboard — dùng Xuất TXT.")
		return
	end
	local ok, err = pcall(EX.setclipboard, lastDump)
	setStatus(ok and ("Đã copy toàn bộ (%d KB) vào clipboard."):format(math.ceil(#lastDump / 1024)) or ("Lỗi copy: " .. tostring(err)))
end)

saveFileBtn.Activated:Connect(function()
	if lastDump == "" then
		setStatus("Chưa có dữ liệu để lưu.")
		return
	end
	if not EX.writefile then
		setStatus("Executor không hỗ trợ writefile — dùng Xuất TXT.")
		return
	end
	local fileName = ("ClientScanner_%d_%s.txt"):format(tonumber(game.PlaceId) or 0, os.date("%Y%m%d_%H%M%S"))
	local ok, err = pcall(EX.writefile, fileName, lastDump)
	setStatus(ok and ("Đã lưu file: " .. fileName) or ("Lỗi ghi file: " .. tostring(err)))
end)

clearBtn.Activated:Connect(function()
	lastDump = ""
	preview.Text = ""
	pages = {}
	pageIndex = 1
	exportBox.Text = ""
	pageLabel.Text = "Trang 1/1"
	setStatus("Đã xóa bộ nhớ dump hiện tại.")
end)
