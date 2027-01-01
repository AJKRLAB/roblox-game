--!strict
-- BALL HUNT — central, pure-Luau configuration.
-- This module uses no Roblox APIs so it can be required by Lune tests.
--
-- IMPORTANT: values under `Match`, `Bots` and the out-of-bounds settings are
-- PROVISIONAL defaults for items the brief left open. See DECISIONS.md.
-- They are intentionally grouped here so the owner can approve/change them in
-- one place.

local Config = {}

Config.Version = "0.2.0"

Config.Teams = { "Blue", "Red" }

Config.Arena = {
	-- Large stadium pitch (Master Prompt v2): 160 x 96 studs = 20 x 12 tiles of 8.
	-- Playable X: -80 (Blue goal) .. +80 (Red goal); Z: -48 .. +48.
	HalfLength = 80,
	HalfWidth = 48,
	TileSize = 8, -- 20 x 12 checkerboard tiles
	ScoreLineInset = 1.2, -- goal line sits 1.2 studs inside each end
	BoundsInsetX = 1.0, -- cat centers cannot pass this inset (out-of-bounds = clamp)
	BoundsInsetZ = 1.2,
	FenceOffsetX = 3.5, -- perimeter boards sit outside the pitch
	FenceOffsetZ = 3.0,
	-- World placement of the stadium zone (lobby and hall live far away so
	-- only the active zone is ever framed by the camera).
	Origin = { x = 0, y = 0, z = 1600 },
}

-- Third-person camera (Master Prompt v2). Pure math lives in CameraMath.luau
-- so Lune tests can verify offsets/clamps. Angles are in degrees here.
Config.Camera = {
	FieldOfView = 68,
	Match = {
		-- Mid-close third-person orbit (Reference 5 / §15 preview: the cat
		-- fills about a quarter of the viewport height with the goal ahead).
		Distance = 15.5, -- studs behind the local cat
		Height = 11, -- target offset height of the orbit base
		PitchDegrees = 30, -- downward orbit pitch (clamped below)
		MinPitchDegrees = 16,
		MaxPitchDegrees = 56,
		LookAhead = 2.5, -- aim slightly ahead of the local cat
		BallBias = 0.22, -- aim toward the ball when it is near
		FollowLerp = 9, -- smoothing factor per second
	},
	Lobby = {
		Distance = 18,
		Height = 8,
		PitchDegrees = 23,
		MinPitchDegrees = 12,
		MaxPitchDegrees = 48,
		FollowLerp = 10,
	},
	-- Reference 15 (p.16) goal celebration framing: locked on the centre
	-- ball/dome, camera behind the restart taker, cat bottom-centre, dome
	-- centred in the mid-ground with the stands behind.
	ResetShot = {
		Distance = 44.0, -- studs from the centre ball
		PitchDegrees = 16.5,
		TargetY = -2.4,
		FieldOfView = 68,
	},
	Hall = {
		Distance = 22,
		Height = 9,
		PitchDegrees = 20,
		FollowLerp = 10,
	},
	-- Menu framing: a bright stadium backdrop (Ref 5 top-left / Ref 6) with the
	-- green checker pitch, cherry blossom trees, stands and blue sky behind
	-- the logo, cats and buttons. The stadium sits at Config.Arena.Origin.
	Menu = {
		Position = { x = 0, y = 21, z = 1662 },
		LookAt = { x = 0, y = 5, z = 1590 },
		FieldOfView = 60,
	},
	YawSensitivity = 0.22, -- degrees per pixel of drag
	PitchSensitivity = 0.16,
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
	-- Fair kickoff window: the restart taker gets ~0.9 s to react before a
	-- touch steal is allowed (previously 0.2 s let a bot strip an idle player
	-- almost instantly at kickoff).
	InitialStealGrace = 0.9,
	LoosePickupRadius = 1.45,
	PickupBlockSeconds = 0.35,
	BounceDamping = 0.55,
	LooseDrag = 3.2,
	LooseStopSpeed = 0.6,
	PassAimMinDot = -0.35, -- candidates behind this aim cone are only fallback options
	MaxPassRange = 55,
	-- Kick (Master Prompt v2): a long, loose, cooldown-gated directional kick.
	KickSpeed = 62,
	KickCooldownSeconds = 1.2,
	KickFlightSeconds = 2.2, -- attribution window while the kicked ball flies
	KickDrag = 0.9, -- light drag while the kick is attributed (long travel)
	KickPickupBlockSeconds = 0.4, -- the kicker cannot instantly re-grab it
}

Config.Match = {
	-- Team size is the number of cats per team at full strength. The rules and
	-- formation support any value from MinTeamSize through MaxTeamSize.
	TeamSize = 3,
	MinTeamSize = 1,
	MaxTeamSize = 5,

	-- PROVISIONAL (O-01): 2:00 regulation clock.
	DurationSeconds = 120,
	-- PROVISIONAL (O-02): first to 3, else leader at full time, else Draw.
	ScoreLimit = 3,
	DrawOnTie = true,

	-- PROVISIONAL (O-10): short, readable pauses.
	CountdownSeconds = 3,
	-- Goal celebration & kickoff reset (Master Specification §15):
	-- Playing -> GoalCelebration -> KickoffReset (protected centre, fixed
	-- countdown) -> Playing. All timing is server-owned and sent in snapshots.
	GoalCelebrationSeconds = 1.2,
	KickoffResetSeconds = 3.0,
	KickoffProtectRadius = 23.7, -- studs from the centre that stay protected
	ShieldVisualRadius = 23.7,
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

-- Lobby plaza, PLAY portal and neon matchmaking hall (zone-local bounds).
Config.Lobby = {
	Speed = 18,
	Bounds = { MinX = -46, MaxX = 46, MinZ = -28, MaxZ = 40 },
	Spawn = { x = 0, z = 6 },
	BackSpawn = { x = 0, z = -21 },
	-- Walking into the glowing doorway triggers the transition to the hall.
	Portal = { x = 0, z = -29, HalfWidth = 6.5, TriggerZ = -25.5 },
}
Config.Hall = {
	Origin = { x = 0, y = 0, z = 220 },
	Speed = 18,
	Bounds = { MinX = -22, MaxX = 22, MinZ = -18, MaxZ = 18 },
	Spawn = { x = 0, z = 11 },
}
Config.Matchmaking = {
	Modes = { 1, 2, 3, 4, 5 },
	AllowBotBackfill = true,
	BotFillDelaySeconds = 8,
	BotNames = { "Mochi", "Biscuit", "Pebble", "Nori", "Sprout", "Pepper", "Mango", "Clover", "Dash", "Tango" },
	BotSuffix = " [BOT]",
	ResultSeconds = 6,
	QueueSyncHz = 4,
	LobbySyncHz = 12,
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

-- Kickoff-reset formation (Master Specification §15): positions for a team
-- attacking toward +X (mirrored in X for the other team). Every spot is on
-- the team's own half and outside KickoffProtectRadius from the centre, so
-- the ball at (0, 0) is clear and both teams are spaced fairly.
-- Uses the same convention as Config.Formation: X is along the team's own
-- attacking direction (positive = forward), so Blue starts behind the centre
-- at -X and Red at +X.
Config.FormationReset = {
	{ x = 28.7, z = 0 }, -- slot 1: restart taker, centre line behind the ball (Reference 15 preview)
	{ x = 16, z = -26 }, -- slot 2: advanced forward (outside the shield)
	{ x = 29, z = 18 }, -- slot 3: deep cover
	{ x = -26, z = 22 }, -- slot 4: wide outlet
	{ x = 20, z = -20 }, -- slot 5: central link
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
	if match.MinTeamSize < 1 or match.MaxTeamSize > 5 then
		table.insert(problems, "Team sizes must stay within 1..5 (modes 1v1..5v5)")
	end
	if b.KickSpeed <= 0 or b.KickCooldownSeconds <= 0 or b.KickFlightSeconds <= 0 or b.KickDrag <= 0 then
		table.insert(problems, "Ball kick values must be > 0")
	end
	if not Config.Matchmaking or #Config.Matchmaking.Modes == 0 then
		table.insert(problems, "Matchmaking.Modes must list the selectable modes")
	else
		for _, mode in ipairs(Config.Matchmaking.Modes) do
			if mode < match.MinTeamSize or mode > match.MaxTeamSize then
				table.insert(problems, "Matchmaking.Modes contains a team size outside MinTeamSize..MaxTeamSize")
			end
		end
	end
	if #Config.Formation < match.MaxTeamSize then
		table.insert(problems, "Formation must define at least MaxTeamSize slots")
	end
	if match.KickoffResetSeconds <= 0 or match.GoalCelebrationSeconds < 0 then
		table.insert(problems, "Match.GoalCelebrationSeconds / KickoffResetSeconds are invalid")
	end
	if match.KickoffProtectRadius <= 0 then
		table.insert(problems, "Match.KickoffProtectRadius must be > 0")
	end
	if Config.FormationReset then
		if #Config.FormationReset < match.MaxTeamSize then
			table.insert(problems, "FormationReset must define at least MaxTeamSize slots")
		end
		for _, spot in ipairs(Config.FormationReset) do
			if math.sqrt(spot.x * spot.x + spot.z * spot.z) < match.KickoffProtectRadius + 1 then
				table.insert(problems, "FormationReset slots must stay outside KickoffProtectRadius + 1")
				break
			end
		end
	else
		table.insert(problems, "FormationReset is required for the kickoff reset")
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
	local cm = Config.Camera.Match
	if cm.Distance <= 0 or cm.MinPitchDegrees < 5 or cm.MaxPitchDegrees > 80 or cm.MinPitchDegrees >= cm.MaxPitchDegrees then
		table.insert(problems, "Camera.Match orbit values are invalid")
	end
	if match.InitialKickoffTeam ~= "Blue" and match.InitialKickoffTeam ~= "Red" then
		table.insert(problems, "Match.InitialKickoffTeam must be 'Blue' or 'Red'")
	end

	return problems
end

return Config
