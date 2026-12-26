--!strict
-- BALL HUNT — builds the 3D VICTORY PLAZA (lobby) and the neon MATCHMAKING HALL.
-- Pure presentation: movement bounds and the portal trigger live in Config and
-- LobbyLogic, the server moves players; this module only creates geometry.
--
-- Solid parts are flagged CanQuery = true so the third-person camera can pull
-- in when a wall would block the view (CameraController raycast).

local BuildUtil = require(script.Parent.BuildUtil)
local part = BuildUtil.part
local block = BuildUtil.block
local ball = BuildUtil.ball
local disc = BuildUtil.disc
local sign = BuildUtil.sign

local LobbyBuilder = {}

local C = {
	cream = Color3.fromRGB(232, 224, 206),
	creamDark = Color3.fromRGB(206, 196, 176),
	navy = Color3.fromRGB(12, 24, 54),
	navyMid = Color3.fromRGB(20, 38, 82),
	navyLight = Color3.fromRGB(34, 60, 120),
	blue = Color3.fromRGB(44, 104, 228),
	blueLight = Color3.fromRGB(96, 170, 255),
	cyan = Color3.fromRGB(82, 228, 255),
	pink = Color3.fromRGB(255, 130, 212),
	pinkBloom = Color3.fromRGB(255, 156, 208),
	pinkBloomLight = Color3.fromRGB(255, 202, 230),
	gold = Color3.fromRGB(255, 201, 64),
	goldDeep = Color3.fromRGB(224, 146, 28),
	grass = Color3.fromRGB(88, 164, 98),
	grassDark = Color3.fromRGB(60, 134, 80),
	leaf = Color3.fromRGB(74, 190, 72),
	leafLight = Color3.fromRGB(116, 218, 104),
	trunk = Color3.fromRGB(118, 78, 54),
	white = Color3.fromRGB(255, 252, 243),
	wood = Color3.fromRGB(250, 244, 232),
	mint = Color3.fromRGB(150, 240, 150),
}

local MODE_STYLE = {
	{ mode = 1, title = "1v1", sub = "DUEL", color = Color3.fromRGB(70, 225, 255) },
	{ mode = 2, title = "2v2", sub = "DOUBLE UP", color = Color3.fromRGB(96, 156, 255) },
	{ mode = 3, title = "3v3", sub = "TRIPLE THREAT", color = Color3.fromRGB(255, 124, 212) },
	{ mode = 4, title = "4v4", sub = "QUAD SQUAD", color = Color3.fromRGB(255, 204, 76) },
	{ mode = 5, title = "5v5", sub = "FULL HOUSE", color = Color3.fromRGB(154, 240, 96) },
}

local function buildLobby(root: Instance, cfg: any)
	local f = Instance.new("Folder")
	f.Name = "Lobby"
	f.Parent = root
	local ox, oz = 0, 0

	-- ------------------------------------------------------------ ground ----
	block(f, "PlazaFloor", Vector3.new(112, 1, 92), Vector3.new(ox, -0.5, oz + 4), C.cream)
	-- Subtle checker inlay across the plaza (large 12-stud tiles, very soft).
	for ix = -4, 4 do
		for iz = -3, 4 do
			if (ix + iz) % 2 == 0 then
				block(
					f,
					"PlazaInlay",
					Vector3.new(11.6, 0.04, 11.6),
					Vector3.new(ox + ix * 12, 0.012, oz + 4 + iz * 11.4),
					Color3.fromRGB(224, 215, 196)
				)
			end
		end
	end
	-- Side grass gardens.
	block(f, "GardenLeft", Vector3.new(24, 0.4, 86), Vector3.new(ox - 40, -0.1, oz + 6), C.grass)
	block(f, "GardenRight", Vector3.new(24, 0.4, 86), Vector3.new(ox + 40, -0.1, oz + 6), C.grass)
	-- Blue carpet path from spawn to the PLAY portal.
	block(f, "Path", Vector3.new(11.4, 0.1, 55), Vector3.new(ox, 0.03, oz - 2.5), C.blue)
	block(f, "PathEdgeL", Vector3.new(0.7, 0.14, 55), Vector3.new(ox - 5.85, 0.05, oz - 2.5), C.pink, Enum.Material.Neon)
	block(f, "PathEdgeR", Vector3.new(0.7, 0.14, 55), Vector3.new(ox + 5.85, 0.05, oz - 2.5), C.cyan, Enum.Material.Neon)
	-- Dashed white centre line of the path.
	for i = 0, 8 do
		block(f, "PathDash", Vector3.new(0.5, 0.13, 2.4), Vector3.new(ox, 0.05, oz + 22 - i * 5.4), C.white)
	end

	-- Spawn pad (z = 16 keeps the follow camera in front of the back arch).
	disc(f, "SpawnPad", 5.6, 0.22, Vector3.new(ox, 0.1, oz + 16), C.gold)
	disc(f, "SpawnPadInner", 4.2, 0.26, Vector3.new(ox, 0.12, oz + 16), C.navyMid)
	disc(f, "SpawnPadRing", 3.2, 0.28, Vector3.new(ox, 0.13, oz + 16), C.blueLight)
	for i = 0, 11 do
		local a = math.rad(i * 30)
		ball(f, "SpawnSpark", 0.45, Vector3.new(ox + math.cos(a) * 4.8, 0.34, oz + 16 + math.sin(a) * 4.8), C.white, Enum.Material.Neon)
	end

	-- ------------------------------------------------------------ portal ----
	-- Opening spans local x in [-6.5, 6.5]; the glowing doorway sits at z = -29.
	block(f, "PortalStep", Vector3.new(19, 0.45, 5.2), Vector3.new(ox, 0.22, oz - 26.6), C.creamDark, nil, 0)
	local portalGlow = block(f, "PortalGlow", Vector3.new(12.4, 10.2, 0.3), Vector3.new(ox, 5.4, oz - 29.2), C.cyan, Enum.Material.Neon, 0.42)
	block(f, "PortalGlowInner", Vector3.new(8.6, 9.2, 0.34), Vector3.new(ox, 5.2, oz - 29.0), C.pink, Enum.Material.Neon, 0.62)
	block(f, "PortalPostL", Vector3.new(2.4, 12.4, 2.6), Vector3.new(ox - 7.9, 6.2, oz - 29), C.navy, nil, 0, true)
	block(f, "PortalPostR", Vector3.new(2.4, 12.4, 2.6), Vector3.new(ox + 7.9, 6.2, oz - 29), C.navy, nil, 0, true)
	block(f, "PortalStripL", Vector3.new(0.45, 11.4, 0.5), Vector3.new(ox - 6.62, 6.1, oz - 27.75), C.cyan, Enum.Material.Neon)
	block(f, "PortalStripR", Vector3.new(0.45, 11.4, 0.5), Vector3.new(ox + 6.62, 6.1, oz - 27.75), C.cyan, Enum.Material.Neon)
	block(f, "PortalBeam", Vector3.new(19.4, 2.6, 3.0), Vector3.new(ox, 13.2, oz - 29), C.navy, nil, 0, true)
	block(f, "PortalBeamGlow", Vector3.new(18.6, 0.4, 0.5), Vector3.new(ox, 11.9, oz - 27.6), C.pink, Enum.Material.Neon)
	block(f, "PortalBeamGlowTop", Vector3.new(18.6, 0.4, 0.5), Vector3.new(ox, 14.5, oz - 27.6), C.cyan, Enum.Material.Neon)
	local playSign = sign(f, "PortalSign", Vector3.new(12.5, 4.2, 0.5), Vector3.new(ox, 17.2, oz - 28.6), Enum.NormalId.Back, "PLAY", C.gold, C.navy)
	playSign.CanQuery = true
	local subSign = sign(f, "PortalSubSign", Vector3.new(10, 1.8, 0.4), Vector3.new(ox - 16, 8.4, oz - 28.6), Enum.NormalId.Back, "MATCHMAKING HALL", C.cyan, C.navy)
	subSign.CanQuery = true
	local subSign2 = sign(f, "PortalModesSign", Vector3.new(10, 1.8, 0.4), Vector3.new(ox + 16, 8.4, oz - 28.6), Enum.NormalId.Back, "1v1 · 2v2 · 3v3 · 4v4 · 5v5", C.pink, C.navy)
	subSign2.CanQuery = true
	BuildUtil.pointLight(portalGlow, C.cyan, 34, 2.2)

	-- ----------------------------------------------------------- boundary ---
	-- Back hedge + side hedges + front wall either side of the portal.
	block(f, "HedgeBack", Vector3.new(100, 2.8, 1.8), Vector3.new(ox, 1.4, oz + 41.5), C.grassDark, nil, 0, true)
	block(f, "HedgeBackTop", Vector3.new(100, 0.5, 2.0), Vector3.new(ox, 2.95, oz + 41.5), C.leafLight)
	block(f, "HedgeLeft", Vector3.new(1.8, 2.4, 73), Vector3.new(ox - 48.6, 1.2, oz + 8), C.grassDark, nil, 0, true)
	block(f, "HedgeRight", Vector3.new(1.8, 2.4, 73), Vector3.new(ox + 48.6, 1.2, oz + 8), C.grassDark, nil, 0, true)
	block(f, "WallFrontL", Vector3.new(43, 3.0, 1.4), Vector3.new(ox - 31.5, 1.5, oz - 31.5), C.navy, nil, 0, true)
	block(f, "WallFrontR", Vector3.new(43, 3.0, 1.4), Vector3.new(ox + 31.5, 1.5, oz - 31.5), C.navy, nil, 0, true)
	block(f, "WallFrontTrimL", Vector3.new(43, 0.3, 1.6), Vector3.new(ox - 31.5, 3.1, oz - 31.5), C.gold, Enum.Material.Neon)
	block(f, "WallFrontTrimR", Vector3.new(43, 0.3, 1.6), Vector3.new(ox + 31.5, 3.1, oz - 31.5), C.gold, Enum.Material.Neon)
	sign(f, "FrontBannerL", Vector3.new(20, 1.7, 0.3), Vector3.new(ox - 31.5, 4.5, oz - 31.3), Enum.NormalId.Back, "VICTORY PLAZA", C.white, C.navy, true, nil, Enum.Font.GothamBold)
	sign(f, "FrontBannerR", Vector3.new(20, 1.7, 0.3), Vector3.new(ox + 31.5, 4.5, oz - 31.3), Enum.NormalId.Back, "TEAM UP  •  SCORE!", C.gold, C.navy, true, nil, Enum.Font.GothamBold)
	-- Banner poles for those front banners.
	block(f, "BannerPoleL", Vector3.new(0.35, 5.4, 0.35), Vector3.new(ox - 41, 2.7, oz - 31.3), C.navyLight)
	block(f, "BannerPoleL2", Vector3.new(0.35, 5.4, 0.35), Vector3.new(ox - 22, 2.7, oz - 31.3), C.navyLight)
	block(f, "BannerPoleR", Vector3.new(0.35, 5.4, 0.35), Vector3.new(ox + 22, 2.7, oz - 31.3), C.navyLight)
	block(f, "BannerPoleR2", Vector3.new(0.35, 5.4, 0.35), Vector3.new(ox + 41, 2.7, oz - 31.3), C.navyLight)

	-- White picket fences along the inner edge of both gardens.
	for _, side in ipairs({ -1, 1 }) do
		local fx = ox + side * 28.2
		block(f, "FenceRailA", Vector3.new(0.32, 0.3, 58), Vector3.new(fx, 1.1, oz + 8), C.wood, nil, 0, true)
		block(f, "FenceRailB", Vector3.new(0.32, 0.3, 58), Vector3.new(fx, 0.55, oz + 8), C.wood, nil, 0, true)
		for i = 0, 14 do
			block(f, "FencePost", Vector3.new(0.6, 1.7, 0.6), Vector3.new(fx, 0.85, oz - 20 + i * 4), C.white, nil, 0, true)
		end
	end

	-- --------------------------------------------------------------- trees --
	local function greenTree(x: number, z: number, scale: number)
		block(f, "Trunk", Vector3.new(1.8 * scale, 5.6 * scale, 1.8 * scale), Vector3.new(x, 2.8 * scale, z), C.trunk, nil, 0, true)
		ball(f, "Canopy", 7.4 * scale, Vector3.new(x, 7.0 * scale, z), C.leaf)
		ball(f, "Canopy", 5.2 * scale, Vector3.new(x - 2.2 * scale, 6.0 * scale, z + 1.2 * scale), C.leafLight)
		ball(f, "Canopy", 5.0 * scale, Vector3.new(x + 2.3 * scale, 6.4 * scale, z - 1.4 * scale), C.leaf)
		ball(f, "Canopy", 4.4 * scale, Vector3.new(x + 0.4 * scale, 9.2 * scale, z - 0.3 * scale), C.leafLight)
	end
	local function cherryTree(x: number, z: number, scale: number)
		block(f, "Trunk", Vector3.new(1.7 * scale, 5.4 * scale, 1.7 * scale), Vector3.new(x, 2.7 * scale, z), C.trunk, nil, 0, true)
		ball(f, "Blossom", 7.2 * scale, Vector3.new(x, 7.2 * scale, z), C.pinkBloom)
		ball(f, "Blossom", 5.2 * scale, Vector3.new(x - 2.4 * scale, 6.2 * scale, z + 1.0 * scale), C.pinkBloomLight)
		ball(f, "Blossom", 5.4 * scale, Vector3.new(x + 2.5 * scale, 6.5 * scale, z - 1.2 * scale), C.pinkBloom)
		ball(f, "Blossom", 4.4 * scale, Vector3.new(x + 0.3 * scale, 9.6 * scale, z + 0.6 * scale), C.pinkBloomLight)
		ball(f, "BlossomPop", 1.8 * scale, Vector3.new(x - 3.4 * scale, 5.0 * scale, z - 1.8 * scale), C.pinkBloom)
		ball(f, "BlossomPop", 1.6 * scale, Vector3.new(x + 3.6 * scale, 5.2 * scale, z + 1.6 * scale), C.pinkBloomLight)
	end
	cherryTree(ox - 40, oz + 31, 1.0)
	greenTree(ox - 38, oz + 21, 0.95)
	cherryTree(ox - 41, oz + 12, 1.08)
	greenTree(ox - 38, oz + 1, 0.9)
	cherryTree(ox - 41, oz - 10, 1.04)
	greenTree(ox - 38, oz - 21, 0.95)
	cherryTree(ox + 40, oz + 31, 1.04)
	greenTree(ox + 38, oz + 21, 0.95)
	cherryTree(ox + 41, oz + 12, 1.0)
	greenTree(ox + 38, oz + 1, 0.92)
	cherryTree(ox + 41, oz - 10, 1.06)
	greenTree(ox + 38, oz - 21, 0.92)

	-- Bushes and flowers.
	local bushSpots = {
		{ -45, 37 }, { -33, 38 }, { -31, 15 }, { -32, -6 }, { -33, -25 },
		{ 45, 37 }, { 33, 38 }, { 31, 15 }, { 32, -6 }, { 33, -25 },
	}
	for _, s in ipairs(bushSpots) do
		local bx, bz = ox + s[1], oz + s[2]
		ball(f, "Bush", 3.0, Vector3.new(bx, 1.5, bz), C.leaf)
		ball(f, "Bush", 2.4, Vector3.new(bx + 1.2, 1.2, bz + 0.6), C.grassDark)
		ball(f, "Bush", 2.2, Vector3.new(bx - 1.2, 1.1, bz - 0.5), C.leafLight)
	end
	local flowerColors = { Color3.fromRGB(255, 222, 92), Color3.fromRGB(255, 130, 190), Color3.fromRGB(255, 252, 243), Color3.fromRGB(120, 190, 255) }
	for i = 0, 23 do
		local side = if i % 2 == 0 then -1 else 1
		local gx = ox + side * (31 + ((i * 7) % 15))
		local gz = oz - 24 + ((i * 11) % 60)
		local col = flowerColors[(i % #flowerColors) + 1]
		block(f, "FlowerStem", Vector3.new(0.16, 0.7, 0.16), Vector3.new(gx, 0.55, gz), C.grassDark)
		ball(f, "Flower", 0.6, Vector3.new(gx, 0.98, gz), col, Enum.Material.Neon)
	end

	-- Lamp posts along the path.
	local lampSpots = { { -10.5, 8 }, { 10.5, 8 }, { -10.5, -18 }, { 10.5, -18 } }
	for _, s in ipairs(lampSpots) do
		local lx, lz = ox + s[1], oz + s[2]
		block(f, "LampBase", Vector3.new(1.4, 0.5, 1.4), Vector3.new(lx, 0.25, lz), C.navy)
		block(f, "LampPole", Vector3.new(0.55, 7.2, 0.55), Vector3.new(lx, 4.1, lz), C.navy)
		local bulb = ball(f, "LampBulb", 1.5, Vector3.new(lx, 8.0, lz), Color3.fromRGB(255, 236, 170), Enum.Material.Neon)
		block(f, "LampCap", Vector3.new(2.0, 0.4, 2.0), Vector3.new(lx, 8.9, lz), C.navy)
		BuildUtil.pointLight(bulb, Color3.fromRGB(255, 226, 160), 18, 1.3)
	end

	-- ------------------------------------------------------ victory plaza ---
	local vx, vz = ox - 37.5, oz + 14
	disc(f, "PodiumBase", 6.2, 0.8, Vector3.new(vx, 0.4, vz), C.navy, nil, 0, true)
	disc(f, "PodiumMid", 4.6, 0.8, Vector3.new(vx, 1.2, vz), C.blue, nil, 0, true)
	disc(f, "PodiumTop", 3.1, 0.8, Vector3.new(vx, 2.0, vz), C.gold, nil, 0, true)
	BuildUtil.cylinder(f, "TrophyStem", 0.7, 2.2, Vector3.new(vx, 3.5, vz), C.gold, Enum.Material.Neon)
	BuildUtil.cylinder(f, "TrophyCup", 1.9, 2.6, Vector3.new(vx, 5.6, vz), C.gold, Enum.Material.Neon)
	ball(f, "TrophyHandleL", 1.4, Vector3.new(vx - 2.2, 5.6, vz), C.goldDeep, Enum.Material.Neon)
	ball(f, "TrophyHandleR", 1.4, Vector3.new(vx + 2.2, 5.6, vz), C.goldDeep, Enum.Material.Neon)
	local trophyStar = ball(f, "TrophyStar", 1.0, Vector3.new(vx, 7.4, vz), C.white, Enum.Material.Neon)
	block(f, "TrophyPlinth", Vector3.new(2.4, 1.0, 2.4), Vector3.new(vx, 8.5, vz), C.navy, nil, 0, true)
	BuildUtil.pointLight(trophyStar, C.gold, 16, 1.6)
	local vSign = sign(f, "VictorySign", Vector3.new(13, 2.4, 0.4), Vector3.new(vx, 10.6, vz + 0.4), Enum.NormalId.Back, "VICTORY PLAZA", C.gold, C.navy)
	vSign.CanQuery = false
	-- Second sign facing the plaza centre (+X face).
	local vSign2 = sign(f, "VictorySignSide", Vector3.new(12, 2.4, 0.4), Vector3.new(vx + 0.6, 10.6, vz), Enum.NormalId.Right, "VICTORY PLAZA", C.gold, C.navy)

	-- Entrance arch behind spawn.
	block(f, "BackArchPostL", Vector3.new(1.8, 9.5, 1.8), Vector3.new(ox - 12, 4.75, oz + 38.5), C.navy, nil, 0, true)
	block(f, "BackArchPostR", Vector3.new(1.8, 9.5, 1.8), Vector3.new(ox + 12, 4.75, oz + 38.5), C.navy, nil, 0, true)
	block(f, "BackArchBeam", Vector3.new(26.5, 2.4, 2.0), Vector3.new(ox, 10.4, oz + 38.5), C.navy, nil, 0, true)
	block(f, "BackArchGlow", Vector3.new(25.4, 0.4, 0.5), Vector3.new(ox, 9.2, oz + 37.6), C.pink, Enum.Material.Neon)
	sign(f, "BackArchSign", Vector3.new(22, 2.2, 0.4), Vector3.new(ox, 10.6, oz + 37.4), Enum.NormalId.Front, "BALL HUNT", C.gold, C.navy)
	sign(f, "BackArchSign2", Vector3.new(22, 2.2, 0.4), Vector3.new(ox, 10.6, oz + 39.6), Enum.NormalId.Back, "BALL HUNT", C.gold, C.navy)

	return f
end

local function buildHall(root: Instance, cfg: any)
	local f = Instance.new("Folder")
	f.Name = "Hall"
	f.Parent = root
	local ox, oy, oz = 0, 0, cfg.Hall.Origin.z

	-- ------------------------------------------------------------- floor ----
	block(f, "HallFloor", Vector3.new(54, 1, 46), Vector3.new(ox, -0.5, oz), Color3.fromRGB(12, 20, 50))
	block(f, "HallRunner", Vector3.new(11, 0.06, 34), Vector3.new(ox, 0.03, oz + 2), Color3.fromRGB(24, 46, 112))
	-- Neon grid lines on the floor.
	for i = -3, 3 do
		local lz = oz + i * 5
		block(f, "GridX", Vector3.new(46, 0.05, 0.22), Vector3.new(ox, 0.03, lz), C.cyan, Enum.Material.Neon, 0.35)
	end
	for i = -2, 2 do
		local lx = ox + i * 10
		block(f, "GridZ", Vector3.new(0.22, 0.05, 36), Vector3.new(lx, 0.03, oz), C.pink, Enum.Material.Neon, 0.4)
	end
	-- Runner edge lights.
	block(f, "RunnerEdgeL", Vector3.new(0.3, 0.08, 34), Vector3.new(ox - 5.6, 0.05, oz + 2), C.pink, Enum.Material.Neon)
	block(f, "RunnerEdgeR", Vector3.new(0.3, 0.08, 34), Vector3.new(ox + 5.6, 0.05, oz + 2), C.cyan, Enum.Material.Neon)

	-- ------------------------------------------------------------- walls ----
	local wallColor = Color3.fromRGB(9, 15, 38)
	local wallH = 12
	block(f, "WallNorth", Vector3.new(54, wallH, 2), Vector3.new(ox, wallH * 0.5, oz - 20), wallColor, nil, 0, true)
	block(f, "WallSouthL", Vector3.new(20, wallH, 2), Vector3.new(ox - 16.5, wallH * 0.5, oz + 20), wallColor, nil, 0, true)
	block(f, "WallSouthR", Vector3.new(20, wallH, 2), Vector3.new(ox + 16.5, wallH * 0.5, oz + 20), wallColor, nil, 0, true)
	block(f, "WallSouthHeader", Vector3.new(14, 2, 2), Vector3.new(ox, wallH - 1, oz + 20), wallColor, nil, 0, true)
	block(f, "WallWest", Vector3.new(2, wallH, 42), Vector3.new(ox - 26, wallH * 0.5, oz), wallColor, nil, 0, true)
	block(f, "WallEast", Vector3.new(2, wallH, 42), Vector3.new(ox + 26, wallH * 0.5, oz), wallColor, nil, 0, true)

	-- Neon strips on the walls.
	local stripIdx = 0
	for i = -4, 4 do
		local sx = ox + i * 5.4
		local col = if stripIdx % 2 == 0 then C.cyan else C.pink
		stripIdx += 1
		block(f, "WallStripN", Vector3.new(0.32, 8.6, 0.36), Vector3.new(sx, 5.2, oz - 18.8), col, Enum.Material.Neon)
	end
	for i = -1, 1, 2 do
		for j = 0, 3 do
			local sz = oz - 15 + j * 9.5
			local col = if (j + (if i > 0 then 1 else 0)) % 2 == 0 then C.cyan else C.pink
			block(f, "WallStripS", Vector3.new(0.36, 8.0, 0.32), Vector3.new(ox + i * 24.8, 5.0, sz), col, Enum.Material.Neon)
		end
	end
	block(f, "WallCapN", Vector3.new(52, 0.34, 0.5), Vector3.new(ox, wallH - 0.6, oz - 18.9), C.gold, Enum.Material.Neon)
	block(f, "WallCapW", Vector3.new(0.5, 0.34, 40), Vector3.new(ox - 24.9, wallH - 0.6, oz), C.gold, Enum.Material.Neon)
	block(f, "WallCapE", Vector3.new(0.5, 0.34, 40), Vector3.new(ox + 24.9, wallH - 0.6, oz), C.gold, Enum.Material.Neon)

	-- Big title on the north wall facing the hall interior (+Z = Back face).
	sign(f, "HallTitle", Vector3.new(30, 2.3, 0.4), Vector3.new(ox, 10.2, oz - 18.7), Enum.NormalId.Back, "MATCHMAKING HALL", C.gold, C.navy)
	sign(f, "HallSubTitle", Vector3.new(22, 1.2, 0.36), Vector3.new(ox, 8.7, oz - 18.68), Enum.NormalId.Back, "CHOOSE A MODE  •  JOIN THE QUEUE", C.cyan, C.navy, true, nil, Enum.Font.GothamBold)

	-- ---------------------------------------------------- mode stations -----
	local stationsFolder = Instance.new("Folder")
	stationsFolder.Name = "Stations"
	stationsFolder.Parent = f
	for index, style in ipairs(MODE_STYLE) do
		local sx = ox + (index - 3) * 8.4
		local sz = oz - 13.6
		local col = style.color
		local station = Instance.new("Folder")
		station.Name = string.format("Station_%dv%d", style.mode, style.mode)
		station.Parent = stationsFolder
		block(station, "Pad", Vector3.new(6.2, 0.5, 5.4), Vector3.new(sx, 0.25, sz), Color3.fromRGB(22, 34, 74), nil, 0, true)
		disc(station, "Ring", 2.5, 0.14, Vector3.new(sx, 0.56, sz), col, Enum.Material.Neon)
		disc(station, "RingInner", 2.0, 0.16, Vector3.new(sx, 0.58, sz), Color3.fromRGB(12, 22, 54))
		disc(station, "RingCore", 0.8, 0.18, Vector3.new(sx, 0.6, sz), col, Enum.Material.Neon)
		block(station, "PadTrimL", Vector3.new(0.3, 0.54, 5.4), Vector3.new(sx - 3.05, 0.27, sz), col, Enum.Material.Neon)
		block(station, "PadTrimR", Vector3.new(0.3, 0.54, 5.4), Vector3.new(sx + 3.05, 0.27, sz), col, Enum.Material.Neon)
		block(station, "Pole", Vector3.new(0.4, 4.6, 0.4), Vector3.new(sx, 2.9, sz - 2.2), Color3.fromRGB(80, 96, 148), nil, 0, true)
		local board = sign(station, "Board", Vector3.new(5.8, 3.1, 0.4), Vector3.new(sx, 7.0, sz - 2.0), Enum.NormalId.Back, style.title, col, Color3.fromRGB(14, 24, 58))
		board.CanQuery = true
		local sub = sign(station, "Sub", Vector3.new(5.4, 1.05, 0.34), Vector3.new(sx, 4.85, sz - 1.98), Enum.NormalId.Back, style.sub, C.white, Color3.fromRGB(18, 30, 68), true, nil, Enum.Font.GothamBold)
		sub.CanQuery = false
		block(station, "BoardGlowTop", Vector3.new(5.8, 0.22, 0.5), Vector3.new(sx, 8.62, sz - 1.95), col, Enum.Material.Neon)
		block(station, "BoardGlowBottom", Vector3.new(5.8, 0.22, 0.5), Vector3.new(sx, 5.44, sz - 1.95), col, Enum.Material.Neon)
		if index == 3 then
			BuildUtil.pointLight(board, col, 16, 1.4)
		end
	end

	-- Carpet lights leading from spawn to the stations.
	for i = 0, 4 do
		disc(f, "RunnerDot", 0.5, 0.1, Vector3.new(ox, 0.08, oz + 8 - i * 4.6), C.cyan, Enum.Material.Neon, 0.2)
	end

	-- ---------------------------------------------- exit back to the plaza --
	block(f, "ExitGlow", Vector3.new(11.4, 8.6, 0.3), Vector3.new(ox, 4.4, oz + 19.7), C.mint, Enum.Material.Neon, 0.55)
	block(f, "ExitPostL", Vector3.new(1.6, 10, 1.8), Vector3.new(ox - 6.7, 5, oz + 19.5), C.navyMid, nil, 0, true)
	block(f, "ExitPostR", Vector3.new(1.6, 10, 1.8), Vector3.new(ox + 6.7, 5, oz + 19.5), C.navyMid, nil, 0, true)
	block(f, "ExitStripL", Vector3.new(0.35, 9, 0.45), Vector3.new(ox - 5.8, 4.8, oz + 18.7), C.mint, Enum.Material.Neon)
	block(f, "ExitStripR", Vector3.new(0.35, 9, 0.45), Vector3.new(ox + 5.8, 4.8, oz + 18.7), C.mint, Enum.Material.Neon)
	local exitSign = sign(f, "ExitSign", Vector3.new(13, 1.9, 0.35), Vector3.new(ox, 10.9, oz + 18.8), Enum.NormalId.Front, "EXIT TO VICTORY PLAZA", C.mint, C.navy, true, nil, Enum.Font.GothamBold)
	exitSign.CanQuery = false
	sign(f, "ExitArrow", Vector3.new(2.2, 1.9, 0.34), Vector3.new(ox, 9.4, oz + 18.85), Enum.NormalId.Front, "▼", C.mint, C.navy, true, nil, Enum.Font.GothamBold)

	-- Low glowing planters at the corners for colour.
	local planterColor = Color3.fromRGB(26, 42, 88)
	for _, side in ipairs({ -1, 1 }) do
		block(f, "Planter", Vector3.new(2.4, 1.4, 10), Vector3.new(ox + side * 20.5, 0.7, oz + 11), planterColor, nil, 0, true)
		ball(f, "PlanterNeon", 1.0, Vector3.new(ox + side * 20.5, 1.8, oz + 7), C.pink, Enum.Material.Neon)
		ball(f, "PlanterNeon", 1.0, Vector3.new(ox + side * 20.5, 1.8, oz + 11), C.cyan, Enum.Material.Neon)
		ball(f, "PlanterNeon", 1.0, Vector3.new(ox + side * 20.5, 1.8, oz + 15), C.gold, Enum.Material.Neon)
	end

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
