-- Spec: Goal Celebration & Kickoff Reset (Master Specification §15).
-- Playing -> GoalCelebration -> KickoffReset (protected centre, 3 s server
-- countdown) -> Playing. Covers both teams, duplicate-goal prevention,
-- protection enforcement, fairness of reset spots, 1v1..5v5, roster changes
-- during the reset and the match-ending goal shortcut.

local Config = require("../src/shared/Config")
local H = require("./helpers")

local suite = { name = "Goal celebration & kickoff reset", tests = {} }
local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

-- Gives Blue or Red slot 1 the ball at its attacking line and lets it score.
local function scoreFor(sim, team)
	local id = if team == "Blue" then "B1" else "R1"
	local e = sim.entities[id]
	local line = Config.scoreLineX()
	sim.ball.carrierId = id
	sim.ball.flight = nil
	sim.ball.kick = nil
	sim.ball.graceUntil = 0
	e.x = (if team == "Blue" then line - 0.3 else -line + 0.3)
	e.z = 0
	sim:setInput(id, if team == "Blue" then 1 else -1, 0)
	local events = {}
	local ok = H.advanceUntil(sim, function(evs)
		return H.count(evs, "goal") > 0
	end, 0.4, 1 / 60, events)
	assert(ok, "expected a goal for " .. team)
	return events
end

test("Full sequence: Playing -> GoalCelebration -> KickoffReset (3s) -> Playing", function(t)
	local sim = H.startPlaying(nil, 3)
	t.equal(sim.phase, "Playing")
	local goalEvents = scoreFor(sim, "Blue")
	local goals = H.ofType(goalEvents, "goal")
	t.equal(#goals, 1, "exactly one goal is awarded")
	t.equal(sim.scores.Blue, 1)
	t.equal(sim.phase, "GoalCelebration")
	local snap = sim:getSnapshot()
	t.equal(snap.scores.Blue, 1, "scoreboard updates at once")
	t.equal(snap.goalReset.celebrating, true)
	t.equal(snap.goalReset.active, false)
	t.equal(snap.goalReset.scorer, "Blue")
	t.equal(snap.goalReset.seconds, 3)
	t.equal(snap.goalReset.kickoffTeam, "Red")

	-- Duplicate scoring: the parked ball cannot score again during celebration.
	local dup = H.step(sim, Config.Match.GoalCelebrationSeconds - 0.05)
	t.equal(H.count(dup, "goal"), 0, "no duplicate goal during celebration")
	t.equal(sim.scores.Blue, 1)

	-- Celebration ends -> KickoffReset starts once.
	local resetEvents = H.step(sim, 0.1)
	t.equal(sim.phase, "KickoffReset")
	local resets = H.ofType(resetEvents, "goal_reset")
	t.equal(#resets, 1, "one goal_reset event per goal")
	t.equal(resets[1].seconds, 3)
	t.equal(resets[1].radius, Config.Match.KickoffProtectRadius)
	local resetSnap = sim:getSnapshot()
	t.equal(resetSnap.goalReset.active, true)
	t.near(resetSnap.goalReset.remaining, 3, 0.12, "3 s countdown starts")
	local clockAtReset = sim.clock
	t.near(sim.ball.x, 0, 1e-9, "ball at centre X")
	t.near(sim.ball.z, 0, 1e-9, "ball at centre Z")
	t.near(sim.ball.vx, 0, 1e-9)
	t.near(sim.ball.vz, 0, 1e-9)
	t.isNil(sim.ball.carrierId, "nobody holds the ball during the reset")

	-- Countdown ticks down and never restarts twice.
	local midEvents = H.step(sim, 1.5)
	t.equal(H.count(midEvents, "goal_reset"), 0, "no second reset timer")
	t.equal(sim.phase, "KickoffReset")
	t.near(sim:getSnapshot().goalReset.remaining, 1.5, 0.1)
	t.near(sim.clock, clockAtReset, 1e-6, "match clock is frozen during the reset")

	-- Protection: every cat stays outside the protected circle, on its half of
	-- the centre line for the restart taker, and spacing is fair (both teams
	-- use identical mirrored spots).
	local radius = Config.Match.KickoffProtectRadius
	for _, e in pairs(sim.entities) do
		local d = math.sqrt(e.x * e.x + e.z * e.z)
		t.ok(d >= radius + 0.4 - 1e-6, e.id .. " outside protected circle, d=" .. tostring(d))
	end
	for slot = 1, 3 do
		local b, r = sim.entities["B" .. slot], sim.entities["R" .. slot]
		t.near(b.x, -r.x, 1e-9, "slot " .. slot .. " mirrored fairly in X")
		t.near(b.z, r.z, 1e-9, "slot " .. slot .. " mirrored fairly in Z")
	end
	t.ok(sim.entities.R1.x > 0 and sim.entities.B1.x < 0, "restart takers wait on their own halves")

	-- Protection is server-side: teleporting a cat inside the circle is undone,
	-- and movement input is ignored.
	local b2 = sim.entities.B2
	b2.x = 0.5
	b2.z = 0.2
	sim:setInput("B2", 1, 0)
	local held = H.step(sim, 0.05)
	t.ok(math.sqrt(b2.x * b2.x + b2.z * b2.z) >= radius + 0.4 - 1e-6, "teleported cat is pushed out of the shield")
	t.equal(H.count(held, "goal"), 0)
	t.equal((sim:requestPass("R1")), false, "passing is rejected during the reset")
	t.equal((sim:requestKick("R1")), false, "kicking is rejected during the reset")

	-- Countdown reaches zero: protection drops, the conceding team restarts, play resumes.
	local endEvents = H.step(sim, 1.55)
	local kickoffs = H.ofType(endEvents, "kickoff")
	t.equal(#kickoffs, 1, "one kickoff event after the reset")
	t.equal(kickoffs[1].team, "Red", "conceding team restarts")
	t.equal(sim.phase, "Playing")
	t.equal(sim.ball.carrierId, "R1")
	t.equal(sim:getSnapshot().goalReset.active, false)
	t.equal(sim:getSnapshot().goalReset.celebrating, false)
	t.ok(sim.ball.graceUntil > sim.now, "restart grants steal grace")
end)

test("Both teams can score and repeated goals always reset the same way", function(t)
	local sim = H.startPlaying(nil, 2)
	local order = { "Blue", "Red", "Red", "Blue" }
	local expected = { Blue = 0, Red = 0 }
	for i, team in ipairs(order) do
		-- Wait out the reset from the previous goal.
		if i > 1 then
			local ok = H.advanceUntil(sim, function(_, s)
				return s.phase == "Playing"
			end, 5, 1 / 60)
			t.equal(ok, true, "play resumes before goal " .. i)
		end
		scoreFor(sim, team)
		expected[team] += 1
		t.equal(sim.phase, "GoalCelebration", "goal " .. i .. " celebrates")
		t.equal(sim.scores.Blue, expected.Blue)
		t.equal(sim.scores.Red, expected.Red)
		local resets = H.ofType(H.step(sim, Config.Match.GoalCelebrationSeconds + 0.1), "goal_reset")
		t.equal(#resets, 1, "goal " .. i .. " starts one kickoff reset")
		t.equal(sim.phase, "KickoffReset")
		t.near(sim.ball.x, 0, 1e-9, "goal " .. i .. " puts the ball at centre")
		local kickTeam = if team == "Blue" then "Red" else "Blue"
		t.equal(sim:getSnapshot().goalReset.kickoffTeam, kickTeam, "conceding side restarts")
	end
end)

test("All five modes (1v1 to 5v5) support the goal reset with fair spacing", function(t)
	for _, size in ipairs({ 1, 2, 3, 4, 5 }) do
		local sim = H.startPlaying(nil, size)
		scoreFor(sim, "Blue")
		local evs = H.step(sim, Config.Match.GoalCelebrationSeconds + 0.1)
		t.equal(sim.phase, "KickoffReset", size .. "v" .. size .. ": in KickoffReset")
		t.equal(#H.ofType(evs, "goal_reset"), 1)
		local radius = Config.Match.KickoffProtectRadius
		for _, id in ipairs(sim.order) do
			local e = sim.entities[id]
			local d = math.sqrt(e.x * e.x + e.z * e.z)
			t.ok(d >= radius + 0.4 - 1e-6, string.format("%dv%d: %s outside shield (%.2f)", size, size, id, d))
		end
		-- Pairwise spacing: no two cats start on the same spot.
		for i = 1, #sim.order do
			for j = i + 1, #sim.order do
				local a, b = sim.entities[sim.order[i]], sim.entities[sim.order[j]]
				local d = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
				t.ok(d >= 2.0, string.format("%dv%d: %s and %s are spaced (%.2f)", size, size, a.id, b.id, d))
			end
		end
		local clockAtReset = sim.clock
		local ok = H.advanceUntil(sim, function(_, s)
			return s.phase == "Playing"
		end, 4, 1 / 60)
		t.equal(ok, true, size .. "v" .. size .. ": resumes after the countdown")
		t.near(sim.clock, clockAtReset, 1e-6, size .. "v" .. size .. ": clock resumes from the frozen value")
	end
end)

test("Roster changes during the reset never freeze or duplicate the ball", function(t)
	local sim = H.startPlaying(nil, 3)
	scoreFor(sim, "Blue")
	H.step(sim, Config.Match.GoalCelebrationSeconds + 0.1)
	t.equal(sim.phase, "KickoffReset")

	-- A player leaves and is replaced by a bot mid-reset; the restart taker is
	-- swapped to a new id, and a fresh cat joins inside the shield.
	local newEntity = sim:replaceEntity("R1", "RBOT_1", true, "Bot [BOT]")
	t.notNil(newEntity, "replaceEntity works during the reset")
	local joined = sim:addEntity("LATE", "Red", false, "Late", 4)
	t.notNil(joined, "a late joiner can be added during the reset")
	local joinedBlue = sim:addEntity("LATEB", "Blue", false, "Late Blue", 4)
	t.notNil(joinedBlue)

	local ok = H.advanceUntil(sim, function(_, s)
		return s.phase == "Playing"
	end, 4, 1 / 60)
	t.equal(ok, true, "the reset finishes even with roster changes")
	t.equal(sim.ball.carrierId, "RBOT_1", "restart hands the ball to the swapped entity")
	t.equal(sim.ball.flight, nil)
	t.equal(sim.ball.kick, nil)
	t.equal(sim.scores.Blue, 1, "score unchanged by the roster changes")
	t.ok(math.sqrt(sim.entities.LATE.x ^ 2 + sim.entities.LATE.z ^ 2) >= 3, "late joiner was kept out of the shield")
end)

test("A goal that ends the match skips the kickoff reset", function(t)
	local overrides = { Match = { CountdownSeconds = 0.1, ScoreLimit = 1, DurationSeconds = 60 } }
	local sim = H.startPlaying(overrides, 2)
	scoreFor(sim, "Red")
	t.equal(sim.phase, "MatchOver")
	t.equal(sim.scores.Red, 1)
	t.equal(sim.winner, "Red")
	local snap = sim:getSnapshot()
	t.equal(snap.goalReset.active, false)
	t.equal(snap.goalReset.celebrating, false)
	local evs = H.step(sim, 0.5)
	t.equal(H.count(evs, "goal_reset"), 0, "no reset after the final whistle")
	t.equal(H.count(evs, "goal"), 0, "no duplicate goal on the match-ending score")
end)

return suite
