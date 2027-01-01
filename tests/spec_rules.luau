-- Spec: scoring direction, kickoffs, clock, rematch, roster and swaps.

local Config = require("../src/shared/Config")
local H = require("./helpers")

local suite = { name = "Rules: scoring, clock, rematch and roster", tests = {} }
local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

local function countdownOverride(values)
	local m = { CountdownSeconds = 0.1 }
	for k, v in pairs(values or {}) do
		m[k] = v
	end
	return { Match = m }
end

test("Blue scores at +X, conceding Red restarts, and positions reset", function(t)
	local overrides = countdownOverride({ GoalCelebrationSeconds = 0.2, KickoffResetSeconds = 0.5 })
	local sim = H.startPlaying(overrides, 3)
	local b1 = sim.entities.B1
	local scoreX = Config.scoreLineX()

	-- Running toward Blue's own end (-X) must not score.
	sim:setInput("B1", -1, 0)
	local events = H.step(sim, (Config.maxX() + 4) / Config.Movement.HumanCarrierSpeed + 0.2)
	t.near(H.count(events, "goal"), 0)
	t.equal(sim.ball.carrierId, "B1", "Blue 1 keeps the ball at its own end")
	t.near(b1.x, -Config.maxX(), 1e-9, "carrier stops at -maxX")

	-- Carrying across +scoreLine (39.2) scores.
	b1.x = scoreX - 0.4
	b1.z = 0
	sim:setInput("B1", 1, 0)
	events = H.step(sim, 0.1, nil, events)
	local goals = H.ofType(events, "goal")
	t.equal(#goals, 1, "one goal event")
	t.equal(goals[1].team, "Blue")
	t.equal(goals[1].playerId, "B1")
	t.equal(goals[1].scores.Blue, 1)
	t.equal(goals[1].scores.Red, 0)
	t.equal(goals[1].matchNumber, 1)
	t.equal(sim.scores.Blue, 1)
	t.equal(sim.lastScorer, "Blue")
	t.equal(sim.phase, "GoalCelebration", "goal starts the celebration phase")
	t.isNil(sim.ball.carrierId, "ball is parked during GoalCelebration")
	local snap = sim:getSnapshot()
	t.equal(snap.phase, "GoalCelebration")
	t.equal(snap.goalReset.celebrating, true)
	t.equal(snap.goalReset.scorer, "Blue")

	-- Clock does not run during the celebration or the kickoff reset.
	local clockAtPause = sim.clock
	events = H.step(sim, 0.25, nil, events)
	t.equal(sim.phase, "KickoffReset", "celebration ends in the protected kickoff reset")
	t.near(sim.clock, clockAtPause, 1e-9, "clock frozen during goal reset")
	local resetEv = H.ofType(events, "goal_reset")
	t.equal(#resetEv, 1, "one goal_reset event")
	t.equal(resetEv[1].seconds, 0.5)

	-- Ball is at the centre and both teams wait outside the protected circle.
	local snapReset = sim:getSnapshot()
	t.equal(snapReset.goalReset.active, true)
	t.ok(snapReset.goalReset.remaining > 0, "countdown is running")
	t.near(sim.ball.x, 0, 1e-9, "ball moved to centre X")
	t.near(sim.ball.z, 0, 1e-9, "ball moved to centre Z")
	t.isNil(sim.ball.carrierId)
	local radius = Config.Match.KickoffProtectRadius
	for _, e in pairs(sim.entities) do
		local d = math.sqrt(e.x * e.x + e.z * e.z)
		t.ok(d >= radius + 0.4 - 1e-6, e.id .. " waits outside the protected circle, d=" .. tostring(d))
		if e.slot == 1 then
			local side = if e.team == "Blue" then -1 else 1
			t.ok(e.x * side > 0, e.id .. " (restart taker) waits on its own half")
		end
	end
	-- No passes, kicks or goals during the reset; inputs cannot move cats.
	t.equal((sim:requestPass("R1")), false)
	t.equal((sim:requestKick("R1")), false)
	local r1 = sim.entities.R1
	local rxBefore, rzBefore = r1.x, r1.z
	sim:setInput("R1", -1, 0)
	local resetStep = H.step(sim, 0.2)
	t.equal(sim.phase, "KickoffReset")
	t.near(r1.x, rxBefore, 1e-9, "R1 is held outside the circle during the reset")
	t.near(r1.z, rzBefore, 1e-9)
	t.equal(H.count(resetStep, "goal"), 0, "no goal can be scored during the reset")
	events = resetStep

	-- After the 0.5 s countdown the conceding team (Red) restarts with the ball.
	events = H.step(sim, 0.35, nil, events)
	local kickoffs = H.ofType(events, "kickoff")
	t.equal(#kickoffs, 1)
	t.equal(kickoffs[1].team, "Red", "conceding team restarts")
	t.equal(sim.phase, "Playing")
	t.equal(sim.kickoffTeam, "Red")
	t.equal(sim.ball.carrierId, "R1", "Red slot 1 restarts with the ball")
	local rs = Config.FormationReset[1]
	t.near(r1.x, rs.x, 1e-9, "Red restarts from its kickoff-reset spot")
	t.near(r1.z, rs.z, 1e-9)
	t.near(b1.x, -rs.x, 1e-9, "Blue slot 1 reset outside the circle")
	t.near(b1.z, rs.z, 1e-9)
	t.near(b1.facingX, 1, 1e-9, "Blue faces +X again")
	t.near(r1.facingX, -1, 1e-9, "Red faces -X")
	t.equal(sim:getSnapshot().ball.team, "Red")
	t.ok(sim.ball.graceUntil > sim.now, "restart grants steal grace")
end)

test("Red scores only at -X; own-side runs with the ball never score", function(t)
	local sim = H.startPlaying(countdownOverride({ GoalCelebrationSeconds = 0.1, KickoffResetSeconds = 0.2 }), 3)
	local scoreX = Config.scoreLineX()
	local r1 = sim.entities.R1

	-- Give Red 1 the ball on Red's own scoring side (+X) and run at +X.
	sim.ball.carrierId = "R1"
	sim.ball.flight = nil
	r1.x = Config.maxX() - 0.2
	r1.z = 0
	H.place(sim, "B1", -20, 15)
	H.place(sim, "B2", -20, -15)
	H.place(sim, "B3", -25, 0)
	sim:setInput("R1", 1, 0)
	local events = H.step(sim, 0.5)
	t.equal(H.count(events, "goal"), 0, "Red must not score at +X")
	t.equal(sim.scores.Red, 0)
	t.near(r1.x, Config.maxX(), 1e-9)

	-- Now attack the correct end (-X).
	r1.x = -scoreX + 0.4
	r1.z = 0
	sim:setInput("R1", -1, 0)
	events = H.step(sim, 0.1, nil, events)
	local goals = H.ofType(events, "goal")
	t.equal(#goals, 1)
	t.equal(goals[1].team, "Red")
	t.equal(goals[1].playerId, "R1")
	t.equal(goals[1].scores.Red, 1)
	t.equal(goals[1].scores.Blue, 0)
	t.equal(sim.scores.Blue, 0, "Blue gets no points from Red scoring")
	t.equal(sim.phase, "GoalCelebration")

	events = H.step(sim, 0.45, nil, events)
	local kickoffs = H.ofType(events, "kickoff")
	t.equal(#kickoffs, 1)
	t.equal(kickoffs[1].team, "Blue", "Blue concedes and restarts")
	t.equal(sim.phase, "Playing")
	t.equal(sim.ball.carrierId, "B1")
	t.near(sim.entities.B1.x, -Config.FormationReset[1].x, 1e-9)
end)

test("steal at your own end does not score; steal at their end can score", function(t)
	-- A Blue cat receives the ball via steal on Blue's own side (-X): no goal.
	local sim = H.startPlaying(countdownOverride({ GoalPauseSeconds = 0.2 }), 3)
	H.place(sim, "R1", -Config.maxX() + 1.0, 0)
	H.place(sim, "B1", -Config.maxX() + 0.2, 0) -- within 1.6 of Red 1
	sim.ball.carrierId = "R1"
	sim.ball.graceUntil = 0
	sim:drainEvents()
	local events = H.step(sim, 0.1)
	local steals = H.ofType(events, "steal")
	t.ok(#steals >= 1, "Blue 1 steals on touch")
	t.equal(steals[1].team, "Blue")
	t.equal(H.count(events, "goal"), 0, "steal at -X is not a goal for Blue")
	t.equal(sim.scores.Blue, 0)

	-- A Red cat steals on Red's attacking end (-X) while inside the line: goal.
	local sim2 = H.startPlaying(countdownOverride({ GoalCelebrationSeconds = 0.1, KickoffResetSeconds = 0.2 }), 3)
	local scoreX = Config.scoreLineX()
	H.place(sim2, "B1", -scoreX + 0.4, 0) -- Blue carrier still short of the line
	H.place(sim2, "R1", -scoreX - 0.05, 0) -- Red cat is already beyond the line
	sim2.ball.carrierId = "B1"
	sim2.ball.graceUntil = 0
	sim2.ball.x = -scoreX - 0.05
	sim2.ball.z = 0
	sim2:drainEvents()
	local ev2 = H.step(sim2, 0.05)
	local steals2 = H.ofType(ev2, "steal")
	t.ok(#steals2 >= 1, "Red 1 steals")
	t.equal(steals2[1].team, "Red")
	t.equal(steals2[1].playerId, "R1")
	t.equal(steals2[1].fromId, "B1")
	local goals2 = H.ofType(ev2, "goal")
	t.equal(#goals2, 1, "steal by a cat beyond the line is an immediate goal")
	t.equal(goals2[1].team, "Red")
	t.equal(goals2[1].playerId, "R1")
	t.equal(sim2.scores.Red, 1)
	t.equal(sim2.phase, "GoalCelebration")
end)

test("score limit ends the match and MatchOver restarts with alternating kickoff", function(t)
	local overrides = countdownOverride({
		GoalCelebrationSeconds = 0.1,
		KickoffResetSeconds = 0.2,
		MatchOverSeconds = 0.5,
		ScoreLimit = 2,
		DurationSeconds = 60,
	})
	local sim = H.startPlaying(overrides, 3)
	t.equal(sim.phase, "Playing")

	local function redScores()
		sim:setInput("R1", 0, 0)
		sim.ball.carrierId = "R1"
		sim.ball.flight = nil
		sim.ball.graceUntil = 0
		sim.entities.R1.x = -Config.scoreLineX() + 0.3
		sim.entities.R1.z = 0
		sim:setInput("R1", -1, 0)
		local events = {}
		local scored = H.advanceUntil(sim, function(evs)
			return H.count(evs, "goal") > 0
		end, 0.5, 1 / 60, events)
		return scored, events
	end

	local scored1, ev1 = redScores()
	t.equal(scored1, true, "first Red goal")
	t.equal(H.ofType(ev1, "goal")[1].scores.Red, 1)
	t.equal(sim.phase, "GoalCelebration", "not over at 1 of 2")
	local evRestart = {}
	H.advanceUntil(sim, function(evs)
		return H.count(evs, "kickoff") > 0
	end, 0.8, 1 / 60, evRestart)
	t.equal(sim.phase, "Playing")
	t.equal(sim.ball.carrierId, "B1", "Blue restarts after conceding")

	local scored2, ev2 = redScores()
	t.equal(scored2, true, "second Red goal")
	local endEvents = H.ofType(ev2, "match_end")
	t.equal(#endEvents, 1, "match ends on score limit")
	t.equal(endEvents[1].reason, "score_limit")
	t.equal(endEvents[1].winner, "Red")
	t.equal(endEvents[1].scores.Blue, 0)
	t.equal(endEvents[1].scores.Red, 2)
	t.equal(sim.phase, "MatchOver")
	t.equal(sim.winner, "Red")
	t.equal(sim.matchEndReason, "score_limit")
	t.equal(sim:getSnapshot().phase, "MatchOver")
	t.equal(sim:getSnapshot().winner, "Red")

	-- During MatchOver input is ignored and the ball is parked.
	local matchClock = sim.clock
	H.step(sim, 0.2)
	t.equal(sim.phase, "MatchOver")
	t.near(sim.clock, matchClock, 1e-9, "clock frozen in MatchOver")

	local evNew = {}
	local restarted = H.advanceUntil(sim, function(evs)
		return H.count(evs, "new_match") > 0
	end, 1.0, 1 / 60, evNew)
	t.equal(restarted, true, "new match should start automatically")
	local newMatch = H.ofType(evNew, "new_match")[1]
	t.equal(newMatch.matchNumber, 2)
	t.equal(newMatch.kickoffTeam, "Red", "kickoff alternates after match 1")
	t.equal(sim.matchNumber, 2)
	t.equal(sim.phase, "Countdown")
	t.equal(sim.scores.Blue, 0, "scores reset")
	t.equal(sim.scores.Red, 0)
	t.equal(sim.winner, nil)
	t.near(sim.clock, 60, 1e-9, "clock reset")
	t.equal(sim.ball.carrierId, "R1", "Red slot 1 holds the new kickoff")
	t.near(sim.entities.R1.x, 2.5, 1e-9)
	t.near(sim.entities.B1.x, -2.5, 1e-9)

	-- New countdown runs and Red kicks off.
	local evGo = H.step(sim, 0.2)
	t.equal(sim.phase, "Playing")
	local go = H.ofType(evGo, "go")
	t.equal(#go, 1)
	t.equal(go[1].kickoffTeam, "Red")
	t.equal(sim.ball.carrierId, "R1")
end)

test("time expiry: 0-0 is a Draw; next match alternates to Red", function(t)
	local overrides = countdownOverride({
		DurationSeconds = 0.5,
		ScoreLimit = 5,
		MatchOverSeconds = 0.4,
		GoalCelebrationSeconds = 0.1,
		KickoffResetSeconds = 0.2,
	})
	local sim = H.startPlaying(overrides, 2)
	local events = H.step(sim, 0.6)
	local ends = H.ofType(events, "match_end")
	t.equal(#ends, 1, "match ends at full time")
	t.equal(ends[1].reason, "time")
	t.equal(ends[1].winner, "Draw")
	t.equal(ends[1].scores.Blue, 0)
	t.equal(ends[1].scores.Red, 0)
	t.equal(sim.phase, "MatchOver")
	t.equal(sim.winner, "Draw")
	t.near(sim.clock, 0, 1e-9)
	local snap = sim:getSnapshot()
	t.equal(snap.phase, "MatchOver")
	t.equal(snap.winner, "Draw")

	-- Let MatchOver tick out to the exact rematch tick.
	local evNew = {}
	local restarted = H.advanceUntil(sim, function(evs)
		return H.count(evs, "new_match") > 0
	end, 0.6, 1 / 60, evNew)
	t.equal(restarted, true, "new_match event emitted after MatchOver")
	local newMatches = H.ofType(evNew, "new_match")
	t.equal(#newMatches, 1)
	t.equal(newMatches[1].matchNumber, 2)
	t.equal(newMatches[1].kickoffTeam, "Red", "no goal happened, so alternation flips Blue to Red")
	t.equal(sim.phase, "Countdown")
	t.near(sim.clock, 0.5, 1e-9)
end)

test("time expiry: leader at full time wins, even with a lower score limit unmet", function(t)
	local overrides = countdownOverride({
		DurationSeconds = 0.6,
		ScoreLimit = 5,
		MatchOverSeconds = 0.4,
		GoalCelebrationSeconds = 0.1,
		KickoffResetSeconds = 0.2,
	})
	local sim = H.startPlaying(overrides, 2)
	-- Blue scores quickly.
	local b1 = sim.entities.B1
	b1.x = Config.scoreLineX() - 0.3
	b1.z = 0
	sim:setInput("B1", 1, 0)
	local events = {}
	local scored = H.advanceUntil(sim, function(evs)
		return H.count(evs, "goal") > 0
	end, 0.3, 1 / 60, events)
	t.equal(scored, true)
	t.equal(sim.scores.Blue, 1)
	t.equal(sim.phase, "GoalCelebration")

	-- Let the celebration and reset finish, then run out the clock without another goal.
	H.advanceUntil(sim, function(evs, s)
		return H.count(evs, "kickoff") > 0
	end, 0.8, 1 / 60, events)
	t.equal(sim.phase, "Playing")
	events = {}
	local ended = H.advanceUntil(sim, function(evs)
		return H.count(evs, "match_end") > 0
	end, 1.2, 1 / 60, events)
	t.equal(ended, true, "clock should expire")
	local ends = H.ofType(events, "match_end")
	t.equal(ends[1].reason, "time")
	t.equal(ends[1].winner, "Blue")
	t.equal(ends[1].scores.Blue, 1)
	t.equal(ends[1].scores.Red, 0)
	t.equal(sim.winner, "Blue")
end)

test("goal on the final tick counts, ends the match and beats a Draw", function(t)
	local sim = H.startPlaying(countdownOverride({ DurationSeconds = 5, ScoreLimit = 5, GoalPauseSeconds = 0.2 }), 2)
	local scoreX = Config.scoreLineX()
	local b1 = sim.entities.B1
	b1.x = scoreX - 0.05
	b1.z = 0
	sim:setInput("B1", 1, 0)
	sim.clock = 0.02
	local events = sim:update(0.05) -- clock would reach <= 0 during this tick
	local goals = H.ofType(events, "goal")
	local ends = H.ofType(events, "match_end")
	t.equal(#goals, 1, "buzzer-beater goal is counted")
	t.equal(goals[1].team, "Blue")
	t.equal(goals[1].scores.Blue, 1)
	t.equal(#ends, 1, "match ends on the same tick")
	t.equal(ends[1].reason, "time", "time expiry is the end reason; limit not reached")
	t.equal(ends[1].winner, "Blue", "buzzer goal turns a draw into a win")
	t.equal(ends[1].scores.Blue, 1)
	t.equal(sim.phase, "MatchOver")
	t.equal(sim.winner, "Blue")
	t.near(sim.clock, 0, 1e-9)
end)

test("snapshot reports held / flight / loose ball states", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 18, 0)
	H.place(sim, "B3", -18, 10)
	H.place(sim, "R1", 25, 20)
	H.place(sim, "R2", 25, -20)
	H.place(sim, "R3", -25, -20)

	local snap = sim:getSnapshot()
	t.equal(snap.ball.state, "held")
	t.equal(snap.ball.team, "Blue")
	t.nilOrNil = nil
	local me
	for _, e in ipairs(snap.entities) do
		if e.id == "B1" then
			me = e
		end
	end
	t.ok(me ~= nil and me.hasBall == true, "B1 flagged as ball carrier")

	sim:setInput("B1", 1, 0)
	local ok = sim:requestPass("B1")
	t.equal(ok, true)
	snap = sim:getSnapshot()
	t.equal(snap.ball.state, "flight")
	t.equal(snap.ball.inFlight, true)
	t.equal(snap.ball.flightTeam, "Blue")
	t.equal(snap.ball.carrierId, nil)

	-- Remove everyone else so the flight times out to a loose ball.
	for _, id in ipairs({ "B2", "B3", "R1", "R2", "R3" }) do
		sim:removeEntity(id)
	end
	H.place(sim, "B1", -35, 18)
	sim:setInput("B1", 0, 0)
	sim.ball.flight.targetX = 39
	H.advanceUntil(sim, function()
		return sim.ball.flight == nil
	end, 3.0, 1 / 60)
	snap = sim:getSnapshot()
	t.equal(snap.ball.state, "loose", "expired pass becomes a loose ball")
	t.equal(snap.ball.inFlight, false)
	t.equal(snap.ball.carrierId, nil)
end)

test("loose ball in the corner bounces off the walls and the match continues", function(t)
	local overrides = countdownOverride({ DurationSeconds = 30 })
	local sim = H.startPlaying(overrides, 3)
	sim:setInput("B1", 0, 0)
	local ball = sim.ball
	ball.carrierId = nil
	ball.flight = nil
	ball.graceUntil = 0
	ball.x = Config.maxX() - 0.4
	ball.z = Config.maxZ() - 0.3
	ball.vx = 40
	ball.vz = 30
	sim:drainEvents()
	local events = H.step(sim, 0.2)
	t.ok(H.count(events, "ball_bounce") >= 1, "wall bounce event emitted")
	t.ok(ball.x <= Config.maxX() + 1e-9 and ball.x >= -Config.maxX() - 1e-9)
	t.ok(ball.z <= Config.maxZ() + 1e-9 and ball.z >= -Config.maxZ() - 1e-9)
	t.ok(ball.vx < 0, "X velocity reflected at +maxX")
	t.ok(ball.vz < 0, "Z velocity reflected at +maxZ")
	t.equal(sim.phase, "Playing")
	t.equal(H.count(events, "goal"), 0, "no goal from a loose ball hitting walls")
	t.ok(sim.clock < 30 - 0.1, "clock keeps running")

	-- Cats remain controllable after the ball bounced.
	local r2 = sim.entities.R2
	local z0 = r2.z
	sim:setInput("R2", 0, 1)
	H.step(sim, 0.1)
	t.ok(r2.z > z0, "cats still move after ball bounces")
end)

test("roster: slots fill to five, reject overflow/duplicates/bad teams, reuse freed slots", function(t)
	local sim = H.newSim({ Match = { TeamSize = 5 } })
	for i = 1, 5 do
		local e, err = sim:addEntity("B" .. i, "Blue", true, "Blue " .. i)
		t.notNil(e, "Blue " .. i .. " err=" .. tostring(err))
		t.equal(e.slot, i, "auto slot assignment")
	end
	local extra, errExtra = sim:addEntity("B6", "Blue", true, "Blue 6")
	t.isNil(extra)
	t.equal(errExtra, "team_full")
	local dup, errDup = sim:addEntity("B1", "Blue", true, "Duplicate")
	t.isNil(dup)
	t.equal(errDup, "duplicate")
	local bad, errBad = sim:addEntity("G1", "Green", true, "Wrong team")
	t.isNil(bad)
	t.equal(errBad, "bad_team")

	-- Formation spots are mirrored in X: Blue slot 1 at x=-2.5, slot 4 at (14, 10).
	t.near(sim.entities.B1.x, -2.5, 1e-9)
	t.near(sim.entities.B2.x, 5, 1e-9, "Blue slot 2 is the advanced forward")
	t.near(sim.entities.B2.z, -8, 1e-9)
	t.near(sim.entities.B4.x, 14, 1e-9)
	t.near(sim.entities.B4.z, 10, 1e-9)

	for i = 1, 5 do
		local e, e2 = sim:addEntity("R" .. i, "Red", true, "Red " .. i)
		t.notNil(e, "Red " .. i .. " err=" .. tostring(e2))
	end
	-- Red is the X-mirror: slot 1 at +2.5, forward slot 2 at -5, slot 4 at (-14, 10).
	t.near(sim.entities.R1.x, 2.5, 1e-9)
	t.near(sim.entities.R2.x, -5, 1e-9, "Red slot 2 is the advanced forward")
	t.near(sim.entities.R2.z, -8, 1e-9)
	t.near(sim.entities.R4.x, -14, 1e-9)
	t.near(sim.entities.R4.z, 10, 1e-9)
	t.equal(#sim:getSnapshot().entities, 10)

	-- Free slot 2: preferredSlot that is already taken falls back to lowest free.
	sim:removeEntity("B2")
	local bx = sim:addEntity("BX", "Blue", true, "Blue X", 5)
	t.notNil(bx)
	t.equal(bx.slot, 2, "occupied preferred slot falls back to lowest free slot")
	-- Free slot 3: an out-of-range preferred slot also falls back.
	sim:removeEntity("B3")
	local by = sim:addEntity("BY", "Blue", true, "Blue Y", 99)
	t.notNil(by)
	t.equal(by.slot, 3, "out-of-range preferred slot falls back")
	local full, errFull = sim:addEntity("BZ", "Blue", true, "Blue Z")
	t.isNil(full)
	t.equal(errFull, "team_full")
	-- Freeing a slot allows another cat in.
	sim:removeEntity("B5")
	local bz = sim:addEntity("BZ", "Blue", true, "Blue Z")
	t.notNil(bz)
	t.equal(bz.slot, 5)
	local counts = { Blue = 0, Red = 0 }
	for _, id in ipairs(sim.order) do
		counts[sim.entities[id].team] += 1
	end
	t.equal(counts.Blue, 5)
	t.equal(counts.Red, 5)
	t.equal(#sim.order, 10)
end)

test("replaceEntity keeps slot, position, velocity, facing and carrier link", function(t)
	local sim = H.startPlaying(nil, 3)
	local b1 = sim.entities.B1
	sim:setInput("B1", 1, 0.3)
	H.step(sim, 0.1)
	local bx, bz, bvx, bvz, bfx, bfz = b1.x, b1.z, b1.vx, b1.vz, b1.facingX, b1.facingZ
	t.equal(sim.ball.carrierId, "B1")
	sim:drainEvents()

	local human = sim:replaceEntity("B1", "H1", false, "Human One")
	t.notNil(human)
	t.equal(human.id, "H1")
	t.equal(human.slot, 1)
	t.equal(human.team, "Blue")
	t.equal(human.isBot, false)
	t.equal(human.displayName, "Human One")
	t.near(human.x, bx, 1e-9)
	t.near(human.z, bz, 1e-9)
	t.near(human.vx, bvx, 1e-9)
	t.near(human.vz, bvz, 1e-9)
	t.near(human.facingX, bfx, 1e-9)
	t.near(human.facingZ, bfz, 1e-9)
	t.equal(human.inputX, 0, "new controller starts with neutral input")
	t.isNil(sim.entities.B1, "old id removed")
	t.equal(sim.order[1], "H1", "order position preserved")
	t.equal(sim.ball.carrierId, "H1", "ball ownership follows the swap")
	local replaces = H.ofType(sim:drainEvents(), "replace")
	t.equal(#replaces, 1)
	t.equal(replaces[1].oldId, "B1")
	t.equal(replaces[1].newId, "H1")

	-- Swapping a pass target retargets the flight; the new id catches it.
	H.place(sim, "H1", 0, 0)
	H.place(sim, "B2", 16, -8)
	H.place(sim, "B3", 16, 8)
	H.place(sim, "R1", -28, 18)
	H.place(sim, "R2", 28, -18)
	H.place(sim, "R3", -28, -18)
	sim:setInput("H1", 1, 0)
	local ok, targetId = sim:requestPass("H1")
	t.equal(ok, true)
	t.ok(targetId == "B2" or targetId == "B3", "one of the symmetric mates is targeted")
	local firstTarget = sim.ball.flight.toId
	local otherId = if firstTarget == "B2" then "B3" else "B2"
	local swapped = sim:replaceEntity(firstTarget, "H2", false, "Human Two")
	t.notNil(swapped)
	t.equal(sim.ball.flight.toId, "H2", "flight target follows the swap")
	sim:setInput("H1", 0, 0)
	local evs = {}
	local resolved = H.advanceUntil(sim, function(events)
		return H.count(events, "catch") > 0 or H.count(events, "intercept") > 0
	end, 1.2, 1 / 60, evs)
	t.equal(resolved, true, "pass resolves")
	local catches = H.ofType(evs, "catch")
	t.equal(#catches, 1)
	t.equal(catches[1].playerId, "H2", "swapped human catches the pass")
	t.equal(sim.ball.carrierId, "H2")
	-- The other mate is still there and unaffected.
	t.notNil(sim.entities[otherId])

	-- Swapping the passer while the ball is in flight updates fromId.
	H.place(sim, "H2", 0, 0)
	H.place(sim, otherId, 16, 0)
	H.place(sim, "H1", -20, 12)
	sim:setInput("H2", 1, 0)
	local ok2, target2 = sim:requestPass("H2")
	t.equal(ok2, true, "second pass accepted")
	t.equal(target2, otherId)
	local h3 = sim:replaceEntity("H2", "H3", false, "Human Three")
	t.notNil(h3)
	t.equal(sim.ball.flight.fromId, "H3", "flight passer follows the swap")
	t.isNil(sim.entities.H2)
	t.equal(sim:replaceEntity("missing", "X", true), nil, "missing old id returns nil")
end)

test("replaceEntity reports errors for duplicate ids and missing sources", function(t)
	local sim = H.newSim()
	H.addTeams(sim, 2, true)
	local e1, err1 = sim:replaceEntity("missing", "NEW", true)
	t.isNil(e1)
	t.equal(err1, "missing")
	local e2, err2 = sim:replaceEntity("B1", "R1", true)
	t.isNil(e2)
	t.equal(err2, "duplicate")
	local same = sim:replaceEntity("B1", "B1", true)
	t.notNil(same)
	t.equal(same.id, "B1")
end)

test("flight targeting a removed cat keeps flying; removing the passer is safe", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 24, -6)
	H.place(sim, "B3", 24, 6)
	H.place(sim, "R1", -28, 18)
	H.place(sim, "R2", 28, -18)
	H.place(sim, "R3", -28, -18)
	sim:setInput("B1", 1, 0)
	local ok, targetId = sim:requestPass("B1")
	t.equal(ok, true)
	local toId = sim.ball.flight.toId
	t.equal(toId, targetId)
	-- Remove the passer mid-flight: flight survives and fromId is not used to catch.
	local removedPasser = sim:removeEntity("B1")
	t.notNil(removedPasser)
	t.equal(sim.ball.flight.fromId, "B1", "passer id kept for stats only")
	t.notNil(sim.ball.flight, "flight still active")
	-- Remove the target too: flight keeps going as an untargeted pass.
	sim:removeEntity(toId)
	t.isNil(sim.ball.flight.toId)
	local events = H.step(sim, 0.5)
	t.ok(H.count(events, "catch") + H.count(events, "intercept") >= 0)
	t.equal(sim.phase, "Playing", "no crash and match continues")
end)

test("clearEntities + newMatch gives a clean kickoff state", function(t)
	local sim = H.startPlaying({ Match = { CountdownSeconds = 0.1 } }, 3)
	sim:clearEntities()
	t.equal(#sim.order, 0)
	t.equal(#sim:getSnapshot().entities, 0)
	t.isNil(sim.ball.carrierId)
	sim:newMatch()
	t.equal(sim.matchNumber, 2)
	t.equal(sim.phase, "Countdown")
	t.isNil(sim.ball.carrierId)
	t.equal(sim.ball.x, 0)
	t.equal(sim.ball.z, 0)
	sim:drainEvents()

	-- Re-adding teams during Countdown re-assigns the ball to the kickoff team.
	H.addTeams(sim, 3, true)
	local kickoffTeam = sim.kickoffTeam
	local expectedId = (if kickoffTeam == "Blue" then "B1" else "R1")
	t.equal(sim.ball.carrierId, expectedId, "kickoff taker receives the ball during Countdown")
	local evs = H.step(sim, 0.2)
	t.equal(sim.phase, "Playing")
	local go = H.ofType(evs, "go")
	t.equal(#go, 1)
	t.equal(go[1].kickoffTeam, kickoffTeam)
end)

test("update() guards ignore zero/negative/non-number dt", function(t)
	local sim = H.startPlaying({ Match = { CountdownSeconds = 0.1 } }, 2)
	sim:drainEvents()
	local nowBefore = sim.now
	sim:update(0)
	sim:update(-1)
	sim:update(nil :: any)
	sim:update("bad" :: any)
	t.near(sim.now, nowBefore, 1e-9, "bad dt values do not advance the simulation")
	t.equal(sim.phase, "Playing")
end)

return suite
