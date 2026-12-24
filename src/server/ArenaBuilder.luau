--!strict
-- BALL HUNT — builds the entire 2D-looking arena from anchored parts.
-- Original geometry, no uploaded art assets. See PROJECT_PLAN.md Phase 1.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local Config = require(Shared.Config)
local Theme = require(Shared.Theme)

local ArenaBuilder = {}

local A = Config.Arena
local PI = math.pi
local RAD = math.rad

-- Deterministic pseudo-random helper so the map is identical on every build.
local function newRng(seed: number)
	local state = seed % 2147483647
	if state <= 0 then
		state += 2147483646
	end
	return function(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local C = {
	PitchBase = Color3.fromRGB(52, 137, 62),
	Shoulder = Color3.fromRGB(48, 136, 66),
	OuterGrass = Color3.fromRGB(92, 184, 74),
	OuterGrassPatch = Color3.fromRGB(78, 168, 68),
	TileA = Color3.fromRGB(124, 220, 84),
	TileB = Color3.fromRGB(97, 197, 66),
	White = Color3.fromRGB(255, 250, 236),
	WoodPost = Color3.fromRGB(139, 82, 42),
	WoodCap = Color3.fromRGB(226, 162, 94),
	WoodRail = Color3.fromRGB(196, 128, 70),
	WoodRailDark = Color3.fromRGB(140, 84, 44),
	PathA = Color3.fromRGB(226, 211, 180),
	PathB = Color3.fromRGB(205, 188, 155),
	PathEdge = Color3.fromRGB(165, 145, 112),
	Trunk = Color3.fromRGB(108, 71, 49),
	TrunkDark = Color3.fromRGB(82, 54, 40),
	Shadow = Color3.fromRGB(22, 68, 42),
	FlowerYellow = Color3.fromRGB(255, 214, 82),
}

local GREENS = {
	deep = Color3.fromRGB(28, 112, 56),
	mid = Color3.fromRGB(50, 150, 66),
	light = Color3.fromRGB(92, 190, 80),
	shine = Color3.fromRGB(142, 222, 104),
}

local CHERRY = {
	deep = Color3.fromRGB(206, 76, 150),
	mid = Color3.fromRGB(242, 104, 178),
	light = Color3.fromRGB(255, 143, 202),
	shine = Color3.fromRGB(255, 200, 230),
}

-- Forward declarations for helpers used before their definitions.
local makePart: (Instance, string, Vector3, CFrame, Color3, { [string]: any }?) -> Part
local addTree: (Instance, number, number, string, number, number) -> ()
local addBush: (Instance, number, number, number, boolean) -> ()

makePart = function(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, opts: { [string]: any }?): Part
	opts = opts or {}
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = opts.Material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Transparency = opts.Transparency or 0
	p.Reflectance = opts.Reflectance or 0
	p.Size = size
	p.CFrame = cframe
	if opts.Shape then
		p.Shape = opts.Shape
	end
	p.Locked = true
	p.Parent = parent
	return p
end

local function newFolder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function setProp(instance: Instance, prop: string, value: any)
	pcall(function()
		(instance :: any)[prop] = value
	end)
end

local function configureLighting()
	Lighting.ClockTime = 13.6
	Lighting.GeographicLatitude = 0
	Lighting.Brightness = 2.25
	Lighting.Ambient = Color3.fromRGB(138, 146, 158)
	Lighting.OutdoorAmbient = Color3.fromRGB(166, 172, 180)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 250, 235)
	Lighting.ColorShift_Bottom = Color3.fromRGB(126, 138, 126)
	Lighting.GlobalShadows = false
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.08
	Lighting.ExposureCompensation = 0.08
	Lighting.FogEnd = 100000
	Lighting.FogStart = 0

	-- Replace any old copies so re-running the builder stays deterministic.
	for _, child in ipairs(Lighting:GetChildren()) do
		if child.Name == "BH_ColorGrade" or child.Name == "BH_Bloom" then
			child:Destroy()
		end
	end
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "BH_ColorGrade"
	grade.Brightness = 0.03
	grade.Contrast = 0.06
	grade.Saturation = 0.22
	grade.TintColor = Color3.fromRGB(255, 253, 246)
	grade.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "BH_Bloom"
	bloom.Intensity = 0.3
	bloom.Size = 18
	bloom.Threshold = 1.35
	bloom.Parent = Lighting
end

-- ---------------------------------------------------------------- pitch ----

local function buildPitch(root: Instance, field: Folder, markings: Folder)
	local halfL = A.HalfLength
	local halfW = A.HalfWidth
	local tile = A.TileSize
	local cols = math.floor((halfL * 2) / tile + 0.5)
	local rows = math.floor((halfW * 2) / tile + 0.5)

	-- Raised shoulder ledge between pitch and fences.
	makePart(
		field,
		"PitchShoulder",
		Vector3.new(halfL * 2 + 6.6, 0.24, halfW * 2 + 6.2),
		CFrame.new(0, -0.40, 0),
		C.Shoulder,
		{ Material = Enum.Material.SmoothPlastic }
	)

	-- Darker base visible in the hairline gaps between checker tiles.
	makePart(field, "PitchBase", Vector3.new(halfL * 2 + 0.2, 0.34, halfW * 2 + 0.2), CFrame.new(0, -0.19, 0), C.PitchBase)

	local inset = 0.035
	local tileSize = tile - inset * 2
	for row = 0, rows - 1 do
		for col = 0, cols - 1 do
			local x = -halfL + (col + 0.5) * tile
			local z = -halfW + (row + 0.5) * tile
			local light = ((row + col) % 2) == 0
			local color = if light then C.TileA else C.TileB
			local p = makePart(
				field,
				"Tile_" .. tostring(col) .. "_" .. tostring(row),
				Vector3.new(tileSize, 0.26, tileSize),
				CFrame.new(x, -0.13, z),
				color
			)
			-- Subtle highlight/darker corner inlays give the grass a hand-made pixel feel.
			if (row * 7 + col * 3) % 5 == 0 then
				local dotColor = if light then Color3.fromRGB(139, 230, 103) else Color3.fromRGB(116, 214, 91)
				makePart(
					field,
					"GrassSpeck",
					Vector3.new(0.7, 0.04, 0.32),
					CFrame.new(x - 1.4 + ((row + col) % 3) * 0.9, 0.015, z + 1.1 - ((row * 2 + col) % 4) * 0.55),
					dotColor,
					{ Transparency = 0.25 }
				)
			end
		end
	end

	-- Main boundary rectangle.
	local lineY = 0.035
	local boundaryWidth = 0.26
	for _, z in ipairs({ -halfW, halfW }) do
		makePart(markings, "BoundaryLong", Vector3.new(halfL * 2 + boundaryWidth, 0.07, boundaryWidth), CFrame.new(0, lineY, z), C.White)
	end
	for _, x in ipairs({ -halfL, halfL }) do
		makePart(markings, "BoundaryShort", Vector3.new(boundaryWidth, 0.07, halfW * 2 + boundaryWidth), CFrame.new(x, lineY, 0), C.White)
	end

	-- Halfway line.
	makePart(markings, "HalfwayLine", Vector3.new(0.14, 0.06, halfW * 2 - 0.3), CFrame.new(0, lineY, 0), C.White, { Transparency = 0.42 })

	-- Centre circle (smooth ring made from tangent segments).
	local radius = 6.2
	local segments = 56
	local segLen = (2 * PI * radius) / segments
	for i = 0, segments - 1 do
		local ang = (i / segments) * 2 * PI
		local px = math.cos(ang) * radius
		local pz = math.sin(ang) * radius
		local cf = CFrame.new(px, lineY, pz) * CFrame.Angles(0, -ang, 0)
		makePart(markings, "CentreCircle", Vector3.new(0.14, 0.06, segLen + 0.035), cf, C.White, { Transparency = 0.42 })
	end
	-- Small kickoff spot.
	makePart(
		markings,
		"KickoffSpot",
		Vector3.new(1.1, 0.07, 1.1),
		CFrame.new(0, lineY, 0),
		C.White,
		{ Shape = Enum.PartType.Ball, Transparency = 0.25 }
	)

	-- Thin score-threshold lines and bright team-colored scoring ends.
	local scoreX = Config.scoreLineX()
	for _, team in ipairs(Config.Teams) do
		local info = Theme.Team[team]
		local sgn = if team == "Blue" then -1 else 1
		makePart(
			markings,
			team .. "ScoreThreshold",
			Vector3.new(0.12, 0.06, halfW * 2 - 0.5),
			CFrame.new(sgn * scoreX, lineY, 0),
			C.White,
			{ Transparency = 0.55 }
		)
		makePart(
			markings,
			team .. "GoalGlow",
			Vector3.new(0.42, 0.07, halfW * 2 - 0.45),
			CFrame.new(sgn * (halfL - 0.08), lineY + 0.005, 0),
			info.Glow,
			{ Material = Enum.Material.Neon, Transparency = 0.18 }
		)
	end

	-- Tiny centre emblem so the middle of the pitch feels designed from above.
	for i = 0, 4 do
		local ang = -PI / 2 + (i - 2) * 0.42
		local dist = if i == 0 then 0.0 else 1.15
		local sx = if i == 0 then 0 else math.cos(ang) * dist
		local sz = if i == 0 then 0 else math.sin(ang) * dist
		makePart(
			markings,
			"CentrePaw",
			Vector3.new(if i == 0 then 0.85 else 0.35, 0.065, if i == 0 then 0.72 else 0.42),
			CFrame.new(sx, lineY + 0.002, sz + 0.35),
			C.White,
			{ Shape = Enum.PartType.Ball, Transparency = 0.5 }
		)
	end
end

-- ---------------------------------------------------------------- fence ----

local function buildFence(root: Instance, fences: Folder)
	local halfL = A.HalfLength
	local halfW = A.HalfWidth
	local fx = halfL + A.FenceOffsetX
	local fz = halfW + A.FenceOffsetZ
	local baseY = -0.34
	local postHeight = 3.05
	local postTop = baseY + postHeight

	local function addPost(x: number, z: number, scale: number)
		local w = 0.72 * scale
		makePart(
			fences,
			"FencePost",
			Vector3.new(w, postHeight * scale, w),
			CFrame.new(x, baseY + (postHeight * scale) / 2, z),
			C.WoodPost
		)
		makePart(
			fences,
			"FencePostCap",
			Vector3.new(w + 0.3, 0.22, w + 0.3),
			CFrame.new(x, baseY + postHeight * scale + 0.07, z),
			C.WoodCap
		)
		makePart(
			fences,
			"FencePostBand",
			Vector3.new(w + 0.1, 0.18, w + 0.1),
			CFrame.new(x, baseY + postHeight * scale * 0.62, z),
			C.WoodRailDark
		)
	end

	-- Plank rails at four heights with alternating warm wood tones.
	local railHeights = { 0.5, 1.22, 1.94, 2.62 }
	for i, h in ipairs(railHeights) do
		local color = if i == 4 then C.WoodCap else if i % 2 == 0 then C.WoodRail else C.WoodRailDark
		local w = if i == 4 then 0.4 else 0.36
		local y = baseY + h
		-- Long sides (constant Z)
		for _, z in ipairs({ -fz, fz }) do
			makePart(fences, "FenceRailLong", Vector3.new(fx * 2 + 0.12, 0.34, w), CFrame.new(0, y, z), color)
		end
		-- Short sides (constant X)
		for _, x in ipairs({ -fx, fx }) do
			makePart(fences, "FenceRailShort", Vector3.new(w, 0.34, fz * 2 + 0.12), CFrame.new(x, y, 0), color)
		end
	end

	-- Vertical pickets between the rails give the fence a hand-built look.
	local picketIndex = 0
	for x = -fx + 2.2, fx - 2.2, 2.2 do
		picketIndex += 1
		local color = if picketIndex % 3 == 0 then C.WoodRail else C.WoodPost
		for _, z in ipairs({ -fz, fz }) do
			makePart(fences, "FencePicket", Vector3.new(0.34, 2.15, 0.22), CFrame.new(x, baseY + 1.28, z), color)
		end
	end
	for z = -fz + 2.2, fz - 2.2, 2.2 do
		picketIndex += 1
		local color = if picketIndex % 3 == 0 then C.WoodRail else C.WoodPost
		for _, x in ipairs({ -fx, fx }) do
			makePart(fences, "FencePicket", Vector3.new(0.22, 2.15, 0.34), CFrame.new(x, baseY + 1.28, z), color)
		end
	end

	-- Posts along the long sides, skipping the corner positions handled below.
	for x = -fx + 5, fx - 5, 5 do
		addPost(x, -fz, 1)
		addPost(x, fz, 1)
	end
	-- Posts along the short sides.
	for z = -fz + 5, fz - 5, 5 do
		addPost(-fx, z, 1)
		addPost(fx, z, 1)
	end
	-- Chunky corner posts.
	for _, x in ipairs({ -fx, fx }) do
		for _, z in ipairs({ -fz, fz }) do
			addPost(x, z, 1.16)
			local cap = Instance.new("Part")
			cap.Name = "CornerFinial"
			cap.Anchored = true
			cap.CanCollide = false
			cap.CanTouch = false
			cap.CanQuery = false
			cap.CastShadow = false
			cap.Shape = Enum.PartType.Ball
			cap.Size = Vector3.new(0.62, 0.62, 0.62)
			cap.Color = C.WoodCap
			cap.Material = Enum.Material.SmoothPlastic
			cap.CFrame = CFrame.new(x, postTop + 0.46, z)
			cap.Parent = fences
		end
	end

	-- A warm inner trim line along the bottom of each fence inside the posts.
	for _, z in ipairs({ -fz, fz }) do
		makePart(fences, "FenceFootRail", Vector3.new(fx * 2 - 0.4, 0.18, 0.52), CFrame.new(0, baseY + 0.14, z), C.WoodRailDark)
	end
	for _, x in ipairs({ -fx, fx }) do
		makePart(fences, "FenceFootRail", Vector3.new(0.52, 0.18, fz * 2 - 0.4), CFrame.new(x, baseY + 0.14, 0), C.WoodRailDark)
	end
end

-- ---------------------------------------------------------------- goals ----

local function addPawOnGround(parent: Instance, x: number, y: number, z: number, color: Color3, scale: number, transparency: number)
	local s = scale
	-- Main pad.
	makePart(
		parent,
		"GoalPawPad",
		Vector3.new(1.0 * s, 0.06, 0.82 * s),
		CFrame.new(x, y, z),
		color,
		{ Shape = Enum.PartType.Ball, Transparency = transparency }
	)
	-- Four toes arranged in an arc above the pad (towards -Z).
	local toes = {
		{ dx = -0.52, dz = -0.44, rot = 0.45 },
		{ dx = -0.18, dz = -0.66, rot = 0.16 },
		{ dx = 0.18, dz = -0.66, rot = -0.16 },
		{ dx = 0.52, dz = -0.44, rot = -0.45 },
	}
	for _, t in ipairs(toes) do
		makePart(
			parent,
			"GoalPawToe",
			Vector3.new(0.3 * s, 0.06, 0.4 * s),
			CFrame.new(x + t.dx * s, y, z + t.dz * s) * CFrame.Angles(0, t.rot, 0),
			color,
			{ Shape = Enum.PartType.Ball, Transparency = transparency }
		)
	end
end

local function buildGoals(root: Instance, goals: Folder)
	local halfL = A.HalfLength
	local baseY = -0.42
	for _, team in ipairs(Config.Teams) do
		local info = Theme.Team[team]
		local sgn = if team == "Blue" then -1 else 1
		local gx = sgn * (halfL + 1.25)
		local teamFolder = newFolder(goals, team .. "Goal")

		-- Coloured goal-mouth pad sitting just behind the scoring line.
		makePart(teamFolder, "GoalPad", Vector3.new(1.85, 0.1, 9.7), CFrame.new(gx, baseY + 0.14, 0), info.Main, { Transparency = 0.28 })
		makePart(teamFolder, "GoalPadInner", Vector3.new(1.25, 0.1, 8.9), CFrame.new(gx, baseY + 0.17, 0), info.Dark, { Transparency = 0.1 })
		-- Paw emblem.
		addPawOnGround(teamFolder, gx, baseY + 0.25, 0.35, C.White, 1.05, 0.05)

		-- Flat floor frame.
		for _, z in ipairs({ -4.82, 4.82 }) do
			makePart(teamFolder, "GoalFloorSide", Vector3.new(1.95, 0.12, 0.22), CFrame.new(gx, baseY + 0.25, z), info.Light)
		end
		makePart(teamFolder, "GoalFloorBack", Vector3.new(0.22, 0.12, 9.86), CFrame.new(gx + sgn * 0.93, baseY + 0.25, 0), info.Light)

		-- Uprights and crossbar (match the chunky style of the fence).
		for _, z in ipairs({ -4.82, 4.82 }) do
			makePart(teamFolder, "GoalPost", Vector3.new(0.5, 3.35, 0.5), CFrame.new(gx, baseY + 1.68, z), info.Main)
			makePart(teamFolder, "GoalPostBase", Vector3.new(0.72, 0.26, 0.72), CFrame.new(gx, baseY + 0.2, z), info.Dark)
			makePart(teamFolder, "GoalPostGlow", Vector3.new(0.22, 0.28, 0.54), CFrame.new(gx, baseY + 3.48, z), info.Glow, { Material = Enum.Material.Neon })
		end
		makePart(teamFolder, "GoalCrossbar", Vector3.new(0.5, 0.5, 10.14), CFrame.new(gx, baseY + 3.27, 0), info.Main)
		makePart(teamFolder, "GoalCrossbarShine", Vector3.new(0.52, 0.16, 6.8), CFrame.new(gx, baseY + 3.46, 0), info.Light)
		-- Hanging net ribs (short horizontal bars visible from above).
		for z = -3.2, 3.2, 1.6 do
			makePart(teamFolder, "GoalNetRib", Vector3.new(1.5, 0.12, 0.12), CFrame.new(gx + sgn * 0.1, baseY + 0.25, z), C.White, { Transparency = 0.55 })
		end
	end
end

-- --------------------------------------------------------------- garden ----

local function buildPaths(decor: Folder)
	local halfL = A.HalfLength
	local halfW = A.HalfWidth
	local fx = halfL + A.FenceOffsetX
	local fz = halfW + A.FenceOffsetZ
	local pathY = -0.42
	local bandW = 1.6
	local centerZ = fz + 0.42 + bandW / 2 -- immediately outside the long fence
	local centerX = fx + 0.42 + bandW / 2 -- immediately outside the short fence
	local tileLen = 1.92

	-- Long sides: strips running left-right.
	local idx = 0
	for x = -math.floor(centerX), math.floor(centerX), 2 do
		for _, sgn in ipairs({ -1, 1 }) do
			local color = if (idx % 2) == 0 then C.PathA else C.PathB
			makePart(
				decor,
				"PathTile",
				Vector3.new(tileLen, 0.16, bandW),
				CFrame.new(x, pathY, sgn * centerZ),
				color
			)
		end
		idx += 1
	end
	-- Short sides: strips running top-bottom.
	idx = 0
	for z = -math.floor(centerZ), math.floor(centerZ), 2 do
		for _, sgn in ipairs({ -1, 1 }) do
			local color = if (idx % 2) == 0 then C.PathB else C.PathA
			makePart(
				decor,
				"PathTileSide",
				Vector3.new(bandW, 0.16, tileLen),
				CFrame.new(sgn * centerX, pathY, z),
				color
			)
		end
		idx += 1
	end
	-- Corner squares.
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			makePart(
				decor,
				"PathCorner",
				Vector3.new(bandW, 0.16, bandW),
				CFrame.new(sx * centerX, pathY, sz * centerZ),
				C.PathA
			)
			makePart(
				decor,
				"PathCornerInlay",
				Vector3.new(0.62, 0.165, 0.62),
				CFrame.new(sx * centerX, pathY + 0.006, sz * centerZ),
				C.PathEdge
			)
		end
	end
end

addTree = function(parent: Instance, x: number, z: number, kind: string, scale: number, variant: number)
	local pal = if kind == "cherry" then CHERRY else GREENS
	local baseY = -0.5
	local trunkH = 4.15 * scale
	local trunkX = x
	local trunkZ = z

	-- Soft patchy ground shadow.
	makePart(
		parent,
		"TreeShadow",
		Vector3.new(6.4 * scale, 0.06, 5.9 * scale),
		CFrame.new(x + 0.35 * scale, baseY + 0.09, z + 0.35 * scale),
		C.Shadow,
		{ Shape = Enum.PartType.Ball, Transparency = 0.58 }
	)

	-- Trunk (cylinder rotated to stand vertically).
	makePart(
		parent,
		"TreeTrunk",
		Vector3.new(trunkH, 0.95 * scale, 0.95 * scale),
		CFrame.new(trunkX, baseY + trunkH / 2, trunkZ) * CFrame.Angles(0, 0, RAD(90)),
		C.Trunk,
		{ Shape = Enum.PartType.Cylinder }
	)
	makePart(
		parent,
		"TreeTrunkBase",
		Vector3.new(0.7 * scale, 1.25 * scale, 1.25 * scale),
		CFrame.new(trunkX, baseY + 0.35 * scale, trunkZ) * CFrame.Angles(0, 0, RAD(90)),
		C.TrunkDark,
		{ Shape = Enum.PartType.Cylinder }
	)

	local canopyY = baseY + trunkH + 1.25 * scale
	-- Main canopy mass.
	makePart(
		parent,
		"TreeCanopyCore",
		Vector3.new(5.15 * scale, 3.55 * scale, 5.15 * scale),
		CFrame.new(x, canopyY, z),
		pal.deep,
		{ Shape = Enum.PartType.Ball }
	)

	-- Three or four chunky lobes arranged around the core; variant rotates them.
	local lobeCount = 4
	for i = 0, lobeCount - 1 do
		local ang = (i / lobeCount) * 2 * PI + variant * 0.6
		local off = 1.55 * scale
		local lx = x + math.cos(ang) * off
		local lz = z + math.sin(ang) * off
		local ly = canopyY + ((i % 2 == 0) and 0.2 or -0.1) * scale
		local color = if i % 2 == 0 then pal.mid else pal.light
		makePart(
			parent,
			"TreeCanopyLobe",
			Vector3.new(3.25 * scale, 2.75 * scale, 3.25 * scale),
			CFrame.new(lx, ly, lz),
			color,
			{ Shape = Enum.PartType.Ball }
		)
	end

	-- Bright top cluster / blossom highlight.
	makePart(
		parent,
		"TreeCanopyHighlight",
		Vector3.new(2.45 * scale, 1.85 * scale, 2.45 * scale),
		CFrame.new(x - 0.45 * scale, canopyY + 1.02 * scale, z - 0.4 * scale),
		pal.shine,
		{ Shape = Enum.PartType.Ball }
	)

	-- Chunky square leaf pixels break up the round silhouette into something
	-- that reads as pixel art from the overhead camera.
	for i = 0, 3 do
		local ang = (i / 4) * 2 * PI + variant * 0.8
		makePart(
			parent,
			"CanopyPixel",
			Vector3.new(1.45 * scale, 0.95 * scale, 1.45 * scale),
			CFrame.new(x + math.cos(ang) * 2.45 * scale, canopyY + (if i % 2 == 0 then 0.72 else 0.35) * scale, z + math.sin(ang) * 2.45 * scale),
			if i % 2 == 0 then pal.mid else pal.light,
			{ Shape = Enum.PartType.Block }
		)
	end

	if kind == "cherry" then
		-- Pale petal clumps on top.
		local dots = {
			{ 0.8, -0.9 },
			{ -1.05, 0.55 },
			{ 1.15, 0.75 },
			{ 0.15, 0.2 },
		}
		for _, d in ipairs(dots) do
			makePart(
				parent,
				"BlossomClump",
				Vector3.new(0.72 * scale, 0.56 * scale, 0.72 * scale),
				CFrame.new(x + d[1] * scale, canopyY + 1.92 * scale, z + d[2] * scale),
				Color3.fromRGB(255, 223, 240),
				{ Shape = Enum.PartType.Ball }
			)
		end
		-- Fallen petals around the trunk.
		for i = 1, 3 do
			local ang = variant * 1.7 + i * 2.1
			makePart(
				parent,
				"PetalPatch",
				Vector3.new(1.15 * scale, 0.045, 0.85 * scale),
				CFrame.new(x + math.cos(ang) * 2.4 * scale, baseY + 0.1, z + math.sin(ang) * 2.4 * scale) * CFrame.Angles(0, ang, 0),
				Color3.fromRGB(255, 196, 222),
				{ Shape = Enum.PartType.Ball, Transparency = 0.25 }
			)
		end
	end
end

addBush = function(parent: Instance, x: number, z: number, scale: number, flowering: boolean)
	local baseY = -0.32
	makePart(
		parent,
		"BushShadow",
		Vector3.new(3.1 * scale, 0.05, 2.8 * scale),
		CFrame.new(x + 0.15, -0.42, z + 0.15),
		C.Shadow,
		{ Shape = Enum.PartType.Ball, Transparency = 0.6 }
	)
	makePart(
		parent,
		"BushCore",
		Vector3.new(2.5 * scale, 1.65 * scale, 2.5 * scale),
		CFrame.new(x, baseY + 0.65 * scale, z),
		GREENS.deep,
		{ Shape = Enum.PartType.Ball }
	)
	makePart(
		parent,
		"BushLobeA",
		Vector3.new(1.8 * scale, 1.42 * scale, 1.8 * scale),
		CFrame.new(x - 0.62 * scale, baseY + 0.92 * scale, z - 0.32 * scale),
		GREENS.mid,
		{ Shape = Enum.PartType.Ball }
	)
	makePart(
		parent,
		"BushLobeB",
		Vector3.new(1.55 * scale, 1.25 * scale, 1.55 * scale),
		CFrame.new(x + 0.72 * scale, baseY + 0.84 * scale, z + 0.32 * scale),
		GREENS.light,
		{ Shape = Enum.PartType.Ball }
	)
	if flowering then
		local dotColor = if (math.floor(x * 3 + z * 5) % 2) == 0 then Theme.Colors.PinkLight else Color3.fromRGB(255, 255, 255)
		for i = -1, 1 do
			makePart(
				parent,
				"BushBlossom",
				Vector3.new(0.46 * scale, 0.3 * scale, 0.46 * scale),
				CFrame.new(x + i * 0.6 * scale, baseY + 1.52 * scale, z + (i % 2) * 0.45 * scale),
				dotColor,
				{ Shape = Enum.PartType.Ball }
			)
		end
	end
end

local function buildGarden(decor: Folder)
	buildPaths(decor)

	local trees = newFolder(decor, "Trees")
	local bushes = newFolder(decor, "Bushes")
	local flowers = newFolder(decor, "Flowers")

	local halfL = A.HalfLength
	local halfW = A.HalfWidth
	local fx = halfL + A.FenceOffsetX
	local fz = halfW + A.FenceOffsetZ

	-- Flower tufts on the shoulder strip between the pitch and the fence, so
	-- the field edge feels planted instead of bare.
	local edgeColors = {
		Color3.fromRGB(255, 252, 242),
		Color3.fromRGB(255, 213, 84),
		Color3.fromRGB(255, 152, 197),
		Color3.fromRGB(167, 183, 255),
	}
	local edgeRng = newRng(2027)
	local function tuft(px: number, pz: number)
		local base = edgeColors[(math.floor(edgeRng() * #edgeColors) + 1)]
		for i = 1, 2 do
			makePart(
				flowers,
				"EdgeFlower",
				Vector3.new(0.3, 0.09, 0.3),
				CFrame.new(px + (edgeRng() - 0.5) * 0.55, -0.245, pz + (edgeRng() - 0.5) * 0.55),
				if i == 1 then C.FlowerYellow else base,
				{ Shape = Enum.PartType.Ball }
			)
		end
		makePart(
			flowers,
			"EdgeGrassTuft",
			Vector3.new(0.16, 0.2, 0.16),
			CFrame.new(px, -0.22, pz),
			GREENS.light,
			{ Shape = Enum.PartType.Block }
		)
	end
	for _ = 1, 28 do
		local along = -halfL + 4 + edgeRng() * (halfL * 2 - 8)
		tuft(along, (if edgeRng() > 0.5 then 1 else -1) * (halfW + 0.7 + edgeRng() * 1.2))
	end
	for _ = 1, 16 do
		local along = -halfW + 4 + edgeRng() * (halfW * 2 - 8)
		tuft((if edgeRng() > 0.5 then 1 else -1) * (halfL + 0.8 + edgeRng() * 1.1), along)
	end

	local rng = newRng(7331)
	local treeIndex = 0

	-- Primary tree line framing the pitch, just beyond the fence.
	for x = -halfL - 5, halfL + 5, 13.5 do
		treeIndex += 1
		addTree(trees, x + (rng() - 0.5) * 1.6, fz + 4.6 + (rng() - 0.5) * 1.4, if treeIndex % 3 == 0 then "green" else "cherry", 0.96 + rng() * 0.12, treeIndex)
		addTree(trees, x + (rng() - 0.5) * 1.6, -(fz + 4.6) + (rng() - 0.5) * 1.4, if treeIndex % 3 == 0 then "cherry" else "green", 0.96 + rng() * 0.12, treeIndex + 3)
	end
	-- Side trees along the touchlines.
	for z = -halfW + 2, halfW - 2, 12 do
		treeIndex += 1
		addTree(trees, fx + 6.2, z + (rng() - 0.5) * 1.4, if treeIndex % 2 == 0 then "cherry" else "green", 0.94 + rng() * 0.12, treeIndex)
		treeIndex += 1
		addTree(trees, -(fx + 6.2), z + (rng() - 0.5) * 1.4, if treeIndex % 2 == 0 then "green" else "cherry", 0.94 + rng() * 0.12, treeIndex)
	end
	-- Outer garden rows fill wide screens, and keep tall/portrait screens lush.
	for _, extra in ipairs({ 14.5, 26.5, 40.5 }) do
		for x = -halfL - 12, halfL + 12, 13 do
			treeIndex += 1
			local kind = if treeIndex % 2 == 0 then "cherry" else "green"
			addTree(trees, x + (rng() - 0.5) * 2.0, fz + extra + (rng() - 0.5) * 2.2, kind, 0.92 + rng() * 0.22, treeIndex)
			addTree(trees, x + (rng() - 0.5) * 2.0, -(fz + extra) + (rng() - 0.5) * 2.2, kind, 0.92 + rng() * 0.22, treeIndex + 5)
		end
	end
	-- Extra flank trees for ultrawide monitors.
	for _, sgn in ipairs({ -1, 1 }) do
		for z = -halfW + 2, halfW - 2, 14 do
			treeIndex += 1
			addTree(trees, sgn * (fx + 11) + (rng() - 0.5) * 1.6, z + (rng() - 0.5) * 1.8, if treeIndex % 2 == 0 then "green" else "cherry", 0.9 + rng() * 0.18, treeIndex)
		end
	end

	-- Bushes between the path and the tree line.
	local bushIndex = 0
	for x = -halfL + 2, halfL - 2, 11 do
		bushIndex += 1
		addBush(bushes, x + (rng() - 0.5) * 2, fz + 3.4 + (rng() - 0.5) * 0.8, 0.8 + rng() * 0.18, bushIndex % 2 == 0)
		addBush(bushes, x + (rng() - 0.5) * 2, -(fz + 3.4) + (rng() - 0.5) * 0.8, 0.8 + rng() * 0.18, bushIndex % 2 == 1)
	end
	for z = -halfW + 3, halfW - 3, 13 do
		bushIndex += 1
		addBush(bushes, fx + 3.6, z, 0.8 + rng() * 0.14, bushIndex % 2 == 0)
		addBush(bushes, -(fx + 3.6), z, 0.8 + rng() * 0.14, bushIndex % 2 == 1)
	end

	-- Flower clusters scattered on the outer lawn (not on paths).
	local flowerColors = {
		Color3.fromRGB(255, 252, 242),
		Color3.fromRGB(255, 213, 84),
		Color3.fromRGB(255, 152, 197),
		Color3.fromRGB(167, 183, 255),
	}
	local flowerRng = newRng(424242)
	for i = 1, 56 do
		local x: number
		local z: number
		if i % 2 == 0 then
			x = -fx - 2 + flowerRng() * (fx * 2 + 4)
			local zMag = fz + 3.0 + flowerRng() * 7.0
			z = if flowerRng() > 0.5 then zMag else -zMag
		else
			z = -fz + flowerRng() * (fz * 2)
			local xMag = fx + 3.0 + flowerRng() * 6.0
			x = if flowerRng() > 0.5 then xMag else -xMag
		end
		local baseColor = flowerColors[(i % #flowerColors) + 1]
		local count = 2 + (i % 3)
		for j = 1, count do
			local px = x + (flowerRng() - 0.5) * 1.5
			local pz = z + (flowerRng() - 0.5) * 1.3
			makePart(
				flowers,
				"FlowerPetal",
				Vector3.new(0.36, 0.1, 0.36),
				CFrame.new(px, -0.41, pz),
				if j == 1 then C.FlowerYellow else baseColor,
				{ Shape = Enum.PartType.Ball }
			)
		end
	end

	-- Stepping stones around the outside edge add small warm accents.
	local stoneRng = newRng(9090)
	for _, corner in ipairs({
		{ -1, 1 },
		{ 1, 1 },
		{ -1, -1 },
		{ 1, -1 },
	}) do
		for i = 1, 5 do
			local sx = corner[1] * (fx + 1.8 + stoneRng() * 6.5)
			local sz = corner[2] * (fz + 1.8 + stoneRng() * 5.5)
			makePart(
				decor,
				"SteppingStone",
				Vector3.new(1.5 + stoneRng() * 0.5, 0.12, 1.35 + stoneRng() * 0.4),
				CFrame.new(sx, -0.41, sz) * CFrame.Angles(0, stoneRng() * PI, 0),
				if i % 2 == 0 then C.PathA else C.PathEdge,
				{ Shape = Enum.PartType.Ball, Transparency = 0.08 }
			)
		end
	end
end

-- ---------------------------------------------------------------- public ----

function ArenaBuilder.build(): { Root: Model, Folders: { [string]: Instance } }
	local existing = workspace:FindFirstChild("BallHuntArena")
	if existing then
		existing:Destroy()
	end

	configureLighting()

	local root = Instance.new("Model")
	root.Name = "BallHuntArena"

	local folders: { [string]: Instance } = {}
	for _, name in ipairs({ "Field", "Markings", "Fences", "Goals", "Decor", "Cats", "Ball" }) do
		folders[name] = newFolder(root, name)
	end

	-- Outer lawn (kept generously large for portrait and ultrawide framing).
	makePart(
		folders.Decor,
		"OuterLawn",
		Vector3.new(320, 0.8, 240),
		CFrame.new(0, -0.9, 0),
		C.OuterGrass
	)
	-- Soft meadow patches for visual variety in tall views.
	local patchRng = newRng(5150)
	for i = 1, 18 do
		local px = -82 + patchRng() * 164
		local pz = -68 + patchRng() * 136
		if math.abs(px) > 46 and math.abs(pz) > 28 then
			makePart(
				folders.Decor,
				"LawnPatch",
				Vector3.new(8 + patchRng() * 10, 0.05, 5 + patchRng() * 8),
				CFrame.new(px, -0.505, pz) * CFrame.Angles(0, patchRng() * PI, 0),
				C.OuterGrassPatch,
				{ Shape = Enum.PartType.Ball }
			)
		end
	end

	buildPitch(root, folders.Field, folders.Markings)
	buildFence(root, folders.Fences)
	buildGoals(root, folders.Goals)
	buildGarden(folders.Decor)

	root.Parent = workspace
	return { Root = root, Folders = folders }
end

return ArenaBuilder
