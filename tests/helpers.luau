-- Shared helpers for the Lune specs (pure Luau only).

local Config = require("../src/shared/Config")
local MatchSim = require("../src/shared/MatchSim")

local H = {}

-- Deep-ish copies Config and merges per-section overrides so tests can use
-- short clocks/pauses without mutating the shipped module.
function H.makeConfig(overrides)
	overrides = overrides or {}
	local cfg = {}
	for k, v in pairs(Config) do
		cfg[k] = v
	end
	cfg.Match = table.clone(Config.Match)
	cfg.Ball = table.clone(Config.Ball)
	cfg.Arena = table.clone(Config.Arena)
	cfg.Movement = table.clone(Config.Movement)
	cfg.Bots = table.clone(Config.Bots)
	cfg.Runtime = table.clone(Config.Runtime)
	for section, values in pairs(overrides) do
		if type(values) == "table" and type(cfg[section]) == "table" then
			for k, v in pairs(values) do
				cfg[section][k] = v
			end
		else
			cfg[section] = values
		end
	end
	return cfg
end

function H.newSim(overrides)
	return MatchSim.new(H.makeConfig(overrides))
end

-- Adds `size` entities per team: Blue ids B1..Bn, Red ids R1..Rn, in slots 1..n.
function H.addTeams(sim, size, isBot)
	size = size or 3
	if isBot == nil then
		isBot = true
	end
	for i = 1, size do
		local entity, err = sim:addEntity("B" .. i, "Blue", isBot, "Blue " .. i, i)
		assert(entity, "add Blue " .. i .. " failed: " .. tostring(err))
	end
	for i = 1, size do
		local entity, err = sim:addEntity("R" .. i, "Red", isBot, "Red " .. i, i)
		assert(entity, "add Red " .. i .. " failed: " .. tostring(err))
	end
end

function H.step(sim, seconds, dt, events)
	dt = dt or (1 / 60)
	events = events or {}
	local n = math.floor(seconds / dt + 0.5)
	for _ = 1, n do
		local got = sim:update(dt)
		for _, ev in ipairs(got) do
			table.insert(events, ev)
		end
	end
	return events
end

function H.advanceUntil(sim, predicate, maxSeconds, dt, events)
	dt = dt or (1 / 60)
	events = events or {}
	local maxSteps = math.ceil(maxSeconds / dt)
	for _ = 1, maxSteps do
		local got = sim:update(dt)
		for _, ev in ipairs(got) do
			table.insert(events, ev)
		end
		if predicate(events, sim) then
			return true, events
		end
	end
	return false, events
end

function H.ofType(events, typeName)
	local list = {}
	for _, ev in ipairs(events) do
		if ev.type == typeName then
			table.insert(list, ev)
		end
	end
	return list
end

function H.count(events, typeName)
	local n = 0
	for _, ev in ipairs(events) do
		if ev.type == typeName then
			n += 1
		end
	end
	return n
end

-- Starts a fresh nvn bot-id sim (no BotBrain attached) and advances past the
-- countdown into Playing. Returns sim, events.
function H.startPlaying(overrides, size, isBot)
	local sim = H.newSim(overrides)
	H.addTeams(sim, size or 3, isBot)
	local countdown = (overrides and overrides.Match and overrides.Match.CountdownSeconds) or Config.Match.CountdownSeconds
	local events = H.step(sim, countdown + 0.05)
	assert(sim.phase == "Playing", "sim did not reach Playing, phase=" .. tostring(sim.phase))
	return sim, events
end

-- Places an entity and zeroes its motion/input (test setup only).
function H.place(sim, id, x, z)
	local e = sim.entities[id]
	assert(e, "no entity " .. id)
	e.x = x
	e.z = z
	e.vx = 0
	e.vz = 0
	e.inputX = 0
	e.inputZ = 0
end

return H
