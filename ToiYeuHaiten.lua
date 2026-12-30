local CauHinh = {
	XoaNhaCayDa = true,
	NutXoaTay = true,
	BanKinhXoa = 18,
	AnHieuUngKyNang = true,
	AnPhuKienNguoiKhac = true,
	XoaQuanAo = true,
	VatLieuPhang = true,
	TatBongDo = true,
	TatHieuUng = true,
	TatDenPhu = true,
	XoaHoaTiet = true,
	KhoangHienBang = 100,
	TatSoSatThuong = true,
	GiamRungLac = true,
	TatVienSang = false,
	AnTenNguoiKhac = false,
	TatVe3D = false,
	GioiHanFPS = 60,
}

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local nguoiChoi = Players.LocalPlayer
if not nguoiChoi then
	warn("Hãy chạy script này ở phía client (LocalScript hoặc executor)")
	return
end

local moiTruong = (getgenv and getgenv()) or _G
local trangThai = moiTruong.GiamLagFPS
if trangThai then
	if trangThai.dangChay then
		return
	end
	for _, ketNoi in ipairs(trangThai.ketNoi) do
		ketNoi:Disconnect()
	end
	if trangThai.bang then
		pcall(function()
			trangThai.bang:Destroy()
		end)
	end
end
trangThai = { dangChay = true, ketNoi = {} }
moiTruong.GiamLagFPS = trangThai

local function theoDoi(ketNoi)
	table.insert(trangThai.ketNoi, ketNoi)
end

local function dat(doiTuong, thuocTinh, giaTri)
	pcall(function()
		doiTuong[thuocTinh] = giaTri
	end)
end

local function thongBao(noiDung)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = "Giảm Lag Blox Fruits",
			Text = noiDung,
			Duration = 8,
		})
	end)
end

local tenCongTrinh = {
	"house", "home", "hut", "building", "roof", "wall", "window", "tent", "fence",
	"pillar", "shop", "tower", "castle", "fort",
}
local tenVatQuy = {
	"fruit", "chest", "flower", "gear", "chalice", "torch", "button", "lever", "key",
	"shrine", "secret", "chimney", "gift", "present", "berry",
}
local tenLoiDi = {
	"portal", "teleport", "water", "lava", "floor", "ground", "bridge", "stair",
	"platform", "dock", "deck", "road", "cloud",
}
local tenDaoGiu = {
	"mirage", "mystic", "kitsune", "prehistoric", "dimension", "temple", "raid", "dungeon",
	"lair", "pole", "christmas",
}
local tenNuoc = { "water", "ocean", "wave" }
local tenDaVun = { "rock", "pebble", "debris", "rubble", "grass" }
local thuMucDong = {
	Characters = true, Enemies = true, NPCs = true, Boats = true,
	SeaBeasts = true, SeaEvents = true, _WorldOrigin = true, Camera = true,
}
local tenHieuUng = {
	_worldorigin = true, effect = true, effects = true, vfx = true,
	fx = true, debris = true, particles = true,
}

local boNhoTen = {}

local function khopTen(ten, danhSach)
	local nho = boNhoTen[danhSach]
	if not nho then
		nho = {}
		boNhoTen[danhSach] = nho
	end
	local ketQua = nho[ten]
	if ketQua == nil then
		ketQua = false
		local thuong = string.lower(ten)
		for _, tu in ipairs(danhSach) do
			if string.find(thuong, tu, 1, true) then
				ketQua = true
				break
			end
		end
		nho[ten] = ketQua
	end
	return ketQua
end

local banDo = Workspace:FindFirstChild("Map")

local function viTri(vat)
	local dao, goc = nil, vat
	local cha = goc.Parent
	while cha and cha ~= Workspace do
		dao, goc, cha = goc, cha, cha.Parent
	end
	return goc, dao
end

local function laCongTrinh(vat, goc, dao)
	if khopTen(vat.Name, tenCongTrinh) then
		return true
	end
	local dung = (goc == banDo and dao) or goc
	local nut = vat.Parent
	while nut and nut ~= dung and nut ~= goc and nut ~= Workspace do
		if khopTen(nut.Name, tenCongTrinh) then
			return true
		end
		nut = nut.Parent
	end
	return false
end

local function laVatQuy(vat)
	if vat:FindFirstAncestorWhichIsA("Tool") or khopTen(vat.Name, tenVatQuy) then
		return true
	end
	local mo = vat:FindFirstAncestorOfClass("Model")
	for _ = 1, 2 do
		if not mo or mo.Parent == banDo then
			break
		end
		if khopTen(mo.Name, tenVatQuy) then
			return true
		end
		mo = mo:FindFirstAncestorOfClass("Model")
	end
	return false
end

local function laCuaMinh(vat)
	local nhanVat = nguoiChoi.Character
	if nhanVat and vat:IsDescendantOf(nhanVat) then
		return true
	end
	local mo = vat:FindFirstAncestorOfClass("Model")
	return mo ~= nil and mo.Name == nguoiChoi.Name
end

local boNhoNguoi = setmetatable({}, { __mode = "k" })

local function coHumanoid(mo)
	local ketQua = boNhoNguoi[mo]
	if ketQua == nil then
		ketQua = mo:FindFirstChildOfClass("Humanoid") ~= nil
		if banDo and mo:IsDescendantOf(banDo) then
			boNhoNguoi[mo] = ketQua
		end
	end
	return ketQua
end

local function thuocNhanVat(vat)
	local mo = vat:FindFirstAncestorOfClass("Model")
	while mo do
		if coHumanoid(mo) then
			return true
		end
		mo = mo:FindFirstAncestorOfClass("Model")
	end
	return false
end

local function trongThuMucHieuUng(khoi)
	local cha = khoi.Parent
	while cha and cha ~= Workspace do
		if tenHieuUng[string.lower(cha.Name)] then
			return true
		end
		cha = cha.Parent
	end
	return false
end

local function coTuongTac(khoi)
	return khoi:FindFirstChildWhichIsA("TouchTransmitter") ~= nil
		or khoi:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
		or khoi:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
end

local function kichThuocThuc(khoi)
	local s = khoi.Size
	local _, _, _, a, b, c, d, e, f, g, h, i = khoi.CFrame:GetComponents()
	local abs = math.abs
	return abs(a) * s.X + abs(b) * s.Y + abs(c) * s.Z,
		abs(d) * s.X + abs(e) * s.Y + abs(f) * s.Z,
		abs(g) * s.X + abs(h) * s.Y + abs(i) * s.Z
end

local loaiTru = {}
for _, con in ipairs(Workspace:GetChildren()) do
	if thuMucDong[con.Name] then
		table.insert(loaiTru, con)
	end
end

local thamSoTia = RaycastParams.new()
thamSoTia.FilterType = Enum.RaycastFilterType.Exclude
thamSoTia.FilterDescendantsInstances = loaiTru
thamSoTia.RespectCanCollide = true

local thamSoHop = OverlapParams.new()
thamSoHop.FilterType = Enum.RaycastFilterType.Exclude
thamSoHop.FilterDescendantsInstances = loaiTru
thamSoHop.RespectCanCollide = true
thamSoHop.MaxParts = 6

local thamSoBanKinh = OverlapParams.new()
thamSoBanKinh.FilterType = Enum.RaycastFilterType.Exclude
thamSoBanKinh.FilterDescendantsInstances = loaiTru

local function laNuoc(khoi)
	return khopTen(khoi.Name, tenNuoc) or (khoi.Size.X >= 1000 and khoi.Size.Z >= 1000)
end

local function loLung(khoi, x, y, z)
	local p = khoi.Position
	local day = p.Y - y / 2
	local benDuoi = Workspace:GetPartBoundsInBox(
		CFrame.new(p.X, day - 0.6, p.Z),
		Vector3.new(x * 0.5, 1, z * 0.5),
		thamSoHop
	)
	for _, vat in ipairs(benDuoi) do
		if vat ~= khoi and not laNuoc(vat) then
			return false
		end
	end
	local kq = Workspace:Raycast(Vector3.new(p.X, day - 0.05, p.Z), Vector3.new(0, -150, 0), thamSoTia)
	return kq ~= nil and kq.Distance > 5 and not laNuoc(kq.Instance)
end

local vatLieuDat = {
	[Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true,
	[Enum.Material.Sand] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Mud] = true,
	[Enum.Material.Snow] = true,
	[Enum.Material.Glacier] = true,
}

local function laMatDat(khoi, x, y, z)
	local ungVien = (y <= 4 and x * z >= 64)
		or (x >= 60 and z >= 60)
		or (vatLieuDat[khoi.Material] and x >= 12 and z >= 12)
	return ungVien and not loLung(khoi, x, y, z)
end

local function nenAnCanh(khoi)
	local goc, dao = viTri(khoi)
	if thuMucDong[goc.Name] or khopTen(goc.Name, tenDaoGiu) or (dao and khopTen(dao.Name, tenDaoGiu)) then
		return false
	end
	if goc ~= banDo and not khoi.Anchored then
		return false
	end
	if khopTen(khoi.Name, tenLoiDi) then
		return false
	end
	local x, y, z = kichThuocThuc(khoi)
	if not khoi.CanCollide then
		if x >= 200 and z >= 200 then
			return false
		end
		return not (khoi.Material == Enum.Material.Neon and y <= 4 and x * z >= 100)
	end
	if laCongTrinh(khoi, goc, dao) then
		return not (y <= 4 and x * z >= 64 and not loLung(khoi, x, y, z))
	end
	return not laMatDat(khoi, x, y, z)
end

local function nenAnHieuUng(khoi)
	if khoi.CanCollide then
		return false
	end
	return trongThuMucHieuUng(khoi)
		or (khoi.Size.Magnitude <= 8 and khopTen(khoi.Name, tenDaVun))
end

local function canAn(khoi)
	if khoi:FindFirstAncestorWhichIsA("Accoutrement") then
		return CauHinh.AnPhuKienNguoiKhac and not laCuaMinh(khoi), false
	end
	if khoi:IsA("SpawnLocation") or khoi:IsA("Seat") or khoi:IsA("VehicleSeat") then
		return false
	end
	local hieuUng = CauHinh.AnHieuUngKyNang and nenAnHieuUng(khoi)
	if not hieuUng and not (CauHinh.XoaNhaCayDa and nenAnCanh(khoi)) then
		return false
	end
	if khoi.Material == Enum.Material.CrackedLava or coTuongTac(khoi)
		or laVatQuy(khoi) or thuocNhanVat(khoi) then
		return false
	end
	return true, not hieuUng
end

local soDaAn = 0

local function anKhoi(khoi, caHinh)
	khoi.LocalTransparencyModifier = 1
	khoi.CastShadow = false
	if caHinh then
		khoi.Transparency = 1
		for _, con in ipairs(khoi:GetChildren()) do
			if con:IsA("Decal") then
				con.Transparency = 1
			elseif con:IsA("SurfaceGui") then
				con.Enabled = false
			end
		end
	end
	soDaAn = soDaAn + 1
end

local vatLieuGiuNguyen = {
	[Enum.Material.SmoothPlastic] = true,
	[Enum.Material.Neon] = true,
	[Enum.Material.ForceField] = true,
	[Enum.Material.CrackedLava] = true,
}

local function toiUuKhoi(khoi)
	if khoi.LocalTransparencyModifier >= 1 or khoi:GetAttribute("GiamLagGiu") then
		return
	end
	if CauHinh.TatBongDo then
		khoi.CastShadow = false
	end
	local an, caHinh = canAn(khoi)
	if an then
		anKhoi(khoi, caHinh)
		return
	end
	if CauHinh.VatLieuPhang and khoi.Anchored then
		khoi.Reflectance = 0
		local vatLieu = khoi.Material
		if not vatLieuGiuNguyen[vatLieu] then
			if vatLieuDat[vatLieu] then
				khoi:SetAttribute("GiamLagGiu", true)
			end
			if khoi.CanCollide and not khoi.CustomPhysicalProperties then
				khoi.CustomPhysicalProperties = PhysicalProperties.new(vatLieu)
			end
			dat(khoi, "MaterialVariant", "")
			khoi.Material = Enum.Material.SmoothPlastic
		end
	end
	if CauHinh.XoaHoaTiet and khoi:IsA("MeshPart") and not laVatQuy(khoi) then
		dat(khoi, "TextureID", "")
	end
end

local trongSuot = NumberSequence.new(1)
local daGan = setmetatable({}, { __mode = "k" })

local function toiUuHieuUng(vat)
	if vat:IsA("ParticleEmitter") then
		vat.Enabled = false
		vat.Rate = 0
		vat.Lifetime = NumberRange.new(0)
		vat:Clear()
	elseif vat:IsA("Trail") then
		vat.Enabled = false
		vat.Transparency = trongSuot
		vat:Clear()
	elseif vat:IsA("Beam") then
		vat.Enabled = false
		vat.Transparency = trongSuot
	elseif vat:IsA("Smoke") or vat:IsA("Fire") or vat:IsA("Sparkles") then
		vat.Enabled = false
	elseif vat:IsA("Explosion") or vat:IsA("ForceField") then
		vat.Visible = false
	elseif vat:IsA("Highlight") then
		if CauHinh.TatVienSang then
			vat.Enabled = false
		end
	elseif vat:IsA("PostEffect") then
		vat.Enabled = false
		if not daGan[vat] then
			daGan[vat] = true
			theoDoi(vat:GetPropertyChangedSignal("Enabled"):Connect(function()
				if vat.Enabled then
					vat.Enabled = false
				end
			end))
		end
	elseif vat:IsA("Clouds") then
		vat.Enabled = false
	elseif vat:IsA("Atmosphere") then
		vat.Density = 0
		vat.Haze = 0
		vat.Glare = 0
		vat.Offset = 0
	elseif vat:IsA("Sky") then
		vat.StarCount = 0
		vat.CelestialBodiesShown = false
	end
end

local function toiUu(vat)
	if vat:IsA("Terrain") then
		return
	end
	if vat:IsA("BasePart") then
		toiUuKhoi(vat)
	elseif vat:IsA("Decal") then
		if CauHinh.XoaHoaTiet and not laVatQuy(vat) then
			vat.Transparency = 1
		end
	elseif vat:IsA("SurfaceAppearance") then
		if CauHinh.XoaHoaTiet and not laVatQuy(vat) then
			vat:Destroy()
		end
	elseif vat:IsA("SpecialMesh") then
		if CauHinh.XoaHoaTiet and not laVatQuy(vat) then
			vat.TextureId = ""
		end
	elseif vat:IsA("Light") then
		if CauHinh.TatDenPhu then
			vat.Enabled = false
		end
	elseif vat:IsA("Clothing") or vat:IsA("ShirtGraphic") then
		if CauHinh.XoaQuanAo and not laCuaMinh(vat) then
			vat:Destroy()
		end
	elseif vat:IsA("Humanoid") then
		if CauHinh.AnTenNguoiKhac and not laCuaMinh(vat) then
			vat.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	elseif vat:IsA("VideoFrame") then
		vat.Playing = false
	elseif vat:IsA("BillboardGui") or vat:IsA("SurfaceGui") then
		local gioiHan = CauHinh.KhoangHienBang
		local cha = vat.Parent
		if CauHinh.TatSoSatThuong and vat.Name == "DamageCounter" then
			vat.Enabled = false
		elseif vat:IsA("SurfaceGui") and cha:IsA("BasePart") and cha.LocalTransparencyModifier >= 1 then
			vat.Enabled = false
		elseif gioiHan > 0 and not vat.AlwaysOnTop
			and (vat.MaxDistance == 0 or vat.MaxDistance > gioiHan) then
			vat.MaxDistance = gioiHan
		end
	elseif CauHinh.TatHieuUng then
		toiUuHieuUng(vat)
	end
end

local cacLoai = {
	"BasePart", "Decal", "SurfaceAppearance", "SpecialMesh", "Light", "Clothing",
	"ShirtGraphic", "Humanoid", "VideoFrame", "ParticleEmitter", "Trail", "Beam",
	"Smoke", "Fire", "Sparkles", "Explosion", "ForceField", "PostEffect",
	"Clouds", "Highlight", "Atmosphere", "Sky", "BillboardGui", "SurfaceGui",
}

local boNhoLoai = {}

local function lienQuan(vat)
	local tenLop = vat.ClassName
	local ketQua = boNhoLoai[tenLop]
	if ketQua == nil then
		ketQua = false
		for _, loai in ipairs(cacLoai) do
			if vat:IsA(loai) then
				ketQua = true
				break
			end
		end
		boNhoLoai[tenLop] = ketQua
	end
	return ketQua
end

local hangNhanh = { dau = 1, cuoi = 0 }
local hangThuong = { dau = 1, cuoi = 0 }
local dangXuLy = false
local gocHieuUng = nil

local loaiUuTien = {
	ParticleEmitter = true, Trail = true, Beam = true, Smoke = true,
	Fire = true, Sparkles = true, Explosion = true,
}

local function layRa(hang)
	local dau = hang.dau
	if dau > hang.cuoi then
		return nil
	end
	local vat = hang[dau]
	hang[dau] = nil
	if dau == hang.cuoi then
		hang.dau, hang.cuoi = 1, 0
	else
		hang.dau = dau + 1
	end
	return vat
end

local function nghi(nganSach)
	local truoc = os.clock()
	task.wait()
	if os.clock() - truoc > 1 / 35 then
		return nganSach * 0.5
	end
	return nganSach
end

local function xuLyHang()
	local han = 0.001
	local moc = os.clock()
	while true do
		local vat = layRa(hangNhanh) or layRa(hangThuong)
		if not vat then
			break
		end
		if vat.Parent then
			pcall(toiUu, vat)
		end
		if os.clock() - moc > han then
			han = nghi(0.001)
			moc = os.clock()
		end
	end
	dangXuLy = false
end

local function themVao(vat)
	if not lienQuan(vat) then
		return
	end
	gocHieuUng = gocHieuUng or Workspace:FindFirstChild("_WorldOrigin")
	local hang = hangThuong
	if loaiUuTien[vat.ClassName] or (gocHieuUng and vat:IsDescendantOf(gocHieuUng)) then
		hang = hangNhanh
	end
	hang.cuoi = hang.cuoi + 1
	hang[hang.cuoi] = vat
	if not dangXuLy then
		dangXuLy = true
		task.defer(xuLyHang)
	end
end

local function nhinThay(khoi)
	return khoi.Transparency < 0.95 and khoi.LocalTransparencyModifier < 1
end

local daGhi = {}

local function xoaTaiDiem(x, y)
	local tia = Workspace.CurrentCamera:ScreenPointToRay(x, y)
	local boQua = { table.unpack(loaiTru) }
	local thamSo = RaycastParams.new()
	thamSo.FilterType = Enum.RaycastFilterType.Exclude
	local kq = nil
	for _ = 1, 40 do
		thamSo.FilterDescendantsInstances = boQua
		local trung = Workspace:Raycast(tia.Origin, tia.Direction * 1000, thamSo)
		if not trung or trung.Instance:IsA("Terrain") then
			return
		end
		if nhinThay(trung.Instance) then
			kq = trung
			break
		end
		table.insert(boQua, trung.Instance)
	end
	if not kq then
		return
	end
	local dich = kq.Instance
	if dich:FindFirstAncestorWhichIsA("Accoutrement") or thuocNhanVat(dich) or laVatQuy(dich) then
		return
	end
	anKhoi(dich, true)
	for _, khoi in ipairs(Workspace:GetPartBoundsInRadius(kq.Position, CauHinh.BanKinhXoa, thamSoBanKinh)) do
		if not khoi:IsA("Terrain") and nhinThay(khoi) and not khoi:GetAttribute("GiamLagGiu")
			and not khopTen(khoi.Name, tenLoiDi) and not coTuongTac(khoi)
			and not laVatQuy(khoi) and not thuocNhanVat(khoi) then
			local sx, sy, sz = kichThuocThuc(khoi)
			if not laMatDat(khoi, sx, sy, sz) then
				anKhoi(khoi, true)
			end
		end
	end
	if setclipboard then
		table.insert(daGhi, dich:GetFullName() .. " | " .. tostring(dich.Size))
		pcall(setclipboard, table.concat(daGhi, "\n"))
	end
end

local function taoNutXoa()
	local man = Instance.new("ScreenGui")
	man.Name = "NutXoaTay"
	man.ResetOnSpawn = false

	local nut = Instance.new("TextButton")
	nut.Size = UDim2.new(0, 84, 0, 30)
	nut.Position = UDim2.new(0, 8, 0.5, -15)
	nut.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
	nut.TextColor3 = Color3.fromRGB(255, 255, 255)
	nut.TextSize = 14
	nut.Text = "XÓA: TẮT"
	nut.Parent = man

	local xong = pcall(function()
		man.Parent = (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if not xong then
		man.Parent = nguoiChoi:WaitForChild("PlayerGui")
	end
	trangThai.bang = man

	local bat = false
	theoDoi(nut.Activated:Connect(function()
		bat = not bat
		nut.Text = bat and "XÓA: BẬT" or "XÓA: TẮT"
	end))
	theoDoi(UserInputService.TouchTapInWorld:Connect(function(diem, daXuLy)
		if bat and not daXuLy then
			xoaTaiDiem(diem.X, diem.Y)
		end
	end))
	theoDoi(UserInputService.InputBegan:Connect(function(dauVao, daXuLy)
		if bat and not daXuLy and dauVao.UserInputType == Enum.UserInputType.MouseButton1 then
			xoaTaiDiem(dauVao.Position.X, dauVao.Position.Y)
		end
	end))
end

local function toiUuAnhSang()
	if CauHinh.TatBongDo then
		dat(Lighting, "GlobalShadows", false)
		dat(Lighting, "ShadowSoftness", 0)
	end
	dat(Lighting, "FogStart", 9e9)
	dat(Lighting, "FogEnd", 9e9)
	dat(Lighting, "EnvironmentDiffuseScale", 0)
	dat(Lighting, "EnvironmentSpecularScale", 0)
	dat(Lighting, "Brightness", 2)
	dat(Lighting, "OutdoorAmbient", Color3.fromRGB(140, 140, 140))
	dat(Workspace, "GlobalWind", Vector3.new(0, 0, 0))

	local diaHinh = Workspace:FindFirstChildOfClass("Terrain")
	if diaHinh then
		dat(diaHinh, "WaterWaveSize", 0)
		dat(diaHinh, "WaterWaveSpeed", 0)
		dat(diaHinh, "WaterReflectance", 0)
		if sethiddenproperty then
			pcall(sethiddenproperty, diaHinh, "Decoration", false)
		end
	end
end

local function toiUuChatLuong()
	pcall(function()
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
	end)
	pcall(function()
		settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level04
	end)
	pcall(function()
		UserSettings():GetService("UserGameSettings").SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
	end)
	pcall(function()
		game:GetService("MaterialService").Use2022Materials = false
	end)
	if sethiddenproperty then
		pcall(function()
			sethiddenproperty(Lighting, "Technology", Enum.Technology.Voxel)
		end)
	end
	if setfpscap then
		pcall(setfpscap, CauHinh.GioiHanFPS)
	end
end

local function tatSoSatThuong()
	if not CauHinh.TatSoSatThuong then
		return
	end
	local nut = ReplicatedStorage
	for _, ten in ipairs({ "Assets", "GUI", "DamageCounter" }) do
		nut = nut:FindFirstChild(ten)
		if not nut then
			return
		end
	end
	dat(nut, "Enabled", false)
end

local function tatRungCamera()
	local thuMuc = ReplicatedStorage:FindFirstChild("Util")
	local vat = (thuMuc and thuMuc:FindFirstChild("CameraShaker"))
		or ReplicatedStorage:FindFirstChild("CameraShaker", true)
	if not vat or not vat:IsA("ModuleScript") then
		return
	end
	pcall(function()
		local thuVien = require(vat)
		local capNhat = thuVien.Update
		if type(capNhat) == "function" and not rawget(thuVien, "DaTatRung") then
			thuVien.DaTatRung = true
			thuVien.Update = function(...)
				capNhat(...)
				return CFrame.new()
			end
		end
	end)
end

local function chay()
	thongBao("Đang dọn bản đồ, chờ vài giây...")
	toiUuChatLuong()
	toiUuAnhSang()
	tatSoSatThuong()
	if CauHinh.GiamRungLac then
		task.spawn(tatRungCamera)
	end

	local cacGoc = { Workspace, Lighting }
	for _, goc in ipairs(cacGoc) do
		theoDoi(goc.DescendantAdded:Connect(themVao))
	end
	if CauHinh.TatBongDo then
		theoDoi(Lighting:GetPropertyChangedSignal("GlobalShadows"):Connect(function()
			if Lighting.GlobalShadows then
				Lighting.GlobalShadows = false
			end
		end))
	end

	local han = 0.003
	local moc = os.clock()
	for _, goc in ipairs(cacGoc) do
		for _, vat in ipairs(goc:GetDescendants()) do
			if lienQuan(vat) then
				pcall(toiUu, vat)
			end
			if os.clock() - moc > han then
				han = nghi(0.003)
				moc = os.clock()
			end
		end
	end

	if CauHinh.NutXoaTay then
		taoNutXoa()
	end
	if CauHinh.TatVe3D then
		pcall(function()
			RunService:Set3dRenderingEnabled(false)
		end)
	end
	local loiNhan = "Xong! Đã ẩn " .. soDaAn .. " khối."
	if CauHinh.NutXoaTay then
		loiNhan = loiNhan .. " Còn sót: bật nút XÓA rồi chạm vào."
	end
	thongBao(loiNhan)
end

local thanhCong, loi = pcall(chay)
trangThai.dangChay = false
if not thanhCong then
	warn("[Giảm Lag] " .. tostring(loi))
end
