local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Lighting=game:GetService("Lighting")
local StarterGui=game:GetService("StarterGui")
local CoreGui=game:GetService("CoreGui")
local Workspace=game:GetService("Workspace")
local SoundService=game:GetService("SoundService")

local LocalPlayer=Players.LocalPlayer
while not LocalPlayer do
	task.wait()
	LocalPlayer=Players.LocalPlayer
end

local level=0
local alive=true
local scanToken=0
local connections={}
local cullRadius=nil
local cullList={}
local cullSet=setmetatable({},{__mode="k"})
local cullIndex=1
local gray=Color3.fromRGB(120,120,120)
local preloadBlocked=false
local render3d=true
local floorPart=nil
local floorY=0

local gui=Instance.new("ScreenGui")
gui.Name="FPSBoosterV2"
gui.ResetOnSpawn=false
gui.DisplayOrder=999999
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local okParent=pcall(function()
	gui.Parent=(gethui and gethui()) or CoreGui
end)
if not okParent or not gui.Parent then
	gui.Parent=LocalPlayer:WaitForChild("PlayerGui")
end

local function isOwn(i)
	local c=LocalPlayer.Character
	return c~=nil and i:IsDescendantOf(c)
end

local function isCharacterPart(i)
	local m=i:FindFirstAncestorOfClass("Model")
	return m~=nil and m:FindFirstChildOfClass("Humanoid")~=nil
end

local function registerCull(i)
	if not cullSet[i] then
		cullSet[i]=true
		cullList[#cullList+1]=i
	end
end

local function resetCull()
	for idx=1,#cullList do
		local part=cullList[idx]
		if part and part.Parent then
			pcall(function() part.LocalTransparencyModifier=0 end)
		end
	end
end

local function stopTracks(a)
	pcall(function()
		for _,t in ipairs(a:GetPlayingAnimationTracks()) do
			t:Stop(0)
		end
	end)
end

local function processInstance(i,p)
	if p<=0 then return end
	local own=isOwn(i)
	if i:IsA("BasePart") then
		i.CastShadow=false
		if p>=10 then
			i.Material=Enum.Material.SmoothPlastic
			i.Reflectance=0
			if i:IsA("MeshPart") or i:IsA("PartOperation") then
				pcall(function() i.RenderFidelity=Enum.RenderFidelity.Performance end)
			end
		end
		if own then return end
		if p>=25 then
			i.Color=gray
			if i:IsA("MeshPart") then
				pcall(function() i.TextureID="" end)
			end
			if i:IsA("PartOperation") then
				pcall(function() i.UsePartColor=true end)
			end
		end
		if p>=40 then
			registerCull(i)
			if i:IsA("MeshPart") or i:IsA("PartOperation") then
				pcall(function() i.CollisionFidelity=Enum.CollisionFidelity.Box end)
			end
		end
		if p>=50 and isCharacterPart(i) then
			i.CanCollide=false
			i.CanTouch=false
			i.CanQuery=false
		end
		if p>=90 and not i.CanCollide then
			i.CanQuery=false
			i.Transparency=1
		end
		if p>=100 then
			i.CanTouch=false
		end
	elseif i:IsA("ParticleEmitter") or i:IsA("Trail") or i:IsA("Beam") or i:IsA("Fire") or i:IsA("Smoke") or i:IsA("Sparkles") then
		if p>=50 then
			i:Destroy()
		else
			i.Enabled=false
		end
	elseif i:IsA("Explosion") or i:IsA("Highlight") or i:IsA("SelectionBox") or i:IsA("SelectionSphere") or i:IsA("Clouds") then
		i:Destroy()
	elseif i:IsA("Decal") or i:IsA("Texture") then
		if p>=10 and (not own or p>=100) then i:Destroy() end
	elseif i:IsA("SurfaceAppearance") then
		if p>=10 then i:Destroy() end
	elseif i:IsA("Clothing") or i:IsA("ShirtGraphic") then
		if p>=25 and (not own or p>=100) then i:Destroy() end
	elseif i:IsA("Accoutrement") then
		if p>=40 and not own then i:Destroy() end
	elseif i:IsA("DataModelMesh") then
		if p>=40 and not own then i:Destroy() end
	elseif i:IsA("PostEffect") or i:IsA("Atmosphere") then
		i:Destroy()
	elseif i:IsA("Sky") then
		if p>=10 then i:Destroy() end
	elseif i:IsA("PointLight") or i:IsA("SpotLight") or i:IsA("SurfaceLight") then
		if p>=50 then
			i:Destroy()
		elseif p>=10 then
			i.Enabled=false
		end
	elseif i:IsA("ForceField") then
		if p>=10 then i.Visible=false end
	elseif i:IsA("BillboardGui") or i:IsA("SurfaceGui") then
		if p>=25 then i.Enabled=false end
	elseif i:IsA("Sound") then
		if p>=70 then
			i:Destroy()
		else
			if p>=25 then i.Volume=0 end
			if p>=50 then i:Stop() end
		end
	elseif i:IsA("Humanoid") then
		if not own and p>=25 then
			pcall(function() i.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end)
			pcall(function() i.NameDisplayDistance=0 end)
			pcall(function() i.HealthDisplayDistance=0 end)
		end
	elseif i:IsA("Animator") or i:IsA("AnimationController") then
		if (not own and p>=30) or p>=100 then
			stopTracks(i)
			i:Destroy()
		end
	end
end

local function processGui(i,p)
	if p<25 or i:IsDescendantOf(gui) then return end
	if i:IsA("UIGradient") or i:IsA("UIStroke") then
		i:Destroy()
	elseif i:IsA("ViewportFrame") then
		if p>=40 then i.Visible=false end
	elseif i:IsA("UICorner") then
		if p>=60 then i:Destroy() end
	elseif i:IsA("ImageLabel") or i:IsA("ImageButton") then
		if p>=90 then i.Image="" end
	end
end

local function blockPreload()
	if preloadBlocked or not hookfunction then return end
	preloadBlocked=true
	pcall(function()
		local cp=game:GetService("ContentProvider")
		local repl=function() return end
		if newcclosure then repl=newcclosure(repl) end
		hookfunction(cp.PreloadAsync,repl)
	end)
end

local function applyRender(p)
	pcall(function() settings().Rendering.QualityLevel=Enum.QualityLevel.Level01 end)
	pcall(function() settings().Rendering.MeshPartDetailLevel=Enum.MeshPartDetailLevel.Level01 end)
	pcall(function()
		local s=UserSettings():GetService("UserGameSettings")
		s.SavedQualityLevel=Enum.SavedQualityLevel.QualityLevel1
		s.GraphicsQualityLevel=1
		if p>=25 then s.MasterVolume=0 end
	end)
	if p>=25 then
		pcall(function() SoundService.AmbientReverb=Enum.ReverbType.NoReverb end)
	end
	if setfpscap then pcall(setfpscap,999) end
end

local function applyLighting(p)
	pcall(function() Lighting.GlobalShadows=false end)
	pcall(function() Lighting.FogStart=0 end)
	pcall(function() Lighting.FogEnd=9e9 end)
	pcall(function() Lighting.ShadowSoftness=0 end)
	pcall(function() Lighting.EnvironmentDiffuseScale=0 end)
	pcall(function() Lighting.EnvironmentSpecularScale=0 end)
	pcall(function() Lighting.Brightness=2 end)
	if sethiddenproperty then
		pcall(function() sethiddenproperty(Lighting,"Technology",Enum.Technology.Compatibility) end)
	end
	if p>=25 then
		pcall(function() Lighting.Ambient=Color3.fromRGB(180,180,180) end)
		pcall(function() Lighting.OutdoorAmbient=Color3.fromRGB(180,180,180) end)
		pcall(function() Lighting.ColorShift_Top=Color3.new(0,0,0) end)
		pcall(function() Lighting.ColorShift_Bottom=Color3.new(0,0,0) end)
		pcall(function() Lighting.ClockTime=14 end)
		pcall(function() Lighting.ExposureCompensation=0 end)
	end
end

local function applyTerrain(p,full)
	local t=Workspace:FindFirstChildOfClass("Terrain")
	if not t then return end
	if p>=10 then
		pcall(function() t.WaterWaveSize=0 end)
		pcall(function() t.WaterWaveSpeed=0 end)
		pcall(function() t.WaterReflectance=0 end)
		local ok=pcall(function() t.Decoration=false end)
		if not ok and sethiddenproperty then
			pcall(function() sethiddenproperty(t,"Decoration",false) end)
		end
	end
	if p>=25 then
		pcall(function() t.WaterTransparency=1 end)
		if full then
			for _,m in ipairs(Enum.Material:GetEnumItems()) do
				pcall(function() t:SetMaterialColor(m,gray) end)
			end
		end
	end
end

local function applyCoreGui(p)
	if p>=70 then
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false) end)
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false) end)
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu,false) end)
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false) end)
	end
end

local function runScan(root,fn,p,token)
	local list=root:GetDescendants()
	for idx=1,#list do
		if token~=scanToken or not alive then return false end
		local i=list[idx]
		if i.Parent then pcall(fn,i,p) end
		if idx%1000==0 then task.wait() end
	end
	return true
end

local function scan(p)
	scanToken+=1
	local token=scanToken
	task.spawn(function()
		if not runScan(Workspace,processInstance,p,token) then return end
		if not runScan(Lighting,processInstance,p,token) then return end
		if not runScan(SoundService,processInstance,p,token) then return end
		local pg=LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then runScan(pg,processGui,p,token) end
	end)
end

local function apply(p)
	level=p
	if p>=40 then
		cullRadius=500-((p-40)/60)*440
	else
		cullRadius=nil
		resetCull()
	end
	if p>=10 then blockPreload() end
	applyRender(p)
	applyLighting(p)
	applyTerrain(p,true)
	applyCoreGui(p)
	scan(p)
end

local function onAdded(i)
	if level>0 and alive then
		task.defer(function()
			if i.Parent then pcall(processInstance,i,level) end
		end)
	end
end

local function onGuiAdded(i)
	if level>0 and alive then
		task.defer(function()
			if i.Parent then pcall(processGui,i,level) end
		end)
	end
end

table.insert(connections,Workspace.DescendantAdded:Connect(onAdded))
table.insert(connections,Lighting.DescendantAdded:Connect(onAdded))
table.insert(connections,SoundService.DescendantAdded:Connect(onAdded))

task.spawn(function()
	local pg=LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui",10)
	if pg and alive then
		table.insert(connections,pg.DescendantAdded:Connect(onGuiAdded))
	end
end)

table.insert(connections,RunService.Heartbeat:Connect(function()
	if not cullRadius then return end
	local cam=Workspace.CurrentCamera
	if not cam then return end
	local n=#cullList
	if n==0 then return end
	local pos=cam.CFrame.Position
	local budget=math.min(n,600)
	for _=1,budget do
		n=#cullList
		if n==0 then break end
		if cullIndex>n then cullIndex=1 end
		local part=cullList[cullIndex]
		if part and part.Parent then
			local d=(part.Position-pos).Magnitude-part.Size.Magnitude*0.5
			local target=d>cullRadius and 1 or 0
			if part.LocalTransparencyModifier~=target then
				part.LocalTransparencyModifier=target
			end
			cullIndex+=1
		else
			if part then cullSet[part]=nil end
			cullList[cullIndex]=cullList[n]
			cullList[n]=nil
		end
	end
end))

task.spawn(function()
	while alive do
		task.wait(3)
		if level>0 then
			applyRender(level)
			applyLighting(level)
			applyTerrain(level,false)
		end
	end
end)

local function clearTerrain()
	local char=LocalPlayer.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if root and not floorPart then
		floorY=root.Position.Y-root.Size.Y/2-(hum and hum.HipHeight or 2)
		floorPart=Instance.new("Part")
		floorPart.Anchored=true
		floorPart.CanCollide=true
		floorPart.Transparency=1
		floorPart.CastShadow=false
		floorPart.Size=Vector3.new(512,1,512)
		floorPart.Position=Vector3.new(root.Position.X,floorY-0.5,root.Position.Z)
		floorPart.Parent=Workspace
		RunService.Heartbeat:Connect(function()
			local c=LocalPlayer.Character
			local r=c and c:FindFirstChild("HumanoidRootPart")
			if r and floorPart and floorPart.Parent then
				floorPart.Position=Vector3.new(r.Position.X,floorY-0.5,r.Position.Z)
			end
		end)
	end
	local t=Workspace:FindFirstChildOfClass("Terrain")
	if t then pcall(function() t:Clear() end) end
end

local function make(class,props,parent)
	local o=Instance.new(class)
	for k,v in pairs(props) do o[k]=v end
	o.Parent=parent
	return o
end

local main=make("Frame",{
	Size=UDim2.new(0,230,0,216),
	Position=UDim2.new(0,10,0,60),
	BackgroundColor3=Color3.fromRGB(25,25,25),
	BorderSizePixel=0,
},gui)

local titleBar=make("Frame",{
	Size=UDim2.new(1,0,0,26),
	BackgroundColor3=Color3.fromRGB(50,50,50),
	BorderSizePixel=0,
},main)

local titleLabel=make("TextLabel",{
	Size=UDim2.new(1,-60,1,0),
	Position=UDim2.new(0,8,0,0),
	BackgroundTransparency=1,
	Text="FPS: 0",
	TextColor3=Color3.fromRGB(0,255,0),
	TextXAlignment=Enum.TextXAlignment.Left,
	Font=Enum.Font.Code,
	TextSize=16,
},titleBar)

local minBtn=make("TextButton",{
	Size=UDim2.new(0,26,0,22),
	Position=UDim2.new(1,-56,0,2),
	BackgroundColor3=Color3.fromRGB(90,90,90),
	BorderSizePixel=0,
	Text="-",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextSize=18,
},titleBar)

local closeBtn=make("TextButton",{
	Size=UDim2.new(0,26,0,22),
	Position=UDim2.new(1,-28,0,2),
	BackgroundColor3=Color3.fromRGB(170,40,40),
	BorderSizePixel=0,
	Text="X",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextSize=16,
},titleBar)

local body=make("Frame",{
	Size=UDim2.new(1,0,1,-26),
	Position=UDim2.new(0,0,0,26),
	BackgroundTransparency=1,
},main)

local levelLabel=make("TextLabel",{
	Size=UDim2.new(1,-20,0,22),
	Position=UDim2.new(0,10,0,8),
	BackgroundTransparency=1,
	Text="",
	TextColor3=Color3.new(1,1,1),
	TextXAlignment=Enum.TextXAlignment.Left,
	Font=Enum.Font.Code,
	TextSize=15,
},body)

local hit=make("Frame",{
	Size=UDim2.new(1,-20,0,28),
	Position=UDim2.new(0,10,0,36),
	BackgroundTransparency=1,
},body)

make("Frame",{
	Size=UDim2.new(1,0,0,8),
	Position=UDim2.new(0,0,0.5,-4),
	BackgroundColor3=Color3.fromRGB(80,80,80),
	BorderSizePixel=0,
},hit)

local knob=make("Frame",{
	Size=UDim2.new(0,14,0,22),
	Position=UDim2.new(0.5,-7,0.5,-11),
	BackgroundColor3=Color3.fromRGB(0,200,0),
	BorderSizePixel=0,
	ZIndex=2,
},hit)

local function button(text,color,x,y)
	return make("TextButton",{
		Size=UDim2.new(0.5,-15,0,30),
		Position=UDim2.new(x,x==0 and 10 or 5,0,y),
		BackgroundColor3=color,
		BorderSizePixel=0,
		Text=text,
		TextColor3=Color3.new(1,1,1),
		Font=Enum.Font.Code,
		TextSize=14,
	},body)
end

local applyBtn=button("Ap dung",Color3.fromRGB(40,110,40),0,74)
local maxBtn=button("Toi da 100%",Color3.fromRGB(150,40,40),0.5,74)
local render3dBtn=button("Tat 3D",Color3.fromRGB(60,60,120),0,110)
local terrainBtn=button("Xoa Terrain",Color3.fromRGB(120,80,30),0.5,110)

local statusLabel=make("TextLabel",{
	Size=UDim2.new(1,-20,0,36),
	Position=UDim2.new(0,10,0,146),
	BackgroundTransparency=1,
	Text="Chua ap dung",
	TextColor3=Color3.fromRGB(200,200,200),
	TextXAlignment=Enum.TextXAlignment.Left,
	TextYAlignment=Enum.TextYAlignment.Top,
	TextWrapped=true,
	Font=Enum.Font.Code,
	TextSize=13,
},body)

local value=60

local function setValue(v)
	value=math.clamp(math.floor(v+0.5),1,100)
	knob.Position=UDim2.new((value-1)/99,-7,0.5,-11)
	levelLabel.Text="Muc toi uu: "..value.."%"
end

setValue(60)

local sliding=false
local dragging=false
local dragStart
local startPos

local function setFromX(x)
	local rel=math.clamp((x-hit.AbsolutePosition.X)/math.max(hit.AbsoluteSize.X,1),0,1)
	setValue(rel*99+1)
end

table.insert(connections,hit.InputBegan:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		sliding=true
		setFromX(input.Position.X)
	end
end))

table.insert(connections,titleBar.InputBegan:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		dragging=true
		dragStart=input.Position
		startPos=main.Position
	end
end))

table.insert(connections,UIS.InputChanged:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then
		if sliding then
			setFromX(input.Position.X)
		elseif dragging and dragStart then
			local d=input.Position-dragStart
			main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
		end
	end
end))

table.insert(connections,UIS.InputEnded:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		sliding=false
		dragging=false
	end
end))

local minimized=false
minBtn.MouseButton1Click:Connect(function()
	minimized=not minimized
	body.Visible=not minimized
	main.Size=minimized and UDim2.new(0,230,0,26) or UDim2.new(0,230,0,216)
	minBtn.Text=minimized and "+" or "-"
end)

closeBtn.MouseButton1Click:Connect(function()
	alive=false
	scanToken+=1
	pcall(function() RunService:Set3dRenderingEnabled(true) end)
	for _,c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	gui:Destroy()
end)

applyBtn.MouseButton1Click:Connect(function()
	statusLabel.Text="Dang ap dung "..value.."%..."
	apply(value)
	statusLabel.Text="Da ap dung: "..value.."%"
end)

maxBtn.MouseButton1Click:Connect(function()
	setValue(100)
	statusLabel.Text="Dang xoa moi thu..."
	apply(100)
	statusLabel.Text="Da ap dung 100%. Vao lai game de reset."
end)

render3dBtn.MouseButton1Click:Connect(function()
	render3d=not render3d
	pcall(function() RunService:Set3dRenderingEnabled(render3d) end)
	render3dBtn.Text=render3d and "Tat 3D" or "Bat 3D"
	statusLabel.Text=render3d and "3D dang bat" or "3D da tat: FPS toi da, man hinh den"
end)

terrainBtn.MouseButton1Click:Connect(function()
	clearTerrain()
	statusLabel.Text="Da xoa Terrain, dung tren nen vo hinh"
end)

local frames=0
local last=os.clock()
table.insert(connections,RunService.RenderStepped:Connect(function()
	frames+=1
	local now=os.clock()
	if now-last>=0.5 then
		local fps=math.floor(frames/(now-last)+0.5)
		titleLabel.Text="FPS: "..fps
		if fps>=50 then
			titleLabel.TextColor3=Color3.fromRGB(0,255,0)
		elseif fps>=30 then
			titleLabel.TextColor3=Color3.fromRGB(255,220,0)
		else
			titleLabel.TextColor3=Color3.fromRGB(255,60,60)
		end
		frames=0
		last=now
	end
end))
