--!strict
-- BALL HUNT — pure matchmaking queue rules (no Roblox APIs, Lune-testable).
--
-- One queue per mode (team size 1..5, capacity = 2 * mode). Real players can
-- join/leave. If a non-empty queue has waited BotFillDelaySeconds, remaining
-- slots are filled with clearly labelled bots (names end with BotSuffix and
-- entries carry isBot = true). A full queue becomes ready; tick() hands the
-- oldest ready queue to the stadium when it is free (FIFO across modes).

local Matchmaking = {}
Matchmaking.__index = Matchmaking

local function copyEntry(e: any): any
	return { id = e.id, name = e.name, isBot = e.isBot, joinedAt = e.joinedAt }
end

function Matchmaking.new(config: any)
	local self = setmetatable({}, Matchmaking)
	self.config = config
	self.queues = {}
	self.byPlayer = {} :: { [string]: number }
	self.botCounter = 0
	for _, mode in ipairs(config.Matchmaking.Modes) do
		self.queues[mode] = {
			mode = mode,
			capacity = mode * 2,
			entries = {} :: { any },
			readyAt = nil :: number?,
		}
	end
	return self
end

function Matchmaking:hasMode(mode: number): boolean
	return self.queues[mode] ~= nil
end

function Matchmaking:queueModeOf(id: string): number?
	return self.byPlayer[id]
end

local function countReal(q: any): (number, number)
	local real, bots = 0, 0
	for _, e in ipairs(q.entries) do
		if e.isBot then
			bots += 1
		else
			real += 1
		end
	end
	return real, bots
end

local function earliestRealJoin(q: any): number?
	local best: number? = nil
	for _, e in ipairs(q.entries) do
		if not e.isBot and (best == nil or e.joinedAt < best) then
			best = e.joinedAt
		end
	end
	return best
end

local function removeEntryById(q: any, id: string): boolean
	for i, e in ipairs(q.entries) do
		if e.id == id then
			table.remove(q.entries, i)
			return true
		end
	end
	return false
end

local function removeLastBot(q: any): boolean
	for i = #q.entries, 1, -1 do
		if q.entries[i].isBot then
			table.remove(q.entries, i)
			return true
		end
	end
	return false
end

-- Adds a real player to the queue for `mode`. If the queue is currently full
-- of bots (waiting for the stadium), one bot is replaced by the real player;
-- if it is full of real players, returns false, "queue_full".
function Matchmaking:join(mode: number, id: string, name: string, now: number): (boolean, string?)
	local q = self.queues[mode]
	if not q then
		return false, "bad_mode"
	end
	if self.byPlayer[id] ~= nil then
		return false, "already_queued"
	end
	if #q.entries >= q.capacity then
		local real = countReal(q)
		if real >= q.capacity then
			return false, "queue_full"
		end
		-- Queue is full only because of bots: swap one bot out for the human.
		if not removeLastBot(q) then
			return false, "queue_full"
		end
	end
	table.insert(q.entries, { id = id, name = name, isBot = false, joinedAt = now })
	self.byPlayer[id] = mode
	if #q.entries < q.capacity then
		q.readyAt = nil
	end
	return true, nil
end

-- Removes a real player from whatever queue they are in. Returns the mode or
-- nil when they were not queued. Emptied queues drop any bots too.
function Matchmaking:leave(id: string): number?
	local mode = self.byPlayer[id]
	if mode == nil then
		return nil
	end
	local q = self.queues[mode]
	self.byPlayer[id] = nil
	removeEntryById(q, id)
	q.readyAt = nil
	local real = countReal(q)
	if real == 0 then
		q.entries = {}
	end
	return mode
end

-- Fills remaining slots with labelled bots after the delay has elapsed.
function Matchmaking:fillWithBots(q: any, now: number)
	local cfg = self.config.Matchmaking
	local names = cfg.BotNames
	while #q.entries < q.capacity do
		self.botCounter += 1
		local base = names[((self.botCounter - 1) % #names) + 1]
		local name = base .. (cfg.BotSuffix or " [BOT]")
		table.insert(q.entries, {
			id = string.format("QBOT_%d_%d", q.mode, self.botCounter),
			name = name,
			isBot = true,
			joinedAt = now,
		})
	end
end

-- Advances timers / bot backfill. When stadiumFree is true and a full queue
-- is ready, returns a start action (FIFO by readyAt, modes ascending on ties)
-- and consumes that queue. Otherwise returns nil.
function Matchmaking:tick(now: number, stadiumFree: boolean): any?
	local cfg = self.config.Matchmaking
	for _, mode in ipairs(cfg.Modes) do
		local q = self.queues[mode]
		local real = countReal(q)
		if real == 0 then
			if #q.entries > 0 then
				q.entries = {}
			end
			q.readyAt = nil
		else
			if #q.entries < q.capacity and cfg.AllowBotBackfill then
				local earliest = earliestRealJoin(q)
				if earliest ~= nil and (now - earliest) >= cfg.BotFillDelaySeconds then
					self:fillWithBots(q, now)
				end
			end
			if #q.entries >= q.capacity then
				if q.readyAt == nil then
					q.readyAt = now
				end
			else
				q.readyAt = nil
			end
		end
	end

	if not stadiumFree then
		return nil
	end

	local bestMode: number? = nil
	for _, mode in ipairs(cfg.Modes) do
		local q = self.queues[mode]
		if q.readyAt ~= nil and #q.entries >= q.capacity then
			if bestMode == nil or q.readyAt < self.queues[bestMode].readyAt then
				bestMode = mode
			end
		end
	end
	if bestMode == nil then
		return nil
	end

	local q = self.queues[bestMode]
	local entries = {}
	for i, e in ipairs(q.entries) do
		entries[i] = copyEntry(e)
		if not e.isBot then
			self.byPlayer[e.id] = nil
		end
	end
	q.entries = {}
	q.readyAt = nil
	return { mode = bestMode, teamSize = bestMode, entries = entries }
end

-- Public snapshot of one queue for UI / server sync.
function Matchmaking:getInfo(mode: number, now: number, stadiumFree: boolean?): any
	local q = self.queues[mode]
	if not q then
		return nil
	end
	local cfg = self.config.Matchmaking
	local real, bots = countReal(q)
	local total = real + bots
	local status = "idle"
	local secondsToBotFill: number? = nil
	if real > 0 then
		if total >= q.capacity then
			if stadiumFree == false then
				status = "stadium_busy"
			else
				status = "ready"
			end
		else
			status = "waiting"
			if cfg.AllowBotBackfill then
				local earliest = earliestRealJoin(q)
				if earliest ~= nil then
					secondsToBotFill = math.max(0, (earliest + cfg.BotFillDelaySeconds) - now)
				end
			end
		end
	end
	local myMode = nil
	return {
		mode = mode,
		capacity = q.capacity,
		real = real,
		bots = bots,
		total = total,
		status = status,
		secondsToBotFill = secondsToBotFill,
		full = real >= q.capacity,
	}
end

-- Info for every configured mode (map keyed by mode).
function Matchmaking:getAllInfo(now: number, stadiumFree: boolean?): { [number]: any }
	local out = {}
	for _, mode in ipairs(self.config.Matchmaking.Modes) do
		out[mode] = self:getInfo(mode, now, stadiumFree)
	end
	return out
end

-- Removes every real player entry (used when a room is forcibly closed).
function Matchmaking:clear()
	for _, q in pairs(self.queues) do
		q.entries = {}
		q.readyAt = nil
	end
	self.byPlayer = {}
end

return Matchmaking
