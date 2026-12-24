-- Spec: pure Config sanity, camera fit math and static Theme grid checks.

local fs = require("@lune/fs")
local Config = require("../src/shared/Config")

local suite = { name = "Config, camera and theme", tests = {} }

local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

test("Config.validate reports no problems", function(t)
	local problems = Config.validate()
	t.equal(#problems, 0, "unexpected config problems: " .. table.concat(problems, "; "))
end)

test("Arena is a 90 x 55 stud pitch split into 18 x 11 tiles of 5", function(t)
	t.equal(Config.Arena.HalfLength * 2, 90)
	t.equal(Config.Arena.HalfWidth * 2, 55)
	t.equal(Config.Arena.TileSize, 5)
	t.equal((Config.Arena.HalfLength * 2) / Config.Arena.TileSize, 18)
	t.equal((Config.Arena.HalfWidth * 2) / Config.Arena.TileSize, 11)
end)

test("Teams can field 3 to 5 cats each", function(t)
	t.equal(Config.Match.MinTeamSize, 3)
	t.equal(Config.Match.MaxTeamSize, 5)
	t.ok(Config.Match.TeamSize >= 3 and Config.Match.TeamSize <= 5, "default TeamSize outside 3..5")
	t.ok(#Config.Formation >= 5, "formation must define five slots")
end)

test("Score line is reachable inside the player movement bounds", function(t)
	local scoreX = Config.scoreLineX()
	t.equal(scoreX, 44.2)
	t.equal(Config.maxX(), 44.35)
	t.equal(Config.maxZ(), 26.75)
	t.ok(scoreX <= Config.maxX(), "cats cannot reach the scoring line")
	t.ok(Config.Arena.ScoreLineInset > Config.Arena.BoundsInsetX, "the goal line is inside the reachable area")
	t.ok(Config.Arena.ScoreLineInset < Config.Arena.HalfLength, "the goal line is inside the pitch")
	t.ok(Config.maxX() - scoreX < Config.Ball.HoldDistance, "crossing margin stays small")
end)

test("Direction helpers agree: Blue attacks +X, Red attacks -X", function(t)
	t.equal(Config.attackDirection("Blue"), 1)
	t.equal(Config.attackDirection("Red"), -1)
	t.equal(Config.otherTeam("Blue"), "Red")
	t.equal(Config.otherTeam("Red"), "Blue")
end)

test("Fixed camera fits 16:9, 21:9, 4:3 and 9:16 viewports within limits", function(t)
	local cam = Config.Camera
	local tanHalf = math.tan(math.rad(cam.FieldOfView * 0.5))
	local tilt = math.rad(cam.TiltDegrees or 0)
	local sinT, cosT = math.sin(tilt), math.cos(tilt)
	local aspects = { 16 / 9, 21 / 9, 4 / 3, 9 / 16 }
	for _, aspect in ipairs(aspects) do
		local farShift = sinT * cam.HalfExtentZ
		local heightForZ = (cam.HalfExtentZ * cosT) / tanHalf + farShift
		local heightForX = cam.HalfExtentX / (aspect * tanHalf) + farShift
		local height = math.clamp(math.max(heightForZ, heightForX), cam.MinHeight, cam.MaxHeight)
		local farDepth = height - farShift
		local halfVisW = farDepth * tanHalf * aspect
		local halfVisH = farDepth * tanHalf
		t.ok(halfVisW >= cam.HalfExtentX - 1e-6, string.format("aspect %.3f too narrow", aspect))
		t.ok(halfVisH >= cam.HalfExtentZ * cosT - 1e-6, string.format("aspect %.3f too short", aspect))
		t.ok(height >= cam.MinHeight and height <= cam.MaxHeight)
	end
	-- The visible half-width/height must cover fence, path and tree line.
	t.ok(cam.HalfExtentX >= Config.Arena.HalfLength + Config.Arena.FenceOffsetX + 4, "camera too narrow for side garden")
	t.ok(cam.HalfExtentZ >= Config.Arena.HalfWidth + Config.Arena.FenceOffsetZ + 5, "camera too short for top/bottom garden")
	t.ok(cam.TiltDegrees >= 0 and cam.TiltDegrees < 45, "camera tilt must stay in a readable range")
end)

test("Theme cat grids: 21 x 23 rows, valid keys, both palettes define every key", function(t)
	local source = fs.readFile("src/shared/Theme.luau")
	local rowsBlock = string.match(source, "Theme%.CatRows = {(.-)\n}")
	t.ok(rowsBlock ~= nil, "CatRows block not found")
	local rows = {}
	for line in string.gmatch(rowsBlock, '"([^"]+)"') do
		table.insert(rows, line)
	end
	t.equal(#rows, 21, "expected 21 cat rows")
	local keysUsed = {}
	for i, row in ipairs(rows) do
		t.equal(#row, 23, "row " .. tostring(i) .. " must be 23 columns")
		for ch in string.gmatch(row, ".") do
			t.ok(string.find(".ofwshcpk", ch, 1, true), "unexpected grid char '" .. ch .. "'")
			if ch ~= "." then
				keysUsed[ch] = true
			end
		end
	end
	-- Both palettes must map every used key to a Color3.
	local paletteSection = string.match(source, "Theme%.CatPalettes = {(.*)}%s*return Theme")
	t.ok(paletteSection ~= nil, "CatPalettes block not found")
	for _, team in ipairs({ "Blue", "Red" }) do
		local teamBlock = string.match(paletteSection, team .. " = {(.-)}")
		t.ok(teamBlock ~= nil, "missing palette for " .. team)
		for key in pairs(keysUsed) do
			local pattern = "[%s\n\t]" .. key .. " = Color3%.fromRGB%("
			t.ok(string.find(teamBlock, pattern) ~= nil, team .. " palette missing key " .. key)
		end
	end
	t.equal(Config.Runtime.StateSyncHz, 20)
	t.ok(Config.Runtime.MaxFrameDt > 0 and Config.Runtime.MaxFrameDt <= 0.25)
end)

test("Provisional rules are centralised and within sane ranges", function(t)
	local m = Config.Match
	local b = Config.Ball
	t.ok(m.DurationSeconds > 0 and m.ScoreLimit >= 1)
	t.ok(m.CountdownSeconds >= 0 and m.GoalPauseSeconds >= 0 and m.MatchOverSeconds >= 0)
	t.ok(b.PassFlightSeconds > 0 and b.PassSpeed > 0)
	t.ok(b.StealRadius > 0 and b.StealGraceSeconds >= 0)
	t.ok(b.CatchRadius > 0 and b.InterceptRadius > 0 and b.LoosePickupRadius > 0)
	t.ok(b.PassCooldownSeconds > 0)
	t.ok(m.InitialKickoffTeam == "Blue" or m.InitialKickoffTeam == "Red")
end)

return suite
