--!strict
-- BALL HUNT — builds the bright 3D VICTORY PLAZA (lobby) and the neon
-- MATCHMAKING HALL. Pure presentation: movement bounds and the portal trigger
-- live in Config and LobbyLogic, the server moves players; this module only
-- creates geometry.
--
-- Visual targets (UPDATED PDF, Reference 5 / Reference 6):
--   * Lobby: open lavender checker-tiled plaza, white picket fences, bright
--     grass gardens with cherry-blossom + green trees, blue paw banners, an
--     arched cyan neon PLAY portal with cyan chevrons and a BALL HUNT sign,
--     a tilted dark-navy BALL HUNT billboard on a glowing blue pedestal and
--     light periwinkle stadium stands behind the portal.
--   * Hall: dark navy room, tall blue window frames, bright cyan ceiling /
--     floor neon strips and a clean lavender-blue tiled floor. No 3D signage
--     (the mode cards are a ScreenGui overlay; 3D text used to show through).
--
-- Solid parts are flagged CanQuery = true only where the third-person camera
-- should pull in (portal pillars / hall walls); decor stays non-query so the
-- camera glides smoothly.

local BuildUtil = require(script.Parent.BuildUtil)
local part = BuildUtil.part
local block = BuildUtil.block
local ball = BuildUtil.ball
local disc = BuildUtil.disc
local sign = BuildUtil.sign

local LobbyBuilder = {}

local C = {
	-- Plaza floor: saturated lavender tiles with deeper seams (Ref 5 lobby).
	tileA = Color3.fromRGB(188, 168, 238),
	tileB = Color3.fromRGB(170, 148, 226),
	grout = Color3.fromRGB(104, 88, 158),
	-- Greens / garden.
	grass = Color3.fromRGB(86, 196, 76),
	grassDark = Color3.fromRGB(56, 158, 62),
	leaf = Color3.fromRGB(62, 190, 74),
	leafLight = Color3.fromRGB(124, 228, 108),
	pinkBloom = Color3.fromRGB(255, 124, 204),
	pinkBloomLight = Color3.fromRGB(255, 178, 228),
	pinkBloomDeep = Color3.fromRGB(236, 84, 174),
	trunk = Color3.fromRGB(128, 86, 62),
	-- Blues / navy.
	navyDeep = Color3.fromRGB(8, 16, 44),
	navy = Color3.fromRGB(16, 30, 68),
	royal = Color3.fromRGB(32, 88, 226),
	royalDark = Color3.fromRGB(20, 58, 178),
	royalLight = Color3.fromRGB(86, 152, 252),
	cyan = Color3.fromRGB(62, 216, 255),
	cyanLight = Color3.fromRGB(160, 240, 255),
	pink = Color3.fromRGB(255, 130, 212),
	gold = Color3.fromRGB(255, 201, 64),
	goldDeep = Color3.fromRGB(224, 150, 30),
	white = Color3.fromRGB(252, 252, 255),
	offWhite = Color3.fromRGB(232, 232, 250),
	-- Stands (light periwinkle like the reference bowl).
	standA = Color3.fromRGB(112, 132, 208),
	standB = Color3.fromRGB(88, 108, 186),
	standLip = Color3.fromRGB(156, 176, 236),
	-- Hall.
	hallFloorGrout = Color3.fromRGB(44, 50, 112),
	hallTileA = Color3.fromRGB(122, 130, 210),
	hallTileB = Color3.fromRGB(104, 112, 194),
	hallWall = Color3.fromRGB(20, 40, 104),
	hallWainscot = Color3.fromRGB(30, 62, 150),
	hallFrame = Color3.fromRGB(52, 112, 248),
	hallFrameDeep = Color3.fromRGB(30, 70, 196),
	hallPane = Color3.fromRGB(10, 22, 64),
	mint = Color3.fromRGB(150, 244, 190),
}

local CROWD_COLORS = {
	Color3.fromRGB(255, 128, 186),
	Color3.fromRGB(255, 252, 246),
	Color3.fromRGB(118, 176, 255),
	Color3.fromRGB(255, 208, 98),
	Color3.fromRGB(176, 236, 150),
	Color3.fromRGB(255, 160, 132),
	Color3.fromRGB(198, 160, 255),
}

-- Paw footprint: pad + four toe blocks (local X right, local Y up, studs at
-- scale 1). Used for the blue paw banners and the BALL HUNT billboard.
local PAW_BITS = {
	{ 0, -0.3, 2.6, 2.0 },
	{ -0.62, 1.3, 1.0, 1.3 },
	{ 0.62, 1.3, 1.0, 1.3 },
	{ -1.74, 0.56, 1.0, 1.25 },
	{ 1.74, 0.56, 1.0, 1.25 },
}

-- Places a paw decal made of thin blocks on a plane `baseCFrame` (local +Z is
-- the visible face). `z` is the local depth offset of the decal.
local function pawOn(
	parent: Instance,
	prefix: string,
	baseCFrame: CFrame,
	ox: number,
	oy: number,
	z: number,
	scale: number,
	color: Color3,
	thickness: number,
	material: Enum.Material?
)
	for i, b in ipairs(PAW_BITS) do
		local p = block(parent, string.format("%s_%d", prefix, i), Vector3.new(b[3] * scale, b[4] * scale, thickness), Vector3.new(0, 0, 0), color, material)
		p.CFrame = baseCFrame * CFrame.new(ox + b[1] * scale, oy + b[2] * scale, z)
		p.CanQuery = false
		p.CastShadow = false
	end
end

-- Flat checker tiles laid over a darker grout slab (the slab is built by the
-- caller; tiles sit with their top at yTop).
local function tileFloor(
	parent: Instance,
	prefix: string,
	xMin: number,
	xMax: number,
	zMin: number,
	zMax: number,
	tile: number,
	gap: number,
	yTop: number,
	colorA: Color3,
	colorB: Color3,
	ox: number,
	oz: number
)
	local cols = math.max(1, math.floor((xMax - xMin) / tile + 0.5))
	local rows = math.max(1, math.floor((zMax - zMin) / tile + 0.5))
	local tx = (xMax - xMin) / cols
	local tz = (zMax - zMin) / rows
	for ix = 0, cols - 1 do
		for iz = 0, rows - 1 do
			local cx = ox + xMin + (ix + 0.5) * tx
			local cz = oz + zMin + (iz + 0.5) * tz
			local col = if (ix + iz) % 2 == 0 then colorA else colorB
			block(parent, prefix, Vector3.new(tx - gap, 0.04, tz - gap), Vector3.new(cx, yTop - 0.02, cz), col)
		end
	end
end

-- Rounded tree made of a trunk block and overlapping foliage balls.
local function makeTree(parent: Instance, kind: string, x: number, z: number, scale: number)
	block(parent, "Trunk", Vector3.new(1.8 * scale, 5.4 * scale, 1.8 * scale), Vector3.new(x, 2.7 * scale, z), C.trunk, nil, 0, true)
	local a = if kind == "cherry" then C.pinkBloom else C.leaf
	local b = if kind == "cherry" then C.pinkBloomLight else C.leafLight
	local c = if kind == "cherry" then C.pinkBloomDeep else C.grassDark
	ball(parent, "Canopy", 7.4 * scale, Vector3.new(x, 7.2 * scale, z), a)
	ball(parent, "Canopy", 5.4 * scale, Vector3.new(x - 2.5 * scale, 6.2 * scale, z + 1.1 * scale), b)
	ball(parent, "Canopy", 5.4 * scale, Vector3.new(x + 2.6 * scale, 6.5 * scale, z - 1.2 * scale), a)
	ball(parent, "Canopy", 4.6 * scale, Vector3.new(x + 0.3 * scale, 9.6 * scale, z + 0.5 * scale), b)
	ball(parent, "CanopyPop", 2.2 * scale, Vector3.new(x - 3.6 * scale, 5.0 * scale, z - 1.6 * scale), c)
	ball(parent, "CanopyPop", 2.0 * scale, Vector3.new(x + 3.8 * scale, 5.2 * scale, z + 1.5 * scale), c)
end

local function bushCluster(parent: Instance, x: number, z: number, scale: number)
	ball(parent, "Bush", 3.4 * scale, Vector3.new(x, 1.5 * scale, z), C.leaf)
	ball(parent, "Bush", 2.7 * scale, Vector3.new(x + 1.5 * scale, 1.2 * scale, z + 0.7 * scale), C.grassDark)
	ball(parent, "Bush", 2.5 * scale, Vector3.new(x - 1.4 * scale, 1.15 * scale, z - 0.6 * scale), C.leafLight)
	ball(parent, "Bush", 2.0 * scale, Vector3.new(x + 0.3 * scale, 2.5 * scale, z - 0.2 * scale), C.leaf)
end

-- ---------------------------------------------------------------- lobby ----

local function buildLobby(root: Instance, cfg: any)
	local f = Instance.new("Folder")
	f.Name = "Lobby"
	f.Parent = root
	local ox, oz = 0, 0

	-- ------------------------------------------------------------- ground ----
	-- Dark lavender grout slab under the tiles + bright grass gardens beyond
	-- the fences on both sides.
	block(f, "PlazaGrout", Vector3.new(124, 1.0, 96), Vector3.new(ox, -0.52, oz + 3), C.grout)
	tileFloor(f, "PlazaTile", -45, 45, -36, 45, 9, 0.24, 0, C.tileA, C.tileB, ox, oz)
	block(f, "GardenLeft", Vector3.new(13, 0.34, 84), Vector3.new(ox - 52.5, 0.08, oz + 4.5), C.grass)
	block(f, "GardenRight", Vector3.new(13, 0.34, 84), Vector3.new(ox + 52.5, 0.08, oz + 4.5), C.grass)
	-- Soft inlaid landing circle at the spawn point.
	local spawnZ = oz + (cfg.Lobby and cfg.Lobby.Spawn and cfg.Lobby.Spawn.z or 6)
	disc(f, "SpawnInlay", 4.8, 0.03, Vector3.new(ox, 0.012, spawnZ), C.royalLight, nil, 0.35)
	disc(f, "SpawnInlayCore", 3.9, 0.036, Vector3.new(ox, 0.016, spawnZ), C.tileA, nil, 0.1)
	block(f, "InlayX", Vector3.new(7.2, 0.04, 0.3), Vector3.new(ox, 0.02, spawnZ), C.white, nil, 0.35)
	block(f, "InlayZ", Vector3.new(0.3, 0.04, 7.2), Vector3.new(ox, 0.02, spawnZ), C.white, nil, 0.35)

	-- ------------------------------------------------------------- fences ----
	-- White picket fences around the plaza (sides + back + front beside the
	-- portal opening). Posts every 4 studs, two clean white rails.
	local function fenceRun(x1: number, z1: number, x2: number, z2: number)
		local mid = Vector3.new(ox + (x1 + x2) * 0.5, 0, oz + (z1 + z2) * 0.5)
		local alongX = math.abs(x2 - x1) >= math.abs(z2 - z1)
		local len = if alongX then math.abs(x2 - x1) else math.abs(z2 - z1)
		local railSize = if alongX then Vector3.new(len, 0.3, 0.26) else Vector3.new(0.26, 0.3, len)
		block(f, "FenceRailTop", railSize, Vector3.new(mid.X, 1.28, mid.Z), C.white)
		block(f, "FenceRailLow", railSize, Vector3.new(mid.X, 0.68, mid.Z), C.offWhite)
		local n = math.max(1, math.floor(len / 4 + 0.5))
		for i = 0, n do
			local t = i / n
			local px = ox + x1 + (x2 - x1) * t
			local pz = oz + z1 + (z2 - z1) * t
			block(f, "FencePost", Vector3.new(0.62, 1.76, 0.62), Vector3.new(px, 0.88, pz), C.white)
			ball(f, "FenceCap", 0.78, Vector3.new(px, 1.86, pz), C.offWhite)
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		fenceRun(sx * 45.6, -30, sx * 45.6, 40.6)
		fenceRun(sx * 12.4, -30.6, sx * 45.6, -30.6)
	end
	fenceRun(-45.6, 40.6, 45.6, 40.6)

	-- ------------------------------------------------------------- trees -----
	-- Garden trees along both sides beyond the fence.
	local sideTrees = {
		{ -51.5, 33, "cherry", 1.18 }, { -50.5, 22, "green", 1.05 }, { -51.5, 11, "cherry", 1.12 },
		{ -50.5, 0, "green", 1.0 }, { -51.5, -11, "cherry", 1.16 }, { -50.5, -22, "green", 1.02 },
		{ 51.5, 33, "cherry", 1.16 }, { 50.5, 22, "green", 1.03 }, { 51.5, 11, "cherry", 1.1 },
		{ 50.5, 0, "green", 1.0 }, { 51.5, -11, "cherry", 1.15 }, { 50.5, -22, "green", 1.02 },
	}
	for _, t in ipairs(sideTrees) do
		makeTree(f, t[3], ox + t[1], oz + t[2], t[4])
	end
	-- Trees flanking / behind the portal, in front of the stands.
	local portalTrees = {
		{ -26, -39.5, "cherry", 1.5 }, { -39, -40.5, "cherry", 1.34 }, { -50, -38, "green", 1.15 },
		{ 26, -39.5, "cherry", 1.5 }, { 39, -40.5, "cherry", 1.34 }, { 50, -38, "green", 1.15 },
	}
	for _, t in ipairs(portalTrees) do
		makeTree(f, t[3], ox + t[1], oz + t[2], t[4])
	end

	-- Bushes at the plaza corners + beside the portal.
	bushCluster(f, ox - 43, oz + 37, 1.0)
	bushCluster(f, ox + 43, oz + 37, 1.0)
	bushCluster(f, ox - 43, oz - 26, 0.9)
	bushCluster(f, ox + 43, oz - 26, 0.9)
	bushCluster(f, ox - 18.5, oz - 27.5, 0.78)
	bushCluster(f, ox + 18.5, oz - 27.5, 0.78)

	-- Small flowers dotted along both grass gardens.
	local flowerColors = { Color3.fromRGB(255, 226, 98), C.pinkBloom, C.white, Color3.fromRGB(130, 200, 255) }
	for i = 0, 17 do
		local side = if i % 2 == 0 then -1 else 1
		local gx = ox + side * (47.6 + ((i * 5) % 9) * 0.62)
		local gz = oz + 36 - i * 4.2
		local col = flowerColors[(i % #flowerColors) + 1]
		block(f, "FlowerStem", Vector3.new(0.16, 0.6, 0.16), Vector3.new(gx, 0.46, gz), C.grassDark)
		ball(f, "Flower", 0.62, Vector3.new(gx, 0.88, gz), col, Enum.Material.Neon)
	end

	-- ------------------------------------------------------------- banners ----
	local function pawBanner(x: number, z: number, s: number)
		local cf = CFrame.new(ox + x, 6.4 * s + 1.2, oz + z)
		local w, h = 5.4 * s, 8.0 * s
		-- Pole + gold finial behind the cloth.
		block(f, "BannerPole", Vector3.new(0.46, 12.6 * s + 1.2, 0.46), Vector3.new(ox + x, 6.3 * s + 0.6, oz + z - 0.5), C.goldDeep)
		ball(f, "BannerFinial", 0.95 * s, Vector3.new(ox + x, 12.75 * s + 1.2, oz + z - 0.5), C.gold, Enum.Material.Neon)
		-- Cloth board.
		block(f, "PawBanner", Vector3.new(w, h, 0.42), Vector3.new(ox + x, cf.Position.Y, oz + z), C.royal)
		-- Darker hem strips top/bottom.
		for _, sy in ipairs({ -1, 1 }) do
			local hem = block(f, "BannerHem", Vector3.new(w + 0.12, 0.42 * s, 0.5), Vector3.new(0, 0, 0), C.royalDark)
			hem.CFrame = cf * CFrame.new(0, sy * (h * 0.5 - 0.1), 0)
		end
		for _, sy in ipairs({ -1, 1 }) do
			local strip = block(f, "BannerEdge", Vector3.new(0.3 * s, h, 0.48), Vector3.new(0, 0, 0), C.royalLight, Enum.Material.Neon, 0.35)
			strip.CFrame = cf * CFrame.new(sy * (w * 0.5 - 0.1), 0, 0)
		end
		-- White paw on both faces.
		pawOn(f, "BannerPawFront", cf, 0, 0.2 * s, 0.26, 0.92 * s, C.white, 0.12)
		pawOn(f, "BannerPawBack", cf, 0, 0.2 * s, -0.26, 0.92 * s, C.white, 0.12)
	end
	pawBanner(-39, -13, 1.0)
	pawBanner(39, -17, 1.0)
	pawBanner(-15.5, -24.2, 0.72)
	pawBanner(15.5, -24.2, 0.72)
	pawBanner(-39.5, 9, 0.8)
	pawBanner(39.5, 9, 0.8)

	-- --------------------------------------------------------- PLAY portal ----
	-- Opening spans local x in [-6.6, 6.6]; the glowing doorway sits at z = -29.
	-- Steps rising to the threshold.
	local stepDefs = {
		{ 25.5, 0.14, -26.2, Color3.fromRGB(178, 172, 220) },
		{ 23.4, 0.24, -27.3, Color3.fromRGB(200, 196, 236) },
		{ 21.2, 0.34, -28.4, Color3.fromRGB(220, 216, 248) },
	}
	for i, s in ipairs(stepDefs) do
		block(f, "PortalStep" .. i, Vector3.new(s[1], s[2], 1.25), Vector3.new(ox, s[2] * 0.5, oz + s[3]), s[4], nil, 0, false)
	end

	-- Interior: deep navy back panel, neon glow wash, double neon arch and
	-- two bright up-chevrons (Reference 5 lobby).
	block(f, "PortalInterior", Vector3.new(13.6, 10.8, 0.6), Vector3.new(ox, 5.4, oz - 30.0), C.navyDeep, nil, 0, false)
	block(f, "PortalGlowWide", Vector3.new(12.6, 10.0, 0.25), Vector3.new(ox, 5.0, oz - 29.72), Color3.fromRGB(36, 160, 244), Enum.Material.Neon, 0.38)
	block(f, "PortalGlowCore", Vector3.new(9.8, 9.4, 0.22), Vector3.new(ox, 4.8, oz - 29.58), Color3.fromRGB(88, 214, 255), Enum.Material.Neon, 0.58)

	local function neonArch(prefix: string, radius: number, legTop: number, thickness: number, color: Color3, segments: number, z: number)
		local segLen = (math.pi * radius / segments) * 1.12
		for i = 0, segments - 1 do
			local ang = math.pi * (i + 0.5) / segments
			local px = math.cos(ang) * radius
			local py = legTop + math.sin(ang) * radius
			local seg = block(f, prefix, Vector3.new(segLen, thickness, 0.42), Vector3.new(0, 0, 0), color, Enum.Material.Neon)
			seg.CFrame = CFrame.new(ox + px, py, oz + z) * CFrame.Angles(0, 0, ang + math.pi * 0.5)
		end
		for _, sx in ipairs({ -1, 1 }) do
			block(f, prefix .. "Leg", Vector3.new(thickness, legTop, 0.42), Vector3.new(ox + sx * radius, legTop * 0.5, oz + z), color, Enum.Material.Neon)
		end
	end
	neonArch("ArchOuter", 5.55, 6.1, 0.64, C.cyan, 16, -29.38)
	neonArch("ArchInner", 4.35, 6.1, 0.5, C.cyanLight, 12, -29.34)

	local function chevron(y: number, color: Color3)
		for _, sx in ipairs({ -1, 1 }) do
			local bar = block(f, "PortalChevron", Vector3.new(2.9, 0.62, 0.35), Vector3.new(0, 0, 0), color, Enum.Material.Neon)
			bar.CFrame = CFrame.new(ox + sx * 1.0, y, oz - 29.15) * CFrame.Angles(0, 0, sx * math.rad(45))
		end
	end
	chevron(5.35, Color3.fromRGB(206, 246, 255))
	chevron(3.75, Color3.fromRGB(168, 236, 255))

	-- Royal-blue frame: pillars, shoulder steps, top beam and bright trims.
	for _, sx in ipairs({ -1, 1 }) do
		block(f, "PortalPillar", Vector3.new(4.6, 11.4, 2.7), Vector3.new(ox + sx * 9.0, 5.7, oz - 28.7), C.royal, nil, 0, true)
		block(f, "PortalPillarBase", Vector3.new(5.0, 0.9, 3.0), Vector3.new(ox + sx * 9.0, 0.45, oz - 28.7), C.royalDark, nil, 0, false)
		block(f, "PortalPillarCap", Vector3.new(5.0, 0.7, 3.0), Vector3.new(ox + sx * 9.0, 11.1, oz - 28.7), C.royalDark, nil, 0, false)
		-- Bright inner edge light + softer outer trim on the plaza face.
		block(f, "PortalTrimInner", Vector3.new(0.55, 11.0, 0.48), Vector3.new(ox + sx * 6.62, 5.7, oz - 27.15), Color3.fromRGB(130, 204, 255), Enum.Material.Neon, 0.08)
		block(f, "PortalTrimOuter", Vector3.new(0.34, 10.4, 0.4), Vector3.new(ox + sx * 11.18, 5.5, oz - 27.2), C.royalLight, Enum.Material.Neon, 0.2)
		-- Side shoulder block stepping in toward the beam.
		block(f, "PortalShoulder", Vector3.new(2.3, 1.8, 2.7), Vector3.new(ox + sx * 7.4, 12.1, oz - 28.7), C.royal)
	end
	block(f, "PortalBeam", Vector3.new(21.6, 2.9, 2.8), Vector3.new(ox, 12.35, oz - 28.7), C.royal, nil, 0, true)
	block(f, "PortalBeamCap", Vector3.new(22.4, 0.65, 3.1), Vector3.new(ox, 13.9, oz - 28.7), C.royalLight, nil, 0, false)
	block(f, "PortalBeamGlow", Vector3.new(21.0, 0.34, 0.35), Vector3.new(ox, 11.45, oz - 27.18), C.cyanLight, Enum.Material.Neon)

	-- PLAY sign sitting on top of the beam, royal blue with a neon border.
	local playSign = sign(
		f,
		"PortalSign",
		Vector3.new(11.4, 3.7, 0.85),
		Vector3.new(ox, 15.55, oz - 27.8),
		Enum.NormalId.Back,
		"PLAY",
		C.white,
		Color3.fromRGB(26, 74, 208),
		false,
		Vector2.new(616, 200),
		Enum.Font.FredokaOne
	)
	playSign.CanQuery = false
	local signGui = playSign:FindFirstChild("SignGui")
	if signGui and signGui:IsA("SurfaceGui") then
		local lbl = signGui:FindFirstChild("Text")
		if lbl and lbl:IsA("TextLabel") then
			lbl.TextStrokeTransparency = 1
		end
	end
	for _, sy in ipairs({ -1, 1 }) do
		block(f, "SignGlowH", Vector3.new(12.0, 0.34, 0.6), Vector3.new(ox, 15.55 + sy * 1.95, oz - 27.42), Color3.fromRGB(112, 188, 255), Enum.Material.Neon, 0.05)
	end
	for _, sx in ipairs({ -1, 1 }) do
		block(f, "SignGlowV", Vector3.new(0.34, 4.24, 0.6), Vector3.new(ox + sx * 5.83, 15.55, oz - 27.42), Color3.fromRGB(112, 188, 255), Enum.Material.Neon, 0.05)
	end

	local portalGlow = Instance.new("Part")
	portalGlow.Name = "PortalLightAnchor"
	portalGlow.Anchored = true
	portalGlow.CanCollide = false
	portalGlow.CanQuery = false
	portalGlow.CanTouch = false
	portalGlow.CastShadow = false
	portalGlow.Transparency = 1
	portalGlow.Size = Vector3.new(1, 1, 1)
	portalGlow.CFrame = CFrame.new(ox, 5.2, oz - 28.4)
	portalGlow.Parent = f
	BuildUtil.pointLight(portalGlow, C.cyan, 40, 2.2)

	-- --------------------------------------------------------- billboard -----
	-- Tilted dark-navy BALL HUNT board on a glowing blue pedestal (right side).
	local billBase = CFrame.new(ox + 33.5, 8.9, oz - 6.5) * CFrame.Angles(0, math.rad(-24), 0)
	local billboard = sign(
		f,
		"Billboard",
		Vector3.new(17, 9.8, 0.8),
		Vector3.new(ox + 33.5, 8.9, oz - 6.5),
		Enum.NormalId.Back,
		"BALL\nHUNT",
		C.white,
		Color3.fromRGB(14, 24, 58),
		false,
		Vector2.new(680, 392),
		Enum.Font.FredokaOne
	)
	billboard.CFrame = billBase
	billboard.CanQuery = false
	local billGui = billboard:FindFirstChild("SignGui")
	if billGui and billGui:IsA("SurfaceGui") then
		local lbl = billGui:FindFirstChild("Text")
		if lbl and lbl:IsA("TextLabel") then
			lbl.TextStrokeTransparency = 1
			lbl.Position = UDim2.fromScale(0, 0.07)
			lbl.Size = UDim2.fromScale(1, 0.64)
			lbl.TextYAlignment = Enum.TextYAlignment.Top
		end
	end
	local function billPart(name: string, size: Vector3, off: Vector3, color: Color3, material: Enum.Material?, transparency: number?)
		local p = block(f, name, size, Vector3.new(0, 0, 0), color, material, transparency)
		p.CFrame = billBase * CFrame.new(off.X, off.Y, off.Z)
		p.CanQuery = false
		return p
	end
	-- Blue outer frame around the board + white inner pin-line.
	billPart("BillboardFrameT", Vector3.new(17.9, 0.6, 1.2), Vector3.new(0, 5.12, 0), C.royal)
	billPart("BillboardFrameB", Vector3.new(17.9, 0.6, 1.2), Vector3.new(0, -5.12, 0), C.royal)
	billPart("BillboardFrameL", Vector3.new(0.6, 9.8, 1.2), Vector3.new(-8.92, 0, 0), C.royal)
	billPart("BillboardFrameR", Vector3.new(0.6, 9.8, 1.2), Vector3.new(8.92, 0, 0), C.royal)
	billPart("BillboardPinT", Vector3.new(16.4, 0.16, 0.2), Vector3.new(0, 4.7, 0.42), C.royalLight, Enum.Material.Neon, 0.1)
	billPart("BillboardPinB", Vector3.new(16.4, 0.16, 0.2), Vector3.new(0, -4.7, 0.42), C.royalLight, Enum.Material.Neon, 0.1)
	local pinL = billPart("BillboardPinLSide", Vector3.new(0.16, 9.4, 0.2), Vector3.new(-8.2, 0, 0.42), C.royalLight, Enum.Material.Neon, 0.1)
	pinL.CFrame = billBase * CFrame.new(-8.2, 0, 0.42) * CFrame.Angles(0, 0, math.rad(90))
	local pinR = billPart("BillboardPinRSide", Vector3.new(0.16, 9.4, 0.2), Vector3.new(8.2, 0, 0.42), C.royalLight, Enum.Material.Neon, 0.1)
	pinR.CFrame = billBase * CFrame.new(8.2, 0, 0.42) * CFrame.Angles(0, 0, math.rad(90))
	-- White paw under the lettering.
	pawOn(f, "BillboardPaw", billBase, 0, -2.75, 0.46, 0.62, C.white, 0.12)
	-- Posts down to the pedestal.
	for _, sx in ipairs({ -1, 1 }) do
		billPart("BillboardPost", Vector3.new(1.1, 5.6, 1.1), Vector3.new(sx * 5.3, -6.2, -0.1), C.royalDark, nil, 0)
	end
	-- Glowing blue round pedestal.
	disc(f, "BillboardPad", 6.4, 0.42, Vector3.new(ox + 33.5, 0.21, oz - 6.5), C.royal, nil, 0, false)
	disc(f, "BillboardPadRing", 5.9, 0.5, Vector3.new(ox + 33.5, 0.25, oz - 6.5), C.cyan, Enum.Material.Neon, 0.25)
	disc(f, "BillboardPadTop", 5.25, 0.56, Vector3.new(ox + 33.5, 0.28, oz - 6.5), Color3.fromRGB(96, 150, 250), nil, 0, false)
	disc(f, "BillboardPadCore", 4.3, 0.6, Vector3.new(ox + 33.5, 0.3, oz - 6.5), C.royalDark, nil, 0, false)
	for i = 0, 11 do
		local a = math.rad(i * 30)
		ball(f, "PadSpark", 0.5, Vector3.new(ox + 33.5 + math.cos(a) * 5.15, 0.62, oz - 6.5 + math.sin(a) * 5.15), C.white, Enum.Material.Neon)
	end

	-- ------------------------------------------------------------ stands ------
	local stands = Instance.new("Folder")
	stands.Name = "Stands"
	stands.Parent = f
	block(stands, "TierLow", Vector3.new(156, 5.2, 6.2), Vector3.new(ox, 2.6, oz - 48.0), C.standA, nil, 0, false)
	block(stands, "TierLowLip", Vector3.new(156, 0.55, 0.6), Vector3.new(ox, 5.15, oz - 44.85), C.standLip)
	block(stands, "TierLowGlow", Vector3.new(156, 0.24, 0.3), Vector3.new(ox, 5.5, oz - 44.62), C.cyan, Enum.Material.Neon, 0.15)
	block(stands, "TierHigh", Vector3.new(156, 9.0, 6.6), Vector3.new(ox, 4.5, oz - 54.2), C.standB, nil, 0, false)
	block(stands, "TierHighLip", Vector3.new(156, 0.55, 0.6), Vector3.new(ox, 9.0, oz - 50.85), C.standLip)
	block(stands, "TierHighGlow", Vector3.new(156, 0.24, 0.3), Vector3.new(ox, 9.35, oz - 50.62), C.pink, Enum.Material.Neon, 0.2)
	block(stands, "Fascia", Vector3.new(160, 3.4, 1.2), Vector3.new(ox, 12.6, oz - 57.6), C.royalDark, nil, 0, false)
	block(stands, "FasciaTop", Vector3.new(160, 0.5, 1.5), Vector3.new(ox, 14.55, oz - 57.5), C.gold, Enum.Material.Neon, 0.1)
	block(stands, "FasciaRibbon", Vector3.new(160, 0.5, 1.35), Vector3.new(ox, 13.1, oz - 57.45), C.royalLight, Enum.Material.Neon, 0.15)
	-- Pixel crowd dots on both tiers (alternating bright colours).
	local crowdId = 0
	for row = 0, 1 do
		local cy = if row == 0 then 5.85 else 9.72
		local cz = if row == 0 then oz - 46.4 else oz - 52.0
		for i = 0, 38 do
			local px = ox - 76 + i * 4.0 + (if row == 1 then 2.0 else 0.0)
			local col = CROWD_COLORS[(crowdId % #CROWD_COLORS) + 1]
			crowdId += 1
			local person = block(stands, "Fan", Vector3.new(1.5, 1.7, 0.7), Vector3.new(px, cy, cz), col)
			person.CanQuery = false
		end
	end
	-- Light flag pennants on the fascia for colour.
	for i = -8, 8 do
		if i % 2 == 0 then
			block(stands, "FasciaLight", Vector3.new(1.0, 0.6, 0.3), Vector3.new(ox + i * 9.0, 12.6, oz - 56.9), C.white, Enum.Material.Neon, 0.1)
		end
	end
	-- Two stadium floodlight towers poking above the stands.
	for _, sx in ipairs({ -1, 1 }) do
		block(stands, "FloodPole", Vector3.new(1.2, 22, 1.2), Vector3.new(ox + sx * 66, 11, oz - 50), Color3.fromRGB(120, 132, 176), nil, 0, false)
		block(stands, "FloodHead", Vector3.new(9.6, 3.6, 1.4), Vector3.new(ox + sx * 66, 22.6, oz - 49.6), C.navy, nil, 0, false)
		for j = -1, 1 do
			block(stands, "FloodLamp", Vector3.new(2.2, 1.8, 0.4), Vector3.new(ox + sx * 66 + j * 2.6, 22.6, oz - 48.8), Color3.fromRGB(255, 250, 226), Enum.Material.Neon, 0.05)
		end
	end

	return f
end

-- ----------------------------------------------------------------- hall -----

local function buildHall(root: Instance, cfg: any)
	local f = Instance.new("Folder")
	f.Name = "Hall"
	f.Parent = root
	local ox, oz = 0, cfg.Hall.Origin.z

	-- ------------------------------------------------------------- floor ------
	-- Lavender-blue checker tiles over a darker grout slab.
	block(f, "HallGrout", Vector3.new(54, 1.0, 46), Vector3.new(ox, -0.52, oz), C.hallFloorGrout)
	tileFloor(f, "HallTile", -27, 27, -23, 23, 6, 0.22, 0, C.hallTileA, C.hallTileB, ox, oz)
	-- Bright neon door threshold line along the entry axis.
	block(f, "FloorGuideL", Vector3.new(0.24, 0.05, 34), Vector3.new(ox - 5.4, 0.03, oz + 2), C.cyan, Enum.Material.Neon, 0.25)
	block(f, "FloorGuideR", Vector3.new(0.24, 0.05, 34), Vector3.new(ox + 5.4, 0.03, oz + 2), C.cyan, Enum.Material.Neon, 0.25)

	-- ------------------------------------------------------------- walls ------
	local wallH = 13
	block(f, "WallNorth", Vector3.new(54, wallH, 2), Vector3.new(ox, wallH * 0.5, oz - 21), C.hallWall, nil, 0, true)
	block(f, "WallSouthL", Vector3.new(20, wallH, 2), Vector3.new(ox - 17, wallH * 0.5, oz + 21), C.hallWall, nil, 0, true)
	block(f, "WallSouthR", Vector3.new(20, wallH, 2), Vector3.new(ox + 17, wallH * 0.5, oz + 21), C.hallWall, nil, 0, true)
	block(f, "WallSouthHeader", Vector3.new(14, 4.4, 2), Vector3.new(ox, wallH - 2.2, oz + 21), C.hallWall, nil, 0, true)
	block(f, "WallWest", Vector3.new(2, wallH, 44), Vector3.new(ox - 27, wallH * 0.5, oz), C.hallWall, nil, 0, true)
	block(f, "WallEast", Vector3.new(2, wallH, 44), Vector3.new(ox + 27, wallH * 0.5, oz), C.hallWall, nil, 0, true)

	-- Lower wainscot band on the inside faces (slightly lighter navy).
	block(f, "WainscotN", Vector3.new(52, 2.6, 0.25), Vector3.new(ox, 1.3, oz - 19.92), C.hallWainscot)
	block(f, "WainscotW", Vector3.new(0.25, 2.6, 42), Vector3.new(ox - 25.92, 1.3, oz), C.hallWainscot)
	block(f, "WainscotE", Vector3.new(0.25, 2.6, 42), Vector3.new(ox + 25.92, 1.3, oz), C.hallWainscot)

	-- Floor-edge neon strips (bright cyan at the base of the walls, Reference 5).
	block(f, "BaseNeonN", Vector3.new(48, 0.3, 0.32), Vector3.new(ox, 0.2, oz - 19.78), C.cyan, Enum.Material.Neon)
	block(f, "BaseNeonW", Vector3.new(0.32, 0.3, 38), Vector3.new(ox - 25.78, 0.2, oz), C.cyan, Enum.Material.Neon)
	block(f, "BaseNeonE", Vector3.new(0.32, 0.3, 38), Vector3.new(ox + 25.78, 0.2, oz), C.cyan, Enum.Material.Neon)

	-- Ceiling neon strips: a bright cyan bar across the north wall top and
	-- long blue strips along both side walls (Reference 5 hall).
	block(f, "CeilNeonN", Vector3.new(42, 0.55, 0.5), Vector3.new(ox, 10.8, oz - 19.78), C.cyanLight, Enum.Material.Neon)
	block(f, "CeilNeonW", Vector3.new(0.5, 0.55, 34), Vector3.new(ox - 25.78, 10.6, oz), C.cyan, Enum.Material.Neon)
	block(f, "CeilNeonE", Vector3.new(0.5, 0.55, 34), Vector3.new(ox + 25.78, 10.6, oz), C.cyan, Enum.Material.Neon)
	block(f, "CeilLineW", Vector3.new(0.4, 0.3, 35), Vector3.new(ox - 25.7, 9.35, oz), C.royalLight, Enum.Material.Neon, 0.25)
	block(f, "CeilLineE", Vector3.new(0.4, 0.3, 35), Vector3.new(ox + 25.7, 9.35, oz), C.royalLight, Enum.Material.Neon, 0.25)
	block(f, "CeilLineN", Vector3.new(42, 0.3, 0.4), Vector3.new(ox, 9.35, oz - 19.72), C.royal, Enum.Material.Neon, 0.2)

	-- Tall royal-blue window frames with dark panes on both side walls.
	for _, sx in ipairs({ -1, 1 }) do
		local wx = ox + sx * 25.66
		for _, wz in ipairs({ -15.5, -6.5, 2.5, 11.5 }) do
			block(f, "WindowFrame", Vector3.new(0.5, 8.4, 5.6), Vector3.new(wx, 5.9, oz + wz), C.hallFrame)
			block(f, "WindowFrameInner", Vector3.new(0.34, 7.4, 4.6), Vector3.new(wx - sx * 0.16, 5.9, oz + wz), C.hallFrameDeep)
			block(f, "WindowPane", Vector3.new(0.28, 6.4, 3.6), Vector3.new(wx - sx * 0.24, 5.9, oz + wz), C.hallPane)
			block(f, "WindowPaneShine", Vector3.new(0.2, 5.2, 0.34), Vector3.new(wx - sx * 0.3, 6.2, oz + wz - 1.0), Color3.fromRGB(96, 152, 246), Enum.Material.Neon, 0.4)
		end
	end

	-- Vertical royal-blue pillars on the north wall (behind the overlay).
	for _, px in ipairs({ -20, -10, 0, 10, 20 }) do
		block(f, "NorthPillar", Vector3.new(2.4, 11.2, 0.9), Vector3.new(ox + px, 5.6, oz - 19.55), C.hallFrame)
		block(f, "NorthPillarCore", Vector3.new(1.3, 10.2, 0.5), Vector3.new(ox + px, 5.6, oz - 19.05), C.hallFrameDeep)
	end

	-- North wall neon bar with a point light so the hall glows.
	local neonBar = block(f, "NorthNeonGlow", Vector3.new(36, 0.42, 0.4), Vector3.new(ox, 10.85, oz - 18.95), C.cyanLight, Enum.Material.Neon)
	BuildUtil.pointLight(neonBar, C.cyan, 34, 1.7)

	-- ---------------------------------------------- exit back to the plaza ---
	-- Glowing mint doorway in the south wall (behind the spawn) returning to
	-- the Victory Plaza. No 3D text: the walk-out trigger handles the exit.
	block(f, "ExitGlow", Vector3.new(12.4, 8.8, 0.35), Vector3.new(ox, 4.4, oz + 20.0), C.mint, Enum.Material.Neon, 0.55)
	block(f, "ExitGlowCore", Vector3.new(9.6, 7.6, 0.3), Vector3.new(ox, 4.1, oz + 19.8), Color3.fromRGB(206, 255, 228), Enum.Material.Neon, 0.65)
	for _, sx in ipairs({ -1, 1 }) do
		block(f, "ExitPost", Vector3.new(1.8, 10.4, 2.0), Vector3.new(ox + sx * 7.0, 5.2, oz + 19.8), C.hallFrame, nil, 0, true)
		block(f, "ExitStrip", Vector3.new(0.34, 8.6, 0.45), Vector3.new(ox + sx * 5.95, 4.6, oz + 18.75), C.cyan, Enum.Material.Neon)
	end
	block(f, "ExitHeader", Vector3.new(16, 1.6, 2.0), Vector3.new(ox, 11.0, oz + 19.8), C.hallFrameDeep, nil, 0, true)

	return f
end

function LobbyBuilder.build(config: any, worldRoot: Instance?): { Lobby: Folder, Hall: Folder }
	local root = worldRoot
	if not root then
		local existing = workspace:FindFirstChild("BallHuntWorld")
		if existing then
			existing:Destroy()
		end
		local world = Instance.new("Folder")
		world.Name = "BallHuntWorld"
		world.Parent = workspace
		root = world
	end
	local lobby = buildLobby(root, config)
	local hall = buildHall(root, config)
	return { Lobby = lobby, Hall = hall }
end

return LobbyBuilder
