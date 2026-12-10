--[[
	SHIN ROBLOX - OBBY BUILDER v2     (LocalScript)
	Đặt vào: StarterPlayer > StarterPlayerScripts
	(Muốn LƯU bền vững: đặt thêm file ShinObbySave.server.lua vào ServerScriptService)

	- 39 vật phẩm, 5 nhóm: Xây | Bẫy | Troll | Chạy | Đồ
	- Tạo -> bản mô phỏng -> chỉnh vị trí / xoay / kích thước / MÀU -> Đặt
	- Lưu tất cả / Tải / Tự lưu. Chạy lại là tự tải những gì đã lưu.
	- RightShift: ẩn / hiện bảng.
	LƯU Ý: vật phẩm là client-side, chỉ mình bạn thấy và chơi.
]]

----------------------------------------------------------------------
-- SERVICES
----------------------------------------------------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Mouse = LocalPlayer:GetMouse()

----------------------------------------------------------------------
-- CẤU HÌNH
----------------------------------------------------------------------
local CONFIG = {
	GREETING_TEXT = "Cảm ơn bạn đã sử dụng, Shin Roblox",
	GREETING_SOUND_ID = "", -- vd "rbxassetid://123456789" nếu bạn tự upload giọng nói
	TTS_VOICE_ID = "1",
	AUTO_LOAD = true,       -- chạy lại tự tải vật phẩm đã lưu

	CARPET_SPEED = 48,
	CARPET_VSPEED = 30,
	BOUNCE_POWER = 95,
	CANNON_POWER = 115,
	GRAPPLE_RANGE = 170,
	GRAPPLE_SPEED = 90,
	MAX_ITEMS = 600,
}

local PALETTE = {
	{ "Gốc", nil },
	{ "Đỏ", Color3.fromRGB(235, 60, 60) },
	{ "Cam", Color3.fromRGB(255, 150, 40) },
	{ "Vàng", Color3.fromRGB(250, 220, 60) },
	{ "Lục", Color3.fromRGB(70, 210, 100) },
	{ "Lam", Color3.fromRGB(60, 140, 240) },
	{ "Tím", Color3.fromRGB(160, 90, 235) },
	{ "Hồng", Color3.fromRGB(250, 110, 190) },
	{ "Trắng", Color3.fromRGB(240, 240, 245) },
	{ "Đen", Color3.fromRGB(55, 55, 65) },
}

----------------------------------------------------------------------
-- HÀM TIỆN ÍCH
----------------------------------------------------------------------
local function cam() return workspace.CurrentCamera end
local function roundTo(n, step) return math.floor(n / step + 0.5) * step end
local function lerpAngle(a, b, t)
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + d * t
end

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
	return c
end

local function stroke(o, color, thick, trans)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick or 1
	s.Transparency = trans or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

local function mkBtn(parent, text, color, size, pos)
	local b = Instance.new("TextButton")
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	if size then b.Size = size end
	if pos then b.Position = pos end
	corner(b, 6)
	b.Parent = parent
	return b
end

local function bindHold(button, onDown, onUp, repeatRate)
	local held = false
	local token = 0
	local function release()
		if held then
			held = false
			token = token + 1
			if onUp then onUp() end
		end
	end
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			held = true
			token = token + 1
			local my = token
			if onDown then onDown() end
			if repeatRate then
				task.spawn(function()
					task.wait(0.3)
					while held and token == my do
						onDown()
						task.wait(repeatRate)
					end
				end)
			end
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then release() end
			end)
		end
	end)
	button.MouseLeave:Connect(release)
end

local function makeDraggable(handle, target, state)
	local dragging = false
	local dragStart, startPos
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = target.Position
			if state then state.moved = false end
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			if state and d.Magnitude > 6 then state.moved = true end
			local gui = target:FindFirstAncestorOfClass("ScreenGui")
			local vs = gui and gui.AbsoluteSize or Vector2.new(800, 600)
			local nx = math.clamp(startPos.X.Offset + d.X, 0, math.max(0, vs.X - target.AbsoluteSize.X))
			local ny = math.clamp(startPos.Y.Offset + d.Y, 0, math.max(0, vs.Y - 30))
			target.Position = UDim2.fromOffset(nx, ny)
		end
	end)
end

----------------------------------------------------------------------
-- DỌN BẢN CŨ + THƯ MỤC
----------------------------------------------------------------------
do
	local old = PlayerGui:FindFirstChild("ShinRobloxHub")
	if old then old:Destroy() end
	for _, n in ipairs({ "ShinObbyItems", "ShinObbyFX" }) do
		local o = workspace:FindFirstChild(n)
		if o then o:Destroy() end
	end
end

local ItemsFolder = Instance.new("Folder")
ItemsFolder.Name = "ShinObbyItems"
ItemsFolder.Parent = workspace

local FX = Instance.new("Folder")
FX.Name = "ShinObbyFX"
FX.Parent = workspace

----------------------------------------------------------------------
-- TRẠNG THÁI
----------------------------------------------------------------------
local S = {
	char = nil, hum = nil, root = nil, alive = false,
	owned = {},
	step = 1,
	repeatMode = false,
	color = nil,
	checkpoint = nil,
	boostUntil = nil, boostBase = nil,
	shieldUntil = 0,
	rideCooldown = 0,
	baseGravity = workspace.Gravity,
	jumpOrig = nil,
}
local Ride = { model = nil, up = false, down = false }
local Updaters = {}
local Placed = {}
local Timers = {}

local refreshCounts
local cancelPlacing
local stopRide
local markDirty

----------------------------------------------------------------------
-- GUI GỐC + THÔNG BÁO
----------------------------------------------------------------------
local Gui = Instance.new("ScreenGui")
Gui.Name = "ShinRobloxHub"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.DisplayOrder = 50
Gui.Parent = PlayerGui

local Toast = Instance.new("TextLabel")
Toast.Name = "Toast"
Toast.AnchorPoint = Vector2.new(0.5, 0)
Toast.Position = UDim2.new(0.5, 0, 0, 8)
Toast.Size = UDim2.fromOffset(0, 28)
Toast.AutomaticSize = Enum.AutomaticSize.X
Toast.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
Toast.BackgroundTransparency = 0.15
Toast.TextColor3 = Color3.new(1, 1, 1)
Toast.Font = Enum.Font.GothamBold
Toast.TextSize = 13
Toast.Visible = false
Toast.ZIndex = 20
corner(Toast, 8)
stroke(Toast, Color3.fromRGB(140, 110, 255), 1, 0.3)
do
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = Toast
end
Toast.Parent = Gui

local toastToken = 0
local function notify(text)
	toastToken = toastToken + 1
	local my = toastToken
	Toast.Text = text
	Toast.Visible = true
	Toast.BackgroundTransparency = 0.15
	Toast.TextTransparency = 0
	task.delay(3, function()
		if my == toastToken then
			TweenService:Create(Toast, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.delay(0.45, function()
				if my == toastToken then Toast.Visible = false end
			end)
		end
	end)
end

----------------------------------------------------------------------
-- GIỌNG NÓI
----------------------------------------------------------------------
local function speak(text)
	task.spawn(function()
		if CONFIG.GREETING_SOUND_ID ~= "" then
			pcall(function()
				local s = Instance.new("Sound")
				s.SoundId = CONFIG.GREETING_SOUND_ID
				s.Volume = 1
				s.Parent = SoundService
				s:Play()
				Debris:AddItem(s, 20)
			end)
			return
		end
		pcall(function()
			local holder = Instance.new("Folder")
			holder.Name = "ShinVoice"
			holder.Parent = SoundService
			local tts = Instance.new("AudioTextToSpeech")
			tts.Text = text
			tts.VoiceId = CONFIG.TTS_VOICE_ID
			tts.Volume = 1
			tts.Parent = holder
			local out = Instance.new("AudioDeviceOutput")
			out.Parent = holder
			local wire = Instance.new("Wire")
			wire.SourceInstance = tts
			wire.TargetInstance = out
			wire.Parent = holder
			task.wait(1.5)
			tts:Play()
			Debris:AddItem(holder, 20)
		end)
	end)
end

----------------------------------------------------------------------
-- NHÂN VẬT / VA CHẠM / UPDATER
----------------------------------------------------------------------
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.MaxParts = 1

local function touching(part)
	if not S.char or not S.alive then return false end
	local ok, res = pcall(function()
		return workspace:GetPartsInPart(part, overlap)
	end)
	return ok and res ~= nil and #res > 0
end

local function addUpdater(model, fn)
	local list = Updaters[model]
	if not list then
		list = {}
		Updaters[model] = list
		model.Destroying:Connect(function() Updaters[model] = nil end)
	end
	table.insert(list, fn)
end

local function killPlayer()
	if os.clock() < S.shieldUntil then return end
	if S.hum and S.hum.Health > 0 then
		S.hum.Health = 0
		pcall(function() S.hum:ChangeState(Enum.HumanoidStateType.Dead) end)
	end
end

local function launch(v)
	if S.root then
		S.root.AssemblyLinearVelocity = v
		pcall(function() S.hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
	end
end

local function knock(from, hpow, vpow)
	if not S.root then return end
	local d = S.root.Position - from
	d = Vector3.new(d.X, 0, d.Z)
	if d.Magnitude < 0.1 then d = -S.root.CFrame.LookVector end
	launch(d.Unit * hpow + Vector3.new(0, vpow, 0))
end

local function P(parent, name, size, cf, color, mat, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = (typeof(cf) == "Vector3") and CFrame.new(cf) or cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in pairs(props) do p[k] = v end
	end
	p.Parent = parent
	return p
end

-- Part có thể đổi màu (shade = độ sáng tương đối)
local function T(parent, name, size, cf, color, shade, mat, props)
	local p = P(parent, name, size, cf, color, mat, props)
	p:SetAttribute("Tint", shade or 1)
	p:SetAttribute("Def", color)
	return p
end

local function newModel(name)
	local m = Instance.new("Model")
	m.Name = name
	return m
end

local function applyColor(model, col)
	model:SetAttribute("UserColor", col)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local sh = d:GetAttribute("Tint")
			if sh then
				if col then
					d.Color = Color3.new(math.min(col.R * sh, 1), math.min(col.G * sh, 1), math.min(col.B * sh, 1))
				else
					d.Color = d:GetAttribute("Def")
				end
			end
		end
	end
end

local function finish(m)
	local cf, size = m:GetBoundingBox()
	local shift = Vector3.new(-cf.Position.X, -(cf.Position.Y - size.Y / 2), -cf.Position.Z)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.Position = d.Position + shift end
	end
	m.WorldPivot = CFrame.new(0, size.Y / 2, 0)
	m:SetAttribute("H", size.Y)
	return m
end

local function mkHit(m, size, yb, xo, zo)
	local s = m:GetScale()
	local H = m:GetAttribute("H") or 1
	local h = Instance.new("Part")
	h.Name = "Hit"
	h.Anchored = true
	h.CanCollide = false
	h.CanQuery = false
	h.CanTouch = false
	h.Transparency = 1
	h.Size = size * s
	h.CFrame = m:GetPivot() * CFrame.new((xo or 0) * s, (yb + size.Y / 2 - H / 2) * s, (zo or 0) * s)
	h.Parent = m
	return h
end

-- Hitbox đặt ngay trên mặt một part
local function mkHitOn(m, part, size)
	local s = m:GetScale()
	local h = Instance.new("Part")
	h.Name = "Hit"
	h.Anchored = true
	h.CanCollide = false
	h.CanQuery = false
	h.CanTouch = false
	h.Transparency = 1
	h.Size = size * s
	h.CFrame = part.CFrame * CFrame.new(0, part.Size.Y / 2 + size.Y * s / 2 - 0.2, 0)
	h.Parent = m
	return h
end

local function killZone(m, size, yb, xo, zo)
	local hit = mkHit(m, size, yb, xo, zo)
	addUpdater(m, function()
		if touching(hit) then killPlayer() end
	end)
	return hit
end

-- Bộ quay/lắc chung: các part có attribute `tag` quay quanh part "Core"
local function makeSpin(m, tag, axis, speed, onHit, swing)
	local parts = {}
	for _, p in ipairs(m:GetChildren()) do
		if p:GetAttribute(tag) then table.insert(parts, p) end
	end
	local core = m:FindFirstChild("Core") or parts[1]
	local baseCF = core.CFrame
	local rel = {}
	for _, p in ipairs(parts) do rel[p] = baseCF:ToObjectSpace(p.CFrame) end
	local t0 = os.clock()
	local cd = 0
	addUpdater(m, function()
		local t = os.clock() - t0
		local a = swing and (math.sin(t * speed) * swing) or (t * speed)
		local rotCF = baseCF * CFrame.Angles(axis.X * a, axis.Y * a, axis.Z * a)
		for _, p in ipairs(parts) do p.CFrame = rotCF * rel[p] end
		if onHit and S.alive and os.clock() > cd then
			for _, p in ipairs(parts) do
				if touching(p) then
					cd = os.clock() + 0.8
					onHit(p, rotCF, baseCF)
					break
				end
			end
		end
	end)
end

----------------------------------------------------------------------
-- HIỆU ỨNG THỜI GIAN (tốc độ, nhảy, trọng lực...)
----------------------------------------------------------------------
local function timed(key, dur, apply, revert)
	Timers[key] = (Timers[key] or 0) + 1
	local my = Timers[key]
	pcall(apply)
	task.delay(dur, function()
		if Timers[key] == my then pcall(revert) end
	end)
end

local function endBoost()
	if S.boostBase and S.hum then
		pcall(function() S.hum.WalkSpeed = S.boostBase end)
	end
	S.boostBase = nil
	S.boostUntil = nil
end

local function startBoost(mult, dur)
	if not S.hum or Ride.model then return end
	if not S.boostBase then S.boostBase = S.hum.WalkSpeed end
	S.hum.WalkSpeed = S.boostBase * mult
	S.boostUntil = os.clock() + dur
end

local function jumpBoost(mult, dur)
	local h = S.hum
	if not h then return end
	local useP = h.UseJumpPower
	if not S.jumpOrig then S.jumpOrig = useP and h.JumpPower or h.JumpHeight end
	timed("jump", dur, function()
		if useP then h.JumpPower = S.jumpOrig * mult else h.JumpHeight = S.jumpOrig * mult end
	end, function()
		if useP then h.JumpPower = S.jumpOrig else h.JumpHeight = S.jumpOrig end
		S.jumpOrig = nil
	end)
end

local function gravityFor(mult, dur)
	timed("grav", dur, function() workspace.Gravity = S.baseGravity * mult end,
		function() workspace.Gravity = S.baseGravity end)
end

local function shieldFor(dur)
	S.shieldUntil = os.clock() + dur
	if S.char then
		local ff = Instance.new("ForceField")
		ff.Parent = S.char
		Debris:AddItem(ff, dur)
	end
end

local function shakeFor(dur)
	task.spawn(function()
		local t0 = os.clock()
		local h = S.hum
		while h and os.clock() - t0 < dur do
			h.CameraOffset = Vector3.new((math.random() - 0.5) * 2, (math.random() - 0.5) * 2, 0)
			RunService.Heartbeat:Wait()
		end
		if h then h.CameraOffset = Vector3.zero end
	end)
end

local function confetti(pos)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.one
	a.Position = pos
	a.Parent = FX
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Lifetime = NumberRange.new(1.5, 2.5)
	e.Speed = NumberRange.new(25, 45)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -40, 0)
	e.Size = NumberSequence.new(0.5)
	e.LightEmission = 0.5
	e.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
		ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 220, 60)),
		ColorSequenceKeypoint.new(0.66, Color3.fromRGB(80, 220, 120)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 160, 255)),
	})
	e.Parent = a
	e:Emit(80)
	Debris:AddItem(a, 3)
end

local function trollEffect()
	if not S.root or not S.alive then return end
	local fx = math.random(1, 7)
	if fx == 1 then
		notify("TROLL! Bay lên trời!")
		launch(Vector3.new(0, 140, 0))
	elseif fx == 2 then
		notify("TROLL! Văng xa!")
		local a = math.random() * math.pi * 2
		launch(Vector3.new(math.cos(a) * 90, 45, math.sin(a) * 90))
	elseif fx == 3 then
		notify("TROLL! Xoay tròn!")
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 1.5 and S.root do
				S.root.CFrame = S.root.CFrame * CFrame.Angles(0, 0.45, 0)
				RunService.Heartbeat:Wait()
			end
		end)
	elseif fx == 4 then
		notify("TROLL! Chậm như rùa!")
		startBoost(0.25, 5)
	elseif fx == 5 then
		notify("TROLL! Mất trọng lực!")
		gravityFor(0.2, 6)
		launch(Vector3.new(0, 40, 0))
	elseif fx == 6 then
		notify("TROLL! Đe rơi xuống!")
		local a = Instance.new("Part")
		a.Size = Vector3.new(4, 2.5, 3)
		a.Material = Enum.Material.Metal
		a.Color = Color3.fromRGB(40, 40, 45)
		a.Position = S.root.Position + Vector3.new(0, 35, 0)
		a.Parent = FX
		Debris:AddItem(a, 6)
	else
		notify("TROLL! Chóng mặt!")
		shakeFor(2.5)
	end
end

----------------------------------------------------------------------
-- THẢM BAY (RIDE)
----------------------------------------------------------------------
local RideFrame = Instance.new("Frame")
RideFrame.Name = "RidePanel"
RideFrame.AnchorPoint = Vector2.new(1, 0.5)
RideFrame.Position = UDim2.new(1, -10, 0.5, 0)
RideFrame.Size = UDim2.fromOffset(80, 128)
RideFrame.BackgroundTransparency = 1
RideFrame.Visible = false
RideFrame.Parent = Gui

do
	local bUp = mkBtn(RideFrame, "Lên", Color3.fromRGB(60, 130, 220), UDim2.fromOffset(80, 38), UDim2.fromOffset(0, 0))
	local bDown = mkBtn(RideFrame, "Hạ", Color3.fromRGB(220, 130, 60), UDim2.fromOffset(80, 38), UDim2.fromOffset(0, 44))
	local bOff = mkBtn(RideFrame, "Rời thảm", Color3.fromRGB(190, 60, 60), UDim2.fromOffset(80, 38), UDim2.fromOffset(0, 88))
	bindHold(bUp, function() Ride.up = true end, function() Ride.up = false end)
	bindHold(bDown, function() Ride.down = true end, function() Ride.down = false end)
	bOff.Activated:Connect(function()
		if stopRide then stopRide() end
	end)
end

local controls = nil
task.spawn(function()
	pcall(function()
		local ps = LocalPlayer:WaitForChild("PlayerScripts", 10)
		local pm = ps and ps:WaitForChild("PlayerModule", 10)
		if pm then controls = require(pm):GetControls() end
	end)
end)

local function getMoveDir()
	if controls then
		local ok, mv = pcall(function() return controls:GetMoveVector() end)
		if ok and mv and mv.Magnitude > 0.05 then
			local cf = cam().CFrame
			local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
			if look.Magnitude > 0.01 and right.Magnitude > 0.01 then
				local v = right.Unit * mv.X + look.Unit * (-mv.Z)
				if v.Magnitude > 1 then v = v.Unit end
				return v
			end
		end
	end
	if S.hum then
		local md = S.hum.MoveDirection
		return Vector3.new(md.X, 0, md.Z)
	end
	return Vector3.zero
end

local function startRide(model)
	if Ride.model or not S.alive or not S.root or not S.hum then return end
	local base = model:FindFirstChild("Carpet")
	if not base then return end
	endBoost()
	local pivot = model:GetPivot()
	local _, yaw = pivot:ToOrientation()
	Ride.model = model
	Ride.yaw = yaw
	Ride.pos = pivot.Position
	Ride.prevWS = S.hum.WalkSpeed
	Ride.topOffset = pivot:ToObjectSpace(base.CFrame).Y + base.Size.Y / 2
	local hip = (S.hum.RigType == Enum.HumanoidRigType.R6) and 2 or S.hum.HipHeight
	Ride.stand = hip + S.root.Size.Y / 2 + 0.1
	S.hum.WalkSpeed = 0
	pcall(function() S.hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) end)
	RideFrame.Visible = true
	notify("Đang bay thảm: joystick/WASD, Space/Lên, Ctrl/Hạ")
end

stopRide = function()
	if not Ride.model then return end
	Ride.model = nil
	Ride.up = false
	Ride.down = false
	RideFrame.Visible = false
	S.rideCooldown = os.clock() + 1.5
	if S.hum then
		pcall(function()
			S.hum.WalkSpeed = Ride.prevWS or 16
			S.hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		end)
	end
end

local function rideStep(m, dt)
	if not S.alive or not S.root then
		stopRide()
		return
	end
	local mv = getMoveDir()
	local vert = 0
	local typing = UserInputService:GetFocusedTextBox() ~= nil
	if Ride.up or (not typing and UserInputService:IsKeyDown(Enum.KeyCode.Space)) then vert = vert + 1 end
	if Ride.down or (not typing and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.C))) then vert = vert - 1 end
	Ride.pos = Ride.pos + (Vector3.new(mv.X, 0, mv.Z) * CONFIG.CARPET_SPEED
		+ Vector3.new(0, vert * CONFIG.CARPET_VSPEED, 0)) * dt
	if mv.Magnitude > 0.1 then
		Ride.yaw = lerpAngle(Ride.yaw, math.atan2(-mv.X, -mv.Z), math.min(1, dt * 8))
	end
	local cf = CFrame.new(Ride.pos) * CFrame.Angles(0, Ride.yaw, 0)
	m:PivotTo(cf)
	S.root.CFrame = cf * CFrame.new(0, Ride.topOffset + Ride.stand, 0)
	S.root.AssemblyLinearVelocity = Vector3.zero
	S.root.AssemblyAngularVelocity = Vector3.zero
end

----------------------------------------------------------------------
-- SÚNG (TOOL)
----------------------------------------------------------------------
local TOOLNAME = { gun = "Súng bắn", grapple = "Súng móc" }

local function gunDesc(kind)
	local main = (kind == "gun") and Color3.fromRGB(45, 45, 58) or Color3.fromRGB(40, 85, 55)
	local acc = (kind == "gun") and Color3.fromRGB(0, 220, 255) or Color3.fromRGB(255, 170, 0)
	local d = {
		{ name = "Handle", size = Vector3.new(0.6, 0.9, 2.6), off = CFrame.new(0, 0, 0), color = main, mat = Enum.Material.Metal },
		{ name = "Barrel", size = Vector3.new(0.35, 0.35, 1.5), off = CFrame.new(0, 0.1, -2), color = Color3.fromRGB(150, 150, 162), mat = Enum.Material.Metal },
		{ name = "Grip", size = Vector3.new(0.5, 1.1, 0.6), off = CFrame.new(0, -0.9, 0.8) * CFrame.Angles(math.rad(-15), 0, 0), color = Color3.fromRGB(110, 70, 40), mat = Enum.Material.Wood },
		{ name = "Glow", size = Vector3.new(0.3, 0.3, 0.8), off = CFrame.new(0, 0.55, -0.4), color = acc, mat = Enum.Material.Neon },
	}
	if kind == "grapple" then
		table.insert(d, { name = "Hook", size = Vector3.new(0.8, 0.8, 0.8), off = CFrame.new(0, 0.1, -3), color = acc, mat = Enum.Material.Neon })
		table.insert(d, { name = "Coil", size = Vector3.new(1, 1, 1), off = CFrame.new(0, 0.6, 0.9), color = Color3.fromRGB(190, 190, 200), mat = Enum.Material.Metal, shape = Enum.PartType.Ball })
	end
	return d
end

local function shotEffects(origin, endPos, res, color)
	local len = (endPos - origin).Magnitude
	if len < 0.5 then return end
	local t = Instance.new("Part")
	t.Anchored = true
	t.CanCollide = false
	t.CanQuery = false
	t.CanTouch = false
	t.Material = Enum.Material.Neon
	t.Color = color
	t.Size = Vector3.new(0.14, 0.14, len)
	t.CFrame = CFrame.lookAt(origin, endPos) * CFrame.new(0, 0, -len / 2)
	t.Parent = FX
	TweenService:Create(t, TweenInfo.new(0.18), { Transparency = 1, Size = Vector3.new(0.02, 0.02, len) }):Play()
	Debris:AddItem(t, 0.3)
	if res then
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		b.Anchored = true
		b.CanCollide = false
		b.CanQuery = false
		b.CanTouch = false
		b.Material = Enum.Material.Neon
		b.Color = color
		b.Size = Vector3.new(0.6, 0.6, 0.6)
		b.Position = res.Position
		b.Parent = FX
		TweenService:Create(b, TweenInfo.new(0.25), { Size = Vector3.new(2.6, 2.6, 2.6), Transparency = 1 }):Play()
		Debris:AddItem(b, 0.35)
	end
end

local function makeTool(kind)
	local desc = gunDesc(kind)
	local tool = Instance.new("Tool")
	tool.Name = TOOLNAME[kind]
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.ToolTip = (kind == "gun") and "Bấm để bắn" or "Bấm để móc - bấm lần nữa để nhả"
	tool.GripPos = Vector3.new(0, -0.9, 0.8)
	local handle
	for i, d in ipairs(desc) do
		local p = Instance.new("Part")
		p.Name = d.name
		p.Size = d.size
		p.Color = d.color
		p.Material = d.mat
		p.CanCollide = false
		p.Massless = true
		p.Anchored = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if d.shape then p.Shape = d.shape end
		if i == 1 then
			handle = p
		else
			local w = Instance.new("Weld")
			w.Part0 = handle
			w.Part1 = p
			w.C0 = d.off
			w.Parent = p
		end
		p.Parent = tool
	end

	if kind == "gun" then
		local last = 0
		tool.Activated:Connect(function()
			local now = os.clock()
			if now - last < 0.15 then return end
			last = now
			if not S.root or not S.alive then return end
			local origin = (handle.CFrame * CFrame.new(0, 0.1, -2.8)).Position
			local d = Mouse.Hit.Position - origin
			if d.Magnitude < 1 then d = S.root.CFrame.LookVector * 100 end
			d = d.Unit
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { S.char, FX }
			local res = workspace:Raycast(origin, d * 400, rp)
			local endPos = res and res.Position or (origin + d * 400)
			shotEffects(origin, endPos, res, Color3.fromRGB(0, 220, 255))
			if res and res.Instance and not res.Instance.Anchored then
				local mdl = res.Instance:FindFirstAncestorOfClass("Model")
				if not (mdl and mdl:FindFirstChildOfClass("Humanoid")) then
					pcall(function()
						res.Instance:ApplyImpulseAtPosition(d * res.Instance.AssemblyMass * 40, res.Position)
					end)
				end
			end
		end)
	else
		local tip = Instance.new("Attachment")
		tip.Position = Vector3.new(0, 0.1, -3)
		tip.Parent = handle
		local hook = nil

		local function stopHook(boost)
			if not hook then return end
			local h = hook
			hook = nil
			if h.conn then h.conn:Disconnect() end
			for _, o in ipairs({ h.anchor, h.lv, h.att, h.beam }) do
				if o then o:Destroy() end
			end
			if boost and S.root then
				S.root.AssemblyLinearVelocity = (h.lastDir or Vector3.zero) * 30 + Vector3.new(0, 28, 0)
			end
		end

		tool.Activated:Connect(function()
			if hook then
				stopHook(false)
				return
			end
			if not S.root or not S.alive then return end
			local origin = handle.Position
			local d = Mouse.Hit.Position - origin
			if d.Magnitude < 1 then return end
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { S.char, FX }
			local res = workspace:Raycast(origin, d.Unit * CONFIG.GRAPPLE_RANGE, rp)
			if not res then
				notify("Không có điểm để móc (quá xa)")
				return
			end
			local h = { lastDir = Vector3.zero }
			hook = h
			local anchor = Instance.new("Part")
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.CanQuery = false
			anchor.CanTouch = false
			anchor.Transparency = 1
			anchor.Size = Vector3.new(0.3, 0.3, 0.3)
			anchor.Position = res.Position
			anchor.Parent = FX
			local att1 = Instance.new("Attachment")
			att1.Parent = anchor
			local beam = Instance.new("Beam")
			beam.Attachment0 = tip
			beam.Attachment1 = att1
			beam.Width0 = 0.15
			beam.Width1 = 0.15
			beam.FaceCamera = true
			beam.LightEmission = 0.4
			beam.Color = ColorSequence.new(Color3.fromRGB(235, 235, 235))
			beam.Parent = handle
			local att0 = Instance.new("Attachment")
			att0.Parent = S.root
			local lv = Instance.new("LinearVelocity")
			lv.Attachment0 = att0
			lv.MaxForce = 1e7
			lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
			lv.RelativeTo = Enum.ActuatorRelativeTo.World
			lv.VectorVelocity = Vector3.zero
			lv.Parent = S.root
			h.anchor, h.att, h.beam, h.lv = anchor, att0, beam, lv
			shotEffects(origin, res.Position, res, Color3.fromRGB(255, 170, 0))
			local t0 = os.clock()
			h.conn = RunService.Heartbeat:Connect(function()
				local root = S.root
				if not root or not S.alive then
					stopHook(false)
					return
				end
				local to = res.Position - root.Position
				if to.Magnitude < 5 or os.clock() - t0 > 5 then
					h.lastDir = (to.Magnitude > 0.1) and to.Unit or Vector3.zero
					stopHook(true)
					return
				end
				h.lastDir = to.Unit
				lv.VectorVelocity = to.Unit * CONFIG.GRAPPLE_SPEED
			end)
		end)
		tool.Unequipped:Connect(function() stopHook(false) end)
		tool.Destroying:Connect(function() stopHook(false) end)
	end
	return tool
end

local function hasTool(name)
	local bp = LocalPlayer:FindFirstChild("Backpack")
	if bp and bp:FindFirstChild(name) then return true end
	if S.char and S.char:FindFirstChild(name) then return true end
	return false
end

local function giveTool(kind, silent)
	local name = TOOLNAME[kind]
	S.owned[kind] = true
	if hasTool(name) then return end
	local bp = LocalPlayer:FindFirstChild("Backpack") or LocalPlayer:WaitForChild("Backpack", 5)
	if not bp then return end
	local tool = makeTool(kind)
	tool.Parent = bp
	if not silent then
		notify("Đã nhận: " .. name)
		pcall(function() S.hum:EquipTool(tool) end)
	end
end

local function removeTool(kind)
	S.owned[kind] = nil
	local name = TOOLNAME[kind]
	local bp = LocalPlayer:FindFirstChild("Backpack")
	if bp and bp:FindFirstChild(name) then bp[name]:Destroy() end
	if S.char and S.char:FindFirstChild(name) then S.char[name]:Destroy() end
end

----------------------------------------------------------------------
-- ĐỊNH NGHĨA VẬT PHẨM  (cat: xay | bay | troll | chay | do)
----------------------------------------------------------------------
local ITEMS = {}
local function add(def) table.insert(ITEMS, def) end
local function noop() end

------------------------------ XÂY ------------------------------------
add({ id = "stairs", name = "Cầu thang", cat = "xay",
	build = function()
		local m = newModel("Cầu thang")
		for i = 1, 10 do
			T(m, "Step" .. i, Vector3.new(8, i, 2.2), CFrame.new(0, i / 2, -(i - 0.5) * 2.2),
				Color3.fromRGB(80 + i * 9, 120 + i * 6, 235 - i * 8), 0.55 + i * 0.045)
		end
		return finish(m)
	end, activate = noop })

add({ id = "spiral", name = "Cầu thang xoắn", cat = "xay",
	build = function()
		local m = newModel("Cầu thang xoắn")
		T(m, "Pole", Vector3.new(2, 17, 2), Vector3.new(0, 8.5, 0), Color3.fromRGB(90, 90, 110), 0.6, Enum.Material.Metal)
		for i = 0, 15 do
			local th = i * math.rad(24)
			T(m, "S" .. i, Vector3.new(7, 0.8, 3.4),
				CFrame.new(math.cos(th) * 5.5, 0.4 + i, math.sin(th) * 5.5) * CFrame.Angles(0, -th, 0),
				Color3.fromRGB(120, 200, 255 - i * 6), 0.6 + i * 0.026)
		end
		return finish(m)
	end, activate = noop })

add({ id = "platform", name = "Ván phẳng", cat = "xay",
	build = function()
		local m = newModel("Ván phẳng")
		T(m, "Plat", Vector3.new(10, 1, 10), Vector3.new(0, 0.5, 0), Color3.fromRGB(110, 200, 120), 1)
		return finish(m)
	end, activate = noop })

add({ id = "beam", name = "Cầu thăng bằng", cat = "xay",
	build = function()
		local m = newModel("Cầu thăng bằng")
		T(m, "Beam", Vector3.new(3, 1, 26), Vector3.new(0, 0.5, 0), Color3.fromRGB(240, 190, 90), 1, Enum.Material.Wood)
		T(m, "EndA", Vector3.new(6, 1, 6), Vector3.new(0, 0.5, 14), Color3.fromRGB(240, 190, 90), 0.8)
		T(m, "EndB", Vector3.new(6, 1, 6), Vector3.new(0, 0.5, -14), Color3.fromRGB(240, 190, 90), 0.8)
		return finish(m)
	end, activate = noop })

add({ id = "pillars", name = "Cọc nhảy", cat = "xay",
	build = function()
		local m = newModel("Cọc nhảy")
		for i = 0, 4 do
			T(m, "Pillar" .. i, Vector3.new(3, 6, 3), Vector3.new((i % 2 == 0) and -2.2 or 2.2, 3, -i * 7),
				Color3.fromRGB(230, 170, 90), 0.9 + i * 0.05)
		end
		return finish(m)
	end, activate = noop })

add({ id = "ladder", name = "Thang leo", cat = "xay",
	build = function()
		local m = newModel("Thang leo")
		local tr = Instance.new("TrussPart")
		tr.Name = "Truss"
		tr.Size = Vector3.new(2, 14, 2)
		tr.Position = Vector3.new(0, 7, 0)
		tr.Anchored = true
		tr.Material = Enum.Material.Metal
		tr.Color = Color3.fromRGB(200, 200, 215)
		tr:SetAttribute("Tint", 1)
		tr:SetAttribute("Def", tr.Color)
		tr.Parent = m
		T(m, "Top", Vector3.new(5, 0.6, 5), Vector3.new(0, 14.3, 3), Color3.fromRGB(200, 200, 215), 0.8, Enum.Material.Metal)
		return finish(m)
	end, activate = noop })

------------------------------ BẪY ------------------------------------
add({ id = "slapper", name = "Cái tát (thanh quay)", cat = "bay",
	build = function()
		local m = newModel("Cái tát")
		P(m, "Base", Vector3.new(6, 1, 6), Vector3.new(0, 0.5, 0), Color3.fromRGB(45, 45, 55), Enum.Material.Metal)
		P(m, "Pole", Vector3.new(1.2, 6, 1.2), Vector3.new(0, 4, 0), Color3.fromRGB(120, 120, 130), Enum.Material.Metal)
		local arm = T(m, "Core", Vector3.new(22, 1.4, 1.4), Vector3.new(0, 5, 0), Color3.fromRGB(230, 50, 60), 1)
		arm:SetAttribute("Rot", true)
		T(m, "Palm1", Vector3.new(1, 3, 4), Vector3.new(10.8, 5, 0), Color3.fromRGB(255, 200, 60), 1):SetAttribute("Rot", true)
		T(m, "Palm2", Vector3.new(1, 3, 4), Vector3.new(-10.8, 5, 0), Color3.fromRGB(255, 200, 60), 1):SetAttribute("Rot", true)
		return finish(m)
	end,
	activate = function(m)
		makeSpin(m, "Rot", Vector3.new(0, 1, 0), 2.4, function(p, rotCF, baseCF)
			local radial = S.root.Position - baseCF.Position
			radial = Vector3.new(radial.X, 0, radial.Z)
			if radial.Magnitude < 0.5 then radial = Vector3.new(rotCF.LookVector.X, 0, rotCF.LookVector.Z) end
			local tang = Vector3.yAxis:Cross(radial).Unit
			launch(tang * 55 + radial.Unit * 18 + Vector3.new(0, 48, 0))
		end)
	end })

add({ id = "sweeper", name = "Thanh quét thấp", cat = "bay",
	build = function()
		local m = newModel("Thanh quét thấp")
		P(m, "Base", Vector3.new(4, 1.8, 4), Vector3.new(0, 0.9, 0), Color3.fromRGB(45, 45, 55), Enum.Material.Metal)
		T(m, "Core", Vector3.new(24, 1.2, 1.2), Vector3.new(0, 1.4, 0), Color3.fromRGB(255, 120, 40), 1):SetAttribute("Rot", true)
		T(m, "Bar2", Vector3.new(1.2, 1.2, 24), Vector3.new(0, 1.4, 0), Color3.fromRGB(255, 120, 40), 1):SetAttribute("Rot", true)
		return finish(m)
	end,
	activate = function(m)
		makeSpin(m, "Rot", Vector3.new(0, 1, 0), 1.7, function(p, rotCF, baseCF)
			knock(baseCF.Position, 45, 55)
		end)
	end })

add({ id = "windmill", name = "Cánh quạt dọc", cat = "bay",
	build = function()
		local m = newModel("Cánh quạt dọc")
		P(m, "PostA", Vector3.new(1, 16, 1), Vector3.new(0, 8, -2.4), Color3.fromRGB(100, 100, 115), Enum.Material.Metal)
		P(m, "PostB", Vector3.new(1, 16, 1), Vector3.new(0, 8, 2.4), Color3.fromRGB(100, 100, 115), Enum.Material.Metal)
		T(m, "Core", Vector3.new(2, 2, 2), Vector3.new(0, 15, 0), Color3.fromRGB(240, 70, 70), 0.8):SetAttribute("Rot", true)
		T(m, "Blade1", Vector3.new(26, 1.4, 1.4), Vector3.new(0, 15, 0), Color3.fromRGB(240, 70, 70), 1):SetAttribute("Rot", true)
		T(m, "Blade2", Vector3.new(1.4, 26, 1.4), Vector3.new(0, 15, 0), Color3.fromRGB(240, 70, 70), 1):SetAttribute("Rot", true)
		return finish(m)
	end,
	activate = function(m)
		makeSpin(m, "Rot", Vector3.new(0, 0, 1), 1.2, function(p, rotCF, baseCF)
			knock(baseCF.Position, 50, 45)
		end)
	end })

add({ id = "hammer", name = "Búa lắc", cat = "bay",
	build = function()
		local m = newModel("Búa lắc")
		P(m, "PostA", Vector3.new(1, 21, 1), Vector3.new(0, 10.5, -3.6), Color3.fromRGB(90, 90, 105), Enum.Material.Metal)
		P(m, "PostB", Vector3.new(1, 21, 1), Vector3.new(0, 10.5, 3.6), Color3.fromRGB(90, 90, 105), Enum.Material.Metal)
		P(m, "TopBar", Vector3.new(1, 1, 8.2), Vector3.new(0, 21, 0), Color3.fromRGB(90, 90, 105), Enum.Material.Metal)
		T(m, "Core", Vector3.new(1.4, 1.4, 1.4), Vector3.new(0, 19.5, 0), Color3.fromRGB(200, 200, 215), 1, Enum.Material.Metal):SetAttribute("Rot", true)
		T(m, "Arm", Vector3.new(1, 15, 1), Vector3.new(0, 12, 0), Color3.fromRGB(150, 110, 70), 0.9, Enum.Material.Wood):SetAttribute("Rot", true)
		T(m, "Head", Vector3.new(4, 3, 5), Vector3.new(0, 3.2, 0), Color3.fromRGB(190, 190, 205), 1, Enum.Material.Metal):SetAttribute("Rot", true)
		return finish(m)
	end,
	activate = function(m)
		makeSpin(m, "Rot", Vector3.new(0, 0, 1), 1.8, function(p)
			knock(p.Position, 55, 45)
		end, math.rad(55))
	end })

add({ id = "piston", name = "Tường đẩy", cat = "bay",
	build = function()
		local m = newModel("Tường đẩy")
		P(m, "Floor", Vector3.new(24, 0.6, 4), Vector3.new(0, 0.3, 0), Color3.fromRGB(45, 45, 55), Enum.Material.Metal)
		P(m, "PostL", Vector3.new(1, 9.6, 3.6), Vector3.new(-11.5, 4.8, 0), Color3.fromRGB(90, 90, 105), Enum.Material.Metal)
		P(m, "PostR", Vector3.new(1, 9.6, 3.6), Vector3.new(11.5, 4.8, 0), Color3.fromRGB(90, 90, 105), Enum.Material.Metal)
		T(m, "Wall", Vector3.new(3, 8, 2.5), Vector3.new(0, 4.6, 0), Color3.fromRGB(230, 90, 60), 1)
		return finish(m)
	end,
	activate = function(m)
		local wall = m:FindFirstChild("Wall")
		local base = wall.CFrame
		local s = m:GetScale()
		local t0 = os.clock()
		local cd = 0
		addUpdater(m, function()
			local t = (os.clock() - t0) * 1.5
			wall.CFrame = base * CFrame.new(math.sin(t) * 7 * s, 0, 0)
			if os.clock() > cd and S.alive and touching(wall) then
				cd = os.clock() + 0.6
				local dir = base.RightVector * ((math.cos(t) >= 0) and 1 or -1)
				launch(dir * 55 + Vector3.new(0, 30, 0))
			end
		end)
	end })

add({ id = "boulder", name = "Bóng lăn", cat = "bay",
	build = function()
		local m = newModel("Bóng lăn")
		P(m, "Track", Vector3.new(10, 0.6, 34), Vector3.new(0, 0.3, 0), Color3.fromRGB(70, 70, 80), Enum.Material.Concrete)
		P(m, "CurbL", Vector3.new(0.6, 2, 34), Vector3.new(-5.3, 1, 0), Color3.fromRGB(70, 70, 80), Enum.Material.Concrete)
		P(m, "CurbR", Vector3.new(0.6, 2, 34), Vector3.new(5.3, 1, 0), Color3.fromRGB(70, 70, 80), Enum.Material.Concrete)
		T(m, "Ball", Vector3.new(8, 8, 8), Vector3.new(0, 4.6, 0), Color3.fromRGB(150, 120, 90), 1, Enum.Material.Slate, { Shape = Enum.PartType.Ball })
		return finish(m)
	end,
	activate = function(m)
		local ball = m:FindFirstChild("Ball")
		local base = ball.CFrame
		local s = m:GetScale()
		local t0 = os.clock()
		local cd = 0
		addUpdater(m, function()
			local z = math.sin((os.clock() - t0) * 1.1) * 12 * s
			ball.CFrame = base * CFrame.new(0, 0, z) * CFrame.Angles(z / (4 * s), 0, 0)
			if os.clock() > cd and S.alive and touching(ball) then
				cd = os.clock() + 0.8
				knock(ball.Position, 65, 50)
			end
		end)
	end })

add({ id = "laser", name = "Tia laser", cat = "bay",
	build = function()
		local m = newModel("Tia laser")
		P(m, "PostL", Vector3.new(1, 9, 1), Vector3.new(-6.5, 4.5, 0), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)
		P(m, "PostR", Vector3.new(1, 9, 1), Vector3.new(6.5, 4.5, 0), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)
		T(m, "Beam", Vector3.new(12, 0.45, 0.45), Vector3.new(0, 4, 0), Color3.fromRGB(255, 40, 40), 1, Enum.Material.Neon, { CanCollide = false })
		return finish(m)
	end,
	activate = function(m)
		local beam = m:FindFirstChild("Beam")
		local base = beam.CFrame
		local s = m:GetScale()
		local t0 = os.clock()
		addUpdater(m, function()
			beam.CFrame = base * CFrame.new(0, math.sin((os.clock() - t0) * 2.2) * 3 * s, 0)
			if touching(beam) then killPlayer() end
		end)
	end })

add({ id = "lava", name = "Thanh lava", cat = "bay",
	build = function()
		local m = newModel("Thanh lava")
		local bar = T(m, "Lava", Vector3.new(14, 1.2, 4), Vector3.new(0, 0.6, 0), Color3.fromRGB(255, 90, 10), 1, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 120, 30)
		light.Range = 14
		light.Brightness = 1.5
		light.Parent = bar
		P(m, "RailL", Vector3.new(0.8, 1.6, 4), Vector3.new(-7.4, 0.8, 0), Color3.fromRGB(40, 35, 35), Enum.Material.Slate)
		P(m, "RailR", Vector3.new(0.8, 1.6, 4), Vector3.new(7.4, 0.8, 0), Color3.fromRGB(40, 35, 35), Enum.Material.Slate)
		return finish(m)
	end,
	activate = function(m)
		local bar = m:FindFirstChild("Lava")
		killZone(m, Vector3.new(14, 2.4, 4), 0, 0, 0)
		addUpdater(m, function()
			local base = m:GetAttribute("UserColor") or Color3.fromRGB(255, 90, 10)
			bar.Color = base:Lerp(Color3.new(1, 1, 0.6), (math.sin(os.clock() * 3) + 1) / 5)
		end)
	end })

add({ id = "killbrick", name = "Gạch giết", cat = "bay",
	build = function()
		local m = newModel("Gạch giết")
		T(m, "Kill", Vector3.new(8, 1, 8), Vector3.new(0, 0.5, 0), Color3.fromRGB(235, 40, 40), 1, Enum.Material.Neon)
		return finish(m)
	end,
	activate = function(m) killZone(m, Vector3.new(8, 2, 8), 0, 0, 0) end })

local function spikeBase(m, withHigh)
	P(m, "Base", Vector3.new(8, withHigh and 1.2 or 0.6, 8), Vector3.new(0, withHigh and 0.6 or 0.3, 0), Color3.fromRGB(50, 50, 60), Enum.Material.Metal)
end

add({ id = "spikes", name = "Bẫy gai", cat = "bay",
	build = function()
		local m = newModel("Bẫy gai")
		spikeBase(m, false)
		for ix = 0, 3 do
			for iz = 0, 3 do
				T(m, "Spike", Vector3.new(0.7, 2.2, 0.7), Vector3.new(-2.8 + ix * 1.866, 1.7, -2.8 + iz * 1.866),
					Color3.fromRGB(200, 200, 215), 1, Enum.Material.Metal)
			end
		end
		return finish(m)
	end,
	activate = function(m) killZone(m, Vector3.new(8, 2.4, 8), 0.4, 0, 0) end })

add({ id = "retract", name = "Gai thụt thò", cat = "bay",
	build = function()
		local m = newModel("Gai thụt thò")
		spikeBase(m, true)
		for ix = 0, 3 do
			for iz = 0, 3 do
				local sp = T(m, "Spike", Vector3.new(0.7, 2.2, 0.7), Vector3.new(-2.8 + ix * 1.866, 2.3, -2.8 + iz * 1.866),
					Color3.fromRGB(255, 120, 120), 1, Enum.Material.Metal)
				sp:SetAttribute("Sp", true)
			end
		end
		return finish(m)
	end,
	activate = function(m)
		local spikes, base = {}, {}
		for _, p in ipairs(m:GetChildren()) do
			if p:GetAttribute("Sp") then
				table.insert(spikes, p)
				base[p] = p.CFrame
			end
		end
		local hit = mkHit(m, Vector3.new(8, 2.2, 8), 1.2, 0, 0)
		local s = m:GetScale()
		local t0 = os.clock()
		addUpdater(m, function()
			local ph = (os.clock() - t0) % 3.6
			local a
			if ph < 1.4 then a = 0
			elseif ph < 1.7 then a = (ph - 1.4) / 0.3
			elseif ph < 2.9 then a = 1
			elseif ph < 3.2 then a = 1 - (ph - 2.9) / 0.3
			else a = 0 end
			for _, p in ipairs(spikes) do
				p.CFrame = base[p] - Vector3.new(0, (1 - a) * 2.2 * s, 0)
			end
			if a > 0.7 and touching(hit) then killPlayer() end
		end)
	end })

------------------------------ TROLL ----------------------------------
add({ id = "fallplank", name = "Ván sập", cat = "troll",
	build = function()
		local m = newModel("Ván sập")
		T(m, "Plank", Vector3.new(8, 1, 8), Vector3.new(0, 0.5, 0), Color3.fromRGB(160, 110, 65), 1, Enum.Material.Wood)
		return finish(m)
	end,
	activate = function(m)
		local plank = m:FindFirstChild("Plank")
		local base = plank.CFrame
		local hit = mkHit(m, Vector3.new(8, 2.5, 8), 0.8, 0, 0)
		local state, t0 = "idle", 0
		addUpdater(m, function()
			local now = os.clock()
			if state == "idle" then
				if touching(hit) then state = "warn"; t0 = now end
			elseif state == "warn" then
				plank.CFrame = base * CFrame.new((math.random() - 0.5) * 0.25, 0, (math.random() - 0.5) * 0.25)
				if now - t0 > 0.6 then
					state = "gone"
					t0 = now
					plank.CFrame = base
					plank.CanCollide = false
					TweenService:Create(plank, TweenInfo.new(0.25), { Transparency = 1 }):Play()
				end
			elseif state == "gone" then
				if now - t0 > 3 then
					state = "idle"
					plank.Transparency = 0
					plank.CanCollide = true
				end
			end
		end)
	end })

add({ id = "ghostplank", name = "Ván ma", cat = "troll",
	build = function()
		local m = newModel("Ván ma")
		T(m, "Plank", Vector3.new(8, 1, 8), Vector3.new(0, 0.5, 0), Color3.fromRGB(160, 110, 65), 1, Enum.Material.Wood, { CanCollide = false, Transparency = 0.1 })
		return finish(m)
	end, activate = noop })

add({ id = "trollplank", name = "Ván nút bật troll", cat = "troll",
	build = function()
		local m = newModel("Ván nút bật troll")
		T(m, "Plank", Vector3.new(10, 1, 10), Vector3.new(0, 0.5, 0), Color3.fromRGB(160, 110, 65), 1, Enum.Material.Wood)
		P(m, "Ring", Vector3.new(3.8, 0.3, 3.8), Vector3.new(0, 1.15, 0), Color3.fromRGB(40, 40, 50), Enum.Material.Metal, { CanCollide = false })
		T(m, "Button", Vector3.new(3, 0.7, 3), Vector3.new(0, 1.35, 0), Color3.fromRGB(235, 40, 40), 1, Enum.Material.Neon, { CanCollide = false })
		return finish(m)
	end,
	activate = function(m)
		local btn = m:FindFirstChild("Button")
		local normal = btn.Size
		local hit = mkHit(m, Vector3.new(3.2, 3, 3.2), 1, 0, 0)
		local cd = 0
		addUpdater(m, function()
			if os.clock() > cd and touching(hit) then
				cd = os.clock() + 2.5
				TweenService:Create(btn, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true, 0),
					{ Size = Vector3.new(normal.X, normal.Y * 0.3, normal.Z) }):Play()
				trollEffect()
			end
		end)
	end })

add({ id = "bridgebtn", name = "Nút hiện cầu", cat = "troll",
	build = function()
		local m = newModel("Nút hiện cầu")
		P(m, "Pad", Vector3.new(5, 0.6, 5), Vector3.new(0, 0.3, 0), Color3.fromRGB(45, 45, 55), Enum.Material.Metal)
		T(m, "Button", Vector3.new(2.4, 0.5, 2.4), Vector3.new(0, 0.85, 0), Color3.fromRGB(255, 190, 40), 1, Enum.Material.Neon, { CanCollide = false })
		T(m, "Bridge", Vector3.new(6, 1, 20), Vector3.new(0, 0.5, -14), Color3.fromRGB(90, 200, 255), 1, Enum.Material.Neon, { CanCollide = false, Transparency = 0.85 })
		return finish(m)
	end,
	activate = function(m)
		local btn = m:FindFirstChild("Button")
		local bridge = m:FindFirstChild("Bridge")
		local hit = mkHit(m, Vector3.new(4, 3, 4), 0.6, 0, 0)
		local offAt = 0
		addUpdater(m, function()
			local now = os.clock()
			if offAt == 0 then
				if touching(hit) then
					offAt = now + 10
					bridge.Transparency = 0.1
					bridge.CanCollide = true
					notify("Cầu đã hiện ra (10 giây)!")
				end
			elseif now > offAt then
				offAt = 0
				bridge.Transparency = 0.85
				bridge.CanCollide = false
			end
		end)
	end })

------------------------------ CHẠY / DI CHUYỂN -----------------------
add({ id = "checkpoint", name = "Điểm hồi sinh", cat = "chay",
	build = function()
		local m = newModel("Điểm hồi sinh")
		T(m, "Pad", Vector3.new(8, 0.8, 8), Vector3.new(0, 0.4, 0), Color3.fromRGB(55, 55, 68), 1, Enum.Material.Metal)
		P(m, "Glow", Vector3.new(6, 0.15, 6), Vector3.new(0, 0.875, 0), Color3.fromRGB(255, 60, 60), Enum.Material.Neon, { CanCollide = false })
		T(m, "Pole", Vector3.new(0.4, 7, 0.4), Vector3.new(3, 4.3, 3), Color3.fromRGB(200, 200, 210), 1, Enum.Material.Metal)
		P(m, "Flag", Vector3.new(0.2, 2, 2.8), Vector3.new(3, 6.8, 1.6), Color3.fromRGB(255, 60, 60), Enum.Material.Neon, { CanCollide = false })
		return finish(m)
	end,
	activate = function(m)
		local pad = m:FindFirstChild("Pad")
		local glow = m:FindFirstChild("Glow")
		local flag = m:FindFirstChild("Flag")
		local hit = mkHit(m, Vector3.new(8, 6, 8), 0.8, 0, 0)
		local cur = nil
		m.Destroying:Connect(function()
			if S.checkpoint and S.checkpoint.model == m then S.checkpoint = nil end
		end)
		addUpdater(m, function()
			if touching(hit) and not (S.checkpoint and S.checkpoint.model == m) then
				S.checkpoint = {
					model = m,
					cf = CFrame.new(pad.Position + Vector3.new(0, pad.Size.Y / 2 + 3.5, 0)) * (pad.CFrame - pad.CFrame.Position),
				}
				notify("Đã lưu điểm hồi sinh")
			end
			local active = (S.checkpoint ~= nil and S.checkpoint.model == m)
			if active ~= cur then
				cur = active
				local c = active and Color3.fromRGB(60, 255, 110) or Color3.fromRGB(255, 60, 60)
				glow.Color = c
				flag.Color = c
			end
		end)
	end })

add({ id = "finish", name = "Cổng về đích", cat = "chay",
	build = function()
		local m = newModel("Cổng về đích")
		T(m, "PostL", Vector3.new(1, 11, 1), Vector3.new(-5, 5.5, 0), Color3.fromRGB(240, 200, 60), 1, Enum.Material.Metal)
		T(m, "PostR", Vector3.new(1, 11, 1), Vector3.new(5, 5.5, 0), Color3.fromRGB(240, 200, 60), 1, Enum.Material.Metal)
		local banner = T(m, "Banner", Vector3.new(11, 3, 1), Vector3.new(0, 10.5, 0), Color3.fromRGB(240, 200, 60), 1, Enum.Material.SmoothPlastic)
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local sg = Instance.new("SurfaceGui")
			sg.Face = face
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 40
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1)
			tl.BackgroundTransparency = 1
			tl.Text = "ĐÍCH"
			tl.TextScaled = true
			tl.Font = Enum.Font.GothamBlack
			tl.TextColor3 = Color3.fromRGB(30, 30, 40)
			tl.Parent = sg
			sg.Parent = banner
		end
		for ix = 0, 4 do
			for iz = 0, 1 do
				local dark = ((ix + iz) % 2 == 0)
				P(m, "Tile", Vector3.new(2, 0.4, 2.5), Vector3.new(-4 + ix * 2, 0.2, -1.25 + iz * 2.5),
					dark and Color3.fromRGB(30, 30, 35) or Color3.fromRGB(245, 245, 245))
			end
		end
		return finish(m)
	end,
	activate = function(m)
		local hit = mkHit(m, Vector3.new(10, 12, 5), 0, 0, 0)
		local cd = 0
		addUpdater(m, function()
			if os.clock() > cd and touching(hit) then
				cd = os.clock() + 6
				notify("VỀ ĐÍCH! Chúc mừng bạn!")
				if S.root then confetti(S.root.Position + Vector3.new(0, 4, 0)) end
			end
		end)
	end })

add({ id = "carpet", name = "Thảm bay", cat = "chay",
	build = function()
		local m = newModel("Thảm bay")
		local gold = Color3.fromRGB(255, 205, 70)
		T(m, "Carpet", Vector3.new(6, 0.4, 9), Vector3.new(0, 0.2, 0), Color3.fromRGB(175, 30, 55), 1, Enum.Material.Fabric)
		P(m, "BorderL", Vector3.new(0.5, 0.45, 9), Vector3.new(-2.75, 0.225, 0), gold, Enum.Material.Fabric)
		P(m, "BorderR", Vector3.new(0.5, 0.45, 9), Vector3.new(2.75, 0.225, 0), gold, Enum.Material.Fabric)
		P(m, "BorderF", Vector3.new(6, 0.45, 0.5), Vector3.new(0, 0.225, -4.25), gold, Enum.Material.Fabric)
		P(m, "BorderB", Vector3.new(6, 0.45, 0.5), Vector3.new(0, 0.225, 4.25), gold, Enum.Material.Fabric)
		P(m, "Gem", Vector3.new(2, 0.5, 2.6), Vector3.new(0, 0.25, 0), Color3.fromRGB(0, 220, 255), Enum.Material.Neon, { CanCollide = false })
		for i = -2, 2 do
			P(m, "TasselF" .. i, Vector3.new(0.3, 0.3, 0.7), Vector3.new(i * 1.1, 0.2, -4.85), gold, Enum.Material.Fabric, { CanCollide = false })
			P(m, "TasselB" .. i, Vector3.new(0.3, 0.3, 0.7), Vector3.new(i * 1.1, 0.2, 4.85), gold, Enum.Material.Fabric, { CanCollide = false })
		end
		return finish(m)
	end,
	activate = function(m)
		local hit = mkHit(m, Vector3.new(6, 4, 9), 0.3, 0, 0)
		m.Destroying:Connect(function()
			if Ride.model == m then stopRide() end
		end)
		addUpdater(m, function(dt)
			if Ride.model == m then
				rideStep(m, dt)
			elseif not Ride.model and S.alive and os.clock() > S.rideCooldown and touching(hit) then
				startRide(m)
			end
		end)
	end })

local function liftAlpha(t)
	local function ease(x) return x * x * (3 - 2 * x) end
	if t < 1 then return 0
	elseif t < 4 then return ease((t - 1) / 3)
	elseif t < 5 then return 1
	else return 1 - ease((t - 5) / 3) end
end

add({ id = "lift", name = "Thanh nâng", cat = "chay",
	build = function()
		local m = newModel("Thanh nâng")
		P(m, "BasePlate", Vector3.new(9.4, 0.5, 9.4), Vector3.new(0, 0.25, 0), Color3.fromRGB(50, 50, 62), Enum.Material.Metal)
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				P(m, "Post", Vector3.new(0.6, 22, 0.6), Vector3.new(sx * 4.6, 11, sz * 4.6), Color3.fromRGB(150, 150, 165), Enum.Material.Metal)
			end
		end
		T(m, "Platform", Vector3.new(8, 1, 8), Vector3.new(0, 1, 0), Color3.fromRGB(255, 170, 40), 1)
		return finish(m)
	end,
	activate = function(m)
		local plat = m:FindFirstChild("Platform")
		local baseCF = plat.CFrame
		local rotOnly = baseCF - baseCF.Position
		local height = 16 * m:GetScale()
		local t0 = os.clock()
		local last = baseCF.Position
		addUpdater(m, function()
			local a = liftAlpha((os.clock() - t0) % 9)
			local newPos = baseCF.Position + Vector3.new(0, height * a, 0)
			local delta = newPos - last
			if S.alive and S.root and delta.Magnitude > 0 then
				local rel = plat.CFrame:PointToObjectSpace(S.root.Position)
				local sx, sy, sz = plat.Size.X / 2, plat.Size.Y / 2, plat.Size.Z / 2
				if math.abs(rel.X) <= sx + 0.5 and math.abs(rel.Z) <= sz + 0.5 and rel.Y >= sy and rel.Y <= sy + 6 then
					S.root.CFrame = S.root.CFrame + delta
				end
			end
			plat.CFrame = CFrame.new(newPos) * rotOnly
			last = newPos
		end)
	end })

add({ id = "spinplat", name = "Sàn xoay", cat = "chay",
	build = function()
		local m = newModel("Sàn xoay")
		T(m, "Disc", Vector3.new(1, 14, 14), CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromRGB(80, 150, 240), 1, Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
		P(m, "Stripe", Vector3.new(13, 0.15, 1.4), Vector3.new(0, 1.05, 0), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, { CanCollide = false })
		return finish(m)
	end,
	activate = function(m)
		local disc = m:FindFirstChild("Disc")
		local stripe = m:FindFirstChild("Stripe")
		local baseCF = disc.CFrame
		local rotBase = baseCF - baseCF.Position
		local relS = baseCF:ToObjectSpace(stripe.CFrame)
		local t0 = os.clock()
		local lastA = 0
		addUpdater(m, function()
			local a = (os.clock() - t0) * 0.9
			local rotCF = CFrame.new(baseCF.Position) * CFrame.Angles(0, a, 0) * rotBase
			if S.alive and S.root then
				local rel = disc.CFrame:PointToObjectSpace(S.root.Position)
				local r = disc.Size.Y / 2
				if math.sqrt(rel.Y * rel.Y + rel.Z * rel.Z) <= r + 0.5 and rel.X >= 0.5 and rel.X <= 6.5 then
					local c = disc.Position
					local rc = CFrame.new(c) * CFrame.Angles(0, a - lastA, 0) * CFrame.new(-c)
					S.root.CFrame = rc * S.root.CFrame
				end
			end
			lastA = a
			disc.CFrame = rotCF
			stripe.CFrame = rotCF * relS
		end)
	end })

add({ id = "conveyor", name = "Băng chuyền", cat = "chay",
	build = function()
		local m = newModel("Băng chuyền")
		T(m, "Belt", Vector3.new(6, 0.8, 12), Vector3.new(0, 0.4, 0), Color3.fromRGB(60, 60, 75), 1, Enum.Material.Metal)
		for i = 1, 5 do
			local b = P(m, "Arrow" .. i, Vector3.new(4.6, 0.1, 0.8), Vector3.new(0, 0.85, 4.8 - (i - 1) * 2.4),
				Color3.fromRGB(0, 230, 255), Enum.Material.Neon, { CanCollide = false })
			b:SetAttribute("Arrow", i)
		end
		return finish(m)
	end,
	activate = function(m)
		local belt = m:FindFirstChild("Belt")
		local bars = {}
		for _, p in ipairs(m:GetChildren()) do
			local i = p:GetAttribute("Arrow")
			if i then bars[i] = p end
		end
		local s = m:GetScale()
		local hit = mkHit(m, Vector3.new(6, 3, 12), 0.8, 0, 0)
		local dir = belt.CFrame.LookVector
		local beltCF = belt.CFrame
		local t0 = os.clock()
		addUpdater(m, function(dt)
			local off = ((os.clock() - t0) * 7) % 12
			for i, b in ipairs(bars) do
				local z0 = (4.8 - (i - 1) * 2.4) * s
				local z = ((z0 - off * s + 6 * s) % (12 * s)) - 6 * s
				b.CFrame = beltCF * CFrame.new(0, 0.45 * s, z)
			end
			if S.alive and S.root and touching(hit) then
				S.root.CFrame = S.root.CFrame + dir * 16 * s * dt
			end
		end)
	end })

add({ id = "bounce", name = "Bàn nhún", cat = "chay",
	build = function()
		local m = newModel("Bàn nhún")
		P(m, "Base", Vector3.new(8, 0.6, 8), Vector3.new(0, 0.3, 0), Color3.fromRGB(40, 40, 52), Enum.Material.Metal)
		T(m, "Top", Vector3.new(7, 0.6, 7), Vector3.new(0, 0.9, 0), Color3.fromRGB(255, 80, 160), 1)
		return finish(m)
	end,
	activate = function(m)
		local top = m:FindFirstChild("Top")
		local normal = top.Size
		local hit = mkHit(m, Vector3.new(7, 3, 7), 0.8, 0, 0)
		local power = CONFIG.BOUNCE_POWER * math.sqrt(m:GetScale())
		local cd = 0
		addUpdater(m, function()
			if os.clock() > cd and S.alive and S.root and touching(hit) then
				cd = os.clock() + 0.35
				local v = S.root.AssemblyLinearVelocity
				S.root.AssemblyLinearVelocity = Vector3.new(v.X, power, v.Z)
				TweenService:Create(top, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true, 0),
					{ Size = Vector3.new(normal.X, normal.Y * 0.4, normal.Z) }):Play()
			end
		end)
	end })

add({ id = "speed", name = "Tấm tăng tốc", cat = "chay",
	build = function()
		local m = newModel("Tấm tăng tốc")
		T(m, "Plate", Vector3.new(6, 0.5, 10), Vector3.new(0, 0.25, 0), Color3.fromRGB(30, 30, 42), 1, Enum.Material.Metal)
		for i, w in ipairs({ 5, 4, 3, 2 }) do
			P(m, "Bar" .. i, Vector3.new(w, 0.12, 0.6), Vector3.new(0, 0.56, 3.6 - (i - 1) * 2.4),
				Color3.fromRGB(0, 230, 255), Enum.Material.Neon, { CanCollide = false })
		end
		return finish(m)
	end,
	activate = function(m)
		local plate = m:FindFirstChild("Plate")
		local bars = {}
		for i = 1, 4 do bars[i] = m:FindFirstChild("Bar" .. i) end
		local hit = mkHit(m, Vector3.new(6, 3, 10), 0.5, 0, 0)
		local cd, lastIdx = 0, -1
		addUpdater(m, function()
			local idx = math.floor(os.clock() * 6) % 5
			if idx ~= lastIdx then
				lastIdx = idx
				for i, b in ipairs(bars) do
					b.Color = (i == idx) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 150, 200)
				end
			end
			if os.clock() > cd and S.alive and S.root and not Ride.model and touching(hit) then
				cd = os.clock() + 0.6
				startBoost(2.3, 3)
				local vy = S.root.AssemblyLinearVelocity.Y
				S.root.AssemblyLinearVelocity = plate.CFrame.LookVector * 70 + Vector3.new(0, vy, 0)
			end
		end)
	end })

add({ id = "slowpad", name = "Keo dính", cat = "chay",
	build = function()
		local m = newModel("Keo dính")
		T(m, "Pad", Vector3.new(7, 0.6, 7), Vector3.new(0, 0.3, 0), Color3.fromRGB(110, 130, 50), 1, Enum.Material.Mud)
		return finish(m)
	end,
	activate = function(m)
		local hit = mkHit(m, Vector3.new(7, 3, 7), 0.5, 0, 0)
		addUpdater(m, function()
			if S.alive and not Ride.model and touching(hit) then startBoost(0.3, 0.25) end
		end)
	end })

add({ id = "fan", name = "Quạt gió thổi lên", cat = "chay",
	build = function()
		local m = newModel("Quạt gió")
		P(m, "Base", Vector3.new(8, 1, 8), Vector3.new(0, 0.5, 0), Color3.fromRGB(45, 45, 58), Enum.Material.Metal)
		T(m, "Core", Vector3.new(1.2, 0.8, 1.2), Vector3.new(0, 1.4, 0), Color3.fromRGB(0, 200, 255), 1, Enum.Material.Neon, { CanCollide = false }):SetAttribute("Rot", true)
		T(m, "Blade1", Vector3.new(7, 0.3, 0.9), Vector3.new(0, 1.5, 0), Color3.fromRGB(0, 200, 255), 1, Enum.Material.Neon, { CanCollide = false }):SetAttribute("Rot", true)
		T(m, "Blade2", Vector3.new(0.9, 0.3, 7), Vector3.new(0, 1.5, 0), Color3.fromRGB(0, 200, 255), 1, Enum.Material.Neon, { CanCollide = false }):SetAttribute("Rot", true)
		return finish(m)
	end,
	activate = function(m)
		makeSpin(m, "Rot", Vector3.new(0, 1, 0), 14, nil)
		local hit = mkHit(m, Vector3.new(7, 15, 7), 1, 0, 0)
		addUpdater(m, function(dt)
			if S.alive and S.root and touching(hit) then
				local v = S.root.AssemblyLinearVelocity
				if v.Y < 42 then
					S.root.AssemblyLinearVelocity = Vector3.new(v.X, v.Y + 260 * dt, v.Z)
				end
			end
		end)
	end })

add({ id = "cannon", name = "Đại bác phóng", cat = "chay",
	build = function()
		local m = newModel("Đại bác phóng")
		P(m, "Base", Vector3.new(6, 2, 6), Vector3.new(0, 1, 0), Color3.fromRGB(50, 50, 62), Enum.Material.Metal)
		P(m, "WheelL", Vector3.new(1, 3, 3), Vector3.new(-3.5, 1.5, 0), Color3.fromRGB(120, 80, 45), Enum.Material.Wood)
		P(m, "WheelR", Vector3.new(1, 3, 3), Vector3.new(3.5, 1.5, 0), Color3.fromRGB(120, 80, 45), Enum.Material.Wood)
		T(m, "Barrel", Vector3.new(9, 3.2, 3.2),
			CFrame.new(0, 3.6, -1) * CFrame.Angles(math.rad(35), 0, 0) * CFrame.Angles(0, math.pi / 2, 0),
			Color3.fromRGB(70, 70, 85), 1, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
		return finish(m)
	end,
	activate = function(m)
		local barrel = m:FindFirstChild("Barrel")
		local hit = mkHit(m, Vector3.new(5.5, 3.5, 5.5), 0, 0, 0)
		local dir = m:GetPivot():VectorToWorldSpace(Vector3.new(0, math.sin(math.rad(35)), -math.cos(math.rad(35))))
		local cd = 0
		addUpdater(m, function()
			if os.clock() > cd and S.alive and S.root and not Ride.model and touching(hit) then
				cd = os.clock() + 1.5
				local muzzle = barrel.Position + dir * (barrel.Size.X / 2 + 2)
				S.root.CFrame = CFrame.new(muzzle, muzzle + dir)
				launch(dir * CONFIG.CANNON_POWER)
				notify("BÙM!")
			end
		end)
	end })

add({ id = "teleport", name = "Cổng dịch chuyển (cặp)", cat = "chay",
	build = function()
		local m = newModel("Cổng dịch chuyển")
		local pa = T(m, "PadA", Vector3.new(6, 0.6, 6), Vector3.new(0, 0.3, 0), Color3.fromRGB(60, 200, 255), 1, Enum.Material.Neon)
		local pb = T(m, "PadB", Vector3.new(6, 0.6, 6), Vector3.new(0, 0.3, -24), Color3.fromRGB(60, 200, 255), 1, Enum.Material.Neon)
		P(m, "RingA", Vector3.new(7, 0.3, 7), Vector3.new(0, 0.15, 0), Color3.fromRGB(40, 40, 55), Enum.Material.Metal)
		P(m, "RingB", Vector3.new(7, 0.3, 7), Vector3.new(0, 0.15, -24), Color3.fromRGB(40, 40, 55), Enum.Material.Metal)
		return finish(m)
	end,
	activate = function(m)
		local pa, pb = m:FindFirstChild("PadA"), m:FindFirstChild("PadB")
		local ha = mkHitOn(m, pa, Vector3.new(5, 3, 5))
		local hb = mkHitOn(m, pb, Vector3.new(5, 3, 5))
		local cd = 0
		local function go(dst)
			cd = os.clock() + 1.5
			S.root.CFrame = CFrame.new(dst.Position + Vector3.new(0, dst.Size.Y / 2 + 3.5, 0))
			S.root.AssemblyLinearVelocity = Vector3.zero
		end
		addUpdater(m, function()
			if os.clock() > cd and S.alive and S.root and not Ride.model then
				if touching(ha) then go(pb) elseif touching(hb) then go(pa) end
			end
		end)
	end })

------------------------------ ĐỒ (súng + bình) ----------------------
local function floatAnim(m, onTouch, respawn)
	local floats = {}
	for _, p in ipairs(m:GetChildren()) do
		if p:GetAttribute("Float") then
			p:SetAttribute("T0", p.Transparency)
			table.insert(floats, p)
		end
	end
	local core = floats[1]
	local baseCF = core.CFrame
	local rel = {}
	for _, p in ipairs(floats) do rel[p] = baseCF:ToObjectSpace(p.CFrame) end
	local s = m:GetScale()
	local hit = mkHit(m, Vector3.new(6, 7, 6), 0, 0, 0)
	local t0 = os.clock()
	local hiddenUntil = 0
	addUpdater(m, function()
		local now = os.clock()
		local t = now - t0
		local cf = CFrame.new(baseCF.Position + Vector3.new(0, math.sin(t * 2.2) * 0.3 * s, 0))
			* CFrame.Angles(0, t * 1.6, 0) * baseCF.Rotation
		for _, p in ipairs(floats) do p.CFrame = cf * rel[p] end
		if hiddenUntil > 0 then
			if now > hiddenUntil then
				hiddenUntil = 0
				for _, p in ipairs(floats) do p.Transparency = p:GetAttribute("T0") end
			end
		elseif touching(hit) then
			if onTouch() and respawn then
				hiddenUntil = now + respawn
				for _, p in ipairs(floats) do p.Transparency = 1 end
			end
		end
	end)
end

local function pedestalItem(id, displayName, kind)
	return {
		id = id, name = displayName, cat = "do", tool = kind,
		build = function()
			local m = newModel(displayName)
			local acc = (kind == "gun") and Color3.fromRGB(0, 220, 255) or Color3.fromRGB(255, 170, 0)
			P(m, "Base", Vector3.new(4.5, 0.7, 4.5), Vector3.new(0, 0.35, 0), Color3.fromRGB(35, 35, 45), Enum.Material.Metal)
			P(m, "Column", Vector3.new(1.6, 1.6, 1.6), Vector3.new(0, 1.5, 0), Color3.fromRGB(65, 65, 80), Enum.Material.Metal)
			T(m, "Plate", Vector3.new(3, 0.3, 3), Vector3.new(0, 2.45, 0), acc, 1, Enum.Material.Neon)
			for i, d in ipairs(gunDesc(kind)) do
				local p = P(m, "F" .. i, d.size, CFrame.new(0, 3.9, 0) * d.off, d.color, d.mat, { CanCollide = false })
				if d.shape then p.Shape = d.shape end
				p:SetAttribute("Float", true)
			end
			return finish(m)
		end,
		activate = function(m)
			floatAnim(m, function()
				if not hasTool(TOOLNAME[kind]) then giveTool(kind) end
				return false
			end, nil)
		end,
	}
end
add(pedestalItem("gun", "Súng bắn", "gun"))
add(pedestalItem("grapple", "Súng móc", "grapple"))

local function potionItem(id, name, col, effect)
	return {
		id = id, name = name, cat = "do",
		build = function()
			local m = newModel(name)
			local glass = Color3.fromRGB(210, 235, 255)
			P(m, "Pad", Vector3.new(3.4, 0.4, 3.4), Vector3.new(0, 0.2, 0), Color3.fromRGB(40, 40, 52), Enum.Material.Metal)
			local f = {}
			f[1] = P(m, "F1", Vector3.new(2.4, 2.4, 2.4), Vector3.new(0, 3, 0), glass, Enum.Material.Glass, { CanCollide = false, Transparency = 0.35, Shape = Enum.PartType.Ball })
			f[2] = T(m, "F2", Vector3.new(1.8, 1.8, 1.8), Vector3.new(0, 2.9, 0), col, 1, Enum.Material.Neon, { CanCollide = false, Shape = Enum.PartType.Ball })
			f[3] = P(m, "F3", Vector3.new(0.8, 1, 0.8), Vector3.new(0, 4.5, 0), glass, Enum.Material.Glass, { CanCollide = false, Transparency = 0.35 })
			f[4] = P(m, "F4", Vector3.new(1, 0.5, 1), Vector3.new(0, 5.2, 0), Color3.fromRGB(120, 80, 40), Enum.Material.Wood, { CanCollide = false })
			for _, p in ipairs(f) do p:SetAttribute("Float", true) end
			return finish(m)
		end,
		activate = function(m)
			floatAnim(m, function()
				effect()
				return true
			end, 8)
		end,
	}
end
add(potionItem("p_speed", "Bình tốc độ", Color3.fromRGB(0, 220, 255), function()
	startBoost(2.5, 20)
	notify("Bình tốc độ: nhanh x2.5 trong 20 giây")
end))
add(potionItem("p_jump", "Bình nhảy cao", Color3.fromRGB(80, 230, 110), function()
	jumpBoost(2.2, 25)
	notify("Bình nhảy cao: 25 giây")
end))
add(potionItem("p_shield", "Bình bất tử", Color3.fromRGB(255, 210, 60), function()
	shieldFor(20)
	notify("Bất tử trước bẫy trong 20 giây")
end))
add(potionItem("p_grav", "Bình trọng lực thấp", Color3.fromRGB(180, 100, 255), function()
	gravityFor(0.3, 25)
	notify("Trọng lực thấp trong 25 giây")
end))

local DEF = {}
for _, def in ipairs(ITEMS) do
	Placed[def.id] = {}
	DEF[def.id] = def
end

----------------------------------------------------------------------
-- TẠO / THU HỒI / XÓA
----------------------------------------------------------------------
local function spawnItem(def, cf, scale, color)
	local m = def.build()
	applyColor(m, color)
	m:ScaleTo(scale)
	m:PivotTo(cf)
	m.Parent = ItemsFolder
	m:SetAttribute("Kind", def.id)
	m:SetAttribute("Origin", cf)
	m:SetAttribute("SScale", scale)
	table.insert(Placed[def.id], m)
	m.Destroying:Connect(function()
		local list = Placed[def.id]
		local i = table.find(list, m)
		if i then table.remove(list, i) end
		if refreshCounts then refreshCounts() end
	end)
	local ok, err = pcall(def.activate, m)
	if not ok then warn("[Shin] Lỗi kích hoạt " .. def.id .. ": " .. tostring(err)) end
	refreshCounts()
	markDirty()
	return m
end

local function totalCount()
	local n = 0
	for _, def in ipairs(ITEMS) do n = n + #Placed[def.id] end
	return n
end

local function recall(def)
	local list = Placed[def.id]
	local m = list[#list]
	if m then
		m:Destroy()
		notify("Đã thu hồi: " .. def.name)
		markDirty()
	else
		notify("Chưa có " .. def.name .. " nào để thu hồi")
	end
	if def.tool and #Placed[def.id] == 0 then removeTool(def.tool) end
	refreshCounts()
end

local function clearAll(silent)
	cancelPlacing()
	for _, def in ipairs(ITEMS) do
		for i = #Placed[def.id], 1, -1 do
			local m = Placed[def.id][i]
			if m then m:Destroy() end
		end
		if def.tool then removeTool(def.tool) end
	end
	S.checkpoint = nil
	refreshCounts()
	if not silent then
		markDirty()
		notify("Đã xóa tất cả vật phẩm")
	end
end

----------------------------------------------------------------------
-- LƯU / TẢI
----------------------------------------------------------------------
local saveRF = nil
task.spawn(function()
	saveRF = ReplicatedStorage:WaitForChild("ShinObbySaveRF", 6)
end)
local fileName = "ShinObby_" .. tostring(LocalPlayer.UserId) .. ".json"

local function canFile()
	return type(writefile) == "function" and type(readfile) == "function"
end

local function collect()
	local list = {}
	for _, def in ipairs(ITEMS) do
		for _, m in ipairs(Placed[def.id]) do
			local cf = m:GetAttribute("Origin") or m:GetPivot()
			local c = { cf:GetComponents() }
			for i, v in ipairs(c) do c[i] = math.floor(v * 1000 + 0.5) / 1000 end
			local col = m:GetAttribute("UserColor")
			table.insert(list, {
				k = def.id, c = c, s = m:GetAttribute("SScale") or 1,
				col = col and { math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5) } or nil,
			})
		end
	end
	return HttpService:JSONEncode({ v = 2, items = list })
end

local function applyData(json)
	local ok, data = pcall(function() return HttpService:JSONDecode(json) end)
	if not ok or type(data) ~= "table" or type(data.items) ~= "table" then return 0 end
	local n = 0
	for _, e in ipairs(data.items) do
		if n >= CONFIG.MAX_ITEMS then break end
		local def = type(e) == "table" and DEF[e.k] or nil
		if def and type(e.c) == "table" and #e.c == 12 then
			local okc, cf = pcall(function() return CFrame.new(table.unpack(e.c)) end)
			if okc then
				local col = nil
				if type(e.col) == "table" and #e.col == 3 then
					col = Color3.fromRGB(e.col[1], e.col[2], e.col[3])
				end
				spawnItem(def, cf, math.clamp(tonumber(e.s) or 1, 0.5, 3), col)
				n = n + 1
			end
		end
	end
	return n
end

local function storeSave(json)
	if saveRF then
		local ok, a, b = pcall(function() return saveRF:InvokeServer("save", json) end)
		if ok and a then return true, "Đã lưu lên máy chủ" end
		return false, "Lỗi lưu: " .. tostring(ok and b or a)
	end
	if canFile() then
		local ok, err = pcall(writefile, fileName, json)
		if ok then return true, "Đã lưu vào file " .. fileName end
		return false, "Lỗi lưu file: " .. tostring(err)
	end
	S.memSave = json
	return true, "Chỉ lưu tạm trong phiên (thiếu ShinObbySave.server.lua)"
end

local function storeLoad()
	if saveRF then
		local ok, a, b = pcall(function() return saveRF:InvokeServer("load") end)
		if ok and a then return b end
		return nil
	end
	if canFile() then
		local ok, res = pcall(readfile, fileName)
		if ok then return res end
		return nil
	end
	return S.memSave
end

local dirty, autoOn, autoPending = false, false, false
markDirty = function()
	dirty = true
	if autoOn and not autoPending then
		autoPending = true
		task.delay(12, function()
			autoPending = false
			if autoOn and dirty then
				dirty = false
				local ok, msg = storeSave(collect())
				notify(ok and "Tự lưu: " .. totalCount() .. " vật phẩm" or msg)
			end
		end)
	end
end

local lastSave = 0
local function doSave()
	if os.clock() - lastSave < 3 then
		notify("Đợi vài giây rồi lưu tiếp")
		return
	end
	lastSave = os.clock()
	local ok, msg = storeSave(collect())
	if ok then dirty = false end
	notify(ok and (msg .. " (" .. totalCount() .. " vật phẩm)") or msg)
end

local function doLoad(silent)
	local data = storeLoad()
	if not data or data == "" then
		if not silent then notify("Chưa có dữ liệu đã lưu") end
		return
	end
	clearAll(true)
	local n = applyData(data)
	dirty = false
	notify("Đã tải " .. n .. " vật phẩm đã lưu")
end

----------------------------------------------------------------------
-- HỆ THỐNG ĐẶT VẬT PHẨM (GHOST)
----------------------------------------------------------------------
local Placing = nil
local PlacePanel = Instance.new("Frame")
PlacePanel.Name = "PlacePanel"
PlacePanel.AnchorPoint = Vector2.new(0.5, 1)
PlacePanel.Position = UDim2.new(0.5, 0, 1, -10)
PlacePanel.Size = UDim2.fromOffset(312, 158)
PlacePanel.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
PlacePanel.BackgroundTransparency = 0.1
PlacePanel.Visible = false
PlacePanel.Parent = Gui
corner(PlacePanel, 10)
stroke(PlacePanel, Color3.fromRGB(140, 110, 255), 1, 0.2)

local PlaceInfo = Instance.new("TextLabel")
PlaceInfo.BackgroundTransparency = 1
PlaceInfo.Position = UDim2.fromOffset(8, 3)
PlaceInfo.Size = UDim2.new(1, -16, 0, 16)
PlaceInfo.Font = Enum.Font.GothamBold
PlaceInfo.TextSize = 11
PlaceInfo.TextColor3 = Color3.fromRGB(220, 220, 255)
PlaceInfo.TextXAlignment = Enum.TextXAlignment.Left
PlaceInfo.Text = ""
PlaceInfo.Parent = PlacePanel

local function camBasis()
	local cf = cam().CFrame
	local look = cf.LookVector
	local f = Vector3.new(look.X, 0, look.Z)
	if f.Magnitude < 0.2 then
		local u = cf.UpVector
		f = Vector3.new(u.X, 0, u.Z)
	end
	if f.Magnitude < 0.01 then f = Vector3.new(0, 0, -1) end
	f = f.Unit
	if math.abs(f.X) > math.abs(f.Z) then
		f = Vector3.new(math.sign(f.X), 0, 0)
	else
		f = Vector3.new(0, 0, math.sign(f.Z))
	end
	return f, f:Cross(Vector3.yAxis)
end

local function refreshGhost(rescale)
	local PL = Placing
	if not PL then return end
	if rescale then PL.ghost:ScaleTo(PL.scale) end
	local H = PL.H * PL.scale
	PL.ghost:PivotTo(CFrame.new(PL.pos + Vector3.new(0, H / 2 + PL.yOff, 0)) * CFrame.Angles(0, PL.yaw, 0))
	PlaceInfo.Text = string.format("%s | X %.1f  Y %.1f  Z %.1f | x%.1f", PL.def.name,
		PL.pos.X, PL.pos.Y + PL.yOff, PL.pos.Z, PL.scale)
end

local function makeGhost(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
			d.Transparency = math.max(d.Transparency, 0.55)
		end
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = Color3.fromRGB(80, 255, 120)
	hl.FillTransparency = 0.7
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Adornee = model
	hl.Parent = model
end

cancelPlacing = function()
	if Placing then
		if Placing.ghost then Placing.ghost:Destroy() end
		Placing = nil
	end
	PlacePanel.Visible = false
end

local function snapXZ(v)
	local st = S.step
	return Vector3.new(roundTo(v.X, st), v.Y, roundTo(v.Z, st))
end

local function ghostRayParams()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local list = { FX }
	if S.char then table.insert(list, S.char) end
	if Placing then table.insert(list, Placing.ghost) end
	rp.FilterDescendantsInstances = list
	return rp
end

local function startPlacing(def)
	cancelPlacing()
	local ghost = def.build()
	applyColor(ghost, S.color)
	makeGhost(ghost)
	ghost.Parent = FX

	local look = cam().CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, -1) end
	flat = flat.Unit
	local yaw = roundTo(math.atan2(-flat.X, -flat.Z), math.pi / 2)

	local base = S.root and S.root.Position or cam().CFrame.Position
	local p0 = base + flat * 12
	Placing = { def = def, ghost = ghost, pos = Vector3.zero, yaw = yaw, scale = 1, yOff = 0, H = ghost:GetAttribute("H") or 4 }
	local res = workspace:Raycast(Vector3.new(p0.X, base.Y + 30, p0.Z), Vector3.new(0, -300, 0), ghostRayParams())
	local y = res and res.Position.Y or (base.Y - 3)
	Placing.pos = snapXZ(Vector3.new(p0.X, y, p0.Z))
	PlacePanel.Visible = true
	refreshGhost(true)
	notify("Chạm/nhấp mặt đất để dời vật phẩm, hoặc dùng nút chỉnh")
end

local function confirmPlacing()
	local PL = Placing
	if not PL then return end
	spawnItem(PL.def, PL.ghost:GetPivot(), PL.scale, S.color)
	notify("Đã đặt: " .. PL.def.name)
	if not S.repeatMode then cancelPlacing() end
end

local function addRow(y, defs)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(6, y)
	row.Size = UDim2.new(1, -12, 0, 30)
	row.Parent = PlacePanel
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.Padding = UDim.new(0, 4)
	lay.Parent = row
	local total = 0
	for _, d in ipairs(defs) do total = total + d.w end
	local out = {}
	local n = #defs
	for _, d in ipairs(defs) do
		out[d.key] = mkBtn(row, d.text, d.color or Color3.fromRGB(58, 58, 88),
			UDim2.new(d.w / total, -4 * (n - 1) / n, 1, 0))
	end
	return out
end

local STEPS = { 0.5, 1, 2, 4 }
do
	local r1 = addRow(22, {
		{ key = "left", text = "Trái", w = 1 }, { key = "right", text = "Phải", w = 1 },
		{ key = "fwd", text = "Tới", w = 1 }, { key = "back", text = "Lùi", w = 1 },
		{ key = "step", text = "Bước 1", w = 1.5, color = Color3.fromRGB(90, 70, 150) },
	})
	local r2 = addRow(56, {
		{ key = "rotl", text = "Xoay-", w = 1 }, { key = "rotr", text = "Xoay+", w = 1 },
		{ key = "up", text = "Lên", w = 1 }, { key = "down", text = "Xuống", w = 1.1 },
		{ key = "rep", text = "Lặp: Tắt", w = 1.5, color = Color3.fromRGB(90, 70, 150) },
	})
	local r3 = addRow(90, {
		{ key = "small", text = "Nhỏ", w = 1 }, { key = "big", text = "To", w = 1 },
		{ key = "ok", text = "Đặt", w = 2, color = Color3.fromRGB(46, 160, 90) },
		{ key = "cancel", text = "Hủy", w = 1.5, color = Color3.fromRGB(190, 70, 70) },
	})

	-- Hàng chọn màu
	local sw = Instance.new("Frame")
	sw.BackgroundTransparency = 1
	sw.Position = UDim2.fromOffset(6, 126)
	sw.Size = UDim2.new(1, -12, 0, 26)
	sw.Parent = PlacePanel
	local swLay = Instance.new("UIListLayout")
	swLay.FillDirection = Enum.FillDirection.Horizontal
	swLay.Padding = UDim.new(0, 3)
	swLay.Parent = sw
	local swBtns = {}
	local function refreshSwatches()
		for i, b in ipairs(swBtns) do
			local sel = (PALETTE[i][2] == S.color)
			b.stroke.Color = sel and Color3.new(1, 1, 1) or Color3.fromRGB(30, 30, 40)
			b.stroke.Thickness = sel and 2.5 or 1
		end
	end
	for i, pal in ipairs(PALETTE) do
		local b = mkBtn(sw, pal[2] and "" or "G", pal[2] or Color3.fromRGB(90, 90, 110), UDim2.fromOffset(26, 26))
		b.TextSize = 11
		local st = stroke(b, Color3.fromRGB(30, 30, 40), 1, 0)
		swBtns[i] = { btn = b, stroke = st }
		b.Activated:Connect(function()
			S.color = pal[2]
			if Placing then applyColor(Placing.ghost, S.color) end
			refreshSwatches()
		end)
	end
	-- swBtns giữ {btn, stroke}; viết lại hàm refresh cho đúng cấu trúc
	refreshSwatches = function()
		for i, b in ipairs(swBtns) do
			local sel = (PALETTE[i][2] == S.color)
			b.stroke.Color = sel and Color3.new(1, 1, 1) or Color3.fromRGB(30, 30, 40)
			b.stroke.Thickness = sel and 2.5 or 1
		end
	end
	refreshSwatches()

	local function nudge(dx, dz)
		if not Placing then return end
		local f, r = camBasis()
		Placing.pos = Placing.pos + (f * dz + r * dx) * S.step
		refreshGhost(false)
	end
	local function rotate(a)
		if not Placing then return end
		Placing.yaw = Placing.yaw + math.rad(a)
		refreshGhost(false)
	end
	local function lift(dy)
		if not Placing then return end
		Placing.yOff = Placing.yOff + dy * S.step
		refreshGhost(false)
	end
	local function rescale(ds)
		if not Placing then return end
		Placing.scale = math.clamp(math.floor((Placing.scale + ds) * 10 + 0.5) / 10, 0.5, 3)
		refreshGhost(true)
	end

	bindHold(r1.left, function() nudge(-1, 0) end, nil, 0.08)
	bindHold(r1.right, function() nudge(1, 0) end, nil, 0.08)
	bindHold(r1.fwd, function() nudge(0, 1) end, nil, 0.08)
	bindHold(r1.back, function() nudge(0, -1) end, nil, 0.08)
	bindHold(r2.rotl, function() rotate(-15) end, nil, 0.12)
	bindHold(r2.rotr, function() rotate(15) end, nil, 0.12)
	bindHold(r2.up, function() lift(1) end, nil, 0.08)
	bindHold(r2.down, function() lift(-1) end, nil, 0.08)
	bindHold(r3.small, function() rescale(-0.1) end, nil, 0.1)
	bindHold(r3.big, function() rescale(0.1) end, nil, 0.1)

	r1.step.Activated:Connect(function()
		local idx = table.find(STEPS, S.step) or 2
		idx = idx % #STEPS + 1
		S.step = STEPS[idx]
		r1.step.Text = "Bước " .. tostring(S.step)
	end)
	r2.rep.Activated:Connect(function()
		S.repeatMode = not S.repeatMode
		r2.rep.Text = S.repeatMode and "Lặp: Bật" or "Lặp: Tắt"
	end)
	r3.ok.Activated:Connect(confirmPlacing)
	r3.cancel.Activated:Connect(cancelPlacing)

	local tapStart = nil
	UserInputService.InputBegan:Connect(function(input, gp)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			if gp or not Placing then return end
			if input.KeyCode == Enum.KeyCode.R then rotate(15)
			elseif input.KeyCode == Enum.KeyCode.Return then confirmPlacing()
			elseif input.KeyCode == Enum.KeyCode.X then cancelPlacing() end
			return
		end
		if gp or not Placing then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			tapStart = { pos = input.Position, t = os.clock() }
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if not tapStart then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local ts = tapStart
		tapStart = nil
		if not Placing then return end
		if (input.Position - ts.pos).Magnitude < 10 and os.clock() - ts.t < 0.4 then
			local ray = cam():ScreenPointToRay(input.Position.X, input.Position.Y)
			local res = workspace:Raycast(ray.Origin, ray.Direction * 1000, ghostRayParams())
			if res then
				Placing.pos = snapXZ(res.Position)
				Placing.yOff = 0
				refreshGhost(false)
			end
		end
	end)
end

----------------------------------------------------------------------
-- BẢNG ĐIỀU KHIỂN CHÍNH
----------------------------------------------------------------------
local mainH = math.clamp(Gui.AbsoluteSize.Y - 60, 220, 340)

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Position = UDim2.fromOffset(10, 44)
Main.Size = UDim2.fromOffset(268, mainH)
Main.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Parent = Gui
corner(Main, 10)
stroke(Main, Color3.fromRGB(140, 110, 255), 1.2, 0.1)

local Title = Instance.new("Frame")
Title.Size = UDim2.new(1, 0, 0, 28)
Title.BackgroundColor3 = Color3.fromRGB(38, 30, 70)
Title.BorderSizePixel = 0
Title.Parent = Main

local TitleText = Instance.new("TextLabel")
TitleText.BackgroundTransparency = 1
TitleText.Position = UDim2.fromOffset(10, 0)
TitleText.Size = UDim2.new(1, -60, 1, 0)
TitleText.Font = Enum.Font.GothamBold
TitleText.TextSize = 13
TitleText.TextColor3 = Color3.new(1, 1, 1)
TitleText.TextXAlignment = Enum.TextXAlignment.Left
TitleText.Text = "Shin Obby Builder  (39)"
TitleText.Parent = Title

local MinBtn = mkBtn(Title, "-", Color3.fromRGB(70, 70, 110), UDim2.fromOffset(22, 20), UDim2.new(1, -52, 0, 4))
local CloseBtn = mkBtn(Title, "X", Color3.fromRGB(190, 60, 70), UDim2.fromOffset(22, 20), UDim2.new(1, -26, 0, 4))

local Body = Instance.new("Frame")
Body.Position = UDim2.fromOffset(0, 28)
Body.Size = UDim2.new(1, 0, 1, -28)
Body.BackgroundTransparency = 1
Body.Parent = Main

-- Tab nhóm
local CATS = {
	{ "all", "Tất cả" }, { "xay", "Xây" }, { "bay", "Bẫy" },
	{ "troll", "Troll" }, { "chay", "Chạy" }, { "do", "Đồ" },
}
local Tabs = Instance.new("Frame")
Tabs.BackgroundTransparency = 1
Tabs.Position = UDim2.fromOffset(6, 4)
Tabs.Size = UDim2.new(1, -12, 0, 22)
Tabs.Parent = Body
do
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.Padding = UDim.new(0, 3)
	lay.Parent = Tabs
end

local List = Instance.new("ScrollingFrame")
List.Position = UDim2.fromOffset(6, 30)
List.Size = UDim2.new(1, -12, 1, -66)
List.BackgroundTransparency = 1
List.BorderSizePixel = 0
List.ScrollBarThickness = 3
List.CanvasSize = UDim2.new()
List.AutomaticCanvasSize = Enum.AutomaticSize.Y
List.Parent = Body
do
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 5)
	lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = List
end

-- Hàng nút dưới: Lưu tất cả | Tải | Tự lưu | Xóa
local Footer = Instance.new("Frame")
Footer.BackgroundTransparency = 1
Footer.Position = UDim2.new(0, 6, 1, -32)
Footer.Size = UDim2.new(1, -12, 0, 26)
Footer.Parent = Body
do
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.Padding = UDim.new(0, 4)
	lay.Parent = Footer
end
local bSave = mkBtn(Footer, "Lưu tất cả", Color3.fromRGB(46, 130, 200), UDim2.fromOffset(86, 26))
local bLoad = mkBtn(Footer, "Tải", Color3.fromRGB(90, 90, 150), UDim2.fromOffset(44, 26))
local bAuto = mkBtn(Footer, "Tự lưu", Color3.fromRGB(70, 70, 90), UDim2.fromOffset(64, 26))
local bClear = mkBtn(Footer, "Xóa hết", Color3.fromRGB(150, 55, 65), UDim2.fromOffset(52, 26))
bSave.Activated:Connect(doSave)
bLoad.Activated:Connect(function() doLoad(false) end)
bAuto.Activated:Connect(function()
	autoOn = not autoOn
	bAuto.BackgroundColor3 = autoOn and Color3.fromRGB(46, 160, 90) or Color3.fromRGB(70, 70, 90)
	notify(autoOn and "Tự lưu: BẬT (12 giây sau mỗi thay đổi)" or "Tự lưu: TẮT")
	if autoOn then markDirty() end
end)
bClear.Activated:Connect(function() clearAll(false) end)

local CountLabels = {}
local Rows = {}
local catFilter = "all"

local function makePreview(def)
	local vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.fromOffset(40, 40)
	vp.Position = UDim2.fromOffset(6, 20)
	vp.BackgroundColor3 = Color3.fromRGB(14, 14, 22)
	vp.BorderSizePixel = 0
	vp.Ambient = Color3.fromRGB(170, 170, 180)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.LightDirection = Vector3.new(-1, -1.2, -0.6)
	corner(vp, 6)
	local ok = pcall(function()
		local model = def.build()
		model.Parent = vp
		local cf, size = model:GetBoundingBox()
		local camera = Instance.new("Camera")
		camera.FieldOfView = 40
		local dist = size.Magnitude * 1.3
		camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0.75, 0.6, 1).Unit * dist, cf.Position)
		camera.Parent = vp
		vp.CurrentCamera = camera
	end)
	if not ok then
		vp:Destroy()
		return nil
	end
	return vp
end

-- Chỉ dựng/hiện ảnh xem trước cho các hàng đang nhìn thấy (đỡ lag)
local function updatePreviews()
	local visibleAll = Main.Visible and Body.Visible
	local top = List.AbsolutePosition.Y
	local bottom = top + List.AbsoluteSize.Y
	for _, info in ipairs(Rows) do
		local row = info.row
		local y = row.AbsolutePosition.Y
		local vis = visibleAll and row.Visible and (y + row.AbsoluteSize.Y > top) and (y < bottom)
		if vis and not info.vp then
			info.vp = makePreview(info.def)
			if info.vp then info.vp.Parent = row end
		end
		if info.vp then info.vp.Visible = vis end
	end
end

local function applyFilter(cat)
	catFilter = cat
	for _, info in ipairs(Rows) do
		info.row.Visible = (cat == "all") or (info.def.cat == cat)
	end
	List.CanvasPosition = Vector2.zero
	for id, b in pairs(Tabs:GetAttributes()) do end
	for _, c in ipairs(CATS) do
		local b = Tabs:FindFirstChild("Tab_" .. c[1])
		if b then
			b.BackgroundColor3 = (c[1] == cat) and Color3.fromRGB(110, 80, 220) or Color3.fromRGB(50, 50, 72)
		end
	end
	task.defer(updatePreviews)
end

for _, c in ipairs(CATS) do
	local b = mkBtn(Tabs, c[2], Color3.fromRGB(50, 50, 72), UDim2.new(1 / #CATS, -3 * (#CATS - 1) / #CATS, 1, 0))
	b.Name = "Tab_" .. c[1]
	b.TextSize = 11
	b.Activated:Connect(function() applyFilter(c[1]) end)
end

for i, def in ipairs(ITEMS) do
	local row = Instance.new("Frame")
	row.LayoutOrder = i
	row.Size = UDim2.new(1, -6, 0, 62)
	row.BackgroundColor3 = Color3.fromRGB(32, 32, 46)
	row.BorderSizePixel = 0
	row.Parent = List
	corner(row, 8)

	local nameL = Instance.new("TextLabel")
	nameL.BackgroundTransparency = 1
	nameL.Position = UDim2.fromOffset(8, 3)
	nameL.Size = UDim2.new(1, -16, 0, 16)
	nameL.Font = Enum.Font.GothamBold
	nameL.TextSize = 12
	nameL.TextColor3 = Color3.fromRGB(235, 235, 255)
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.Parent = row
	CountLabels[def.id] = nameL

	local bCreate = mkBtn(row, "Tạo", Color3.fromRGB(46, 160, 90), UDim2.fromOffset(94, 32), UDim2.fromOffset(50, 24))
	local bRecall = mkBtn(row, "Thu hồi", Color3.fromRGB(190, 70, 70), UDim2.fromOffset(94, 32), UDim2.fromOffset(148, 24))
	bCreate.Activated:Connect(function() startPlacing(def) end)
	bRecall.Activated:Connect(function() recall(def) end)
	table.insert(Rows, { def = def, row = row, vp = nil })
end

refreshCounts = function()
	for _, def in ipairs(ITEMS) do
		local l = CountLabels[def.id]
		if l then l.Text = string.format("%s   x%d", def.name, #Placed[def.id]) end
	end
end
refreshCounts()

List:GetPropertyChangedSignal("CanvasPosition"):Connect(updatePreviews)
List:GetPropertyChangedSignal("AbsoluteSize"):Connect(updatePreviews)
applyFilter("all")

-- Nút tròn để mở lại khi đã đóng
local Icon = Instance.new("TextButton")
Icon.Name = "Icon"
Icon.Size = UDim2.fromOffset(36, 36)
Icon.Position = Main.Position
Icon.BackgroundColor3 = Color3.fromRGB(38, 30, 70)
Icon.Text = "S"
Icon.Font = Enum.Font.GothamBlack
Icon.TextSize = 18
Icon.TextColor3 = Color3.new(1, 1, 1)
Icon.AutoButtonColor = true
Icon.Visible = false
Icon.Parent = Gui
corner(Icon, 18)
stroke(Icon, Color3.fromRGB(140, 110, 255), 1.5, 0)

local dragState = { moved = false }
local iconDrag = { moved = false }
makeDraggable(Title, Main, dragState)
makeDraggable(Icon, Icon, iconDrag)

local collapsed = false
local function setCollapsed(c)
	collapsed = c
	MinBtn.Text = c and "+" or "-"
	if c then
		Body.Visible = false
		TweenService:Create(Main, TweenInfo.new(0.15), { Size = UDim2.fromOffset(268, 28) }):Play()
	else
		Body.Visible = true
		TweenService:Create(Main, TweenInfo.new(0.15), { Size = UDim2.fromOffset(268, mainH) }):Play()
		task.delay(0.2, updatePreviews)
	end
	task.defer(updatePreviews)
end
MinBtn.Activated:Connect(function() setCollapsed(not collapsed) end)

local function setClosed(closed)
	if closed then
		Icon.Position = Main.Position
		Main.Visible = false
		Icon.Visible = true
	else
		Main.Position = Icon.Position
		Main.Visible = true
		Icon.Visible = false
	end
	task.defer(updatePreviews)
end
CloseBtn.Activated:Connect(function() setClosed(true) end)
Icon.Activated:Connect(function()
	if iconDrag.moved then
		iconDrag.moved = false
		return
	end
	setClosed(false)
end)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setClosed(Main.Visible)
	end
end)

----------------------------------------------------------------------
-- HUD CẦU VỒNG: Shin Roblox - thiết bị - giờ - FPS
----------------------------------------------------------------------
local HUD = Instance.new("TextLabel")
HUD.Name = "HUD"
HUD.BackgroundTransparency = 1
HUD.Position = UDim2.fromOffset(8, 2)
HUD.Size = UDim2.fromOffset(340, 18)
HUD.Font = Enum.Font.GothamBold
HUD.TextSize = 13
HUD.RichText = true
HUD.TextXAlignment = Enum.TextXAlignment.Left
HUD.TextStrokeTransparency = 0.5
HUD.TextStrokeColor3 = Color3.new(0, 0, 0)
HUD.Text = ""
HUD.ZIndex = 30
HUD.Parent = Gui

local function deviceName()
	if UserInputService.VREnabled then return "VR" end
	if GuiService:IsTenFootInterface() then return "Console" end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.MouseEnabled then
		local vs = cam().ViewportSize
		if math.min(vs.X, vs.Y) >= 600 then return "Máy tính bảng" end
		return "Điện thoại"
	end
	if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then return "Tay cầm" end
	return "Máy tính"
end

local function rainbowText(text, t)
	local out = {}
	local i = 0
	for _, cp in utf8.codes(text) do
		local ch = utf8.char(cp)
		i = i + 1
		if ch == " " then
			out[#out + 1] = " "
		else
			local c = Color3.fromHSV((t * 0.3 + i * 0.045) % 1, 0.85, 1)
			out[#out + 1] = string.format('<font color="#%s">%s</font>', c:ToHex(), ch)
		end
	end
	return table.concat(out)
end

local fps, fpsAcc, fpsFrames = 60, 0, 0
RunService.RenderStepped:Connect(function(dt)
	fpsAcc = fpsAcc + dt
	fpsFrames = fpsFrames + 1
	if fpsAcc >= 0.5 then
		fps = math.floor(fpsFrames / fpsAcc + 0.5)
		fpsAcc = 0
		fpsFrames = 0
	end
end)

task.spawn(function()
	local device = deviceName()
	local lastDev = 0
	while Gui.Parent do
		if os.clock() - lastDev > 2 then
			device = deviceName()
			lastDev = os.clock()
		end
		local str = string.format("Shin Roblox - %s - %s - %d FPS", device, os.date("%H:%M:%S"), fps)
		HUD.Text = rainbowText(str, os.clock())
		task.wait(0.05)
	end
end)

----------------------------------------------------------------------
-- VÒNG LẶP CHÍNH + NHÂN VẬT
----------------------------------------------------------------------
RunService.Heartbeat:Connect(function(dt)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	S.char, S.hum, S.root = char, hum, root
	S.alive = (hum ~= nil and root ~= nil and hum.Health > 0)
	overlap.FilterDescendantsInstances = char and { char } or {}

	if S.boostUntil and os.clock() > S.boostUntil then
		endBoost()
	end

	for model, list in pairs(Updaters) do
		local i = 1
		while i <= #list do
			local ok, err = pcall(list[i], dt)
			if not ok then
				warn("[Shin] Lỗi vật phẩm " .. tostring(model.Name) .. ": " .. tostring(err))
				table.remove(list, i)
			else
				i = i + 1
			end
		end
	end
end)

local function onCharacter(char)
	S.char = char
	S.jumpOrig = nil
	stopRide()
	endBoost()
	task.spawn(function()
		local hum = char:WaitForChild("Humanoid", 10)
		local root = char:WaitForChild("HumanoidRootPart", 10)
		if not hum or not root then return end
		if S.checkpoint then
			task.wait(0.2)
			if char.Parent then
				char:PivotTo(S.checkpoint.cf)
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
		LocalPlayer:WaitForChild("Backpack", 10)
		task.wait(0.4)
		for kind, v in pairs(S.owned) do
			if v then giveTool(kind, true) end
		end
	end)
end

LocalPlayer.CharacterAdded:Connect(onCharacter)
if LocalPlayer.Character then onCharacter(LocalPlayer.Character) end

----------------------------------------------------------------------
-- LỜI CHÀO + TỰ TẢI DỮ LIỆU ĐÃ LƯU
----------------------------------------------------------------------
task.delay(0.8, function()
	notify(CONFIG.GREETING_TEXT)
	speak(CONFIG.GREETING_TEXT)
end)

if CONFIG.AUTO_LOAD then
	task.spawn(function()
		task.wait(4)
		doLoad(true)
	end)
end
