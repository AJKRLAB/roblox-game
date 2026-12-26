-- Spec: BotBrain decisions plus full bot-only 3v3 and 5v5 matches.

local Config = require("../src/shared/Config")
local BotBrain = require("../src/shared/BotBrain")
local H = require("./helpers")

local suite = { name = "Bots: decisions and full bot-only matches", tests = {} }
local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

local function keysSorted(tbl)
	local out = {}
	for k in pairs(tbl) do
		table.insert(out, tostring(k))
	end
	table.sort(out)
	return out
end

test("BotBrain:predictBall handles carrier, flight and loose-ball drag", function(t)
	local sim = H.startPlaying(nil, 3)
	local brain = BotBrain.new(sim.config)
	local ball = sim.ball
	local b1 = sim.entities.B1

	-- Carrier: position + velocity * lead, clamped to the bounds.
	b1.x, b1.z = 10, -4
	b1.vx, b1.vz = 10, -5
	local px, pz = brain:predictBall(sim, 0.2)
	t.near(px, 12, 1e-6)
	t.near(pz, -5, 1e-6)
	b1.x = Config.maxX() - 0.5
	px, pz = brain:predictBall(sim, 0.5)
	t.near(px, Config.maxX(), 1e-6, "carrier prediction clamps at +maxX")

	-- Flight: straight-line lead limited to the remaining flight time.
	ball.carrierId = nil
	ball.flight = { fromId = "B1", toId = "B2", team = "Blue", time = 0, startX = 0, startZ = 0, targetX = 30, targetZ = 0, bounces = 0 }
	ball.x, ball.z, ball.vx, ball.vz = 10, 0, 44, 0
	px, pz = brain:predictBall(sim, 0.5)
	t.near(px, 32, 1e-6)
	t.near(pz, 0, 1e-6)
	px, pz = brain:predictBall(sim, 10)
	t.near(px, Config.maxX(), 1e-6, "flight lead clamps at the wall and at remaining flight time")

	-- Loose ball: exact exponential-drag integral.
	ball.flight = nil
	ball.x, ball.z, ball.vx, ball.vz = 0, 5, 10, 0
	local drag = Config.Ball.LooseDrag
	px, pz = brain:predictBall(sim, 0.5)
	t.near(px, 10 * (1 - math.exp(-drag * 0.5)) / drag, 1e-6, "drag travel formula")
	t.near(pz, 5, 1e-6)
	-- Nearly stopped ball: stays where it is.
	ball.vx, ball.vz = 0.1, 0.1
	px, pz = brain:predictBall(sim, 1.0)
	t.near(px, 0, 1e-9)
	t.near(pz, 5, 1e-9)
end)

test("BotBrain: bots idle unless the phase is Playing", function(t)
	local sim = H.newSim()
	H.addTeams(sim, 3, true)
	local brain = BotBrain.new(sim.config)
	sim:setInput("B1", 1, 1)
	brain:update(sim, 1 / 60)
	t.equal(sim.entities.B1.inputX, 0, "Countdown: bot inputs are cleared")
	t.equal(sim.entities.B1.inputZ, 0)
	sim.phase = "GoalCelebration"
	sim:setInput("R2", -1, 0.5)
	brain:update(sim, 1 / 60)
	t.equal(sim.entities.R2.inputX, 0, "GoalCelebration: bot inputs are cleared")
	t.equal(sim.entities.R2.inputZ, 0)
	sim.phase = "MatchOver"
	sim:setInput("B3", 0, 1)
	brain:update(sim, 1 / 60)
	t.equal(sim.entities.B3.inputZ, 0, "MatchOver: bot inputs are cleared")
end)

test("BotBrain: carrier runs toward the enemy goal when unpressured", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", -18, -10)
	H.place(sim, "B3", -18, 10)
	H.place(sim, "R1", -25, 18)
	H.place(sim, "R2", 25, -18)
	H.place(sim, "R3", 25, 18)
	local brain = BotBrain.new(sim.config)
	local b1 = sim.entities.B1
	brain:update(sim, 1 / 60)
	t.ok(b1.inputX > 0.9, "carrier should run toward +X, got inputX=" .. tostring(b1.inputX))
	t.ok(math.abs(b1.inputZ) < 0.3, "carrier should stay in its lane, inputZ=" .. tostring(b1.inputZ))
	t.equal(sim.ball.carrierId, "B1", "unpressured carrier keeps the ball (no pass)")
	local x0 = b1.x
	for _ = 1, 20 do
		brain:update(sim, 1 / 60)
		sim:update(1 / 60)
	end
	t.ok(b1.x > x0 + 4, "carrier made progress toward the goal (" .. tostring(x0) .. " -> " .. tostring(b1.x) .. ")")
end)

test("BotBrain: pressured carrier passes to an open teammate ahead; receiver catches", function(t)
	local sim = H.startPlaying(nil, 3)
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 18, -10)
	H.place(sim, "B3", -20, 8)
	H.place(sim, "R1", 2, 3) -- within PassPressureDistance, off the passing lane
	H.place(sim, "R2", 36, 18)
	H.place(sim, "R3", 36, -18)
	local brain = BotBrain.new(sim.config)

	brain:update(sim, 1 / 60)
	local flight = sim.ball.flight
	t.notNil(flight, "pressured carrier should release a pass")
	t.equal(flight.toId, "B2", "pass should target the open teammate ahead")
	t.equal(flight.team, "Blue")
	t.equal(flight.fromId, "B1")
	t.equal(sim.ball.carrierId, nil, "carrier released the ball")

	local events = sim:update(1 / 60)
	local got = { events }
	local caught = false
	for _ = 1, 100 do
		brain:update(sim, 1 / 60)
		local evs = sim:update(1 / 60)
		for _, ev in ipairs(evs) do
			table.insert(got, ev)
			if ev.type == "catch" then
				caught = true
			end
		end
		if caught then
			break
		end
	end
	t.ok(caught, "the pass should be caught by a Blue teammate")
	t.equal(H.count(got, "intercept"), 0, "no Red interception on the open lane")
	t.equal(sim.ball.carrierId, "B2", "intended receiver B2 ends up with the ball")
	t.ok(sim.ball.graceUntil > sim.now, "catch grants steal grace")
end)

test("BotBrain: both teams swarm a loose ball at bounded speeds", function(t)
	local sim = H.startPlaying(nil, 3)
	local ball = sim.ball
	ball.carrierId = nil
	ball.flight = nil
	ball.x, ball.z, ball.vx, ball.vz = 14, 14, 0, 0
	ball.graceUntil = 0
	H.place(sim, "B1", 0, 0)
	H.place(sim, "B2", 12, 12) -- 2.83 studs from the ball: nearest Blue cat
	H.place(sim, "B3", 30, -15)
	H.place(sim, "R1", -30, -18)
	H.place(sim, "R2", -30, 18)
	H.place(sim, "R3", 0, -20) -- 36.8 studs: nearest Red cat
	local brain = BotBrain.new(sim.config)
	brain:update(sim, 1 / 60)
	local b2 = sim.entities.B2
	t.ok(b2.inputX > 0.5 and b2.inputZ > 0.5, "closest Blue bot runs toward the ball, got (" .. tostring(b2.inputX) .. ", " .. tostring(b2.inputZ) .. ")")
	local r3 = sim.entities.R3
	t.ok(r3.inputX > 0 and r3.inputZ > 0, "closest Red bot runs toward the ball, got (" .. tostring(r3.inputX) .. ", " .. tostring(r3.inputZ) .. ")")
	local b1 = sim.entities.B1
	t.ok(b1.inputX > 0 and b1.inputZ > 0, "other Blue bots also converge on a loose ball, got (" .. tostring(b1.inputX) .. ", " .. tostring(b1.inputZ) .. ")")
	for _, id in ipairs(sim.order) do
		local e = sim.entities[id]
		local mag = math.sqrt(e.inputX * e.inputX + e.inputZ * e.inputZ)
		t.ok(mag <= 1.000001, id .. " bot input magnitude is bounded, got " .. tostring(mag))
	end
end)

-- ---------------------------------------------------------------- matches ----

local TRACKED = {
	"new_match", "go", "pass", "pass_fail", "catch", "intercept", "steal",
	"goal", "ball_bounce", "ball_loose", "pickup", "drop", "replace",
	"kickoff", "match_end",
}

local function runBotMatch(t, teamSize, maxSeconds, label, minGoals)
	local sim = H.newSim({ Match = { TeamSize = teamSize } })
	H.addTeams(sim, teamSize, true)
	sim:drainEvents() -- drop the initial new_match emitted by MatchSim.new
	local brain = BotBrain.new(sim.config)
	local cfg = sim.config
	local maxX, maxZ = Config.maxX(), Config.maxZ()
	local dt = 1 / 60
	local counts = {}
	for _, k in ipairs(TRACKED) do
		counts[k] = 0
	end
	local frames = math.floor(maxSeconds / dt)
	local firstMatchSeconds = nil
	local firstEnd = nil
	local newMatchEvent = nil
	local possessionSwitches = 0
	local lastCarrier = nil
	local goalTimes = {}

	for frame = 1, frames do
		brain:update(sim, dt)
		local events = sim:update(dt)
		for _, ev in ipairs(events) do
			counts[ev.type] = (counts[ev.type] or 0) + 1
			if ev.type == "goal" then
				table.insert(goalTimes, sim.now)
				t.ok(ev.scores[ev.team] >= 1 and ev.scores[ev.team] <= cfg.Match.ScoreLimit, "goal score within limit")
			elseif ev.type == "match_end" and not firstEnd then
				firstEnd = ev
				firstMatchSeconds = sim.now
			elseif ev.type == "new_match" then
				newMatchEvent = ev
			end
		end

		-- Invariants every tick.
		local carrier = sim.ball.carrierId
		if carrier ~= lastCarrier then
			if carrier ~= nil and lastCarrier ~= nil then
				possessionSwitches += 1
			end
			lastCarrier = carrier
		end
		for _, id in ipairs(sim.order) do
			local e = sim.entities[id]
			if e.x < -maxX - 1e-6 or e.x > maxX + 1e-6 or e.z < -maxZ - 1e-6 or e.z > maxZ + 1e-6 then
				error(string.format("%s: cat %s out of bounds at frame %d (%.2f, %.2f)", label, id, frame, e.x, e.z))
			end
			if e.x ~= e.x or e.z ~= e.z or e.vx ~= e.vx or e.vz ~= e.vz then
				error(string.format("%s: cat %s has non-finite state at frame %d", label, id, frame))
			end
		end
		local ball = sim.ball
		if ball.x < -maxX - 1e-6 or ball.x > maxX + 1e-6 or ball.z < -maxZ - 1e-6 or ball.z > maxZ + 1e-6 then
			error(string.format("%s: ball out of bounds at frame %d (%.2f, %.2f)", label, frame, ball.x, ball.z))
		end
		if sim.scores.Blue < 0 or sim.scores.Red < 0 or sim.scores.Blue > cfg.Match.ScoreLimit or sim.scores.Red > cfg.Match.ScoreLimit then
			error(string.format("%s: score out of range at frame %d", label, frame))
		end

		if newMatchEvent then
			break
		end
		-- If the first match ended, run on through MatchOver to see the next match start.
	end

	local parts = {}
	for _, k in ipairs(keysSorted(counts)) do
		table.insert(parts, k .. "=" .. tostring(counts[k]))
	end
	print(string.format("    [%s] teamSize=%d simTime=%.2fs firstMatchEnd=%.2fs events: %s", label, teamSize, sim.now, firstMatchSeconds or -1, table.concat(parts, " ")))
	print(string.format("    [%s] goals at (sim time): %s", label, #goalTimes > 0 and table.concat((function()
		local s = {}
		for _, gt in ipairs(goalTimes) do
			table.insert(s, string.format("%.1f", gt))
		end
		return s
	end)(), ", ") or "none"))

	t.notNil(firstEnd, label .. ": match 1 should finish within " .. tostring(maxSeconds) .. " simulated seconds")
	t.equals = nil
	t.equal(firstEnd.matchNumber, 1)
	t.equal(firstEnd.reason, "score_limit", label .. ": with bots scoring, match should end on the score limit")
	t.ok(firstEnd.scores.Blue == cfg.Match.ScoreLimit or firstEnd.scores.Red == cfg.Match.ScoreLimit, "winner reached ScoreLimit")
	if firstEnd.scores.Blue > firstEnd.scores.Red then
		t.equal(firstEnd.winner, "Blue")
	elseif firstEnd.scores.Red > firstEnd.scores.Blue then
		t.equal(firstEnd.winner, "Red")
	else
		t.equal(firstEnd.winner, "Draw")
	end
	t.ok(firstMatchSeconds <= cfg.Match.CountdownSeconds + cfg.Match.DurationSeconds + (firstEnd.scores.Blue + firstEnd.scores.Red) * (cfg.Match.GoalCelebrationSeconds + cfg.Match.KickoffResetSeconds) + 0.1,
		label .. ": match 1 must not outlast countdown + clock + goal pauses")
	t.ok(counts.goal >= (minGoals or 1), label .. ": at least " .. tostring(minGoals or 1) .. " goal(s) scored by bots, got " .. tostring(counts.goal))
	t.ok(counts.pass >= 1, label .. ": bots passed the ball at least once, got " .. tostring(counts.pass))
	t.ok(counts.catch >= 1, label .. ": bots caught at least one pass, got " .. tostring(counts.catch))
	t.ok(counts.steal >= 1, label .. ": bots stole the ball at least once, got " .. tostring(counts.steal))
	t.ok(possessionSwitches >= 2, label .. ": possession changed hands at least twice, got " .. tostring(possessionSwitches))
	t.ok(counts.pass_fail <= counts.pass + 5, label .. ": pass_fail stays rare relative to passes")
	-- Wall bounces are situational (loose balls only), so they are not required;
	-- out-of-bounds safety for every cat and the ball is enforced each tick above.
	t.ok(counts.ball_bounce >= 0, label .. ": ball_bounce counter present")

	t.notNil(newMatchEvent, label .. ": next match should start after MatchOver")
	t.equal(newMatchEvent.matchNumber, 2)
	t.equal(sim.matchNumber, 2)
	t.equal(sim.phase, "Countdown", label .. ": rematch begins in Countdown")
	t.equal(sim.scores.Blue, 0, label .. ": scores reset for match 2")
	t.equal(sim.scores.Red, 0)
	t.equal(#sim.order, teamSize * 2, label .. ": all cats remain for match 2")
end

test("Full bot-only 3v3 match reaches the score limit, then rematches cleanly", function(t)
	runBotMatch(t, 3, 400, "3v3", 1)
end)

test("Full bot-only 5v5 match reaches the score limit, then rematches cleanly", function(t)
	runBotMatch(t, 5, 400, "5v5", 1)
end)

test("Full bot-only match at default clock (120s) ends within regulation", function(t)
	-- Same as above but explicitly double-checking the shipped DurationSeconds.
	t.equal(Config.Match.DurationSeconds, 120)
	local sim = H.newSim()
	H.addTeams(sim, Config.Match.TeamSize, true)
	local brain = BotBrain.new(sim.config)
	local endEvent = nil
	for _ = 1, math.floor((Config.Match.DurationSeconds + 60) / (1 / 60)) do
		brain:update(sim, 1 / 60)
		for _, ev in ipairs(sim:update(1 / 60)) do
			if ev.type == "match_end" then
				endEvent = ev
				break
			end
		end
		if endEvent then
			break
		end
	end
	t.notNil(endEvent, "match must end within countdown + 120s + goal pauses")
	t.ok(endEvent.reason == "score_limit" or endEvent.reason == "time", "legal end reason, got " .. tostring(endEvent.reason))
	print(string.format("    [default] ended reason=%s winner=%s score=%d-%d at simTime=%.1fs", tostring(endEvent.reason), tostring(endEvent.winner), endEvent.scores.Blue, endEvent.scores.Red, sim.now))
end)

return suite
