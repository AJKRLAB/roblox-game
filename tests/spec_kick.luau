-- Spec: Kick action in MatchSim (loose long kick, cooldown, attribution, goals).

local Config = require("../src/shared/Config")
local H = require("./helpers")

local suite = { name = "Kick: directional long kick, attribution and goal rules", tests = {} }
local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

-- Gives the ball to `id` directly (test setup), zeroing ball motion.
local function hold(sim, id)
	local e = sim.entities[id]
	sim.ball.carrierId = id
	sim.ball.flight = nil
	sim.ball.kick = nil
	sim.ball.vx = e.vx
	sim.ball.vz = e.vz
	sim.ball.graceUntil = 0
end

test("requestKick requires carrier, live play and cooldown", function(t)
	-- Countdown: not playing.
	local sim0 = H.newSim()
	H.addTeams(sim0, 3, true)
	t.equal(sim0:requestKick("B1"), false)
	t.equal(select(2, sim0:requestKick("B1")), "not_playing")

	local sim = H.startPlaying(nil, 3)
	-- B2 is not the carrier.
	t.equal(sim:requestKick("B2"), false)
	t.equal(select(2, sim:requestKick("B2")), "not_carrier")
	-- Unknown id.
	t.equal(select(2, sim:requestKick("nobody")), "not_carrier")

	-- B1 starts with the ball.
	H.place(sim, "B1", 0, 0)
	hold(sim, "B1")
	sim:setInput("B1", 1, 0)
	local ok, err = sim:requestKick("B1")
	t.equal(ok, true)
	t.isNil(err)
	t.equal(sim.ball.carrierId, nil)
	t.near(sim.ball.vx, Config.Ball.KickSpeed, 1e-9, "kick uses KickSpeed")
	t.near(sim.ball.vz, 0, 1e-9)
	t.near(sim.entities.B1.kickReadyAt, sim.now + Config.Ball.KickCooldownSeconds, 1e-9)
	local snap = sim:getSnapshot()
	t.equal(snap.ball.state, "loose")
	t.equal(snap.ball.kicked, true)
	t.equal(snap.ball.kickerId, "B1")
	t.equal(snap.ball.kickerTeam, "Blue")

	-- Cooldown: even if B1 holds the ball again immediately, the kick is refused.
	H.place(sim, "B1", 0, 0)
	hold(sim, "B1")
	t.equal(sim:requestKick("B1"), false)
	t.equal(select(2, sim:requestKick("B1")), "cooldown")

	-- After the cooldown passes, another kick is allowed.
	sim.now += Config.Ball.KickCooldownSeconds + 0.01
	hold(sim, "B1")
	t.equal(sim:requestKick("B1"), true)
end)

test("Kick aims along movement input, falling back to facing and emitting a kick event", function(t)
	local sim = H.startPlaying(nil, 3)
	local events = {}

	-- Diagonal input is normalized.
	H.place(sim, "B1", 0, 0)
	hold(sim, "B1")
	sim:setInput("B1", 1, 1)
	local ok, _ = sim:requestKick("B1")
	t.equal(ok, true)
	local norm = 1 / math.sqrt(2)
	t.near(sim.ball.vx, Config.Ball.KickSpeed * norm, 1e-6)
	t.near(sim.ball.vz, Config.Ball.KickSpeed * norm, 1e-6)
	events = sim:update(1 / 60)
	local kicks = H.ofType(events, "kick")
	t.equal(#kicks, 1)
	t.equal(kicks[1].playerId, "B1")
	t.equal(kicks[1].team, "Blue")
	t.near(kicks[1].dirX, norm, 1e-6)

	-- Zero stick: kick follows the carrier's facing.
	sim.now += Config.Ball.KickCooldownSeconds + 0.01
	H.place(sim, "B1", 0, 0)
	hold(sim, "B1")
	sim:setInput("B1", 0, 0)
	sim.entities.B1.facingX, sim.entities.B1.facingZ = 0, -1
	t.equal(sim:requestKick("B1"), true)
	t.near(sim.ball.vx, 0, 1e-9)
	t.near(sim.ball.vz, -Config.Ball.KickSpeed, 1e-9)
end)

test("Kick attribution expires after KickFlightSeconds and returns to a normal loose ball", function(t)
	local sim = H.startPlaying(nil, 3)
	-- Kick sideways across the empty middle of the pitch so nobody is near.
	H.place(sim, "B1", 0, -30)
	hold(sim, "B1")
	-- Park everyone else far away from the flight path.
	H.place(sim, "R1", 60, 40)
	H.place(sim, "B2", 60, 0)
	sim:setInput("B1", 1, 0)
	t.equal(sim:requestKick("B1"), true)
	t.equal(sim:getSnapshot().ball.kicked, true)
	-- Just before expiry it is still attributed.
	H.step(sim, Config.Ball.KickFlightSeconds - 0.2)
	t.equal(sim:getSnapshot().ball.kicked, true, "still attributed before the window ends")
	-- After expiry it is a plain loose ball.
	H.step(sim, 0.4)
	local snap = sim:getSnapshot()
	t.equal(snap.ball.kicked, false)
	t.equal(snap.ball.kickerId, nil)
	t.equal(snap.ball.kickerTeam, nil)
	t.equal(snap.ball.state, "loose")
end)

test("A kicked ball crossing the opponent goal line scores once for the kicker's team", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 70, 0)
	hold(sim, "B1")
	sim:setInput("B1", 1, 0)
	local events = {}
	events = H.step(sim, 0.02, nil, events) -- let input settle
	-- requestKick needs a live Playing phase and the carrier intact.
	t.equal(sim.ball.carrierId, "B1")
	t.equal(sim:requestKick("B1"), true)
	events = H.step(sim, 1.0, nil, events)
	local goals = H.ofType(events, "goal")
	t.equal(#goals, 1, "exactly one goal from the kick")
	t.equal(goals[1].team, "Blue")
	t.equal(goals[1].playerId, "B1", "goal credited to the kicker")
	t.equal(goals[1].viaKick, true)
	t.equal(sim.scores.Blue, 1)
	t.equal(sim.scores.Red, 0)
	t.equal(sim.phase, "GoalCelebration")
	-- No double scoring while the ball is parked during the celebration/reset.
	local pauseEvents = H.step(sim, 0.8)
	t.equal(H.count(pauseEvents, "goal"), 0, "no second goal for the same kick")
	t.equal(sim.scores.Blue, 1)
	-- After the celebration and kickoff reset the conceding team restarts; attribution is gone.
	local afterEvents = H.step(sim, Config.Match.GoalCelebrationSeconds + Config.Match.KickoffResetSeconds + 0.5)
	t.equal(H.count(afterEvents, "goal"), 0)
	t.equal(sim.scores.Red, 0)
	t.equal(sim.phase, "Playing")
	t.equal(sim.ball.carrierId, "R1", "Red restarts after conceding")
	t.equal(sim:getSnapshot().ball.kicked, false)
end)

test("A kicked ball hitting the back wall inside the goal still counts", function(t)
	local sim = H.startPlaying(nil, 3)
	-- Close enough to the line that one tick carries the ball past the score
	-- line (78.8) and into the wall (79) in the same update.
	H.place(sim, "B1", 78.0, 0)
	hold(sim, "B1")
	sim:setInput("B1", 1, 0)
	H.step(sim, 0.02)
	t.equal(sim.ball.carrierId, "B1")
	t.equal(sim:requestKick("B1"), true)
	local events = H.step(sim, 0.5)
	local goals = H.ofType(events, "goal")
	t.equal(#goals, 1, "wall bounce must not cancel the kick goal")
	t.equal(goals[1].team, "Blue")
	t.equal(goals[1].viaKick, true)
end)

test("A kicked ball bouncing off the kicker's own end or a side wall does not score", function(t)
	local sim = H.startPlaying(nil, 3)
	-- B1 near Blue's own end kicks toward Red's goal? No: kick toward -X (own end).
	H.place(sim, "B1", -70, 0)
	H.place(sim, "R1", 40, 40)
	H.place(sim, "B2", 40, -40)
	hold(sim, "B1")
	sim:setInput("B1", -1, 0)
	H.step(sim, 0.02)
	t.equal(sim:requestKick("B1"), true)
	local events = H.step(sim, 1.0)
	t.equal(H.count(events, "goal"), 0, "own end never scores")
	t.equal(sim.scores.Blue, 0)
	t.equal(sim.scores.Red, 0)
	local snap = sim:getSnapshot()
	t.equal(snap.ball.kicked, false, "bounce ends the kick attribution")
	t.ok(sim.ball.x < 0 and sim.ball.x >= -Config.maxX() - 1e-9, "ball stayed in Blue's half")
	t.equal(sim.phase, "Playing")
end)

test("Teammates and opponents can pick up a kicked ball; pickups clear attribution", function(t)
	-- Teammate pickup (park Red's slot 1, who would otherwise stand in the path).
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "R1", 40, 40)
	H.place(sim, "B1", 0, 0)
	hold(sim, "B1")
	H.place(sim, "B2", 20, 0)
	sim:setInput("B1", 1, 0)
	H.step(sim, 0.02)
	t.equal(sim:requestKick("B1"), true)
	local events = H.step(sim, 1.0)
	local pickups = H.ofType(events, "pickup")
	t.equal(#pickups, 1, "one pickup on the flight path")
	t.equal(pickups[1].playerId, "B2")
	t.equal(sim.ball.carrierId, "B2")
	t.equal(sim:getSnapshot().ball.kicked, false)
	t.equal(H.count(events, "goal"), 0)

	-- Opponent pickup (Red standing on the line of the kick).
	local sim2 = H.startPlaying(nil, 3)
	H.place(sim2, "R1", 15, 0)
	H.place(sim2, "B1", 0, 0)
	hold(sim2, "B1")
	sim2:setInput("B1", 1, 0)
	H.step(sim2, 0.02)
	t.equal(sim2:requestKick("B1"), true)
	local ev2 = H.step(sim2, 1.0)
	local pick2 = H.ofType(ev2, "pickup")
	t.equal(#pick2, 1)
	t.equal(pick2[1].team, "Red")
	t.equal(sim2.ball.carrierId, "R1")
	t.equal(sim2:getSnapshot().ball.kicked, false)
end)

test("The kicker is briefly blocked from instantly re-grabbing their own kick", function(t)
	local sim = H.startPlaying({ Ball = { KickSpeed = 2 } }, 3)
	-- Kick into Blue's own back wall so the ball stays right next to B1.
	H.place(sim, "B1", -78.4, 0)
	-- Park the other cats away so only B1 can pick it up.
	H.place(sim, "B2", 40, 40)
	H.place(sim, "B3", 40, -40)
	H.place(sim, "R1", 40, 0)
	hold(sim, "B1")
	sim:setInput("B1", -1, 0)
	H.step(sim, 0.02)
	t.equal(sim:requestKick("B1"), true)
	-- Very next tick: ball is beside B1 but the self-block prevents pickup.
	H.step(sim, 1 / 60)
	t.equal(sim.ball.carrierId, nil, "kicker cannot instantly re-grab")
	-- After KickPickupBlockSeconds, B1 can pick it up again.
	H.step(sim, Config.Ball.KickPickupBlockSeconds + 0.1)
	t.equal(sim.ball.carrierId, "B1", "kicker regains the loose ball after the block")
	t.equal(sim:getSnapshot().ball.kicked, false)
end)

return suite
