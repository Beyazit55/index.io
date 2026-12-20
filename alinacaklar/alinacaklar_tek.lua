-- ============================================================
-- ALINACAKLAR - TEK ADDON
-- Alinacaklarpartı kutusunun icindeki yapiyi GitHub'daki veriden indirir,
-- Studio'daki gibi gruplar (Model) halinde kurar. Ana grup: "Alinacaklar".
-- NORMAL addon olarak ekle (Run Once 10 saniyede durur).
--
-- Komutlar (:addoncommands menusu veya /command <id>):
--   alinburada  -> Yapiyi TAM DURDUGUN YERE kurar (zemini ayaginin altinda,
--                  sen yapinin ortasinda kalirsin). Spawn'da dur, bunu calistir.
--   alinkur     -> Yapiyi sil ve son konumda bastan kur
--   alinsil     -> Yapiyi kaldir
--
-- KALICI YAPMAK: alinburada'dan sonra konsolda
--   "local KONUM = Vector3.new(...)" satiri yazar. O satiri asagidakiyle
--   degistir; sunucu her acildiginda yapi orada kurulur.
-- ============================================================

-- Yapinin TABAN ORTASININ konumu. nil = Studio'daki orijinal yer.
local KONUM = nil
-- Yapiyi merkezin etrafinda dondur (derece). 0 = orijinal yon.
local DONUS = 0

local DAL = "49oda"
local KLASOR = "alinacaklar"
local ANA_ISIM = "Alinacaklar"
local URLLER = {
	"https://raw.githubusercontent.com/Beyazit55/index.io/" .. DAL .. "/" .. KLASOR .. "/veri.json",
	"https://cdn.jsdelivr.net/gh/Beyazit55/index.io@" .. DAL .. "/" .. KLASOR .. "/veri.json",
}

local TIPLER = { "Part", "WedgePart", "CornerWedgePart", "TrussPart", "Seat" }
local YUZLER = { "Front", "Back", "Left", "Right", "Top", "Bottom" }
local MESH_TIPLERI = { "FileMesh", "Brick", "Sphere", "Cylinder", "Wedge", "Head" }
local ISIK_SINIF = { "PointLight", "SpotLight", "SurfaceLight" }

local function log(m) pcall(print, "[Alinacaklar] " .. m) end

-- ------------------------------------------------------------
-- 1) Veriyi indir
-- ------------------------------------------------------------
local function indir()
	for deneme = 1, 3 do
		for k = 1, #URLLER do
			local ok, res = pcall(http, URLLER[k])
			if ok and type(res) == "table" and res.Success and type(res.Body) == "string" then
				local ok2, veri = pcall(jsonDecode, res.Body)
				if ok2 and type(veri) == "table" and type(veri.V) == "table" then
					return veri
				end
				log("Veri bozuk geldi: " .. URLLER[k])
			else
				log("Indirilemedi (" .. deneme .. ". deneme): " .. URLLER[k])
			end
		end
		task.wait(5)
	end
	return nil
end

-- ------------------------------------------------------------
-- 2) Kurulum
-- ------------------------------------------------------------
local VERI = nil
local model = nil
local gruplar = {}
local isimKuyrugu = {}
local kuruluyor = false
local sonKonum = KONUM

local function parcaKur(D, KOK, v, hedef)
	local p
	pcall(function() p = Instance.new(TIPLER[v.tip] or "Part") end)
	if not p then p = Instance.new("Part") end
	p.Anchored = true
	p.Size = v.boyut
	p.CFrame = KOK * CFrame.new(v.poz)
		* CFrame.Angles(0, math.rad(v.don[2]), 0)
		* CFrame.Angles(math.rad(v.don[1]), 0, 0)
		* CFrame.Angles(0, 0, math.rad(v.don[3]))
	local c = D.RENK[v.renk] or { 163, 162, 165 }
	p.Color = Color3.new(c[1] / 255, c[2] / 255, c[3] / 255)
	local m = D.MAT[v.mat]
	if m and m ~= "Plastic" then pcall(function() p.Material = Enum.Material[m] end) end
	pcall(function()
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end)
	if v.saydam > 0 then p.Transparency = v.saydam end
	if not v.carpisma then p.CanCollide = false end
	if v.yansima > 0 then pcall(function() p.Reflectance = v.yansima end) end
	if v.sekil == 1 then pcall(function() p.Shape = Enum.PartType.Ball end) end
	if v.sekil == 2 then pcall(function() p.Shape = Enum.PartType.Cylinder end) end

	-- Gruba koy (olmazsa haritaya). Icine bir sey koymadan ONCE.
	local ok = hedef and pcall(function() p.Parent = hedef end)
	if not ok or p.Parent == nil then f(p) end

	local e = D.MESH[v.mesh]
	if e then
		pcall(function()
			local x = Instance.new("SpecialMesh")
			x.MeshType = Enum.MeshType[MESH_TIPLERI[e[1]] or "FileMesh"]
			if e[2] > 0 then x.MeshId = "rbxassetid://" .. e[2] end
			if e[3] > 0 then x.TextureId = "rbxassetid://" .. e[3] end
			x.Scale = Vector3.new(e[4], e[5], e[6])
			if e[7] ~= 0 or e[8] ~= 0 or e[9] ~= 0 then x.Offset = Vector3.new(e[7], e[8], e[9]) end
			x.Parent = p
		end)
	end

	for _, d in ipairs(v.dekallar) do
		pcall(function()
			local x = Instance.new(d.tur == 1 and "Texture" or "Decal")
			x.Texture = "rbxassetid://" .. d.doku
			x.Face = Enum.NormalId[YUZLER[d.yuz] or "Front"]
			if d.saydam > 0 then x.Transparency = d.saydam end
			if d.tur == 1 then
				x.StudsPerTileU = d.u
				x.StudsPerTileV = d.v
			end
			x.Parent = p
		end)
	end

	local l = D.ISIK[v.isik]
	if l then
		pcall(function()
			local x = Instance.new(ISIK_SINIF[l[1]] or "PointLight")
			x.Brightness = l[2]
			x.Color = Color3.new(l[3] / 255, l[4] / 255, l[5] / 255)
			x.Range = l[6]
			if l[1] ~= 1 then
				x.Angle = l[7]
				x.Face = Enum.NormalId[YUZLER[l[8]] or "Front"]
			end
			x.Shadows = (l[9] == 1)
			x.Parent = p
		end)
	end
end

local function sil()
	if model then pcall(function() model:Destroy() end) end
	model = nil
	gruplar = {}
	isimKuyrugu = {}
end

local function kur(yeniKonum)
	if kuruluyor then return end
	if yeniKonum then sonKonum = yeniKonum end
	kuruluyor = true
	sil()

	if not VERI then VERI = indir() end
	local D = VERI
	if not D then
		log("HATA: Veri indirilemedi. GitHub adresini kontrol et.")
		kuruluyor = false
		return
	end

	local merkez = sonKonum or Vector3.new(D.K[1], D.K[2], D.K[3])
	local KOK = CFrame.new(merkez) * CFrame.Angles(0, math.rad(DONUS), 0)

	-- Grup: once haritaya ekle, sonra parcalari icine koy
	pcall(function()
		model = Instance.new("Model")
		f(model)
	end)
	table.insert(isimKuyrugu, { model, ANA_ISIM })

	-- Alt gruplar (ust grup her zaman once gelir)
	for gi, g in ipairs(D.GRUP or {}) do
		local ust = (g[1] == 0) and model or gruplar[g[1]]
		local m = nil
		pcall(function()
			m = Instance.new("Model")
			m.Parent = ust
		end)
		if m and m.Parent ~= nil then
			gruplar[gi] = m
			table.insert(isimKuyrugu, { m, g[2] })
		else
			gruplar[gi] = ust -- grup kurulamazsa parcalar ustune gider
		end
	end

	local V = D.V
	local i, kurulan, hatali = 1, 0, 0
	while i <= #V do
		local b = V[i]
		local v = {
			tip = V[i + 1],
			boyut = Vector3.new(V[i + 2], V[i + 3], V[i + 4]),
			poz = Vector3.new(V[i + 5], V[i + 6], V[i + 7]),
			renk = V[i + 8],
			mat = V[i + 9],
			grup = V[i + 10],
			don = { 0, 0, 0 }, saydam = 0, carpisma = true, sekil = 0,
			mesh = 0, dekallar = {}, isik = 0, yansima = 0,
		}
		i = i + 11
		if b % 2 >= 1 then v.don = { V[i], V[i + 1], V[i + 2] } i = i + 3 end
		if b % 4 >= 2 then v.saydam = V[i] i = i + 1 end
		if b % 8 >= 4 then v.carpisma = false end
		if b % 16 >= 8 then v.sekil = V[i] i = i + 1 end
		if b % 32 >= 16 then v.mesh = V[i] i = i + 1 end
		if b % 64 >= 32 then
			local n = V[i]
			i = i + 1
			for _ = 1, n do
				local d = { tur = V[i], doku = V[i + 1], yuz = V[i + 2], saydam = V[i + 3] }
				i = i + 4
				if d.tur == 1 then
					d.u, d.v = V[i], V[i + 1]
					i = i + 2
				end
				v.dekallar[#v.dekallar + 1] = d
			end
		end
		if b % 128 >= 64 then v.isik = V[i] i = i + 1 end
		if b % 256 >= 128 then v.yansima = V[i] i = i + 1 end

		local hedef = (v.grup and v.grup > 0 and gruplar[v.grup]) or model
		if pcall(parcaKur, D, KOK, v, hedef) then kurulan = kurulan + 1 else hatali = hatali + 1 end
		if (kurulan + hatali) % 25 == 0 then task.wait() end
	end

	log("Kuruldu: " .. kurulan .. "/" .. tostring(D.N) .. " parca, hatali: " .. hatali
		.. " | konum " .. math.floor(merkez.X + 0.5) .. ", " .. math.floor(merkez.Y + 0.5) .. ", " .. math.floor(merkez.Z + 0.5))
	kuruluyor = false
end

-- ------------------------------------------------------------
-- 3) Calistir
-- ------------------------------------------------------------
kur()

-- Grup isimleri (yazilar 60 sn sinirina takilabilir; sirayla, yavas yavas verilir)
local function isimVer()
	while #isimKuyrugu > 0 do
		local e = isimKuyrugu[1]
		local ok = pcall(function() e[1].Name = e[2] end)
		if not ok then return end -- sinira takildi, sonra tekrar dene
		table.remove(isimKuyrugu, 1)
		task.wait(1)
	end
end
isimVer()

-- Oyuncunun ayaginin altindaki nokta
local function ayakKonumu(player)
	local ok, cf = pcall(getPlayerPosition, player)
	if not ok or cf == nil then return nil end
	local poz = nil
	pcall(function() poz = cf.Position end)
	if poz == nil then pcall(function() if cf.X then poz = cf end end) end
	if poz == nil then return nil end
	return poz - Vector3.new(0, 3, 0) -- karakter merkezi yerden ~3 stud yukarida
end

local function yuvarla(x) return math.floor(x * 10 + 0.5) / 10 end

local function komutKaydet()
	return pcall(function()
		registerAddonCommand("alinburada", "Yapiyi Buraya Kur", function(player)
			local ayak = ayakKonumu(player)
			if not ayak then
				log("HATA: Oyuncunun konumu alinamadi.")
				return
			end
			kur(ayak)
			log("Kalici yapmak icin addon'daki satiri degistir: local KONUM = Vector3.new("
				.. yuvarla(ayak.X) .. ", " .. yuvarla(ayak.Y) .. ", " .. yuvarla(ayak.Z) .. ")")
		end)
		registerAddonCommand("alinkur", "Yapiyi Yeniden Kur", function(player)
			kur()
		end)
		registerAddonCommand("alinsil", "Yapiyi Kaldir", function(player)
			sil()
			log("Yapi kaldirildi.")
		end)
	end)
end
local kayitli = komutKaydet()

while true do
	task.wait(15)
	isimVer()
	if not kayitli then
		kayitli = komutKaydet()
		if kayitli then log("Komutlar kaydedildi: alinburada, alinkur, alinsil") end
	end
end
