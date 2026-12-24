-- Spec: matchmaking queues (join/leave/full, bot backfill, FIFO, busy stadium).

local Matchmaking = require("../src/shared/Matchmaking")
local H = require("./helpers")

local suite = { name = "Matchmaking: queues, bot backfill and stadium FIFO", tests = {} }
local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

local function newMM(overrides)
	return Matchmaking.new(H.makeConfig(overrides))
end

test("Each mode 1..5 has a queue with capacity 2 * mode", function(t)
	local mm = newMM()
	for mode = 1, 5 do
		t.equal(mm:hasMode(mode), true)
		local info = mm:getInfo(mode, 0, true)
		t.equal(info.capacity, mode * 2)
		t.equal(info.real, 0)
		t.equal(info.bots, 0)
		t.equal(info.total, 0)
		t.equal(info.status, "idle")
		t.equal(info.full, false)
	end
	t.equal(mm:hasMode(6), false)
	t.equal(mm:hasMode(0), false)
	t.isNil(mm:getInfo(6, 0, true))
end)

test("Join/leave bookkeeping, duplicates and bad modes are rejected", function(t)
	local mm = newMM()
	t.equal(mm:join(0, "p1", "Alpha", 0), false)
	t.equal(select(2, mm:join(0, "p1", "Alpha", 0)), "bad_mode")
	t.equal(mm:join(9, "p1", "Alpha", 0), false)
	t.equal(mm:join(3, "p1", "Alpha", 100), true)
	t.equal(mm:queueModeOf("p1"), 3)
	t.equal(mm:join(2, "p1", "Alpha", 101), false, "already queued in another mode")
	t.equal(select(2, mm:join(2, "p1", "Alpha", 101)), "already_queued")
	local info = mm:getInfo(3, 102, true)
	t.equal(info.real, 1)
	t.equal(info.total, 1)
	t.equal(info.status, "waiting")
	t.near(info.secondsToBotFill, 6, 1e-6, "8s bot delay counted from first join")
	t.equal(mm:leave("p1"), 3)
	t.isNil(mm:queueModeOf("p1"))
	t.equal(mm:leave("p1"), nil, "leaving twice is harmless")
	info = mm:getInfo(3, 103, true)
	t.equal(info.total, 0)
	t.equal(info.status, "idle")
	t.equal(info.secondsToBotFill, nil)
	-- Re-joining after leaving works.
	t.equal(mm:join(3, "p1", "Alpha", 104), true)
	t.equal(mm:getInfo(2, 105, true).status, "idle", "other modes untouched")
end)

test("Queue of real players fills; extra join is rejected as queue_full", function(t)
	local mm = newMM()
	-- 2v2: capacity 4.
	for i = 1, 4 do
		t.equal(mm:join(2, "p" .. i, "Player" .. i, 10 + i), true)
	end
	local info = mm:getInfo(2, 20, true)
	t.equal(info.real, 4)
	t.equal(info.total, 4)
	t.equal(info.full, true)
	t.equal(info.status, "ready")
	t.equal(mm:join(2, "p5", "Player5", 21), false)
	t.equal(select(2, mm:join(2, "p5", "Player5", 21)), "queue_full")

	-- One player leaves: queue is no longer ready and the next join works.
	mm:leave("p2")
	info = mm:getInfo(2, 22, true)
	t.equal(info.real, 3)
	t.equal(info.status, "waiting")
	t.equal(info.full, false)
	t.equal(mm:join(2, "p5", "Player5", 23), true)
end)

test("Bots backfill after the delay, are clearly labelled, and never join empty queues", function(t)
	local mm = newMM()
	t.equal(mm:join(3, "p1", "Alpha", 100), true)
	-- Before the delay: no bots, no start.
	local start = mm:tick(105, true)
	t.isNil(start)
	t.equal(mm:getInfo(3, 105, true).bots, 0)
	t.equal(mm:getInfo(3, 105, true).total, 1)

	-- At the delay (8s after first join): bots fill the remaining 5 slots.
	start = mm:tick(108, true)
	t.notNil(start)
	t.equal(start.mode, 3)
	t.equal(start.teamSize, 3)
	t.equal(#start.entries, 6)
	local real, bots = 0, 0
	for _, e in ipairs(start.entries) do
		if e.isBot then
			bots += 1
			t.ok(string.find(e.name, " [BOT]", 1, true) ~= nil, "bot name must end with [BOT]: " .. e.name)
		else
			real += 1
		end
	end
	t.equal(real, 1)
	t.equal(bots, 5)
	t.equal(start.entries[1].id, "p1", "the real player keeps their place")
	t.equal(start.entries[1].name, "Alpha")
	t.isNil(mm:queueModeOf("p1"), "queued player is released when the match starts")
	-- Queue is empty after the start.
	local info = mm:getInfo(3, 109, true)
	t.equal(info.total, 0)
	t.equal(info.status, "idle")

	-- No real players -> no bots are ever added, even long after the delay.
	t.isNil(mm:tick(1000, true))
	t.equal(mm:getInfo(3, 1000, true).total, 0)
end)

test("Bot backfill can be disabled; queue then waits indefinitely", function(t)
	local mm = newMM({ Matchmaking = { AllowBotBackfill = false } })
	t.equal(mm:join(2, "p1", "Alpha", 0), true)
	t.isNil(mm:tick(999, true), "no start without full real roster")
	local info = mm:getInfo(2, 999, true)
	t.equal(info.real, 1)
	t.equal(info.bots, 0)
	t.equal(info.status, "waiting")
	t.equal(info.secondsToBotFill, nil)
	t.equal(info.full, false)
	-- Filling the last slot with a real player makes it ready.
	for i = 2, 4 do
		t.equal(mm:join(2, "p" .. i, "P" .. i, 1000 + i), true)
	end
	local start = mm:tick(1010, true)
	t.notNil(start)
	t.equal(start.mode, 2)
	t.equal(#start.entries, 4)
	for _, e in ipairs(start.entries) do
		t.equal(e.isBot, false, "no bots on the team")
	end
end)

test("Stadium busy keeps a ready queue waiting and reports stadium_busy", function(t)
	local mm = newMM()
	t.equal(mm:join(1, "p1", "Solo", 0), true)
	t.equal(mm:join(1, "p2", "Duo", 0), true)
	local info = mm:getInfo(1, 1, false)
	t.equal(info.status, "stadium_busy")
	t.equal(info.total, 2)
	t.isNil(mm:tick(5, false), "cannot start while the stadium is busy")
	t.equal(mm:getInfo(1, 5, false).total, 2, "queue entries survive the busy wait")
	-- Once free, the oldest ready queue starts.
	local start = mm:tick(6, true)
	t.notNil(start)
	t.equal(start.mode, 1)
	t.equal(#start.entries, 2)
end)

test("Ready queues start FIFO across modes", function(t)
	local mm = newMM()
	-- Mode 3 fills at t=10, mode 1 fills at t=20.
	t.equal(mm:join(3, "a1", "A1", 0), true)
	t.equal(mm:join(3, "a2", "A2", 0), true)
	mm:tick(5, true) -- no one full yet; mode 3 has 2 of 6? wait: capacity is 6
	t.equal(mm:getInfo(3, 5, true).total, 2)
	-- Fill mode 3 with real players and mode 1 too, with mode 1 ready earlier.
	for i = 3, 6 do
		t.equal(mm:join(3, "a" .. i, "A" .. i, 0), true)
	end
	-- Mode 3 has been full since join time 0 (readyAt will be set at first tick).
	-- Advance the tick at t=10 so mode 3's readyAt becomes 10.
	t.isNil(mm:tick(10, false))
	t.equal(mm:getInfo(3, 10, false).status, "stadium_busy")
	-- Mode 1 fills later at t=20 with readyAt 20.
	t.equal(mm:join(1, "b1", "B1", 20), true)
	t.equal(mm:join(1, "b2", "B2", 20), true)
	local first = mm:tick(21, true)
	t.notNil(first)
	t.equal(first.mode, 3, "earlier ready queue goes first")
	t.equal(#first.entries, 6)
	local second = mm:tick(22, true)
	t.notNil(second)
	t.equal(second.mode, 1, "next ready queue follows")
	t.equal(#second.entries, 2)
	t.isNil(mm:tick(23, true), "no queues left")
end)

test("Real player replaces a waiting bot if the queue is full of bots; leave clears bot-only queues", function(t)
	local mm = newMM({ Matchmaking = { AllowBotBackfill = true } })
	t.equal(mm:join(1, "p1", "Alpha", 0), true)
	-- At t=8 the bots fill slot 2 but tick(..., false) keeps it queued while busy.
	t.isNil(mm:tick(8, false))
	local info = mm:getInfo(1, 8, false)
	t.equal(info.real, 1)
	t.equal(info.bots, 1)
	t.equal(info.total, 2)
	t.equal(info.status, "stadium_busy")
	-- A second real player swaps out the bot instead of hitting capacity.
	t.equal(mm:join(1, "p2", "Beta", 9), true)
	info = mm:getInfo(1, 9, false)
	t.equal(info.real, 2)
	t.equal(info.bots, 0)
	t.equal(info.full, true)
	-- A third real player is rejected: the queue is full of real players.
	t.equal(mm:join(1, "p3", "Gamma", 9), false)
	t.equal(select(2, mm:join(1, "p3", "Gamma", 9)), "queue_full")
	-- If the last real player leaves, bots are dropped too.
	mm:leave("p2")
	mm:leave("p1")
	info = mm:getInfo(1, 10, false)
	t.equal(info.total, 0)
	t.equal(info.status, "idle")
end)

test("getAllInfo returns every mode; clear() resets all queues", function(t)
	local mm = newMM()
	mm:join(2, "p1", "Alpha", 0)
	mm:join(4, "p2", "Beta", 0)
	local all = mm:getAllInfo(1, true)
	for mode = 1, 5 do
		t.ok(all[mode] ~= nil, "mode " .. mode .. " info missing")
	end
	t.equal(all[2].real, 1)
	t.equal(all[4].real, 1)
	mm:clear()
	t.isNil(mm:queueModeOf("p1"))
	t.equal(mm:getInfo(2, 2, true).total, 0)
	t.equal(mm:getInfo(4, 2, true).total, 0)
end)

return suite
