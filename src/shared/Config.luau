--!strict
-- BALL HUNT — central, pure-Luau configuration.
-- This module uses no Roblox APIs so it can be required by Lune tests.
--
-- IMPORTANT: values under `Match`, `Bots` and the out-of-bounds settings are
-- PROVISIONAL defaults for items the brief left open. See DECISIONS.md.
-- They are intentionally grouped here so the owner can approve/change them in
-- one place.

local Config = {}

Config.Version = "0.1.0"

Config.Teams = { "Blue", "Red" }

Config.Arena = {
	-- Spacious pitch per the reference art: 90 x 55 studs (18 x 11 tiles).
	HalfLength = 45, -- playable X: -45 (Blue goal) .. +45 (Red goal)
	HalfWidth = 27.5, -- playable Z: -27.5 .. +27.5
	TileSize = 5, -- 18 x 11 checkerboard tiles
	ScoreLineInset = 0.8, -- goal line sits 0.8 studs inside each end
	BoundsInsetX = 0.65, -- cat centers cannot pass this inset (out-of-bounds = clamp)
	BoundsInsetZ = 0.75,
	FenceOffsetX = 2.8, -- fence sits outside the pitch
	FenceOffsetZ = 2.6,
}

Config.Camera = {
	FieldOfView = 38, -- narrow vertical FOV gives an almost orthographic 2D look
	-- A small tilt away from straight-down gives the fence, trees and cats
	-- visible height like the reference art while keeping the pitch readable.
	-- 0 = the original flat top-down view. Verified in Studio at 12.
	TiltDegrees = 12,
	HalfExtentX = 54.2, -- minimum half-width that must stay visible
	HalfExtentZ = 36.2, -- minimum half-height that must stay visible
	MinHeight = 45, -- camera distance from the pitch centre
	MaxHeight = 420,
}

-- PROVISIONAL (O-15): the ball carrier is slightly FASTER than a chaser.
-- Steals are decided by touch, so if chasers were faster a single defender
-- could follow any carrier and tackle on every grace expiry, making
-- possession an endless loop. Carrying is therefore a small speed boost:
-- defenders must get in front (or cut the passing lane), not just trail.
Config.Movement = {
	HumanSpeed = 17.5,
	HumanCarrierSpeed = 18.7,
	BotSpeed = 19.0,
	BotCarrierSpeed = 16.9,
	Acceleration = 0, -- 0 = instant, snappy arcade movement; >0 eases toward input
	FacingDeadzone = 0.05,
}

Config.Ball = {
	HoldDistance = 1.25,
	PassSpeed = 44,
	PassCooldownSeconds = 0.35,
	PassFlightSeconds = 2.4,
	PassLeadSeconds = 0.22,
	MaxPassLead = 4.2,
	MinPassDistance = 0.8,
	CatchRadius = 1.55,
	AssistCatchRadius = 1.2,
	InterceptRadius = 1.5,
	StealRadius = 1.6,
	StealGraceSeconds = 0.65,
	-- PROVISIONAL (O-14): the cat that just lost the ball cannot steal it
	-- straight back for this long, so a clean tackle is not undone by a
	-- 0.65s ping-pong loop and the new carrier has a real chance to run/pass.
	StealBackBlockSeconds = 1.1,
	InitialStealGrace = 0.2,
	LoosePickupRadius = 1.45,
	PickupBlockSeconds = 0.35,
	BounceDamping = 0.55,
	LooseDrag = 3.2,
	LooseStopSpeed = 0.6,
	PassAimMinDot = -0.35, -- candidates behind this aim cone are only fallback options
	MaxPassRange = 55,
}

Config.Match = {
	-- Team size is the number of cats per team at full strength. The rules and
	-- formation support any value from MinTeamSize through MaxTeamSize.
	TeamSize = 3,
	MinTeamSize = 3,
	MaxTeamSize = 5,

	-- PROVISIONAL (O-01): 2:00 regulation clock.
	DurationSeconds = 120,
	-- PROVISIONAL (O-02): first to 3, else leader at full time, else Draw.
	ScoreLimit = 3,
	DrawOnTie = true,

	-- PROVISIONAL (O-10): short, readable pauses.
	CountdownSeconds = 3,
	GoalPauseSeconds = 2,
	MatchOverSeconds = 6,

	-- PROVISIONAL (O-08): Blue starts; conceding team restarts; alternate each match.
	InitialKickoffTeam = "Blue",
	AlternateKickoff = true,
}

Config.Bots = {
	-- PROVISIONAL (O-03 / O-11): bots fill teams so solo and small servers are playable.
	Enabled = true,
	PassPressureDistance = 5.3,
	PassMinAhead = 2.0,
	PassReceiverClearance = 3.2,
	SupportLead = 9.0,
	LaneZ = { -12, 12, -6, 6, 0 },
	ReactionJitter = 0,
	-- PROVISIONAL (O-15): a bot chasing a held ball runs at ChaseSpeedScale
	-- of full speed, so it jockeys and cuts lanes instead of out-running the
	-- carrier from behind. Support runners (full speed) can still get ahead.
	ChaseSpeedScale = 0.85,
	-- A chaser sprints at this scale once the carrier has crossed into the
	-- chaser's own half (a real threat on goal); faster than a carrier, so a
	-- breakaway can be run down, while midfield jockeying stays at ChaseSpeedScale.
	UrgentChaseSpeedScale = 0.99,
	DodgeLookahead = 11.0,
	DodgeLaneWidth = 4.5,
	DodgeSideStep = 5.5,
}

-- Kickoff / formation layout, expressed for a team attacking toward +X and
-- mirrored in X for Red. Index is the team slot (1..5). Slot 1 is the kickoff
-- carrier; slot 2 starts as a forward ahead of the ball, the rest cover behind.
Config.Formation = {
	{ x = 2.5, z = 0 }, -- slot 1: kickoff taker (Blue -2.5 / Red +2.5)
	{ x = -5, z = -8 }, -- slot 2: advanced forward (Blue +5 / Red -5)
	{ x = 14, z = 8 }, -- slot 3: deep cover
	{ x = -14, z = 10 }, -- slot 4: wide outlet
	{ x = 9, z = -4 }, -- slot 5: central link
}

-- Runtime/visual limits
Config.Runtime = {
	MaxFrameDt = 0.1,
	StateSyncHz = 20,
	InputSendHz = 30,
	MaxSnapshotEvents = 64,
}

-- Helper values used by both server and client. Pure functions only.
function Config.scoreLineX(halfLength: number?): number
	local h = halfLength or Config.Arena.HalfLength
	return h - Config.Arena.ScoreLineInset
end

function Config.maxX(): number
	return Config.Arena.HalfLength - Config.Arena.BoundsInsetX
end

function Config.maxZ(): number
	return Config.Arena.HalfWidth - Config.Arena.BoundsInsetZ
end

function Config.otherTeam(team: string): string
	if team == "Blue" then
		return "Red"
	end
	return "Blue"
end

function Config.attackDirection(team: string): number
	if team == "Blue" then
		return 1
	end
	return -1
end

-- Returns a list of human-readable problems; empty means the config is usable.
function Config.validate(): { string }
	local problems: { string } = {}
	local match = Config.Match
	local a = Config.Arena
	local b = Config.Ball

	if match.TeamSize < match.MinTeamSize or match.TeamSize > match.MaxTeamSize then
		table.insert(problems, "Match.TeamSize must be within MinTeamSize..MaxTeamSize")
	end
	if match.MinTeamSize < 3 or match.MaxTeamSize > 5 then
		table.insert(problems, "Team sizes must stay within 3..5 (brief requirement)")
	end
	if #Config.Formation < match.MaxTeamSize then
		table.insert(problems, "Formation must define at least MaxTeamSize slots")
	end
	if match.DurationSeconds <= 0 then
		table.insert(problems, "Match.DurationSeconds must be > 0")
	end
	if match.ScoreLimit < 1 then
		table.insert(problems, "Match.ScoreLimit must be >= 1")
	end
	if a.TileSize <= 0 or (a.HalfLength * 2) % a.TileSize ~= 0 or (a.HalfWidth * 2) % a.TileSize ~= 0 then
		table.insert(problems, "Arena dimensions must be whole multiples of TileSize")
	end
	if a.ScoreLineInset <= a.BoundsInsetX or a.ScoreLineInset >= a.HalfLength then
		table.insert(problems, "ScoreLineInset must be greater than BoundsInsetX (but inside the pitch) so a carrier can cross the line while still in bounds")
	end
	if b.StealRadius <= 0 or b.StealGraceSeconds < 0 then
		table.insert(problems, "Ball steal values must be positive / non-negative")
	end
	if b.PassSpeed <= 0 or b.PassFlightSeconds <= 0 then
		table.insert(problems, "Ball pass values must be > 0")
	end
	if Config.Camera.FieldOfView <= 0 or Config.Camera.FieldOfView >= 120 then
		table.insert(problems, "Camera.FieldOfView must be between 0 and 120")
	end
	if (Config.Camera.TiltDegrees or 0) < 0 or (Config.Camera.TiltDegrees or 0) >= 60 then
		table.insert(problems, "Camera.TiltDegrees must be within 0..60")
	end
	if match.InitialKickoffTeam ~= "Blue" and match.InitialKickoffTeam ~= "Red" then
		table.insert(problems, "Match.InitialKickoffTeam must be 'Blue' or 'Red'")
	end

	return problems
end

return Config
