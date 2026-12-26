-- Spec: pure Config sanity and static Theme grid checks.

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

test("Arena is a 160 x 96 stud pitch split into 20 x 12 tiles of 8", function(t)
	t.equal(Config.Arena.HalfLength * 2, 160)
	t.equal(Config.Arena.HalfWidth * 2, 96)
	t.equal(Config.Arena.TileSize, 8)
	t.equal((Config.Arena.HalfLength * 2) / Config.Arena.TileSize, 20)
	t.equal((Config.Arena.HalfWidth * 2) / Config.Arena.TileSize, 12)
	t.equal(Config.Arena.Origin.z, 1600, "stadium zone sits away from the lobby")
end)

test("Teams can field 1 to 5 cats each; modes list 1v1 to 5v5", function(t)
	t.equal(Config.Match.MinTeamSize, 1)
	t.equal(Config.Match.MaxTeamSize, 5)
	t.ok(Config.Match.TeamSize >= 1 and Config.Match.TeamSize <= 5, "default TeamSize outside 1..5")
	t.ok(#Config.Formation >= 5, "formation must define five slots")
	t.equal(#Config.Matchmaking.Modes, 5)
	for i = 1, 5 do
		t.equal(Config.Matchmaking.Modes[i], i)
	end
end)

test("Score line is reachable inside the player movement bounds", function(t)
	local scoreX = Config.scoreLineX()
	t.near(scoreX, 78.8, 1e-9)
	t.near(Config.maxX(), 79, 1e-9)
	t.near(Config.maxZ(), 46.8, 1e-9)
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

test("Third-person camera config is sane and kick tunables are positive", function(t)
	local cam = Config.Camera
	t.ok(cam.FieldOfView > 30 and cam.FieldOfView < 100)
	for _, zone in ipairs({ "Match", "Lobby", "Hall" }) do
		local z = cam[zone]
		t.ok(z.Distance > 0, zone .. " distance > 0")
		t.ok(z.Height > 0, zone .. " height > 0")
		t.ok(z.PitchDegrees > 0 and z.PitchDegrees < 80, zone .. " pitch readable")
		t.ok(z.FollowLerp > 0, zone .. " follow lerp > 0")
	end
	local m = cam.Match
	t.ok(m.MinPitchDegrees < m.PitchDegrees and m.PitchDegrees < m.MaxPitchDegrees)
	t.ok(cam.Lobby.MinPitchDegrees < cam.Lobby.PitchDegrees and cam.Lobby.PitchDegrees < cam.Lobby.MaxPitchDegrees)
	t.ok(cam.Menu.Position.z > cam.Menu.LookAt.z, "menu camera looks toward the plaza")
	local b = Config.Ball
	t.ok(b.KickSpeed > b.PassSpeed, "kick travels faster than a pass")
	t.ok(b.KickCooldownSeconds > 0 and b.KickFlightSeconds > 0 and b.KickDrag > 0 and b.KickPickupBlockSeconds >= 0)
end)

test("Lobby, hall and matchmaking defaults are coherent", function(t)
	t.ok(Config.Lobby.Spawn.z > Config.Lobby.Portal.TriggerZ, "lobby spawn is in front of the portal")
	t.ok(Config.Lobby.Portal.TriggerZ > Config.Lobby.Bounds.MinZ, "portal trigger is reachable inside the plaza")
	t.ok(Config.Hall.Origin.z ~= Config.Arena.Origin.z and Config.Hall.Origin.z ~= Config.Lobby.Portal.z)
	t.ok(Config.Matchmaking.BotFillDelaySeconds > 0)
	t.ok(#Config.Matchmaking.BotNames >= 5)
	t.equal(Config.Matchmaking.BotSuffix, " [BOT]")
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
	t.ok(m.CountdownSeconds >= 0 and m.GoalCelebrationSeconds >= 0 and m.MatchOverSeconds >= 0)
	t.equal(m.KickoffResetSeconds, 3, "kickoff reset countdown is 3 seconds")
	t.ok(m.KickoffProtectRadius > 0, "protected centre radius must be positive")
	t.ok(#Config.FormationReset >= m.MaxTeamSize, "reset formation has a spot for every slot")
	t.ok(b.PassFlightSeconds > 0 and b.PassSpeed > 0)
	t.ok(b.StealRadius > 0 and b.StealGraceSeconds >= 0)
	t.ok(b.CatchRadius > 0 and b.InterceptRadius > 0 and b.LoosePickupRadius > 0)
	t.ok(b.PassCooldownSeconds > 0)
	t.ok(m.InitialKickoffTeam == "Blue" or m.InitialKickoffTeam == "Red")
end)

return suite
