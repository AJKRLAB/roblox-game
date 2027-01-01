--!strict
-- BALL HUNT — large 3D stadium builder (Master Prompt v2, Stage 6).
--
-- Pitch: 160 x 96 studs = 20 x 12 checker tiles of 8 studs, placed at
-- Config.Arena.Origin (0, 0, 1600). Playable X is -80 (Blue goal) .. +80
-- (Red goal); Z is -48 .. +48. Blue attacks +X, Red attacks -X.
--
-- Visual layers:
--   * 240 checker tiles + outer apron
--   * bright field markings (boundary, halfway line, 9-stud centre circle,
--     goal boxes, penalty spots, corner arcs)
--   * two goals with glowing posts/crossbars and checkered nets
--   * perimeter boards with banner text
--   * stepped stands with a multicoloured pixel crowd on both long sides
--   * four floodlight towers
--   * cherry/green trees, bushes, flowers and fences around the corners
--   * empty folders `Cats` and `Ball` for the client-side sprite renderer
--
-- Solid parts are CanQuery = true so the third-person camera raycast can pull
-- in when stands/walls would block the view.

local BuildUtil = require(script.Parent.BuildUtil)
local part = BuildUtil.part
local block = BuildUtil.block
local ball = BuildUtil.ball
local disc = BuildUtil.disc
local sign = BuildUtil.sign

local StadiumBuilder = {}

local C = {
	-- Vivid reference pitch (Ref 3 / Ref 5 / §15 preview): saturated green
	-- checkerboard, not the washed-out lime that high lighting produced.
	grassA = Color3.fromRGB(74, 196, 54),
	grassB = Color3.fromRGB(46, 158, 46),
	apron = Color3.fromRGB(38, 132, 46),
	line = Color3.fromRGB(252, 255, 246),
	navy = Color3.fromRGB(20, 44, 96),
	navyMid = Color3.fromRGB(30, 66, 142),
	boardDark = Color3.fromRGB(22, 58, 140),
	blue = Color3.fromRGB(40, 108, 250),
	blueLight = Color3.fromRGB(110, 190, 255),
	red = Color3.fromRGB(244, 70, 66),
	redLight = Color3.fromRGB(255, 146, 134),
	gold = Color3.fromRGB(255, 201, 64),
	white = Color3.fromRGB(255, 252, 243),
	netWhite = Color3.fromRGB(248, 250, 255),
	netDark = Color3.fromRGB(28, 44, 92),
	-- Saturated blue-violet tiered stands (Ref 5 / §15: blue/purple bowl).
	standA = Color3.fromRGB(78, 104, 214),
	standB = Color3.fromRGB(58, 80, 186),
	standC = Color3.fromRGB(112, 142, 240),
	steel = Color3.fromRGB(110, 128, 168),
	steelDark = Color3.fromRGB(52, 68, 110),
	trunk = Color3.fromRGB(112, 70, 48),
	leaf = Color3.fromRGB(66, 190, 74),
	leafLight = Color3.fromRGB(124, 226, 108),
	pinkBloom = Color3.fromRGB(255, 124, 204),
	pinkBloomLight = Color3.fromRGB(255, 176, 226),
	wood = Color3.fromRGB(250, 244, 232),
	cyan = Color3.fromRGB(82, 228, 255),
	pink = Color3.fromRGB(255, 130, 212),
	lamp = Color3.fromRGB(255, 248, 214),
}

local CROWD_COLORS = {
	Color3.fromRGB(255, 96, 96),
	Color3.fromRGB(96, 160, 255),
	Color3.fromRGB(255, 208, 86),
	Color3.fromRGB(130, 226, 120),
	Color3.fromRGB(255, 140, 214),
	Color3.fromRGB(120, 220, 240),
	Color3.fromRGB(250, 250, 250),
	Color3.fromRGB(196, 150, 255),
}

local function buildPitch(f: Folder, cfg: any, origin: Vector3)
	local a = cfg.Arena
	local halfL = a.HalfLength -- 80
	local halfW = a.HalfWidth -- 48
	local tile = a.TileSize -- 8
	local cols = math.floor((halfL * 2) / tile) -- 20
	local rows = math.floor((halfW * 2) / tile) -- 12

	-- Outer ground / apron (also hides the void under stands).
	block(f, "Apron", Vector3.new(260, 1, 170), origin + Vector3.new(0, -0.55, 0), C.apron)

	-- 20 x 12 checker tiles.
	local pitch = Instance.new("Folder")
	pitch.Name = "Pitch"
	pitch.Parent = f
	for ix = 0, cols - 1 do
		for iz = 0, rows - 1 do
			local cx = -halfL + (ix + 0.5) * tile
			local cz = -halfW + (iz + 0.5) * tile
			local col = if (ix + iz) % 2 == 0 then C.grassA else C.grassB
			block(pitch, "Tile", Vector3.new(tile, 0.5, tile), origin + Vector3.new(cx, -0.25, cz), col)
		end
	end

	-- -------------------------------------------------------- markings ------
	local marks = Instance.new("Folder")
	marks.Name = "Markings"
	marks.Parent = f
	local yLine = 0.03
	local function lineX(name: string, x: number, z: number, length: number, thickness: number)
		block(marks, name, Vector3.new(thickness, 0.06, length), origin + Vector3.new(x, yLine, z), C.line)
	end
	local function lineZ(name: string, x: number, z: number, length: number, thickness: number)
		block(marks, name, Vector3.new(length, 0.06, thickness), origin + Vector3.new(x, yLine, z), C.line)
	end
	-- Boundary.
	lineX("TouchlineW", -halfL, 0, halfW * 2, 0.55)
	lineX("TouchlineE", halfL, 0, halfW * 2, 0.55)
	lineZ("GoalLineN", 0, -halfW, halfL * 2, 0.55)
	lineZ("GoalLineS", 0, halfW, halfL * 2, 0.55)
	-- Halfway line + centre circle (smooth 48-segment ring inside the 7-stud
	-- protected dome, as in the Reference A15 preview). Radius 5.6 keeps the
	-- white marking well inside the cyan shield ring (about a third of its radius).
	lineX("Halfway", 0, 0, halfW * 2, 0.5)
	local ringR = 7.35
	local ringSegs = 48
	local ringStep = (2 * math.pi * ringR) / ringSegs
	for i = 0, ringSegs - 1 do
		local ang = (i / ringSegs) * 2 * math.pi
		local px = origin.x + math.cos(ang) * ringR
		local pz = origin.z + math.sin(ang) * ringR
		local pos = Vector3.new(px, origin.y + yLine, pz)
		local tangent = Vector3.new(-math.sin(ang), 0, math.cos(ang))
		local seg = block(marks, "CentreCircle", Vector3.new(0.12, 0.06, ringStep * 1.12), pos, C.line)
		seg.CFrame = CFrame.lookAt(pos, pos + tangent)
	end
	disc(marks, "CentreSpot", 0.9, 0.06, origin + Vector3.new(0, yLine, 0), C.line)
	disc(marks, "CentreSpotBlue", 0.55, 0.09, origin + Vector3.new(0, yLine + 0.02, 0), C.blue)

	-- Goal boxes + penalty spots + penalty arcs at both ends.
	for _, side in ipairs({ -1, 1 }) do
		local gx = side * halfL -- goal line
		local boxDepth = 15
		local boxHalf = 17
		local bx = gx - side * boxDepth
		lineX("BoxLine", bx, 0, boxHalf * 2, 0.5)
		lineZ("BoxTop", gx - side * boxDepth * 0.5, -boxHalf, boxDepth, 0.5)
		lineZ("BoxBottom", gx - side * boxDepth * 0.5, boxHalf, boxDepth, 0.5)
		-- Six-yard box.
		lineX("SixLine", gx - side * 6.5, 0, 20, 0.45)
		lineZ("SixTop", gx - side * 3.25, -10, 6.5, 0.45)
		lineZ("SixBottom", gx - side * 3.25, 10, 6.5, 0.45)
		disc(marks, "PenaltySpot", 0.55, 0.07, origin + Vector3.new(gx - side * 11.5, yLine, 0), C.line)
		for i = 0, 11 do
			local ang = math.rad(-55 + i * 10)
			local px = gx - side * (11.5 + math.cos(ang) * 6.2)
			local pz = math.sin(ang) * 6.2
			block(marks, "PenaltyArc", Vector3.new(0.85, 0.06, 0.34), origin + Vector3.new(px, yLine, pz), C.line)
		end
		-- Corner arcs.
		for _, sz in ipairs({ -1, 1 }) do
			for i = 0, 5 do
				local ang = math.rad(i * 15)
				local cxp = gx - side * (1.4 + math.cos(ang) * 1.2) * 1.0
				local czp = sz * (halfW - 1.4 + math.sin(ang) * 1.2)
				block(marks, "CornerArc", Vector3.new(0.3, 0.06, 0.9), origin + Vector3.new(gx - side * (1.3 + math.cos(ang) * 1.1), yLine, sz * (halfW - 1.3 - math.sin(ang) * 1.1)), C.line)
			end
		end
		-- Goal-mouth glow strip on the goal line.
		block(marks, "GoalMouthGlow", Vector3.new(0.35, 0.09, 20), origin + Vector3.new(gx, yLine + 0.01, 0), if side < 0 then C.blueLight else C.redLight, Enum.Material.Neon)
	end

	-- ----------------------------------------------------------- goals ------
	local goals = Instance.new("Folder")
	goals.Name = "Goals"
	goals.Parent = f
	local goalHalfW = 10.5
	local goalH = 6.4
	local netDepth = 6.2
	for _, side in ipairs({ -1, 1 }) do
		local teamColor = if side < 0 then C.blue else C.red
		local teamLight = if side < 0 then C.blueLight else C.redLight
		local gx = side * halfL
		local backX = gx + side * netDepth
		local name = if side < 0 then "BlueGoal" else "RedGoal"

		-- Posts + crossbar (team-coloured with neon edge).
		block(goals, name .. "PostA", Vector3.new(0.9, goalH + 0.4, 0.9), origin + Vector3.new(gx, (goalH + 0.4) * 0.5, -goalHalfW), C.white, nil, 0, true)
		block(goals, name .. "PostB", Vector3.new(0.9, goalH + 0.4, 0.9), origin + Vector3.new(gx, (goalH + 0.4) * 0.5, goalHalfW), C.white, nil, 0, true)
		block(goals, name .. "Crossbar", Vector3.new(0.9, 0.9, goalHalfW * 2 + 0.9), origin + Vector3.new(gx, goalH + 0.4, 0), C.white, nil, 0, true)
		block(goals, name .. "PostGlowA", Vector3.new(1.0, goalH + 0.3, 0.22), origin + Vector3.new(gx - side * 0.48, (goalH + 0.3) * 0.5, -goalHalfW), teamColor, Enum.Material.Neon)
		block(goals, name .. "PostGlowB", Vector3.new(1.0, goalH + 0.3, 0.22), origin + Vector3.new(gx - side * 0.48, (goalH + 0.3) * 0.5, goalHalfW), teamColor, Enum.Material.Neon)
		block(goals, name .. "CrossbarGlow", Vector3.new(0.22, 0.32, goalHalfW * 2), origin + Vector3.new(gx - side * 0.48, goalH + 0.82, 0), teamColor, Enum.Material.Neon)
		-- Back frame posts + crossbar.
		block(goals, name .. "BackPostA", Vector3.new(0.5, goalH, 0.5), origin + Vector3.new(backX, goalH * 0.5, -goalHalfW), teamLight)
		block(goals, name .. "BackPostB", Vector3.new(0.5, goalH, 0.5), origin + Vector3.new(backX, goalH * 0.5, goalHalfW), teamLight)
		block(goals, name .. "BackBar", Vector3.new(0.5, 0.5, goalHalfW * 2), origin + Vector3.new(backX, goalH, 0), teamLight)
		block(goals, name .. "GroundBarA", Vector3.new(netDepth, 0.3, 0.4), origin + Vector3.new(gx + side * netDepth * 0.5, 0.16, -goalHalfW), teamLight)
		block(goals, name .. "GroundBarB", Vector3.new(netDepth, 0.3, 0.4), origin + Vector3.new(gx + side * netDepth * 0.5, 0.16, goalHalfW), teamLight)

		-- Checkered back net (10 columns x 4 rows).
		local netCols = 10
		local netRows = 4
		local cw = (goalHalfW * 2) / netCols
		local ch = goalH / netRows
		for c = 0, netCols - 1 do
			for r = 0, netRows - 1 do
				local even = (c + r) % 2 == 0
				block(
					goals,
					name .. "NetBack",
					Vector3.new(0.14, ch, cw),
					origin + Vector3.new(backX, (r + 0.5) * ch, -goalHalfW + (c + 0.5) * cw),
					if even then C.netWhite else C.netDark,
					Enum.Material.SmoothPlastic,
					if even then 0.28 else 0.42
				)
			end
		end
		-- Checkered roof net (6 columns x 2 rows).
		local roofCols = 6
		local roofRows = 2
		for c = 0, roofCols - 1 do
			for r = 0, roofRows - 1 do
				local even = (c + r) % 2 == 0
				block(
					goals,
					name .. "NetRoof",
					Vector3.new(netDepth / roofCols, 0.12, goalHalfW * 2 / roofRows),
					origin + Vector3.new(gx + side * ((c + 0.5) * netDepth / roofCols), goalH, -goalHalfW + (r + 0.5) * (goalHalfW * 2 / roofRows)),
					if even then C.netWhite else C.netDark,
					Enum.Material.SmoothPlastic,
					if even then 0.35 else 0.5
				)
			end
		end
		-- Checkered side nets (2 columns x 4 rows each side).
		for _, sz in ipairs({ -1, 1 }) do
			local zPos = sz * goalHalfW
			for r = 0, netRows - 1 do
				for c = 0, 2 - 1 do
					local even = (c + r) % 2 == 0
					block(
						goals,
						name .. "NetSide",
						Vector3.new(netDepth / 2, ch, 0.12),
						origin + Vector3.new(gx + side * ((c + 0.5) * netDepth / 2), (r + 0.5) * ch, zPos),
						if even then C.netWhite else C.netDark,
						Enum.Material.SmoothPlastic,
						if even then 0.35 else 0.5
					)
				end
			end
		end

		-- Goal sign behind the net ("BLUE GOAL" / "RED GOAL"), facing the pitch.
		local gs = sign(
			goals,
			name .. "Sign",
			Vector3.new(0.4, 2.6, 16),
			origin + Vector3.new(backX + side * 0.9, goalH + 2.8, 0),
			if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left,
			if side < 0 then "BLUE GOAL" else "RED GOAL",
			teamLight,
			C.boardDark
		)
		gs.CanQuery = false
		local glowA = block(goals, name .. "Glow", Vector3.new(1.2, 0.3, 0.3), origin + Vector3.new(backX + side * 1.4, goalH + 4.8, 0), teamColor, Enum.Material.Neon)
		BuildUtil.pointLight(glowA, teamLight, 26, 1.6)
	end

	-- --------------------------------------------------- perimeter boards ---
	local boards = Instance.new("Folder")
	boards.Name = "Boards"
	boards.Parent = f
	local bz = halfW + a.FenceOffsetZ + 1.6 -- 52.6
	local bx = halfL + a.FenceOffsetX + 1.8 -- 85.3
	local boardTexts = { "BALL HUNT", "MEOW CUP", "RUGBY RUSH", "TEAM UP  •  SCORE!", "GO GO GO!" }
	for _, sz in ipairs({ -1, 1 }) do
		local zPos = sz * bz
		-- Low wall with neon top trim.
		block(boards, "BoardWall", Vector3.new(bx * 2, 1.5, 0.8), origin + Vector3.new(0, 0.75, zPos), C.boardDark, nil, 0, true)
		block(boards, "BoardTrim", Vector3.new(bx * 2, 0.22, 0.9), origin + Vector3.new(0, 1.56, zPos), if sz < 0 then C.cyan else C.pink, Enum.Material.Neon)
		for i = 0, 4 do
			local px = -64 + i * 32
			local tex = boardTexts[(i + (if sz > 0 then 2 else 0)) % #boardTexts + 1]
			local s = sign(
				boards,
				"AdBoard",
				Vector3.new(19, 2.4, 0.4),
				origin + Vector3.new(px, 3.0, zPos + sz * 0.0),
				if sz < 0 then Enum.NormalId.Back else Enum.NormalId.Front,
				tex,
				if i % 2 == 0 then C.gold else C.white,
				if i % 2 == 0 then C.navyMid else C.blue
			)
			s.CanQuery = false
			block(boards, "AdPostL", Vector3.new(0.3, 2.4, 0.3), origin + Vector3.new(px - 8.2, 1.4, zPos), C.steel)
			block(boards, "AdPostR", Vector3.new(0.3, 2.4, 0.3), origin + Vector3.new(px + 8.2, 1.4, zPos), C.steel)
		end
	end
	-- End boards behind each goal.
	for _, side in ipairs({ -1, 1 }) do
		local xPos = side * bx
		block(boards, "EndBoard", Vector3.new(0.8, 1.5, bz * 2), origin + Vector3.new(xPos, 0.75, 0), C.boardDark, nil, 0, true)
		block(boards, "EndTrim", Vector3.new(0.9, 0.22, bz * 2), origin + Vector3.new(xPos, 1.56, 0), if side < 0 then C.blueLight else C.redLight, Enum.Material.Neon)
		for j = -1, 1 do
			local s = sign(
				boards,
				"EndAd",
				Vector3.new(0.4, 2.4, 22),
				origin + Vector3.new(xPos - side * 0.0, 3.0, j * 26),
				if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left,
				"BALL HUNT STADIUM",
				if side < 0 then C.blueLight else C.redLight,
				C.navy
			)
			s.CanQuery = false
		end
	end

	-- ------------------------------------------------------------ stands ----
	local stands = Instance.new("Folder")
	stands.Name = "Stands"
	stands.Parent = f
	local tierStart = bz + 2.2
	local tierDepth = 3.0
	local tierCount = 6
	local standHalfX = 76
	for _, sz in ipairs({ -1, 1 }) do
		for tier = 0, tierCount - 1 do
			local h = 1.6 + tier * 1.55
			local zPos = sz * (tierStart + tier * tierDepth + tierDepth * 0.5)
			local col = if tier % 2 == 0 then C.standA else C.standB
			block(stands, "Tier", Vector3.new(standHalfX * 2, h, tierDepth + 0.12), origin + Vector3.new(0, h * 0.5, zPos), col, nil, 0, true)
			-- Front lip highlight.
			block(stands, "TierLip", Vector3.new(standHalfX * 2, 0.22, 0.2), origin + Vector3.new(0, h + 0.02, zPos - sz * (tierDepth * 0.5 + 0.05)), if sz < 0 then C.blueLight else C.redLight, Enum.Material.Neon)
			-- Crowd: dense pixel spectators sit on each tier.
			local count = 34
			for i = 0, count - 1 do
				local px = -standHalfX + 3 + i * ((standHalfX * 2 - 6) / (count - 1))
				local jitter = ((i * 7 + tier * 5 + (if sz > 0 then 3 else 0)) % 5) * 0.12
				local bodyCol = CROWD_COLORS[(i * 3 + tier * 5 + (if sz > 0 then 2 else 0)) % #CROWD_COLORS + 1]
				local headCol = CROWD_COLORS[(i * 5 + tier + (if sz > 0 then 4 else 1)) % #CROWD_COLORS + 1]
				local seatCol = if (i + tier) % 2 == 0 then C.standC else C.standB
				-- Seat block.
				block(stands, "Seat", Vector3.new(1.5, 1.3, 1.3), origin + Vector3.new(px, h + 0.65, zPos + sz * 0.2), seatCol)
				-- Fan body + head.
				block(stands, "FanBody", Vector3.new(1.15, 1.2 + jitter, 0.95), origin + Vector3.new(px, h + 1.3 + (1.2 + jitter) * 0.5, zPos + sz * 0.2), bodyCol)
				ball(stands, "FanHead", 0.95, origin + Vector3.new(px, h + 2.58 + jitter, zPos + sz * 0.2), headCol)
			end
		end
		-- Back wall of the stand + big banner.
		local backZ = sz * (tierStart + tierCount * tierDepth + 1.2)
		local wallH = 12.4
		block(stands, "StandBackWall", Vector3.new(standHalfX * 2 + 6, wallH, 1.6), origin + Vector3.new(0, wallH * 0.5, backZ), C.navyMid, nil, 0, true)
		block(stands, "StandBackGlow", Vector3.new(standHalfX * 2 + 6, 0.35, 0.4), origin + Vector3.new(0, wallH - 0.4, backZ - sz * 0.9), if sz < 0 then C.blueLight else C.redLight, Enum.Material.Neon)
		for i = -1, 1 do
			local face = if sz < 0 then Enum.NormalId.Back else Enum.NormalId.Front
			local text = if i == 0 then "BALL HUNT STADIUM" elseif i < 0 then "MEOW CUP" else "RUGBY RUSH"
			local textCol = if i == 0 then C.gold else C.white
			local bgCol = if sz < 0 then C.boardDark else Color3.fromRGB(150, 40, 46)
			local s = sign(
				stands,
				"StandBanner",
				Vector3.new(34, 3.8, 0.4),
				origin + Vector3.new(i * 44, 9.3, backZ - sz * 0.95),
				face,
				text,
				textCol,
				bgCol
			)
			s.CanQuery = false
		end
	end

	-- ------------------------------------------------ blue paw banners -----
	-- Tall royal-blue paw banners on white poles along both touchlines
	-- (Reference §15 preview: the vertical blue flags with white paws).
	local bannerXs = { -60, -20, 20, 60 }
	for _, sz in ipairs({ -1, 1 }) do
		for _, bxPos in ipairs(bannerXs) do
			local bzPos = sz * (bz + 1.1)
			block(stands, "PawPole", Vector3.new(0.5, 15.5, 0.5), origin + Vector3.new(bxPos, 7.75, bzPos), C.white)
			ball(stands, "PawPoleCap", 0.7, origin + Vector3.new(bxPos, 15.6, bzPos), C.white)
			block(stands, "PawFlag", Vector3.new(6.2, 9.0, 0.34), origin + Vector3.new(bxPos - 2.6, 10.2, bzPos), C.blue)
			-- White paw emblem built from flat discs on the pitch-facing side.
			local faceZ = bzPos - sz * 0.22
			local function pawDot(name: string, dz: number, y: number, r: number)
				ball(stands, name, r, origin + Vector3.new(bxPos - 2.6 + dz, y, faceZ), C.white)
			end
			pawDot("PawPad", 0, 9.4, 1.25)
			pawDot("PawToe", -1.45, 11.1, 0.55)
			pawDot("PawToe", -0.5, 11.9, 0.55)
			pawDot("PawToe", 0.5, 11.9, 0.55)
			pawDot("PawToe", 1.45, 11.1, 0.55)
		end
	end

	-- -------------------------------------------------------- floodlights ---
	local flood = Instance.new("Folder")
	flood.Name = "Floodlights"
	flood.Parent = f
	local towerH = 31
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local px, pz = sx * 78, sz * 67
			block(flood, "Tower", Vector3.new(1.5, towerH, 1.5), origin + Vector3.new(px, towerH * 0.5, pz), C.steelDark, nil, 0, true)
			block(flood, "TowerBase", Vector3.new(3.2, 1.2, 3.2), origin + Vector3.new(px, 0.6, pz), C.steel)
			-- Head points toward the pitch centre.
			local dir = Vector3.new(-sx * 0.62, -0.45, -sz * 0.62).Unit
			local headPos = origin + Vector3.new(px, towerH + 0.6, pz)
			local head = block(flood, "Head", Vector3.new(8.6, 3.8, 0.7), headPos, C.steelDark, nil, 0, true)
			head.CFrame = CFrame.lookAt(headPos, headPos + dir)
			local lampPos = headPos + dir * 0.5
			for i = -1, 1 do
				for j = -1, 1 do
					local lp = lampPos + (head.CFrame.RightVector * i * 2.1) + (head.CFrame.UpVector * j * 0.95)
					local lamp = block(flood, "Lamp", Vector3.new(1.6, 0.66, 0.24), lp, C.lamp, Enum.Material.Neon)
					lamp.CFrame = CFrame.lookAt(lp, lp + dir)
				end
			end
			local lightAnchor = block(flood, "LightAnchor", Vector3.new(0.2, 0.2, 0.2), origin + Vector3.new(px * 0.72, towerH - 2, pz * 0.72), C.lamp, Enum.Material.Neon, 1)
			BuildUtil.pointLight(lightAnchor, Color3.fromRGB(255, 244, 214), 95, 2.2)
		end
	end

	-- ------------------------------------------------------ trees & decor ---
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = f
	local function greenTree(x: number, z: number, s: number)
		block(decor, "Trunk", Vector3.new(1.8 * s, 5.6 * s, 1.8 * s), origin + Vector3.new(x, 2.8 * s, z), C.trunk, nil, 0, true)
		ball(decor, "Canopy", 7.4 * s, origin + Vector3.new(x, 7.0 * s, z), C.leaf)
		ball(decor, "Canopy", 5.2 * s, origin + Vector3.new(x - 2.2 * s, 6.0 * s, z + 1.2 * s), C.leafLight)
		ball(decor, "Canopy", 5.0 * s, origin + Vector3.new(x + 2.3 * s, 6.4 * s, z - 1.4 * s), C.leaf)
		ball(decor, "Canopy", 4.4 * s, origin + Vector3.new(x + 0.4 * s, 9.2 * s, z - 0.3 * s), C.leafLight)
	end
	local function cherryTree(x: number, z: number, s: number)
		block(decor, "Trunk", Vector3.new(1.7 * s, 5.4 * s, 1.7 * s), origin + Vector3.new(x, 2.7 * s, z), C.trunk, nil, 0, true)
		ball(decor, "Blossom", 7.2 * s, origin + Vector3.new(x, 7.2 * s, z), C.pinkBloom)
		ball(decor, "Blossom", 5.2 * s, origin + Vector3.new(x - 2.4 * s, 6.2 * s, z + 1.0 * s), C.pinkBloomLight)
		ball(decor, "Blossom", 5.4 * s, origin + Vector3.new(x + 2.5 * s, 6.5 * s, z - 1.2 * s), C.pinkBloom)
		ball(decor, "Blossom", 4.4 * s, origin + Vector3.new(x + 0.3 * s, 9.6 * s, z + 0.6 * s), C.pinkBloomLight)
	end
	-- Trees at the four outer corners of the stadium bowl.
	local treeSpots = {
		{ -98, -62, "cherry" }, { -104, -50, "green" }, { -100, 50, "cherry" }, { -104, 62, "green" },
		{ 98, -62, "green" }, { 104, -50, "cherry" }, { 100, 50, "cherry" }, { 104, 62, "green" },
	}
	for _, t in ipairs(treeSpots) do
		if t[3] == "cherry" then
			cherryTree(t[1], t[2], 1.25)
		else
			greenTree(t[1], t[2], 1.25)
		end
	end
	-- Cherry-blossom backdrop behind each end board (Ref 3 / Ref 5): pink
	-- canopies rise above the goal boards so every camera angle has blossoms.
	for _, side in ipairs({ -1, 1 }) do
		local rowX = side * (bx + 13)
		local offsets = { { -38, "cherry" }, { -19, "green" }, { 0, "cherry" }, { 19, "cherry" }, { 38, "cherry" } }
		for _, o in ipairs(offsets) do
			if o[2] == "green" then
				greenTree(rowX, o[1], 1.45)
			else
				cherryTree(rowX, o[1], 1.45)
			end
		end
	end
	-- Bushes along the outside of the end boards + flower beds.
	local flowerColors = { Color3.fromRGB(255, 222, 92), Color3.fromRGB(255, 130, 190), Color3.fromRGB(255, 252, 243), Color3.fromRGB(120, 190, 255) }
	for _, side in ipairs({ -1, 1 }) do
		for j = -2, 2 do
			local bxp = side * (bx + 4.2)
			local bzp = j * 16
			ball(decor, "Bush", 3.2, origin + Vector3.new(bxp, 1.3, bzp), C.leaf)
			ball(decor, "Bush", 2.4, origin + Vector3.new(bxp + side * 1.1, 1.0, bzp + 1.6), C.leafLight)
			for k = 0, 2 do
				local fz = bzp + (k - 1) * 3.4
				local col = flowerColors[(j + k + (if side > 0 then 2 else 0)) % #flowerColors + 1]
				block(decor, "FlowerStem", Vector3.new(0.16, 0.7, 0.16), origin + Vector3.new(bxp + side * 2.2, 0.45, fz), C.leaf)
				ball(decor, "Flower", 0.62, origin + Vector3.new(bxp + side * 2.2, 0.86, fz), col, Enum.Material.Neon)
			end
		end
	end
	-- White fence segments outside the corners.
	for _, sx in ipairs({ -1, 1 }) do
		for i = 0, 5 do
			block(decor, "FencePost", Vector3.new(0.5, 1.7, 0.5), origin + Vector3.new(sx * (bx + 9), 0.85, -40 + i * 16), C.wood)
		end
		block(decor, "FenceRail", Vector3.new(0.3, 0.28, 82), origin + Vector3.new(sx * (bx + 9), 1.15, 0), C.wood)
	end
	-- Low wooden picket fence around the whole apron (Ref 3 / Ref 6).
	local fenceX = halfL + a.FenceOffsetX + 0.4
	local fenceZ = halfW + a.FenceOffsetZ + 0.4
	for _, sz in ipairs({ -1, 1 }) do
		for i = -20, 20 do
			local px = i * (fenceX / 20)
			local post = block(decor, "PicketPost", Vector3.new(0.55, 2.0, 0.55), origin + Vector3.new(px, 1.0, sz * fenceZ), Color3.fromRGB(226, 170, 108), nil, 0, false)
			post.CastShadow = false
		end
		block(decor, "PicketRailTop", Vector3.new(fenceX * 2, 0.26, 0.22), origin + Vector3.new(0, 1.55, sz * fenceZ), Color3.fromRGB(244, 196, 132))
		block(decor, "PicketRailLow", Vector3.new(fenceX * 2, 0.26, 0.22), origin + Vector3.new(0, 0.8, sz * fenceZ), Color3.fromRGB(226, 170, 108))
	end
	for _, sx in ipairs({ -1, 1 }) do
		for i = -12, 12 do
			local pz = i * (fenceZ / 12)
			block(decor, "PicketPost", Vector3.new(0.55, 2.0, 0.55), origin + Vector3.new(sx * fenceX, 1.0, pz), Color3.fromRGB(226, 170, 108))
		end
		block(decor, "PicketRailTop", Vector3.new(0.22, 0.26, fenceZ * 2), origin + Vector3.new(sx * fenceX, 1.55, 0), Color3.fromRGB(244, 196, 132))
		block(decor, "PicketRailLow", Vector3.new(0.22, 0.26, fenceZ * 2), origin + Vector3.new(sx * fenceX, 0.8, 0), Color3.fromRGB(226, 170, 108))
	end
	-- White fence segments outside the corners.
	for _, sx in ipairs({ -1, 1 }) do
		for i = 0, 5 do
			block(decor, "FencePost", Vector3.new(0.5, 1.7, 0.5), origin + Vector3.new(sx * (bx + 9), 0.85, -40 + i * 16), C.wood)
		end
		block(decor, "FenceRail", Vector3.new(0.3, 0.28, 82), origin + Vector3.new(sx * (bx + 9), 1.15, 0), C.wood)
	end

	-- ------------------------------------------------- folders for sprites --
	local catsFolder = Instance.new("Folder")
	catsFolder.Name = "Cats"
	catsFolder.Parent = f
	local ballFolder = Instance.new("Folder")
	ballFolder.Name = "Ball"
	ballFolder.Parent = f

	return f
end

-- Builds the stadium under `worldRoot` (creates workspace.BallHuntWorld if nil).
function StadiumBuilder.build(config: any, worldRoot: Instance?): { Stadium: Folder, Cats: Folder, Ball: Folder }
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
	local originCfg = config.Arena.Origin
	local origin = Vector3.new(originCfg.x, originCfg.y, originCfg.z)
	local stadium = buildPitch(root :: Folder, config, origin)
	return {
		Stadium = stadium,
		Cats = stadium:FindFirstChild("Cats") :: Folder,
		Ball = stadium:FindFirstChild("Ball") :: Folder,
	}
end

return StadiumBuilder
