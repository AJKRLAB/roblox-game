--!strict
-- BALL HUNT — server session & match service (Master Prompt v2, Stages 3-6).
--
-- One server-authoritative pipeline:
--   menu -> Play -> lobby (Victory Plaza) -> walk into PLAY portal ->
--   hall (Matchmaking) -> QueueJoin(mode) -> Matchmaking queues (bot backfill
--   after BotFillDelaySeconds, bots always labelled " [BOT]") -> one stadium
--   match at a time (Mode + MatchSim + BotBrain) -> result overlay ->
--   back to the lobby.
--
-- Remotes (ReplicatedStorage.BallHunt.Remotes):
--   client -> server: Move(dx, dz), Pass, Kick, Play, QueueJoin(mode),
--                     QueueLeave, LeaveMatch, LeaveHall, Ready
--   server -> client: State(payload)       lobby/hall/menu state for one player
--                     StateSync(payload)   match snapshot + result at 20 Hz
--                     MatchEvent(event)    MatchSim events for FX/sounds
--                     Notice(text)         transient UI toast (e.g. queue full)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MatchService = {}
MatchService.__index = MatchService

local function clamp(v: number, lo: number, hi: number): number
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

local function isFiniteNumber(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function ensureRemote(folder: Instance, name: string): RemoteEvent
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

local function buildWorldFolder(): Folder
	local existing = workspace:FindFirstChild("BallHuntWorld")
	if existing then
		existing:Destroy()
	end
	local world = Instance.new("Folder")
	world.Name = "BallHuntWorld"
	world.Parent = workspace
	return world
end

function MatchService.new(shared: Instance)
	local self = setmetatable({}, MatchService)
	self.shared = shared
	self.Config = require(shared.Config)
	self.MatchSim = require(shared.MatchSim)
	self.BotBrain = require(shared.BotBrain)
	self.MatchmakingLogic = require(shared.Matchmaking)
	self.LobbyLogic = require(shared.LobbyLogic)
	self.LobbyBuilder = require(script.Parent.LobbyBuilder)
	self.StadiumBuilder = require(script.Parent.StadiumBuilder)

	self.world = buildWorldFolder()
	self.lobby = self.LobbyBuilder.build(self.Config, self.world)
	self.stadium = self.StadiumBuilder.build(self.Config, self.world)

	self.mm = self.MatchmakingLogic.new(self.Config)
	self.recs = {} :: { [number]: any }
	self.byId = {} :: { [string]: any }
	self.order = {} :: { any }
	self.match = nil :: any
	self.now = os.clock()
	self.lobbySyncAcc = 0
	self.botCounter = 0
	self.errorCount = 0
	self.lastError = nil
	self.started = false

	local remotesFolder = shared:FindFirstChild("Remotes")
	if not remotesFolder then
		remotesFolder = Instance.new("Folder")
		remotesFolder.Name = "Remotes"
		remotesFolder.Parent = shared
	end
	self.remotes = {
		-- client -> server
		Move = ensureRemote(remotesFolder, "Move"),
		Pass = ensureRemote(remotesFolder, "Pass"),
		Kick = ensureRemote(remotesFolder, "Kick"),
		Play = ensureRemote(remotesFolder, "Play"),
		QueueJoin = ensureRemote(remotesFolder, "QueueJoin"),
		QueueLeave = ensureRemote(remotesFolder, "QueueLeave"),
		LeaveMatch = ensureRemote(remotesFolder, "LeaveMatch"),
		LeaveHall = ensureRemote(remotesFolder, "LeaveHall"),
		Replay = ensureRemote(remotesFolder, "Replay"),
		Ready = ensureRemote(remotesFolder, "Ready"),
		-- server -> client
		State = ensureRemote(remotesFolder, "State"),
		StateSync = ensureRemote(remotesFolder, "StateSync"),
		MatchEvent = ensureRemote(remotesFolder, "MatchEvent"),
		Notice = ensureRemote(remotesFolder, "Notice"),
	}
	return self
end

-- ------------------------------------------------------------- helpers -------

function MatchService:botDisplayName(counter: number): string
	local cfg = self.Config.Matchmaking
	local base = cfg.BotNames[((counter - 1) % #cfg.BotNames) + 1]
	return base .. (cfg.BotSuffix or " [BOT]")
end

function MatchService:sanitizeMove(dx: any, dz: any): (number, number)
	if not isFiniteNumber(dx) or not isFiniteNumber(dz) then
		return 0, 0
	end
	local x = clamp(dx, -1, 1)
	local z = clamp(dz, -1, 1)
	local mag = math.sqrt(x * x + z * z)
	if mag > 1 then
		x /= mag
		z /= mag
	end
	return x, z
end

function MatchService:notify(rec: any, text: string)
	pcall(function()
		self.remotes.Notice:FireClient(rec.player, text)
	end)
end

-- ------------------------------------------------------------ state sync ----

function MatchService:sendState(rec: any)
	if not rec or not rec.player or not rec.player.Parent then
		return
	end
	local cfg = self.Config
	local payload: any = {
		phase = rec.phase,
		x = rec.x,
		z = rec.z,
		fx = rec.fx,
		fz = rec.fz,
		queuedMode = rec.queuedMode,
	}
	if rec.phase == "lobby" or rec.phase == "hall" then
		local players = {}
		for _, other in ipairs(self.order) do
			if other ~= rec and other.phase == rec.phase and other.player.Parent then
				table.insert(players, {
					id = other.id,
					name = other.name,
					x = other.x,
					z = other.z,
					fx = other.fx,
					fz = other.fz,
					queued = other.queuedMode ~= nil,
				})
			end
		end
		payload.players = players
	end
	if rec.phase == "hall" then
		payload.queues = self.mm:getAllInfo(self.now, self.match == nil)
	end
	if rec.phase == "match" then
		payload.team = rec.team
		payload.slot = rec.slot
		payload.mode = if self.match then self.match.mode else nil
	end
	pcall(function()
		self.remotes.State:FireClient(rec.player, payload)
	end)
end

function MatchService:sendStateToZone(zone: string)
	for _, rec in ipairs(self.order) do
		if rec.phase == zone and rec.player.Parent then
			self:sendState(rec)
		end
	end
end

function MatchService:sendStateToMatch(m: any)
	if not m then
		return
	end
	for _, rec in pairs(m.players) do
		if rec.player.Parent then
			self:sendState(rec)
		end
	end
end

function MatchService:syncMatchNow(m: any)
	m = m or self.match
	if not m then
		return
	end
	local snap = m.sim:getSnapshot()
	for _, rec in pairs(m.players) do
		if rec.player.Parent then
			local payload = {
				snapshot = snap,
				mode = m.mode,
				team = rec.team,
				slot = rec.slot,
				result = m.result,
			}
			pcall(function()
				self.remotes.StateSync:FireClient(rec.player, payload)
			end)
		end
	end
end

function MatchService:broadcastEvents(m: any, events: { any })
	if not m or #events == 0 then
		return
	end
	for _, event in ipairs(events) do
		for _, rec in pairs(m.players) do
			if rec.player.Parent then
				pcall(function()
					self.remotes.MatchEvent:FireClient(rec.player, event)
				end)
			end
		end
	end
end

-- ---------------------------------------------------------- zone changes ----

function MatchService:goLobby(rec: any, atBack: boolean)
	local cfg = self.Config
	rec.phase = "lobby"
	rec.inMatch = false
	rec.team = nil
	rec.slot = nil
	rec.moveX, rec.moveZ = 0, 0
	if atBack then
		rec.x, rec.z = cfg.Lobby.BackSpawn.x, cfg.Lobby.BackSpawn.z
		rec.fx, rec.fz = 0, 1
	else
		rec.x, rec.z = cfg.Lobby.Spawn.x, cfg.Lobby.Spawn.z
		rec.fx, rec.fz = 0, -1
	end
	self:sendState(rec)
end

function MatchService:goHall(rec: any)
	local cfg = self.Config
	rec.phase = "hall"
	rec.x, rec.z = cfg.Hall.Spawn.x, cfg.Hall.Spawn.z
	rec.fx, rec.fz = 0, -1
	rec.moveX, rec.moveZ = 0, 0
	self:sendState(rec)
end

function MatchService:leaveQueue(rec: any): boolean
	if rec.queuedMode == nil then
		return false
	end
	self.mm:leave(rec.id)
	rec.queuedMode = nil
	return true
end

-- -------------------------------------------------------------- matchmaking --

function MatchService:startMatch(action: any)
	local cfg = self.Config
	local sim = self.MatchSim.new(cfg)
	local m = {
		mode = action.mode,
		sim = sim,
		brain = self.BotBrain.new(cfg),
		players = {} :: { [string]: any },
		result = nil :: any,
		overAt = nil :: number?,
		syncAcc = 1,
		startedAt = self.now,
	}
	self.match = m

	for i, entry in ipairs(action.entries) do
		local team = if i <= action.mode then "Blue" else "Red"
		local slot = if i <= action.mode then i else i - action.mode
		local created = sim:addEntity(entry.id, team, entry.isBot, entry.name, slot)
		if created and not entry.isBot then
			local rec = self.byId[entry.id]
			if rec and rec.player.Parent then
				rec.phase = "match"
				rec.inMatch = true
				rec.team = team
				rec.slot = slot
				rec.queuedMode = nil
				rec.moveX, rec.moveZ = 0, 0
				m.players[entry.id] = rec
			end
		end
	end

	if next(m.players) == nil then
		self.match = nil
		return
	end

	local events = sim:drainEvents()
	self:broadcastEvents(m, events)
	self:sendStateToMatch(m)
	self:syncMatchNow(m)
	print(string.format("[BallHunt] match started mode=%dv%d players=%d", action.mode, action.mode, self:countMatchHumans(m)))
end

function MatchService:countMatchHumans(m: any): number
	local n = 0
	for _ in pairs(m.players) do
		n += 1
	end
	return n
end

-- Removes a human from the active match. If other humans remain, their cat is
-- handed to a clearly labelled bot at the same position so play continues.
-- Returns true when the match was torn down (no humans left).
function MatchService:detachFromMatch(rec: any): boolean
	local m = self.match
	if not m or not rec.inMatch then
		rec.inMatch = false
		return false
	end
	m.players[rec.id] = nil
	rec.inMatch = false
	rec.team = nil
	rec.slot = nil
	local entity = m.sim.entities[rec.id]
	if entity and next(m.players) ~= nil then
		self.botCounter += 1
		local botId = "RBOT_" .. tostring(self.botCounter)
		m.sim:replaceEntity(rec.id, botId, true, self:botDisplayName(self.botCounter))
	elseif entity then
		-- Last human left: close the room.
		self.match = nil
		return true
	end
	return false
end

function MatchService:endMatch(m: any)
	if self.match ~= m then
		return
	end
	self.match = nil
	local endedPlayers = {}
	for id, rec in pairs(m.players) do
		table.insert(endedPlayers, rec)
	end
	for _, rec in ipairs(endedPlayers) do
		if rec.player.Parent then
			self:goLobby(rec, false)
		end
	end
	self:sendStateToZone("lobby")
	print(string.format("[BallHunt] match ended mode=%dv%d", m.mode, m.mode))
end

function MatchService:stepMatch(dt: number, now: number)
	local m = self.match
	if not m then
		return
	end
	local cfg = self.Config
	local sim = m.sim

	if m.overAt == nil then
		if next(m.players) then
			for id, rec in pairs(m.players) do
				if sim.entities[id] then
					sim:setInput(id, rec.moveX, rec.moveZ)
				end
			end
		end
		m.brain:update(sim, dt)
		local events = sim:update(dt)
		if #events > 0 then
			self:broadcastEvents(m, events)
		end
		if sim.phase == "MatchOver" then
			m.overAt = now + cfg.Matchmaking.ResultSeconds
			m.result = {
				winner = sim.winner or "Draw",
				blue = sim.scores.Blue,
				red = sim.scores.Red,
				reason = sim.matchEndReason or "time",
				mode = m.mode,
				resultSeconds = cfg.Matchmaking.ResultSeconds,
			}
			self:sendStateToMatch(m)
		end
	elseif now >= m.overAt then
		self:endMatch(m)
		return
	end

	m.syncAcc += dt
	local interval = 1 / cfg.Runtime.StateSyncHz
	if m.syncAcc >= interval then
		m.syncAcc = m.syncAcc % interval
		self:syncMatchNow(m)
	end
end

-- ----------------------------------------------------------- lobby / hall ---

function MatchService:stepLobby(dt: number)
	local cfg = self.Config
	local hallExitZ = cfg.Hall.Bounds.MaxZ - 0.8 -- 17.2
	for _, rec in ipairs(self.order) do
		if rec.player.Parent then
			if rec.phase == "lobby" then
				local nx, nz, moved = self.LobbyLogic.step(rec.x, rec.z, rec.moveX, rec.moveZ, dt, cfg.Lobby.Speed, cfg.Lobby.Bounds)
				if moved then
					local dx, dz = nx - rec.x, nz - rec.z
					rec.x, rec.z = nx, nz
					local len = math.sqrt(dx * dx + dz * dz)
					if len > 1e-4 then
						rec.fx, rec.fz = dx / len, dz / len
					end
					if self.LobbyLogic.inPortal(rec.x, rec.z, cfg.Lobby.Portal) then
						self:goHall(rec)
						self:sendStateToZone("lobby")
						self:sendStateToZone("hall")
					end
				end
			elseif rec.phase == "hall" then
				local nx, nz, moved = self.LobbyLogic.step(rec.x, rec.z, rec.moveX, rec.moveZ, dt, cfg.Hall.Speed, cfg.Hall.Bounds)
				if moved then
					local dx, dz = nx - rec.x, nz - rec.z
					rec.x, rec.z = nx, nz
					local len = math.sqrt(dx * dx + dz * dz)
					if len > 1e-4 then
						rec.fx, rec.fz = dx / len, dz / len
					end
					if rec.z >= hallExitZ and math.abs(rec.x) <= 6.6 then
						-- Walking out of the exit cancels any queue and returns to the plaza.
						self:leaveQueue(rec)
						self:goLobby(rec, true)
						self:sendStateToZone("hall")
						self:sendStateToZone("lobby")
					end
				end
			end
		end
	end
end

-- --------------------------------------------------------------- players ----

function MatchService:onPlayerAdded(player: Player)
	if self.recs[player.UserId] then
		return
	end
	local cfg = self.Config
	local rec = {
		player = player,
		id = tostring(player.UserId),
		name = player.DisplayName,
		phase = "menu",
		x = cfg.Lobby.Spawn.x,
		z = cfg.Lobby.Spawn.z,
		fx = 0,
		fz = -1,
		moveX = 0,
		moveZ = 0,
		queuedMode = nil,
		inMatch = false,
		team = nil,
		slot = nil,
	}
	self.recs[player.UserId] = rec
	self.byId[rec.id] = rec
	table.insert(self.order, rec)
end

function MatchService:onPlayerRemoving(player: Player)
	local rec = self.recs[player.UserId]
	if not rec then
		return
	end
	local zoneBefore = rec.phase
	-- 1. If they were in the match, hand their cat to a bot (or close the room).
	self:detachFromMatch(rec)
	-- 2. Remove from matchmaking queues.
	if self.mm:queueModeOf(rec.id) ~= nil then
		self.mm:leave(rec.id)
	end
	rec.queuedMode = nil
	self.recs[player.UserId] = nil
	self.byId[rec.id] = nil
	for i, other in ipairs(self.order) do
		if other == rec then
			table.remove(self.order, i)
			break
		end
	end
	if zoneBefore == "lobby" or zoneBefore == "hall" then
		self:sendStateToZone(zoneBefore)
	end
end

-- --------------------------------------------------------------- heartbeat --

function MatchService:step(dt: number)
	self.now = os.clock()
	local cfg = self.Config
	local frameDt = clamp(dt, 0, cfg.Runtime.MaxFrameDt)
	if frameDt <= 0 then
		return
	end

	self:stepLobby(frameDt)

	local action = self.mm:tick(self.now, self.match == nil)
	if action then
		self:startMatch(action)
	end

	if self.match then
		self:stepMatch(frameDt, self.now)
	end

	-- Periodic lobby / hall / queue state sync.
	self.lobbySyncAcc += frameDt
	local interval = 1 / cfg.Matchmaking.LobbySyncHz
	if self.lobbySyncAcc >= interval then
		self.lobbySyncAcc = self.lobbySyncAcc % interval
		for _, rec in ipairs(self.order) do
			if rec.player.Parent and (rec.phase == "lobby" or rec.phase == "hall") then
				self:sendState(rec)
			end
		end
	end
end

-- ---------------------------------------------------------------- remotes ---

function MatchService:start()
	if self.started then
		return
	end
	self.started = true

	self.remotes.Move.OnServerEvent:Connect(function(player: Player, dx: any, dz: any)
		local rec = self.recs[player.UserId]
		if not rec then
			return
		end
		local x, z = self:sanitizeMove(dx, dz)
		rec.moveX, rec.moveZ = x, z
	end)

	self.remotes.Pass.OnServerEvent:Connect(function(player: Player)
		local rec = self.recs[player.UserId]
		local m = self.match
		if not rec or not m or not rec.inMatch then
			return
		end
		if m.sim.entities[rec.id] then
			m.sim:requestPass(rec.id)
		end
	end)

	self.remotes.Kick.OnServerEvent:Connect(function(player: Player)
		local rec = self.recs[player.UserId]
		local m = self.match
		if not rec or not m or not rec.inMatch then
			return
		end
		if m.sim.entities[rec.id] then
			m.sim:requestKick(rec.id)
		end
	end)

	self.remotes.Play.OnServerEvent:Connect(function(player: Player)
		local rec = self.recs[player.UserId]
		if not rec or rec.phase ~= "menu" then
			return
		end
		self:goLobby(rec, false)
		self:sendState(rec)
		self:sendStateToZone("lobby")
	end)

	self.remotes.QueueJoin.OnServerEvent:Connect(function(player: Player, modeArg: any)
		local rec = self.recs[player.UserId]
		if not rec or rec.phase ~= "hall" then
			return
		end
		local mode = tonumber(modeArg)
		if not mode or mode % 1 ~= 0 then
			return
		end
		local ok, err = self.mm:join(mode, rec.id, rec.name, os.clock())
		if not ok then
			local text = "That mode is not available."
			if err == "queue_full" then
				text = "Queue is full of players - try another mode!"
			elseif err == "already_queued" then
				text = "You are already in a queue."
			end
			self:notify(rec, text)
			return
		end
		rec.queuedMode = mode
		self:notify(rec, string.format("Searching for %dv%d...", mode, mode))
		self:sendStateToZone("hall")
	end)

	self.remotes.QueueLeave.OnServerEvent:Connect(function(player: Player)
		local rec = self.recs[player.UserId]
		if not rec or rec.phase ~= "hall" then
			return
		end
		if self:leaveQueue(rec) then
			self:sendStateToZone("hall")
		end
	end)

	self.remotes.LeaveHall.OnServerEvent:Connect(function(player: Player)
		local rec = self.recs[player.UserId]
		if not rec or rec.phase ~= "hall" then
			return
		end
		self:leaveQueue(rec)
		self:goLobby(rec, true)
		self:sendState(rec)
		self:sendStateToZone("hall")
		self:sendStateToZone("lobby")
	end)

	self.remotes.LeaveMatch.OnServerEvent:Connect(function(player: Player)
		local rec = self.recs[player.UserId]
		if not rec or not rec.inMatch then
			return
		end
		self:detachFromMatch(rec)
		self:goLobby(rec, false)
		self:sendState(rec)
		self:sendStateToZone("lobby")
	end)

	-- Replay (spec §4 step 6): only valid while the result screen is showing
	-- for a finished match. The player returns to the hall and re-enters the
	-- SAME mode queue with an aged join time so bots backfill immediately; the
	-- normal authoritative queue/match pipeline then starts the rematch.
	self.remotes.Replay.OnServerEvent:Connect(function(player: Player)
		local rec = self.recs[player.UserId]
		local m = self.match
		if not rec or not m or not rec.inMatch or not m.overAt then
			return
		end
		local mode = m.mode
		m.players[rec.id] = nil
		rec.inMatch = false
		rec.team = nil
		rec.slot = nil
		local entity = m.sim.entities[rec.id]
		if entity and next(m.players) ~= nil then
			self.botCounter += 1
			m.sim:replaceEntity(rec.id, "RBOT_" .. tostring(self.botCounter), true, self:botDisplayName(self.botCounter))
		end
		self:goHall(rec)
		local agedNow = os.clock() - self.Config.Matchmaking.BotFillDelaySeconds
		local ok = self.mm:join(mode, rec.id, rec.name, agedNow)
		if ok then
			rec.queuedMode = mode
		end
		if next(m.players) == nil then
			self.match = nil
		end
		self:sendState(rec)
		self:sendStateToZone("hall")
		self:sendStateToZone("lobby")
	end)

	self.remotes.Ready.OnServerEvent:Connect(function(player: Player)
		local rec = self.recs[player.UserId]
		if not rec then
			return
		end
		self:sendState(rec)
		if rec.inMatch and self.match then
			self:syncMatchNow(self.match)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		self:onPlayerAdded(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		self:onPlayerRemoving(player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		self:onPlayerAdded(player)
	end

	RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(function()
			self:step(dt)
		end)
		if not ok then
			self.errorCount += 1
			if self.lastError ~= tostring(err) then
				self.lastError = tostring(err)
				warn("[BallHunt] step error: " .. tostring(err))
			end
		end
	end)
end

return MatchService
