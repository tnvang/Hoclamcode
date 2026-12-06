local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TeamsService = game:GetService("Teams")
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")

if not RunService:IsClient() then
	warn("[AutoPlay] Script phải chạy phía client (LocalScript).")
	return
end

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait(0.1)
	LocalPlayer = Players.LocalPlayer
end

if type(_G.APA_Shutdown) == "function" then
	pcall(_G.APA_Shutdown)
end

local GUI_NAME = "APA_AutoPlayAnalyzer"

local App = {
	alive = true,
	running = false,
	runId = 0,
	scanning = false,
	scanned = false,
	scanStatus = "Chưa quét",
	state = "Dừng",
	connections = {},
	statConns = {},
	worldHooked = false,
	guiHooked = false,
	config = { combat = true, quest = true, farm = true, item = true, rescue = true, travel = true, gui = true, win = true, defense = true, readCode = true, fun = true, autoStart = true, antiAfk = true, click = true, guiClick = true },
	settings = { aggro = 160, defend = 25, farmRadius = 260, startRadius = 2500, promptRadius = 450 },
	logLines = {},
	logDirty = true,
	analysisText = "Chưa có dữ liệu. Nhấn Scan Game để phân tích môi trường hiện tại.",
	analysisDirty = false,
	learned = {},
	learnedSet = {},
	notified = {},
	gameInfo = nil,
	remotes = nil,
	guiButtons = nil,
	hazardCount = 0,
	kills = 0,
	collected = 0,
	deaths = 0,
	deathTimes = {},
	mode = "farm",
	caps = { farm = false, pvp = false, team = false, island = false, evidence = {} },
	rescued = 0,
	plan = "—",
	planAt = 0,
	note = "",
	noteUntil = 0,
	allowWater = false,
}

local UI = {}
local Profile = { type = "farm", win = 0, farm = 0, pvp = 0, evidence = {}, phase = "playing", phaseWhy = "", phaseAt = 0, btnAt = 0, playBtn = nil, lastDetect = 0, lastSummary = "" }
local Auto = { reachedNum = 0, done = {}, visited = {}, lastClear = os.clock(), stage = "climb", nRes = 0, knowledge = { modules = {}, enemies = {}, prices = {}, count = 0 }, stateText = "" }

local KW = {
	enemy = {"enemy","enemies","mob","monster","boss","zombie","bandit","hostile","creature","minion","dummy","slime","goblin","skeleton","orc","wolf","spider","demon","undead","beast","titan","raider","quái","quai","địch"},
	enemyAttr = {"enemy","hostile","aggro","xpreward","expreward","goldreward","coinreward","loot","damage","attack"},
	npc = {"npc","shop","merchant","vendor","quest","giver","villager","trader","guide","dealer","blacksmith","elder","seller"},
	start = {"gate","entrance","start","play","join","enter","queue","ready","begin","teleport","portal","elevator","matchmak","raid","dungeon","lobby","vào","bắt đầu","tham gia"},
	startExclude = {"player","display","playtime","restart"},
	quest = {"quest","mission","objective","nhiệm vụ","nhiem vu","bounty","contract","challenge","task"},
	claim = {"claim","complete","turn in","reward","finish","submit","redeem","nhận","hoàn thành"},
	collect = {"coin","gem","orb","drop","pickup","pick up","collect","chest","cash","money","token","crystal","loot","fruit","shard","diamond","gold","harvest","mine","chop","gather","nhặt","thu thập","rương","candy","treasure","collectible","collectable","pickable","scrap","mushroom","flower"},
	heal = {"potion","heal","medkit","bandage","food","apple","drink","health","elixir","bread","burger","soda","bloxy","thuốc","hồi"},
	buff = {"boost","buff","strength","shield","rage","powerup","power up","speed coil","tăng"},
	skill = {"skill","ability","spell","magic","fireball","blast","dash","nova","beam","kỹ năng"},
	weapon = {"sword","blade","katana","gun","pistol","rifle","bow","staff","axe","hammer","spear","dagger","knife","fist","punch","combat","weapon","scythe","club","mace","wand","saber","gauntlet","kiếm","súng"},
	ranged = {"gun","pistol","rifle","bow","wand","staff","launcher","shotgun","sniper","crossbow","blaster","súng","cung"},
	currency = {"coin","cash","money","gold","gem","diamond","token","bucks","credit","dollar","silver","tiền","vàng"},
	xp = {"xp","exp","experience","kinh nghiệm"},
	level = {"level","lvl","rank","prestige","rebirth","cấp"},
	progress = {"stage","wave","floor","round","world","zone","màn","tầng"},
	kills = {"kill","kos","defeat","eliminat"},
	upgrade = {"upgrade","rebirth","evolve","enhance","nâng cấp","forge"},
	shop = {"shop","buy","store","purchase","sell","mua","bán"},
	hazard = {"lava","magma","killbrick","killpart","kill","spike","acid","trap","void","poison","deadly","toxic","laser","sawblade","damage","hurt","danger","burn","flame","electric"},
	groundHazard = {"lava","magma","killbrick","killpart","kill","spike","acid","poison","deadly","toxic","laser","void"},
	killVerb = {"kill","defeat","slay","eliminate","destroy","hunt","beat","tiêu diệt","đánh","giết"},
	collectVerb = {"collect","gather","obtain","pick","mine","harvest","chop","thu thập","nhặt"},
	talkVerb = {"talk","speak","visit","return to","nói chuyện","gặp"},
	remoteCombat = {"attack","damage","hit","combat","skill","ability","punch","swing","shoot"},
	remoteQuest = {"quest","mission","claim","reward"},
	remoteEconomy = {"buy","sell","shop","purchase","upgrade","rebirth","equip","craft"},
	remoteStage = {"start","play","join","queue","teleport","stage","match","lobby"},
	revive = {"revive","rescue","resurrect","help up","get up","cứu","hồi sinh"},
	reviveTool = {"revive","defib","syringe","medic","rescue","cứu"},
	downed = {"downed","knocked","incapacitated","dying","bleedout","revivable","ngã"},
	travel = {"boat","ship","sail","raft","vehicle","jetski","canoe","ferry","dinghy","yacht","thuyền","tàu","bè"},
	travelItem = {"glider","hoverboard","jetpack","wings","grapple","gravity coil","speed coil","flight"},
	pvp = {"pvp","arena","duel","versus","deathmatch","ffa","1v1","bounty","battleground"},
	pvpBtn = {"pvp","duel","arena","versus","battle"},
	farmBtn = {"farm","pve","grind","adventure"},
	goalStrong = {"finish","victory","summit","goal","winpad","winpart","winbrick","winzone","win zone","endzone","end zone","trophy"},
	checkpoint = {"checkpoint","stage","level"},
	dataModule = {"config","data","stats","enemy","enemies","mob","item","items","shop","recipe","craft","wave","tower","weapon","vehicle","boat","build","structure","quest","zone","island","settings"},
	dataDeny = {"client","controller","ui","gui","input","camera","fx","effect","sound","anim","remote","network","signal","janitor","promise","maid","util","packages","cmdr","knit","rodux","roact","fusion"},
	defense = {"wave","defend","defense","turret","barricade","night","zombie","fort","campfire","hunger"},
	resource = {"tree","log","wood","rock","ore","stone","crystal","berry","bush"},
	trunk = {"trunk","wood","log","main","stump"},
	buildWord = {"build","place","upgrade","repair","fix","refuel","craft","cook","feed","fortify","construct"},
	buildTool = {"hammer","build","blueprint","wall","turret","trap","place"},
	chopTool = {"axe","pickaxe","saw","chop","hatchet","drill"},
	stateName = {"wave","night","round","phase","gamestate","state","stage","day","timer"},
	winText = {"survive","last one","last player","last standing","reach the","finish","escape","round","intermission","time left","players alive","winner","obby","race"},
	waitText = {"intermission","waiting for","players needed","starting in","next round","round starts","get ready","not enough players"},
	guiDeny = {"robux","r$","purchase","buy","premium","gamepass","game pass","battle pass","donate","gift","shop","store","sell","mua","bán","invite","report","leave","quit","exit","setting","music","sound","spectate","replay","emote","video"},
}

local STOP_WORDS = {}
for _, w in ipairs({"the","and","for","you","your","with","from","quest","quests","mission","missions","objective","task","kill","defeat","collect","gather","find","get","obtain","pick","mine","harvest","chop","slay","eliminate","destroy","hunt","beat","talk","speak","visit","return","reward","rewards","complete","completed","progress","daily","new","level","exp","claim","more","all","any","some","near","area"}) do
	STOP_WORDS[w] = true
end

local ACTIVITY_NAMES = { idle = "Chờ", combat = "Chiến đấu", farm = "Thu thập", quest = "Nhiệm vụ", start = "Vào màn", survival = "Sinh tồn", manual = "Ngoài Auto Play", rescue = "Cứu đồng đội", travel = "Sang đảo / di chuyển xa", pvp = "Đấu PvP", goal = "Chạy tới đích", explore = "Khám phá", build = "Xây/sửa công trình", gather = "Khai thác tài nguyên", ride = "Lái xe" }

local function track(c)
	App.connections[#App.connections + 1] = c
	return c
end

local function lower(s)
	if type(s) ~= "string" then
		return ""
	end
	return string.lower(s)
end

local function matchKW(text, list)
	local s = lower(text)
	if s == "" then
		return nil
	end
	for i = 1, #list do
		if string.find(s, list[i], 1, true) then
			return list[i]
		end
	end
	return nil
end

local function matchStart(text)
	local s = lower(text)
	for _, ex in ipairs(KW.startExclude) do
		s = string.gsub(s, ex, " ")
	end
	return matchKW(s, KW.start)
end

local function countTable(t)
	local n = 0
	for _ in pairs(t) do
		n = n + 1
	end
	return n
end

local function fmtNum(n)
	if type(n) ~= "number" then
		return tostring(n)
	end
	if n == math.floor(n) and math.abs(n) < 1e15 then
		return string.format("%d", n)
	end
	return string.format("%.2f", n)
end

local function stamp()
	local ok, s = pcall(function()
		return DateTime.now():FormatLocalTime("HH:mm:ss", "en-us")
	end)
	if ok and type(s) == "string" then
		return s
	end
	return string.format("%.0f", os.clock())
end

local lastLogMsg, lastLogTime = nil, 0
local function log(msg)
	msg = tostring(msg)
	local now = os.clock()
	if msg == lastLogMsg and now - lastLogTime < 5 then
		return
	end
	lastLogMsg, lastLogTime = msg, now
	table.insert(App.logLines, 1, stamp() .. "  " .. msg)
	while #App.logLines > 150 do
		table.remove(App.logLines)
	end
	App.logDirty = true
end

local function notifyOnce(key, msg)
	if App.notified[key] then
		return
	end
	App.notified[key] = true
	log(msg)
end

local function learn(msg)
	if App.learnedSet[msg] then
		return
	end
	App.learnedSet[msg] = true
	App.learned[#App.learned + 1] = msg
	App.analysisDirty = true
	log("Xác minh: " .. msg)
end

local function setState(s)
	App.state = s
end

local function ancestryText(inst, depth)
	local parts = {}
	local cur = inst and inst.Parent
	local n = 0
	while cur and cur ~= Workspace and cur ~= game and n < depth do
		parts[#parts + 1] = cur.Name
		cur = cur.Parent
		n = n + 1
	end
	return table.concat(parts, " ")
end

local function tagsText(inst)
	local ok, tags = pcall(function()
		return CollectionService:GetTags(inst)
	end)
	if ok and type(tags) == "table" then
		return table.concat(tags, " ")
	end
	return ""
end

local function attrNamesText(inst)
	local ok, a = pcall(function()
		return inst:GetAttributes()
	end)
	if not ok or type(a) ~= "table" then
		return ""
	end
	local t = {}
	for k in pairs(a) do
		t[#t + 1] = k
	end
	return table.concat(t, " ")
end

local function instPosition(inst)
	if not inst then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst.Position
	end
	if inst:IsA("Attachment") then
		return inst.WorldPosition
	end
	if inst:IsA("Model") then
		local ok, cf = pcall(function()
			return inst:GetPivot()
		end)
		if ok then
			return cf.Position
		end
	end
	return nil
end

local function promptPosition(prompt)
	local p = prompt.Parent
	local pos = instPosition(p)
	if pos then
		return pos
	end
	if p then
		local part = p:FindFirstAncestorWhichIsA("BasePart")
		if part then
			return part.Position
		end
		local model = p:FindFirstAncestorWhichIsA("Model")
		if model then
			return instPosition(model)
		end
	end
	return nil
end

local function inWorld(inst)
	return inst ~= nil and inst.Parent ~= nil and inst:IsDescendantOf(Workspace)
end

local function normName(s)
	return (string.gsub(lower(s), "[%d_%s%-%.]", ""))
end

local function stem(w)
	if #w > 4 and string.sub(w, -2) == "es" then
		return string.sub(w, 1, -3)
	end
	if #w > 3 and string.sub(w, -1) == "s" then
		return string.sub(w, 1, -2)
	end
	return w
end

local function nameMatches(name, words)
	local n = normName(name)
	if n == "" or not words then
		return false
	end
	for _, w in ipairs(words) do
		if #w >= 3 and (string.find(n, w, 1, true) or (#n >= 3 and string.find(w, n, 1, true))) then
			return true
		end
	end
	return false
end

local Char = { model = nil, humanoid = nil, root = nil }

local function refreshCharacter()
	local c = LocalPlayer.Character
	Char.model = c
	if c then
		Char.humanoid = c:FindFirstChildOfClass("Humanoid")
		Char.root = c:FindFirstChild("HumanoidRootPart") or (Char.humanoid and Char.humanoid.RootPart) or nil
	else
		Char.humanoid = nil
		Char.root = nil
	end
end

local function charAlive()
	refreshCharacter()
	return Char.humanoid ~= nil and Char.root ~= nil and Char.root.Parent ~= nil and Char.humanoid.Health > 0
end

local Registry = { humanoids = {}, prompts = {}, touch = {}, clicks = {}, dialogs = {}, tools = {}, spawns = {}, hazards = {}, seats = {}, goals = {}, resources = {} }

local function wipeRegistry()
	for k in pairs(Registry) do
		Registry[k] = {}
	end
end

local function classifyHumanoid(model)
	local ev = {}
	local k = matchKW(model.Name, KW.enemy)
	if k then
		ev[#ev + 1] = "tên chứa '" .. k .. "'"
	end
	k = matchKW(ancestryText(model, 3), KW.enemy)
	if k then
		ev[#ev + 1] = "thư mục cha chứa '" .. k .. "'"
	end
	k = matchKW(tagsText(model), KW.enemy)
	if k then
		ev[#ev + 1] = "tag chứa '" .. k .. "'"
	end
	k = matchKW(attrNamesText(model), KW.enemyAttr)
	if k then
		ev[#ev + 1] = "thuộc tính chứa '" .. k .. "'"
	end
	local interactive = model:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil or model:FindFirstChildWhichIsA("Dialog", true) ~= nil
	local npcKw = matchKW(model.Name .. " " .. ancestryText(model, 3), KW.npc)
	local class
	if #ev > 0 and not interactive and not npcKw then
		class = "enemy"
	elseif interactive or npcKw then
		class = "npc"
	else
		class = "unknown"
	end
	return class, ev, interactive
end

local function registerHumanoid(model, hum)
	if Players:GetPlayerFromCharacter(model) then
		return
	end
	if Char.model and model == Char.model then
		return
	end
	local class, ev, inter = classifyHumanoid(model)
	Registry.humanoids[model] = { model = model, humanoid = hum, name = model.Name, class = class, evidence = ev, interactive = inter, questTarget = false }
end

local function registerPrompt(prompt)
	local action, object = prompt.ActionText or "", prompt.ObjectText or ""
	local parentName = prompt.Parent and prompt.Parent.Name or ""
	local ctx = action .. " " .. object .. " " .. parentName .. " " .. ancestryText(prompt, 2)
	local kind
	if matchKW(action .. " " .. object, KW.revive) then
		kind = "revive"
	elseif matchKW(ctx, KW.claim) and matchKW(ctx, KW.quest) then
		kind = "claim"
	elseif matchKW(ctx, KW.quest) then
		kind = "quest"
	elseif matchKW(action .. " " .. object, KW.shop) or matchKW(ctx, KW.upgrade) then
		kind = "shop"
	elseif matchKW(ctx, KW.collect) then
		kind = "collect"
	elseif matchStart(ctx) then
		kind = "start"
	elseif matchKW(action, KW.claim) then
		kind = "claim"
	elseif matchKW(action, KW.talkVerb) then
		kind = "talk"
	else
		kind = "other"
	end
	Registry.prompts[prompt] = { prompt = prompt, action = action, object = object, parentName = parentName, kind = kind, fails = 0, ok = 0, questFails = 0 }
	local model = prompt:FindFirstAncestorOfClass("Model")
	if model and Registry.humanoids[model] then
		Registry.humanoids[model].class = "npc"
		Registry.humanoids[model].interactive = true
	end
end

local function registerTouch(part)
	if not part or not part:IsA("BasePart") then
		return
	end
	if Char.model and part:IsDescendantOf(Char.model) then
		return
	end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then
		return
	end
	local parentName = part.Parent and part.Parent.Name or ""
	local ctx = part.Name .. " " .. ancestryText(part, 2) .. " " .. tagsText(part)
	local kind
	if matchKW(ctx, KW.hazard) or matchKW(attrNamesText(part), {"damage","kill","deadly","lava","harm"}) then
		kind = "hazard"
	elseif matchKW(ctx, KW.collect) then
		kind = "collect"
	elseif matchStart(ctx) then
		kind = "start"
	else
		kind = "other"
	end
	Registry.touch[part] = { part = part, name = part.Name, ctxName = part.Name .. " " .. parentName, kind = kind, fails = 0 }
	if kind == "hazard" then
		Registry.hazards[part] = true
	end
end

local function registerTool(tool)
	local p = tool.Parent
	if not p or not tool:IsDescendantOf(Workspace) then
		return
	end
	if p:FindFirstChildOfClass("Humanoid") then
		return
	end
	local h = tool:FindFirstChild("Handle")
	if h and h:IsA("BasePart") then
		Registry.tools[tool] = { tool = tool, name = tool.Name, fails = 0 }
	end
end

local function processInstance(inst)
	local cn = inst.ClassName
	if cn == "Humanoid" then
		local m = inst.Parent
		if m and m:IsA("Model") then
			registerHumanoid(m, inst)
		end
	elseif cn == "ProximityPrompt" then
		registerPrompt(inst)
	elseif cn == "TouchTransmitter" then
		registerTouch(inst.Parent)
	elseif cn == "ClickDetector" then
		Registry.clicks[inst] = Auto.clickInfo(inst)
	elseif cn == "Dialog" then
		Registry.dialogs[inst] = { name = inst.Parent and inst.Parent.Name or "?" }
	elseif cn == "Tool" then
		registerTool(inst)
	elseif cn == "SpawnLocation" then
		Registry.spawns[inst] = true
		Auto.registerGoal(inst)
	elseif cn == "VehicleSeat" then
		Registry.seats[inst] = true
	elseif Auto.PART_CLASSES[cn] then
		Auto.registerGoal(inst)
	end
end

local function unregister(inst)
	Registry.prompts[inst] = nil
	Registry.touch[inst] = nil
	Registry.clicks[inst] = nil
	Registry.dialogs[inst] = nil
	Registry.tools[inst] = nil
	Registry.spawns[inst] = nil
	Registry.seats[inst] = nil
	Registry.goals[inst] = nil
	Registry.resources[inst] = nil
	Registry.hazards[inst] = nil
	Registry.humanoids[inst] = nil
end

local Brain = {
	task = nil,
	activity = "idle",
	actStart = os.clock(),
	activityTime = {},
	credit = nil,
	blocked = setmetatable({}, { __mode = "k" }),
	healCd = 0,
	buffCd = 0,
	healthLog = {},
	lastAdapt = os.clock(),
	errors = 0,
	idleSince = nil,
	nextChoose = 0,
	noRetreatUntil = 0,
	combatPauseUntil = 0,
	startCooldownUntil = 0,
}

local Strategy = { order = {"quest", "combat", "farm"}, notes = {}, built = false }

local Rewards = { last = {}, byActivity = {}, events = {}, total = {}, eventCount = 0 }
local Stats = { list = {} }
local lastStatLog = {}

local function statKind(name)
	local l = lower(name)
	if l == "xp" or string.find(l, "^xp") or string.find(l, "xp$") or matchKW(name, { "exp", "experience", "kinh nghiệm" }) then
		return "kinh nghiệm"
	end
	if matchKW(name, KW.level) then
		return "cấp độ"
	end
	if matchKW(name, KW.currency) then
		return "tiền tệ"
	end
	if matchKW(name, KW.progress) then
		return "tiến độ màn"
	end
	if matchKW(name, KW.kills) then
		return "số hạ gục"
	end
	return "khác"
end

local function readStat(e)
	if e.obj then
		if not e.obj.Parent then
			return nil
		end
		local v = e.obj.Value
		if type(v) == "number" then
			return v
		end
		if type(v) == "string" then
			return tonumber((string.gsub(v, "[,%s]", "")))
		end
		return nil
	end
	local v = LocalPlayer:GetAttribute(e.attr)
	if type(v) == "number" then
		return v
	end
	return nil
end

local function onStatChanged(e)
	local v = readStat(e)
	if not v then
		return
	end
	local old = Rewards.last[e.key]
	Rewards.last[e.key] = v
	if old == nil or v == old then
		return
	end
	local d = v - old
	local now = os.clock()
	local act
	if not App.running then
		act = "manual"
	elseif Brain.credit and now < Brain.credit.untilT then
		act = Brain.credit.act
	else
		act = Brain.activity
	end
	Rewards.byActivity[act] = Rewards.byActivity[act] or {}
	local b = Rewards.byActivity[act]
	b[e.name] = (b[e.name] or 0) + d
	Rewards.total[e.name] = (Rewards.total[e.name] or 0) + d
	if d > 0 then
		Rewards.events[act] = (Rewards.events[act] or 0) + 1
		Rewards.eventCount = Rewards.eventCount + 1
	end
	App.analysisDirty = true
	if App.running and (not lastStatLog[e.key] or now - lastStatLog[e.key] > 3) then
		lastStatLog[e.key] = now
		log(string.format("%s %s%s (%s)", e.name, d > 0 and "+" or "", fmtNum(d), ACTIVITY_NAMES[act] or act))
	end
	if d > 0 and e.kind == "cấp độ" then
		learn("Chỉ số '" .. e.name .. "' tăng trong khi " .. (ACTIVITY_NAMES[act] or act))
	end
end

local function collectStats()
	for _, c in ipairs(App.statConns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	App.statConns = {}
	Stats.list = {}
	local function addEntry(e)
		local v = readStat(e)
		if v == nil then
			return
		end
		e.kind = statKind(e.name)
		Stats.list[#Stats.list + 1] = e
		Rewards.last[e.key] = v
		local sig
		if e.obj then
			sig = e.obj.Changed
		else
			sig = LocalPlayer:GetAttributeChangedSignal(e.attr)
		end
		App.statConns[#App.statConns + 1] = sig:Connect(function()
			onStatChanged(e)
		end)
	end
	local ls = LocalPlayer:FindFirstChild("leaderstats")
	if ls then
		for _, v in ipairs(ls:GetChildren()) do
			if v:IsA("ValueBase") then
				addEntry({ key = "ls:" .. v.Name, name = v.Name, source = "leaderstats", obj = v })
			end
		end
	end
	for _, f in ipairs(LocalPlayer:GetChildren()) do
		if f ~= ls and (f:IsA("Folder") or f:IsA("Configuration")) then
			local n = 0
			for _, v in ipairs(f:GetChildren()) do
				if v:IsA("ValueBase") and n < 40 then
					n = n + 1
					addEntry({ key = f.Name .. ":" .. v.Name, name = v.Name, source = f.Name, obj = v })
				end
			end
		end
	end
	local okA, attrs = pcall(function()
		return LocalPlayer:GetAttributes()
	end)
	if okA and type(attrs) == "table" then
		for name, val in pairs(attrs) do
			if type(val) == "number" then
				addEntry({ key = "attr:" .. name, name = name, source = "Attribute", attr = name })
			end
		end
	end
end

local ToolStats = {}

local function getTools()
	local list = {}
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") then
				list[#list + 1] = t
			end
		end
	end
	if Char.model then
		for _, t in ipairs(Char.model:GetChildren()) do
			if t:IsA("Tool") then
				list[#list + 1] = t
			end
		end
	end
	return list
end

local function toolRole(tool)
	local ctx = tool.Name .. " " .. (tool.ToolTip or "") .. " " .. attrNamesText(tool)
	if matchKW(ctx, KW.heal) then
		return "heal"
	end
	if matchKW(ctx, KW.buff) then
		return "buff"
	end
	if matchKW(ctx, KW.skill) then
		return "skill"
	end
	if matchKW(ctx, KW.weapon) then
		return "weapon"
	end
	return "unknown"
end

local ROLE_NAMES = { heal = "hồi máu", buff = "tăng cường", skill = "kỹ năng", weapon = "vũ khí", unknown = "chưa rõ" }

local function toolStat(tool)
	local s = ToolStats[tool.Name]
	if not s then
		local role = toolRole(tool)
		local ranged = matchKW(tool.Name .. " " .. (tool.ToolTip or ""), KW.ranged) ~= nil
		s = { name = tool.Name, role = role, ranged = ranged, range = ranged and 35 or 7, cooldown = role == "skill" and 6 or 0.45, uses = 0, hits = 0, fails = 0, ineffective = false, readyAt = 0 }
		ToolStats[tool.Name] = s
	end
	return s
end

local function pickWeapon()
	local best, bestScore
	for _, tool in ipairs(getTools()) do
		local s = toolStat(tool)
		if not s.ineffective and (s.role == "weapon" or s.role == "unknown") then
			local score = s.hits * 10 + (s.role == "weapon" and 5 or 0) - s.fails * 3
			if tool.Parent == Char.model then
				score = score + 1
			end
			if not bestScore or score > bestScore then
				best, bestScore = tool, score
			end
		end
	end
	return best
end

local function pickByRole(role)
	for _, tool in ipairs(getTools()) do
		local s = toolStat(tool)
		if s.role == role and not s.ineffective then
			return tool
		end
	end
	return nil
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
pcall(function()
	rayParams.RespectCanCollide = true
end)

local function hasLOS(from, to, ignore)
	local list = {}
	if Char.model then
		list[#list + 1] = Char.model
	end
	if ignore then
		list[#list + 1] = ignore
	end
	rayParams.FilterDescendantsInstances = list
	local r = Workspace:Raycast(from, to - from, rayParams)
	if not r then
		return true
	end
	return (r.Position - to).Magnitude < 2
end

local SafeCache = {}
local BadSpots = {}
local SAFE_CELL = 6

local function moverNote(s)
	App.note = s
	App.noteUntil = os.clock() + 4
end

local function cellKey(pos)
	return math.floor(pos.X / SAFE_CELL) .. "," .. math.floor(pos.Y / 8) .. "," .. math.floor(pos.Z / SAFE_CELL)
end

local function markBadSpot(pos, secs)
	local cx, cz = math.floor(pos.X / SAFE_CELL), math.floor(pos.Z / SAFE_CELL)
	local untilT = os.clock() + (secs or 900)
	for dx = -1, 1 do
		for dz = -1, 1 do
			BadSpots[(cx + dx) .. "," .. (cz + dz)] = untilT
		end
	end
	SafeCache = {}
end

local function inBadSpot(pos)
	local k = math.floor(pos.X / SAFE_CELL) .. "," .. math.floor(pos.Z / SAFE_CELL)
	local u = BadSpots[k]
	if u and u > os.clock() then
		return true
	end
	return false
end

local function hazardBox(pos)
	local n = 0
	for hz in pairs(Registry.hazards) do
		if hz.Parent then
			n = n + 1
			if n > 800 then
				break
			end
			local hp = hz.Position
			local reach = hz.Size.Magnitude * 0.5 + 8
			if math.abs(hp.X - pos.X) < reach and math.abs(hp.Y - pos.Y) < reach and math.abs(hp.Z - pos.Z) < reach then
				local rel = hz.CFrame:PointToObjectSpace(pos)
				local h = hz.Size * 0.5
				if math.abs(rel.X) < h.X + 3 and math.abs(rel.Y) < h.Y + 6 and math.abs(rel.Z) < h.Z + 3 then
					return true
				end
			end
		end
	end
	return false
end

local lavaMat = nil
pcall(function()
	lavaMat = Enum.Material.CrackedLava
end)

local function isUnsafePoint(pos)
	if not pos then
		return false
	end
	local key = cellKey(pos)
	local now = os.clock()
	local c = SafeCache[key]
	if c and now - c.t < 3 then
		return c.bad, c.why
	end
	local bad, why = false, nil
	if inBadSpot(pos) then
		bad, why = true, "vùng từng làm mất máu"
	elseif hazardBox(pos) then
		bad, why = true, "vùng nguy hiểm (kill/lava/bẫy)"
	else
		rayParams.FilterDescendantsInstances = Char.model and { Char.model } or {}
		local r = Workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -300, 0), rayParams)
		if not r then
			r = Workspace:Raycast(pos + Vector3.new(0, 60, 0), Vector3.new(0, -500, 0), rayParams)
		end
		if not r then
			bad, why = true, "hố/vực không có nền"
		else
			local inst = r.Instance
			if r.Position.Y < Workspace.FallenPartsDestroyHeight + 15 then
				bad, why = true, "độ cao rơi vực"
			elseif inst ~= Workspace.Terrain and inst:IsA("BasePart") and (Registry.hazards[inst] or matchKW(inst.Name, KW.groundHazard) or (lavaMat and inst.Material == lavaMat)) then
				bad, why = true, "nền là vật nguy hiểm (" .. inst.Name .. ")"
			elseif r.Material == Enum.Material.Water and not App.allowWater then
				bad, why = true, "nước sâu"
			end
		end
	end
	SafeCache[key] = { t = now, bad = bad, why = why }
	return bad, why
end

Auto.gapRay = RaycastParams.new()
Auto.gapRay.FilterType = Enum.RaycastFilterType.Exclude
pcall(function()
	Auto.gapRay.RespectCanCollide = true
end)

function Auto.groundAt(pos, topY, botY)
	local rp = Auto.gapRay
	rp.FilterDescendantsInstances = Char.model and { Char.model } or {}
	local r = Workspace:Raycast(Vector3.new(pos.X, topY, pos.Z), Vector3.new(0, botY - topY, 0), rp)
	if not r then
		return nil
	end
	local inst = r.Instance
	if inst ~= Workspace.Terrain and inst:IsA("BasePart") and (Registry.hazards[inst] or matchKW(inst.Name, KW.groundHazard) or (lavaMat and inst.Material == lavaMat)) then
		return nil, true
	end
	return r.Position
end

Auto.gcache = {}
Auto.gcacheN = 0

function Auto.groundMemo(p, curY)
	local now = os.clock()
	local key = math.floor(p.X / 2) .. "," .. math.floor(p.Z / 2) .. "," .. math.floor(curY / 4)
	local c = Auto.gcache[key]
	if c and now - c.t < 0.3 then
		return c.g or nil
	end
	local g = Auto.groundAt(p, curY + 4, curY - 10)
	if Auto.gcacheN > 800 then
		Auto.gcache = {}
		Auto.gcacheN = 0
	end
	Auto.gcacheN = Auto.gcacheN + 1
	Auto.gcache[key] = { t = now, g = g or false }
	return g
end

local function lineSafe(from, to)
	local d = to - from
	local len = Vector3.new(d.X, 0, d.Z).Magnitude
	local n = math.clamp(math.ceil(len / 2.5), 1, 40)
	local curY = from.Y - 3
	for i = 1, n do
		local p = from + d * (i / n)
		if isUnsafePoint(p) then
			return false
		end
		local g = Auto.groundMemo(p, curY)
		if not g then
			return false
		end
		curY = g.Y
	end
	return true
end

local PATH_VARIANTS = {
	{ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 },
	{ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4 },
	{ AgentRadius = 3.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 8 },
	{ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 4 },
}

local Mover = { goal = nil, waypoints = nil, idx = 1, lastCompute = 0, lastMoveCmd = 0, checkPos = nil, checkTime = 0, stuck = 0, noPath = 0, variant = 1, via = nil, viaUntil = 0, unsafeTries = 0, reason = "", conn = nil, goalBad = false, goalWhy = nil, noPathGoal = nil, noPathAt = 0 }

function Mover.reset()
	Mover.goal = nil
	Mover.waypoints = nil
	Mover.idx = 1
	Mover.stuck = 0
	Mover.noPath = 0
	Mover.variant = 1
	Mover.via = nil
	Mover.unsafeTries = 0
	if Mover.conn then
		pcall(function()
			Mover.conn:Disconnect()
		end)
		Mover.conn = nil
	end
end

function Mover.stop()
	local hadGoal = Mover.goal ~= nil
	Mover.reset()
	if hadGoal and Char.humanoid and Char.root and Char.humanoid.Parent then
		Char.humanoid:MoveTo(Char.root.Position)
	end
end

local function pickDetour(pos, goal, spread)
	local dir = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
	if dir.Magnitude < 0.5 then
		dir = Vector3.new(0, 0, -1)
	end
	dir = dir.Unit
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local sgn = math.random() < 0.5 and 1 or -1
	local cands = {
		pos + side * spread * sgn + dir * 3,
		pos - side * spread * sgn + dir * 3,
		pos - dir * spread + side * sgn * (spread * 0.5),
	}
	for _, c in ipairs(cands) do
		if not isUnsafePoint(c) then
			return c
		end
	end
	return nil
end

function Mover.step(goal, stopDist, ignore)
	local hum, root = Char.humanoid, Char.root
	if not hum or not root then
		Mover.reason = "không có nhân vật"
		return "failed"
	end
	local now = os.clock()
	local pos = root.Position
	local flat = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z).Magnitude
	if flat <= stopDist and math.abs(goal.Y - pos.Y) < 12 then
		if Mover.goal then
			hum:MoveTo(pos)
		end
		Mover.reset()
		return "arrived"
	end
	if not Mover.goal then
		Mover.goal = goal
		Mover.waypoints = nil
		Mover.checkPos = pos
		Mover.checkTime = now
		Mover.stuck = 0
		Mover.noPath = 0
		Mover.variant = 1
		Mover.via = nil
		Mover.unsafeTries = 0
		Mover.goalBad, Mover.goalWhy = isUnsafePoint(goal)
	elseif (Mover.goal - goal).Magnitude > 6 then
		Mover.goal = goal
		Mover.waypoints = nil
		Mover.via = nil
		Mover.goalBad, Mover.goalWhy = isUnsafePoint(goal)
	end
	if Mover.goalBad then
		Mover.reason = "đích nguy hiểm: " .. tostring(Mover.goalWhy)
		log("Không di chuyển tới mục tiêu - " .. Mover.reason)
		Mover.reset()
		hum:MoveTo(pos)
		return "failed"
	end

	if now - Mover.checkTime > 1.4 then
		if (pos - Mover.checkPos).Magnitude < 1.5 then
			Mover.stuck = Mover.stuck + 1
			Mover.waypoints = nil
			if Mover.stuck == 1 then
				hum.Jump = true
				moverNote("Bị chặn → nhảy qua vật cản")
			elseif Mover.stuck == 2 then
				local d = pickDetour(pos, goal, 10)
				if d then
					Mover.via = d
					Mover.viaUntil = now + 6
					moverNote("Bị chặn → đi vòng sang bên")
				end
				hum.Jump = true
			elseif Mover.stuck == 3 then
				Mover.variant = (Mover.variant % #PATH_VARIANTS) + 1
				local d = pickDetour(pos, goal, 18)
				if d then
					Mover.via = d
					Mover.viaUntil = now + 8
				end
				moverNote("Bị chặn → đổi lối đi khác")
			elseif Mover.stuck >= 5 then
				Mover.reason = "kẹt, không có lối thoát"
				Mover.reset()
				hum:MoveTo(pos)
				return "failed"
			else
				hum.Jump = true
				Mover.variant = (Mover.variant % #PATH_VARIANTS) + 1
			end
		elseif Mover.stuck > 0 then
			Mover.stuck = Mover.stuck - 1
		end
		Mover.checkPos = pos
		Mover.checkTime = now
	end
	local target = goal
	if Mover.via then
		local vd = Vector3.new(Mover.via.X - pos.X, 0, Mover.via.Z - pos.Z).Magnitude
		if vd < 4 or now > Mover.viaUntil then
			Mover.via = nil
			Mover.waypoints = nil
		else
			target = Mover.via
		end
	end
	local dist = (target - pos).Magnitude
	if dist < 90 and Mover.stuck == 0 and hasLOS(pos, target, ignore) and lineSafe(pos, target) then
		Mover.waypoints = nil
		if now - Mover.lastMoveCmd > 0.15 then
			hum:MoveTo(target)
			Mover.lastMoveCmd = now
		end
		return "moving"
	end
	if not Mover.waypoints and now - Mover.lastCompute > 0.5 then
		Mover.lastCompute = now
		local path = PathfindingService:CreatePath(PATH_VARIANTS[Mover.variant])
		local ok = pcall(function()
			path:ComputeAsync(pos, target)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			local wps = path:GetWaypoints()
			local badAt
			for i = 2, #wps do
				if isUnsafePoint(wps[i].Position) then
					badAt = i
					break
				end
			end
			if badAt then
				Mover.unsafeTries = Mover.unsafeTries + 1
				moverNote("Đường đi qua vùng nguy hiểm → tìm lối khác")
				Mover.variant = (Mover.variant % #PATH_VARIANTS) + 1
				if Mover.unsafeTries >= 4 then
					Mover.reason = "mọi đường đều qua vùng nguy hiểm"
					log("Bỏ mục tiêu - " .. Mover.reason)
					Mover.reset()
					hum:MoveTo(pos)
					return "failed"
				end
				if Mover.unsafeTries == 2 then
					local d = pickDetour(pos, target, 20)
					if d then
						Mover.via = d
						Mover.viaUntil = now + 8
					end
				end
				return "moving"
			end
			Mover.waypoints = wps
			Mover.idx = 2
			Mover.noPath = 0
			Mover.unsafeTries = 0
			if Mover.conn then
				pcall(function()
					Mover.conn:Disconnect()
				end)
			end
			Mover.conn = path.Blocked:Connect(function(i)
				if i >= Mover.idx then
					Mover.waypoints = nil
					moverNote("Đường bị chặn → tính lại lối đi")
				end
			end)
		else
			Mover.noPath = Mover.noPath + 1
			Mover.variant = (Mover.variant % #PATH_VARIANTS) + 1
			if Mover.noPath == 2 then
				local d = pickDetour(pos, target, 14)
				if d then
					Mover.via = d
					Mover.viaUntil = now + 6
					moverNote("Không có đường → thử đi vòng")
				end
			end
			if Mover.noPath >= 5 then
				Mover.reason = "không có đường đi (bị ngăn bởi nước/vực/tường)"
				Mover.noPathGoal = goal
				Mover.noPathAt = now
				Mover.reset()
				return "failed"
			end
			if lineSafe(pos, target) then
				hum:MoveTo(target)
			else
				hum:MoveTo(pos)
			end
			Mover.lastMoveCmd = now
			return "moving"
		end
	end
	if Mover.waypoints then
		local wps = Mover.waypoints
		local wp = wps[Mover.idx]
		if not wp then
			Mover.waypoints = nil
			return "moving"
		end
		local function flatD(p)
			return Vector3.new(p.X - pos.X, 0, p.Z - pos.Z).Magnitude
		end
		if flatD(wp.Position) < 3.2 then
			Mover.idx = Mover.idx + 1
			wp = wps[Mover.idx]
			if not wp then
				Mover.waypoints = nil
				return "moving"
			end
		end

		local aim = wp.Position
		local last = math.min(#wps, Mover.idx + 5)
		for j = Mover.idx + 1, last do
			local w = wps[j]
			if w.Action == Enum.PathWaypointAction.Jump then
				break
			end
			if flatD(w.Position) > 20 or math.abs(w.Position.Y - pos.Y) > 2.5 then
				break
			end
			if hasLOS(pos + Vector3.new(0, 0.5, 0), w.Position + Vector3.new(0, 0.5, 0), ignore) and lineSafe(pos, w.Position) then
				aim = w.Position
				Mover.idx = j
				wp = w
			else
				break
			end
		end

		if wp.Action == Enum.PathWaypointAction.Jump and flatD(wp.Position) < 2.2 then
			hum.Jump = true
		end

		if now - (Mover.lastHop or 0) > 0.6 then
			local dir = Vector3.new(aim.X - pos.X, 0, aim.Z - pos.Z)
			if dir.Magnitude > 0.5 then
				dir = dir.Unit
				rayParams.FilterDescendantsInstances = Char.model and { Char.model } or {}
				local low = Workspace:Raycast(pos + Vector3.new(0, -1.6, 0), dir * 2.8, rayParams)
				if low then
					local high = Workspace:Raycast(pos + Vector3.new(0, 2.2, 0), dir * 2.8, rayParams)
					if not high then
						hum.Jump = true
						Mover.lastHop = now
					end
				end
			end
		end

		if App.mode ~= "win" and flatD(aim) > 8 then
			if now - (Mover.driftAt or 0) > 1.2 then
				Mover.driftAt = now
				Mover.drift = (math.random() - 0.5) * 1.6
			end
			local dv = Vector3.new(aim.X - pos.X, 0, aim.Z - pos.Z)
			if dv.Magnitude > 0.5 and Mover.drift then
				dv = dv.Unit
				aim = aim + Vector3.new(-dv.Z, 0, dv.X) * Mover.drift
			end
		end
		if now - Mover.lastMoveCmd > 0.12 then
			hum:MoveTo(aim)
			Mover.lastMoveCmd = now
		end
	end
	return "moving"
end

local PromptConfirm = setmetatable({}, { __mode = "k" })

local function triggerPrompt(info)
	local p = info.prompt
	if not inWorld(p) or not p.Enabled then
		return false, "không khả dụng"
	end
	local t0 = os.clock()
	local ev0 = Rewards.eventCount
	local ok, err = pcall(function()
		p:InputHoldBegin()
		local hold = p.HoldDuration
		if hold > 0 then
			task.wait(hold + 0.15)
		else
			task.wait(0.05)
		end
		p:InputHoldEnd()
	end)
	if not ok then
		return false, "lỗi khi kích hoạt: " .. tostring(err)
	end
	local function confirmed(secs)
		local deadline = os.clock() + secs
		while os.clock() < deadline do
			if PromptConfirm[p] and PromptConfirm[p] >= t0 then
				return true, "Triggered"
			end
			if Rewards.eventCount > ev0 then
				return true, "chỉ số thay đổi"
			end
			if not p.Parent or not p.Enabled then
				return true, "prompt thay đổi trạng thái"
			end
			task.wait(0.1)
		end
		return false
	end
	local okC, whyC = confirmed(1.5)
	if okC then
		return true, whyC
	end
	if type(fireproximityprompt) == "function" then
		pcall(fireproximityprompt, p)
		okC, whyC = confirmed(1.2)
		if okC then
			return true, whyC
		end
	end
	return false, "không có xác nhận phản hồi (Triggered/chỉ số/trạng thái prompt)"
end

local function guiVisible(obj)
	local cur = obj
	while cur and not cur:IsA("LayerCollector") do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	if not cur then
		return false
	end
	return cur.Enabled
end

local function textOf(obj)
	local ok, t = pcall(function()
		return obj.ContentText
	end)
	if ok and type(t) == "string" then
		return t
	end
	return obj.Text
end

local function siblingText(parent)
	local parts = {}
	local n = 0
	for _, c in ipairs(parent:GetChildren()) do
		if (c:IsA("TextLabel") or c:IsA("TextButton")) and n < 8 then
			local t = textOf(c)
			if t ~= "" then
				n = n + 1
				parts[#parts + 1] = t
			end
		end
	end
	return table.concat(parts, " | ")
end

local Quest = { textObjs = setmetatable({}, { __mode = "k" }), lines = {}, current = nil, lastRead = 0, cache = {}, claimTries = {}, ignored = {}, lastSummary = "" }

local function deriveQuestTarget(ctx)
	local cached = Quest.cache[ctx]
	local now = os.clock()
	if cached and now - cached.t < 15 then
		return cached.v
	end
	local words = {}
	for w in string.gmatch(lower(ctx), "%a+") do
		if #w >= 3 and not STOP_WORDS[w] then
			words[#words + 1] = stem(w)
		end
	end
	local result = nil
	if #words > 0 then
		local enemyHit, collectHit, npcHit = false, false, false
		for model, info in pairs(Registry.humanoids) do
			if model.Parent and nameMatches(info.name, words) then
				if info.class == "npc" then
					npcHit = true
				else
					enemyHit = true
				end
			end
		end
		for part, info in pairs(Registry.touch) do
			if info.kind ~= "hazard" and part.Parent and nameMatches(info.ctxName, words) then
				collectHit = true
				break
			end
		end
		if not collectHit then
			for prompt, info in pairs(Registry.prompts) do
				if prompt.Parent and info.kind == "collect" and nameMatches(info.object .. " " .. info.parentName, words) then
					collectHit = true
					break
				end
			end
		end
		if not collectHit then
			for tool, info in pairs(Registry.tools) do
				if tool.Parent and nameMatches(info.name, words) then
					collectHit = true
					break
				end
			end
		end
		local kill = matchKW(ctx, KW.killVerb)
		local col = matchKW(ctx, KW.collectVerb)
		local talk = matchKW(ctx, KW.talkVerb)
		local kind
		if kill and enemyHit then
			kind = "combat"
		elseif col and collectHit then
			kind = "farm"
		elseif talk and npcHit then
			kind = "talk"
		elseif enemyHit then
			kind = "combat"
		elseif collectHit then
			kind = "farm"
		elseif npcHit then
			kind = "talk"
		end
		if kind then
			result = { kind = kind, words = words }
		end
	end
	Quest.cache[ctx] = { t = now, v = result }
	return result
end

function Quest.update(force)
	local now = os.clock()
	if not force and now - Quest.lastRead < 2 then
		return
	end
	Quest.lastRead = now
	local lines = {}
	local seen = {}
	for obj in pairs(Quest.textObjs) do
		if not obj.Parent then
			Quest.textObjs[obj] = nil
		else
			local text = textOf(obj)
			if #text > 0 and #text < 220 then
				local c = string.match(text, "(%d+)%s*/%s*%d+")
				local verb = matchKW(text, KW.killVerb) or matchKW(text, KW.collectVerb) or matchKW(text, KW.talkVerb)
				if c or verb then
					local parent = obj.Parent
					if not seen[parent] and matchKW(text .. " " .. ancestryText(obj, 6), KW.quest) and guiVisible(obj) then
						seen[parent] = true
						local ctx = siblingText(parent)
						if ctx == "" then
							ctx = text
						end
						local cur, mx = string.match(ctx, "(%d+)%s*/%s*(%d+)")
						cur, mx = tonumber(cur), tonumber(mx)
						lines[#lines + 1] = { text = ctx, cur = cur, max = mx, complete = (cur and mx and mx > 0 and cur >= mx) or false, target = deriveQuestTarget(ctx) }
					end
				end
			end
		end
		if #lines >= 8 then
			break
		end
	end
	Quest.lines = lines
	local current = nil
	for _, l in ipairs(lines) do
		if not l.complete and l.target and not Quest.ignored[l.text] then
			current = l
			break
		end
	end
	Quest.current = current
	local summary = current and current.text or ""
	if summary ~= Quest.lastSummary then
		Quest.lastSummary = summary
		if current then
			local kindName = ({ combat = "chiến đấu", farm = "thu thập", talk = "gặp NPC" })[current.target.kind] or current.target.kind
			log("Nhiệm vụ hiện tại: " .. string.sub(current.text, 1, 90) .. " → " .. kindName)
		end
	end
end

function Quest.filter(kind)
	local c = Quest.current
	if App.config.quest and c and c.target and c.target.kind == kind then
		return c.target.words
	end
	return nil
end

function Quest.firstComplete()
	for _, l in ipairs(Quest.lines) do
		if l.complete and not Quest.ignored[l.text] then
			return l
		end
	end
	return nil
end

local function isTextObj(o)
	return o:IsA("TextLabel") or o:IsA("TextButton")
end

local function scanTextObjects()
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	for _, o in ipairs(pg:GetDescendants()) do
		if isTextObj(o) and not (UI.gui and o:IsDescendantOf(UI.gui)) then
			Quest.textObjs[o] = true
		end
	end
	if not App.guiHooked then
		App.guiHooked = true
		track(pg.DescendantAdded:Connect(function(o)
			if isTextObj(o) and not (UI.gui and o:IsDescendantOf(UI.gui)) then
				Quest.textObjs[o] = true
			end
		end))
	end
end

local function isBlocked(inst)
	local u = Brain.blocked[inst]
	return u ~= nil and u > os.clock()
end

local function block(inst, secs)
	if inst then
		Brain.blocked[inst] = os.clock() + secs
	end
end

local function enemyRoot(info)
	local m = info.model
	return m:FindFirstChild("HumanoidRootPart") or info.humanoid.RootPart or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
end

local function countEnemies()
	local n = 0
	for model, info in pairs(Registry.humanoids) do
		if model.Parent and (info.class == "enemy" or info.questTarget) and info.humanoid.Health > 0 then
			n = n + 1
		end
	end
	return n
end

local function findEnemy(words, radius)
	if not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local best, bestD
	for model, info in pairs(Registry.humanoids) do
		local h = info.humanoid
		if model.Parent and h.Parent == model and h.Health > 0 and not isBlocked(model) then
			local eligible
			if words then
				eligible = info.class ~= "npc" and nameMatches(info.name, words)
			else
				eligible = info.class == "enemy" or info.questTarget
			end
			if eligible and not Players:GetPlayerFromCharacter(model) then
				local r = enemyRoot(info)
				if r then
					local d = (r.Position - pos).Magnitude
					if d <= radius and (not bestD or d < bestD) and not isUnsafePoint(r.Position) and not Auto.tooDangerous(info) then
						best, bestD = info, d
					end
				end
			end
		end
	end
	if best and words and not best.questTarget then
		best.questTarget = true
		learn("'" .. best.name .. "' được nhắc tên trong nhiệm vụ → xem là mục tiêu chiến đấu")
	end
	return best, bestD
end

local function nearHazard(pos)
	if App.hazardCount == 0 or App.hazardCount > 400 then
		return false
	end
	for hz in pairs(Registry.hazards) do
		if hz.Parent and (hz.Position - pos).Magnitude < (hz.Size.Magnitude * 0.5 + 4) then
			return true
		end
	end
	return false
end

local function findCollectible(words)
	if not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local R = App.settings.farmRadius
	local best, bestScore, bestType
	local function consider(kind, info, p, nameText)
		local d = (p - pos).Magnitude
		if d > R then
			return
		end
		if isUnsafePoint(p) then
			return
		end
		local score = d
		if words and nameMatches(nameText, words) then
			score = score - 10000
		end
		if not bestScore or score < bestScore then
			best, bestScore, bestType = info, score, kind
		end
	end
	for part, info in pairs(Registry.touch) do
		if info.kind == "collect" and part.Parent and part.CanTouch and part.Transparency < 0.95 and not isBlocked(part) and (part.Position - pos).Magnitude <= R and not nearHazard(part.Position) then
			consider("touch", info, part.Position, info.ctxName)
		end
	end
	for prompt, info in pairs(Registry.prompts) do
		if info.kind == "collect" and prompt.Parent and prompt.Enabled and not isBlocked(prompt) then
			local p = promptPosition(prompt)
			if p then
				consider("prompt", info, p, info.object .. " " .. info.action .. " " .. info.parentName)
			end
		end
	end
	for tool, info in pairs(Registry.tools) do
		local tp = tool.Parent
		if tp and tool:IsDescendantOf(Workspace) and not tp:FindFirstChildOfClass("Humanoid") and not isBlocked(tool) then
			local h = tool:FindFirstChild("Handle")
			if h and h:IsA("BasePart") then
				consider("tool", info, h.Position, info.name)
			end
		end
	end
	if App.config.click and Auto.clickFnGet() then
		for det, info in pairs(Registry.clicks) do
			if (info.kind == "collect" or info.kind == "claim") and det.Parent and det.MaxActivationDistance > 0 and not isBlocked(det) then
				local cp = Auto.clickPos(info)
				if cp then
					consider("click", info, cp, info.ctx)
				end
			end
		end
	end
	return best, bestType
end

local function findPrompt(kinds, words, radius)
	if not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local best, bestScore
	for prompt, info in pairs(Registry.prompts) do
		if kinds[info.kind] and prompt.Parent and prompt.Enabled and not isBlocked(prompt) then
			local p = promptPosition(prompt)
			if p then
				local d = (p - pos).Magnitude
				if d <= radius and not isUnsafePoint(p) then
					local score = d
					if words and nameMatches(info.object .. " " .. info.parentName .. " " .. ancestryText(prompt, 2), words) then
						score = score - 10000
					end
					if not bestScore or score < bestScore then
						best, bestScore = info, score
					end
				end
			end
		end
	end
	return best
end

local function findStarter()
	if not Char.root or os.clock() < Brain.startCooldownUntil then
		return nil
	end
	local pos = Char.root.Position
	local R = App.settings.startRadius
	local best, bestD, bestType
	for prompt, info in pairs(Registry.prompts) do
		if info.kind == "start" and prompt.Parent and prompt.Enabled and not isBlocked(prompt) then
			local p = promptPosition(prompt)
			if p then
				local d = (p - pos).Magnitude
				if d <= R and (not bestD or d < bestD) then
					best, bestD, bestType = info, d, "prompt"
				end
			end
		end
	end
	for part, info in pairs(Registry.touch) do
		if info.kind == "start" and part.Parent and part.CanTouch and not isBlocked(part) then
			local d = (part.Position - pos).Magnitude
			if d <= R and (not bestD or d < bestD) then
				best, bestD, bestType = info, d, "touch"
			end
		end
	end
	if App.config.click and Auto.clickFnGet() then
		for det, info in pairs(Registry.clicks) do
			if info.kind == "start" and det.Parent and det.MaxActivationDistance > 0 and not isBlocked(det) then
				local cp = Auto.clickPos(info)
				if cp then
					local d = (cp - pos).Magnitude
					if d <= R and (not bestD or d < bestD) then
						best, bestD, bestType = info, d, "touch"
					end
				end
			end
		end
	end
	return best, bestType
end

local function setActivity(a)
	local now = os.clock()
	local prev = Brain.activity
	Brain.activityTime[prev] = (Brain.activityTime[prev] or 0) + (now - Brain.actStart)
	Brain.activity = a
	Brain.actStart = now
end

local function startTask(t)
	t.started = os.clock()
	t.conns = {}
	Brain.task = t
	Brain.idleSince = nil
	setActivity(t.activity)
end

local function endTask(reason)
	local t = Brain.task
	if not t then
		return
	end
	if t.seat then
		pcall(function()
			t.seat.Throttle = 0
			t.seat.Steer = 0
			t.seat.ThrottleFloat = 0
			t.seat.SteerFloat = 0
		end)
	end
	if t.autoRot and Char.humanoid then
		pcall(function()
			Char.humanoid.AutoRotate = true
		end)
	end
	for _, c in ipairs(t.conns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	Brain.credit = { act = t.activity, untilT = os.clock() + 2.5 }
	Brain.task = nil
	Mover.reset()
	setActivity("idle")
	t.endReason = reason
end

local function taskModule(t)
	if not t then
		return nil
	end
	if t.kind == "combat" then
		return "combat"
	end
	if t.kind == "click" then
		return "click"
	end
	if t.kind == "goal" then
		return "win"
	end
	if t.kind == "ride" then
		return "travel"
	end
	if t.kind == "gather" or t.purpose == "build" then
		return "defense"
	end
	if t.kind == "rescue" or t.purpose == "revive" then
		return "rescue"
	end
	if t.kind == "travel" or t.purpose == "buy" then
		return "travel"
	end
	if t.purpose == "collect" then
		return "farm"
	end
	if t.purpose == "quest" or t.purpose == "claim" or t.purpose == "talk" then
		return "quest"
	end
	return nil
end

local function face(pos)
	local root = Char.root
	local flat = Vector3.new(pos.X, root.Position.Y, pos.Z)
	if (flat - root.Position).Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, flat)
	end
end

local function recordHealth()
	local h = Char.humanoid
	local now = os.clock()
	local hl = Brain.healthLog
	hl[#hl + 1] = { now, h.Health }
	while #hl > 0 and now - hl[1][1] > 2.5 do
		table.remove(hl, 1)
	end
end

local function recentLoss()
	local h = Char.humanoid
	local maxv = h.Health
	for _, e in ipairs(Brain.healthLog) do
		if e[2] > maxv then
			maxv = e[2]
		end
	end
	return (maxv - h.Health) / math.max(h.MaxHealth, 1)
end

local function useHeal(tool)
	local hum = Char.humanoid
	local before = hum.Health
	local s = toolStat(tool)
	Brain.healCd = os.clock() + 4
	setState("Dùng vật phẩm: " .. tool.Name)
	local ok = pcall(function()
		if tool.Parent ~= Char.model then
			hum:EquipTool(tool)
			task.wait(0.15)
		end
		tool:Activate()
	end)
	s.uses = s.uses + 1
	if not ok then
		s.fails = s.fails + 1
		return
	end
	log("Dùng '" .. tool.Name .. "' (máu " .. math.floor(before) .. ")")
	task.delay(2.5, function()
		if Char.humanoid == hum and hum.Parent and hum.Health > before + 1 then
			s.hits = s.hits + 1
			learn("Vật phẩm '" .. s.name .. "' hồi máu (máu tăng sau khi dùng)")
		else
			s.fails = s.fails + 1
			if s.fails >= 2 and s.hits == 0 then
				s.ineffective = true
				log("'" .. s.name .. "' không làm tăng máu sau 2 lần dùng - ngừng tự dùng")
			end
		end
	end)
	task.wait(1)
end

local function useBuff(tool)
	local hum = Char.humanoid
	local s = toolStat(tool)
	Brain.buffCd = os.clock() + 30
	local before = { ws = hum.WalkSpeed, mh = hum.MaxHealth, attrs = attrNamesText(Char.model), parent = tool.Parent }
	local ok = pcall(function()
		if tool.Parent ~= Char.model then
			hum:EquipTool(tool)
			task.wait(0.15)
		end
		tool:Activate()
	end)
	s.uses = s.uses + 1
	if not ok then
		s.fails = s.fails + 1
		return
	end
	log("Dùng vật phẩm tăng cường '" .. tool.Name .. "'")
	task.delay(2, function()
		local changed = (not tool.Parent) or (hum.Parent and (hum.WalkSpeed ~= before.ws or hum.MaxHealth ~= before.mh)) or (Char.model and attrNamesText(Char.model) ~= before.attrs)
		if changed then
			s.hits = s.hits + 1
			learn("Vật phẩm '" .. s.name .. "' có tác dụng quan sát được (tiêu hao hoặc chỉ số nhân vật thay đổi)")
		else
			s.fails = s.fails + 1
			if s.fails >= 2 and s.hits == 0 then
				s.ineffective = true
				log("'" .. s.name .. "' không có tác dụng quan sát được - ngừng tự dùng")
			end
		end
	end)
	task.wait(0.4)
end

local Travel = { pending = nil, why = "", boughtAt = 0, buyTries = 0, fails = 0, cooldownUntil = 0, skipWalk = false }

local function modeAllows(what)
	local m = App.mode
	if what == "farm" then
		return m == "farm" or m == "all" or m == "defense"
	end
	return m == "pvp" or m == "all"
end

local function isTeammate(plr)
	if plr == LocalPlayer then
		return false
	end
	if LocalPlayer.Team and plr.Team and not LocalPlayer.Neutral and not plr.Neutral then
		return LocalPlayer.Team == plr.Team
	end
	return not modeAllows("pvp")
end

local FriendCache = {}
local function isFriend(plr)
	local c = FriendCache[plr.UserId]
	if c == nil then
		FriendCache[plr.UserId] = false
		task.spawn(function()
			local ok, r = pcall(function()
				return LocalPlayer:IsFriendsWith(plr.UserId)
			end)
			if ok then
				FriendCache[plr.UserId] = r and true or false
			end
		end)
		return false
	end
	return c
end

local function playerParts(plr)
	local ch = plr.Character
	if not ch then
		return nil
	end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return nil
	end
	return ch, hum, root
end

local function findPlayerTarget(radius)
	if not modeAllows("pvp") or not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local best, bestD, bestScore
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and not isTeammate(plr) and not isFriend(plr) then
			local ch, hum, root = playerParts(plr)
			if ch and not isBlocked(ch) and not ch:FindFirstChildOfClass("ForceField") then
				local d = (root.Position - pos).Magnitude
				local sc = d + hum.Health / math.max(hum.MaxHealth, 1) * 40
				if d <= radius and (not bestScore or sc < bestScore) and not isUnsafePoint(root.Position) then
					best = { model = ch, humanoid = hum, name = plr.Name, class = "player", isPlayer = true, player = plr }
					bestD = d
					bestScore = sc
				end
			end
		end
	end
	return best, bestD
end

local function startCombat(info)
	local t = { kind = "combat", activity = "combat", info = info, label = "Đánh " .. info.name, timeout = 45, damage = 0, noDmg = 0, lastSwing = 0, rangeAdjust = 0, skillAt = 0, skillStat = nil, weaponStat = nil, lastHp = info.humanoid.Health, dodgeUntil = 0 }
	startTask(t)
	t.conns[#t.conns + 1] = info.humanoid.HealthChanged:Connect(function(hp)
		local now = os.clock()
		if hp < t.lastHp then
			local diff = t.lastHp - hp
			local byUs = false
			if t.skillStat and now - t.skillAt < 1.6 then
				t.skillStat.hits = t.skillStat.hits + 1
				learn("Kỹ năng/Tool '" .. t.skillStat.name .. "' gây sát thương (máu mục tiêu giảm sau khi kích hoạt)")
				byUs = true
			elseif t.weaponStat and now - t.lastSwing < 1.2 then
				t.weaponStat.hits = t.weaponStat.hits + 1
				learn("Vũ khí '" .. t.weaponStat.name .. "' gây sát thương lên '" .. info.name .. "' (máu mục tiêu giảm sau đòn đánh)")
				byUs = true
			end
			if byUs then
				t.damage = t.damage + diff
				t.noDmg = 0
				t.started = now
			end
		end
		t.lastHp = hp
	end)
end

local function startPromptTask(info, purpose)
	local label = info.action ~= "" and info.action or "Tương tác"
	if info.object ~= "" then
		label = label .. " " .. info.object
	else
		label = label .. " @" .. info.parentName
	end
	local activity = (purpose == "collect" and "farm") or (purpose == "start" and "start") or (purpose == "revive" and "rescue") or (purpose == "buy" and "travel") or (purpose == "build" and "build") or "quest"
	startTask({ kind = "prompt", purpose = purpose, activity = activity, info = info, label = label, phase = "approach", timeout = purpose == "start" and 60 or 40 })
end

local function startTouchTask(info, purpose)
	if info.detector then
		Auto.startClick(info, purpose)
		return
	end
	local part, blockKey, tool
	if info.tool then
		tool = info.tool
		part = tool:FindFirstChild("Handle")
		blockKey = tool
	else
		part = info.part
		blockKey = part
	end
	if not part then
		return
	end
	startTask({ kind = "touch", purpose = purpose, activity = purpose == "start" and "start" or "farm", info = info, part = part, tool = tool, toolParent = tool and tool.Parent, blockKey = blockKey, label = (purpose == "start" and "Vào " or "Nhặt ") .. info.name, timeout = purpose == "start" and 60 or 25 })
end

local function startRetreat(threat)
	local pos = Char.root.Position
	local goal
	local bestSpawn, bd
	for sp in pairs(Registry.spawns) do
		if sp.Parent then
			local d = (sp.Position - pos).Magnitude
			if d < 300 and d > 20 and (not bd or d < bd) then
				bestSpawn, bd = sp, d
			end
		end
	end
	if bestSpawn then
		goal = bestSpawn.Position + Vector3.new(0, 3, 0)
	else
		local r = enemyRoot(threat)
		local away = r and (pos - r.Position) or Vector3.new(1, 0, 0)
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude < 0.1 then
			away = Vector3.new(1, 0, 0)
		end
		goal = pos + away.Unit * 45
	end
	log("Máu thấp, không có vật phẩm hồi máu - rút lui")
	startTask({ kind = "retreat", activity = "survival", label = "Rút lui hồi máu", goal = goal, timeout = 20, startHp = Char.humanoid.Health })
end

local function startConfirmed(t)
	local pos = Char.root.Position
	if t.arrivePos and (pos - t.arrivePos).Magnitude > 50 then
		return "nhân vật bị dịch chuyển"
	end
	if countEnemies() > (t.enemyBefore or 0) then
		return "xuất hiện thêm kẻ địch"
	end
	if LocalPlayer.Team ~= t.teamBefore then
		return "đổi đội"
	end
	return nil
end

local function onStartSuccess(t, why, target)
	learn("Bắt đầu màn qua '" .. t.label .. "' (xác nhận: " .. why .. ")")
	log("Đã vào màn: " .. why)
	Brain.startCooldownUntil = os.clock() + 90
	block(target, 180)
	endTask("đã vào màn")
end

local function onStartFail(t, info, target)
	info.fails = info.fails + 1
	block(target, info.fails >= 2 and 900 or 180)
	log("Không xác nhận được việc vào màn qua '" .. t.label .. "' (có thể cần đủ người, chờ đếm ngược hoặc bấm GUI thủ công)")
	endTask("không xác nhận")
end

local function runCombat(t)
	local info = t.info
	local model, hum = info.model, info.humanoid
	local now = os.clock()
	if not model.Parent or hum.Parent ~= model or hum.Health <= 0 then
		if t.damage > 0 then
			App.kills = App.kills + 1
			log("Hạ gục " .. info.name)
		end
		endTask("xong")
		return
	end
	if info.isPlayer and (model:FindFirstChildOfClass("ForceField") or isTeammate(info.player) or not modeAllows("pvp")) then
		block(model, 20)
		endTask("không còn là mục tiêu hợp lệ")
		return
	end
	local weapon = t.weapon
	if not weapon or not weapon.Parent or toolStat(weapon).ineffective then
		weapon = pickWeapon()
		t.weapon = weapon
		t.noDmg = 0
		t.rangeAdjust = 0
		if not weapon then
			notifyOnce("noweapon", "Không có Tool vũ khí khả dụng. Client không thể tự gây sát thương khi không có Tool - Auto Combat chờ đến khi có vũ khí.")
			block(model, 30)
			endTask("không có vũ khí")
			return
		end
	end
	local ws = toolStat(weapon)
	t.weaponStat = ws
	local r = enemyRoot(info)
	if not r then
		block(model, 30)
		endTask("không có vị trí")
		return
	end
	local tpos = r.Position
	local mypos = Char.root.Position
	local dist = (tpos - mypos).Magnitude
	if info.isPlayer and now >= t.dodgeUntil then
		if Auto.pvpTick(t, info, weapon, ws, tpos, dist, now) then
			return
		end
	end
	if now < t.dodgeUntil then
		Mover.step(t.dodgeGoal, 2, nil)
		return
	end
	if dist <= ws.range + 4 and recentLoss() > 0.2 and Char.humanoid.Health / math.max(Char.humanoid.MaxHealth, 1) < 0.6 then
		local toward = Vector3.new(tpos.X - mypos.X, 0, tpos.Z - mypos.Z)
		if toward.Magnitude > 0.1 then
			toward = toward.Unit
			local side = Vector3.new(-toward.Z, 0, toward.X)
			if math.random() < 0.5 then
				side = -side
			end
			t.dodgeGoal = mypos + side * 10 - toward * 6
			t.dodgeUntil = now + 1
			Brain.healthLog = {}
			setState("Né đòn")
			Mover.reset()
			Mover.step(t.dodgeGoal, 2, nil)
			return
		end
	end
	if dist > ws.range then
		setState("Tiếp cận " .. info.name)
		local res = Mover.step(tpos, ws.range * 0.7, model)
		if res == "failed" then
			log("Không tới được " .. info.name .. " - bỏ qua 60 giây")
			block(model, 60)
			endTask("kẹt")
		end
		return
	end
	if Mover.goal then
		Mover.stop()
	end
	face(t.aimPos or tpos)
	setState("Chiến đấu: " .. info.name .. " (" .. math.floor(hum.Health) .. " HP)")
	if weapon.Parent ~= Char.model then
		pcall(function()
			Char.humanoid:EquipTool(weapon)
		end)
		return
	end
	if App.config.item and now >= Brain.buffCd then
		local b = pickByRole("buff")
		if b then
			useBuff(b)
			return
		end
	end
	for _, tool in ipairs(getTools()) do
		local s = toolStat(tool)
		if s.role == "skill" and not s.ineffective and now >= s.readyAt then
			s.readyAt = now + s.cooldown
			s.uses = s.uses + 1
			t.skillStat = s
			t.skillAt = os.clock()
			pcall(function()
				Char.humanoid:EquipTool(tool)
				task.wait(0.12)
				tool:Activate()
				task.wait(0.25)
				if weapon.Parent then
					Char.humanoid:EquipTool(weapon)
				end
			end)
			task.delay(2, function()
				if s.hits == 0 and s.uses >= 3 and not s.ineffective then
					s.ineffective = true
					log("Kỹ năng '" .. s.name .. "' không gây sát thương xác minh được sau 3 lần - ngừng dùng")
				end
			end)
			return
		end
	end
	if now - t.lastSwing >= ws.cooldown then
		local ok = pcall(function()
			weapon:Activate()
		end)
		t.lastSwing = now
		ws.uses = ws.uses + 1
		if ok then
			t.noDmg = t.noDmg + 1
		end
	end
	if t.noDmg >= 8 then
		t.noDmg = 0
		t.rangeAdjust = t.rangeAdjust + 1
		if t.rangeAdjust <= 1 and ws.range > 4.5 and ws.hits == 0 then
			ws.range = math.max(4, ws.range * 0.6)
			log("Chưa thấy sát thương - thử tiếp cận gần hơn (" .. fmtNum(math.floor(ws.range)) .. " stud)")
		else
			ws.fails = ws.fails + 1
			if ws.fails >= 2 and ws.hits == 0 then
				ws.ineffective = true
				log("Tool '" .. ws.name .. "' không gây sát thương xác minh được - ngừng dùng làm vũ khí")
			end
			block(model, 45)
			endTask("không gây sát thương")
		end
	end
end

local function runTouch(t)
	local part = t.part
	local now = os.clock()
	if not t.arrived then
		if not part.Parent or not part:IsDescendantOf(Workspace) then
			endTask("vật thể biến mất")
			return
		end
		if t.tool and t.tool.Parent ~= t.toolParent then
			endTask("đã bị nhặt")
			return
		end
		if t.purpose == "collect" and (part.Transparency >= 0.95 or not part.CanTouch) then
			endTask("đã bị lấy")
			return
		end
		setState("Di chuyển tới: " .. t.label)
		local r = Mover.step(part.Position, 1.5, t.tool or part)
		if r == "failed" then
			t.info.fails = t.info.fails + 1
			block(t.blockKey, 120)
			log("Không tới được '" .. t.info.name .. "' - bỏ qua tạm thời")
			endTask("kẹt")
			return
		end
		if r == "arrived" or (part.Position - Char.root.Position).Magnitude < math.max(part.Size.Magnitude * 0.5, 3) then
			t.arrived = true
			t.arriveAt = now
			t.lastNudge = now
			t.evBefore = Rewards.eventCount
			t.trans = part.Transparency
			t.ppos = part.Position
			t.arrivePos = Char.root.Position
			t.enemyBefore = countEnemies()
			t.teamBefore = LocalPlayer.Team
			Char.humanoid:MoveTo(part.Position)
		end
		return
	end
	if t.purpose == "collect" then
		local gone = not part.Parent or not part:IsDescendantOf(Workspace) or (t.tool and t.tool.Parent ~= t.toolParent)
		local changed = gone or part.Transparency ~= t.trans or not part.CanTouch or (part.Position - t.ppos).Magnitude > 2 or Rewards.eventCount > t.evBefore
		if changed then
			App.collected = App.collected + 1
			if Rewards.eventCount > t.evBefore then
				learn("Chạm '" .. t.info.name .. "' làm tăng chỉ số (xác nhận qua leaderstats/attribute)")
			end
			if not gone then
				block(t.blockKey, 15)
			end
			endTask("đã thu thập")
			return
		end
		if now - t.arriveAt > 1.6 then
			if not t.nudged then
				t.nudged = true
				t.arriveAt = now
				Char.humanoid.Jump = true
				Char.humanoid:MoveTo(part.Position + Vector3.new(0.6, 0, 0.6))
				return
			end
			t.info.fails = t.info.fails + 1
			block(t.blockKey, t.info.fails >= 2 and 400 or 45)
			log("Chạm '" .. t.info.name .. "' không có thay đổi quan sát được - bỏ qua")
			endTask("không hiệu quả")
		end
		return
	end
	if part.Parent and now - t.lastNudge > 1.5 then
		t.lastNudge = now
		Char.humanoid:MoveTo(part.Position)
	end
	setState("Chờ vào màn: " .. t.label)
	local why = startConfirmed(t)
	if why then
		onStartSuccess(t, why, t.blockKey)
		return
	end
	if now - t.arriveAt > 15 then
		onStartFail(t, t.info, t.blockKey)
	end
end

local function runPrompt(t)
	local info = t.info
	local p = info.prompt
	local now = os.clock()
	if t.phase == "approach" then
		if not inWorld(p) or not p.Enabled then
			endTask("prompt không khả dụng")
			return
		end
		local pos = promptPosition(p)
		if not pos then
			block(p, 300)
			endTask("không xác định vị trí")
			return
		end
		local reach = math.max(p.MaxActivationDistance - 1.5, 2.5)
		local d = (pos - Char.root.Position).Magnitude
		if d > reach then
			setState("Di chuyển tới: " .. t.label)
			local r = Mover.step(pos, math.max(reach * 0.6, 2), p:FindFirstAncestorOfClass("Model") or p.Parent)
			if r == "failed" then
				block(p, 90)
				log("Không tới được '" .. t.label .. "' - bỏ qua tạm thời")
				endTask("kẹt")
				return
			end
			if r ~= "arrived" then
				return
			end
		end
		Mover.stop()
		setState("Tương tác: " .. t.label)
		t.evBefore = Rewards.eventCount
		t.questBefore = #Quest.lines
		t.arrivePos = Char.root.Position
		t.enemyBefore = countEnemies()
		t.teamBefore = LocalPlayer.Team
		local ok, why = triggerPrompt(info)
		if Brain.task ~= t then
			return
		end
		if not ok then
			info.fails = info.fails + 1
			block(p, info.fails >= 3 and 600 or 60)
			log("Prompt '" .. t.label .. "': " .. why)
			endTask("thất bại")
			return
		end
		info.ok = info.ok + 1
		log("Đã kích hoạt '" .. t.label .. "' (" .. why .. ")")
		t.phase = "verify"
		t.verifyAt = os.clock()
		return
	end
	local el = now - t.verifyAt
	local purpose = t.purpose
	if purpose == "collect" then
		App.collected = App.collected + 1
		block(p, 2)
		endTask("xong")
	elseif purpose == "start" then
		setState("Chờ vào màn: " .. t.label)
		local why = startConfirmed(t)
		if why then
			onStartSuccess(t, why, p)
		elseif el > 15 then
			onStartFail(t, info, p)
		end
	elseif purpose == "quest" then
		Quest.update(true)
		if #Quest.lines > t.questBefore then
			learn("Prompt '" .. t.label .. "' giao nhiệm vụ (UI nhiệm vụ xuất hiện sau khi kích hoạt)")
			block(p, 30)
			endTask("đã nhận nhiệm vụ")
		elseif el > 5 then
			info.questFails = info.questFails + 1
			block(p, 120 * info.questFails)
			notifyOnce("questdlg:" .. t.label, "Đã kích hoạt '" .. t.label .. "' nhưng không thấy UI nhiệm vụ có tiến độ. Game có thể yêu cầu chọn hội thoại/nút GUI - cần thao tác thủ công.")
			endTask("không xác nhận")
		end
	elseif purpose == "claim" then
		if Rewards.eventCount > t.evBefore then
			learn("Prompt '" .. t.label .. "' trả thưởng nhiệm vụ (chỉ số tăng sau khi kích hoạt)")
			block(p, 10)
			endTask("đã nhận thưởng")
		elseif el > 4 then
			block(p, 60)
			endTask("không thấy thưởng")
		end
	elseif purpose == "revive" then
		App.rescued = App.rescued + 1
		log("Đã kích hoạt cứu đồng đội")
		block(p, 8)
		endTask("đã cứu")
	elseif purpose == "buy" then
		Travel.boughtAt = os.clock()
		log("Đã kích hoạt mua '" .. t.label .. "' - chờ phương tiện/vật phẩm xuất hiện")
		block(p, 60)
		endTask("đã mua")
	else
		block(p, 30)
		endTask("xong")
	end
end

local function runRetreat(t)
	local hum = Char.humanoid
	local ratio = hum.Health / math.max(hum.MaxHealth, 1)
	if ratio >= 0.6 then
		log("Đã hồi máu - tiếp tục")
		endTask("đã hồi")
		return
	end
	setState("Rút lui hồi máu")
	local r = Mover.step(t.goal, 4, nil)
	if r == "failed" then
		t.goal = Char.root.Position
	end
end

function Auto.clickInfo(det)
	local p = det.Parent
	local pname = p and p.Name or "?"
	local ctx = pname .. " " .. ancestryText(det, 3) .. " " .. tagsText(det) .. " " .. (p and tagsText(p) or "")
	local kind
	if matchKW(ctx, KW.guiDeny) or matchKW(ctx, KW.hazard) or matchKW(ctx, { "robux", "gamepass", "product" }) then
		kind = "deny"
	elseif matchKW(ctx, KW.collect) then
		kind = "collect"
	elseif matchKW(ctx, KW.claim) then
		kind = "claim"
	elseif matchStart(ctx) then
		kind = "start"
	else
		kind = "other"
	end
	return { detector = det, name = pname, ctx = ctx, kind = kind, fails = 0, ok = 0 }
end

function Auto.clickFnGet()
	if Auto.clickFn == nil then
		Auto.clickFn = false
		if type(fireclickdetector) == "function" then
			Auto.clickFn = fireclickdetector
		end
	end
	return Auto.clickFn
end

function Auto.clickPos(info)
	local det = info.detector
	local p = det.Parent
	if not p then
		return nil
	end
	local pos = instPosition(p)
	if pos then
		return pos
	end
	local part = p:FindFirstAncestorWhichIsA("BasePart")
	if part then
		return part.Position
	end
	return nil
end

function Auto.fireClick(det)
	local f = Auto.clickFnGet()
	if not f then
		return false
	end
	return (pcall(f, det))
end

function Auto.startClick(info, purpose)
	local det = info.detector
	local activity = purpose == "start" and "start" or "farm"
	startTask({ kind = "click", purpose = purpose, activity = activity, info = info, label = (purpose == "start" and "Vào " or "Click ") .. info.name, phase = "approach", blockKey = det, timeout = purpose == "start" and 60 or 30 })
end

function Auto.runClick(t)
	local info = t.info
	local det = info.detector
	local now = os.clock()
	if not inWorld(det) then
		endTask("vật thể biến mất")
		return
	end
	if t.phase == "approach" then
		local pos = Auto.clickPos(info)
		if not pos then
			block(det, 300)
			endTask("không xác định vị trí")
			return
		end
		local reach = math.max(det.MaxActivationDistance - 2, 3)
		local d = (pos - Char.root.Position).Magnitude
		if d > reach then
			setState("Di chuyển tới: " .. t.label)
			local r = Mover.step(pos, math.max(reach * 0.6, 2.5), det.Parent)
			if r == "failed" then
				info.fails = info.fails + 1
				block(det, 90)
				log("Không tới được '" .. t.label .. "' - bỏ qua tạm thời")
				endTask("kẹt")
				return
			end
			if r ~= "arrived" then
				return
			end
		end
		Mover.stop()
		setState("Click: " .. t.label)
		t.evBefore = Rewards.eventCount
		t.arrivePos = Char.root.Position
		t.enemyBefore = countEnemies()
		t.teamBefore = LocalPlayer.Team
		local ok = Auto.fireClick(det)
		if Brain.task ~= t then
			return
		end
		if not ok then
			info.fails = info.fails + 1
			block(det, info.fails >= 3 and 900 or 60)
			log("Click '" .. t.label .. "' thất bại")
			endTask("thất bại")
			return
		end
		t.phase = "verify"
		t.verifyAt = os.clock()
		return
	end
	local el = now - t.verifyAt
	if t.purpose == "start" then
		setState("Chờ vào màn: " .. t.label)
		local why = startConfirmed(t)
		if why then
			onStartSuccess(t, why, det)
		elseif el > 15 then
			onStartFail(t, info, det)
		end
		return
	end
	if not det.Parent or Rewards.eventCount > t.evBefore then
		info.ok = info.ok + 1
		info.fails = 0
		App.collected = App.collected + 1
		if Rewards.eventCount > t.evBefore then
			learn("Click '" .. info.name .. "' làm tăng chỉ số (xác nhận qua leaderstats/attribute)")
		end
		block(det, 1.2)
		endTask("đã click")
	elseif el > 1.5 then
		info.fails = info.fails + 1
		block(det, info.fails >= 3 and 900 or 40 * info.fails)
		log("Click '" .. info.name .. "' không có thay đổi quan sát được - bỏ qua")
		endTask("không hiệu quả")
	end
end

Auto.GUI_SAFE = { "play", "start", "begin", "ready", "deploy", "continue", "claim", "collect", "reward", "redeem", "complete", "respawn", "enter", "join", "chơi", "bắt đầu", "nhận", "tiếp tục", "hoàn thành", "thu thập" }
Auto.GUI_BAD = { "teleport", "lobby", "home", "hub", "menu", "server", "back", "rejoin", "trade", "friend", "customiz", "inventory", "close", "hide", "tutorial", "skip", "sảnh", "về nhà" }

function Auto.guiSafe(text)
	return matchKW(text, Auto.GUI_SAFE) ~= nil and matchKW(text, Auto.GUI_BAD) == nil
end

function Auto.pressGui(obj)
	if not obj or not obj.Parent or not guiVisible(obj) then
		return false
	end
	local did = false
	if type(firesignal) == "function" then
		for _, evName in ipairs({ "MouseButton1Down", "MouseButton1Click", "MouseButton1Up", "Activated" }) do
			local okE, ev = pcall(function()
				return obj[evName]
			end)
			if okE and ev and pcall(firesignal, ev) then
				did = true
			end
		end
	end
	if not did then
		local okV, vim = pcall(function()
			return game:GetService("VirtualInputManager")
		end)
		if okV and vim then
			local pos, size = obj.AbsolutePosition, obj.AbsoluteSize
			local okI, inset = pcall(function()
				return GuiService:GetGuiInset()
			end)
			local iy = okI and inset and inset.Y or 0
			local x = pos.X + size.X / 2
			local y = pos.Y + size.Y / 2 + iy
			did = pcall(function()
				vim:SendMouseButtonEvent(x, y, 0, true, game, 0)
				task.wait(0.05)
				vim:SendMouseButtonEvent(x, y, 0, false, game, 0)
			end)
		end
	end
	return did
end

function Auto.startAntiAfk()
	local VU
	pcall(function()
		VU = game:GetService("VirtualUser")
	end)
	local function poke()
		if not App.alive or not App.config.antiAfk then
			return
		end
		local ok = false
		if VU then
			ok = pcall(function()
				VU:CaptureController()
				VU:ClickButton2(Vector2.new(0, 0))
			end)
		end
		if not ok then
			local okV, vim = pcall(function()
				return game:GetService("VirtualInputManager")
			end)
			if okV and vim then
				pcall(function()
					vim:SendMouseButtonEvent(0, 0, 1, true, game, 0)
					vim:SendMouseButtonEvent(0, 0, 1, false, game, 0)
				end)
			end
		end
		App.afkPokes = (App.afkPokes or 0) + 1
	end
	track(LocalPlayer.Idled:Connect(poke))
	task.spawn(function()
		while App.alive do
			task.wait(240)
			poke()
		end
	end)
end

Auto.PART_CLASSES = { Part = true, MeshPart = true, UnionOperation = true, WedgePart = true }

function Auto.registerGoal(part)
	Auto.registerResource(part)
	if Registry.goals[part] ~= nil then
		return
	end
	local kind
	if matchKW(part.Name, KW.goalStrong) then
		kind = "finish"
	elseif matchKW(part.Name, KW.checkpoint) and string.match(part.Name .. " " .. (part.Parent and part.Parent.Name or ""), "%d+") then
		kind = "checkpoint"
	end
	if not kind or part.Size.Magnitude > 600 then
		return
	end
	local m = part:FindFirstAncestorOfClass("Model")
	if m and (m:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(m)) then
		return
	end
	Registry.goals[part] = { part = part, kind = kind, num = tonumber(string.match(part.Name .. " " .. (part.Parent and part.Parent.Name or ""), "(%d+)")), name = part.Name }
end

function Auto.findGoal()
	if not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local nextCp, nextNum, nextD
	local fin, finD
	for part, g in pairs(Registry.goals) do
		if g and part.Parent and not Auto.done[part] and not isBlocked(part) then
			local top = part.Position + Vector3.new(0, part.Size.Y / 2 + 3, 0)
			if not isUnsafePoint(top) then
				local d = (part.Position - pos).Magnitude
				if g.kind == "finish" then
					if not finD or d < finD then
						fin, finD = g, d
					end
				elseif g.num and g.num > Auto.reachedNum then
					if not nextNum or g.num < nextNum or (g.num == nextNum and d < nextD) then
						nextCp, nextNum, nextD = g, g.num, d
					end
				end
			end
		end
	end
	if fin and (not nextCp or finD < 60) then
		return fin
	end
	return nextCp or fin
end

function Auto.startGoal(g)
	startTask({ kind = "goal", activity = "goal", label = (g.kind == "finish" and "Chạy về đích: " or "Tới checkpoint: ") .. g.name, goal = g, timeout = 120, blockKey = g.part })
end

function Auto.parkourStep(goal)
	local hum, root = Char.humanoid, Char.root
	local pos = root.Position
	local dir = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
	if dir.Magnitude < 1 then
		return
	end
	dir = dir.Unit
	rayParams.FilterDescendantsInstances = Char.model and { Char.model } or {}
	local wall = Workspace:Raycast(pos, dir * 3.5, rayParams)
	hum:MoveTo(goal)
	if wall and hum.FloorMaterial ~= Enum.Material.Air then
		hum.Jump = true
	end
end

function Auto.runGoal(t)
	local g = t.goal
	local part = g.part
	if not part.Parent then
		endTask("mục tiêu biến mất")
		return
	end
	local pos = Char.root.Position
	local target = part.Position + Vector3.new(0, part.Size.Y / 2 + 2, 0)
	local d = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z).Magnitude
	if d < math.max(part.Size.X, part.Size.Z) / 2 + 4 and math.abs(target.Y - pos.Y) < 12 then
		Auto.done[part] = true
		if g.num then
			Auto.reachedNum = math.max(Auto.reachedNum, g.num)
		end
		log("Đã tới " .. t.label)
		if g.kind == "finish" then
			Auto.stage = "loot"
			Auto.stageAt = os.clock()
			Auto.lootEmpty = nil
			log("Đã lên tới đích/đỉnh → chuyển sang nhặt vật phẩm miễn phí")
		end
		block(part, 60)
		endTask("đã tới")
		return
	end
	local seatPart = Char.humanoid.SeatPart
	if seatPart and seatPart:IsA("VehicleSeat") then
		t.driveStart = t.driveStart or os.clock()
		local dist = Auto.steer(seatPart, target, t)
		setState(string.format("Lái xe tới %s (còn %d stud)", t.label, math.floor(dist)))
		return
	end
	if d > 150 and not t.rideTried then
		t.rideTried = true
		local seat = App.config.travel and (not Auto.rideCool or os.clock() > Auto.rideCool) and Auto.nearestSeat(100) or nil
		if seat then
			log("Có phương tiện gần đó → dùng để tới đích nhanh hơn")
			endTask("dùng phương tiện")
			Auto.beginRide(target, t.label, seat)
			return
		end
	end
	setState("Chạy tới: " .. t.label)
	if t.parkour then
		Auto.parkourStep(target)
		if os.clock() > t.parkourUntil then
			t.parkour = false
			Mover.reset()
		end
		return
	end
	local r = Mover.step(target, 3, part)
	if r == "failed" then
		t.fails = (t.fails or 0) + 1
		if t.fails <= 2 then
			t.parkour = true
			t.parkourUntil = os.clock() + 15
			moverNote("Không có đường đi bộ → thử nhảy vượt chướng ngại")
			log("Không có đường đi bộ → thử nhảy vượt chướng ngại (parkour)")
		else
			block(part, 90)
			log("Không tới được " .. t.label .. " (" .. tostring(Mover.reason) .. ")")
			endTask("kẹt")
		end
	end
end

function Auto.cell(p)
	return math.floor(p.X / 40) .. "," .. math.floor(p.Z / 40)
end

function Auto.pickExploreTarget()
	local pos = Char.root.Position
	local now = os.clock()
	if now - Auto.lastClear > 300 then
		Auto.visited = {}
		Auto.lastClear = now
	end
	local best, bs
	local function consider(p, w)
		if Auto.visited[Auto.cell(p)] then
			return
		end
		local d = (p - pos).Magnitude
		if d < 25 or isUnsafePoint(p) then
			return
		end
		local s = d - w
		if App.mode == "win" then
			s = s - math.clamp(p.Y - pos.Y, -30, 60) * 3
		end
		if not bs or s < bs then
			best, bs = p, s
		end
	end
	for sp in pairs(Registry.spawns) do
		if sp.Parent then
			consider(sp.Position + Vector3.new(0, 3, 0), 0)
		end
	end
	if modeAllows("farm") then
		for prompt, info in pairs(Registry.prompts) do
			if (info.kind == "collect" or info.kind == "start") and prompt.Parent and prompt.Enabled and not isBlocked(prompt) then
				local p = promptPosition(prompt)
				if p then
					consider(p, 50)
				end
			end
		end
		for part, info in pairs(Registry.touch) do
			if (info.kind == "collect" or info.kind == "start") and part.Parent and not isBlocked(part) then
				consider(part.Position, 50)
			end
		end
		for model, info in pairs(Registry.humanoids) do
			if model.Parent and info.class == "enemy" and info.humanoid.Health > 0 and not isBlocked(model) then
				local r = enemyRoot(info)
				if r then
					consider(r.Position, 80)
				end
			end
		end
	end
	if not best then
		local bestY
		for _ = 1, 12 do
			local ang = math.random() * math.pi * 2
			local dist = 30 + math.random() * 50
			local p = pos + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
			if not Auto.visited[Auto.cell(p)] and not isUnsafePoint(p) then
				if App.mode == "win" then
					rayParams.FilterDescendantsInstances = Char.model and { Char.model } or {}
					local r = Workspace:Raycast(p + Vector3.new(0, 200, 0), Vector3.new(0, -400, 0), rayParams)
					local y = r and r.Position.Y or pos.Y
					if y >= pos.Y - 5 and (not bestY or y > bestY) then
						best, bestY = p, y
					end
				else
					best = p
					break
				end
			end
		end
	end
	return best
end

function Auto.startExplore(p, label)
	startTask({ kind = "explore", activity = "explore", label = label or "Khám phá khu vực mới", goal = p, timeout = 25 })
end

function Auto.runExplore(t)
	Auto.visited[Auto.cell(Char.root.Position)] = true
	setState("Khám phá tìm mục tiêu")
	local r = Mover.step(t.goal, 6, nil)
	if r == "arrived" then
		endTask("đã tới")
	elseif r == "failed" then
		Auto.visited[Auto.cell(t.goal)] = true
		endTask("không tới được")
	end
end

local function isDowned(plr)
	local ch = plr.Character
	if not ch then
		return false
	end
	for _, holder in ipairs({ ch, ch:FindFirstChildOfClass("Humanoid"), plr }) do
		if holder then
			local ok, attrs = pcall(function()
				return holder:GetAttributes()
			end)
			if ok then
				for k, v in pairs(attrs) do
					if v == true and matchKW(k, KW.downed) then
						return true, k
					end
				end
			end
		end
	end
	return false
end

local function findRescue(radius)
	if not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local p = findPrompt({ revive = true }, nil, radius)
	if p then
		local model = p.prompt:FindFirstAncestorOfClass("Model")
		local plr = model and Players:GetPlayerFromCharacter(model)
		if not plr or isTeammate(plr) then
			return { kind = "prompt", info = p, name = plr and plr.Name or p.parentName }
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and isTeammate(plr) then
			local ch, _, root = playerParts(plr)
			if ch and not isBlocked(ch) and (root.Position - pos).Magnitude <= radius and isDowned(plr) and not isUnsafePoint(root.Position) then
				return { kind = "downed", model = ch, root = root, name = plr.Name }
			end
		end
	end
	return nil
end

local function startRescue(r)
	if r.kind == "prompt" then
		startPromptTask(r.info, "revive")
		if Brain.task then
			Brain.task.label = "Cứu đồng đội: " .. r.name
		end
	else
		startTask({ kind = "rescue", activity = "rescue", label = "Cứu đồng đội ngã: " .. r.name, target = r, timeout = 40, blockKey = r.model })
	end
end

local function runRescue(t)
	local r = t.target
	local ch, root = r.model, r.root
	if not ch.Parent or not root or not root.Parent then
		endTask("đồng đội không còn")
		return
	end
	local plr = Players:GetPlayerFromCharacter(ch)
	if not plr or not isDowned(plr) then
		App.rescued = App.rescued + 1
		log("Đồng đội " .. r.name .. " đã đứng dậy")
		endTask("đã cứu")
		return
	end
	local d = (root.Position - Char.root.Position).Magnitude
	if d > 6 then
		setState("Chạy tới cứu " .. r.name)
		local res = Mover.step(root.Position, 4, ch)
		if res == "failed" then
			block(ch, 45)
			log("Không tới được đồng đội " .. r.name .. " (" .. tostring(Mover.reason) .. ")")
			endTask("kẹt")
		end
		return
	end
	Mover.stop()
	face(root.Position)
	setState("Đang cứu " .. r.name)
	local tool
	for _, tl in ipairs(getTools()) do
		if matchKW(tl.Name, KW.reviveTool) then
			tool = tl
			break
		end
	end
	if tool then
		if os.clock() - (t.lastUse or 0) > 1.5 then
			t.lastUse = os.clock()
			pcall(function()
				Char.humanoid:EquipTool(tool)
				task.wait(0.1)
				tool:Activate()
			end)
		end
	else
		local p = findPrompt({ revive = true }, nil, 14)
		if p then
			endTask("thấy prompt cứu")
			startRescue({ kind = "prompt", info = p, name = r.name })
		end
	end
end

local function guiButtons()
	local nowB = os.clock()
	if Auto.btnCache and nowB - (Auto.btnCacheAt or 0) < 1.5 then
		return Auto.btnCache
	end
	local out = {}
	Auto.btnCache, Auto.btnCacheAt = out, nowB
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return out
	end
	for _, o in ipairs(pg:GetDescendants()) do
		if (o:IsA("TextButton") or o:IsA("ImageButton")) and not (UI.gui and o:IsDescendantOf(UI.gui)) and guiVisible(o) and o.AbsoluteSize.X > 4 and o.AbsoluteSize.Y > 4 then
			local txt, label = o.Name, o.Name
			local t0 = o:IsA("TextButton") and textOf(o) or ""
			if t0 == "" then
				local lbl = o:FindFirstChildWhichIsA("TextLabel", true)
				if lbl then
					t0 = textOf(lbl)
				end
			end
			if t0 ~= "" then
				txt = t0 .. " " .. o.Name
				label = t0
			end
			local cat
			if matchKW(txt, KW.guiDeny) then
				cat = nil
			elseif matchKW(txt, KW.pvpBtn) then
				cat = "pvp"
			elseif matchKW(txt, KW.farmBtn) then
				cat = "farm"
			elseif matchKW(txt, KW.claim) then
				cat = "claim"
			elseif matchStart(txt) then
				cat = "start"
			elseif matchKW(txt, KW.travel) or matchKW(txt, KW.travelItem) then
				cat = "travel"
			end
			if cat then
				out[#out + 1] = { obj = o, label = label, cat = cat }
			end
		end
	end
	return out
end

local GuiHint = { last = 0, shown = setmetatable({}, { __mode = "k" }) }

local function guiHintStep()
	local now = os.clock()
	if now - GuiHint.last < 4 then
		return false
	end
	GuiHint.last = now
	local both = App.caps.farm and App.caps.pvp
	local pick
	for _, b in ipairs(guiButtons()) do
		local last = GuiHint.shown[b.obj]
		if not last or now - last > 90 then
			if (b.cat == "pvp" or b.cat == "farm") then
				if both and (App.mode == "all" or App.mode == b.cat) then
					pick = b
				end
			elseif b.cat == "claim" or b.cat == "start" then
				pick = b
			end
		end
		if pick then
			break
		end
	end
	if not pick then
		return false
	end
	GuiHint.shown[pick.obj] = now
	if App.config.guiClick and Auto.guiSafe(pick.label .. " " .. pick.obj.Name) and Auto.pressGui(pick.obj) then
		log("Tự bấm nút giao diện: '" .. pick.label .. "' (" .. pick.cat .. ")")
		App.note = "Đã tự bấm nút '" .. pick.label .. "'"
		App.noteUntil = now + 6
		Profile.btnAt = 0
		return true
	end
	pcall(function()
		GuiService.SelectedObject = pick.obj
	end)
	log("Nút giao diện cần bấm: '" .. pick.label .. "' (" .. pick.cat .. ") - đã chọn sẵn, hãy chạm/nhấn để xác nhận")
	App.note = "Nút '" .. pick.label .. "' đã được chọn sẵn - chạm để xác nhận"
	App.noteUntil = now + 8
	return true
end

local function parsePrice(text)
	local num, suf = string.match(text, "(%d[%d,%.]*)%s*([kKmM]?)")
	if not num then
		return nil
	end
	num = string.gsub(num, ",", "")
	local n = tonumber(num)
	if not n then
		return nil
	end
	suf = string.lower(suf)
	if suf == "k" then
		n = n * 1e3
	elseif suf == "m" then
		n = n * 1e6
	end
	return n
end

local function currentMoney()
	local best
	local ls = LocalPlayer:FindFirstChild("leaderstats")
	if ls then
		for _, v in ipairs(ls:GetChildren()) do
			if (v:IsA("IntValue") or v:IsA("NumberValue")) and matchKW(v.Name, KW.currency) then
				best = math.max(best or 0, v.Value)
			end
		end
	end
	for k, v in pairs(LocalPlayer:GetAttributes()) do
		if type(v) == "number" and matchKW(k, KW.currency) then
			best = math.max(best or 0, v)
		end
	end
	return best
end

local function findFreeBoat()
	if not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local best, bestScore
	for seat in pairs(Registry.seats) do
		if seat.Parent and seat:IsA("VehicleSeat") and seat.Occupant == nil and not isBlocked(seat) then
			local d = (seat.Position - pos).Magnitude
			local score = d
			if matchKW(seat.Name .. " " .. ancestryText(seat, 3), KW.travel) then
				score = score - 5000
			end
			if d < 1500 and (not bestScore or score < bestScore) then
				best, bestScore = seat, score
			end
		end
	end
	return best
end

local function findTravelShop()
	if not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local best, bd
	for prompt, info in pairs(Registry.prompts) do
		local k = info.kind
		if k ~= "collect" and k ~= "quest" and k ~= "claim" and k ~= "revive" and prompt.Parent and prompt.Enabled and not isBlocked(prompt) then
			local txt = info.action .. " " .. info.object .. " " .. info.parentName .. " " .. ancestryText(prompt, 2)
			if (matchKW(txt, KW.travel) or matchKW(txt, KW.travelItem)) and not matchKW(txt, { "robux", "r$" }) then
				local p = promptPosition(prompt)
				if p then
					local d = (p - pos).Magnitude
					if d < 1500 and (not bd or d < bd) then
						best, bd = info, d
					end
				end
			end
		end
	end
	return best
end

local function findTravelTool()
	for _, tl in ipairs(getTools()) do
		if matchKW(tl.Name, KW.travelItem) then
			return tl
		end
	end
	return nil
end

local function pickRemoteTarget()
	if not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local best, bd
	local function consider(p, label)
		local d = (p - pos).Magnitude
		if d > App.settings.farmRadius and d < 4000 and (not bd or d < bd) then
			best, bd = { pos = p, label = label }, d
		end
	end
	if modeAllows("farm") then
		for model, info in pairs(Registry.humanoids) do
			if model.Parent and info.class == "enemy" and info.humanoid.Health > 0 and not isBlocked(model) then
				local r = enemyRoot(info)
				if r then
					consider(r.Position, info.name)
				end
			end
		end
		for part, info in pairs(Registry.touch) do
			if info.kind == "collect" and part.Parent and not isBlocked(part) then
				consider(part.Position, info.name)
			end
		end
	end
	return best
end

local function startTravel(goal)
	startTask({ kind = "travel", activity = "travel", label = "Di chuyển: " .. (Travel.why ~= "" and Travel.why or "khu vực khác"), goal = goal, phase = Travel.skipWalk and "vehicle" or "walk", timeout = 300 })
end

local function finishTravel(t, ok, msg)
	if ok then
		Travel.pending = nil
		Travel.fails = 0
		Travel.skipWalk = false
		Travel.buyTries = 0
		log("Di chuyển xong: " .. msg)
	else
		Travel.fails = Travel.fails + 1
		Travel.cooldownUntil = os.clock() + math.min(60 * Travel.fails, 300)
		if Travel.fails >= 3 then
			Travel.pending = nil
			Travel.skipWalk = false
			Travel.fails = 0
		end
		log("Di chuyển thất bại: " .. msg)
	end
	endTask(ok and "đã tới" or msg)
end

local function runTravel(t)
	local goal = t.goal
	local hum, root = Char.humanoid, Char.root
	local flat = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z).Magnitude
	if flat < 30 and t.phase ~= "drive" then
		finishTravel(t, true, "đã tới khu vực mục tiêu")
		return
	end
	if t.phase == "walk" then
		setState("Đi bộ tới khu vực khác")
		local r = Mover.step(goal, 25, nil)
		if r == "arrived" then
			finishTravel(t, true, "đi bộ tới nơi")
		elseif r == "failed" then
			if string.find(Mover.reason or "", "không có đường", 1, true) then
				log("Không đi bộ tới được → tìm thuyền/vật phẩm để qua")
				Travel.skipWalk = true
				t.phase = "vehicle"
			else
				finishTravel(t, false, "kẹt khi đi bộ: " .. tostring(Mover.reason))
			end
		end
		return
	end
	if t.phase == "vehicle" then
		local tool = findTravelTool()
		if tool then
			t.phase = "item"
			t.itemAt = os.clock()
			Travel.buyTries = 0
			return
		end
		local seat = findFreeBoat()
		if seat then
			t.seat = seat
			t.phase = "board"
			Travel.buyTries = 0
			log("Tìm thấy phương tiện: " .. (seat.Parent and seat.Parent.Name or seat.Name))
			return
		end
		if os.clock() - Travel.boughtAt < 12 then
			setState("Chờ phương tiện xuất hiện sau khi mua")
			return
		end
		local shop = findTravelShop()
		if shop then
			local nm = shop.object ~= "" and shop.object or shop.parentName
			local price = parsePrice(shop.object .. " " .. shop.action .. " " .. shop.parentName) or Auto.priceOf(nm)
			local money = currentMoney()
			if price and money and money < price then
				log(string.format("Chưa đủ tiền mua '%s' (cần %s, có %s) - tiếp tục farm", nm, fmtNum(price), fmtNum(money)))
				finishTravel(t, false, "chưa đủ tiền")
				return
			end
			Travel.buyTries = Travel.buyTries + 1
			if Travel.buyTries > 3 then
				finishTravel(t, false, "mua nhiều lần nhưng không thấy phương tiện")
				return
			end
			log("Chuẩn bị mua: " .. nm)
			endTask("mua phương tiện")
			startPromptTask(shop, "buy")
			return
		end
		finishTravel(t, false, "không thấy thuyền/vật phẩm để qua đảo")
		return
	end
	if t.phase == "board" then
		local seat = t.seat
		if not seat or not seat.Parent or (seat.Occupant ~= nil and hum.SeatPart ~= seat) then
			block(seat, 120)
			t.seat = nil
			t.phase = "vehicle"
			return
		end
		if hum.SeatPart == seat then
			t.phase = "drive"
			t.driveStart = os.clock()
			log("Đã lên thuyền - bắt đầu lái tới đích")
			return
		end
		setState("Đi tới thuyền")
		local r = Mover.step(seat.Position, 2.5, seat.Parent)
		if r == "failed" then
			block(seat, 180)
			t.seat = nil
			t.phase = "vehicle"
		end
		return
	end
	if t.phase == "drive" then
		local seat = t.seat
		if not seat or hum.SeatPart ~= seat then
			t.phase = "vehicle"
			return
		end
		local now = os.clock()
		local sp = seat.Position
		local to = Vector3.new(goal.X - sp.X, 0, goal.Z - sp.Z)
		local dist = to.Magnitude
		local speed = seat.AssemblyLinearVelocity.Magnitude
		if speed < 1.5 then
			t.stillSince = t.stillSince or now
		else
			t.stillSince = nil
		end
		setState(string.format("Đang lái thuyền (còn %d stud)", math.floor(dist)))
		if dist < 35 or (t.stillSince and now - t.stillSince > 5 and now - t.driveStart > 8) then
			seat.Throttle = 0
			seat.Steer = 0
			hum.Sit = false
			hum.Jump = true
			t.phase = "land"
			log("Cập bờ - lên bờ")
			return
		end
		if now - t.driveStart > 180 then
			finishTravel(t, false, "lái thuyền quá lâu")
			return
		end
		local fwd = Vector3.new(seat.CFrame.LookVector.X, 0, seat.CFrame.LookVector.Z)
		if fwd.Magnitude < 0.01 then
			return
		end
		fwd = fwd.Unit
		local right = fwd:Cross(Vector3.yAxis)
		local side = right:Dot(to.Unit)
		local ahead = fwd:Dot(to.Unit)
		seat.Throttle = ahead > -0.2 and 1 or 0.4
		if math.abs(side) < 0.08 and ahead > 0 then
			seat.Steer = 0
		else
			seat.Steer = side >= 0 and 1 or -1
		end
		return
	end
	if t.phase == "land" then
		setState("Lên bờ")
		local r = Mover.step(goal, 25, nil)
		if r == "arrived" then
			finishTravel(t, true, "đã sang đảo")
		elseif r == "failed" then
			hum:MoveTo(goal)
			hum.Jump = true
			t.landFails = (t.landFails or 0) + 1
			if t.landFails > 6 then
				finishTravel(t, false, "không lên bờ được")
			end
		end
		return
	end
	if t.phase == "item" then
		local tool = findTravelTool()
		if not tool then
			t.phase = "vehicle"
			return
		end
		setState("Dùng " .. tool.Name .. " để vượt qua")
		pcall(function()
			if tool.Parent ~= Char.model then
				hum:EquipTool(tool)
			end
			tool:Activate()
		end)
		hum.Jump = true
		hum:MoveTo(goal)
		if os.clock() - t.itemAt > 20 then
			finishTravel(t, false, "vật phẩm không giúp qua được")
		end
	end
end

local function hazardGuard()
	local hum, root = Char.humanoid, Char.root
	local pos = root.Position
	local now = os.clock()
	local bad, why = isUnsafePoint(pos)
	if not bad then
		if hum.FloorMaterial ~= Enum.Material.Air then
			Brain.lastSafe = pos
		end
		return false
	end
	if hum.FloorMaterial ~= Enum.Material.Air and Brain.lastSafe and now >= (Brain.guardUntil or 0) then
		Brain.guardUntil = now + 2
		if Brain.task then
			endTask("đứng trên vùng nguy hiểm")
		end
		Mover.reset()
		hum:MoveTo(Brain.lastSafe)
		hum.Jump = true
		setState("Thoát khỏi vùng nguy hiểm")
		moverNote("Đứng trên vùng nguy hiểm → quay về chỗ an toàn")
		log("Thoát khỏi vùng nguy hiểm: " .. tostring(why))
		return true
	end
	return false
end

function Auto.detectProfile(ev)
	local P = Profile
	local nF, nC = 0, 0
	for _, g in pairs(Registry.goals) do
		if g and g.part.Parent then
			if g.kind == "finish" then
				nF = nF + 1
			else
				nC = nC + 1
			end
		end
	end
	local win = 0
	if nF > 0 then
		win = win + 3
		ev[#ev + 1] = "Thắng: " .. nF .. " điểm đích"
	end
	if nC >= 3 then
		win = win + 2
		ev[#ev + 1] = "Thắng: " .. nC .. " checkpoint/stage"
	end
	for _, ch in ipairs(Workspace:GetChildren()) do
		if matchKW(ch.Name, { "obby", "tower", "parkour", "escape", "survival" }) then
			win = win + 2
			ev[#ev + 1] = "Thắng: map '" .. ch.Name .. "'"
			break
		end
	end
	local hits, n = 0, 0
	for obj in pairs(Quest.textObjs) do
		if obj.Parent and guiVisible(obj) then
			n = n + 1
			if n > 500 then
				break
			end
			local tx = textOf(obj)
			if #tx > 0 and #tx < 100 and matchKW(tx, KW.winText) then
				hits = hits + 1
				if hits >= 3 then
					break
				end
			end
		end
	end
	if hits > 0 then
		win = win + hits
		ev[#ev + 1] = "Thắng: " .. hits .. " dòng chữ về vòng/đích/sinh tồn trên màn hình"
	end
	local ls = LocalPlayer:FindFirstChild("leaderstats")
	if ls then
		for _, v in ipairs(ls:GetChildren()) do
			if matchKW(v.Name, { "win", "stage", "checkpoint" }) then
				win = win + 1
				break
			end
		end
	end
	local nE, nCo = 0, 0
	for _, info in pairs(Registry.humanoids) do
		if info.class == "enemy" then
			nE = nE + 1
		end
	end
	for _, info in pairs(Registry.touch) do
		if info.kind == "collect" then
			nCo = nCo + 1
		end
	end
	for _, info in pairs(Registry.prompts) do
		if info.kind == "collect" then
			nCo = nCo + 1
		end
	end
	local farm = (nE > 0 and 3 or 0) + (nCo > 3 and 2 or 0) + (currentMoney() and 1 or 0)
	local pvp = App.caps.pvp and 2 or 0
	P.win, P.farm, P.pvp = win, farm, pvp
	local nRes = countTable(Registry.resources)
	Auto.nRes = nRes
	local nBuild = 0
	for _, info in pairs(Registry.prompts) do
		if matchKW(info.action .. " " .. info.object, KW.buildWord) then
			nBuild = nBuild + 1
		end
	end
	local defHits = 0
	for _, ch in ipairs(Workspace:GetChildren()) do
		if matchKW(ch.Name, KW.defense) then
			defHits = defHits + 1
			if defHits >= 2 then
				break
			end
		end
	end
	local n2 = 0
	for obj in pairs(Quest.textObjs) do
		if obj.Parent and guiVisible(obj) then
			n2 = n2 + 1
			if n2 > 500 then
				break
			end
			local tx = textOf(obj)
			if #tx > 0 and #tx < 100 and matchKW(tx, KW.defense) then
				defHits = defHits + 1
				if defHits >= 4 then
					break
				end
			end
		end
	end
	local def = math.min(defHits, 3)
	if nRes >= 5 then
		def = def + 2
	end
	if nBuild >= 1 then
		def = def + 2
	end
	for _, tl in ipairs(getTools()) do
		if matchKW(tl.Name, KW.chopTool) or matchKW(tl.Name, KW.buildTool) then
			def = def + 1
			break
		end
	end
	P.def = def
	if defHits >= 1 and def >= 5 and (nRes >= 5 or nBuild >= 1) and win < def + 2 then
		P.type = "defense"
		ev[#ev + 1] = string.format("Phòng thủ/sinh tồn: %d tài nguyên, %d bệ xây/sửa, điểm %d", nRes, nBuild, def)
	elseif win >= 3 and win >= farm then
		P.type = "win"
	elseif App.caps.farm and App.caps.pvp then
		P.type = "all"
	elseif App.caps.pvp then
		P.type = "pvp"
	else
		P.type = "farm"
	end
	ev[#ev + 1] = string.format("→ Loại game: %s (điểm thắng %d / farm %d / pvp %d)", P.type, win, farm, pvp)
	P.evidence = ev
end

local function detectCaps()
	local caps = App.caps
	local ev = {}
	local nEnemy, nCollect = 0, 0
	for _, info in pairs(Registry.humanoids) do
		if info.class == "enemy" then
			nEnemy = nEnemy + 1
		end
	end
	for _, info in pairs(Registry.touch) do
		if info.kind == "collect" then
			nCollect = nCollect + 1
		end
	end
	for _, info in pairs(Registry.prompts) do
		if info.kind == "collect" then
			nCollect = nCollect + 1
		end
	end
	caps.farm = nEnemy > 0 or nCollect > 0
	if caps.farm then
		ev[#ev + 1] = string.format("Farm: %d kẻ địch, %d vật thu thập", nEnemy, nCollect)
	end
	local teams = #TeamsService:GetTeams()
	local others = #Players:GetPlayers() - 1
	local kwHit
	for _, info in pairs(Registry.prompts) do
		if matchKW(info.action .. " " .. info.object .. " " .. info.parentName, KW.pvp) then
			kwHit = info.parentName
			break
		end
	end
	if not kwHit then
		for _, info in pairs(Registry.touch) do
			if matchKW(info.ctxName, KW.pvp) then
				kwHit = info.name
				break
			end
		end
	end
	if not kwHit then
		for _, b in ipairs(guiButtons()) do
			if b.cat == "pvp" then
				kwHit = b.label
				break
			end
		end
	end
	caps.team = teams >= 2
	caps.pvp = kwHit ~= nil or (teams >= 2 and others >= 1)
	if kwHit then
		ev[#ev + 1] = "PvP: thấy '" .. tostring(kwHit) .. "'"
	elseif caps.pvp then
		ev[#ev + 1] = string.format("PvP: %d đội, %d người chơi khác", teams, others)
	end
	local seats = countTable(Registry.seats)
	local travelShop = findTravelShop()
	caps.island = seats > 0 or travelShop ~= nil
	if caps.island then
		ev[#ev + 1] = string.format("Sang đảo: %d ghế lái, %s", seats, travelShop and "có cửa hàng thuyền/vật phẩm" or "chưa thấy cửa hàng")
	end
	Auto.detectProfile(ev)
	caps.evidence = ev
	if not App.modeChosen then
		App.mode = ({ win = "win", farm = "farm", pvp = "pvp", all = "all", defense = "defense" })[Profile.type] or "farm"
	end
	if UI.refreshMode then
		UI.refreshMode()
	end
	local sum = string.format("Loại game: %s → chế độ %s (farm=%s, pvp=%s, đội=%s, đảo=%s)", Profile.type, App.mode, tostring(caps.farm), tostring(caps.pvp), tostring(caps.team), tostring(caps.island))
	if sum ~= Profile.lastSummary then
		Profile.lastSummary = sum
		log(sum)
	end
end

local function previewNext()
	local cfg = App.config
	if not charAlive() then
		return "chờ hồi sinh"
	end
	if cfg.rescue then
		local r = findRescue(App.settings.promptRadius)
		if r then
			return "cứu đồng đội " .. r.name
		end
	end
	if cfg.defense and App.mode == "defense" then
		local rs = Auto.findResource()
		if rs then
			return "khai thác " .. rs.name
		end
	end
	if cfg.win and App.mode == "win" then
		if Auto.stage ~= "climb" then
			return Auto.stage == "loot" and "nhặt vật phẩm miễn phí" or "vui chơi trên đỉnh"
		end
		local g = Auto.findGoal()
		if g then
			return (g.kind == "finish" and "chạy về đích " or "tới checkpoint ") .. g.name
		end
	end
	if cfg.combat and modeAllows("pvp") then
		local e = findPlayerTarget(App.mode == "pvp" and 2000 or App.settings.aggro * 1.5)
		if e then
			return "đấu PvP với " .. e.name
		end
	end
	if cfg.combat and modeAllows("farm") then
		local e = findEnemy(nil, App.settings.aggro)
		if e then
			return "đánh " .. e.name
		end
	end
	if cfg.farm and modeAllows("farm") then
		local c = findCollectible(Quest.filter("farm"))
		if c then
			return "nhặt " .. (c.name or c.object or "vật phẩm")
		end
	end
	if Quest.current then
		return "nhiệm vụ: " .. string.sub(Quest.current.text, 1, 40)
	end
	if Travel.pending then
		return "di chuyển: " .. Travel.why
	end
	local s = findStarter()
	if s then
		return "vào màn: " .. (s.name or s.object or "?")
	end
	if Profile.playBtn then
		return "chờ bạn bấm nút '" .. Profile.playBtn.label .. "'"
	end
	if Profile.phase == "waiting" then
		return "chờ vòng mới"
	end
	return "khám phá tìm mục tiêu"
end

local function numOf(v)
	return type(v) == "number" and v or nil
end

function Auto.digest(name, tbl, depth, K)
	if depth > 3 or K.count > 400 then
		return
	end
	for k, v in pairs(tbl) do
		K.count = K.count + 1
		if K.count > 400 then
			return
		end
		if type(v) == "table" then
			local key = tostring(k)
			Auto.digest(name, v, depth + 1, K)
			local hp = v.Health or v.health or v.HP or v.hp or v.MaxHealth
			local dmg = v.Damage or v.damage or v.Dmg
			local price = v.Price or v.price or v.Cost or v.cost
			if type(hp) == "number" or type(dmg) == "number" then
				K.enemies[key] = { hp = numOf(hp), dmg = numOf(dmg), src = name }
			end
			if type(price) == "number" then
				K.prices[string.lower(key)] = price
			end
		end
	end
end

function Auto.readCode(budget)
	local K = Auto.knowledge
	K.count = 0
	local t0 = os.clock()
	local mods = {}
	for _, m in ipairs(ReplicatedStorage:GetDescendants()) do
		if m:IsA("ModuleScript") and matchKW(m.Name, KW.dataModule) and not matchKW(m.Name .. " " .. ancestryText(m, 3), KW.dataDeny) then
			mods[#mods + 1] = m
			if #mods >= 40 then
				break
			end
		end
	end
	for _, m in ipairs(mods) do
		if os.clock() - t0 > (budget or 12) then
			break
		end
		if K.modules[m.Name] == nil then
			local done, ok, res = false, false, nil
			task.spawn(function()
				ok, res = pcall(require, m)
				done = true
			end)
			local s = os.clock()
			while not done and os.clock() - s < 2 do
				task.wait(0.05)
			end
			if done and ok and type(res) == "table" then
				K.modules[m.Name] = true
				Auto.digest(m.Name, res, 1, K)
			else
				K.modules[m.Name] = false
			end
		end
	end
	local ne, np = 0, 0
	for _ in pairs(K.enemies) do
		ne = ne + 1
	end
	for _ in pairs(K.prices) do
		np = np + 1
	end
	log(string.format("Đọc dữ liệu game: %d module dữ liệu, %d thực thể (HP/sát thương), %d mục có giá", #mods, ne, np))
end

function Auto.readState()
	local out = {}
	for _, root in ipairs({ ReplicatedStorage, Workspace }) do
		for _, v in ipairs(root:GetChildren()) do
			if v:IsA("ValueBase") and matchKW(v.Name, KW.stateName) then
				out[#out + 1] = v.Name .. "=" .. tostring(v.Value)
			end
		end
		for k, v in pairs(root:GetAttributes()) do
			if matchKW(k, KW.stateName) and (type(v) == "number" or type(v) == "string" or type(v) == "boolean") then
				out[#out + 1] = k .. "=" .. tostring(v)
			end
		end
	end
	Auto.stateText = table.concat(out, ", ", 1, math.min(#out, 4))
end

function Auto.priceOf(name)
	local K = Auto.knowledge
	local n = string.lower(name or "")
	if n == "" then
		return nil
	end
	if K.prices[n] then
		return K.prices[n]
	end
	for k, v in pairs(K.prices) do
		if #k >= 3 and string.find(n, k, 1, true) then
			return v
		end
	end
	return nil
end

function Auto.tooDangerous(info)
	local e = Auto.knowledge.enemies[info.name]
	local hum = Char.humanoid
	if not e or not e.dmg or not hum then
		return false
	end
	return e.dmg >= hum.MaxHealth * 0.5 and hum.Health / math.max(hum.MaxHealth, 1) < 0.7
end

function Auto.registerResource(part)
	if Auto.nRes >= 600 or Registry.resources[part] then
		return
	end
	local nm = part.Name
	local pn = part.Parent and part.Parent.Name or ""
	local own = matchKW(nm, KW.resource)
	if own or (matchKW(pn, KW.resource) and matchKW(nm, KW.trunk)) then
		local sz = part.Size.Magnitude
		if sz < 3 or sz > 150 then
			return
		end
		local m = part:FindFirstAncestorOfClass("Model")
		if m and (m:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(m)) then
			return
		end
		Registry.resources[part] = { part = part, name = own and nm or pn }
		Auto.nRes = Auto.nRes + 1
	end
end

function Auto.home()
	if not Auto.homePos and Char.root then
		Auto.homePos = Char.root.Position
		for prompt, info in pairs(Registry.prompts) do
			if prompt.Parent and matchKW(info.object .. " " .. info.parentName, { "campfire", "base", "core", "bonfire" }) then
				local p = promptPosition(prompt)
				if p then
					Auto.homePos = p
					break
				end
			end
		end
	end
	return Auto.homePos
end

function Auto.waveOn()
	local home = Auto.home()
	if not home then
		return false
	end
	for model, info in pairs(Registry.humanoids) do
		if model.Parent and info.class == "enemy" and info.humanoid.Health > 0 then
			local r = enemyRoot(info)
			if r and (r.Position - home).Magnitude < 150 then
				return true
			end
		end
	end
	return false
end

function Auto.findResource()
	local pos = Char.root.Position
	local home = Auto.home()
	local best, bd
	for part, r in pairs(Registry.resources) do
		if part.Parent and not isBlocked(part) then
			local d = (part.Position - pos).Magnitude
			local dh = home and (part.Position - home).Magnitude or 0
			if d < 400 and dh < 600 and (not bd or d < bd) and not isUnsafePoint(part.Position) then
				best, bd = r, d
			end
		end
	end
	return best
end

function Auto.startGather(r)
	startTask({ kind = "gather", activity = "gather", label = "Khai thác: " .. r.name, target = r, timeout = 25, blockKey = r.part, started = os.clock(), evBefore = Rewards.eventCount })
end

function Auto.runGather(t)
	local r = t.target
	local part = r.part
	if not part.Parent then
		App.collected = App.collected + 1
		endTask("tài nguyên đã hết")
		return
	end
	local mypos = Char.root.Position
	local d = (part.Position - mypos).Magnitude
	local reach = 7 + math.min(part.Size.X, part.Size.Z) / 2
	if d > reach then
		setState("Đi tới " .. r.name)
		local res = Mover.step(part.Position, reach - 1, part)
		if res == "failed" then
			block(part, 120)
			endTask("kẹt")
		end
		return
	end
	Mover.stop()
	face(part.Position)
	local tool
	for _, tl in ipairs(getTools()) do
		if matchKW(tl.Name, KW.chopTool) then
			tool = tl
			break
		end
	end
	tool = tool or pickWeapon()
	if not tool then
		block(part, 60)
		endTask("không có công cụ khai thác")
		return
	end
	setState("Khai thác " .. r.name)
	pcall(function()
		if tool.Parent ~= Char.model then
			Char.humanoid:EquipTool(tool)
		end
	end)
	if os.clock() - (t.lastHit or 0) > 0.5 then
		t.lastHit = os.clock()
		pcall(function()
			tool:Activate()
		end)
	end
	if Rewards.eventCount > t.evBefore then
		t.evBefore = Rewards.eventCount
		t.gotSome = true
		App.collected = App.collected + 1
	end
	if os.clock() - t.started > 14 and not t.gotSome then
		block(part, 180)
		log("Khai thác '" .. r.name .. "' không có kết quả - bỏ qua")
		endTask("không hiệu quả")
	end
end

function Auto.defenseTick()
	local cfg = App.config
	local home = Auto.home()
	local pos = Char.root.Position
	local now = os.clock()
	if cfg.combat then
		local e = findEnemy(nil, 70)
		if e then
			startCombat(e)
			return true
		end
	end
	local wave = Auto.waveOn()
	local bestP, bd
	for prompt, info in pairs(Registry.prompts) do
		local txt = info.action .. " " .. info.object
		if prompt.Parent and prompt.Enabled and not isBlocked(prompt) and matchKW(txt, KW.buildWord) and not matchKW(txt .. " " .. info.parentName, { "robux", "r$" }) then
			local p = promptPosition(prompt)
			if p and (not home or (p - home).Magnitude < 120) then
				local d = (p - pos).Magnitude
				if not bd or d < bd then
					bestP, bd = info, d
				end
			end
		end
	end
	if bestP and not wave then
		log("Chuẩn bị xây/sửa công trình: " .. (bestP.object ~= "" and bestP.object or bestP.parentName))
		startPromptTask(bestP, "build")
		return true
	end
	if not wave and now - (Auto.lastBuild or 0) > 8 and (Auto.buildTries or 0) < 20 then
		for _, tl in ipairs(getTools()) do
			if matchKW(tl.Name, KW.buildTool) then
				Auto.lastBuild = now
				Auto.buildTries = (Auto.buildTries or 0) + 1
				log("Thử đặt công trình bằng Tool '" .. tl.Name .. "' (chỉ hiệu quả nếu game cho đặt bằng Tool)")
				pcall(function()
					Char.humanoid:EquipTool(tl)
					task.wait(0.1)
					tl:Activate()
				end)
				break
			end
		end
	end
	if home and wave and (pos - home).Magnitude > 45 then
		Auto.startExplore(home, "Về căn cứ phòng thủ")
		return true
	end
	local r = Auto.findResource()
	if r and cfg.farm then
		Auto.startGather(r)
		return true
	end
	return false
end

function Auto.setDrive(seat, th, st)
	pcall(function()
		seat.ThrottleFloat = th
		seat.SteerFloat = st
	end)
	pcall(function()
		seat.Throttle = th > 0.2 and 1 or (th < -0.2 and -1 or 0)
		seat.Steer = st > 0.2 and 1 or (st < -0.2 and -1 or 0)
	end)
end

function Auto.leaveSeat()
	local hum = Char.humanoid
	if hum and hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
		Auto.setDrive(hum.SeatPart, 0, 0)
		hum.Sit = false
		hum.Jump = true
	end
end

function Auto.nearestSeat(maxD)
	if not Char.root then
		return nil
	end
	local pos = Char.root.Position
	local best, bd
	for seat in pairs(Registry.seats) do
		if seat.Parent and seat:IsA("VehicleSeat") and seat.Occupant == nil and not isBlocked(seat) and not matchKW(seat.Name .. " " .. ancestryText(seat, 3), KW.travel) then
			local d = (seat.Position - pos).Magnitude
			if d <= maxD and (not bd or d < bd) then
				best, bd = seat, d
			end
		end
	end
	return best
end

function Auto.steer(seat, goal, t)
	local now = os.clock()
	local sp = seat.Position
	local to = Vector3.new(goal.X - sp.X, 0, goal.Z - sp.Z)
	local dist = to.Magnitude
	local look = seat.CFrame.LookVector
	local fwd = Vector3.new(look.X, 0, look.Z)
	if fwd.Magnitude < 0.01 or dist < 1 then
		return dist
	end
	fwd = fwd.Unit
	local dir = to.Unit
	local right = fwd:Cross(Vector3.yAxis)
	local side = right:Dot(dir)
	local ahead = fwd:Dot(dir)
	local speed = seat.AssemblyLinearVelocity.Magnitude
	if t.reverseUntil and now < t.reverseUntil then
		Auto.setDrive(seat, -0.8, -(t.reverseSteer or 1))
		return dist
	end
	if speed < 1.5 then
		t.stillSince = t.stillSince or now
	else
		t.stillSince = nil
	end
	if t.stillSince and now - t.stillSince > 2 and now - (t.driveStart or now) > 3 then
		t.reverseUntil = now + 1.4
		t.reverseSteer = side >= 0 and 1 or -1
		t.stillSince = nil
		Auto.setDrive(seat, -0.8, -t.reverseSteer)
		return dist
	end
	local list = { Char.model }
	local vm = seat:FindFirstAncestorOfClass("Model")
	if vm then
		list[#list + 1] = vm
	end
	rayParams.FilterDescendantsInstances = list
	local origin = sp + Vector3.new(0, 1, 0)
	local hit = Workspace:Raycast(origin, look * math.clamp(speed * 0.8 + 8, 10, 40), rayParams)
	local throttle = 1
	local steer = math.clamp(side * 2.2, -1, 1)
	if ahead < 0 then
		steer = side >= 0 and 1 or -1
		throttle = 0.5
	end
	if hit and hit.Distance < 14 then
		local rr = Workspace:Raycast(origin, (look + right * 0.6) * 18, rayParams)
		local rl = Workspace:Raycast(origin, (look - right * 0.6) * 18, rayParams)
		local dr = rr and rr.Distance or 18
		local dl = rl and rl.Distance or 18
		steer = dr >= dl and 1 or -1
		throttle = hit.Distance < 6 and 0.3 or 0.7
	end
	if dist < 60 then
		throttle = math.min(throttle, 0.6)
	end
	Auto.setDrive(seat, throttle, steer)
	return dist
end

function Auto.beginRide(goalPos, label, seat)
	startTask({ kind = "ride", activity = "ride", label = "Lái xe tới " .. label, goal = goalPos, seat = seat, phase = "board", timeout = 120, blockKey = seat })
end

function Auto.runRide(t)
	local hum = Char.humanoid
	local seat, goal = t.seat, t.goal
	if not seat or not seat.Parent then
		endTask("xe biến mất")
		return
	end
	if t.phase == "board" then
		if hum.SeatPart == seat then
			t.phase = "drive"
			t.driveStart = os.clock()
			log("Đã lên xe - bắt đầu lái")
			return
		end
		if seat.Occupant ~= nil then
			block(seat, 120)
			endTask("xe đã có người")
			return
		end
		setState("Đi tới xe")
		local r = Mover.step(seat.Position, 2.5, seat.Parent)
		if r == "failed" then
			block(seat, 180)
			Auto.rideCool = os.clock() + 30
			endTask("không tới được xe")
		end
		return
	end
	if hum.SeatPart ~= seat then
		endTask("rời xe")
		return
	end
	local dist = Auto.steer(seat, goal, t)
	setState(string.format("Đang lái xe (còn %d stud)", math.floor(dist)))
	if dist < 25 or os.clock() - t.driveStart > 100 then
		Auto.setDrive(seat, 0, 0)
		hum.Sit = false
		hum.Jump = true
		Auto.rideCool = os.clock() + 20
		log("Đã tới nơi - xuống xe")
		endTask("đã tới")
	end
end

function Auto.lootTick()
	Auto.leaveSeat()
	local now = os.clock()
	local old = App.settings.farmRadius
	App.settings.farmRadius = 700
	local c, kind = findCollectible(nil)
	App.settings.farmRadius = old
	if c then
		Auto.lootEmpty = nil
		if kind == "prompt" then
			startPromptTask(c, "collect")
		else
			startTouchTask(c, "collect")
		end
		return true
	end
	local p = findPrompt({ claim = true }, nil, 700)
	if p then
		Auto.lootEmpty = nil
		startPromptTask(p, "collect")
		return true
	end
	Auto.lootEmpty = Auto.lootEmpty or now
	if Auto.stage == "loot" and now - Auto.lootEmpty > 8 then
		Auto.stage = "fun"
		log("Đã nhặt hết vật phẩm miễn phí → vui chơi nhẹ nhàng (nhảy, đi dạo, emote)")
	end
	return false
end

function Auto.funTick(now)
	if now < (Auto.funNext or 0) then
		return
	end
	Auto.funNext = now + 2 + math.random() * 3
	local hum, root = Char.humanoid, Char.root
	local r = math.random()
	if r < 0.45 then
		hum.Jump = true
	elseif r < 0.85 then
		local ang = math.random() * math.pi * 2
		local p = root.Position + Vector3.new(math.cos(ang) * 10, 0, math.sin(ang) * 10)
		if not isUnsafePoint(p) then
			hum:MoveTo(p)
		end
	elseif now - (Auto.emoteAt or 0) > 25 then
		Auto.emoteAt = now
		pcall(function()
			local tcs = game:GetService("TextChatService")
			local ch = tcs:FindFirstChild("TextChannels") and tcs.TextChannels:FindFirstChild("RBXGeneral")
			if ch then
				ch:SendAsync("/e dance")
			end
		end)
	end
	setState("Vui chơi trên đỉnh (nhảy, đi dạo, emote)")
end

function Auto.pvpTick(t, info, weapon, ws, tpos, dist, now)
	local hum, root = Char.humanoid, Char.root
	local model = info.model
	local tr = model:FindFirstChild("HumanoidRootPart")
	local mypos = root.Position
	local vel = tr and tr.AssemblyLinearVelocity or Vector3.zero
	local flatVel = Vector3.new(vel.X, 0, vel.Z)
	local lead = tpos + flatVel * math.clamp(dist / 60, 0, 0.3)
	t.aimPos = lead
	t.autoRot = true
	hum.AutoRotate = false
	local myRatio = hum.Health / math.max(hum.MaxHealth, 1)
	local thRatio = info.humanoid.Health / math.max(info.humanoid.MaxHealth, 1)
	local others = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr ~= info.player and not isTeammate(plr) then
			local ch, _, r2 = playerParts(plr)
			if ch and (r2.Position - mypos).Magnitude < 40 then
				others = others + 1
			end
		end
	end
	if (myRatio < 0.35 and thRatio > myRatio) or (others >= 2 and myRatio < 0.7) then
		log("PvP: rút lui (yếu hơn đối thủ hoặc bị vây)")
		block(model, 25)
		Brain.combatPauseUntil = now + 8
		endTask("rút lui")
		return true
	end
	local toward = Vector3.new(lead.X - mypos.X, 0, lead.Z - mypos.Z)
	if toward.Magnitude < 0.1 then
		return false
	end
	local fwdU = toward.Unit
	local side = Vector3.new(-fwdU.Z, 0, fwdU.X)
	if now > (t.strafeUntil or 0) then
		t.strafeDir = (math.random() < 0.5) and 1 or -1
		t.strafeUntil = now + 0.7 + math.random()
	end
	local range = math.max(ws.range, 4)
	if recentLoss() > 0.08 and math.random() < 0.25 then
		hum.Jump = true
	end
	if dist > range * 1.1 then
		setState("PvP: áp sát " .. info.name)
		if dist < 45 and lineSafe(mypos, lead) then
			hum:MoveTo(lead + side * t.strafeDir * math.min(dist * 0.15, 3))
		else
			local res = Mover.step(lead, range * 0.7, model)
			if res == "failed" then
				block(model, 60)
				endTask("kẹt")
			end
		end
		return true
	end
	if Mover.goal then
		Mover.stop()
	end
	local want
	if dist < range * 0.5 then
		want = mypos - fwdU * 4 + side * t.strafeDir * 3
	else
		want = mypos + side * t.strafeDir * 4
	end
	if not isUnsafePoint(want) then
		hum:MoveTo(want)
	end
	local lk = root.CFrame.LookVector
	local facing = Vector3.new(lk.X, 0, lk.Z)
	if facing.Magnitude > 0.01 and facing.Unit:Dot(fwdU) < 0.85 then
		face(lead)
		return true
	end
	return false
end

function Auto.scanPhase()
	local now = os.clock()
	if now - Profile.phaseAt >= 2 then
		Profile.phaseAt = now
		local waitTx
		local n = 0
		for obj in pairs(Quest.textObjs) do
			if obj.Parent and guiVisible(obj) then
				n = n + 1
				if n > 500 then
					break
				end
				local tx = textOf(obj)
				if #tx > 0 and #tx < 120 and matchKW(tx, KW.waitText) then
					waitTx = tx
					break
				end
			end
		end
		local prevPhase = Profile.phase
		Profile.phase = waitTx and "waiting" or "playing"
		if prevPhase == "waiting" and Profile.phase == "playing" then
			Auto.stage = "climb"
			Auto.done = {}
			Auto.reachedNum = 0
			log("Vòng mới bắt đầu → leo lại từ đầu")
		end
		Profile.phaseWhy = waitTx or ""
	end
	if now - Profile.btnAt >= 4 then
		Profile.btnAt = now
		local found
		for _, b in ipairs(guiButtons()) do
			if b.cat == "start" then
				found = b
				break
			end
		end
		Profile.playBtn = found
	end
end

function Auto.idleState()
	if Profile.playBtn then
		setState("⚠ Cần bấm nút '" .. Profile.playBtn.label .. "' để vào game")
	elseif Profile.phase == "waiting" then
		setState("Chờ vòng mới: " .. string.sub(Profile.phaseWhy, 1, 40))
	else
		setState("Chờ mục tiêu")
	end
end

local function questDecide()
	Quest.update(false)
	if App.mode == "win" or App.mode == "pvp" then
		return false
	end
	local radius = App.settings.promptRadius
	local done = Quest.firstComplete()
	if done then
		local tries = Quest.claimTries[done.text] or 0
		if tries >= 3 then
			Quest.ignored[done.text] = true
			notifyOnce("claimfail:" .. done.text, "Nhiệm vụ đã đủ tiến độ nhưng không nhận thưởng được qua prompt - có thể cần bấm nút GUI thủ công: " .. string.sub(done.text, 1, 80))
			return false
		end
		local p = findPrompt({ claim = true, quest = true }, done.target and done.target.words, radius)
		if p then
			Quest.claimTries[done.text] = tries + 1
			startPromptTask(p, "claim")
			return true
		end
		notifyOnce("claimnone:" .. done.text, "Nhiệm vụ đủ tiến độ nhưng không thấy prompt trả nhiệm vụ trong phạm vi: " .. string.sub(done.text, 1, 80))
		Quest.ignored[done.text] = true
		return false
	end
	local cur = Quest.current
	if cur then
		if cur.target.kind == "talk" then
			local p = findPrompt({ quest = true, claim = true, talk = true, other = true }, cur.target.words, radius)
			if p and nameMatches(p.object .. " " .. p.parentName .. " " .. ancestryText(p.prompt, 2), cur.target.words) then
				startPromptTask(p, "talk")
				return true
			end
		end
		return false
	end
	if #Quest.lines == 0 and (Quest.blindTries or 0) < 3 then
		local p = findPrompt({ quest = true }, nil, radius)
		if p then
			Quest.blindTries = (Quest.blindTries or 0) + 1
			startPromptTask(p, "quest")
			return true
		end
	end
	return false
end

local function chooseTask()
	local now = os.clock()
	local cfg = App.config
	if cfg.rescue then
		local r = findRescue(App.settings.promptRadius)
		if r and not findEnemy(nil, 14) then
			log("Chuẩn bị cứu đồng đội: " .. r.name)
			startRescue(r)
			return
		end
	end
	if cfg.combat and (modeAllows("farm") or App.mode == "win") then
		local e = findEnemy(nil, App.settings.defend)
		if e then
			startCombat(e)
			return
		end
	end
	if cfg.win and App.mode == "win" then
		if Auto.stage == "climb" then
			local g = Auto.findGoal()
			if g then
				log("Chuẩn bị chạy tới " .. (g.kind == "finish" and "đích " or "checkpoint ") .. g.name)
				Auto.startGoal(g)
				return
			end
			if next(Registry.goals) ~= nil then
				Auto.stage = "loot"
				Auto.stageAt = now
				Auto.lootEmpty = nil
				log("Đã hoàn thành mọi checkpoint/đích → chuyển sang nhặt vật phẩm miễn phí")
			end
		end
		if Auto.stage ~= "climb" and Auto.lootTick() then
			return
		end
	end
	if cfg.defense and App.mode == "defense" then
		if Auto.defenseTick() then
			return
		end
	end
	if cfg.combat and modeAllows("pvp") and now >= Brain.combatPauseUntil then
		local ratio = Char.humanoid.Health / math.max(Char.humanoid.MaxHealth, 1)
		local pe = findPlayerTarget(App.mode == "pvp" and 2000 or App.settings.aggro * 1.5)
		if pe and ratio > 0.4 then
			log("PvP: tấn công đối thủ " .. pe.name)
			startCombat(pe)
			return
		end
	end
	for _, mod in ipairs(Strategy.order) do
		if mod == "quest" and cfg.quest then
			if questDecide() then
				return
			end
		elseif mod == "combat" and cfg.combat and modeAllows("farm") and now >= Brain.combatPauseUntil then
			local words = Quest.filter("combat")
			local e = nil
			if words then
				e = findEnemy(words, App.settings.aggro * 2)
			end
			if not e then
				e = findEnemy(nil, App.settings.aggro)
			end
			if e then
				startCombat(e)
				return
			end
		elseif mod == "farm" and cfg.farm and modeAllows("farm") then
			local c, kind = findCollectible(Quest.filter("farm"))
			if c then
				if kind == "prompt" then
					startPromptTask(c, "collect")
				else
					startTouchTask(c, "collect")
				end
				return
			end
		end
	end
	if cfg.quest or cfg.farm or cfg.combat then
		local s, kind = findStarter()
		if s then
			if kind == "prompt" then
				startPromptTask(s, "start")
			else
				startTouchTask(s, "start")
			end
			return
		end
	end
	if cfg.travel and not Brain.task and now >= Travel.cooldownUntil then
		if not Travel.pending and Mover.noPathGoal and now - Mover.noPathAt < 30 and (Mover.noPathGoal - Char.root.Position).Magnitude > 100 then
			Travel.pending = Mover.noPathGoal
			Travel.why = "đích bị ngăn cách bởi nước/vực"
		end
		Mover.noPathGoal = nil
		if not Travel.pending and Brain.idleSince and now - Brain.idleSince > 15 then
			local rt = pickRemoteTarget()
			if rt then
				Travel.pending = rt.pos
				Travel.why = "khu vực khác có " .. rt.label
			end
		end
		if Travel.pending then
			log("Chuẩn bị di chuyển: " .. Travel.why)
			startTravel(Travel.pending)
		end
	end
	if not Brain.task and not Profile.playBtn and Profile.phase ~= "waiting" and Brain.idleSince and now - Brain.idleSince > 6 then
		local p = Auto.pickExploreTarget()
		if p then
			log("Không có mục tiêu → khám phá khu vực mới để tìm việc")
			Auto.startExplore(p)
		end
	end
end

local function survival()
	local hum = Char.humanoid
	local now = os.clock()
	local ratio = hum.Health / math.max(hum.MaxHealth, 1)
	if App.config.item and ratio < 0.45 and now >= Brain.healCd then
		local tool = pickByRole("heal")
		if tool then
			useHeal(tool)
			return true
		end
	end
	local t = Brain.task
	if ratio < 0.25 and now >= Brain.noRetreatUntil and (not t or t.kind ~= "retreat") then
		local threat = findEnemy(nil, 35)
		if threat then
			endTask("rút lui")
			startRetreat(threat)
		end
	end
	return false
end

local buildAnalysis

local function adapt()
	Brain.lastAdapt = os.clock()
	if #Stats.list == 0 then
		collectStats()
	end
	App.hazardCount = countTable(Registry.hazards)
	local at = Brain.activityTime
	local function rate(a)
		local secs = at[a] or 0
		if Brain.activity == a then
			secs = secs + (os.clock() - Brain.actStart)
		end
		if secs < 60 then
			return nil
		end
		return (Rewards.events[a] or 0) / (secs / 60)
	end
	local rc, rf = rate("combat"), rate("farm")
	if rc and rf then
		local newOrder = nil
		if rf > rc * 1.2 then
			newOrder = { "quest", "farm", "combat" }
		elseif rc > rf * 1.2 then
			newOrder = { "quest", "combat", "farm" }
		end
		if newOrder and table.concat(newOrder, ",") ~= table.concat(Strategy.order, ",") then
			Strategy.order = newOrder
			log(string.format("Điều chỉnh chiến thuật: ưu tiên %s (lần tăng chỉ số/phút: chiến đấu %.1f, thu thập %.1f)", newOrder[2] == "farm" and "Thu thập" or "Chiến đấu", rc, rf))
		end
	end
	App.analysisDirty = true
end

local function runTask()
	local t = Brain.task
	if os.clock() - t.started > t.timeout then
		if t.kind == "retreat" then
			if Char.humanoid.Health <= t.startHp + 1 then
				notifyOnce("noregen", "Không thấy hồi máu tự nhiên khi rút lui - tiếp tục hoạt động thận trọng")
				Brain.noRetreatUntil = os.clock() + 90
			end
		else
			local info = t.info
			local target = t.blockKey or (info and (info.model or info.prompt or info.part or info.tool))
			block(target, 60)
			log("Quá thời gian: " .. t.label .. " - chuyển mục tiêu")
		end
		endTask("timeout")
		return
	end
	if t.kind == "combat" then
		runCombat(t)
	elseif t.kind == "touch" then
		runTouch(t)
	elseif t.kind == "prompt" then
		runPrompt(t)
	elseif t.kind == "retreat" then
		runRetreat(t)
	elseif t.kind == "rescue" then
		runRescue(t)
	elseif t.kind == "travel" then
		runTravel(t)
	elseif t.kind == "goal" then
		Auto.runGoal(t)
	elseif t.kind == "explore" then
		Auto.runExplore(t)
	elseif t.kind == "ride" then
		Auto.runRide(t)
	elseif t.kind == "gather" then
		Auto.runGather(t)
	elseif t.kind == "click" then
		Auto.runClick(t)
	end
end

local function brainStep()
	if not charAlive() then
		setState("Chờ hồi sinh")
		if Brain.task then
			endTask("nhân vật chết")
		end
		Mover.reset()
		return 0.5
	end
	recordHealth()
	local allowW = Brain.task ~= nil and Brain.task.kind == "travel"
	if allowW ~= App.allowWater then
		App.allowWater = allowW
		SafeCache = {}
	end
	if hazardGuard() then
		return 0.3
	end
	pcall(Auto.scanPhase)
	local now = os.clock()
	local cpos = Char.root.Position
	if Brain.lastPos and Brain.lastModel == Char.model and (cpos - Brain.lastPos).Magnitude > 200 and now - (Brain.lastRescan or 0) > 30 and not App.scanning and App.rescan then
		Brain.lastRescan = now
		log("Phát hiện dịch chuyển/đổi map → quét lại dữ liệu")
		Auto.done = {}
		Auto.reachedNum = 0
		Auto.visited = {}
		Brain.blocked = setmetatable({}, { __mode = "k" })
		Auto.stage = "climb"
		task.spawn(App.rescan)
	end
	Brain.lastPos, Brain.lastModel = cpos, Char.model
	if now - Profile.lastDetect > 40 and not App.scanning then
		Profile.lastDetect = now
		pcall(detectCaps)
		pcall(Auto.readState)
	end
	if now - Brain.lastAdapt > 60 then
		adapt()
	end
	local t = Brain.task
	if t and App.config.combat and modeAllows("farm") and t.kind ~= "combat" and t.kind ~= "retreat" and not (t.arrived and t.purpose == "start") and t.phase ~= "verify" then
		local e = findEnemy(nil, 18)
		if e then
			log("Phát hiện kẻ địch gần (" .. e.name .. ") - chuyển sang chiến đấu")
			endTask("gián đoạn")
			startCombat(e)
		end
	end
	if survival() then
		return 0.15
	end
	if not Brain.task and now >= Brain.nextChoose then
		chooseTask()
		if not Brain.task then
			if App.config.gui then
				pcall(guiHintStep)
			end
			Brain.nextChoose = now + 1
		end
	end
	if Brain.task then
		runTask()
		return 0.15
	end
	Brain.idleSince = Brain.idleSince or now
	Auto.idleState()
	if App.mode == "win" and Auto.stage == "fun" and App.config.fun then
		Auto.funTick(now)
	end
	if now - (Brain.lastAfk or 0) > 45 then
		Brain.lastAfk = now
		Char.humanoid.Jump = true
	end
	if now - Brain.idleSince > 20 then
		notifyOnce("idle" .. math.floor(now / 300), "Không tìm thấy mục tiêu khả dụng trong phạm vi hiện tại (theo module đang bật). Có thể cần thao tác thủ công hoặc di chuyển sang khu vực khác.")
	end
	return 0.5
end

local function brainLoop(myId)
	while App.alive and App.running and App.runId == myId do
		local ok, res = pcall(brainStep)
		local waitT = 0.15
		if not ok then
			Brain.errors = Brain.errors + 1
			log("Lỗi vòng điều khiển: " .. tostring(res))
			pcall(endTask, "lỗi")
			Brain.errAt = os.clock()
			if Brain.errors >= 10 then
				Brain.restarts = (Brain.restarts or 0) + 1
				if Brain.restarts > 3 then
					log("Lỗi liên tiếp quá nhiều - tự dừng an toàn")
					App.running = false
					break
				end
				log("Lỗi liên tiếp - tự khôi phục (" .. Brain.restarts .. "/3)")
				Brain.blocked = setmetatable({}, { __mode = "k" })
				Brain.healthLog = {}
				SafeCache = {}
				pcall(Mover.reset)
				Brain.errors = 0
				waitT = 3
			else
				waitT = 1
			end
		else
			Brain.errors = 0
			if (Brain.restarts or 0) > 0 and os.clock() - (Brain.errAt or 0) > 120 then
				Brain.restarts = 0
			end
			if type(res) == "number" then
				waitT = res
			end
		end
		task.wait(waitT)
	end
	if App.runId == myId then
		pcall(endTask, "dừng")
		pcall(Mover.stop)
		setState("Dừng")
	end
end

local function summarizeHumanoids()
	local s = { enemy = 0, npc = 0, unknown = 0, names = { enemy = {}, npc = {}, unknown = {} }, evidence = {}, evCount = 0 }
	for model, info in pairs(Registry.humanoids) do
		if model.Parent then
			s[info.class] = s[info.class] + 1
			local nm = s.names[info.class]
			nm[info.name] = (nm[info.name] or 0) + 1
			if info.class == "enemy" and info.evidence[1] and not s.evidence[info.name] and s.evCount < 4 then
				s.evidence[info.name] = info.evidence[1]
				s.evCount = s.evCount + 1
			end
		end
	end
	return s
end

local function topNames(map, limit)
	local arr = {}
	for k, v in pairs(map) do
		arr[#arr + 1] = { k, v }
	end
	table.sort(arr, function(a, b)
		return a[2] > b[2]
	end)
	local out = {}
	for i = 1, math.min(limit, #arr) do
		out[#out + 1] = arr[i][1] .. (arr[i][2] > 1 and (" x" .. arr[i][2]) or "")
	end
	if #arr > limit then
		out[#out + 1] = "... (+" .. (#arr - limit) .. " loại)"
	end
	return table.concat(out, ", ")
end

local function promptSummary()
	local byKind = {}
	for prompt, info in pairs(Registry.prompts) do
		if prompt.Parent then
			local b = byKind[info.kind]
			if not b then
				b = { n = 0, samples = {}, seen = {} }
				byKind[info.kind] = b
			end
			b.n = b.n + 1
			local s = info.action ~= "" and info.action or "?"
			if info.object ~= "" then
				s = s .. " (" .. info.object .. ")"
			else
				s = s .. " @" .. info.parentName
			end
			if not b.seen[s] and #b.samples < 6 then
				b.seen[s] = true
				b.samples[#b.samples + 1] = s
			end
		end
	end
	return byKind
end

local function touchSummary()
	local byKind = {}
	for part, info in pairs(Registry.touch) do
		if part.Parent then
			local b = byKind[info.kind]
			if not b then
				b = { n = 0, samples = {}, seen = {} }
				byKind[info.kind] = b
			end
			b.n = b.n + 1
			if not b.seen[info.name] and #b.samples < 6 then
				b.seen[info.name] = true
				b.samples[#b.samples + 1] = info.name
			end
		end
	end
	return byKind
end

local function validCount(t)
	local n = 0
	for k in pairs(t) do
		if typeof(k) == "Instance" and k.Parent then
			n = n + 1
		end
	end
	return n
end

local function buildStrategy()
	local notes = {}
	local hs = summarizeHumanoids()
	local weapon = pickWeapon()
	local ps = promptSummary()
	local ts = touchSummary()
	local collectN = (ts.collect and ts.collect.n or 0) + (ps.collect and ps.collect.n or 0) + validCount(Registry.tools)
	local questN = (ps.quest and ps.quest.n or 0) + (ps.claim and ps.claim.n or 0)
	local startN = (ps.start and ps.start.n or 0) + (ts.start and ts.start.n or 0)
	if weapon and hs.enemy > 0 then
		notes[#notes + 1] = "[SẴN SÀNG] Auto Combat: " .. hs.enemy .. " mục tiêu có dấu hiệu kẻ địch, dùng Tool '" .. weapon.Name .. "' (hiệu quả sẽ được xác minh qua máu mục tiêu)."
	elseif weapon then
		notes[#notes + 1] = "[CHỜ DỮ LIỆU] Auto Combat: có Tool '" .. weapon.Name .. "' nhưng chưa xác định kẻ địch; sẽ tự giao chiến khi phát hiện hoặc khi nhiệm vụ nêu tên mục tiêu."
	else
		notes[#notes + 1] = "[KHÔNG KHẢ DỤNG] Auto Combat: không có Tool để kích hoạt đòn đánh từ client."
	end
	if questN > 0 then
		notes[#notes + 1] = "[SẴN SÀNG] Auto Quest: " .. questN .. " prompt nhiệm vụ/trả thưởng; đọc tiến độ từ UI để chọn mục tiêu."
	elseif #Quest.lines > 0 then
		notes[#notes + 1] = "[MỘT PHẦN] Auto Quest: đọc được " .. #Quest.lines .. " dòng nhiệm vụ trên UI nhưng không thấy prompt nhận/trả nhiệm vụ."
	else
		notes[#notes + 1] = "[CHƯA RÕ] Auto Quest: chưa thấy prompt hoặc UI nhiệm vụ; sẽ tiếp tục theo dõi UI khi chạy."
	end
	if collectN > 0 then
		notes[#notes + 1] = "[SẴN SÀNG] Auto Farm: " .. collectN .. " đối tượng có dấu hiệu thu thập được (vùng chạm/prompt/Tool rơi); kết quả xác minh qua thay đổi vật thể hoặc chỉ số."
	else
		notes[#notes + 1] = "[CHƯA RÕ] Auto Farm: chưa thấy đối tượng thu thập trong vùng đã tải."
	end
	local heal = pickByRole("heal")
	local buff = pickByRole("buff")
	if heal or buff then
		notes[#notes + 1] = "[SẴN SÀNG] Auto Item: " .. (heal and ("hồi máu '" .. heal.Name .. "' khi máu < 45%") or "") .. ((heal and buff) and "; " or "") .. (buff and ("tăng cường '" .. buff.Name .. "' khi vào giao tranh (30 giây/lần)") or "") .. "."
	else
		notes[#notes + 1] = "[KHÔNG KHẢ DỤNG] Auto Item: không có Tool mang dấu hiệu hồi máu/tăng cường trong Backpack."
	end
	if startN > 0 then
		notes[#notes + 1] = "[SẴN SÀNG] Tự vào màn: " .. startN .. " điểm bắt đầu; chỉ dùng khi không còn mục tiêu khác, xác nhận qua dịch chuyển/kẻ địch mới/đổi đội."
	else
		notes[#notes + 1] = "[CHƯA RÕ] Tự vào màn: không thấy prompt/vùng chạm bắt đầu."
	end
	if hs.enemy == 0 and collectN > 0 then
		Strategy.order = { "quest", "farm", "combat" }
	else
		Strategy.order = { "quest", "combat", "farm" }
	end
	local orderNames = {}
	for _, m in ipairs(Strategy.order) do
		orderNames[#orderNames + 1] = ({ quest = "Nhiệm vụ", combat = "Chiến đấu", farm = "Thu thập" })[m]
	end
	notes[#notes + 1] = "Thứ tự ưu tiên: " .. table.concat(orderNames, " → ") .. " → Vào màn. Luôn tự vệ trong bán kính " .. App.settings.defend .. " stud khi Auto Combat bật."
	notes[#notes + 1] = "An toàn: hồi máu < 45%, né khi mất > 20% máu trong 2.5 giây, rút lui khi < 25% và không có vật phẩm; tạm ngưng chủ động giao chiến 90 giây nếu chết 3 lần trong 3 phút."
	notes[#notes + 1] = "Chống lặp: mục tiêu thất bại bị loại tạm thời (thời hạn tăng dần), mỗi mục tiêu có giới hạn thời gian; vũ khí/kỹ năng/vật phẩm không có hiệu quả xác minh sẽ bị ngừng dùng."
	notes[#notes + 1] = "Tiết kiệm tài nguyên: không tự mua, nâng cấp hay gọi RemoteEvent; chỉ đi bộ (không dịch chuyển tức thời)."
	notes[#notes + 1] = "Thích ứng: mỗi 60 giây đo số lần tăng chỉ số/phút theo hoạt động để đổi thứ tự Chiến đấu/Thu thập."
	Strategy.notes = notes
	Strategy.built = true
end

local function scanRemotes()
	local r = { total = 0, cats = { combat = {}, quest = {}, economy = {}, stage = {} } }
	local ok, list = pcall(function()
		return ReplicatedStorage:GetDescendants()
	end)
	if ok then
		for i, d in ipairs(list) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d.ClassName == "UnreliableRemoteEvent" then
				r.total = r.total + 1
				local n = d.Name
				local cat = (matchKW(n, KW.remoteCombat) and "combat") or (matchKW(n, KW.remoteQuest) and "quest") or (matchKW(n, KW.remoteEconomy) and "economy") or (matchKW(n, KW.remoteStage) and "stage")
				if cat and #r.cats[cat] < 6 then
					table.insert(r.cats[cat], n)
				end
			end
			if i % 800 == 0 then
				task.wait()
			end
		end
	end
	App.remotes = r
end

local function scanGuiButtons()
	local res = { start = {}, quest = {}, claim = {}, shop = {}, total = 0 }
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, o in ipairs(pg:GetDescendants()) do
			if (o:IsA("TextButton") or o:IsA("ImageButton")) and not (UI.gui and o:IsDescendantOf(UI.gui)) then
				res.total = res.total + 1
				local txt = o.Name
				local label = o.Name
				if o:IsA("TextButton") then
					txt = o.Text .. " " .. o.Name
					if o.Text ~= "" then
						label = o.Text
					end
				end
				local cat = (matchKW(txt, KW.claim) and "claim") or (matchKW(txt, KW.quest) and "quest") or (matchStart(txt) and "start") or ((matchKW(txt, KW.shop) or matchKW(txt, KW.upgrade)) and "shop")
				if cat and #res[cat] < 6 then
					table.insert(res[cat], label)
				end
			end
		end
	end
	App.guiButtons = res
end

local function fetchGameInfo()
	if App.gameInfo and not App.gameInfo.failed then
		return
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if ok and type(info) == "table" then
		local desc = tostring(info.Description or "")
		desc = string.gsub(desc, "[\r\n]+", " ")
		if #desc > 400 then
			desc = string.sub(desc, 1, 400) .. "..."
		end
		App.gameInfo = { name = tostring(info.Name or "?"), desc = desc }
	else
		App.gameInfo = { failed = true }
	end
end

buildAnalysis = function()
	local L = {}
	local C, D, U, N = "XÁC ĐỊNH", "DẤU HIỆU", "CHƯA RÕ", "KHÔNG HỖ TRỢ"
	local function H(t)
		L[#L + 1] = ""
		L[#L + 1] = "■ " .. t
	end
	local function A(tag, t)
		L[#L + 1] = "[" .. tag .. "] " .. t
	end
	refreshCharacter()
	local hs = summarizeHumanoids()
	local ps = promptSummary()
	local ts = touchSummary()
	local gb = App.guiButtons or { start = {}, quest = {}, claim = {}, shop = {}, total = 0 }
	local rm = App.remotes or { total = 0, cats = { combat = {}, quest = {}, economy = {}, stage = {} } }
	L[#L + 1] = "Chú thích: XÁC ĐỊNH = quan sát trực tiếp | DẤU HIỆU = suy từ tên/thẻ/thuộc tính, được xác minh khi chạy | CHƯA RÕ = thiếu dữ liệu | KHÔNG HỖ TRỢ = client không thực hiện được."
	H("1. Cơ chế & luật chơi")
	local gi = App.gameInfo
	if gi and gi.name then
		A(C, "Trải nghiệm: " .. gi.name .. " (PlaceId " .. tostring(game.PlaceId) .. ")")
		if gi.desc ~= "" then
			A(C, "Mô tả của nhà phát triển: " .. gi.desc)
		end
	else
		A(U, "Không lấy được thông tin trang game.")
	end
	local teams = {}
	for _, tm in ipairs(TeamsService:GetTeams()) do
		teams[#teams + 1] = tm.Name
	end
	if #teams > 0 then
		A(C, "Đội: " .. table.concat(teams, ", ") .. " | Bạn: " .. (LocalPlayer.Team and LocalPlayer.Team.Name or "không có"))
	else
		A(C, "Game không dùng hệ thống Team.")
	end
	A(C, string.format("Đối tượng quan sát được: %d ProximityPrompt, %d vùng chạm (TouchInterest), %d ClickDetector, %d Dialog, %d Humanoid không phải người chơi, %d Tool rơi trên map.", validCount(Registry.prompts), validCount(Registry.touch), validCount(Registry.clicks), validCount(Registry.dialogs), hs.enemy + hs.npc + hs.unknown, validCount(Registry.tools)))
	local okS, streaming = pcall(function()
		return Workspace.StreamingEnabled
	end)
	if okS and streaming then
		A(C, "StreamingEnabled bật: client chỉ thấy khu vực đã tải quanh nhân vật; dữ liệu được bổ sung dần khi di chuyển.")
	end
	A(U, "Luật thắng/thua, công thức sát thương và phần thưởng nằm trên server; chỉ suy ra được qua thay đổi quan sát khi chạy.")
	H("2. Bắt đầu & tham gia màn chơi")
	local any2 = false
	if ps.start then
		any2 = true
		A(D, ps.start.n .. " prompt bắt đầu/tham gia: " .. table.concat(ps.start.samples, "; "))
	end
	if ts.start then
		any2 = true
		A(D, ts.start.n .. " vùng chạm dạng cổng/hàng chờ: " .. table.concat(ts.start.samples, ", "))
	end
	if #gb.start > 0 then
		any2 = true
		A(N, "Nút GUI liên quan bắt đầu (cần bấm tay): " .. table.concat(gb.start, ", "))
	end
	if #rm.cats.stage > 0 then
		any2 = true
		A(C, "Remote liên quan màn chơi: " .. table.concat(rm.cats.stage, ", ") .. " (không gọi vì không biết tham số server chấp nhận)")
	end
	if not any2 then
		A(U, "Không tìm thấy cơ chế bắt đầu màn trong dữ liệu client hiện có.")
	end
	H("3. Nhiệm vụ & điều kiện hoàn thành")
	local any3 = false
	if ps.quest then
		any3 = true
		A(D, ps.quest.n .. " prompt nhận nhiệm vụ: " .. table.concat(ps.quest.samples, "; "))
	end
	if ps.claim then
		any3 = true
		A(D, ps.claim.n .. " prompt trả/nhận thưởng: " .. table.concat(ps.claim.samples, "; "))
	end
	if #Quest.lines > 0 then
		any3 = true
		for i, l in ipairs(Quest.lines) do
			if i > 5 then
				break
			end
			local prog = (l.cur and l.max) and (" [" .. l.cur .. "/" .. l.max .. "]") or ""
			local tgt = l.target and (" → mục tiêu: " .. l.target.kind) or " → chưa khớp đối tượng nào trên map"
			A(C, "UI nhiệm vụ: " .. string.sub(l.text, 1, 100) .. prog .. tgt)
		end
	end
	if #gb.quest > 0 or #gb.claim > 0 then
		any3 = true
		local all = {}
		for _, v in ipairs(gb.quest) do
			all[#all + 1] = v
		end
		for _, v in ipairs(gb.claim) do
			all[#all + 1] = v
		end
		A(N, "Nút GUI nhiệm vụ/nhận thưởng (cần bấm tay): " .. table.concat(all, ", "))
	end
	if #rm.cats.quest > 0 then
		any3 = true
		A(C, "Remote nhiệm vụ: " .. table.concat(rm.cats.quest, ", ") .. " (không gọi)")
	end
	if not any3 then
		A(U, "Chưa thấy hệ thống nhiệm vụ trong dữ liệu client.")
	end
	H("4. Chiến đấu & chỉ số nhân vật")
	local hum = Char.humanoid
	if hum then
		local jump = hum.UseJumpPower and ("JumpPower " .. fmtNum(hum.JumpPower)) or ("JumpHeight " .. string.format("%.1f", hum.JumpHeight))
		A(C, string.format("Nhân vật: Máu %d/%d, WalkSpeed %.1f, %s", math.floor(hum.Health), math.floor(hum.MaxHealth), hum.WalkSpeed, jump))
	else
		A(U, "Chưa có nhân vật để đọc chỉ số.")
	end
	if hs.enemy > 0 then
		A(D, hs.enemy .. " Humanoid có dấu hiệu kẻ địch: " .. topNames(hs.names.enemy, 8))
		local evs = {}
		for name, ev in pairs(hs.evidence) do
			evs[#evs + 1] = name .. ": " .. ev
		end
		A(D, "Căn cứ: " .. table.concat(evs, "; "))
	else
		A(U, "Không có Humanoid mang dấu hiệu kẻ địch trong vùng đã tải.")
	end
	if hs.unknown > 0 then
		A(U, hs.unknown .. " Humanoid chưa phân loại (không tự tấn công trừ khi nhiệm vụ nêu tên): " .. topNames(hs.names.unknown, 6))
	end
	local weaponList = {}
	for _, tool in ipairs(getTools()) do
		local s = toolStat(tool)
		if s.role == "weapon" or s.role == "unknown" then
			weaponList[#weaponList + 1] = tool.Name .. (s.ineffective and " (không hiệu quả)" or (s.hits > 0 and " (đã xác minh)" or ""))
		end
	end
	if #weaponList > 0 then
		A(D, "Tool có thể dùng tấn công: " .. table.concat(weaponList, ", "))
	else
		A(N, "Không có Tool tấn công: client không thể tự gây sát thương.")
	end
	A(N, "Đòn đánh bằng phím/click không qua Tool và vũ khí tầm xa đọc vị trí chuột: client script không giả lập được input; chỉ dùng Tool:Activate() và xác minh qua máu mục tiêu.")
	if #rm.cats.combat > 0 then
		A(C, "Remote chiến đấu: " .. table.concat(rm.cats.combat, ", ") .. " (không gọi)")
	end
	H("5. Di chuyển, né tránh & NPC")
	A(C, "Di chuyển bằng Humanoid:MoveTo + PathfindingService, tự nhảy khi kẹt. Trọng lực: " .. fmtNum(Workspace.Gravity))
	if ts.hazard then
		A(D, ts.hazard.n .. " vùng nguy hiểm (tránh khi chọn mục tiêu): " .. table.concat(ts.hazard.samples, ", "))
	end
	if hs.npc > 0 then
		A(D, hs.npc .. " NPC có prompt/hội thoại: " .. topNames(hs.names.npc, 8))
	end
	if ps.talk then
		A(D, "Prompt trò chuyện: " .. table.concat(ps.talk.samples, "; "))
	end
	local nd = validCount(Registry.dialogs)
	if nd > 0 then
		A(N, nd .. " Dialog cổ điển: client script không tự chọn lựa chọn hội thoại.")
	end
	local nc = validCount(Registry.clicks)
	if nc > 0 then
		local cs, seen = {}, {}
		for cd, info in pairs(Registry.clicks) do
			if cd.Parent and not seen[info.name] and #cs < 5 then
				seen[info.name] = true
				cs[#cs + 1] = info.name
			end
		end
		A(Auto.clickFnGet() and C or N, nc .. " ClickDetector (" .. table.concat(cs, ", ") .. "): " .. (Auto.clickFnGet() and "tự click khi bật Auto Click." or "môi trường này không hỗ trợ click tự động."))
	end
	H("6. Vật phẩm, trang bị & kỹ năng")
	local tl = {}
	for _, tool in ipairs(getTools()) do
		local s = toolStat(tool)
		tl[#tl + 1] = tool.Name .. " [" .. (ROLE_NAMES[s.role] or s.role) .. "]"
	end
	if #tl > 0 then
		A(D, "Tool trong Backpack/đang cầm: " .. table.concat(tl, ", "))
	else
		A(C, "Backpack trống.")
	end
	local dt = validCount(Registry.tools)
	if dt > 0 then
		A(C, dt .. " Tool rơi trên map (có thể nhặt bằng cách chạm).")
	end
	A(N, "Kỹ năng gán phím tắt (Q/E/Z/X...) do script của game xử lý input: không giả lập được.")
	if ps.shop then
		A(D, ps.shop.n .. " prompt cửa hàng/nâng cấp: " .. table.concat(ps.shop.samples, "; ") .. " (không tự dùng để tránh tiêu tài nguyên)")
	end
	H("7. Phần thưởng, kinh nghiệm, tiền tệ & nâng cấp")
	if #Stats.list > 0 then
		local sl = {}
		for _, e in ipairs(Stats.list) do
			if #sl < 14 then
				local v = readStat(e)
				sl[#sl + 1] = e.name .. " = " .. (v and fmtNum(v) or "?") .. " [" .. e.kind .. ", " .. e.source .. "]"
			end
		end
		A(C, "Chỉ số theo dõi: " .. table.concat(sl, "; "))
	else
		A(U, "Không thấy leaderstats/giá trị số trên Player: không đo được phần thưởng.")
	end
	local anyR = false
	for act, map in pairs(Rewards.byActivity) do
		local parts = {}
		for k, v in pairs(map) do
			parts[#parts + 1] = k .. " " .. (v > 0 and "+" or "") .. fmtNum(v)
		end
		if #parts > 0 then
			anyR = true
			A(C, "Quan sát khi " .. (ACTIVITY_NAMES[act] or act) .. ": " .. table.concat(parts, ", ") .. " (tương quan theo thời điểm)")
		end
	end
	if not anyR then
		A(U, "Chưa có thay đổi chỉ số nào được ghi nhận.")
	end
	if #gb.shop > 0 then
		A(N, "Nút GUI cửa hàng/nâng cấp (không tự bấm): " .. table.concat(gb.shop, ", "))
	end
	if #rm.cats.economy > 0 then
		A(C, "Remote kinh tế/nâng cấp: " .. table.concat(rm.cats.economy, ", ") .. " (không gọi)")
	end
	H("8. Cày tài nguyên & phát triển nhân vật")
	if ts.collect then
		A(D, ts.collect.n .. " vùng chạm thu thập: " .. table.concat(ts.collect.samples, ", "))
	end
	if ps.collect then
		A(D, ps.collect.n .. " prompt thu thập: " .. table.concat(ps.collect.samples, "; "))
	end
	local anyRate = false
	for _, act in ipairs({ "combat", "farm", "quest" }) do
		local secs = (Brain.activityTime[act] or 0) + ((Brain.activity == act) and (os.clock() - Brain.actStart) or 0)
		if secs >= 30 then
			anyRate = true
			A(C, string.format("%s: %.1f lần tăng chỉ số/phút trong %d giây đo được", ACTIVITY_NAMES[act], (Rewards.events[act] or 0) / (secs / 60), math.floor(secs)))
		end
	end
	if not anyRate then
		A(U, "Chưa đủ dữ liệu hiệu suất - chạy Auto Play ít nhất vài phút để đo.")
	end
	H("9. Chiến thuật đã xây dựng")
	if Strategy.built then
		for _, n in ipairs(Strategy.notes) do
			L[#L + 1] = n
		end
	else
		L[#L + 1] = "Chưa xây dựng (cần Scan Game)."
	end
	H("10. Kết quả xác minh khi chạy")
	if #App.learned == 0 then
		L[#L + 1] = "Chưa có."
	else
		local start = math.max(1, #App.learned - 24)
		for i = start, #App.learned do
			A(C, App.learned[i])
		end
	end
	H("11. Phạm vi client / server")
	L[#L + 1] = "• Script chạy phía client: chỉ đọc dữ liệu server đã replicate xuống (Workspace, ReplicatedStorage, PlayerGui, leaderstats)."
	L[#L + 1] = "• Không đọc được ServerScriptService/ServerStorage, logic sát thương, tỉ lệ rơi đồ hay điều kiện thưởng trên server."
	L[#L + 1] = "• Hành động dùng: di chuyển nhân vật, trang bị/kích hoạt Tool, kích hoạt ProximityPrompt, chạm vật thể. Server quyết định kết quả; script chỉ ghi nhận khi có thay đổi quan sát được."
	L[#L + 1] = "• Không gọi RemoteEvent/RemoteFunction, không bấm nút GUI của game, không giả lập phím/chuột, không dịch chuyển tức thời. Đã thấy " .. rm.total .. " remote và " .. gb.total .. " nút GUI (chỉ liệt kê)."
	return table.concat(L, "\n")
end

do
	local baseBuild = buildAnalysis
	buildAnalysis = function()
		local text = baseBuild()
		local X = { "", "12. Chế độ, đội, đảo & nút giao diện" }
		local c = App.caps
		X[#X + 1] = "• Chế độ hiện tại: " .. App.mode .. " (farm=" .. tostring(c.farm) .. ", pvp=" .. tostring(c.pvp) .. ", đội=" .. tostring(c.team) .. ", đảo=" .. tostring(c.island) .. ")"
		for _, e in ipairs(c.evidence or {}) do
			X[#X + 1] = "  - " .. e
		end
		X[#X + 1] = "• Loại game: " .. Profile.type .. " | giai đoạn: " .. Profile.phase .. (Profile.playBtn and (" | cần bấm nút '" .. Profile.playBtn.label .. "'") or "")
		local K = Auto.knowledge
		local nm, ne, np = 0, 0, 0
		for _, okm in pairs(K.modules) do
			if okm then
				nm = nm + 1
			end
		end
		for _ in pairs(K.enemies) do
			ne = ne + 1
		end
		for _ in pairs(K.prices) do
			np = np + 1
		end
		X[#X + 1] = string.format("• Dữ liệu code đã đọc: %d module, %d thực thể có HP/sát thương, %d mục có giá (chỉ đọc được module trong ReplicatedStorage; Script server không đọc được)", nm, ne, np)
		local shown = 0
		for k, v in pairs(K.enemies) do
			if shown >= 6 then
				break
			end
			shown = shown + 1
			X[#X + 1] = string.format("  - %s: HP %s, sát thương %s", k, tostring(v.hp or "?"), tostring(v.dmg or "?"))
		end
		if Auto.stateText ~= "" then
			X[#X + 1] = "• Trạng thái game đọc được: " .. Auto.stateText
		end
		X[#X + 1] = string.format("• Giai đoạn hiện tại: %s | tài nguyên: %d | đích/checkpoint: %d", Auto.stage, countTable(Registry.resources), countTable(Registry.goals))
		X[#X + 1] = "• Vùng nguy hiểm đã nhận diện: " .. countTable(Registry.hazards) .. " vật thể, đã học thêm " .. countTable(BadSpots) .. " ô từng mất máu"
		local byCat = {}
		for _, b in ipairs(guiButtons()) do
			byCat[b.cat] = byCat[b.cat] or {}
			if #byCat[b.cat] < 5 then
				table.insert(byCat[b.cat], b.label)
			end
		end
		local names = { pvp = "PvP", farm = "Farm", claim = "Nhận thưởng", start = "Vào màn", travel = "Di chuyển" }
		local any = false
		for k, list in pairs(byCat) do
			any = true
			X[#X + 1] = "• Nút " .. (names[k] or k) .. ": " .. table.concat(list, ", ")
		end
		if not any then
			X[#X + 1] = "• Không thấy nút giao diện hữu ích đang hiện (đã loại nút mua bằng Robux/cửa hàng)"
		end
		if App.config.guiClick then
			X[#X + 1] = "• Script tự bấm nút Play/Nhận thưởng (nếu môi trường cho phép); nếu không bấm được sẽ chọn sẵn (highlight) để bạn xác nhận."
		else
			X[#X + 1] = "• Tự bấm GUI đang tắt: script chỉ chọn sẵn (highlight) nút cần bấm để người chơi xác nhận."
		end
		return text .. "\n" .. table.concat(X, "\n")
	end
end

local function hookWorld()
	if App.worldHooked then
		return
	end
	App.worldHooked = true
	local WATCH = { Humanoid = true, ProximityPrompt = true, TouchTransmitter = true, ClickDetector = true, Dialog = true, Tool = true, SpawnLocation = true, VehicleSeat = true }
	track(Workspace.DescendantAdded:Connect(function(inst)
		if Auto.PART_CLASSES[inst.ClassName] then
			pcall(Auto.registerGoal, inst)
			return
		end
		if WATCH[inst.ClassName] then
			task.delay(0.3, function()
				if App.alive and inst.Parent then
					pcall(processInstance, inst)
				end
			end)
		end
	end))
	track(Workspace.DescendantRemoving:Connect(function(inst)
		local cn = inst.ClassName
		if cn == "TouchTransmitter" or cn == "Humanoid" then
			local p = inst.Parent
			if p then
				Registry.touch[p] = nil
				Registry.hazards[p] = nil
				Registry.humanoids[p] = nil
			end
		end
		unregister(inst)
	end))
	track(ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if player == LocalPlayer then
			PromptConfirm[prompt] = os.clock()
		end
	end))
end

local function runScan()
	if App.scanning then
		log("Đang quét, vui lòng chờ")
		return false
	end
	App.scanning = true
	App.scanStatus = "Đang quét..."
	log("Bắt đầu quét game: thu thập dữ liệu")
	refreshCharacter()
	if not App.running then
		wipeRegistry()
	end
	hookWorld()
	local ok, err = pcall(function()
		local list = Workspace:GetDescendants()
		local total = #list
		for i = 1, total do
			if not App.alive then
				break
			end
			local inst = list[i]
			pcall(processInstance, inst)
			if i % 500 == 0 then
				App.scanStatus = string.format("Workspace %d%%", math.floor(i / total * 100))
				task.wait()
			end
		end
		App.scanStatus = "Chỉ số & giao diện"
		collectStats()
		scanTextObjects()
		scanGuiButtons()
		App.scanStatus = "Remote"
		scanRemotes()
		App.scanStatus = "Thông tin game"
		fetchGameInfo()
		App.hazardCount = countTable(Registry.hazards)
		if App.config.readCode then
			App.scanStatus = "Đọc dữ liệu game (module/giá trị)"
			pcall(Auto.readCode, 12)
			pcall(Auto.readState)
		end
		detectCaps()
		Quest.cache = {}
		Quest.update(true)
		App.scanStatus = "Phân tích cơ chế"
		buildStrategy()
		App.analysisText = buildAnalysis()
		App.analysisDirty = false
	end)
	App.scanning = false
	if not ok then
		App.scanStatus = "Lỗi"
		log("Lỗi khi quét: " .. tostring(err))
		return false
	end
	App.scanned = true
	App.scanStatus = "Hoàn tất " .. stamp()
	local hs = summarizeHumanoids()
	log(string.format("Quét xong: %d prompt, %d vùng chạm, %d kẻ địch (dấu hiệu), %d NPC, %d chỉ số người chơi", validCount(Registry.prompts), validCount(Registry.touch), hs.enemy, hs.npc, #Stats.list))
	return true
end

App.rescan = runScan

do
	local Edge = { lastJump = 0, lastStop = 0, lastLog = 0 }
	Auto.Edge = Edge
	App.gapJumps = 0
	App.gapStops = 0
	Edge.walkable = {
		[Enum.HumanoidStateType.Running] = true,
		[Enum.HumanoidStateType.RunningNoPhysics] = true,
		[Enum.HumanoidStateType.Landed] = true,
	}

	function Edge.reach(hum)
		local g = Workspace.Gravity
		local v
		if hum.UseJumpPower then
			v = hum.JumpPower
		else
			v = math.sqrt(2 * g * hum.JumpHeight)
		end
		local speed = math.max(hum.WalkSpeed, 4)
		return speed * (2 * v / g), v * v / (2 * g), speed
	end

	function Edge.step()
		if not App.running or App.gapJump == false then
			return
		end
		local hum, root = Char.humanoid, Char.root
		if not hum or not root or not root.Parent or hum.Health <= 0 or hum.Sit then
			return
		end
		if not Edge.walkable[hum:GetState()] then
			return
		end
		local md = hum.MoveDirection
		local dir = Vector3.new(md.X, 0, md.Z)
		if dir.Magnitude < 0.1 then
			return
		end
		dir = dir.Unit
		local now = os.clock()
		if now - Edge.lastJump < 0.45 then
			return
		end
		local reach, height, speed = Edge.reach(hum)
		local origin = root.Position
		local floorPos = Auto.groundAt(origin, origin.Y, origin.Y - 9)
		local floorY = floorPos and floorPos.Y or origin.Y - 3
		local near = 1.4 + speed * 0.075
		local ahead = origin + dir * near
		if Auto.groundAt(ahead, floorY + 3.5, floorY - 9) then
			return
		end
		local rp = Auto.gapRay
		rp.FilterDescendantsInstances = Char.model and { Char.model } or {}
		if Workspace:Raycast(Vector3.new(origin.X, floorY + 1.5, origin.Z), dir * (near + 1.2), rp) then
			return
		end
		local maxD = reach * 0.88 - 0.5
		local topY = floorY + height * 0.85
		local limit = math.max(maxD + 4, near + 6)
		local landD
		local d = near + 0.6
		while d <= limit do
			local g1 = Auto.groundAt(origin + dir * d, topY, floorY - 9)
			if g1 then
				local g2 = Auto.groundAt(origin + dir * (d + 1.2), topY, floorY - 9)
				if g2 then
					landD = d
					break
				end
			end
			d = d + 1
		end
		if landD and landD <= maxD then
			hum.Jump = true
			Edge.lastJump = now
			App.gapJumps = App.gapJumps + 1
			hum:MoveTo(origin + dir * (landD + 3))
			if now - Edge.lastLog > 3 then
				Edge.lastLog = now
				log(string.format("Nhảy qua hố rộng ~%.1f stud", landD - near))
			end
			return
		end
		hum:MoveTo(origin)
		if now - Edge.lastStop < 1 then
			return
		end
		Edge.lastStop = now
		App.gapStops = App.gapStops + 1
		markBadSpot(ahead + dir * 2, 90)
		Mover.reset()
		if Brain.task then
			endTask("hố quá rộng hoặc vực sâu, không nhảy qua được")
		end
		moverNote("Hố quá rộng → dừng, chọn đường khác")
		log("Dừng trước hố/vực không nhảy qua được")
	end

	track(RunService.Heartbeat:Connect(function()
		pcall(Edge.step)
	end))
end

do
	local M = {}
	M.G = {
		{ key = "combat", name = "Combat – Chiến đấu", mode = "pvp", play = "Sử dụng kỹ năng, vũ khí, né tránh và tấn công.", goal = "Đánh bại đối thủ hoặc boss.", act = "Chọn mục tiêu, combo, phòng thủ, hồi phục.", kw = { "combat", "fight", "battle", "sword", "katana", "blade", "skill", "combo", "stun", "dash", "parry", "bounty", "pvp", "weapon", "damage", "boss", "arena", "ultimate", "cooldown", "m1", "awakening", "haki", "chiến đấu" } },
		{ key = "adventure", name = "Adventure – Phiêu lưu", mode = "farm", play = "Khám phá bản đồ, tìm địa điểm và hoàn thành nhiệm vụ.", goal = "Khám phá thế giới, mở khóa khu vực.", act = "Di chuyển, tương tác NPC, tìm vật phẩm, làm nhiệm vụ.", kw = { "adventure", "explore", "island", "chapter", "cave", "castle", "ruins", "secret", "treasure", "landmark", "region", "discover", "journey", "story", "lore", "npc", "phiêu lưu", "khám phá" } },
		{ key = "rpg", name = "RPG / MMORPG – Nhập vai", mode = "all", play = "Tạo nhân vật, tăng cấp, trang bị vũ khí và kỹ năng.", goal = "Phát triển nhân vật mạnh hơn.", act = "Cày EXP, nâng cấp, săn boss, nhận nhiệm vụ.", kw = { "rpg", "level", "lvl", "exp", "xp", "class", "inventory", "equip", "quest", "stat", "strength", "defense", "dungeon", "guild", "armor", "mana", "rank", "raid", "spell", "talent", "nhiệm vụ", "cấp độ" } },
		{ key = "simulator", name = "Simulator – Mô phỏng", mode = "farm", play = "Lặp lại các hoạt động để kiếm tài nguyên.", goal = "Nâng cấp chỉ số và mở khóa nội dung.", act = "Thu thập, bán vật phẩm, mua nâng cấp, mở khu vực.", kw = { "simulator", "rebirth", "pet", "egg", "hatch", "backpack", "capacity", "multiplier", "sell", "coins", "gems", "click", "boost", "auto collect", "luck", "mô phỏng" } },
		{ key = "tycoon", name = "Tycoon – Xây dựng đế chế", mode = "farm", play = "Xây dựng cơ sở kinh doanh bằng tiền kiếm được.", goal = "Phát triển doanh nghiệp.", act = "Mua máy móc, xây dựng, quản lý tiền, mở rộng.", kw = { "tycoon", "dropper", "conveyor", "upgrader", "collector", "factory", "plot", "income", "furnace", "owner", "cash", "base" } },
		{ key = "survival", name = "Survival – Sinh tồn", mode = "defense", play = "Thu thập tài nguyên và bảo vệ bản thân.", goal = "Sống sót và hoàn thành thử thách.", act = "Thu thập thức ăn, chế tạo, xây căn cứ, quản lý tài nguyên.", kw = { "survival", "survive", "hunger", "thirst", "craft", "crafting", "campfire", "wood", "stone", "scrap", "shelter", "tree", "food", "hunt", "sinh tồn", "chế tạo" } },
		{ key = "horror", name = "Horror – Kinh dị", mode = "farm", play = "Khám phá khu vực, giải đố và tránh nguy hiểm.", goal = "Sống sót hoặc thoát khỏi khu vực.", act = "Quan sát, tìm chìa khóa, tương tác, giải câu đố.", kw = { "horror", "scary", "jumpscare", "flashlight", "escape", "ghost", "creature", "chase", "hide", "locker", "fear", "entity", "backrooms", "killer", "monster", "kinh dị", "ma" } },
		{ key = "obby", name = "Obby", mode = "win", play = "Chạy, nhảy và vượt qua các chướng ngại.", goal = "Đến đích mà không bị rơi.", act = "Điều khiển camera, canh khoảng cách, nhảy chính xác.", kw = { "obby", "stage", "checkpoint", "killbrick", "lava", "finish", "parkour", "tower", "trap", "skip", "summit", "win pad", "thử thách" } },
		{ key = "racing", name = "Racing – Đua xe", mode = "win", play = "Điều khiển phương tiện trên đường đua.", goal = "Về đích nhanh nhất.", act = "Tăng tốc, phanh, chuyển hướng, tránh va chạm.", kw = { "race", "racing", "car", "vehicle", "lap", "track", "drift", "nitro", "garage", "drive", "vehicleseat", "speed", "finish line", "gear", "đua xe" } },
		{ key = "roleplay", name = "Roleplay – Nhập vai cuộc sống", mode = "farm", play = "Nhập vai một nhân vật trong thế giới mô phỏng.", goal = "Thực hiện hoạt động theo vai trò.", act = "Giao tiếp, làm việc, mua nhà, lái xe, tương tác.", kw = { "roleplay", "rp", "house", "job", "police", "city", "family", "school", "hospital", "salary", "apartment", "bank", "emote", "bloxburg", "brookhaven", "nhập vai", "work" } },
		{ key = "towerdefense", name = "Tower Defense – Phòng thủ tháp", mode = "defense", play = "Đặt tháp phòng thủ để ngăn kẻ địch.", goal = "Bảo vệ căn cứ qua các đợt quái.", act = "Đặt tháp, nâng cấp, quản lý tiền, chọn vị trí.", kw = { "tower defense", "td", "wave", "waypoint", "unit", "base health", "lives", "spawner", "path", "placement", "phòng thủ", "đợt" } },
		{ key = "farming", name = "Farming – Nông trại", mode = "farm", play = "Trồng trọt, chăm sóc và thu hoạch.", goal = "Phát triển nông trại và kiếm tiền.", act = "Gieo hạt, tưới cây, thu hoạch, bán sản phẩm.", kw = { "farm", "crop", "plant", "seed", "harvest", "soil", "garden", "sprinkler", "barn", "orchard", "water", "grow", "nông trại", "trồng", "thu hoạch" } },
		{ key = "sports", name = "Sports – Thể thao", mode = "farm", play = "Điều khiển nhân vật tham gia môn thể thao.", goal = "Ghi điểm và chiến thắng.", act = "Chuyền bóng, sút bóng, phòng thủ, phối hợp đội.", kw = { "football", "soccer", "basketball", "ball", "goal", "score", "referee", "pitch", "court", "penalty", "tennis", "volleyball", "stadium", "match", "thể thao" } },
		{ key = "shooter", name = "Military / Shooter – Quân sự và bắn súng", mode = "pvp", play = "Điều khiển nhân vật, phối hợp đồng đội và thực hiện mục tiêu trong game.", goal = "Hoàn thành nhiệm vụ hoặc giành chiến thắng.", act = "Di chuyển, quan sát, phối hợp nhóm, quản lý trang bị.", kw = { "gun", "rifle", "pistol", "ammo", "reload", "shoot", "grenade", "sniper", "headshot", "tdm", "flag", "bullet", "magazine", "fps", "scope", "armory", "military", "army", "soldier", "súng", "bắn" } },
	}
	M.IDX = {}
	for i, g in ipairs(M.G) do
		M.IDX[g.key] = i
	end
	App.settings.deepSeconds = 75

	function M.norm(s)
		s = tostring(s or "")
		s = string.gsub(s, "(%l)(%u)", "%1 %2")
		s = string.lower(s)
		s = string.gsub(s, "[^%w\128-\255]+", " ")
		return " " .. s .. " "
	end

	function M.has(s, k)
		if #k <= 4 then
			return string.find(s, " " .. k .. " ", 1, true) ~= nil
		end
		return string.find(s, k, 1, true) ~= nil
	end

	function M.newState()
		local S = { sc = {}, why = {} }
		for i = 1, #M.G do
			S.sc[i] = 0
			S.why[i] = {}
		end
		return S
	end

	function M.addText(S, text, w)
		local s = M.norm(text)
		if #s <= 2 then
			return
		end
		for gi = 1, #M.G do
			local kws = M.G[gi].kw
			local hit = 0
			for i = 1, #kws do
				if M.has(s, kws[i]) then
					hit = hit + 1
				end
			end
			if hit > 0 then
				S.sc[gi] = S.sc[gi] + math.min(hit, 3) * w
				if w >= 1.5 and #S.why[gi] < 4 then
					S.why[gi][#S.why[gi] + 1] = string.sub(tostring(text), 1, 28)
				end
			end
		end
	end

	function M.boost(S, key, v, why)
		local i = M.IDX[key]
		S.sc[i] = S.sc[i] + v
		if why and #S.why[i] < 6 then
			S.why[i][#S.why[i] + 1] = why
		end
	end

	function M.census(D, S)
		local list = Workspace:GetDescendants()
		local names = {}
		D.workspaceTotal = #list
		for i = 1, #list do
			local inst = list[i]
			local c = inst.ClassName
			D.classes[c] = (D.classes[c] or 0) + 1
			names[inst.Name] = (names[inst.Name] or 0) + 1
			if c == "SpawnLocation" and #D.spawnPts < 8 then
				D.spawnPts[#D.spawnPts + 1] = inst.Position
			end
			if i % 500 == 0 then
				task.wait()
			end
		end
		for _, ch in ipairs(Workspace:GetChildren()) do
			M.addText(S, ch.Name, 2.5)
			for j, sub in ipairs(ch:GetChildren()) do
				if j > 40 then
					break
				end
				M.addText(S, sub.Name, 1)
			end
		end
		local k = 0
		for name, n in pairs(names) do
			M.addText(S, name, 0.25 + 0.08 * math.min(n, 8))
			k = k + 1
			if k % 120 == 0 then
				task.wait()
			end
		end
		local rs = ReplicatedStorage:GetDescendants()
		for i = 1, math.min(#rs, 2500) do
			local o = rs[i]
			if o:IsA("ModuleScript") or o:IsA("Folder") or o:IsA("RemoteEvent") or o:IsA("RemoteFunction") or o:IsA("ValueBase") then
				M.addText(S, o.Name, 0.8)
			end
			if i % 200 == 0 then
				task.wait()
			end
		end
		for _, tl in ipairs(getTools()) do
			M.addText(S, tl.Name .. " " .. tostring(tl.ToolTip), 2)
		end
		local ls = LocalPlayer:FindFirstChild("leaderstats")
		if ls then
			for _, v in ipairs(ls:GetChildren()) do
				M.addText(S, v.Name, 3)
			end
		end
		for an in pairs(LocalPlayer:GetAttributes()) do
			M.addText(S, an, 1.5)
		end
		for an in pairs(Workspace:GetAttributes()) do
			M.addText(S, an, 1.5)
		end
		for _, tm in ipairs(TeamsService:GetTeams()) do
			M.addText(S, tm.Name, 1.5)
		end
		if App.gameInfo and not App.gameInfo.failed then
			M.addText(S, App.gameInfo.name, 3)
			M.addText(S, App.gameInfo.desc, 3)
		end
		local n = 0
		for obj in pairs(Quest.textObjs) do
			if obj.Parent and guiVisible(obj) then
				local tx = textOf(obj)
				if #tx > 0 and #tx < 100 then
					M.addText(S, tx, 1)
					n = n + 1
					if n >= 400 then
						break
					end
				end
			end
		end
		n = 0
		for _, info in pairs(Registry.prompts) do
			if type(info) == "table" then
				M.addText(S, tostring(info.action) .. " " .. tostring(info.object), 1.5)
				n = n + 1
				if n >= 300 then
					break
				end
				if n % 60 == 0 then
					task.wait()
				end
			end
		end
	end

	function M.sample(D)
		D.samples = D.samples + 1
		local ne = countEnemies()
		D.enemyMin = math.min(D.enemyMin, ne)
		D.enemyMax = math.max(D.enemyMax, ne)
		if D.lastEnemy then
			if ne > D.lastEnemy then
				D.respawns = D.respawns + 1
			elseif ne < D.lastEnemy then
				D.drops = D.drops + 1
			end
		end
		D.lastEnemy = ne
		local hum = Char.humanoid
		if hum and hum.Parent then
			D.hpMin = math.min(D.hpMin, hum.Health)
			D.hpMax = math.max(D.hpMax, hum.Health)
		end
		local ls = LocalPlayer:FindFirstChild("leaderstats")
		if ls then
			for _, v in ipairs(ls:GetChildren()) do
				if v:IsA("ValueBase") then
					local val = v.Value
					local r = D.stats[v.Name]
					if not r then
						r = { first = val, last = val, changes = 0 }
						D.stats[v.Name] = r
					end
					if val ~= r.last then
						r.changes = r.changes + 1
						r.last = val
					end
				end
			end
		end
		D.players = math.max(D.players, #Players:GetPlayers())
	end

	function M.texts(D)
		scanTextObjects()
		local n = 0
		for obj in pairs(Quest.textObjs) do
			if obj.Parent and guiVisible(obj) then
				n = n + 1
				if n > 600 then
					break
				end
				local tx = textOf(obj)
				if #tx > 0 and #tx < 80 then
					local h = D.hist[obj]
					if not h then
						h = { first = tx, last = tx, n = 0 }
						D.hist[obj] = h
					end
					if tx ~= h.last then
						h.n = h.n + 1
						h.last = tx
					end
				end
			end
		end
	end

	function M.dyn(D)
		local out = {}
		for _, h in pairs(D.hist) do
			if h.n >= 2 then
				out[#out + 1] = h
			end
		end
		table.sort(out, function(a, b)
			return a.n > b.n
		end)
		for _, h in ipairs(out) do
			local blob = h.first .. " " .. h.last
			if matchKW(blob, { "wave", "round", "đợt", "vòng" }) then
				D.waveTexts = D.waveTexts + 1
			end
			if string.find(blob, "%d+:%d%d") then
				D.timerTexts = D.timerTexts + 1
			end
		end
		for name, r in pairs(D.stats) do
			if type(r.first) == "number" and type(r.last) == "number" and r.last > r.first and r.changes >= 3 and matchKW(name, { "cash", "coin", "money", "gold", "gem", "tiền" }) then
				D.moneyRising = true
			end
		end
		return out
	end

	function M.structural(S, D)
		local B = function(k, v, w)
			M.boost(S, k, v, w)
		end
		local nF, nC = 0, 0
		for _, g in pairs(Registry.goals) do
			if g and g.part.Parent then
				if g.kind == "finish" then
					nF = nF + 1
				else
					nC = nC + 1
				end
			end
		end
		if nF > 0 then
			B("obby", 6, nF .. " điểm đích")
			B("racing", 1.5)
		end
		if nC >= 3 then
			B("obby", 4, nC .. " checkpoint")
			B("racing", 1.5)
		end
		local veh = 0
		for inst in pairs(Registry.seats) do
			if typeof(inst) == "Instance" and inst:IsA("VehicleSeat") then
				veh = veh + 1
			end
		end
		if veh > 0 then
			B("racing", math.min(veh, 6) * 1.2, veh .. " ghế lái xe")
			B("roleplay", math.min(veh, 4) * 0.5)
		end
		local ne = math.max(D.enemyMax, countEnemies())
		if ne > 0 then
			B("combat", math.min(ne, 12) * 0.6, ne .. " kẻ địch")
			B("rpg", math.min(ne, 12) * 0.5)
			B("adventure", math.min(ne, 12) * 0.2)
		end
		if D.respawns >= 1 then
			B("rpg", 3, "kẻ địch hồi sinh")
			B("combat", 2)
			B("simulator", 1)
		end
		local weapon = pickWeapon()
		if weapon then
			local wn = M.norm(weapon.Name)
			local gun = false
			for _, k in ipairs(M.G[M.IDX.shooter].kw) do
				if M.has(wn, k) then
					gun = true
					break
				end
			end
			if gun then
				B("shooter", 5, "Tool súng: " .. weapon.Name)
			else
				B("combat", 3, "Tool vũ khí: " .. weapon.Name)
			end
		end
		local ps, ts = promptSummary(), touchSummary()
		local questN = (ps.quest and ps.quest.n or 0) + (ps.claim and ps.claim.n or 0)
		local collectN = (ts.collect and ts.collect.n or 0) + (ps.collect and ps.collect.n or 0)
		if questN > 0 then
			B("rpg", math.min(questN, 5) * 0.8, questN .. " prompt nhiệm vụ")
			B("adventure", math.min(questN, 5) * 0.5)
		end
		if collectN >= 5 then
			B("simulator", 2, collectN .. " vật thu thập")
			B("farming", 1)
			B("survival", 1)
		end
		local nRes = countTable(Registry.resources)
		if nRes > 0 then
			B("survival", math.min(nRes, 30) * 0.3, nRes .. " tài nguyên")
		end
		if App.caps.team then
			B("sports", 1)
			B("shooter", 1)
			B("combat", 1)
		end
		pcall(function()
			if LocalPlayer.CameraMode == Enum.CameraMode.LockFirstPerson then
				B("shooter", 4, "khoá góc nhìn thứ nhất")
			end
		end)
		if D.waveTexts > 0 then
			B("towerdefense", 6, "chữ wave/đợt biến động")
			B("survival", 2)
			B("combat", 1)
		end
		if D.moneyRising then
			B("simulator", 1.5, "tiền tăng khi quan sát")
			B("tycoon", 1.5)
			if D.enemyMax == 0 then
				B("tycoon", 3, "tiền tự tăng, không có kẻ địch")
			end
		end
	end

	function M.rank(S)
		local o = {}
		for i = 1, #M.G do
			o[i] = i
		end
		table.sort(o, function(a, b)
			return S.sc[a] > S.sc[b]
		end)
		return o
	end

	function M.apply(S, o)
		local top, second = S.sc[o[1]], S.sc[o[2]]
		local g = M.G[o[1]]
		Profile.genre = { key = g.key, name = g.name, score = top }
		if top >= 8 and top >= second * 1.25 and not App.modeChosen then
			local mode = g.mode
			if (mode == "pvp" or mode == "all") and not App.caps.pvp then
				mode = "farm"
			end
			Profile.type = mode
			App.mode = mode
			if UI.refreshMode then
				UI.refreshMode()
			end
			log("Quét sâu: nhận diện thể loại " .. g.name .. " → chế độ " .. mode)
		end
	end

	function M.report(D, S, o, dyn)
		local L = { "", "13. Quét sâu " .. D.total .. " giây: thể loại & cơ chế" }
		local top = S.sc[o[1]]
		local g = M.G[o[1]]
		if top < 6 then
			L[#L + 1] = string.format("• Thể loại: chưa đủ dấu hiệu để kết luận (cao nhất %s, %.1f điểm)", g.name, top)
		else
			L[#L + 1] = string.format("• Thể loại chính: %s (%.1f điểm) → chế độ %s", g.name, top, tostring(App.mode))
			L[#L + 1] = "  - Cách chơi: " .. g.play
			L[#L + 1] = "  - Mục tiêu: " .. g.goal
			L[#L + 1] = "  - Hoạt động: " .. g.act
		end
		for r = 2, 3 do
			local gi = o[r]
			if S.sc[gi] >= 6 and S.sc[gi] >= top * 0.55 then
				L[#L + 1] = string.format("• Thể loại phụ: %s (%.1f điểm) - %s", M.G[gi].name, S.sc[gi], M.G[gi].play)
			end
		end
		for r = 1, 5 do
			local gi = o[r]
			local why = table.concat(S.why[gi], ", ")
			L[#L + 1] = string.format("  %d) %s: %.1f%s", r, M.G[gi].name, S.sc[gi], why ~= "" and (" — " .. why) or "")
		end
		local function c(...)
			local n = 0
			for _, k in ipairs({ ... }) do
				n = n + (D.classes[k] or 0)
			end
			return n
		end
		L[#L + 1] = string.format("• Quy mô Workspace: %d instance, %d part, %d model, %d humanoid, %d prompt, %d click, %d chạm, %d Tool, %d spawn", D.workspaceTotal or 0, c("Part", "MeshPart", "UnionOperation", "WedgePart", "TrussPart", "CornerWedgePart", "SpawnLocation", "Seat", "VehicleSeat"), c("Model"), c("Humanoid"), c("ProximityPrompt"), c("ClickDetector"), c("TouchTransmitter"), c("Tool"), c("SpawnLocation"))
		local top6 = {}
		for k, n in pairs(D.classes) do
			top6[#top6 + 1] = { k = k, n = n }
		end
		table.sort(top6, function(a, b)
			return a.n > b.n
		end)
		local parts = {}
		for i = 1, math.min(6, #top6) do
			parts[#parts + 1] = top6[i].k .. "=" .. top6[i].n
		end
		L[#L + 1] = "• Loại instance nhiều nhất: " .. table.concat(parts, ", ")
		local hum = Char.humanoid
		if hum and Auto.Edge then
			local reach, height, speed = Auto.Edge.reach(hum)
			L[#L + 1] = string.format("• Di chuyển: tốc độ %.0f, nhảy cao ~%.1f, nhảy xa ~%.1f stud, trọng lực %.1f, StreamingEnabled=%s", speed, height, reach, Workspace.Gravity, tostring(Workspace.StreamingEnabled))
		end
		L[#L + 1] = string.format("• Đã nhảy hố %d lần, dừng trước hố quá rộng %d lần", App.gapJumps or 0, App.gapStops or 0)
		local emin = D.enemyMin == math.huge and 0 or D.enemyMin
		L[#L + 1] = string.format("• Kẻ địch quan sát được: %d–%d, tăng %d lần, giảm %d lần; người chơi tối đa %d; máu của bạn %d–%d", emin, D.enemyMax, D.respawns, D.drops, D.players, D.hpMin == math.huge and 0 or math.floor(D.hpMin), math.floor(D.hpMax))
		local added = {}
		for k, n in pairs(D.addedNames) do
			added[#added + 1] = { k = k, n = n }
		end
		table.sort(added, function(a, b)
			return a.n > b.n
		end)
		local ap = {}
		for i = 1, math.min(6, #added) do
			ap[#ap + 1] = added[i].k .. "×" .. added[i].n
		end
		if #ap > 0 then
			L[#L + 1] = "• Vật thể mới xuất hiện khi quan sát: " .. table.concat(ap, ", ")
		end
		for i = 1, math.min(8, #dyn) do
			L[#L + 1] = string.format("• Chữ biến động: '%s' → '%s' (%d lần đổi)", dyn[i].first, dyn[i].last, dyn[i].n)
		end
		for name, r in pairs(D.stats) do
			L[#L + 1] = string.format("• leaderstats %s: %s → %s (%d lần đổi)", name, tostring(r.first), tostring(r.last), r.changes)
		end
		local tools = {}
		for _, tl in ipairs(getTools()) do
			tools[#tools + 1] = tl.Name .. (toolRole(tl) and ("[" .. toolRole(tl) .. "]") or "")
			if #tools >= 10 then
				break
			end
		end
		if #tools > 0 then
			L[#L + 1] = "• Tool: " .. table.concat(tools, ", ")
		end
		pcall(function()
			local info = game:GetService("ContextActionService"):GetAllBoundActionInfo()
			local names = {}
			for name in pairs(info) do
				if not string.find(name, "Roblox", 1, true) and not string.find(name, "RBX", 1, true) then
					names[#names + 1] = name
				end
			end
			table.sort(names)
			if #names > 0 then
				L[#L + 1] = "• Điều khiển game gắn phím: " .. table.concat(names, ", ", 1, math.min(12, #names))
			end
		end)
		local rm = App.remotes
		if rm then
			local cp = {}
			for k, list in pairs(rm.cats or {}) do
				if type(list) == "table" then
					cp[#cp + 1] = k .. "=" .. #list
				end
			end
			L[#L + 1] = string.format("• Remote: %d (%s)", rm.total or 0, table.concat(cp, ", "))
		end
		return table.concat(L, "\n")
	end

	local baseBuild2 = buildAnalysis
	buildAnalysis = function()
		local text = baseBuild2()
		if App.deepReport then
			return text .. "\n" .. App.deepReport
		end
		return text
	end

	function App.deepScan()
		if App.scanning or App.deepScanning then
			log("Đang quét, vui lòng chờ")
			return false
		end
		App.deepScanning = true
		local total = math.max(20, tonumber(App.settings.deepSeconds) or 75)
		local D = { t0 = os.clock(), total = total, spawnPts = {}, classes = {}, stats = {}, hist = {}, added = {}, addedNames = {}, enemyMin = math.huge, enemyMax = 0, respawns = 0, drops = 0, hpMin = math.huge, hpMax = 0, samples = 0, players = 0, waveTexts = 0, timerTexts = 0 }
		local S = M.newState()
		local conn = track(Workspace.DescendantAdded:Connect(function(inst)
			local c = inst.ClassName
			D.added[c] = (D.added[c] or 0) + 1
			if inst:IsA("Model") or inst:IsA("Tool") or inst:IsA("ProximityPrompt") or inst:IsA("Humanoid") then
				D.addedNames[inst.Name] = (D.addedNames[inst.Name] or 0) + 1
			end
		end))
		local function status(txt)
			App.scanStatus = string.format("Quét sâu %d/%ds · %s", math.floor(os.clock() - D.t0), total, txt)
		end
		log("Bắt đầu quét sâu " .. total .. " giây (đứng yên, chỉ quan sát)")
		local ok, err = pcall(function()
			status("quét toàn bộ")
			runScan()
			status("thống kê Workspace")
			M.census(D, S)
			local nextText, nextStream, pi, rescanned = 0, 0, 0, false
			while App.alive and os.clock() - D.t0 < total do
				local el = os.clock() - D.t0
				if el >= nextText then
					nextText = el + 4
					M.texts(D)
				end
				if el >= nextStream and #D.spawnPts > 0 then
					nextStream = el + 6
					pi = pi % #D.spawnPts + 1
					pcall(function()
						LocalPlayer:RequestStreamingAroundPosition(D.spawnPts[pi], 3)
					end)
				end
				if not rescanned and el > total * 0.6 then
					rescanned = true
					status("quét lại phần mới tải")
					runScan()
				end
				M.sample(D)
				status("quan sát kẻ địch, chữ, chỉ số")
				task.wait(1)
			end
			status("phân tích thể loại")
			local dyn = M.dyn(D)
			M.structural(S, D)
			local o = M.rank(S)
			M.apply(S, o)
			App.deepReport = M.report(D, S, o, dyn)
			App.analysisText = buildAnalysis()
			App.analysisDirty = false
			if UI.analysis then
				UI.analysis.Text = App.analysisText
			end
			local wf = (getgenv and getgenv().writefile) or _G.writefile
			if type(wf) == "function" then
				pcall(wf, "AutoPlay_DeepScan.txt", App.analysisText)
			end
		end)
		pcall(function()
			conn:Disconnect()
		end)
		App.deepScanning = false
		if not ok then
			App.scanStatus = "Lỗi quét sâu"
			log("Lỗi quét sâu: " .. tostring(err))
			return false
		end
		App.scanned = true
		App.scanStatus = "Quét sâu hoàn tất " .. stamp()
		log("Quét sâu xong. Xem tab phân tích mục 13.")
		return true
	end
end

local function startAutoPlay()
	if App.running then
		log("Auto Play đang chạy")
		return
	end
	if not App.scanned then
		log("Chưa có dữ liệu - tự quét trước khi chạy")
		if not runScan() then
			return
		end
	end
	if not App.alive then
		return
	end
	if not (App.config.combat or App.config.quest or App.config.farm or App.config.item or App.config.win or App.config.defense) then
		log("Tất cả module đang tắt - bật ít nhất một module")
		return
	end
	App.running = true
	App.runId = App.runId + 1
	Brain.errors = 0
	Brain.restarts = 0
	Brain.nextChoose = 0
	Brain.idleSince = nil
	Brain.lastAdapt = os.clock()
	Brain.healthLog = {}
	setActivity("idle")
	local names = {}
	for _, m in ipairs(Strategy.order) do
		names[#names + 1] = ({ quest = "Nhiệm vụ", combat = "Chiến đấu", farm = "Thu thập" })[m] or m
	end
	log("Bắt đầu Auto Play (ưu tiên: " .. table.concat(names, " → ") .. ")")
	task.spawn(brainLoop, App.runId)
end

local function stopAutoPlay()
	if not App.running then
		log("Auto Play chưa chạy")
		return
	end
	App.running = false
	App.runId = App.runId + 1
	pcall(endTask, "dừng")
	pcall(Mover.stop)
	setState("Dừng")
	log("Đã dừng Auto Play an toàn")
end

local function onCharacter(c)
	local hum = c:WaitForChild("Humanoid", 10)
	refreshCharacter()
	if not hum or not App.alive then
		return
	end
	for _, oc in ipairs(App.charConns or {}) do
		pcall(function()
			oc:Disconnect()
		end)
	end
	local cc = {}
	App.charConns = cc
	Brain.lastSafe = nil
	Brain.healthLog = {}
	Mover.reset()
	cc[#cc + 1] = hum.Died:Connect(function()
		App.deaths = App.deaths + 1
		local now = os.clock()
		table.insert(App.deathTimes, now)
		while #App.deathTimes > 0 and now - App.deathTimes[1] > 180 do
			table.remove(App.deathTimes, 1)
		end
		log("Nhân vật đã chết")
		pcall(function()
			if Char.root and not findEnemy(nil, 30) then
				markBadSpot(Char.root.Position, 1800)
				learn("Chết khi không có kẻ địch gần → đánh dấu khu vực đó là nguy hiểm, sẽ tránh")
			end
		end)
		if #App.deathTimes >= 3 and App.running then
			Brain.combatPauseUntil = now + 90
			App.deathTimes = {}
			log("Chết 3 lần trong 3 phút - tạm ngưng chủ động giao chiến 90 giây")
		end
	end)
	local lastHp = hum.Health
	cc[#cc + 1] = hum.HealthChanged:Connect(function(hp)
		if hp < lastHp - 3 and App.running and Char.root and hum.FloorMaterial ~= Enum.Material.Air then
			local near = findEnemy(nil, 30)
			if not near then
				markBadSpot(Char.root.Position, 900)
				learn("Mất máu khi không có kẻ địch gần → đánh dấu vị trí là vùng nguy hiểm, sẽ tránh")
			end
		end
		lastHp = hp
	end)
	if App.running then
		log("Nhân vật hồi sinh - tiếp tục")
	end
end

local COLORS = {
	bg = Color3.fromRGB(17, 19, 26),
	panel = Color3.fromRGB(26, 30, 40),
	panel2 = Color3.fromRGB(36, 41, 54),
	text = Color3.fromRGB(232, 235, 242),
	sub = Color3.fromRGB(150, 158, 176),
	accent = Color3.fromRGB(88, 136, 255),
	green = Color3.fromRGB(48, 170, 106),
	red = Color3.fromRGB(205, 70, 70),
	off = Color3.fromRGB(70, 76, 92),
}

local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local TS = IS_TOUCH and 13 or 14

local function mk(class, props)
	local o = Instance.new(class)
	local parent = nil
	for k, v in pairs(props) do
		if k == "Parent" then
			parent = v
		else
			o[k] = v
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function round(o, r)
	mk("UICorner", { Parent = o, CornerRadius = UDim.new(0, r or 8) })
end

local function mkButton(parent, text, color, size, order)
	local b = mk("TextButton", { Parent = parent, Size = size, BackgroundColor3 = color, Text = text, TextColor3 = COLORS.text, Font = Enum.Font.GothamBold, TextSize = TS, AutoButtonColor = true, BorderSizePixel = 0, LayoutOrder = order or 0 })
	round(b, 8)
	return b
end

local function computeSize()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
	local w = math.clamp(math.floor(vp.X * 0.92), 250, 390)
	local h = math.clamp(math.floor(vp.Y * 0.78), 230, 540)
	return w, h, vp
end

local function statusText()
	local hum = Char.humanoid
	local hp = (hum and hum.Parent) and string.format("%d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth)) or "—"
	local t = Brain.task
	local lines = {
		"Auto Play: " .. (App.running and "ĐANG CHẠY" or "DỪNG") .. "   •   Quét: " .. App.scanStatus,
		"Trạng thái: " .. App.state,
		"Hoạt động: " .. (ACTIVITY_NAMES[Brain.activity] or Brain.activity) .. "   •   HP: " .. hp,
		"Đang làm: " .. (t and t.label or "chờ mục tiêu"),
		"Sắp làm: " .. App.plan,
		string.format("Hạ gục: %d   Thu thập: %d   Cứu: %d   Chết: %d", App.kills, App.collected, App.rescued, App.deaths),
	}
	if os.clock() < (App.noteUntil or 0) then
		lines[#lines + 1] = "Xử lý: " .. App.note
	end
	lines[#lines + 1] = "Chế độ: " .. (({ win = "Thắng", defense = "Phòng thủ", farm = "Farm", pvp = "PvP", all = "Farm + PvP" })[App.mode] or App.mode) .. "   •   Loại game: " .. Profile.type
	if Profile.playBtn and not Brain.task then
		if App.config.guiClick then
			lines[#lines + 1] = "⚠ Nút '" .. Profile.playBtn.label .. "' - đang thử tự bấm, nếu không được hãy bấm tay"
		else
			lines[#lines + 1] = "⚠ Đang chờ bạn bấm nút '" .. Profile.playBtn.label .. "' (tự bấm GUI đang tắt)"
		end
	end
	local parts = {}
	for k, v in pairs(Rewards.total) do
		if #parts < 4 then
			parts[#parts + 1] = k .. " " .. (v > 0 and "+" or "") .. fmtNum(v)
		end
	end
	if #parts > 0 then
		lines[#lines + 1] = "Thay đổi chỉ số: " .. table.concat(parts, ", ")
	end
	if Quest.current then
		lines[#lines + 1] = "Nhiệm vụ: " .. string.sub(Quest.current.text, 1, 70)
	end
	return table.concat(lines, "\n")
end

local function buildUI()
	local pg = LocalPlayer:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild(GUI_NAME)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = GUI_NAME
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 100
	UI.gui = gui
	local w, h = computeSize()
	UI.minimized = false
	local main = mk("Frame", { Parent = gui, Name = "Main", Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(12, 60), BackgroundColor3 = COLORS.bg, BorderSizePixel = 0, Active = true, ClipsDescendants = true })
	round(main, 12)
	mk("UIStroke", { Parent = main, Color = COLORS.accent, Thickness = 1, Transparency = 0.55 })
	UI.main = main
	local top = mk("Frame", { Parent = main, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = COLORS.panel, BorderSizePixel = 0, Active = true })
	round(top, 12)
	UI.dot = mk("Frame", { Parent = top, Size = UDim2.fromOffset(10, 10), Position = UDim2.new(0, 12, 0.5, -5), BackgroundColor3 = COLORS.off, BorderSizePixel = 0 })
	round(UI.dot, 5)
	mk("TextLabel", { Parent = top, BackgroundTransparency = 1, Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -110, 1, 0), Text = "AutoPlay Analyzer", Font = Enum.Font.GothamBold, TextSize = TS + 1, TextColor3 = COLORS.text, TextXAlignment = Enum.TextXAlignment.Left })
	local minB = mkButton(top, "–", COLORS.panel2, UDim2.fromOffset(34, 28))
	minB.Position = UDim2.new(1, -78, 0.5, -14)
	local closeB = mkButton(top, "×", COLORS.red, UDim2.fromOffset(34, 28))
	closeB.Position = UDim2.new(1, -40, 0.5, -14)
	local body = mk("Frame", { Parent = main, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46) })
	UI.body = body
	local tabs = mk("Frame", { Parent = body, BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 0, 32) })
	mk("UIListLayout", { Parent = tabs, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	local pages = mk("Frame", { Parent = body, BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 38), Size = UDim2.new(1, -16, 1, -46) })
	local function mkPage()
		local sf = mk("ScrollingFrame", { Parent = pages, Size = UDim2.fromScale(1, 1), BackgroundColor3 = COLORS.panel, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = COLORS.accent, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false })
		round(sf, 10)
		mk("UIPadding", { Parent = sf, PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 10) })
		mk("UIListLayout", { Parent = sf, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
		return sf
	end
	local function mkText(parent, order, size, color, font)
		return mk("TextLabel", { Parent = parent, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = font or Enum.Font.Gotham, TextSize = size, TextColor3 = color, Text = "" })
	end
	local controlPage = mkPage()
	local analysisPage = mkPage()
	local logPage = mkPage()
	local tabButtons = {}
	local pageList = { controlPage, analysisPage, logPage }
	local function showTab(i)
		for j, p in ipairs(pageList) do
			p.Visible = (j == i)
			tabButtons[j].BackgroundColor3 = (j == i) and COLORS.accent or COLORS.panel2
		end
		UI.tab = i
	end
	UI.showTab = showTab
	for i, name in ipairs({ "Điều khiển", "Phân tích", "Nhật ký" }) do
		local b = mkButton(tabs, name, COLORS.panel2, UDim2.new(1 / 3, -4, 1, 0), i)
		tabButtons[i] = b
		track(b.Activated:Connect(function()
			showTab(i)
		end))
	end
	local statusCard = mk("Frame", { Parent = controlPage, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = COLORS.panel2, BorderSizePixel = 0 })
	round(statusCard, 8)
	mk("UIPadding", { Parent = statusCard, PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
	UI.status = mkText(statusCard, 1, TS - 1, COLORS.text)
	local function row(order)
		local r = mk("Frame", { Parent = controlPage, LayoutOrder = order, Size = UDim2.new(1, 0, 0, IS_TOUCH and 42 or 38), BackgroundTransparency = 1 })
		mk("UIListLayout", { Parent = r, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
		return r
	end
	local r1 = row(2)
	local startB = mkButton(r1, "▶ Start Auto Play", COLORS.green, UDim2.new(0.5, -3, 1, 0), 1)
	local stopB = mkButton(r1, "■ Stop Auto Play", COLORS.red, UDim2.new(0.5, -3, 1, 0), 2)
	local r2 = row(3)
	local scanB = mkButton(r2, "Deep Scan 75s", COLORS.accent, UDim2.new(0.5, -3, 1, 0), 1)
	local viewB = mkButton(r2, "View Game Analysis", COLORS.panel2, UDim2.new(0.5, -3, 1, 0), 2)
	local modeLabel = mkText(controlPage, 4, TS - 1, COLORS.sub, Enum.Font.GothamBold)
	modeLabel.Text = "CHẾ ĐỘ (tự nhận diện - bấm để đổi)"
	local modeRow = row(5)
	local modeBtns = {}
	for i, m in ipairs({ { "win", "Thắng" }, { "defense", "Thủ" }, { "farm", "Farm" }, { "pvp", "PvP" }, { "all", "Hết" } }) do
		local b = mkButton(modeRow, m[2], COLORS.panel2, UDim2.new(1 / 5, -6, 1, 0), i)
		modeBtns[m[1]] = b
		track(b.Activated:Connect(function()
			App.mode = m[1]
			App.modeChosen = true
			UI.refreshMode()
			log("Chế độ: " .. m[2])
			if Brain.task then
				endTask("đổi chế độ")
			end
		end))
	end
	UI.refreshMode = function()
		modeLabel.Visible = true
		modeRow.Visible = true
		for k, b in pairs(modeBtns) do
			b.BackgroundColor3 = (App.mode == k) and COLORS.accent or COLORS.panel2
		end
	end
	UI.refreshMode()
	local sec = mkText(controlPage, 10, TS - 1, COLORS.sub, Enum.Font.GothamBold)
	sec.Text = "MODULE"
	local toggles = {}
	local function toggleRow(order, labelText, key)
		local r = mk("Frame", { Parent = controlPage, LayoutOrder = order, Size = UDim2.new(1, 0, 0, IS_TOUCH and 42 or 38), BackgroundColor3 = COLORS.panel2, BorderSizePixel = 0 })
		round(r, 8)
		mk("TextLabel", { Parent = r, BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -90, 1, 0), Text = labelText, Font = Enum.Font.GothamMedium, TextSize = TS, TextColor3 = COLORS.text, TextXAlignment = Enum.TextXAlignment.Left })
		local sw = mkButton(r, "", COLORS.green, UDim2.fromOffset(66, 28))
		sw.Position = UDim2.new(1, -74, 0.5, -14)
		local function paint()
			local on = App.config[key]
			sw.Text = on and "ON" or "OFF"
			sw.BackgroundColor3 = on and COLORS.green or COLORS.off
		end
		paint()
		toggles[key] = paint
		track(sw.Activated:Connect(function()
			App.config[key] = not App.config[key]
			paint()
			log(labelText .. ": " .. (App.config[key] and "BẬT" or "TẮT"))
			if not App.config[key] and Brain.task and taskModule(Brain.task) == key then
				endTask("module tắt")
			end
		end))
	end
	toggleRow(11, "Auto Combat", "combat")
	toggleRow(12, "Auto Quest", "quest")
	toggleRow(13, "Auto Farm", "farm")
	toggleRow(14, "Auto Item", "item")
	toggleRow(15, "Auto Cứu đồng đội", "rescue")
	toggleRow(16, "Auto Sang đảo / thuyền", "travel")
	toggleRow(17, "Quét & chọn sẵn nút GUI", "gui")
	toggleRow(18, "Auto Thắng (đích/checkpoint)", "win")
	toggleRow(19, "Auto Phòng thủ / sinh tồn", "defense")
	toggleRow(20, "Đọc dữ liệu game (module)", "readCode")
	toggleRow(21, "Vui chơi sau khi xong obby", "fun")
	toggleRow(22, "Tự chơi ngay sau khi quét", "autoStart")
	toggleRow(23, "Chống AFK", "antiAfk")
	toggleRow(24, "Auto Click vật thể", "click")
	toggleRow(25, "Tự bấm nút GUI", "guiClick")
	local note = mkText(controlPage, 26, TS - 2, COLORS.sub)
	note.Text = "Quy trình: Scan → Thu thập dữ liệu → Phân tích → Chiến thuật → Auto Play → Giám sát → Thích ứng. Script chỉ thực hiện hành động client được phép; kết quả do server quyết định và được xác minh qua thay đổi quan sát được."
	UI.analysis = mkText(analysisPage, 1, TS - 2, COLORS.text)
	UI.analysis.Text = App.analysisText
	UI.log = mkText(logPage, 1, TS - 2, COLORS.text, Enum.Font.Code)
	track(startB.Activated:Connect(function()
		startAutoPlay()
	end))
	track(stopB.Activated:Connect(function()
		stopAutoPlay()
	end))
	track(scanB.Activated:Connect(function()
		if App.deepScan() then
			showTab(2)
			if App.config.autoStart and not App.running then
				startAutoPlay()
			end
		end
	end))
	track(viewB.Activated:Connect(function()
		if not App.scanned then
			log("Chưa có dữ liệu phân tích - hãy nhấn Scan Game")
			showTab(3)
			return
		end
		App.analysisText = buildAnalysis()
		App.analysisDirty = false
		UI.analysis.Text = App.analysisText
		showTab(2)
	end))
	local function clampPos(x, y)
		local _, _, vp = computeSize()
		local size = main.AbsoluteSize
		x = math.clamp(x, 0, math.max(0, vp.X - size.X))
		y = math.clamp(y, 0, math.max(0, vp.Y - size.Y))
		return UDim2.fromOffset(x, y)
	end
	local dragging, dragStart, startPos, dragInput = false, nil, nil, nil
	track(top.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.AbsolutePosition
			dragInput = input
			local c
			c = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					c:Disconnect()
				end
			end)
		end
	end))
	track(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput) then
			local delta = input.Position - dragStart
			main.Position = clampPos(startPos.X + delta.X, startPos.Y + delta.Y)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input == dragInput then
			dragging = false
		end
	end))
	local function applySize()
		local nw, nh = computeSize()
		if UI.minimized then
			main.Size = UDim2.fromOffset(nw, 40)
		else
			main.Size = UDim2.fromOffset(nw, nh)
		end
		local ap = main.AbsolutePosition
		main.Position = clampPos(ap.X, ap.Y)
	end
	track(minB.Activated:Connect(function()
		UI.minimized = not UI.minimized
		body.Visible = not UI.minimized
		minB.Text = UI.minimized and "+" or "–"
		applySize()
	end))
	track(closeB.Activated:Connect(function()
		if App.shutdown then
			App.shutdown()
		end
	end))
	local cam = Workspace.CurrentCamera
	if cam then
		track(cam:GetPropertyChangedSignal("ViewportSize"):Connect(applySize))
	end
	local _, _, vp0 = computeSize()
	UI.hud = mk("TextLabel", { Parent = gui, Name = "HUD", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70), Size = UDim2.fromOffset(math.min(math.floor(vp0.X * 0.8), 420), 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = COLORS.bg, BackgroundTransparency = 0.25, TextColor3 = COLORS.text, Font = Enum.Font.GothamMedium, TextSize = TS - 1, TextWrapped = true, Text = "", Visible = false, BorderSizePixel = 0 })
	round(UI.hud, 8)
	mk("UIPadding", { Parent = UI.hud, PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })
	showTab(1)
	gui.Parent = pg
end

local function refreshUI()
	if not UI.gui or not UI.gui.Parent then
		return
	end
	if App.running then
		if os.clock() - App.planAt > 2.5 then
			App.planAt = os.clock()
			local okP, p = pcall(previewNext)
			App.plan = okP and p or "—"
		end
	else
		App.plan = "—"
	end
	UI.status.Text = statusText()
	if UI.hud then
		UI.hud.Visible = App.running
		local t = Brain.task
		UI.hud.Text = ((Profile.playBtn and not t) and ("⚠ Hãy bấm nút '" .. Profile.playBtn.label .. "' để vào game\n") or "") .. "▶ Đang làm: " .. (t and t.label or "chờ mục tiêu") .. "\n⏭ Sắp làm: " .. App.plan
	end
	UI.dot.BackgroundColor3 = App.running and COLORS.green or (App.scanning and COLORS.accent or COLORS.off)
	if App.logDirty then
		App.logDirty = false
		UI.log.Text = table.concat(App.logLines, "\n")
	end
	if App.analysisDirty and App.scanned and UI.tab == 2 and not App.scanning then
		App.analysisDirty = false
		App.analysisText = buildAnalysis()
	end
	if UI.analysis.Text ~= App.analysisText then
		UI.analysis.Text = App.analysisText
	end
end

App.shutdown = function()
	App.alive = false
	App.running = false
	App.runId = App.runId + 1
	pcall(endTask, "đóng")
	pcall(Mover.stop)
	for _, c in ipairs(App.connections) do
		pcall(function()
			c:Disconnect()
		end)
	end
	for _, c in ipairs(App.statConns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	for _, c in ipairs(App.charConns or {}) do
		pcall(function()
			c:Disconnect()
		end)
	end
	App.charConns = {}
	App.connections = {}
	App.statConns = {}
	if UI.gui then
		pcall(function()
			UI.gui:Destroy()
		end)
	end
	if _G.APA_Shutdown == App.shutdown then
		_G.APA_Shutdown = nil
	end
end
_G.APA_Shutdown = App.shutdown

local okUI, errUI = pcall(buildUI)
if not okUI then
	warn("[AutoPlay] Không tạo được giao diện: " .. tostring(errUI))
	App.shutdown()
	return
end

pcall(Auto.startAntiAfk)
refreshCharacter()
if LocalPlayer.Character then
	task.spawn(onCharacter, LocalPlayer.Character)
end
track(LocalPlayer.CharacterAdded:Connect(function(c)
	onCharacter(c)
end))

log("Sẵn sàng. Nhấn Scan Game để phân tích, hoặc Start Auto Play (tự quét trước khi chạy).")

task.spawn(function()
	while App.alive do
		pcall(refreshUI)
		task.wait(0.5)
	end
end)
