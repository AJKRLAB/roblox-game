-- Spec: movement, input handling, passing, catching, interception and stealing.

local Config = require("../src/shared/Config")
local H = require("./helpers")

local suite = { name = "Simulation: movement, passing and possession", tests = {} }
local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

test("match starts in Countdown, then GO hands the ball to Blue slot 1", function(t)
	local sim = H.newSim()
	t.equal(sim.phase, "Countdown")
	t.equal(sim.kickoffTeam, "Blue")
	t.near(sim.clock, Config.Match.DurationSeconds, 1e-9)
	t.equal(sim.matchNumber, 1)
	H.addTeams(sim, 3, true)
	t.equal(sim.ball.carrierId, "B1", "kickoff taker should be Blue slot 1")

	local events = H.step(sim, Config.Match.CountdownSeconds - 0.1)
	t.equal(sim.phase, "Countdown", "must stay in Countdown before 3s")
	t.equal(H.count(events, "go"), 0)

	events = H.step(sim, 0.15, nil, events)
	t.equal(sim.phase, "Playing")
	local go = H.ofType(events, "go")
	t.equal(#go, 1, "exactly one GO event")
	t.equal(go[1].kickoffTeam, "Blue")
	t.ok(sim.clock < Config.Match.DurationSeconds and sim.clock > Config.Match.DurationSeconds - 0.2)

	local snap = sim:getSnapshot()
	t.equal(snap.phase, "Playing")
	t.equal(snap.ball.state, "held")
	t.equal(snap.ball.team, "Blue")
	t.equal(snap.ball.carrierId, "B1")
	t.equal(#snap.entities, 6)
	local carriers = 0
	for _, e in ipairs(snap.entities) do
		if e.hasBall then
			carriers += 1
		end
	end
	t.equal(carriers, 1, "exactly one cat owns the ball")
end)

test("movement: instant, diagonal-normalised, analog magnitude and deadzone", function(t)
	local sim = H.newSim({ Match = { CountdownSeconds = 0.1 } })
	H.addTeams(sim, 2, false) -- humans: HumanSpeed / HumanCarrierSpeed
	H.step(sim, 0.2)
	local b1 = sim.entities.B1
	local b2 = sim.entities.B2
	t.equal(sim.ball.carrierId, "B1")

	-- Carrier running straight right (+X).
	sim:setInput("B1", 1, 0)
	sim:update(1 / 60)
	t.near(b1.vx, Config.Movement.HumanCarrierSpeed, 1e-6)
	t.near(b1.vz, 0, 1e-6)
	t.near(b1.facingX, 1, 1e-9)
	t.near(b1.facingZ, 0, 1e-9)

	-- Diagonal input is normalised to unit length by setInput.
	sim:setInput("B1", 1, 1)
	t.near(b1.inputX, math.sqrt(0.5), 1e-6)
	t.near(b1.inputZ, math.sqrt(0.5), 1e-6)
	sim:update(1 / 60)
	t.near(b1.vx, Config.Movement.HumanCarrierSpeed * math.sqrt(0.5), 1e-4)
	t.near(b1.vz, Config.Movement.HumanCarrierSpeed * math.sqrt(0.5), 1e-4)

	-- Analog stick magnitude below 1 scales speed and still sets facing.
	sim:setInput("B1", 0.24, 0.32) -- magnitude 0.4, direction (0.6, 0.8)
	sim:update(1 / 60)
	t.near(b1.vx, 0.24 * Config.Movement.HumanCarrierSpeed, 1e-4)
	t.near(b1.vz, 0.32 * Config.Movement.HumanCarrierSpeed, 1e-4)
	t.near(b1.facingX, 0.6, 1e-6)
	t.near(b1.facingZ, 0.8, 1e-6)

	-- Releasing input stops movement but keeps the last facing.
	sim:setInput("B1", 0, 0)
	sim:update(1 / 60)
	t.near(b1.vx, 0, 1e-9)
	t.near(b1.vz, 0, 1e-9)
	t.near(b1.facingX, 0.6, 1e-6)

	-- Inside the deadzone the input is ignored entirely.
	sim:setInput("B1", 0.03, 0.02)
	sim:update(1 / 60)
	t.near(b1.vx, 0, 1e-9)
	t.near(b1.inputX, 0, 1e-9)

	-- Non-carrier human moves at HumanSpeed.
	sim:setInput("B2", 1, 0)
	sim:update(1 / 60)
	t.near(b2.vx, Config.Movement.HumanSpeed, 1e-6)

	-- NaN / infinity toggles are sanitised instead of poisoning the sim.
	sim:setInput("B2", 0 / 0, 1)
	sim:update(1 / 60)
	t.near(b2.inputX, 0, 1e-9)
	t.near(b2.inputZ, 1, 1e-9)
	t.near(b2.vz, Config.Movement.HumanSpeed, 1e-6)
end)

test("movement: bots use bot speeds, carrier and non-carrier", function(t)
	local sim = H.startPlaying(nil, 2)
	local r1 = sim.entities.R1
	r1.x, r1.z = 0, 10 -- away from Blue players so no steal happens
	sim:setInput("R1", 1, 0)
	sim:update(1 / 60)
	t.near(r1.vx, Config.Movement.BotSpeed, 1e-6, "non-carrier bot speed")

	-- Hand the ball to Red 1: carrier bot speed is slightly lower.
	sim.ball.carrierId = "R1"
	sim.ball.flight = nil
	sim:setInput("R1", -1, 0)
	sim:update(1 / 60)
	t.near(r1.vx, -Config.Movement.BotCarrierSpeed, 1e-6, "carrier bot speed")
	t.near(r1.facingX, -1, 1e-9)
end)

test("clamping: cats and ball never leave bounds and wrong-side runs do not score", function(t)
	local sim = H.startPlaying(nil, 3)
	local events = {}
	local maxX, maxZ = Config.maxX(), Config.maxZ()

	-- Carrier runs +X at BotCarrierSpeed and clamps at the corner; Red only
	-- scores at -X, so running to +X/+Z can never count as a goal.
	sim.ball.carrierId = "R1"
	sim.ball.flight = nil
	sim:setInput("R1", 0.5, 1)
	events = H.step(sim, (maxX + 4) / (Config.Movement.BotCarrierSpeed * 0.4472136) + 0.2, nil, events)
	local r1 = sim.entities.R1
	t.near(r1.x, maxX, 1e-9, "carrier clamped on +X")
	t.near(r1.z, maxZ, 1e-9, "carrier clamped on +Z")
	t.ok(sim.ball.x <= maxX + 1e-9 and sim.ball.z <= maxZ + 1e-9, "held ball stayed in bounds")
	t.equal(H.count(events, "goal"), 0, "Red must not score on +X")
	t.equal(sim.scores.Red, 0)
	t.equal(sim.scores.Blue, 0)

	-- Red 2 (non-carrier) also clamps at +maxX/+maxZ without stealing from Red 1.
	sim:setInput("R2", 1, 1)
	events = H.step(sim, (maxX * 2 + 4) / (Config.Movement.BotSpeed * 0.7071068) + 0.2, nil, events)
	local r2 = sim.entities.R2
	t.near(r2.x, maxX, 1e-9)
	t.near(r2.z, maxZ, 1e-9)

	-- Blue 2 (non-carrier) clamps at -maxX and cannot score from its own end.
	sim:setInput("B2", -1, -1)
	events = H.step(sim, (maxX + 12) / (Config.Movement.HumanSpeed * 0.7071068) + 0.2, nil, events)
	local b2 = sim.entities.B2
	t.near(b2.x, -maxX, 1e-9)
	t.near(b2.z, -maxZ, 1e-9)
	t.equal(H.count(events, "goal"), 0, "no accidental goals from clamping")
	t.equal(sim.phase, "Playing")
end)

test("pass: aim selects the aligned teammate, ball flies at PassSpeed with lead", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 14, -7)
	H.place(sim, "B3", 14, 7)
	H.place(sim, "R1", 30, 18)
	H.place(sim, "R2", 30, -18)
	H.place(sim, "R3", 20, 0)

	-- Aim up-right (+X, +Z): B3 is the aligned teammate, B2 is behind the aim.
	sim:setInput("B1", 1, 0.5)
	local ok, targetId = sim:requestPass("B1")
	t.equal(ok, true, "pass should be accepted")
	t.equal(targetId, "B3", "aimed pass should pick B3")
	local ball = sim.ball
	t.isNil(ball.carrierId, "carrier releases the ball")
	t.notNil(ball.flight, "ball enters flight")
	t.equal(ball.flight.toId, "B3")
	t.equal(ball.flight.fromId, "B1")
	t.equal(ball.flight.team, "Blue")
	local speed = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	t.near(speed, Config.Ball.PassSpeed, 1e-6, "pass speed must equal Config")
	t.ok(ball.vx > 0 and ball.vz > 0, "pass travels toward +X/+Z")
	local passEvent
	for _, ev in ipairs(sim:drainEvents()) do
		if ev.type == "pass" then
			passEvent = ev
		end
	end
	t.notNil(passEvent and (passEvent.targetId == "B3") and true, "pass event names B3")

	local snap = sim:getSnapshot()
	t.equal(snap.ball.state, "flight")
	t.equal(snap.ball.inFlight, true)
	t.equal(snap.ball.flightTeam, "Blue")

	-- Cooldown blocks an immediate second pass from the same cat.
	sim.ball.flight = nil
	sim.ball.carrierId = "B1"
	local ok2, reason2 = sim:requestPass("B1")
	t.equal(ok2, false)
	t.equal(reason2, "cooldown")

	-- After the cooldown elapses another pass is accepted.
	sim:setInput("B1", 1, 0)
	H.step(sim, Config.Ball.PassCooldownSeconds + 0.05)
	sim.ball.carrierId = "B1"
	sim.ball.flight = nil
	local ok3, target3 = sim:requestPass("B1")
	t.equal(ok3, true, "pass accepted again after cooldown")
	t.ok(target3 == "B2" or target3 == "B3", "some teammate targeted")
end)

test("pass: standing still uses facing; behind-aim falls back to nearest teammate", function(t)
	-- Default facing for Blue is +X.
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 12, -6)
	H.place(sim, "B3", 12, 6)
	local ok, targetId = sim:requestPass("B1")
	t.equal(ok, true)
	t.ok(targetId == "B2" or targetId == "B3", "idle facing should pick an aligned teammate")

	-- Fresh sim, aiming backwards: aligned scores fall under PassAimMinDot,
	-- so the nearest teammate is used as the fallback.
	local sim2 = H.startPlaying(nil, 3)
	H.place(sim2, "B1", 0, 0)
	H.place(sim2, "B2", -9, -5)
	H.place(sim2, "B3", -16, 8)
	-- Aiming forward (+X) while every teammate is behind: all dots are below
	-- PassAimMinDot, so the nearest teammate is used as a fallback.
	sim2:setInput("B1", 1, 0)
	local ok2, target2 = sim2:requestPass("B1")
	t.equal(ok2, true, "fallback pass should succeed")
	t.equal(target2, "B2", "nearest teammate in range is the fallback")
end)

test("pass: fails cleanly when no teammate is in range or player is not carrier", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", -35, -20)
	H.place(sim, "B2", 38, -20)
	H.place(sim, "B3", 38, 20)
	sim:drainEvents()
	sim:setInput("B1", 1, 0)
	local ok, reason = sim:requestPass("B1")
	t.equal(ok, false)
	t.equal(reason, "no_target")
	local fail = H.ofType(sim:drainEvents(), "pass_fail")
	t.equal(#fail, 1, "pass_fail event emitted")
	t.equal(fail[1].reason, "no_target")
	t.equal(sim.ball.carrierId, "B1", "carrier keeps the ball")

	local ok2, reason2 = sim:requestPass("B2")
	t.equal(ok2, false)
	t.equal(reason2, "not_carrier")
	local ok3, reason3 = sim:requestPass("nobody")
	t.equal(ok3, false)
	t.equal(reason3, "not_carrier")
end)

test("pass: leads a moving receiver by velocity * PassLeadSeconds", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 16, 0)
	H.place(sim, "B3", 0, 18)
	H.place(sim, "R1", 35, 20)
	H.place(sim, "R2", 35, -20)
	H.place(sim, "R3", 35, 0)
	sim:setInput("B2", 0, 1) -- bot receiver runs +Z at BotSpeed
	sim:update(1 / 60)
	t.near(sim.entities.B2.vz, Config.Movement.BotSpeed, 1e-6)
	t.near(sim.entities.B2.z, Config.Movement.BotSpeed / 60, 1e-6)
	sim:setInput("B1", 1, 0)
	local ok, targetId = sim:requestPass("B1")
	t.equal(ok, true)
	t.equal(targetId, "B2")
	local flight = sim.ball.flight
	t.near(flight.targetX, sim.entities.B2.x, 1e-6, "target X stays on receiver")
	t.near(flight.targetZ, sim.entities.B2.z + Config.Movement.BotSpeed * Config.Ball.PassLeadSeconds, 1e-6, "target Z leads the receiver from where it is now")
end)

test("catch: intended teammate catches, self never catches own pass", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 16, 0)
	H.place(sim, "B3", 0, 15)
	H.place(sim, "R1", -28, 18)
	H.place(sim, "R2", 28, -18)
	H.place(sim, "R3", -28, -18)
	sim:setInput("B1", 1, 0)
	local ok, targetId = sim:requestPass("B1")
	t.equal(ok, true)
	t.equal(targetId, "B2")
	sim:setInput("B1", 0, 0) -- passer stays put; must not re-catch

	local events = {}
	local caught = H.advanceUntil(sim, function(evs)
		return H.count(evs, "catch") > 0 or H.count(evs, "intercept") > 0
	end, 1.2, 1 / 60, events)
	t.equal(caught, true, "pass should resolve within 1.2s")
	local catches = H.ofType(events, "catch")
	local intercepts = H.ofType(events, "intercept")
	t.equal(#intercepts, 0, "no opponent should intercept this pass")
	t.equal(#catches, 1)
	t.equal(catches[1].playerId, "B2")
	t.equal(catches[1].fromId, "B1")
	t.equal(catches[1].team, "Blue")
	t.equal(catches[1].target, true)
	t.equal(sim.ball.carrierId, "B2")
	t.isNil(sim.ball.flight)
	for _, ev in ipairs(catches) do
		t.ok(ev.playerId ~= "B1", "passer must never catch their own pass")
	end
	-- Fresh possession grants the standard steal grace window.
	t.ok(sim.ball.graceUntil > sim.now, "catch grants steal grace")
end)

test("interception: an opponent standing in the lane steals the pass in flight", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 20, 0)
	H.place(sim, "B3", -16, 12)
	H.place(sim, "R1", 10, 0) -- directly in the passing lane
	H.place(sim, "R2", 28, 18)
	H.place(sim, "R3", 28, -18)
	sim:setInput("B1", 1, 0)
	local ok, targetId = sim:requestPass("B1")
	t.equal(ok, true)
	t.equal(targetId, "B2")

	local events = {}
	local resolved = H.advanceUntil(sim, function(evs)
		return H.count(evs, "intercept") > 0 or H.count(evs, "catch") > 0
	end, 1.0, 1 / 60, events)
	t.equal(resolved, true, "pass should resolve")
	local intercepts = H.ofType(events, "intercept")
	t.equal(#intercepts, 1, "one interception event")
	t.equal(intercepts[1].playerId, "R1")
	t.equal(intercepts[1].fromId, "B1")
	t.equal(intercepts[1].team, "Red")
	t.equal(intercepts[1].fromTeam, "Blue")
	t.equal(H.count(events, "catch"), 0, "intended receiver must not also catch")
	t.equal(sim.ball.carrierId, "R1")
	t.equal(sim:getSnapshot().ball.team, "Red")
	t.ok(sim.ball.graceUntil > sim.now, "interception grants grace")
end)

test("steal: touch takeover after GO grace, then 0.65s grace prevents instant ping-pong", function(t)
	local sim = H.startPlaying({ Match = { CountdownSeconds = 0.1 } }, 3)
	-- GO happened at sim.now ≈ 0.1 with initial grace 0.2s. Blue 1 carries.
	local b1 = sim.entities.B1
	H.place(sim, "R1", b1.x + 1.2, b1.z) -- within StealRadius 1.6
	t.ok(sim.ball.graceUntil > sim.now, "precondition: initial grace active")

	local events = H.step(sim, 0.05) -- still inside initial grace
	t.equal(sim.ball.carrierId, "B1", "initial grace blocks the steal")
	t.equal(H.count(events, "steal"), 0)

	-- Wait out the rest of the kickoff grace (config-driven), then Red 1 takes over.
	local remaining = (sim.ball.graceUntil - sim.now) + 0.02
	events = H.step(sim, remaining, nil, events)
	local steals = H.ofType(events, "steal")
	t.ok(#steals >= 1, "expected a steal after grace")
	t.equal(steals[1].playerId, "R1")
	t.equal(steals[1].fromId, "B1")
	t.equal(steals[1].team, "Red")
	t.equal(steals[1].fromTeam, "Blue")
	t.equal(sim.ball.carrierId, "R1")
	local graceUntil = sim.ball.graceUntil
	t.ok(graceUntil > sim.now + 0.5, "steal sets a fresh 0.65s grace window")

	-- Grace (0.65s) ends before the dispossessed cat's steal block (1.1s):
	-- the team that lost the ball still cannot steal straight back.
	events = H.step(sim, 0.4, nil, events)
	t.equal(sim.ball.carrierId, "R1", "grace blocks ping-pong steal")
	t.equal(H.count(events, "steal"), 1)
	events = H.step(sim, 0.45, nil, events)
	t.equal(sim.ball.carrierId, "R1", "steal block keeps B1 locked out after grace ends")
	t.equal(H.count(events, "steal"), 1)
	t.ok(sim.entities.B1.stealReadyAt > sim.now, "B1 steal block still active, ends at " .. tostring(sim.entities.B1.stealReadyAt))

	-- Once the steal block expires (1.1s after the tackle) Blue 1, still
	-- touching R1, legally steals back.
	events = H.step(sim, 0.45, nil, events)
	steals = H.ofType(events, "steal")
	t.equal(#steals, 2, "second steal after the steal block expires")
	t.equal(steals[2].playerId, "B1")
	t.equal(steals[2].fromId, "R1")
	t.equal(sim.ball.carrierId, "B1")
	-- And the new dispossessed cat (R1) is now the one locked out.
	t.ok(sim.entities.R1.stealReadyAt > sim.now + 0.5, "R1 receives its own steal block")
end)

test("steal: teammates standing on the carrier never take the ball", function(t)
	local sim = H.startPlaying(nil, 3)
	local b1 = sim.entities.B1
	H.place(sim, "B2", b1.x + 0.6, b1.z)
	H.place(sim, "B3", b1.x, b1.z + 0.6)
	local events = H.step(sim, 1.0)
	t.equal(H.count(events, "steal"), 0)
	t.equal(sim.ball.carrierId, "B1")
end)

test("loose ball: removing the carrier drops a live ball others can pick up", function(t)
	local sim = H.startPlaying({ Match = { CountdownSeconds = 0.1 } }, 3)
	sim:setInput("B1", 1, 0)
	H.step(sim, 0.1)
	sim:drainEvents()
	local removed = sim:removeEntity("B1")
	t.notNil(removed)
	local ball = sim.ball
	t.isNil(ball.carrierId, "dropped ball is loose")
	t.ok(ball.vx > 0, "loose ball keeps forward momentum")
	t.equal(ball.pickupBlockedId, "B1", "dropper is briefly blocked from re-picking")
	local drops = H.ofType(sim:drainEvents(), "drop")
	t.equal(#drops, 1)
	t.equal(drops[1].playerId, "B1")

	-- Red 1 walks onto the loose ball and picks it up.
	H.place(sim, "R1", ball.x + 0.5, ball.z)
	local pickEvents = H.step(sim, 0.05)
	local picks = H.ofType(pickEvents, "pickup")
	t.ok(#picks >= 1, "expected a pickup event")
	t.equal(picks[1].playerId, "R1")
	t.equal(sim.ball.carrierId, "R1")
	t.ok(sim.ball.graceUntil > sim.now, "pickup grants steal grace")
end)

test("flight timeout: removing the target lets the pass bounce and become loose", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 30, 0)
	H.place(sim, "B3", -32, 18)
	sim:setInput("B1", 1, 0)
	local ok, targetId = sim:requestPass("B1")
	t.equal(ok, true)
	t.equal(targetId, "B2")
	sim:setInput("B1", 0, 0)
	t.equal(sim.ball.flight.toId, "B2")

	-- Both teams' other cats vanish; only passer B1 and far-away B3 remain.
	sim:removeEntity("B2")
	sim:removeEntity("R1")
	sim:removeEntity("R2")
	sim:removeEntity("R3")
	t.isNil(sim.ball.flight.toId, "removed target unlinks from flight")

	local events = {}
	local wentLoose = H.advanceUntil(sim, function(evs)
		return H.count(evs, "ball_loose") > 0
	end, 3.0, 1 / 60, events)
	t.equal(wentLoose, true, "flight should expire to a loose ball")
	t.ok(H.count(events, "ball_bounce") >= 1, "pass bounced off the boundary")
	t.isNil(sim.ball.flight)
	t.isNil(sim.ball.carrierId, "no one is near the loose ball yet")
	t.ok(sim.ball.x <= Config.maxX() + 1e-9 and sim.ball.x >= -Config.maxX() - 1e-9)
	t.ok(sim.ball.z <= Config.maxZ() + 1e-9 and sim.ball.z >= -Config.maxZ() - 1e-9)
	t.equal(sim.phase, "Playing", "match continues after the ball goes loose")
	-- The loose ball is now rolling slowly and can be picked up.
	t.ok(math.sqrt(sim.ball.vx ^ 2 + sim.ball.vz ^ 2) < Config.Ball.PassSpeed)
end)

return suite
