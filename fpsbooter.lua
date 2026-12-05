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

local alive=true
local connections={}
local ownChar=LocalPlayer.Character
table.insert(connections,LocalPlayer.CharacterAdded:Connect(function(c) ownChar=c end))

local gray=Color3.fromRGB(120,120,120)
local BUDGET=0.0025
local CULL_BUDGET=0.0015

local queue={}
local qh=1
local qt=0
local scanList=nil
local scanIdx=1
local scanRoots={}
local watching={}
local partHandlers={}
local classHandlers={}

local cullList={}
local cullSet=setmetatable({},{__mode="k"})
local cullPos=1
local cullRadius=0
local cullHandlerAdded=false
local cullStates={0,300,150,80}
local cullR={0,0.10,0.20,0.30}
local curCullIdx=1
local selCullIdx=1

local samples={}
local applied={}
local sel={}
local features={}
local buttons={}
local floorPart=nil
local floorY=0
local render3d=true
local busy3d=false
local preloadBlocked=false
local origMat=setmetatable({},{__mode="k"})
local naturalMats={}
for _,n in ipairs({"Grass","LeafyGrass","Ground","Mud","Sand","Rock","Slate","Basalt","Limestone","Sandstone","Pebble","Cobblestone","Asphalt","Pavement","Snow","Ice","Glacier","Salt","CrackedLava"}) do
	local ok,m=pcall(function() return Enum.Material[n] end)
	if ok and m then naturalMats[m]=true end
end
local naturalNames={"tree","rock","stone","bush","grass","flower","foliage","boulder","dirt","cliff","mountain"}

local function parentGui(g)
	local ok=pcall(function()
		g.Parent=(gethui and gethui()) or CoreGui
	end)
	if not ok or not g.Parent then
		g.Parent=LocalPlayer:WaitForChild("PlayerGui")
	end
end

local gui=Instance.new("ScreenGui")
gui.Name="FPSBoosterV3"
gui.ResetOnSpawn=false
gui.DisplayOrder=999999
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
parentGui(gui)

local coverGui=Instance.new("ScreenGui")
coverGui.Name="FPSBoosterCover"
coverGui.ResetOnSpawn=false
coverGui.IgnoreGuiInset=true
coverGui.DisplayOrder=999998
coverGui.Enabled=false
parentGui(coverGui)

local cover=Instance.new("Frame")
cover.Size=UDim2.new(1,0,1,0)
cover.BackgroundColor3=Color3.new(0,0,0)
cover.BorderSizePixel=0
cover.Active=true
cover.Parent=coverGui

local function notOwn(i)
	return not (ownChar~=nil and i:IsDescendantOf(ownChar))
end

local function nameHasNatural(n)
	n=string.lower(n)
	for k=1,#naturalNames do
		if string.find(n,naturalNames[k],1,true) then return true end
	end
	return false
end

local function isNatural(i)
	local m=origMat[i] or i.Material
	if naturalMats[m] then return true end
	if i.Name~="Part" and i.Name~="MeshPart" and nameHasNatural(i.Name) then return true end
	local p=i.Parent
	if p and p~=Workspace and nameHasNatural(p.Name) then return true end
	return false
end

local function stopTracks(a)
	pcall(function()
		for _,t in ipairs(a:GetPlayingAnimationTracks()) do
			t:Stop(0)
		end
	end)
end

local function getTerrain()
	return Workspace:FindFirstChildOfClass("Terrain")
end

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
	local t=getTerrain()
	if t then pcall(function() t:Clear() end) end
end

local function add(f)
	features[#features+1]=f
end

add{id="quality",label="Chat luong",r=0.08,min=1,keep=true,once=function()
	local r=settings().Rendering
	if r.QualityLevel~=Enum.QualityLevel.Level01 then
		r.QualityLevel=Enum.QualityLevel.Level01
	end
	pcall(function()
		local s=UserSettings():GetService("UserGameSettings")
		if s.SavedQualityLevel~=Enum.SavedQualityLevel.QualityLevel1 then
			s.SavedQualityLevel=Enum.SavedQualityLevel.QualityLevel1
		end
	end)
end}

if setfpscap then
	add{id="fpscap",label="Mo FPS cap",r=0,min=1,once=function()
		setfpscap(999)
	end}
end

add{id="shadow",label="Bong do",r=0.10,min=5,keep=true,
	once=function()
		if Lighting.GlobalShadows then Lighting.GlobalShadows=false end
		pcall(function()
			if Lighting.ShadowSoftness~=0 then Lighting.ShadowSoftness=0 end
		end)
	end,
	part=function(i)
		if i.CastShadow then i.CastShadow=false end
	end}

add{id="effects",label="Hieu ung AS",r=0.07,min=5,
	classes={"BlurEffect","BloomEffect","SunRaysEffect","ColorCorrectionEffect","DepthOfFieldEffect","Atmosphere"},
	cls=function(i) i:Destroy() end}

add{id="particles",label="Hat/Khoi/Lua",r=0.08,min=10,
	classes={"ParticleEmitter","Trail","Beam","Fire","Smoke","Sparkles","Explosion"},
	cls=function(i) i:Destroy() end}

add{id="fog",label="Suong mu",r=0.01,min=10,keep=true,once=function()
	if Lighting.FogEnd<9e8 then Lighting.FogEnd=9e9 end
	if Lighting.FogStart~=0 then Lighting.FogStart=0 end
end}

if hookfunction then
	add{id="preload",label="Chan tai",r=0.01,min=10,once=function()
		if preloadBlocked then return end
		preloadBlocked=true
		local cp=game:GetService("ContentProvider")
		local repl=function() return end
		if newcclosure then repl=newcclosure(repl) end
		hookfunction(cp.PreloadAsync,repl)
	end}
end

add{id="lights",label="Den",r=0.05,min=15,
	classes={"PointLight","SpotLight","SurfaceLight"},
	cls=function(i) i:Destroy() end}

add{id="material",label="Vat lieu",r=0.04,min=15,
	part=function(i)
		if origMat[i]==nil then origMat[i]=i.Material end
		if i.Material~=Enum.Material.SmoothPlastic then i.Material=Enum.Material.SmoothPlastic end
		if i.Reflectance~=0 then i.Reflectance=0 end
	end}

add{id="mesh",label="Chi tiet mesh",r=0.05,min=20,
	once=function()
		pcall(function() settings().Rendering.MeshPartDetailLevel=Enum.MeshPartDetailLevel.Level01 end)
	end,
	part=function(i,own)
		if i:IsA("MeshPart") or i:IsA("PartOperation") then
			pcall(function()
				if i.RenderFidelity~=Enum.RenderFidelity.Performance then
					i.RenderFidelity=Enum.RenderFidelity.Performance
				end
			end)
			if not own then
				pcall(function() i.CollisionFidelity=Enum.CollisionFidelity.Box end)
			end
		end
	end}

add{id="texture",label="Texture",r=0.06,min=20,
	classes={"Decal","Texture","SurfaceAppearance"},
	cls=function(i)
		if notOwn(i) then i:Destroy() end
	end,
	part=function(i,own)
		if not own and i:IsA("MeshPart") then
			pcall(function()
				if i.TextureID~="" then i.TextureID="" end
			end)
		end
	end}

add{id="grass",label="Co",r=0.05,min=25,once=function()
	local t=getTerrain()
	if not t then return end
	local ok=pcall(function() t.Decoration=false end)
	if not ok and sethiddenproperty then
		pcall(sethiddenproperty,t,"Decoration",false)
	end
end}

add{id="color",label="Xoa mau sac",r=0.01,min=30,
	once=function()
		pcall(function() Lighting.Ambient=Color3.fromRGB(180,180,180) end)
		pcall(function() Lighting.OutdoorAmbient=Color3.fromRGB(180,180,180) end)
		pcall(function() Lighting.ColorShift_Top=Color3.new(0,0,0) end)
		pcall(function() Lighting.ColorShift_Bottom=Color3.new(0,0,0) end)
		local t=getTerrain()
		if not t then return end
		task.spawn(function()
			local n=0
			for _,m in ipairs(Enum.Material:GetEnumItems()) do
				pcall(function() t:SetMaterialColor(m,gray) end)
				n+=1
				if n%10==0 then task.wait() end
			end
		end)
	end,
	part=function(i,own)
		if not own and i.Color~=gray then i.Color=gray end
	end}

add{id="sky",label="Bau troi/May",r=0.01,min=30,
	classes={"Sky","Clouds"},
	cls=function(i) i:Destroy() end}

add{id="sound",label="Am thanh",r=0.03,min=30,
	once=function()
		pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume=0 end)
		pcall(function() SoundService.AmbientReverb=Enum.ReverbType.NoReverb end)
	end,
	classes={"Sound"},
	cls=function(i)
		i.Volume=0
		i:Stop()
	end}

add{id="water",label="Nuoc",r=0.03,min=35,keep=true,once=function()
	local t=getTerrain()
	if not t then return end
	pcall(function() if t.WaterWaveSize~=0 then t.WaterWaveSize=0 end end)
	pcall(function() if t.WaterWaveSpeed~=0 then t.WaterWaveSpeed=0 end end)
	pcall(function() if t.WaterReflectance~=0 then t.WaterReflectance=0 end end)
	pcall(function() if t.WaterTransparency~=1 then t.WaterTransparency=1 end end)
end}

add{id="cull",label="Tam nhin",r=0,min=40,special=true}

add{id="anim",label="Anim nguoi khac",r=0.07,min=40,
	classes={"Animator","AnimationController"},
	cls=function(i)
		if notOwn(i) then
			stopTracks(i)
			i:Destroy()
		end
	end}

add{id="gear",label="Do nguoi khac",r=0.06,min=45,
	classes={"Accessory","Hat","Shirt","Pants","ShirtGraphic","Humanoid"},
	cls=function(i)
		if not notOwn(i) then return end
		if i.ClassName=="Humanoid" then
			pcall(function() i.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end)
			pcall(function() i.NameDisplayDistance=0 end)
			pcall(function() i.HealthDisplayDistance=0 end)
		else
			i:Destroy()
		end
	end}

add{id="guifx",label="GUI hieu ung",r=0.04,min=50,
	classes={"UIStroke","UIGradient","ViewportFrame","BillboardGui","SurfaceGui"},
	cls=function(i)
		if i:IsDescendantOf(gui) then return end
		local cn=i.ClassName
		if cn=="UIStroke" or cn=="UIGradient" then
			i:Destroy()
		elseif cn=="ViewportFrame" then
			i.Visible=false
		else
			i.Enabled=false
		end
	end}

add{id="outfit",label="Xoa trang phuc",r=0.04,min=50,
	classes={"Shirt","Pants","ShirtGraphic","Accessory","Hat","CharacterMesh","BodyColors"},
	cls=function(i) i:Destroy() end}

add{id="alleffects",label="Xoa all hieu ung",r=0.05,min=55,
	classes={"BlurEffect","BloomEffect","SunRaysEffect","ColorCorrectionEffect","DepthOfFieldEffect","Atmosphere","ParticleEmitter","Trail","Beam","Fire","Smoke","Sparkles","Explosion","Highlight","SelectionBox","SelectionSphere","SurfaceSelection","ForceField","PointLight","SpotLight","SurfaceLight","Sky","Clouds"},
	cls=function(i) i:Destroy() end}

add{id="coregui",label="Tat Chat/List",r=0.02,min=70,once=function()
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu,false) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false) end)
end}

add{id="meshspecial",label="Mesh dac biet",r=0.04,min=75,
	classes={"SpecialMesh","BlockMesh","CylinderMesh","FileMesh"},
	cls=function(i)
		if notOwn(i) then i:Destroy() end
	end}

add{id="natural",label="Xoa dat/da/cay",r=0.08,min=80,
	part=function(i,own)
		if own then return end
		if i.Transparency<1 and isNatural(i) then
			i.Transparency=1
			if i.CastShadow then i.CastShadow=false end
		end
	end}

if sethiddenproperty then
	add{id="tech",label="Do hoa thap",r=0.10,min=80,once=function()
		sethiddenproperty(Lighting,"Technology",Enum.Technology.Compatibility)
	end}
end

add{id="hide",label="An vat ao",r=0.08,min=85,
	part=function(i,own)
		if not own and not i.CanCollide and i.Transparency<1 then
			i.Transparency=1
			i.CanQuery=false
		end
	end}

add{id="imggui",label="Anh GUI",r=0.02,min=90,
	classes={"ImageLabel","ImageButton"},
	cls=function(i)
		if i:IsDescendantOf(gui) then return end
		if i.Image~="" then i.Image="" end
	end}

add{id="touch",label="Tat Touch",r=0.03,min=95,
	part=function(i,own)
		if not own and i.CanTouch then i.CanTouch=false end
	end}

add{id="terrain",label="Xoa Terrain",r=0.15,min=100,once=clearTerrain}

local function dispatch(i)
	local cn=i.ClassName
	if cn=="Terrain" then return end
	local ch=classHandlers[cn]
	if ch then
		for k=1,#ch do ch[k](i) end
	end
	if #partHandlers>0 and i:IsA("BasePart") then
		local own=ownChar~=nil and i:IsDescendantOf(ownChar)
		for k=1,#partHandlers do partHandlers[k](i,own) end
	end
end

local function watch(root)
	if not root or watching[root] then return end
	watching[root]=true
	table.insert(connections,root.DescendantAdded:Connect(function(i)
		qt+=1
		queue[qt]=i
	end))
end

local function startScan()
	scanRoots={Workspace,Lighting,SoundService}
	local pg=LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then table.insert(scanRoots,pg) end
	scanList=nil
	scanIdx=1
	watch(Workspace)
	watch(Lighting)
	watch(SoundService)
	watch(pg)
end

table.insert(connections,RunService.Heartbeat:Connect(function()
	if qt<qh and not scanList and #scanRoots==0 then return end
	local t0=os.clock()
	local n=0
	while qh<=qt do
		local i=queue[qh]
		queue[qh]=nil
		qh+=1
		if i and i.Parent then pcall(dispatch,i) end
		n+=1
		if n%10==0 and os.clock()-t0>BUDGET then return end
	end
	qh=1
	qt=0
	while true do
		if not scanList then
			local r=table.remove(scanRoots,1)
			if not r then return end
			scanList=r:GetDescendants()
			scanIdx=1
			return
		end
		local len=#scanList
		while scanIdx<=len do
			local i=scanList[scanIdx]
			scanIdx+=1
			if i.Parent then pcall(dispatch,i) end
			n+=1
			if n%10==0 and os.clock()-t0>BUDGET then return end
		end
		scanList=nil
	end
end))

local function cullPartHandler(i,own)
	if not own and not cullSet[i] then
		cullSet[i]=true
		cullList[#cullList+1]=i
	end
end

local function resetCull()
	task.spawn(function()
		for idx=1,#cullList do
			local part=cullList[idx]
			if part and part.Parent then
				pcall(function() part.LocalTransparencyModifier=0 end)
			end
			if idx%400==0 then task.wait() end
		end
	end)
end

table.insert(connections,RunService.Heartbeat:Connect(function()
	if cullRadius<=0 then return end
	local cam=Workspace.CurrentCamera
	if not cam then return end
	local n=#cullList
	if n==0 then return end
	local pos=cam.CFrame.Position
	local t0=os.clock()
	local R=cullRadius
	local near=R*0.85
	for k=1,n do
		n=#cullList
		if n==0 then break end
		if cullPos>n then cullPos=1 end
		local part=cullList[cullPos]
		if part and part.Parent then
			local d=(part.Position-pos).Magnitude-part.Size.Magnitude*0.5
			local cur=part.LocalTransparencyModifier
			if d>R then
				if cur<1 then part.LocalTransparencyModifier=1 end
			elseif d<near then
				if cur>0 then part.LocalTransparencyModifier=0 end
			end
			cullPos+=1
		else
			if part then cullSet[part]=nil end
			cullList[cullPos]=cullList[n]
			cullList[n]=nil
		end
		if k%25==0 and os.clock()-t0>CULL_BUDGET then break end
	end
end))

task.spawn(function()
	while alive do
		task.wait(5)
		for _,f in ipairs(features) do
			if f.keep and applied[f.id] and f.once then
				pcall(f.once)
			end
		end
	end
end)

local function avgFps()
	local n=#samples
	if n==0 then return 0 end
	local s=0
	for k=1,n do s+=samples[k] end
	return s/n
end

local function estimate()
	local prod=1
	local any=false
	for _,f in ipairs(features) do
		if not f.special and sel[f.id] and not applied[f.id] then
			prod*=(1-f.r)
			any=true
		end
	end
	if selCullIdx~=curCullIdx then
		prod*=(1-cullR[selCullIdx])/(1-cullR[curCullIdx])
		any=true
	end
	prod=math.max(prod,0.15)
	local base=avgFps()
	return base,base/prod,any
end

local function make(class,props,parent)
	local o=Instance.new(class)
	for k,v in pairs(props) do o[k]=v end
	o.Parent=parent
	return o
end

local main=make("Frame",{
	Size=UDim2.new(0,190,0,308),
	Position=UDim2.new(0,6,0,40),
	BackgroundColor3=Color3.fromRGB(25,25,25),
	BorderSizePixel=0,
},gui)

local titleBar=make("Frame",{
	Size=UDim2.new(1,0,0,22),
	BackgroundColor3=Color3.fromRGB(50,50,50),
	BorderSizePixel=0,
},main)

local titleLabel=make("TextLabel",{
	Size=UDim2.new(0,66,1,0),
	Position=UDim2.new(0,4,0,0),
	BackgroundTransparency=1,
	Text="FPS: 0",
	TextColor3=Color3.fromRGB(0,255,0),
	TextXAlignment=Enum.TextXAlignment.Left,
	Font=Enum.Font.Code,
	TextSize=12,
},titleBar)

local minBtn=make("TextButton",{
	Size=UDim2.new(0,20,0,18),
	Position=UDim2.new(1,-42,0,2),
	BackgroundColor3=Color3.fromRGB(90,90,90),
	BorderSizePixel=0,
	Text="-",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextSize=14,
},titleBar)

local closeBtn=make("TextButton",{
	Size=UDim2.new(0,20,0,18),
	Position=UDim2.new(1,-21,0,2),
	BackgroundColor3=Color3.fromRGB(170,40,40),
	BorderSizePixel=0,
	Text="X",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextSize=12,
},titleBar)

local body=make("Frame",{
	Size=UDim2.new(1,0,1,-22),
	Position=UDim2.new(0,0,0,22),
	BackgroundTransparency=1,
},main)

local infoLabel=make("TextLabel",{
	Size=UDim2.new(1,-12,0,14),
	Position=UDim2.new(0,6,0,3),
	BackgroundTransparency=1,
	Text="TB 0 fps",
	TextColor3=Color3.fromRGB(255,220,100),
	TextXAlignment=Enum.TextXAlignment.Left,
	Font=Enum.Font.Code,
	TextSize=11,
},body)

local hit=make("Frame",{
	Size=UDim2.new(1,-52,0,22),
	Position=UDim2.new(0,6,0,20),
	BackgroundTransparency=1,
},body)

make("Frame",{
	Size=UDim2.new(1,0,0,6),
	Position=UDim2.new(0,0,0.5,-3),
	BackgroundColor3=Color3.fromRGB(80,80,80),
	BorderSizePixel=0,
},hit)

local knob=make("Frame",{
	Size=UDim2.new(0,12,0,18),
	Position=UDim2.new(0.5,-6,0.5,-9),
	BackgroundColor3=Color3.fromRGB(0,200,0),
	BorderSizePixel=0,
	ZIndex=2,
},hit)

local pctLabel=make("TextLabel",{
	Size=UDim2.new(0,38,0,22),
	Position=UDim2.new(1,-44,0,20),
	BackgroundTransparency=1,
	Text="60%",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextSize=12,
},body)

local scroll=make("ScrollingFrame",{
	Size=UDim2.new(1,-12,0,138),
	Position=UDim2.new(0,6,0,46),
	BackgroundColor3=Color3.fromRGB(18,18,18),
	BorderSizePixel=0,
	ScrollBarThickness=3,
	CanvasSize=UDim2.new(0,0,0,0),
	AutomaticCanvasSize=Enum.AutomaticSize.Y,
},body)

make("UIGridLayout",{
	CellSize=UDim2.new(0,84,0,22),
	CellPadding=UDim2.new(0,4,0,4),
	SortOrder=Enum.SortOrder.LayoutOrder,
},scroll)

local function bottomButton(text,color,x)
	return make("TextButton",{
		Size=UDim2.new(0,56,0,22),
		Position=UDim2.new(0,x,0,189),
		BackgroundColor3=color,
		BorderSizePixel=0,
		Text=text,
		TextColor3=Color3.new(1,1,1),
		Font=Enum.Font.Code,
		TextSize=11,
	},body)
end

local applyBtn=bottomButton("Ap dung",Color3.fromRGB(40,110,40),6)
local render3dBtn=bottomButton("Tat 3D",Color3.fromRGB(60,60,120),67)
local allBtn=bottomButton("Chon het",Color3.fromRGB(150,40,40),128)

local scanBtn=make("TextButton",{
	Size=UDim2.new(0.5,-9,0,22),
	Position=UDim2.new(0,6,0,214),
	BackgroundColor3=Color3.fromRGB(190,110,20),
	BorderSizePixel=0,
	Text="Quet va xem",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextSize=11,
},body)

local card=make("Frame",{
	AnchorPoint=Vector2.new(1,0),
	Size=UDim2.new(0,150,0,222),
	Position=UDim2.new(1,-6,0,40),
	BackgroundColor3=Color3.fromRGB(25,25,25),
	BorderSizePixel=0,
},gui)

local avatar=make("ImageLabel",{
	Size=UDim2.new(0,130,0,130),
	Position=UDim2.new(0.5,-65,0,10),
	BackgroundColor3=Color3.fromRGB(45,45,45),
	BorderSizePixel=0,
	Image="",
},card)

local nameLabel=make("TextLabel",{
	Size=UDim2.new(1,-10,0,24),
	Position=UDim2.new(0,5,0,146),
	BackgroundTransparency=1,
	Text=LocalPlayer.DisplayName,
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextScaled=true,
},card)
make("UITextSizeConstraint",{MaxTextSize=18,MinTextSize=9},nameLabel)

make("TextLabel",{
	Size=UDim2.new(1,-10,0,16),
	Position=UDim2.new(0,5,0,172),
	BackgroundTransparency=1,
	Text="@"..LocalPlayer.Name,
	TextColor3=Color3.fromRGB(170,170,170),
	Font=Enum.Font.Code,
	TextSize=12,
},card)

local createdText="Khong ro"
pcall(function()
	local ts=os.time()-LocalPlayer.AccountAge*86400
	createdText=os.date("!%d/%m/%Y",ts).." ("..LocalPlayer.AccountAge.." ngay)"
end)

make("TextLabel",{
	Size=UDim2.new(1,-10,0,30),
	Position=UDim2.new(0,5,0,190),
	BackgroundTransparency=1,
	Text="Ngay tao acc:\n"..createdText,
	TextColor3=Color3.fromRGB(255,220,100),
	TextWrapped=true,
	Font=Enum.Font.Code,
	TextSize=11,
},card)

task.spawn(function()
	local ok,img=pcall(function()
		return Players:GetUserThumbnailAsync(LocalPlayer.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150)
	end)
	if ok and img and alive then avatar.Image=img end
end)

local statusLabel=make("TextLabel",{
	Size=UDim2.new(1,-12,0,42),
	Position=UDim2.new(0,6,0,240),
	BackgroundTransparency=1,
	Text="Chon % hoac tung nut roi bam Ap dung",
	TextColor3=Color3.fromRGB(200,200,200),
	TextXAlignment=Enum.TextXAlignment.Left,
	TextYAlignment=Enum.TextYAlignment.Top,
	TextWrapped=true,
	Font=Enum.Font.Code,
	TextSize=11,
},body)

local colNormal=Color3.fromRGB(55,55,55)
local colSel=Color3.fromRGB(40,120,40)
local colDone=Color3.fromRGB(40,70,130)

local function updateInfo()
	local base,est,any=estimate()
	if any and base>0 then
		local pct=math.floor((est/base-1)*100+0.5)
		infoLabel.Text=string.format("TB %d | ~%d (+%d%%)",math.floor(base+0.5),math.floor(est+0.5),pct)
	else
		infoLabel.Text=string.format("TB %d fps",math.floor(base+0.5))
	end
end

local function refresh()
	for _,f in ipairs(features) do
		local b=buttons[f.id]
		if f.special then
			b.Text=selCullIdx==1 and "Tam nhin" or ("Tam nhin "..cullStates[selCullIdx])
			if selCullIdx~=curCullIdx then
				b.BackgroundColor3=colSel
			elseif curCullIdx>1 then
				b.BackgroundColor3=colDone
			else
				b.BackgroundColor3=colNormal
			end
		elseif applied[f.id] then
			b.BackgroundColor3=colDone
		elseif sel[f.id] then
			b.BackgroundColor3=colSel
		else
			b.BackgroundColor3=colNormal
		end
	end
	updateInfo()
end

for idx,f in ipairs(features) do
	local b=make("TextButton",{
		BackgroundColor3=colNormal,
		BorderSizePixel=0,
		Text=f.label,
		TextColor3=Color3.new(1,1,1),
		Font=Enum.Font.Code,
		TextSize=11,
		TextScaled=true,
		LayoutOrder=idx,
	},scroll)
	make("UITextSizeConstraint",{MaxTextSize=11,MinTextSize=7},b)
	buttons[f.id]=b
	b.MouseButton1Click:Connect(function()
		if f.special then
			selCullIdx=selCullIdx%#cullStates+1
		elseif not applied[f.id] then
			sel[f.id]=not sel[f.id]
		end
		refresh()
	end)
end

local value=60

local function selectByPercent(p)
	for _,f in ipairs(features) do
		if not f.special then sel[f.id]=f.min<=p end
	end
	if p>=85 then
		selCullIdx=4
	elseif p>=60 then
		selCullIdx=3
	elseif p>=40 then
		selCullIdx=2
	else
		selCullIdx=1
	end
	refresh()
end

local function setValue(v)
	local nv=math.clamp(math.floor(v+0.5),1,100)
	knob.Position=UDim2.new((nv-1)/99,-6,0.5,-9)
	pctLabel.Text=nv.."%"
	if nv~=value then
		value=nv
		selectByPercent(value)
	end
end

value=0
setValue(60)

local function applySelected(prefix)
	prefix=prefix or ""
	local before=avgFps()
	local added=false
	for _,f in ipairs(features) do
		if not f.special and sel[f.id] and not applied[f.id] then
			applied[f.id]=true
			added=true
			if f.once then pcall(f.once) end
			if f.part then partHandlers[#partHandlers+1]=f.part end
			if f.classes then
				for _,c in ipairs(f.classes) do
					classHandlers[c]=classHandlers[c] or {}
					table.insert(classHandlers[c],f.cls)
				end
			end
		end
	end
	if selCullIdx~=curCullIdx then
		curCullIdx=selCullIdx
		cullRadius=cullStates[curCullIdx]
		if cullRadius>0 then
			if not cullHandlerAdded then
				cullHandlerAdded=true
				partHandlers[#partHandlers+1]=cullPartHandler
				added=true
			end
		else
			resetCull()
		end
	end
	if added then startScan() end
	refresh()
	statusLabel.Text=prefix.."Dang ap dung..."
	task.delay(6,function()
		if alive then
			statusLabel.Text=prefix..string.format("Thuc te: %d -> %d fps",math.floor(before+0.5),math.floor(avgFps()+0.5))
		end
	end)
end

local W={
	Part=1,WedgePart=1,CornerWedgePart=1,TrussPart=1,SpawnLocation=1,Seat=1,VehicleSeat=1,
	MeshPart=3,UnionOperation=4,NegateOperation=4,IntersectOperation=4,
	ParticleEmitter=8,Trail=5,Beam=4,Fire=6,Smoke=6,Sparkles=6,Explosion=10,
	PointLight=5,SpotLight=6,SurfaceLight=5,
	Decal=1.5,Texture=1.5,SurfaceAppearance=4,
	Humanoid=25,Animator=12,AnimationController=12,
	Sound=2,BillboardGui=6,SurfaceGui=6,ViewportFrame=15,
	BlurEffect=15,BloomEffect=15,SunRaysEffect=10,ColorCorrectionEffect=6,DepthOfFieldEffect=15,Atmosphere=10,Sky=2,Clouds=5,
	UIStroke=1,UIGradient=1,
}

local isPart={Part=true,WedgePart=true,CornerWedgePart=true,TrussPart=true,SpawnLocation=true,Seat=true,VehicleSeat=true,MeshPart=true,UnionOperation=true,NegateOperation=true,IntersectOperation=true}
local isMesh={MeshPart=true,UnionOperation=true,NegateOperation=true,IntersectOperation=true}

local CAT={
	MeshPart="mesh",UnionOperation="mesh",NegateOperation="mesh",IntersectOperation="mesh",
	ParticleEmitter="fx",Trail="fx",Beam="fx",Fire="fx",Smoke="fx",Sparkles="fx",Explosion="fx",
	BlurEffect="fx",BloomEffect="fx",SunRaysEffect="fx",ColorCorrectionEffect="fx",DepthOfFieldEffect="fx",Atmosphere="fx",
	PointLight="light",SpotLight="light",SurfaceLight="light",
	Decal="tex",Texture="tex",SurfaceAppearance="tex",
	Sound="sound",BillboardGui="gui",SurfaceGui="gui",ViewportFrame="gui",
	Humanoid="hum",Animator="anim",AnimationController="anim",
}

local destroyCls={
	ParticleEmitter=true,Trail=true,Beam=true,Fire=true,Smoke=true,Sparkles=true,Explosion=true,
	PointLight=true,SpotLight=true,SurfaceLight=true,Decal=true,Texture=true,SurfaceAppearance=true,
}

local treeKw={"tree","leaf","leaves","bush","grass","flower","plant","palm","pine","forest","foliage","cay"}
local animalKw={"animal","dog","cat","bird","fish","deer","cow","pig","horse","sheep","wolf","bear","chicken","rabbit","pet","monster","zombie"}
local itemKw={"item","pickup","coin","drop","loot","gem","crate","chest","weapon","sword","gun"}

local function fmt(n)
	if n>=1000 then
		return string.format("%.1fk",n/1000)
	end
	return tostring(math.floor(n))
end

local function normName(n)
	local r=string.gsub(n,"[%d%s_%-%(%)%.]+$","")
	if r=="" then r=n end
	return r
end

local function nameMatch(n,list)
	n=string.lower(n)
	for k=1,#list do
		if string.find(n,list[k],1,true) then return true end
	end
	return false
end

local function kindOf(g)
	if g.kindOv then return g.kindOv end
	if g.player then return "Nguoi choi" end
	if g.tool then return "Vat pham" end
	if nameMatch(g.name,treeKw) then return "Cay coi" end
	if g.hum>0 or g.anim>0 then
		if nameMatch(g.name,animalKw) then return "Dong vat" end
		return "NPC/Dong vat"
	end
	if nameMatch(g.name,itemKw) then return "Vat pham" end
	if g.fxCost>g.cost*0.5 then return "Hieu ung" end
	return "Vat the"
end

local function fixInstance(i)
	local cn=i.ClassName
	if destroyCls[cn] then
		i:Destroy()
	elseif isPart[cn] then
		if i.CastShadow then i.CastShadow=false end
		if i.Material~=Enum.Material.SmoothPlastic then i.Material=Enum.Material.SmoothPlastic end
		if i.Reflectance~=0 then i.Reflectance=0 end
		if isMesh[cn] then
			pcall(function() i.RenderFidelity=Enum.RenderFidelity.Performance end)
		end
	elseif cn=="Animator" or cn=="AnimationController" then
		stopTracks(i)
		i:Destroy()
	elseif cn=="Sound" then
		i.Volume=0
		i:Stop()
	elseif cn=="BillboardGui" or cn=="SurfaceGui" then
		i.Enabled=false
	elseif cn=="ViewportFrame" then
		i.Visible=false
	elseif cn=="Humanoid" then
		pcall(function() i.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end)
	end
end

local function hideInstance(i)
	local cn=i.ClassName
	if isPart[cn] then
		if i.Transparency<1 then i.Transparency=1 end
		if i.CastShadow then i.CastShadow=false end
		if not i.CanCollide then i.CanQuery=false end
	else
		fixInstance(i)
	end
end

local jobs={}

local function addJob(owners,fn)
	jobs[#jobs+1]={owners=owners,oi=1,list=nil,li=1,fn=fn}
end

table.insert(connections,RunService.Heartbeat:Connect(function()
	local job=jobs[1]
	if not job then return end
	local t0=os.clock()
	local n=0
	while true do
		if not job.list then
			local o=job.owners[job.oi]
			job.oi+=1
			if not o then
				table.remove(jobs,1)
				return
			end
			if o.Parent then
				pcall(job.fn,o)
				local ok,list=pcall(function() return o:GetDescendants() end)
				job.list=ok and list or {}
				job.li=1
			end
		else
			local i=job.list[job.li]
			job.li+=1
			if not i then
				job.list=nil
			elseif i.Parent then
				pcall(job.fn,i)
			end
		end
		n+=1
		if n%10==0 and os.clock()-t0>0.002 then return end
	end
end))

local function applyIds(ids,prefix)
	local saved={}
	for id,v in pairs(sel) do saved[id]=v end
	local savedCull=selCullIdx
	for _,f in ipairs(features) do
		if not f.special then sel[f.id]=false end
	end
	for _,id in ipairs(ids) do sel[id]=true end
	selCullIdx=curCullIdx
	applySelected(prefix)
	for id,v in pairs(saved) do sel[id]=v end
	selCullIdx=savedCull
	refresh()
end

local tabFeat=make("TextButton",{
	Size=UDim2.new(0,36,0,18),
	Position=UDim2.new(0,70,0,2),
	BackgroundColor3=colSel,
	BorderSizePixel=0,
	Text="Nut",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextSize=11,
},titleBar)

local tabRes=make("TextButton",{
	Size=UDim2.new(0,36,0,18),
	Position=UDim2.new(0,108,0,2),
	BackgroundColor3=colNormal,
	BorderSizePixel=0,
	Text="Quet",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextSize=11,
},titleBar)

local autoBtn=make("TextButton",{
	Size=UDim2.new(0.5,-9,0,22),
	Position=UDim2.new(0.5,3,0,214),
	BackgroundColor3=Color3.fromRGB(150,90,20),
	BorderSizePixel=0,
	Text="Tu toi uu",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.Code,
	TextSize=11,
},body)

local resScroll=make("ScrollingFrame",{
	Size=UDim2.new(1,-12,0,138),
	Position=UDim2.new(0,6,0,46),
	BackgroundColor3=Color3.fromRGB(18,18,18),
	BorderSizePixel=0,
	ScrollBarThickness=3,
	CanvasSize=UDim2.new(0,0,0,0),
	AutomaticCanvasSize=Enum.AutomaticSize.Y,
	Visible=false,
},body)

make("UIListLayout",{
	Padding=UDim.new(0,3),
	SortOrder=Enum.SortOrder.LayoutOrder,
},resScroll)

local detail=make("Frame",{
	Size=UDim2.new(1,-12,0,138),
	Position=UDim2.new(0,6,0,46),
	BackgroundColor3=Color3.fromRGB(18,18,18),
	BorderSizePixel=0,
	Visible=false,
},body)

local vp=make("ViewportFrame",{
	Size=UDim2.new(0,72,0,72),
	Position=UDim2.new(0,4,0,4),
	BackgroundColor3=Color3.fromRGB(10,10,10),
	BorderSizePixel=0,
	Ambient=Color3.fromRGB(200,200,200),
	LightColor=Color3.fromRGB(255,255,255),
},detail)

local vpNote=make("TextLabel",{
	Size=UDim2.new(1,0,1,0),
	BackgroundTransparency=1,
	Text="",
	TextColor3=Color3.fromRGB(150,150,150),
	Font=Enum.Font.Code,
	TextSize=10,
	TextWrapped=true,
},vp)

local dName=make("TextLabel",{
	Size=UDim2.new(0,94,0,38),
	Position=UDim2.new(0,80,0,4),
	BackgroundTransparency=1,
	Text="",
	TextColor3=Color3.new(1,1,1),
	TextXAlignment=Enum.TextXAlignment.Left,
	TextYAlignment=Enum.TextYAlignment.Top,
	TextWrapped=true,
	Font=Enum.Font.Code,
	TextSize=12,
},detail)

local dKind=make("TextLabel",{
	Size=UDim2.new(0,94,0,34),
	Position=UDim2.new(0,80,0,44),
	BackgroundTransparency=1,
	Text="",
	TextColor3=Color3.fromRGB(255,220,100),
	TextXAlignment=Enum.TextXAlignment.Left,
	TextYAlignment=Enum.TextYAlignment.Top,
	TextWrapped=true,
	Font=Enum.Font.Code,
	TextSize=10,
},detail)

local dInfo=make("TextLabel",{
	Size=UDim2.new(1,-8,0,34),
	Position=UDim2.new(0,4,0,78),
	BackgroundTransparency=1,
	Text="",
	TextColor3=Color3.fromRGB(190,190,190),
	TextXAlignment=Enum.TextXAlignment.Left,
	TextYAlignment=Enum.TextYAlignment.Top,
	TextWrapped=true,
	Font=Enum.Font.Code,
	TextSize=10,
},detail)

local function smallBtn(parent,text,x,y,w,color)
	return make("TextButton",{
		Size=UDim2.new(0,w,0,18),
		Position=UDim2.new(0,x,0,y),
		BackgroundColor3=color,
		BorderSizePixel=0,
		Text=text,
		TextColor3=Color3.new(1,1,1),
		Font=Enum.Font.Code,
		TextSize=11,
	},parent)
end

local dBack=smallBtn(detail,"Lai",3,116,42,Color3.fromRGB(80,80,80))
local dMark=smallBtn(detail,"Dau",47,116,42,Color3.fromRGB(110,90,30))
local dFix=smallBtn(detail,"Fix",91,116,42,Color3.fromRGB(40,110,40))
local dHide=smallBtn(detail,"An",135,116,40,Color3.fromRGB(150,40,40))

local groups={}
local curG=nil
local previewObj=nil
local marks={}
local markedGroup=nil

local function showView(v)
	scroll.Visible=(v=="feat")
	resScroll.Visible=(v=="res")
	detail.Visible=(v=="detail")
	tabFeat.BackgroundColor3=(v=="feat") and colSel or colNormal
	tabRes.BackgroundColor3=(v~="feat") and colSel or colNormal
end

local function clearPreview()
	if previewObj then
		pcall(function() previewObj:Destroy() end)
		previewObj=nil
	end
	for _,ch in ipairs(vp:GetChildren()) do
		if ch:IsA("Camera") then ch:Destroy() end
	end
end

local function clearMarks()
	for _,h in ipairs(marks) do
		pcall(function() h:Destroy() end)
	end
	marks={}
	markedGroup=nil
	dMark.Text="Dau"
end

local function buildPreview(o)
	clearPreview()
	vpNote.Text=""
	if not o or not o.Parent then
		vpNote.Text="Khong con"
		return
	end
	local ok=pcall(function()
		if not (o:IsA("Model") or o:IsA("BasePart") or o:IsA("Tool")) then error("cls") end
		if not o:IsA("BasePart") and #o:GetDescendants()>400 then error("big") end
		local c=o:Clone()
		if not c then error("clone") end
		for _,d in ipairs(c:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then d:Destroy() end
		end
		c.Parent=vp
		previewObj=c
		local cf,size
		if c:IsA("Model") then
			cf,size=c:GetBoundingBox()
		elseif c:IsA("BasePart") then
			cf,size=c.CFrame,c.Size
		else
			local h=c:FindFirstChildWhichIsA("BasePart",true)
			cf,size=h.CFrame,h.Size
		end
		local dist=math.max(size.X,size.Y,size.Z)*1.6+2
		local cam=Instance.new("Camera")
		cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(1,0.6,1).Unit*dist,cf.Position)
		cam.Parent=vp
		vp.CurrentCamera=cam
	end)
	if not ok then
		clearPreview()
		vpNote.Text="Khong xem truoc duoc"
	end
end

local function markGroup(g)
	if markedGroup==g then
		clearMarks()
		return
	end
	clearMarks()
	local cam=Workspace.CurrentCamera
	local camPos=cam and cam.CFrame.Position or Vector3.new()
	local arr={}
	for k=1,math.min(#g.owners,800) do
		local o=g.owners[k]
		if o and o.Parent and (o:IsA("Model") or o:IsA("BasePart")) then
			local ok,pos=pcall(function()
				if o:IsA("Model") then return o:GetPivot().Position end
				return o.Position
			end)
			if ok then arr[#arr+1]={o,(pos-camPos).Magnitude} end
		end
	end
	table.sort(arr,function(a,b) return a[2]<b[2] end)
	for k=1,math.min(#arr,20) do
		local h=Instance.new("Highlight")
		h.Adornee=arr[k][1]
		h.FillColor=Color3.fromRGB(255,40,40)
		h.FillTransparency=0.5
		h.OutlineColor=Color3.fromRGB(255,255,0)
		h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
		h.Parent=gui
		marks[#marks+1]=h
	end
	markedGroup=g
	dMark.Text="Bo dau"
end

local function updateRow(g)
	if g.statLabel then
		local tag=g.done=="hide" and "Da an | " or (g.done=="fix" and "Da fix | " or "")
		g.statLabel.Text=tag..g.baseText
		if g.done then g.statLabel.TextColor3=Color3.fromRGB(100,220,100) end
	end
end

local function runGroup(g,mode,silent)
	if g.done=="hide" or (g.done=="fix" and mode=="fix") then return end
	g.done=mode
	if g.special then
		if mode=="hide" and g.isTerrain then
			task.spawn(clearTerrain)
		else
			applyIds(g.special,"")
		end
	else
		addJob(g.owners,mode=="hide" and hideInstance or fixInstance)
	end
	updateRow(g)
	if not silent then
		local before=avgFps()
		local drop=math.min(g.pct*0.7,60)
		local gain=math.floor((1/(1-drop/100)-1)*100+0.5)
		statusLabel.Text=string.format("%s: du kien +%d%% fps",g.name,gain)
		task.delay(6,function()
			if alive then
				statusLabel.Text=string.format("%s: thuc te %d -> %d fps",g.name,math.floor(before+0.5),math.floor(avgFps()+0.5))
			end
		end)
	end
end

local function openDetail(g)
	curG=g
	dName.Text=g.name
	dKind.Text=string.format("%s\n%d part %d mesh %d fx %d den",g.kind,g.parts,g.meshes,g.fx,g.lights)
	local path=""
	if g.sample then
		local ok,p=pcall(function() return g.sample:GetFullName() end)
		if ok then path=p end
	end
	if #path>60 then path="..."..string.sub(path,-57) end
	dInfo.Text=g.baseText.."\n"..path
	if g.special or not g.sample then
		clearPreview()
		vpNote.Text="Khong co mo hinh"
	else
		buildPreview(g.sample)
	end
	dMark.Text=(markedGroup==g) and "Bo dau" or "Dau"
	showView("detail")
end

dBack.MouseButton1Click:Connect(function()
	clearPreview()
	showView("res")
end)
dMark.MouseButton1Click:Connect(function()
	if curG and not curG.special then markGroup(curG) end
end)
dFix.MouseButton1Click:Connect(function()
	if curG then runGroup(curG,"fix") end
end)
dHide.MouseButton1Click:Connect(function()
	if curG then runGroup(curG,"hide") end
end)
tabFeat.MouseButton1Click:Connect(function()
	clearPreview()
	showView("feat")
end)
tabRes.MouseButton1Click:Connect(function()
	clearPreview()
	showView("res")
end)

local function buildReport(list,total,message)
	for _,ch in ipairs(resScroll:GetChildren()) do
		if ch:IsA("GuiObject") then ch:Destroy() end
	end
	local shown={}
	for _,g in ipairs(list) do
		g.pct=total>0 and g.cost/total*100 or 0
		if g.pct>=0.5 and #shown<30 then shown[#shown+1]=g end
	end
	if #shown==0 then
		make("TextLabel",{
			Size=UDim2.new(1,-4,0,40),
			BackgroundTransparency=1,
			Text=message or "Khong thay gi gay lag dang ke",
			TextColor3=Color3.fromRGB(190,190,190),
			TextWrapped=true,
			Font=Enum.Font.Code,
			TextSize=11,
			LayoutOrder=0,
		},resScroll)
		return
	end
	local top=make("TextButton",{
		Size=UDim2.new(1,-4,0,22),
		BackgroundColor3=Color3.fromRGB(40,110,40),
		BorderSizePixel=0,
		Text="Fix top 5 gay lag nhat",
		TextColor3=Color3.new(1,1,1),
		Font=Enum.Font.Code,
		TextSize=11,
		LayoutOrder=0,
	},resScroll)
	top.MouseButton1Click:Connect(function()
		for k=1,math.min(5,#shown) do runGroup(shown[k],"fix",true) end
		statusLabel.Text="Dang fix top 5..."
		local before=avgFps()
		task.delay(6,function()
			if alive then
				statusLabel.Text=string.format("Top 5: thuc te %d -> %d fps",math.floor(before+0.5),math.floor(avgFps()+0.5))
			end
		end)
	end)
	for idx,g in ipairs(shown) do
		g.baseText=string.format("x%s | %s part | %d%% lag",fmt(g.count),fmt(g.parts),math.floor(g.pct+0.5))
		local row=make("Frame",{
			Size=UDim2.new(1,-4,0,50),
			BackgroundColor3=Color3.fromRGB(35,35,35),
			BorderSizePixel=0,
			LayoutOrder=idx,
		},resScroll)
		make("TextLabel",{
			Size=UDim2.new(1,-8,0,14),
			Position=UDim2.new(0,4,0,2),
			BackgroundTransparency=1,
			Text=idx..". "..g.name.." ["..g.kind.."]",
			TextColor3=Color3.new(1,1,1),
			TextXAlignment=Enum.TextXAlignment.Left,
			TextTruncate=Enum.TextTruncate.AtEnd,
			Font=Enum.Font.Code,
			TextSize=11,
		},row)
		local col=Color3.fromRGB(180,180,180)
		if g.pct>=15 then
			col=Color3.fromRGB(255,90,90)
		elseif g.pct>=5 then
			col=Color3.fromRGB(255,220,100)
		end
		g.statLabel=make("TextLabel",{
			Size=UDim2.new(1,-8,0,12),
			Position=UDim2.new(0,4,0,16),
			BackgroundTransparency=1,
			Text=g.baseText,
			TextColor3=col,
			TextXAlignment=Enum.TextXAlignment.Left,
			TextTruncate=Enum.TextTruncate.AtEnd,
			Font=Enum.Font.Code,
			TextSize=10,
		},row)
		local bView=smallBtn(row,"Xem",4,30,52,Color3.fromRGB(60,60,120))
		local bFix=smallBtn(row,"Fix",60,30,52,Color3.fromRGB(40,110,40))
		local bHide=smallBtn(row,"An",116,30,52,Color3.fromRGB(150,40,40))
		bView.MouseButton1Click:Connect(function() openDetail(g) end)
		bFix.MouseButton1Click:Connect(function() runGroup(g,"fix") end)
		bHide.MouseButton1Click:Connect(function() runGroup(g,"hide") end)
		updateRow(g)
	end
end

buildReport({},0,"Chua quet. Bam Quet va xem")

local scanning=false

local function scanMap(auto)
	if scanning then return end
	scanning=true
	clearMarks()
	clearPreview()
	statusLabel.Text="Dang quet map..."
	task.spawn(function()
		local counts={}
		local parts,nonCollide,natural,shadowParts=0,0,0,0
		local groupsByKey={}
		local groupList={}
		local ownerGroup=setmetatable({},{__mode="k"})
		local modelOwner=setmetatable({},{__mode="k"})
		local topCache=setmetatable({},{__mode="k"})
		local totalCost=0

		local function isContainer(p)
			return p:IsA("Model") or p:IsA("Tool") or p:IsA("Accoutrement")
		end

		local function climb(m)
			local o=m
			local par=o.Parent
			while par and par~=Workspace and isContainer(par) do
				o=par
				par=o.Parent
			end
			return o
		end

		local function ownerOfW(i)
			local p=i.Parent
			if not p or p==Workspace then return i end
			if isContainer(p) then
				local c=modelOwner[p]
				if not c then
					c=climb(p)
					modelOwner[p]=c
				end
				return c
			end
			if p:IsA("BasePart") or p:IsA("Attachment") then
				local part=p
				if p:IsA("Attachment") then part=p.Parent end
				if not part then return i end
				local pp=part.Parent
				if pp and pp~=Workspace and isContainer(pp) then
					local c=modelOwner[pp]
					if not c then
						c=climb(pp)
						modelOwner[pp]=c
					end
					return c
				end
				return part
			end
			return i
		end

		local function ownerOfTop(i,root)
			local p=i.Parent
			if p==root or not p then return i end
			local c=topCache[p]
			if not c then
				c=p
				while c.Parent and c.Parent~=root do c=c.Parent end
				topCache[p]=c
			end
			return c
		end

		local function newGroup(key)
			local g={name=key,count=0,parts=0,meshes=0,fx=0,lights=0,texs=0,sounds=0,gui=0,hum=0,anim=0,cost=0,fxCost=0,owners={},pct=0}
			groupsByKey[key]=g
			groupList[#groupList+1]=g
			return g
		end

		local function makeGroup(o,rk)
			local key
			local kindOv
			local special
			local isPlayer=false
			if rk=="w" then
				if o==ownChar or o:IsA("Terrain") then return false end
				if o:IsA("Model") and Players:GetPlayerFromCharacter(o) then
					key="Nguoi choi khac"
					isPlayer=true
					special={"anim","gear"}
				elseif o:IsA("Camera") then
					key="Camera"
				else
					key=normName(o.Name)
					if isPart[o.ClassName] then
						local p=o.Parent
						if p and p~=Workspace then key=key.." ["..normName(p.Name).."]" end
					end
				end
			elseif rk=="l" then
				key="Lighting: "..normName(o.Name)
				kindOv="Anh sang/Hieu ung"
				special={"effects","alleffects"}
			elseif rk=="s" then
				key="Am thanh: "..normName(o.Name)
				kindOv="Am thanh"
				special={"sound"}
			else
				if o==gui or o==coverGui then return false end
				key="GUI: "..normName(o.Name)
				kindOv="Giao dien"
				special={"guifx","imggui"}
			end
			local g=groupsByKey[key]
			if not g then
				g=newGroup(key)
				g.kindOv=kindOv
				g.player=isPlayer
				if special and (rk~="w") then g.special=special end
			end
			g.count+=1
			if #g.owners<3000 then g.owners[#g.owners+1]=o end
			if not g.sample then g.sample=o end
			if o.ClassName=="Tool" then g.tool=true end
			return g
		end

		local roots={{Workspace,"w"},{Lighting,"l"},{SoundService,"s"}}
		local pg=LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then roots[#roots+1]={pg,"g"} end

		local t0=os.clock()
		local lastUI=t0
		local n=0
		local total=0

		for _,entry in ipairs(roots) do
			local root,rk=entry[1],entry[2]
			local stack={root}
			local sp=1
			while sp>0 do
				if not alive then
					scanning=false
					return
				end
				local i=stack[sp]
				stack[sp]=nil
				sp-=1
				local skip=false
				if i~=root then
					local cn=i.ClassName
					counts[cn]=(counts[cn] or 0)+1
					total+=1
					if rk=="g" and (i==gui or i==coverGui) then skip=true end
					if not skip then
						local w=W[cn]
						if isPart[cn] then
							parts+=1
							if not i.CanCollide then nonCollide+=1 end
							if i.CastShadow then shadowParts+=1 end
							if naturalMats[i.Material] then natural+=1 end
						end
						if w then
							local owner
							if rk=="w" then
								owner=ownerOfW(i)
							else
								owner=ownerOfTop(i,root)
							end
							local g=ownerGroup[owner]
							if g==nil then
								g=makeGroup(owner,rk)
								ownerGroup[owner]=g
							end
							if g then
								local c=w
								if isPart[cn] and not i.Anchored then c+=2 end
								g.cost+=c
								totalCost+=c
								local cat=CAT[cn]
								if cat==nil then
									g.parts+=1
								elseif cat=="mesh" then
									g.parts+=1
									g.meshes+=1
								elseif cat=="fx" then
									g.fx+=1
									g.fxCost+=c
								elseif cat=="light" then
									g.lights+=1
								elseif cat=="tex" then
									g.texs+=1
								elseif cat=="sound" then
									g.sounds+=1
								elseif cat=="gui" then
									g.gui+=1
								elseif cat=="hum" then
									g.hum+=1
								elseif cat=="anim" then
									g.anim+=1
								end
							end
						end
					end
				end
				if not skip then
					local ch=i:GetChildren()
					for k=1,#ch do
						sp+=1
						stack[sp]=ch[k]
					end
				end
				n+=1
				if n%25==0 then
					local now=os.clock()
					if now-t0>0.003 then
						if now-lastUI>0.3 then
							statusLabel.Text="Dang quet: "..fmt(total).." muc"
							lastUI=now
						end
						RunService.Heartbeat:Wait()
						t0=os.clock()
					end
				end
			end
		end

		local function c(...)
			local s=0
			for _,k in ipairs({...}) do s+=counts[k] or 0 end
			return s
		end

		local hasTerrain=true
		local terrainCost=150
		pcall(function()
			local t=getTerrain()
			local e=t.MaxExtents
			local dx=e.Max.X-e.Min.X
			local dz=e.Max.Z-e.Min.Z
			hasTerrain=dx>0 or dz>0
			terrainCost=math.min(400,100+(dx*dz)/400)
		end)

		if hasTerrain then
			local tg=newGroup("Dia hinh (Terrain)")
			tg.count=1
			tg.cost=terrainCost
			tg.kindOv="Dia hinh"
			tg.special={"water","grass","color"}
			tg.isTerrain=true
			totalCost+=terrainCost
		end

		for _,g in ipairs(groupList) do
			if g.player then g.special=g.special or {"anim","gear"} end
			g.kind=kindOf(g)
		end
		table.sort(groupList,function(a,b) return a.cost>b.cost end)
		groups=groupList

		buildReport(groupList,totalCost)
		showView("res")

		local particles=c("ParticleEmitter","Trail","Beam","Fire","Smoke","Sparkles","Explosion")
		local lights=c("PointLight","SpotLight","SurfaceLight")
		local post=c("BlurEffect","BloomEffect","SunRaysEffect","ColorCorrectionEffect","DepthOfFieldEffect","Atmosphere")
		local texs=c("Decal","Texture","SurfaceAppearance")
		local meshes=c("MeshPart","UnionOperation","NegateOperation","IntersectOperation")
		local specials=c("SpecialMesh","BlockMesh","CylinderMesh","FileMesh")
		local sounds=c("Sound")
		local sky=c("Sky","Clouds")
		local humanoids=math.max((counts.Humanoid or 0)-1,0)
		local guifx=c("UIStroke","UIGradient","ViewportFrame","BillboardGui","SurfaceGui")
		local guiimg=c("ImageLabel","ImageButton")

		scanning=false

		if not auto then
			statusLabel.Text=string.format("Quet xong: %s vat the, %d nhom. Xem tab Quet",fmt(parts),#groupList)
			return
		end

		local fps=avgFps()
		if fps<=0 then fps=40 end
		local sev=1
		if fps<25 then
			sev=3
		elseif fps<45 then
			sev=2
		end

		for _,f in ipairs(features) do
			if not f.special and not applied[f.id] then sel[f.id]=false end
		end

		local function pick(id,cond)
			if cond then sel[id]=true end
		end

		pick("quality",true)
		pick("fpscap",true)
		pick("preload",true)
		pick("shadow",Lighting.GlobalShadows or shadowParts>300)
		pick("effects",post>0)
		pick("particles",particles>0)
		pick("lights",lights>=5 or (lights>0 and sev>=2))
		pick("material",parts>1500 or sev>=3)
		pick("mesh",meshes>100)
		pick("texture",texs>50 or sev>=3)
		pick("grass",hasTerrain)
		pick("water",hasTerrain)
		pick("color",sev>=3 and parts>8000)
		pick("sky",sky>0 and sev>=2)
		pick("sound",sounds>=15 or sev>=3)
		pick("anim",humanoids>=4 or (sev>=3 and humanoids>=1))
		pick("gear",humanoids>=6)
		pick("outfit",humanoids>=15 or (sev>=3 and humanoids>=5))
		pick("guifx",guifx>=30 or (sev>=3 and guifx>0))
		pick("alleffects",sev>=3 or particles+lights+post>150)
		pick("imggui",sev>=3 and guiimg>200)
		pick("coregui",sev>=3)
		pick("hide",nonCollide>3000 and sev>=2)
		pick("meshspecial",sev>=3 and specials>300)
		pick("natural",sev>=3 and natural>2000)
		pick("tech",sev>=3)

		local idx=1
		if parts>=40000 then
			idx=4
		elseif parts>=15000 then
			idx=3
		elseif parts>=5000 then
			idx=2
		end
		if sev>=3 and idx<4 then
			idx+=1
		elseif sev==1 and idx>1 then
			idx-=1
		end
		selCullIdx=idx

		local count=0
		for _,f in ipairs(features) do
			if not f.special and sel[f.id] and not applied[f.id] then count+=1 end
		end

		refresh()
		local prefix=string.format("Quet: %s vat the, %d hieu ung, %d nguoi. Chon %d nut. ",fmt(parts),particles+lights+post,humanoids,count)
		applySelected(prefix)
	end)
end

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
	card.Visible=not minimized
	tabFeat.Visible=not minimized
	tabRes.Visible=not minimized
	main.Size=minimized and UDim2.new(0,100,0,22) or UDim2.new(0,190,0,308)
	minBtn.Text=minimized and "+" or "-"
end)

local function set3D(on)
	if busy3d then return end
	busy3d=true
	if not on then
		coverGui.Enabled=true
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()
		pcall(function() RunService:Set3dRenderingEnabled(false) end)
	else
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
		for _=1,8 do RunService.Heartbeat:Wait() end
		coverGui.Enabled=false
	end
	render3d=on
	render3dBtn.Text=on and "Tat 3D" or "Bat 3D"
	statusLabel.Text=on and "3D dang bat" or "3D da tat, man hinh den"
	busy3d=false
end

closeBtn.MouseButton1Click:Connect(function()
	alive=false
	resetCull()
	cullRadius=0
	if not render3d then
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
	end
	for _,c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	coverGui:Destroy()
	gui:Destroy()
end)

applyBtn.MouseButton1Click:Connect(function() applySelected() end)

scanBtn.MouseButton1Click:Connect(function() scanMap(false) end)
autoBtn.MouseButton1Click:Connect(function() scanMap(true) end)

render3dBtn.MouseButton1Click:Connect(function()
	task.spawn(set3D,not render3d)
end)

allBtn.MouseButton1Click:Connect(function()
	value=0
	setValue(100)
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
		samples[#samples+1]=fps
		if #samples>10 then table.remove(samples,1) end
		frames=0
		last=now
		updateInfo()
	end
end))
