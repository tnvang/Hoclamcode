local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Lighting=game:GetService("Lighting")
local StarterGui=game:GetService("StarterGui")
local CoreGui=game:GetService("CoreGui")
local Workspace=game:GetService("Workspace")
local SoundService=game:GetService("SoundService")
local TweenService=game:GetService("TweenService")

local LocalPlayer=Players.LocalPlayer
while not LocalPlayer do
	task.wait()
	LocalPlayer=Players.LocalPlayer
end

local env=(getgenv and getgenv()) or _G
if env.ShinRobloxFPSClose then pcall(env.ShinRobloxFPSClose) end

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
gui.Name="ShinRobloxFPS"
gui.ResetOnSpawn=false
gui.IgnoreGuiInset=true
gui.DisplayOrder=999999
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
parentGui(gui)

local coverGui=Instance.new("ScreenGui")
coverGui.Name="ShinRobloxCover"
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

add{id="quality",label="Chất lượng thấp nhất",note="Đưa đồ họa về mức 1. Tăng FPS rõ nhất, hình hơi mờ.",r=0.08,min=1,keep=true,once=function()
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
	add{id="fpscap",label="Mở khóa FPS",note="Gỡ giới hạn FPS (tối đa 999) để máy chạy hết tốc độ.",r=0,min=1,once=function()
		setfpscap(999)
	end}
end

add{id="shadow",label="Tắt bóng đổ",note="Bỏ bóng của vật thể và ánh sáng. Giảm tải GPU nhiều.",r=0.10,min=5,keep=true,
	once=function()
		if Lighting.GlobalShadows then Lighting.GlobalShadows=false end
		pcall(function()
			if Lighting.ShadowSoftness~=0 then Lighting.ShadowSoftness=0 end
		end)
	end,
	part=function(i)
		if i.CastShadow then i.CastShadow=false end
	end}

add{id="effects",label="Tắt hiệu ứng ánh sáng",note="Xóa làm mờ, bloom, tia nắng, chỉnh màu, khí quyển.",r=0.07,min=5,
	classes={"BlurEffect","BloomEffect","SunRaysEffect","ColorCorrectionEffect","DepthOfFieldEffect","Atmosphere"},
	cls=function(i) i:Destroy() end}

add{id="particles",label="Tắt hạt, khói, lửa",note="Xóa hạt, vệt sáng, tia, lửa, khói, vụ nổ trong map.",r=0.08,min=10,
	classes={"ParticleEmitter","Trail","Beam","Fire","Smoke","Sparkles","Explosion"},
	cls=function(i) i:Destroy() end}

add{id="fog",label="Bỏ sương mù",note="Tắt sương mù, nhìn xa rõ hơn và đỡ tính toán.",r=0.01,min=10,keep=true,once=function()
	if Lighting.FogEnd<9e8 then Lighting.FogEnd=9e9 end
	if Lighting.FogStart~=0 then Lighting.FogStart=0 end
end}

if hookfunction then
	add{id="preload",label="Chặn tải trước",note="Chặn game tải ngầm tài nguyên, giảm giật khi chơi.",r=0.01,min=10,once=function()
		if preloadBlocked then return end
		preloadBlocked=true
		local cp=game:GetService("ContentProvider")
		local repl=function() return end
		if newcclosure then repl=newcclosure(repl) end
		hookfunction(cp.PreloadAsync,repl)
	end}
end

add{id="lights",label="Tắt đèn",note="Xóa đèn điểm, đèn chiếu trong map. Map sẽ tối hơn.",r=0.05,min=15,
	classes={"PointLight","SpotLight","SurfaceLight"},
	cls=function(i) i:Destroy() end}

add{id="material",label="Vật liệu trơn",note="Đổi vật thể thành nhựa trơn, bỏ phản chiếu. Nhẹ hơn nhiều.",r=0.04,min=15,
	part=function(i)
		if origMat[i]==nil then origMat[i]=i.Material end
		if i.Material~=Enum.Material.SmoothPlastic then i.Material=Enum.Material.SmoothPlastic end
		if i.Reflectance~=0 then i.Reflectance=0 end
	end}

add{id="mesh",label="Giảm chi tiết mô hình",note="Hạ độ chi tiết mô hình 3D, hình hơi thô nhưng nhẹ.",r=0.05,min=20,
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

add{id="texture",label="Xóa họa tiết",note="Xóa hình dán, họa tiết, bề mặt của vật thể (trừ nhân vật bạn).",r=0.06,min=20,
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

add{id="grass",label="Tắt cỏ",note="Tắt cỏ trang trí trên địa hình, đỡ lag ở bãi cỏ.",r=0.05,min=25,once=function()
	local t=getTerrain()
	if not t then return end
	local ok=pcall(function() t.Decoration=false end)
	if not ok and sethiddenproperty then
		pcall(sethiddenproperty,t,"Decoration",false)
	end
end}

add{id="color",label="Xóa màu sắc",note="Đổi màu vật thể thành xám, game gần như hết màu.",r=0.01,min=30,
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

add{id="sky",label="Xóa bầu trời, mây",note="Bỏ ảnh bầu trời và mây, trời sẽ trống.",r=0.01,min=30,
	classes={"Sky","Clouds"},
	cls=function(i) i:Destroy() end}

add{id="sound",label="Tắt âm thanh",note="Tắt hết tiếng nhạc và âm thanh trong game.",r=0.03,min=30,
	once=function()
		pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume=0 end)
		pcall(function() SoundService.AmbientReverb=Enum.ReverbType.NoReverb end)
	end,
	classes={"Sound"},
	cls=function(i)
		i.Volume=0
		i:Stop()
	end}

add{id="water",label="Nước đơn giản",note="Bỏ sóng và phản chiếu, nước trong suốt.",r=0.03,min=35,keep=true,once=function()
	local t=getTerrain()
	if not t then return end
	pcall(function() if t.WaterWaveSize~=0 then t.WaterWaveSize=0 end end)
	pcall(function() if t.WaterWaveSpeed~=0 then t.WaterWaveSpeed=0 end end)
	pcall(function() if t.WaterReflectance~=0 then t.WaterReflectance=0 end end)
	pcall(function() if t.WaterTransparency~=1 then t.WaterTransparency=1 end end)
end}

add{id="cull",label="Tầm nhìn xa",note="Ẩn vật ở xa. Bấm để đổi: Tắt, 300, 150, 80 (studs).",r=0,min=40,special=true}

add{id="anim",label="Tắt hoạt ảnh người khác",note="Người chơi và NPC khác đứng yên, đỡ tốn CPU.",r=0.07,min=40,
	classes={"Animator","AnimationController"},
	cls=function(i)
		if notOwn(i) then
			stopTracks(i)
			i:Destroy()
		end
	end}

add{id="gear",label="Bỏ đồ người khác",note="Xóa phụ kiện, quần áo và ẩn tên của người khác.",r=0.06,min=45,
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

add{id="guifx",label="Giảm hiệu ứng giao diện",note="Tắt viền, đổ màu, khung 3D và bảng tên trong game.",r=0.04,min=50,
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

add{id="outfit",label="Xóa trang phục",note="Xóa quần áo, phụ kiện, màu da của mọi nhân vật.",r=0.04,min=50,
	classes={"Shirt","Pants","ShirtGraphic","Accessory","Hat","CharacterMesh","BodyColors"},
	cls=function(i) i:Destroy() end}

add{id="alleffects",label="Xóa mọi hiệu ứng",note="Xóa tất cả hiệu ứng, đèn, viền chọn, khiên bảo vệ.",r=0.05,min=55,
	classes={"BlurEffect","BloomEffect","SunRaysEffect","ColorCorrectionEffect","DepthOfFieldEffect","Atmosphere","ParticleEmitter","Trail","Beam","Fire","Smoke","Sparkles","Explosion","Highlight","SelectionBox","SelectionSphere","SurfaceSelection","ForceField","PointLight","SpotLight","SurfaceLight","Sky","Clouds"},
	cls=function(i)
		if i:IsDescendantOf(gui) then return end
		i:Destroy()
	end}

add{id="coregui",label="Tắt Chat và danh sách",note="Ẩn khung chat, danh sách người chơi, emote, thanh máu.",r=0.02,min=70,once=function()
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu,false) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false) end)
end}

add{id="meshspecial",label="Bỏ mô hình đặc biệt",note="Xóa mô hình phụ của vật thể, không đụng nhân vật bạn.",r=0.04,min=75,
	classes={"SpecialMesh","BlockMesh","CylinderMesh","FileMesh"},
	cls=function(i)
		if notOwn(i) then i:Destroy() end
	end}

add{id="natural",label="Ẩn đất, đá, cây",note="Làm tàng hình đất, đá, cây cối. Bạn vẫn đứng được.",r=0.08,min=80,
	part=function(i,own)
		if own then return end
		if i.Transparency<1 and isNatural(i) then
			i.Transparency=1
			if i.CastShadow then i.CastShadow=false end
		end
	end}

if sethiddenproperty then
	add{id="tech",label="Đồ họa nhẹ nhất",note="Chuyển sang chế độ Compatibility, nhẹ nhất nhưng xấu.",r=0.10,min=80,once=function()
		sethiddenproperty(Lighting,"Technology",Enum.Technology.Compatibility)
	end}
end

add{id="hide",label="Ẩn vật thể ảo",note="Làm tàng hình các vật thể không va chạm (bạn đi xuyên qua).",r=0.08,min=85,
	part=function(i,own)
		if not own and not i.CanCollide and i.Transparency<1 then
			i.Transparency=1
			i.CanQuery=false
		end
	end}

add{id="imggui",label="Xóa ảnh giao diện",note="Xóa hình ảnh trong giao diện game (không đụng bảng này).",r=0.02,min=90,
	classes={"ImageLabel","ImageButton"},
	cls=function(i)
		if i:IsDescendantOf(gui) then return end
		if i.Image~="" then i.Image="" end
	end}

add{id="touch",label="Tắt va chạm chạm",note="Tắt sự kiện chạm của vật thể, bớt tính toán.",r=0.03,min=95,
	part=function(i,own)
		if not own and i.CanTouch then i.CanTouch=false end
	end}

add{id="terrain",label="Xóa địa hình",note="Xóa toàn bộ địa hình, tạo sàn vô hình dưới chân bạn.",r=0.15,min=100,once=clearTerrain}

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

local function corner(o,r)
	make("UICorner",{CornerRadius=UDim.new(0,r or 6)},o)
	return o
end

local C={
	bg=Color3.fromRGB(14,16,26),
	bar=Color3.fromRGB(28,32,50),
	panel=Color3.fromRGB(20,23,36),
	row=Color3.fromRGB(34,38,58),
	rowSel=Color3.fromRGB(26,96,66),
	rowDone=Color3.fromRGB(30,62,124),
	accent=Color3.fromRGB(88,140,255),
	text=Color3.fromRGB(240,242,250),
	sub=Color3.fromRGB(158,165,188),
	gold=Color3.fromRGB(255,214,102),
	green=Color3.fromRGB(90,220,140),
	red=Color3.fromRGB(215,66,66),
	blue=Color3.fromRGB(130,170,255),
	track=Color3.fromRGB(52,58,84),
}
local FONT=Enum.Font.SourceSans
local FONTB=Enum.Font.SourceSansBold
local colNormal=C.row
local colSel=C.rowSel
local colDone=C.rowDone

local function button(parent,text,pos,size,color,ts)
	local b=make("TextButton",{
		Size=size,
		Position=pos,
		BackgroundColor3=color,
		BorderSizePixel=0,
		Text=text,
		TextColor3=C.text,
		Font=FONTB,
		TextSize=ts or 14,
	},parent)
	corner(b,6)
	return b
end

local function label(parent,props)
	local base={
		BackgroundTransparency=1,
		TextColor3=C.text,
		Font=FONT,
		TextSize=13,
		TextXAlignment=Enum.TextXAlignment.Left,
	}
	for k,v in pairs(props) do base[k]=v end
	return make("TextLabel",base,parent)
end

local MAIN_W=330
local MAIN_H=322

local main=make("Frame",{
	Size=UDim2.new(0,MAIN_W,0,MAIN_H),
	Position=UDim2.new(0,8,0,46),
	BackgroundColor3=C.bg,
	BackgroundTransparency=0.04,
	BorderSizePixel=0,
	Visible=false,
},gui)
corner(main,10)
make("UIStroke",{Color=C.accent,Thickness=1.2,Transparency=0.4},main)

local titleBar=make("Frame",{
	Size=UDim2.new(1,0,0,30),
	BackgroundColor3=C.bar,
	BorderSizePixel=0,
},main)
corner(titleBar,10)

local titleLabel=label(titleBar,{
	Size=UDim2.new(0,64,1,0),
	Position=UDim2.new(0,10,0,0),
	Text="FPS 0",
	TextColor3=C.green,
	Font=FONTB,
	TextSize=17,
})

local brand=label(titleBar,{
	Size=UDim2.new(1,-150,1,0),
	Position=UDim2.new(0,78,0,0),
	Text="SHIN ROBLOX",
	Font=FONTB,
	TextSize=15,
})

local minBtn=button(titleBar,"-",UDim2.new(1,-62,0,4),UDim2.new(0,26,0,22),Color3.fromRGB(70,76,104),16)
local closeBtn=button(titleBar,"X",UDim2.new(1,-32,0,4),UDim2.new(0,26,0,22),C.red,14)

local tabRow=make("Frame",{
	Size=UDim2.new(1,-12,0,26),
	Position=UDim2.new(0,6,0,34),
	BackgroundTransparency=1,
},main)
make("UIListLayout",{
	FillDirection=Enum.FillDirection.Horizontal,
	Padding=UDim.new(0,4),
	SortOrder=Enum.SortOrder.LayoutOrder,
},tabRow)

local function tabButton(text,order)
	local b=button(tabRow,text,UDim2.new(),UDim2.new(0,103,1,0),C.bar,14)
	b.LayoutOrder=order
	return b
end

local tabFeat=tabButton("Tối ưu",1)
local tabRes=tabButton("Quét map",2)
local tabAbout=tabButton("Thông tin",3)

local body=make("Frame",{
	Size=UDim2.new(1,0,1,-64),
	Position=UDim2.new(0,0,0,64),
	BackgroundTransparency=1,
},main)

local featView=make("Frame",{
	Size=UDim2.new(1,0,0,224),
	BackgroundTransparency=1,
},body)

local scanView=make("Frame",{
	Size=UDim2.new(1,0,0,224),
	BackgroundTransparency=1,
	Visible=false,
},body)

local aboutView=make("Frame",{
	Size=UDim2.new(1,0,0,224),
	BackgroundTransparency=1,
	Visible=false,
},body)

local statusLabel=label(body,{
	Size=UDim2.new(1,-12,0,30),
	Position=UDim2.new(0,6,0,228),
	Text="Kéo thanh hoặc bấm từng dòng, rồi bấm Áp dụng.",
	TextColor3=C.sub,
	TextYAlignment=Enum.TextYAlignment.Top,
	TextWrapped=true,
})

label(featView,{
	Size=UDim2.new(0,92,0,18),
	Position=UDim2.new(0,6,0,0),
	Text="Mức tối ưu:",
	Font=FONTB,
	TextSize=14,
})

local infoLabel=label(featView,{
	Size=UDim2.new(1,-104,0,18),
	Position=UDim2.new(0,98,0,0),
	Text="FPS trung bình: 0",
	TextColor3=C.gold,
	TextXAlignment=Enum.TextXAlignment.Right,
})

local hit=make("Frame",{
	Size=UDim2.new(1,-62,0,22),
	Position=UDim2.new(0,6,0,22),
	BackgroundTransparency=1,
},featView)

local track=make("Frame",{
	Size=UDim2.new(1,0,0,6),
	Position=UDim2.new(0,0,0.5,-3),
	BackgroundColor3=C.track,
	BorderSizePixel=0,
},hit)
corner(track,3)

local fill=make("Frame",{
	Size=UDim2.new(0.5,0,1,0),
	BackgroundColor3=C.accent,
	BorderSizePixel=0,
},track)
corner(fill,3)

local knob=make("Frame",{
	Size=UDim2.new(0,16,0,22),
	Position=UDim2.new(0.5,-8,0.5,-11),
	BackgroundColor3=Color3.new(1,1,1),
	BorderSizePixel=0,
	ZIndex=2,
},hit)
corner(knob,8)

local pctLabel=label(featView,{
	Size=UDim2.new(0,46,0,22),
	Position=UDim2.new(1,-52,0,22),
	Text="60%",
	Font=FONTB,
	TextSize=17,
	TextXAlignment=Enum.TextXAlignment.Center,
})

local descLabel=label(featView,{
	Size=UDim2.new(1,-12,0,16),
	Position=UDim2.new(0,6,0,44),
	Text="",
	Font=FONTB,
	TextSize=13,
})

local scroll=make("ScrollingFrame",{
	Size=UDim2.new(1,-12,0,104),
	Position=UDim2.new(0,6,0,90),
	BackgroundColor3=C.panel,
	BorderSizePixel=0,
	ScrollBarThickness=4,
	ScrollBarImageColor3=C.accent,
	CanvasSize=UDim2.new(0,0,0,0),
	AutomaticCanvasSize=Enum.AutomaticSize.Y,
},featView)
corner(scroll,6)
make("UIListLayout",{
	Padding=UDim.new(0,4),
	SortOrder=Enum.SortOrder.LayoutOrder,
},scroll)
make("UIPadding",{
	PaddingTop=UDim.new(0,4),
	PaddingBottom=UDim.new(0,4),
	PaddingLeft=UDim.new(0,4),
	PaddingRight=UDim.new(0,4),
},scroll)

local applyBtn=button(featView,"Áp dụng",UDim2.new(0,6,0,198),UDim2.new(0,102,0,26),Color3.fromRGB(38,140,86),15)
local render3dBtn=button(featView,"Tắt hình 3D",UDim2.new(0,114,0,198),UDim2.new(0,102,0,26),Color3.fromRGB(70,80,170),14)
local allBtn=button(featView,"Chọn hết",UDim2.new(0,222,0,198),UDim2.new(0,102,0,26),Color3.fromRGB(170,56,56),15)

local scanBtn=button(scanView,"Quét map",UDim2.new(0,6,0,0),UDim2.new(0,156,0,26),Color3.fromRGB(196,112,26),15)
local autoBtn=button(scanView,"Tự động tối ưu",UDim2.new(0,168,0,0),UDim2.new(0,156,0,26),Color3.fromRGB(38,140,86),15)

local scanHint=label(scanView,{
	Size=UDim2.new(1,-12,0,26),
	Position=UDim2.new(0,6,0,30),
	Text="Fix lag: giảm đồ họa vật thể cho nhẹ máy. Ẩn: làm vật thể tàng hình. Xem: xem trước và đánh dấu đỏ trong map.",
	TextColor3=C.sub,
	TextSize=12,
	TextWrapped=true,
	TextYAlignment=Enum.TextYAlignment.Top,
})

local resScroll=make("ScrollingFrame",{
	Size=UDim2.new(1,-12,0,166),
	Position=UDim2.new(0,6,0,58),
	BackgroundColor3=C.panel,
	BorderSizePixel=0,
	ScrollBarThickness=4,
	ScrollBarImageColor3=C.accent,
	CanvasSize=UDim2.new(0,0,0,0),
	AutomaticCanvasSize=Enum.AutomaticSize.Y,
},scanView)
corner(resScroll,6)
make("UIListLayout",{
	Padding=UDim.new(0,4),
	SortOrder=Enum.SortOrder.LayoutOrder,
},resScroll)
make("UIPadding",{
	PaddingTop=UDim.new(0,4),
	PaddingBottom=UDim.new(0,4),
	PaddingLeft=UDim.new(0,4),
	PaddingRight=UDim.new(0,4),
},resScroll)

local detail=make("Frame",{
	Size=UDim2.new(1,-12,0,166),
	Position=UDim2.new(0,6,0,58),
	BackgroundColor3=C.panel,
	BorderSizePixel=0,
	Visible=false,
},scanView)
corner(detail,6)

local vp=make("ViewportFrame",{
	Size=UDim2.new(0,84,0,84),
	Position=UDim2.new(0,4,0,4),
	BackgroundColor3=Color3.fromRGB(10,12,20),
	BorderSizePixel=0,
	Ambient=Color3.fromRGB(200,200,200),
	LightColor=Color3.fromRGB(255,255,255),
},detail)
corner(vp,6)

local vpNote=label(vp,{
	Size=UDim2.new(1,0,1,0),
	Text="",
	TextColor3=C.sub,
	TextSize=11,
	TextWrapped=true,
	TextXAlignment=Enum.TextXAlignment.Center,
})

local dName=label(detail,{
	Size=UDim2.new(1,-98,0,34),
	Position=UDim2.new(0,94,0,4),
	Text="",
	Font=FONTB,
	TextSize=15,
	TextWrapped=true,
	TextYAlignment=Enum.TextYAlignment.Top,
})

local dKind=label(detail,{
	Size=UDim2.new(1,-98,0,48),
	Position=UDim2.new(0,94,0,40),
	Text="",
	TextColor3=C.gold,
	TextSize=12,
	TextWrapped=true,
	TextYAlignment=Enum.TextYAlignment.Top,
})

local dInfo=label(detail,{
	Size=UDim2.new(1,-8,0,48),
	Position=UDim2.new(0,4,0,92),
	Text="",
	TextColor3=C.sub,
	TextSize=11,
	TextWrapped=true,
	TextYAlignment=Enum.TextYAlignment.Top,
})

local dBack=button(detail,"Quay lại",UDim2.new(0,4,0,142),UDim2.new(0,72,0,22),Color3.fromRGB(70,76,104),13)
local dMark=button(detail,"Đánh dấu",UDim2.new(0,80,0,142),UDim2.new(0,72,0,22),Color3.fromRGB(130,104,30),13)
local dFix=button(detail,"Fix lag",UDim2.new(0,156,0,142),UDim2.new(0,72,0,22),Color3.fromRGB(38,140,86),14)
local dHide=button(detail,"Ẩn",UDim2.new(0,232,0,142),UDim2.new(0,72,0,22),Color3.fromRGB(170,56,56),14)

local avatar=make("ImageLabel",{
	Size=UDim2.new(0,66,0,66),
	Position=UDim2.new(0,8,0,4),
	BackgroundColor3=C.row,
	BorderSizePixel=0,
	Image="",
},aboutView)
corner(avatar,33)

label(aboutView,{
	Size=UDim2.new(1,-92,0,24),
	Position=UDim2.new(0,84,0,4),
	Text=LocalPlayer.DisplayName,
	Font=FONTB,
	TextSize=18,
	TextTruncate=Enum.TextTruncate.AtEnd,
})

label(aboutView,{
	Size=UDim2.new(1,-92,0,16),
	Position=UDim2.new(0,84,0,28),
	Text="@"..LocalPlayer.Name,
	TextColor3=C.sub,
	TextSize=13,
	TextTruncate=Enum.TextTruncate.AtEnd,
})

local createdText="Không rõ"
pcall(function()
	local ts=os.time()-LocalPlayer.AccountAge*86400
	createdText=os.date("!%d/%m/%Y",ts).." ("..LocalPlayer.AccountAge.." ngày)"
end)

label(aboutView,{
	Size=UDim2.new(1,-92,0,30),
	Position=UDim2.new(0,84,0,46),
	Text="Ngày tạo tài khoản:\n"..createdText,
	TextColor3=C.gold,
	TextSize=13,
	TextWrapped=true,
	TextYAlignment=Enum.TextYAlignment.Top,
})

task.spawn(function()
	local ok,img=pcall(function()
		return Players:GetUserThumbnailAsync(LocalPlayer.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150)
	end)
	if ok and img and alive then avatar.Image=img end
end)

local guideScroll=make("ScrollingFrame",{
	Size=UDim2.new(1,-12,0,144),
	Position=UDim2.new(0,6,0,78),
	BackgroundColor3=C.panel,
	BorderSizePixel=0,
	ScrollBarThickness=4,
	ScrollBarImageColor3=C.accent,
	CanvasSize=UDim2.new(0,0,0,0),
	AutomaticCanvasSize=Enum.AutomaticSize.Y,
},aboutView)
corner(guideScroll,6)

label(guideScroll,{
	Size=UDim2.new(1,-14,0,0),
	Position=UDim2.new(0,6,0,4),
	AutomaticSize=Enum.AutomaticSize.Y,
	TextSize=13,
	TextWrapped=true,
	TextYAlignment=Enum.TextYAlignment.Top,
	TextColor3=C.text,
	Text="SHIN ROBLOX là công cụ giảm lag, tăng FPS cho Roblox bằng cách tắt bớt đồ họa không cần thiết.\n\nCÁCH DÙNG\n1. Ở tab Tối ưu, kéo thanh Mức tối ưu. Càng cao thì càng mượt nhưng hình càng xấu.\n2. Chọn nhóm cần xem: Đồ họa, Màu sắc, Cây cối & map, Hiệu ứng, Người chơi, Khác.\n3. Bấm vào từng dòng để chọn hoặc bỏ chọn.\n4. Bấm Áp dụng để bật các mục đã chọn.\n\nÝ NGHĨA MÀU VÀ NHÃN\nXanh lá: sẽ áp dụng. Xanh dương: đã áp dụng.\nNhẹ, Vừa, Mạnh: mức làm xấu hình ảnh của mục đó.\n\nCÁC NÚT KHÁC\nChọn hết: chọn tất cả mục.\nTắt hình 3D: tắt hẳn hình 3D, màn hình đen, FPS rất cao, hợp để treo máy.\nQuét map: tìm nhóm vật thể gây lag nhất. Fix lag là giảm đồ họa của vật thể đó cho nhẹ máy, Ẩn là làm nó tàng hình, Xem là xem trước và đánh dấu đỏ trong map.\nTự động tối ưu: tự quét map, tự chọn các mục phù hợp rồi áp dụng.",
})

local function levelOf(m)
	if m<=20 then return "Nhẹ",C.green end
	if m<=55 then return "Vừa",C.gold end
	return "Mạnh",Color3.fromRGB(255,110,110)
end

local refresh

for idx,f in ipairs(features) do
	local row=make("TextButton",{
		Size=UDim2.new(1,-8,0,46),
		BackgroundColor3=colNormal,
		BorderSizePixel=0,
		Text="",
		AutoButtonColor=false,
		LayoutOrder=idx,
	},scroll)
	corner(row,6)
	local nameL=label(row,{
		Size=UDim2.new(1,-84,0,18),
		Position=UDim2.new(0,8,0,3),
		Text=f.label,
		Font=FONTB,
		TextSize=15,
		TextTruncate=Enum.TextTruncate.AtEnd,
	})
	label(row,{
		Size=UDim2.new(1,-84,0,24),
		Position=UDim2.new(0,8,0,21),
		Text=f.note,
		TextColor3=C.sub,
		TextSize=12,
		TextWrapped=true,
		TextYAlignment=Enum.TextYAlignment.Top,
	})
	local lv,lc=levelOf(f.min)
	label(row,{
		Size=UDim2.new(0,66,0,18),
		Position=UDim2.new(1,-72,0,4),
		Text=lv,
		TextColor3=lc,
		Font=FONTB,
		TextSize=13,
		TextXAlignment=Enum.TextXAlignment.Right,
	})
	local stateL=label(row,{
		Size=UDim2.new(0,66,0,18),
		Position=UDim2.new(1,-72,0,24),
		Text="Chưa chọn",
		TextColor3=C.sub,
		Font=FONTB,
		TextSize=12,
		TextXAlignment=Enum.TextXAlignment.Right,
	})
	buttons[f.id]={row=row,name=nameL,state=stateL}
	row.MouseButton1Click:Connect(function()
		if f.special then
			selCullIdx=selCullIdx%#cullStates+1
		elseif not applied[f.id] then
			sel[f.id]=not sel[f.id]
		end
		refresh()
	end)
end

local cats={
	{id="all",name="Tất cả"},
	{id="gfx",name="Đồ họa"},
	{id="color",name="Màu sắc"},
	{id="map",name="Cây cối & map"},
	{id="fx",name="Hiệu ứng"},
	{id="ppl",name="Người chơi"},
	{id="other",name="Khác"},
}

local catNote={
	all="Tất cả các mục. Bấm tên nhóm ở trên để chỉ xem một loại.",
	gfx="Đồ họa: giảm chất lượng hình, bóng đổ, vật liệu, đèn, sương mù.",
	color="Màu sắc: xóa màu, họa tiết, bầu trời và mây.",
	map="Cây cối & map: cỏ, nước, đất đá cây, địa hình, tầm nhìn xa.",
	fx="Hiệu ứng: hạt, khói, lửa, làm mờ, bloom, tia nắng.",
	ppl="Người chơi: hoạt ảnh, quần áo, phụ kiện của người khác.",
	other="Khác: mở khóa FPS, âm thanh, chat, giao diện game.",
}

local catOf={
	quality="gfx",shadow="gfx",material="gfx",mesh="gfx",meshspecial="gfx",tech="gfx",lights="gfx",fog="gfx",
	color="color",texture="color",sky="color",
	grass="map",water="map",natural="map",terrain="map",hide="map",touch="map",cull="map",
	effects="fx",particles="fx",alleffects="fx",
	anim="ppl",gear="ppl",outfit="ppl",
	fpscap="other",preload="other",sound="other",coregui="other",guifx="other",imggui="other",
}

local catCount={all=#features}
for _,f in ipairs(features) do
	f.cat=catOf[f.id] or "other"
	catCount[f.cat]=(catCount[f.cat] or 0)+1
end

local catRow=make("ScrollingFrame",{
	Size=UDim2.new(1,-12,0,26),
	Position=UDim2.new(0,6,0,62),
	BackgroundTransparency=1,
	BorderSizePixel=0,
	ScrollBarThickness=0,
	ScrollingDirection=Enum.ScrollingDirection.X,
	CanvasSize=UDim2.new(0,0,0,0),
	AutomaticCanvasSize=Enum.AutomaticSize.X,
},featView)
make("UIListLayout",{
	FillDirection=Enum.FillDirection.Horizontal,
	Padding=UDim.new(0,4),
	SortOrder=Enum.SortOrder.LayoutOrder,
},catRow)

local catBtns={}

local function applyCat(id,silent)
	for _,f in ipairs(features) do
		buttons[f.id].row.Visible=(id=="all" or f.cat==id)
	end
	for cid,cb in pairs(catBtns) do
		cb.BackgroundColor3=(cid==id) and C.accent or C.bar
	end
	scroll.CanvasPosition=Vector2.new(0,0)
	if not silent then statusLabel.Text=catNote[id] end
end

for k,ct in ipairs(cats) do
	if (catCount[ct.id] or 0)>0 then
		local cb=make("TextButton",{
			Size=UDim2.new(0,0,1,0),
			AutomaticSize=Enum.AutomaticSize.X,
			BackgroundColor3=C.bar,
			BorderSizePixel=0,
			Text=ct.name.." ("..catCount[ct.id]..")",
			TextColor3=C.text,
			Font=FONTB,
			TextSize=13,
			LayoutOrder=k,
		},catRow)
		corner(cb,6)
		make("UIPadding",{PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9)},cb)
		catBtns[ct.id]=cb
		cb.MouseButton1Click:Connect(function() applyCat(ct.id) end)
	end
end

applyCat("all",true)

local function updateInfo()
	local base,est,any=estimate()
	if any and base>0 then
		local pct=math.floor((est/base-1)*100+0.5)
		infoLabel.Text=string.format("TB %d → dự kiến ~%d FPS (+%d%%)",math.floor(base+0.5),math.floor(est+0.5),pct)
	else
		infoLabel.Text=string.format("FPS trung bình: %d",math.floor(base+0.5))
	end
end

function refresh()
	for _,f in ipairs(features) do
		local b=buttons[f.id]
		local bg,st,sc
		if f.special then
			if selCullIdx==1 then
				b.name.Text=f.label
			else
				b.name.Text=f.label..": "..cullStates[selCullIdx]
			end
			if selCullIdx~=curCullIdx then
				bg,st,sc=colSel,(selCullIdx==1 and "Sẽ tắt" or "Sẽ áp dụng"),C.green
			elseif curCullIdx>1 then
				bg,st,sc=colDone,"Đang bật",C.blue
			else
				bg,st,sc=colNormal,"Đang tắt",C.sub
			end
		elseif applied[f.id] then
			bg,st,sc=colDone,"Đã áp dụng",C.blue
		elseif sel[f.id] then
			bg,st,sc=colSel,"Sẽ áp dụng",C.green
		else
			bg,st,sc=colNormal,"Chưa chọn",C.sub
		end
		b.row.BackgroundColor3=bg
		b.state.Text=st
		b.state.TextColor3=sc
	end
	updateInfo()
end

local value=60

local function levelText(p)
	if p>=85 then return "TỐI ĐA: FPS cao nhất, game rất xấu",Color3.fromRGB(255,110,110) end
	if p>=60 then return "MẠNH: đồ họa đơn giản, rất mượt",Color3.fromRGB(255,170,90) end
	if p>=30 then return "VỪA: tắt bớt hiệu ứng, hình vẫn ổn",C.gold end
	return "NHẸ: gần như giữ nguyên hình ảnh",C.green
end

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
	local rel=(nv-1)/99
	knob.Position=UDim2.new(rel,-8,0.5,-11)
	fill.Size=UDim2.new(rel,0,1,0)
	pctLabel.Text=nv.."%"
	local t,c=levelText(nv)
	descLabel.Text=t
	descLabel.TextColor3=c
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
	statusLabel.Text=prefix.."Đang áp dụng..."
	task.delay(6,function()
		if alive then
			statusLabel.Text=prefix..string.format("Thực tế: %d → %d FPS",math.floor(before+0.5),math.floor(avgFps()+0.5))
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
	if g.player then return "Người chơi" end
	if g.tool then return "Vật phẩm" end
	if nameMatch(g.name,treeKw) then return "Cây cỏ" end
	if g.hum>0 or g.anim>0 then
		if nameMatch(g.name,animalKw) then return "Động vật" end
		return "NPC/Động vật"
	end
	if nameMatch(g.name,itemKw) then return "Vật phẩm" end
	if g.fxCost>g.cost*0.5 then return "Hiệu ứng" end
	return "Vật thể"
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

local groups={}
local curG=nil
local previewObj=nil
local marks={}
local markedGroup=nil

local MARK_TEXT="Đánh dấu"
local UNMARK_TEXT="Bỏ dấu"

local function showView(v)
	featView.Visible=(v=="feat")
	scanView.Visible=(v=="res" or v=="detail")
	resScroll.Visible=(v=="res")
	scanHint.Visible=(v=="res")
	detail.Visible=(v=="detail")
	aboutView.Visible=(v=="about")
	tabFeat.BackgroundColor3=(v=="feat") and C.accent or C.bar
	tabRes.BackgroundColor3=(v=="res" or v=="detail") and C.accent or C.bar
	tabAbout.BackgroundColor3=(v=="about") and C.accent or C.bar
end

showView("feat")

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
	dMark.Text=MARK_TEXT
end

local function buildPreview(o)
	clearPreview()
	vpNote.Text=""
	if not o or not o.Parent then
		vpNote.Text="Không còn"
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
		vpNote.Text="Không xem trước được"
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
	dMark.Text=UNMARK_TEXT
end

local function updateRow(g)
	if g.statLabel then
		local tag=g.done=="hide" and "Đã ẩn | " or (g.done=="fix" and "Đã fix | " or "")
		g.statLabel.Text=tag..g.baseText
		if g.done then g.statLabel.TextColor3=C.green end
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
		statusLabel.Text=string.format("%s: dự kiến +%d%% FPS",g.name,gain)
		task.delay(6,function()
			if alive then
				statusLabel.Text=string.format("%s: thực tế %d → %d FPS",g.name,math.floor(before+0.5),math.floor(avgFps()+0.5))
			end
		end)
	end
end

local function openDetail(g)
	curG=g
	dName.Text=g.name
	dKind.Text=string.format("Loại: %s\n%d part · %d mô hình · %d hiệu ứng · %d đèn",g.kind,g.parts,g.meshes,g.fx,g.lights)
	local path=""
	if g.sample then
		local ok,p=pcall(function() return g.sample:GetFullName() end)
		if ok then path=p end
	end
	if #path>80 then path="..."..string.sub(path,-77) end
	dInfo.Text=g.baseText.."\n"..path
	if g.special or not g.sample then
		clearPreview()
		vpNote.Text="Không có mô hình"
	else
		buildPreview(g.sample)
	end
	dMark.Text=(markedGroup==g) and UNMARK_TEXT or MARK_TEXT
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
tabAbout.MouseButton1Click:Connect(function()
	clearPreview()
	showView("about")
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
		label(resScroll,{
			Size=UDim2.new(1,-8,0,44),
			Text=message or "Không thấy gì gây lag đáng kể.",
			TextColor3=C.sub,
			TextSize=13,
			TextWrapped=true,
			LayoutOrder=0,
		})
		return
	end
	local top=button(resScroll,"Fix lag 5 mục nặng nhất",UDim2.new(),UDim2.new(1,-8,0,26),Color3.fromRGB(38,140,86),14)
	top.LayoutOrder=0
	top.MouseButton1Click:Connect(function()
		for k=1,math.min(5,#shown) do runGroup(shown[k],"fix",true) end
		statusLabel.Text="Đang fix lag top 5..."
		local before=avgFps()
		task.delay(6,function()
			if alive then
				statusLabel.Text=string.format("Top 5: thực tế %d → %d FPS",math.floor(before+0.5),math.floor(avgFps()+0.5))
			end
		end)
	end)
	for idx,g in ipairs(shown) do
		g.baseText=string.format("%s · x%s · %s part · chiếm %d%% lag",g.kind,fmt(g.count),fmt(g.parts),math.floor(g.pct+0.5))
		local row=make("Frame",{
			Size=UDim2.new(1,-8,0,60),
			BackgroundColor3=C.row,
			BorderSizePixel=0,
			LayoutOrder=idx,
		},resScroll)
		corner(row,6)
		label(row,{
			Size=UDim2.new(1,-8,0,18),
			Position=UDim2.new(0,6,0,3),
			Text=idx..". "..g.name,
			Font=FONTB,
			TextSize=15,
			TextTruncate=Enum.TextTruncate.AtEnd,
		})
		local col=C.sub
		if g.pct>=15 then
			col=Color3.fromRGB(255,110,110)
		elseif g.pct>=5 then
			col=C.gold
		end
		g.statLabel=label(row,{
			Size=UDim2.new(1,-8,0,14),
			Position=UDim2.new(0,6,0,21),
			Text=g.baseText,
			TextColor3=col,
			TextSize=12,
			TextTruncate=Enum.TextTruncate.AtEnd,
		})
		local bView=button(row,"Xem",UDim2.new(0,4,0,37),UDim2.new(1/3,-6,0,20),Color3.fromRGB(70,80,170),13)
		local bFix=button(row,"Fix lag",UDim2.new(1/3,2,0,37),UDim2.new(1/3,-6,0,20),Color3.fromRGB(38,140,86),13)
		local bHide=button(row,"Ẩn",UDim2.new(2/3,0,0,37),UDim2.new(1/3,-6,0,20),Color3.fromRGB(170,56,56),13)
		bView.MouseButton1Click:Connect(function() openDetail(g) end)
		bFix.MouseButton1Click:Connect(function() runGroup(g,"fix") end)
		bHide.MouseButton1Click:Connect(function() runGroup(g,"hide") end)
		updateRow(g)
	end
end

buildReport({},0,"Chưa quét. Bấm Quét map để tìm vật thể gây lag.")

local scanning=false

local function scanMap(auto)
	if scanning then return end
	scanning=true
	clearMarks()
	clearPreview()
	statusLabel.Text="Đang quét map..."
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
					key="Người chơi khác"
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
				key="Ánh sáng: "..normName(o.Name)
				kindOv="Ánh sáng/Hiệu ứng"
				special={"effects","alleffects"}
			elseif rk=="s" then
				key="Âm thanh: "..normName(o.Name)
				kindOv="Âm thanh"
				special={"sound"}
			else
				if o==gui or o==coverGui then return false end
				key="Giao diện: "..normName(o.Name)
				kindOv="Giao diện"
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
							statusLabel.Text="Đang quét: "..fmt(total).." mục"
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
			local tg=newGroup("Địa hình (Terrain)")
			tg.count=1
			tg.cost=terrainCost
			tg.kindOv="Địa hình"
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
			statusLabel.Text=string.format("Quét xong: %s vật thể, %d nhóm. Bấm Xem, Fix lag hoặc Ẩn ở từng dòng.",fmt(parts),#groupList)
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
		local prefix=string.format("Quét: %s vật thể, %d hiệu ứng, %d người. Đã chọn %d mục. ",fmt(parts),particles+lights+post,humanoids,count)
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
	tabRow.Visible=not minimized
	brand.Visible=not minimized
	main.Size=minimized and UDim2.new(0,150,0,30) or UDim2.new(0,MAIN_W,0,MAIN_H)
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
	render3dBtn.Text=on and "Tắt hình 3D" or "Bật lại 3D"
	statusLabel.Text=on and "Hình 3D đang bật." or "Hình 3D đã tắt, màn hình đen. Bấm Bật lại 3D để quay lại."
	busy3d=false
end

local function shutdown()
	if not alive then return end
	alive=false
	resetCull()
	cullRadius=0
	if not render3d then
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
	end
	for _,c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	pcall(function() coverGui:Destroy() end)
	pcall(function() gui:Destroy() end)
	if env.ShinRobloxFPSClose==shutdown then env.ShinRobloxFPSClose=nil end
end

env.ShinRobloxFPSClose=shutdown

closeBtn.MouseButton1Click:Connect(shutdown)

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
		titleLabel.Text="FPS "..fps
		if fps>=50 then
			titleLabel.TextColor3=C.green
		elseif fps>=30 then
			titleLabel.TextColor3=C.gold
		else
			titleLabel.TextColor3=Color3.fromRGB(255,90,90)
		end
		samples[#samples+1]=fps
		if #samples>10 then table.remove(samples,1) end
		frames=0
		last=now
		updateInfo()
	end
end))

local function playIntro()
	local intro=make("Frame",{
		Name="ShinIntro",
		Size=UDim2.new(1,0,1,0),
		BackgroundColor3=Color3.fromRGB(6,8,18),
		BackgroundTransparency=1,
		BorderSizePixel=0,
		Active=true,
		ZIndex=50,
	},gui)
	local holder=make("Frame",{
		AnchorPoint=Vector2.new(0.5,0.5),
		Position=UDim2.new(0.5,0,0.5,-12),
		Size=UDim2.new(0,430,0,60),
		BackgroundTransparency=1,
		ZIndex=51,
	},intro)
	make("UIListLayout",{
		FillDirection=Enum.FillDirection.Horizontal,
		HorizontalAlignment=Enum.HorizontalAlignment.Center,
		VerticalAlignment=Enum.VerticalAlignment.Center,
		SortOrder=Enum.SortOrder.LayoutOrder,
		Padding=UDim.new(0,6),
	},holder)
	local letters={}
	local phrase="SHIN ROBLOX"
	for k=1,#phrase do
		local ch=string.sub(phrase,k,k)
		if ch==" " then
			make("Frame",{
				Size=UDim2.new(0,22,0,10),
				BackgroundTransparency=1,
				LayoutOrder=k,
			},holder)
		else
			letters[#letters+1]=make("TextLabel",{
				Size=UDim2.new(0,30,0,56),
				BackgroundTransparency=1,
				Text=ch,
				TextColor3=C.text,
				TextStrokeColor3=C.accent,
				TextStrokeTransparency=1,
				TextTransparency=1,
				Font=FONTB,
				TextSize=24,
				ZIndex=52,
				LayoutOrder=k,
			},holder)
		end
	end
	local line=make("Frame",{
		AnchorPoint=Vector2.new(0.5,0),
		Position=UDim2.new(0.5,0,0.5,26),
		Size=UDim2.new(0,0,0,3),
		BackgroundColor3=C.accent,
		BorderSizePixel=0,
		ZIndex=52,
	},intro)
	corner(line,2)
	local sub=make("TextLabel",{
		AnchorPoint=Vector2.new(0.5,0),
		Position=UDim2.new(0.5,0,0.5,36),
		Size=UDim2.new(0,380,0,22),
		BackgroundTransparency=1,
		Text="Tăng FPS  •  Giảm lag  •  Tối ưu đồ họa",
		TextColor3=C.sub,
		TextTransparency=1,
		Font=FONT,
		TextSize=16,
		ZIndex=52,
	},intro)
	TweenService:Create(intro,TweenInfo.new(0.3),{BackgroundTransparency=0.2}):Play()
	task.wait(0.3)
	for _,l in ipairs(letters) do
		if not alive then return end
		TweenService:Create(l,TweenInfo.new(0.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{
			TextTransparency=0,
			TextStrokeTransparency=0.55,
			TextSize=46,
		}):Play()
		task.wait(0.09)
	end
	task.wait(0.2)
	TweenService:Create(line,TweenInfo.new(0.5,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.new(0,280,0,3)}):Play()
	TweenService:Create(sub,TweenInfo.new(0.5),{TextTransparency=0}):Play()
	task.wait(1.6)
	local out=TweenInfo.new(0.5)
	for _,l in ipairs(letters) do
		TweenService:Create(l,out,{TextTransparency=1,TextStrokeTransparency=1}):Play()
	end
	TweenService:Create(line,out,{BackgroundTransparency=1}):Play()
	TweenService:Create(sub,out,{TextTransparency=1}):Play()
	TweenService:Create(intro,out,{BackgroundTransparency=1}):Play()
	task.wait(0.55)
end

task.spawn(function()
	pcall(playIntro)
	local old=gui:FindFirstChild("ShinIntro")
	if old then old:Destroy() end
	if alive then main.Visible=true end
end)
