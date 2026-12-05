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

local env=(getgenv and getgenv()) or _G
if env.ShinRobloxFPSClose then pcall(env.ShinRobloxFPSClose,true) end

local alive=true
local closing=false
local render3d=true
local shutdown
local connections={}
local ownChar=LocalPlayer.Character
table.insert(connections,LocalPlayer.CharacterAdded:Connect(function(c) ownChar=c end))

local gray=Color3.fromRGB(120,120,120)
local pg=LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui")

local function weakK() return setmetatable({},{__mode="k"}) end
local function weakV() return setmetatable({},{__mode="v"}) end

local function parentGui(g)
	local ok=pcall(function()
		g.Parent=(gethui and gethui()) or CoreGui
	end)
	if not ok or not g.Parent then
		g.Parent=pg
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

local holder=Instance.new("Folder")
holder.Name="ShinHold"
holder.Parent=gui

local function own(i)
	return ownChar~=nil and i:IsDescendantOf(ownChar)
end

local function getTerrain()
	return Workspace:FindFirstChildOfClass("Terrain")
end

local features={}
local byId={}
local jobs={}
local classH={}
local partH={}
local partCls={}
local anyHandler=false
local needGui=false
local queue={}
local qh=1
local qt=0
local watchConn={}

local function add(f)
	f.on=false
	f.vals=weakK()
	f.list=weakV()
	f.n=0
	features[#features+1]=f
	byId[f.id]=f
	return f
end

local function rec(f,inst,val)
	local v=f.vals
	if v[inst]~=nil then return false end
	v[inst]=val
	local n=f.n+1
	f.n=n
	f.list[n]=inst
	return true
end

local holdP=weakK()
local holdN=weakK()

local function holdItem(f,i)
	if not rec(f,i,true) then return end
	local c=holdN[i]
	if c then
		holdN[i]=c+1
	else
		holdP[i]=i.Parent
		holdN[i]=1
		i.Parent=holder
	end
end

local function unhold(i)
	local c=holdN[i]
	if not c then return end
	if c<=1 then
		local p=holdP[i]
		holdN[i]=nil
		holdP[i]=nil
		if p and p.Parent and i.Parent==holder then
			i.Parent=p
		end
	else
		holdN[i]=c-1
	end
end

local propOf={Explosion="Visible",SelectionBox="Visible",SelectionSphere="Visible",SurfaceSelection="Visible",ForceField="Visible",ViewportFrame="Visible"}

local function offProp(f,i)
	local p=propOf[i.ClassName] or "Enabled"
	if i[p] and rec(f,i,true) then
		i[p]=false
	end
end

local function onProp(f,i)
	i[propOf[i.ClassName] or "Enabled"]=true
end

local tCount=weakK()
local tOrig=weakK()

local function hideT(f,p,val)
	if not rec(f,p,val) then return end
	local c=tCount[p]
	if c then
		tCount[p]=c+1
	else
		tOrig[p]=p.Transparency
		tCount[p]=1
		p.Transparency=1
	end
end

local function showT(p)
	local c=tCount[p]
	if not c then return end
	if c<=1 then
		tCount[p]=nil
		local o=tOrig[p]
		tOrig[p]=nil
		if o then p.Transparency=o end
	else
		tCount[p]=c-1
	end
end

local naturalMats={}
for _,n in ipairs({"Grass","LeafyGrass","Ground","Mud","Sand","Rock","Slate","Basalt","Limestone","Sandstone","Pebble","Cobblestone","Asphalt","Pavement","Snow","Ice","Glacier","Salt","CrackedLava"}) do
	local ok,m=pcall(function() return Enum.Material[n] end)
	if ok and m then naturalMats[m]=true end
end
local naturalNames={"tree","rock","stone","bush","grass","flower","foliage","boulder","dirt","cliff","mountain"}
local nameCache={}

local function nameNatural(n)
	local c=nameCache[n]
	if c==nil then
		c=false
		local l=string.lower(n)
		for k=1,#naturalNames do
			if string.find(l,naturalNames[k],1,true) then
				c=true
				break
			end
		end
		nameCache[n]=c
	end
	return c
end

local function isNatural(p)
	local m=byId.material.vals[p] or p.Material
	if naturalMats[m] then return true end
	local n=p.Name
	if n~="Part" and n~="MeshPart" and nameNatural(n) then return true end
	local par=p.Parent
	if par and par~=Workspace and nameNatural(par.Name) then return true end
	return false
end

local function stopTracks(a)
	pcall(function()
		for _,t in ipairs(a:GetPlayingAnimationTracks()) do
			t:Stop(0)
		end
	end)
end

local function getDeco(t)
	local ok,v=pcall(function() return t.Decoration end)
	if ok then return v end
	if gethiddenproperty then
		local ok2,v2=pcall(gethiddenproperty,t,"Decoration")
		if ok2 then return v2 end
	end
	return true
end

local function setDeco(t,v)
	local ok=pcall(function() t.Decoration=v end)
	if not ok and sethiddenproperty then
		pcall(sethiddenproperty,t,"Decoration",v)
	end
end

local tcol={}
local cGen=0

local function terrainColors(restore)
	local t=getTerrain()
	if not t then return end
	cGen+=1
	local my=cGen
	task.spawn(function()
		local n=0
		if restore then
			for m,c in pairs(tcol) do
				if my~=cGen then return end
				tcol[m]=nil
				pcall(function() t:SetMaterialColor(m,c) end)
				n+=1
				if n%6==0 then task.wait() end
			end
		else
			for _,m in ipairs(Enum.Material:GetEnumItems()) do
				if my~=cGen then return end
				local ok,c=pcall(function() return t:GetMaterialColor(m) end)
				if ok then
					if tcol[m]==nil then tcol[m]=c end
					pcall(function() t:SetMaterialColor(m,gray) end)
				end
				n+=1
				if n%6==0 then task.wait() end
			end
		end
	end)
end

local qOrig={}
add{id="quality",label="Chất lượng thấp nhất",
	keep=function()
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
	end,
	start=function(f)
		qOrig.level=settings().Rendering.QualityLevel
		pcall(function() qOrig.saved=UserSettings():GetService("UserGameSettings").SavedQualityLevel end)
		f.keep(f)
	end,
	stop=function()
		pcall(function() settings().Rendering.QualityLevel=qOrig.level end)
		pcall(function()
			if qOrig.saved then UserSettings():GetService("UserGameSettings").SavedQualityLevel=qOrig.saved end
		end)
	end}

if setfpscap then
	local fcap=60
	add{id="fpscap",label="Mở khóa FPS",
		start=function()
			local ok,v=pcall(function() return getfpscap and getfpscap() end)
			if ok and type(v)=="number" and v>0 then fcap=v else fcap=60 end
			setfpscap(999)
		end,
		stop=function()
			setfpscap(fcap)
		end}
end

local sOrig={}
add{id="shadow",label="Tắt bóng đổ",
	keep=function()
		if Lighting.GlobalShadows then Lighting.GlobalShadows=false end
		pcall(function()
			if Lighting.ShadowSoftness~=0 then Lighting.ShadowSoftness=0 end
		end)
	end,
	start=function(f)
		sOrig.g=Lighting.GlobalShadows
		pcall(function() sOrig.s=Lighting.ShadowSoftness end)
		f.keep(f)
	end,
	stop=function()
		if sOrig.g~=nil then Lighting.GlobalShadows=sOrig.g end
		pcall(function()
			if sOrig.s then Lighting.ShadowSoftness=sOrig.s end
		end)
	end,
	part=function(f,p)
		if p.CastShadow and rec(f,p,true) then
			p.CastShadow=false
		end
	end,
	undo=function(f,p)
		p.CastShadow=true
	end}

add{id="effects",label="Tắt hiệu ứng ánh sáng",
	classes={"BlurEffect","BloomEffect","SunRaysEffect","ColorCorrectionEffect","DepthOfFieldEffect","Atmosphere"},
	cls=function(f,i)
		if i.ClassName=="Atmosphere" then holdItem(f,i) else offProp(f,i) end
	end,
	undo=function(f,i)
		if i.ClassName=="Atmosphere" then unhold(i) else onProp(f,i) end
	end}

add{id="particles",label="Tắt hạt, khói, lửa",
	classes={"ParticleEmitter","Trail","Beam","Fire","Smoke","Sparkles","Explosion"},
	cls=offProp,
	undo=onProp}

local fOrig={}
add{id="fog",label="Bỏ sương mù",
	keep=function()
		if Lighting.FogEnd<9e8 then Lighting.FogEnd=9e9 end
		if Lighting.FogStart~=0 then Lighting.FogStart=0 end
	end,
	start=function(f)
		fOrig.e=Lighting.FogEnd
		fOrig.s=Lighting.FogStart
		f.keep(f)
	end,
	stop=function()
		if fOrig.e then Lighting.FogEnd=fOrig.e end
		if fOrig.s then Lighting.FogStart=fOrig.s end
	end}

if hookfunction then
	local preloadOn=false
	local hooked=false
	add{id="preload",label="Chặn tải trước",
		start=function()
			preloadOn=true
			if hooked then return end
			hooked=true
			local ok=pcall(function()
				local cp=game:GetService("ContentProvider")
				local orig
				local fn=function(...)
					if preloadOn then return end
					return orig(...)
				end
				if newcclosure then fn=newcclosure(fn) end
				orig=hookfunction(cp.PreloadAsync,fn)
			end)
			if not ok then hooked=false end
		end,
		stop=function()
			preloadOn=false
		end}
end

add{id="lights",label="Tắt đèn",
	classes={"PointLight","SpotLight","SurfaceLight"},
	cls=offProp,
	undo=onProp}

local refl=weakK()
add{id="material",label="Vật liệu trơn",
	part=function(f,p)
		local m=p.Material
		local r=p.Reflectance
		if m~=Enum.Material.SmoothPlastic or r~=0 then
			if rec(f,p,m) then
				p.Material=Enum.Material.SmoothPlastic
				if r~=0 then
					refl[p]=r
					p.Reflectance=0
				end
			end
		end
	end,
	undo=function(f,p,o)
		if o then p.Material=o end
		local r=refl[p]
		if r then
			refl[p]=nil
			p.Reflectance=r
		end
	end}

local meshCls={MeshPart=true,UnionOperation=true,NegateOperation=true,IntersectOperation=true}
local mOrig
add{id="mesh",label="Giảm chi tiết mô hình",
	start=function()
		pcall(function()
			mOrig=settings().Rendering.MeshPartDetailLevel
			settings().Rendering.MeshPartDetailLevel=Enum.MeshPartDetailLevel.Level01
		end)
	end,
	stop=function()
		pcall(function()
			if mOrig then settings().Rendering.MeshPartDetailLevel=mOrig end
		end)
	end,
	part=function(f,p)
		if meshCls[p.ClassName] then
			local fd=p.RenderFidelity
			if fd~=Enum.RenderFidelity.Performance and rec(f,p,fd) then
				pcall(function() p.RenderFidelity=Enum.RenderFidelity.Performance end)
			end
		end
	end,
	undo=function(f,p,o)
		if o then pcall(function() p.RenderFidelity=o end) end
	end}

add{id="texture",label="Xóa họa tiết",
	classes={"Decal","Texture","SurfaceAppearance"},
	cls=function(f,i)
		if own(i) then return end
		if i.ClassName=="SurfaceAppearance" then
			holdItem(f,i)
		else
			local t=i.Transparency
			if t<1 and rec(f,i,t) then
				i.Transparency=1
			end
		end
	end,
	part=function(f,p)
		if p.ClassName=="MeshPart" then
			local t=p.TextureID
			if t~="" and not own(p) and rec(f,p,t) then
				pcall(function() p.TextureID="" end)
			end
		end
	end,
	undo=function(f,i,o)
		local cn=i.ClassName
		if cn=="SurfaceAppearance" then
			unhold(i)
		elseif cn=="MeshPart" then
			if o then pcall(function() i.TextureID=o end) end
		elseif o then
			i.Transparency=o
		end
	end}

local gOrig
add{id="grass",label="Tắt cỏ",
	start=function()
		local t=getTerrain()
		if not t then return end
		gOrig=getDeco(t)
		setDeco(t,false)
	end,
	stop=function()
		local t=getTerrain()
		if t and gOrig~=nil then setDeco(t,gOrig) end
	end}

local cOrig={}
add{id="color",label="Xóa màu sắc",
	start=function()
		cOrig.a=Lighting.Ambient
		cOrig.o=Lighting.OutdoorAmbient
		cOrig.t=Lighting.ColorShift_Top
		cOrig.b=Lighting.ColorShift_Bottom
		Lighting.Ambient=Color3.fromRGB(180,180,180)
		Lighting.OutdoorAmbient=Color3.fromRGB(180,180,180)
		Lighting.ColorShift_Top=Color3.new(0,0,0)
		Lighting.ColorShift_Bottom=Color3.new(0,0,0)
		terrainColors(false)
	end,
	stop=function()
		if cOrig.a then
			Lighting.Ambient=cOrig.a
			Lighting.OutdoorAmbient=cOrig.o
			Lighting.ColorShift_Top=cOrig.t
			Lighting.ColorShift_Bottom=cOrig.b
		end
		terrainColors(true)
	end,
	part=function(f,p)
		local c=p.Color
		if c~=gray and not own(p) and rec(f,p,c) then
			p.Color=gray
		end
	end,
	undo=function(f,p,o)
		if o then p.Color=o end
	end}

add{id="sky",label="Xóa bầu trời, mây",
	classes={"Sky","Clouds"},
	cls=function(f,i)
		if i.ClassName=="Sky" then holdItem(f,i) else offProp(f,i) end
	end,
	undo=function(f,i)
		if i.ClassName=="Sky" then unhold(i) else onProp(f,i) end
	end}

local snOrig={}
local wasPlaying=weakK()
add{id="sound",label="Tắt âm thanh",
	start=function()
		pcall(function()
			local s=UserSettings():GetService("UserGameSettings")
			snOrig.v=s.MasterVolume
			s.MasterVolume=0
		end)
		pcall(function()
			snOrig.r=SoundService.AmbientReverb
			SoundService.AmbientReverb=Enum.ReverbType.NoReverb
		end)
	end,
	stop=function()
		pcall(function()
			if snOrig.v then UserSettings():GetService("UserGameSettings").MasterVolume=snOrig.v end
		end)
		pcall(function()
			if snOrig.r then SoundService.AmbientReverb=snOrig.r end
		end)
	end,
	classes={"Sound"},
	cls=function(f,i)
		local v=i.Volume
		local pl=i.Playing
		if (v>0 or pl) and rec(f,i,v) then
			if pl then wasPlaying[i]=true end
			i.Volume=0
			if pl then i:Stop() end
		end
	end,
	undo=function(f,i,o)
		if o then i.Volume=o end
		if wasPlaying[i] then
			wasPlaying[i]=nil
			i:Play()
		end
	end}

local wOrig={}
local waterProps={WaterWaveSize=0,WaterWaveSpeed=0,WaterReflectance=0,WaterTransparency=1}
add{id="water",label="Nước đơn giản",
	keep=function()
		local t=getTerrain()
		if not t then return end
		for k,v in pairs(waterProps) do
			pcall(function()
				if t[k]~=v then t[k]=v end
			end)
		end
	end,
	start=function(f)
		local t=getTerrain()
		if t then
			for k in pairs(waterProps) do
				pcall(function() wOrig[k]=t[k] end)
			end
		end
		f.keep(f)
	end,
	stop=function()
		local t=getTerrain()
		if not t then return end
		for k,v in pairs(wOrig) do
			pcall(function() t[k]=v end)
		end
	end}

local cullStates={0,300,150,80}
local cullIdx=1
local cullRadius=0
local cullPos=1
local cullF=add{id="cull",label="Tầm nhìn xa",cycle=true,
	part=function(f,p)
		if not own(p) then rec(f,p,true) end
	end,
	undo=function(f,p)
		p.LocalTransparencyModifier=0
	end}

add{id="anim",label="Tắt hoạt ảnh người khác",
	classes={"Animator","AnimationController"},
	cls=function(f,i)
		if own(i) then return end
		stopTracks(i)
		holdItem(f,i)
	end,
	undo=function(f,i)
		unhold(i)
	end}

local gearHum=weakK()
add{id="gear",label="Bỏ đồ người khác, ẩn tên",
	classes={"Accessory","Hat","Shirt","Pants","ShirtGraphic","Humanoid"},
	cls=function(f,i)
		if own(i) then return end
		if i.ClassName=="Humanoid" then
			if rec(f,i,i.DisplayDistanceType) then
				gearHum[i]={i.NameDisplayDistance,i.HealthDisplayDistance}
				i.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
				i.NameDisplayDistance=0
				i.HealthDisplayDistance=0
			end
		else
			holdItem(f,i)
		end
	end,
	undo=function(f,i,o)
		if i.ClassName=="Humanoid" then
			if o then i.DisplayDistanceType=o end
			local h=gearHum[i]
			if h then
				gearHum[i]=nil
				i.NameDisplayDistance=h[1]
				i.HealthDisplayDistance=h[2]
			end
		else
			unhold(i)
		end
	end}

add{id="guifx",label="Giảm hiệu ứng giao diện",gui=true,
	classes={"UIStroke","UIGradient","ViewportFrame","BillboardGui","SurfaceGui"},
	cls=function(f,i)
		if i:IsDescendantOf(gui) then return end
		offProp(f,i)
	end,
	undo=onProp}

add{id="outfit",label="Xóa trang phục mọi nhân vật",
	classes={"Shirt","Pants","ShirtGraphic","Accessory","Hat","CharacterMesh","BodyColors"},
	cls=holdItem,
	undo=function(f,i)
		unhold(i)
	end}

add{id="extras",label="Tắt viền sáng, khiên bảo vệ",
	classes={"Highlight","SelectionBox","SelectionSphere","SurfaceSelection","ForceField"},
	cls=offProp,
	undo=onProp}

local cgTypes={Enum.CoreGuiType.PlayerList,Enum.CoreGuiType.Chat,Enum.CoreGuiType.EmotesMenu,Enum.CoreGuiType.Health}
local cgOrig={}
add{id="coregui",label="Tắt Chat và danh sách người chơi",
	start=function()
		for _,t in ipairs(cgTypes) do
			local ok,v=pcall(function() return StarterGui:GetCoreGuiEnabled(t) end)
			cgOrig[t]=(ok and v) or false
			pcall(function() StarterGui:SetCoreGuiEnabled(t,false) end)
		end
	end,
	stop=function()
		for _,t in ipairs(cgTypes) do
			if cgOrig[t] then
				pcall(function() StarterGui:SetCoreGuiEnabled(t,true) end)
			end
		end
	end}

add{id="meshspecial",label="Bỏ mô hình đặc biệt",
	classes={"SpecialMesh","BlockMesh","CylinderMesh","FileMesh"},
	cls=function(f,i)
		if not own(i) then holdItem(f,i) end
	end,
	undo=function(f,i)
		unhold(i)
	end}

add{id="natural",label="Ẩn đất, đá, cây",
	part=function(f,p)
		if f.vals[p]~=nil then return end
		if (p.Transparency<1 or tCount[p]) and not own(p) and isNatural(p) then
			hideT(f,p,true)
		end
	end,
	undo=function(f,p)
		showT(p)
	end}

if sethiddenproperty and gethiddenproperty then
	local techOrig
	add{id="tech",label="Đồ họa nhẹ nhất (Compatibility)",
		start=function()
			local ok,v=pcall(gethiddenproperty,Lighting,"Technology")
			if ok then techOrig=v end
			pcall(sethiddenproperty,Lighting,"Technology",Enum.Technology.Compatibility)
		end,
		stop=function()
			if techOrig then pcall(sethiddenproperty,Lighting,"Technology",techOrig) end
		end}
end

add{id="hide",label="Ẩn vật thể ảo (không va chạm)",
	part=function(f,p)
		if p.CanCollide or f.vals[p]~=nil then return end
		if (p.Transparency<1 or tCount[p]) and not own(p) then
			hideT(f,p,p.CanQuery)
			p.CanQuery=false
		end
	end,
	undo=function(f,p,o)
		showT(p)
		if o~=nil then p.CanQuery=o end
	end}

add{id="imggui",label="Xóa ảnh giao diện",gui=true,
	classes={"ImageLabel","ImageButton"},
	cls=function(f,i)
		local img=i.Image
		if img~="" and not i:IsDescendantOf(gui) and rec(f,i,img) then
			i.Image=""
		end
	end,
	undo=function(f,i,o)
		if o then i.Image=o end
	end}

add{id="touch",label="Tắt sự kiện chạm (CanTouch)",
	part=function(f,p)
		if p.CanTouch and not own(p) and rec(f,p,true) then
			p.CanTouch=false
		end
	end,
	undo=function(f,p)
		p.CanTouch=true
	end}

local floorPart=nil
local floorY=0

local function clearTerrain()
	local char=LocalPlayer.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if env.ShinRobloxFloor and env.ShinRobloxFloor.Parent then
		floorPart=env.ShinRobloxFloor
		floorY=floorPart.Position.Y+0.5
	end
	if not floorPart then
		if not root then return end
		floorY=root.Position.Y-root.Size.Y/2-(hum and hum.HipHeight or 2)
		local fp=Instance.new("Part")
		fp.Anchored=true
		fp.CanCollide=true
		fp.Transparency=1
		fp.CastShadow=false
		fp.Size=Vector3.new(512,1,512)
		fp.Position=Vector3.new(root.Position.X,floorY-0.5,root.Position.Z)
		fp.Parent=Workspace
		floorPart=fp
		env.ShinRobloxFloor=fp
		RunService.Heartbeat:Connect(function()
			local c=LocalPlayer.Character
			local r=c and c:FindFirstChild("HumanoidRootPart")
			if r and fp.Parent then
				local a=fp.Position
				local b=r.Position
				if math.abs(a.X-b.X)>100 or math.abs(a.Z-b.Z)>100 then
					fp.Position=Vector3.new(b.X,floorY-0.5,b.Z)
				end
			end
		end)
	end
	local t=getTerrain()
	if t then pcall(function() t:Clear() end) end
end

local function dispatch(i)
	local cn=i.ClassName
	if cn=="Terrain" then return end
	local hs=classH[cn]
	if hs then
		for k=1,#hs do
			local f=hs[k]
			f.cls(f,i)
		end
	end
	local np=#partH
	if np>0 then
		local isP=partCls[cn]
		if isP==nil then
			isP=i:IsA("BasePart")
			partCls[cn]=isP
		end
		if isP then
			for k=1,np do
				local f=partH[k]
				f.part(f,i)
			end
		end
	end
end

local function rebuild()
	classH={}
	partH={}
	anyHandler=false
	needGui=false
	for _,f in ipairs(features) do
		if f.on then
			if f.part then
				partH[#partH+1]=f
				anyHandler=true
			end
			if f.classes then
				anyHandler=true
				for _,c in ipairs(f.classes) do
					local t=classH[c]
					if not t then
						t={}
						classH[c]=t
					end
					t[#t+1]=f
				end
			end
			if f.gui then needGui=true end
		end
	end
end

local function onAdded(i)
	qt+=1
	queue[qt]=i
end

local function syncWatch()
	local want={}
	if anyHandler then
		want[Workspace]=true
		want[Lighting]=true
		want[SoundService]=true
		if needGui then want[pg]=true end
	end
	for root,c in pairs(watchConn) do
		if not want[root] then
			c:Disconnect()
			watchConn[root]=nil
		end
	end
	for root in pairs(want) do
		if not watchConn[root] then
			watchConn[root]=root.DescendantAdded:Connect(onAdded)
		end
	end
end

local function requestScan()
	if closing or not alive then return end
	for k=#jobs,1,-1 do
		if jobs[k].kind=="scan" then table.remove(jobs,k) end
	end
	local roots={Workspace,Lighting,SoundService}
	if needGui then roots[#roots+1]=pg end
	jobs[#jobs+1]={kind="scan",roots=roots,stack={},sp=0}
end

local function enableFeature(f)
	if f.on then return end
	f.on=true
	if f.start then pcall(f.start,f) end
	rebuild()
	syncWatch()
	if f.part or f.classes then requestScan() end
end

local function disableFeature(f)
	if not f.on then return end
	f.on=false
	rebuild()
	if f.stop then pcall(f.stop,f) end
	if f.undo and f.n>0 then
		jobs[#jobs+1]={kind="restore",f=f,vals=f.vals,list=f.list,n=f.n,i=1}
		f.vals=weakK()
		f.list=weakV()
		f.n=0
	end
	syncWatch()
	if anyHandler then
		requestScan()
	else
		queue={}
		qh=1
		qt=0
	end
end

local function stepScan(job,t0,budget)
	local n=0
	local stack=job.stack
	while true do
		if job.sp==0 then
			local r=table.remove(job.roots,1)
			if not r then return true end
			local ch=r:GetChildren()
			for k=1,#ch do
				job.sp+=1
				stack[job.sp]=ch[k]
			end
		else
			local i=stack[job.sp]
			stack[job.sp]=nil
			job.sp-=1
			if i.Parent and i~=gui and i~=coverGui then
				pcall(dispatch,i)
				if i.Parent~=holder then
					local ch=i:GetChildren()
					for k=1,#ch do
						job.sp+=1
						stack[job.sp]=ch[k]
					end
				end
			end
		end
		n+=1
		if n%10==0 and os.clock()-t0>budget then return false end
	end
end

local function stepRestore(job,t0,budget)
	local list=job.list
	local vals=job.vals
	local undo=job.f.undo
	local n=0
	while job.i<=job.n do
		local inst=list[job.i]
		list[job.i]=nil
		job.i+=1
		if inst then
			local o=vals[inst]
			vals[inst]=nil
			pcall(undo,job.f,inst,o)
		end
		n+=1
		if n%10==0 and os.clock()-t0>budget then return false end
	end
	return true
end

local function runJobs(t0,budget)
	while true do
		local job=jobs[1]
		if not job then return end
		local done
		if job.kind=="scan" then
			done=stepScan(job,t0,budget)
		else
			done=stepRestore(job,t0,budget)
		end
		if not done then return end
		table.remove(jobs,1)
		if os.clock()-t0>budget then return end
	end
end

local function runQueue(t0,budget)
	local n=0
	while qh<=qt do
		local i=queue[qh]
		queue[qh]=nil
		qh+=1
		if i and i.Parent then pcall(dispatch,i) end
		n+=1
		if n%8==0 and os.clock()-t0>budget then return end
	end
	qh=1
	qt=0
end

local function cullStep(budget)
	local f=cullF
	local n=f.n
	if n==0 then return end
	local cam=Workspace.CurrentCamera
	if not cam then return end
	local pos=cam.CFrame.Position
	local R=cullRadius
	local near=R*0.85
	local list=f.list
	local t0=os.clock()
	local pp=cullPos
	for k=1,n do
		if pp>n then pp=1 end
		local part=list[pp]
		if part and part.Parent then
			local d=(part.Position-pos).Magnitude-part.Size.Magnitude*0.5
			local cur=part.LocalTransparencyModifier
			if d>R then
				if cur<1 then part.LocalTransparencyModifier=1 end
			elseif d<near then
				if cur>0 then part.LocalTransparencyModifier=0 end
			end
		end
		pp+=1
		if k%25==0 and os.clock()-t0>budget then break end
	end
	cullPos=pp
end

local function keepAll()
	for _,f in ipairs(features) do
		if f.on and f.keep then pcall(f.keep,f) end
	end
end

local function budgetFor(dt)
	if not render3d then return 0.006 end
	if dt>0.04 then return 0.0005 end
	if dt>0.025 then return 0.001 end
	return 0.002
end

local C={
	bg=Color3.fromRGB(20,22,30),
	bar=Color3.fromRGB(34,38,54),
	row=Color3.fromRGB(40,44,60),
	on=Color3.fromRGB(30,100,66),
	btn=Color3.fromRGB(60,66,96),
	red=Color3.fromRGB(190,60,60),
	text=Color3.fromRGB(240,242,250),
	sub=Color3.fromRGB(160,166,190),
	green=Color3.fromRGB(100,230,150),
	gold=Color3.fromRGB(255,214,102),
}
local FONT=Enum.Font.SourceSans
local FONTB=Enum.Font.SourceSansBold
local MAIN_W=300
local MAIN_H=360

local function make(class,props,parent)
	local o=Instance.new(class)
	for k,v in pairs(props) do o[k]=v end
	o.Parent=parent
	return o
end

local function textBtn(parent,text,pos,size,color,ts)
	return make("TextButton",{
		Position=pos,
		Size=size,
		BackgroundColor3=color,
		BorderSizePixel=0,
		Text=text,
		TextColor3=C.text,
		Font=FONTB,
		TextSize=ts or 14,
	},parent)
end

local main=make("Frame",{
	Size=UDim2.new(0,MAIN_W,0,MAIN_H),
	Position=UDim2.new(0,8,0,40),
	BackgroundColor3=C.bg,
	BorderSizePixel=0,
	Active=true,
},gui)

local titleBar=make("Frame",{
	Size=UDim2.new(1,0,0,28),
	BackgroundColor3=C.bar,
	BorderSizePixel=0,
},main)

local titleLabel=make("TextLabel",{
	Size=UDim2.new(1,-70,1,0),
	Position=UDim2.new(0,8,0,0),
	BackgroundTransparency=1,
	Text="FPS 0",
	TextColor3=C.green,
	Font=FONTB,
	TextSize=16,
	TextXAlignment=Enum.TextXAlignment.Left,
},titleBar)

local minBtn=textBtn(titleBar,"-",UDim2.new(1,-62,0,3),UDim2.new(0,28,0,22),C.btn,16)
local closeBtn=textBtn(titleBar,"X",UDim2.new(1,-30,0,3),UDim2.new(0,26,0,22),C.red,14)

local body=make("Frame",{
	Size=UDim2.new(1,0,1,-28),
	Position=UDim2.new(0,0,0,28),
	BackgroundTransparency=1,
},main)

local presetRow=make("Frame",{
	Size=UDim2.new(1,-8,0,26),
	Position=UDim2.new(0,4,0,4),
	BackgroundTransparency=1,
},body)
make("UIListLayout",{
	FillDirection=Enum.FillDirection.Horizontal,
	Padding=UDim.new(0,4),
	SortOrder=Enum.SortOrder.LayoutOrder,
},presetRow)

local list=make("ScrollingFrame",{
	Size=UDim2.new(1,-8,1,-68),
	Position=UDim2.new(0,4,0,34),
	BackgroundColor3=C.bg,
	BorderSizePixel=0,
	ScrollBarThickness=6,
	CanvasSize=UDim2.new(0,0,0,0),
	AutomaticCanvasSize=Enum.AutomaticSize.Y,
},body)
make("UIListLayout",{
	Padding=UDim.new(0,3),
	SortOrder=Enum.SortOrder.LayoutOrder,
},list)

local statusLabel=make("TextLabel",{
	Size=UDim2.new(1,-8,0,28),
	Position=UDim2.new(0,4,1,-30),
	BackgroundTransparency=1,
	Text="Sẵn sàng. Bấm từng dòng để bật/tắt.",
	TextColor3=C.sub,
	Font=FONT,
	TextSize=13,
	TextWrapped=true,
	TextXAlignment=Enum.TextXAlignment.Left,
	TextYAlignment=Enum.TextYAlignment.Top,
},body)

local function makeRow(order,text,onClick)
	local r=make("Frame",{
		LayoutOrder=order,
		Size=UDim2.new(1,-8,0,28),
		BackgroundColor3=C.row,
		BorderSizePixel=0,
	},list)
	local nl=make("TextLabel",{
		Size=UDim2.new(1,-74,1,0),
		Position=UDim2.new(0,8,0,0),
		BackgroundTransparency=1,
		Text=text,
		TextColor3=C.text,
		Font=FONT,
		TextSize=14,
		TextXAlignment=Enum.TextXAlignment.Left,
		TextTruncate=Enum.TextTruncate.AtEnd,
	},r)
	local s=make("TextLabel",{
		Size=UDim2.new(0,64,1,0),
		Position=UDim2.new(1,-68,0,0),
		BackgroundTransparency=1,
		Text="TẮT",
		TextColor3=C.sub,
		Font=FONTB,
		TextSize=13,
		TextXAlignment=Enum.TextXAlignment.Right,
	},r)
	local b=make("TextButton",{
		Size=UDim2.new(1,0,1,0),
		BackgroundTransparency=1,
		Text="",
		ZIndex=2,
	},r)
	b.Activated:Connect(onClick)
	return r,s,nl
end

local function paintRow(r,s,on,text)
	r.BackgroundColor3=on and C.on or C.row
	s.Text=text or (on and "BẬT" or "TẮT")
	s.TextColor3=on and C.green or C.sub
end

local order=0
local function nextOrder()
	order+=1
	return order
end

local row3d,state3d
local busy3d=false

local function refresh3d()
	paintRow(row3d,state3d,not render3d)
end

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
	refresh3d()
	busy3d=false
end

row3d,state3d=makeRow(nextOrder(),"Tắt hình 3D (màn hình đen)",function()
	if closing or busy3d then return end
	task.spawn(set3D,not render3d)
end)

local cullRow,cullState

local function refreshCull()
	paintRow(cullRow,cullState,cullIdx>1,cullIdx>1 and tostring(cullStates[cullIdx]) or "TẮT")
end

local function setCull(idx)
	local old=cullIdx
	cullIdx=idx
	cullRadius=cullStates[idx]
	if idx>1 then
		if old==1 then enableFeature(cullF) end
	else
		if old>1 then disableFeature(cullF) end
	end
	refreshCull()
end

cullRow,cullState=makeRow(nextOrder(),"Tầm nhìn xa (bấm đổi: Tắt/300/150/80)",function()
	if closing then return end
	setCull(cullIdx%#cullStates+1)
end)

local function refreshRow(f)
	if f.row then
		paintRow(f.row,f.stateL,f.on)
	end
end

local function toggleFeature(f)
	if closing then return end
	if f.on then disableFeature(f) else enableFeature(f) end
	refreshRow(f)
end

for _,f in ipairs(features) do
	if not f.cycle then
		local r,s=makeRow(nextOrder(),f.label,function() toggleFeature(f) end)
		f.row=r
		f.stateL=s
	end
end

local terrainArmed=false
local terrainDone=false
local terrainRow,terrainState,terrainName
terrainRow,terrainState,terrainName=makeRow(nextOrder(),"Xóa địa hình (không hoàn tác)",function()
	if closing or terrainDone then return end
	if not terrainArmed then
		terrainArmed=true
		terrainName.Text="Bấm lần nữa để xóa địa hình"
		task.delay(3,function()
			if not terrainDone then
				terrainArmed=false
				terrainName.Text="Xóa địa hình (không hoàn tác)"
			end
		end)
		return
	end
	terrainDone=true
	terrainArmed=false
	terrainName.Text="Địa hình đã xóa (vào lại game để có lại)"
	paintRow(terrainRow,terrainState,true)
	task.spawn(clearTerrain)
end)

local L1={"quality","fpscap","shadow","effects","particles","fog","preload"}
local L2={"lights","material","mesh","texture","grass","color","sky","sound","water","anim"}
local L3={"gear","guifx","outfit","extras","coregui"}

local presets={
	{name="Nhẹ",lists={L1},cull=1},
	{name="Vừa",lists={L1,L2},cull=2},
	{name="Mạnh",lists={L1,L2,L3},cull=3},
	{name="Treo",all=true,cull=4,idle=true},
	{name="Tắt hết",lists={},cull=1},
}

local presetBusy=false

local function runPreset(ps)
	if presetBusy or closing then return end
	presetBusy=true
	task.spawn(function()
		local want={}
		if ps.all then
			for _,f in ipairs(features) do want[f.id]=true end
		else
			for _,l in ipairs(ps.lists) do
				for _,id in ipairs(l) do want[id]=true end
			end
		end
		if ps.idle then
			if render3d then set3D(false) end
		elseif not render3d then
			set3D(true)
		end
		for _,f in ipairs(features) do
			if alive and not closing and not f.cycle and f.on~=(want[f.id]==true) then
				if want[f.id] then enableFeature(f) else disableFeature(f) end
				refreshRow(f)
				task.wait()
			end
		end
		if alive and not closing then setCull(ps.cull) end
		presetBusy=false
	end)
end

for k,ps in ipairs(presets) do
	local b=textBtn(presetRow,ps.name,UDim2.new(),UDim2.new(0,52,1,0),C.btn,12)
	b.LayoutOrder=k
	b.Activated:Connect(function() runPreset(ps) end)
end

local dragging=false
local dragStart
local startPos

titleBar.InputBegan:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		dragging=true
		dragStart=input.Position
		startPos=main.Position
	end
end)

table.insert(connections,UIS.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
		local d=input.Position-dragStart
		main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
	end
end))

table.insert(connections,UIS.InputEnded:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		dragging=false
	end
end))

local minimized=false
minBtn.Activated:Connect(function()
	minimized=not minimized
	body.Visible=not minimized
	main.Size=minimized and UDim2.new(0,MAIN_W,0,28) or UDim2.new(0,MAIN_W,0,MAIN_H)
	minBtn.Text=minimized and "+" or "-"
end)

local function finalize()
	if not alive then return end
	alive=false
	if not render3d then
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
	end
	for _,c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	for root,c in pairs(watchConn) do
		pcall(function() c:Disconnect() end)
		watchConn[root]=nil
	end
	for _,i in ipairs(holder:GetChildren()) do
		local p=holdP[i]
		if p and p.Parent then
			pcall(function() i.Parent=p end)
		end
	end
	pcall(function() coverGui:Destroy() end)
	pcall(function() gui:Destroy() end)
	if env.ShinRobloxFPSClose==shutdown then env.ShinRobloxFPSClose=nil end
end

shutdown=function(sync)
	if closing then return end
	closing=true
	for k=#jobs,1,-1 do
		if jobs[k].kind=="scan" then table.remove(jobs,k) end
	end
	gui.Enabled=false
	if not render3d then
		render3d=true
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
		coverGui.Enabled=false
	end
	for _,f in ipairs(features) do
		if f.on then disableFeature(f) end
	end
	if sync then
		runJobs(os.clock(),math.huge)
		finalize()
	end
end

local frames=0
local last=os.clock()
local keepT=0

local function step(dt)
	if not alive then return end
	frames+=1
	local now=os.clock()
	if now-last>=0.5 then
		local fps=math.floor(frames/(now-last)+0.5)
		frames=0
		last=now
		titleLabel.Text="FPS "..fps
		if fps>=50 then
			titleLabel.TextColor3=C.green
		elseif fps>=30 then
			titleLabel.TextColor3=C.gold
		else
			titleLabel.TextColor3=Color3.fromRGB(255,90,90)
		end
		local jn=#jobs
		if jn>0 then
			statusLabel.Text="Đang xử lý nền ("..jn.." việc)..."
		else
			statusLabel.Text="Sẵn sàng. Bấm từng dòng để bật/tắt."
		end
	end
	keepT+=dt
	if keepT>=5 then
		keepT=0
		keepAll()
	end
	local budget=budgetFor(dt)
	if anyHandler then
		runQueue(os.clock(),budget*0.5)
	end
	runJobs(os.clock(),budget*0.5)
	if cullRadius>0 and render3d then
		cullStep(budget*0.5)
	end
	if closing and #jobs==0 then
		finalize()
	end
end

table.insert(connections,RunService.Heartbeat:Connect(step))

env.ShinRobloxFPSClose=shutdown

closeBtn.Activated:Connect(function()
	shutdown(false)
end)
