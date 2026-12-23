--!strict
-- BALL HUNT — server adapter: roster, bots, remotes, snapshots and visuals.
-- All rules live in the pure MatchSim; all bot decisions live in BotBrain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MatchService = {}
MatchService.__index = MatchService

local BOT_NAMES: { [string]: { string } } = {
	Blue = { "Mochi", "Biscuit", "Pebble", "Nori", "Sprout" },
	Red = { "Pepper", "Mango", "Clover", "Dash", "Tango" },
}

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

function MatchService.new(shared: Instance)
	local self = setmetatable({}, MatchService)
	self.shared = shared
	self.Config = require(shared.Config)
	self.Theme = require(shared.Theme)
	self.MatchSim = require(shared.MatchSim)
	self.BotBrain = require(shared.BotBrain)
	self.ArenaBuilder = require(script.Parent.ArenaBuilder)
	self.CatFactory = require(script.Parent.CatFactory)
	self.BallFactory = require(script.Parent.BallFactory)

	self.arena = self.ArenaBuilder.build()
	self.sim = self.MatchSim.new(self.Config)
	self.brain = self.BotBrain.new(self.Config)

	self.humans = {} :: { [number]: any }
	self.humanOrder = {} :: { number }
	self.models = {} :: { [string]: Model }
	self.syncAccumulator = 0
	self.errorCount = 0
	self.lastError = nil
	self.ballAngle = 0
	self.started = false

	self.ballModel = self.BallFactory.create(self.arena.Folders.Ball)
	self.ballModel:PivotTo(CFrame.new(0, 0.08, 0))

	local remotesFolder = self.shared:FindFirstChild("Remotes")
	if not remotesFolder then
		remotesFolder = Instance.new("Folder")
		remotesFolder.Name = "Remotes"
		remotesFolder.Parent = self.shared
	end
	self.remotes = {
		Move = ensureRemote(remotesFolder, "Move"),
		Pass = ensureRemote(remotesFolder, "Pass"),
		StateSync = ensureRemote(remotesFolder, "StateSync"),
		MatchEvent = ensureRemote(remotesFolder, "MatchEvent"),
		Notice = ensureRemote(remotesFolder, "Notice"),
		Ready = ensureRemote(remotesFolder, "Ready"),
	}
	return self
end

function MatchService:botDisplayName(team: string, slot: number): string
	local names = BOT_NAMES[team] or BOT_NAMES.Blue
	local base = names[((slot - 1) % #names) + 1]
	return base
end

-- ------------------------------------------------------------ assignment ----

function MatchService:activeHumanCount(): number
	local n = 0
	for _, uid in ipairs(self.humanOrder) do
		local rec = self.humans[uid]
		if rec and rec.team then
			n += 1
		end
	end
	return n
end

function MatchService:humanCounts(): { [string]: number }
	local counts = { Blue = 0, Red = 0 }
	for _, uid in ipairs(self.humanOrder) do
		local rec = self.humans[uid]
		if rec and rec.team then
			counts[rec.team] += 1
		end
	end
	return counts
end

-- Provisional balancing: send the next human to the team with fewer humans;
-- ties go to Blue. Returns nil when both teams have MaxTeamSize humans.
function MatchService:chooseTeam(): string?
	local counts = self:humanCounts()
	local maxPer = self.Config.Match.MaxTeamSize
	local blue = counts.Blue
	local red = counts.Red
	if blue < red and blue < maxPer then
		return "Blue"
	elseif red < blue and red < maxPer then
		return "Red"
	end
	if blue <= red then
		if blue < maxPer then
			return "Blue"
		end
	elseif red < maxPer then
		return "Red"
	end
	return nil
end

function MatchService:sendAssignment(rec: any)
	local payload = {
		team = rec.team,
		spectating = rec.spectating == true,
		displayName = rec.player.DisplayName,
		teamSize = self.Config.Match.TeamSize,
		maxTeamSize = self.Config.Match.MaxTeamSize,
	}
	pcall(function()
		self.remotes.Notice:FireClient(rec.player, "assignment", payload)
	end)
end

-- ---------------------------------------------------------------- models -----

function MatchService:destroyModel(id: string)
	local model = self.models[id]
	if model then
		model:Destroy()
	end
	self.models[id] = nil
end

function MatchService:destroyAllModels()
	for id in pairs(self.models) do
		self:destroyModel(id)
	end
end

function MatchService:ensureModel(e: any): Model
	local model = self.models[e.id]
	if model then
		return model
	end
	model = self.CatFactory.create(e.team, e.isBot, e.displayName)
	model:SetAttribute("EntityId", e.id)
	model:SetAttribute("Slot", e.slot)
	model.Parent = self.arena.Folders.Cats
	self.models[e.id] = model
	return model
end

function MatchService:updateVisuals()
	local sim = self.sim
	local alive: { [string]: boolean } = {}
	for _, id in ipairs(sim.order) do
		local e = sim.entities[id]
		if e then
			alive[id] = true
			local model = self:ensureModel(e)
			local fx, fz = e.facingX, e.facingZ
			if math.abs(fx) + math.abs(fz) < 0.01 then
				fx = if e.team == "Blue" then 1 else -1
				fz = 0
			end
			local pos = Vector3.new(e.x, 0.09, e.z)
			model:PivotTo(CFrame.lookAt(pos, Vector3.new(e.x + fx, 0.09, e.z + fz)))
		end
	end
	for id in pairs(self.models) do
		if not alive[id] then
			self:destroyModel(id)
		end
	end

	-- Ball visual: roll orientation follows velocity / carrier facing.
	local ball = sim.ball
	local vx, vz = ball.vx, ball.vz
	if ball.carrierId ~= nil then
		local carrier = sim.entities[ball.carrierId]
		if carrier then
			vx, vz = carrier.facingX, carrier.facingZ
		end
	end
	local speed = math.sqrt(vx * vx + vz * vz)
	if speed > 0.05 then
		self.ballAngle = math.atan2(-vz, vx)
	end
	self.ballModel:PivotTo(CFrame.new(ball.x, 0.08, ball.z) * CFrame.Angles(0, self.ballAngle, 0))
end

-- --------------------------------------------------------------- roster -----

function MatchService:desiredTeamSize(team: string): number
	local cfg = self.Config
	local counts = self:humanCounts()
	local other = if team == "Blue" then "Red" else "Blue"
	-- Bots fill to TeamSize, and never leave one side short-handed when the
	-- other side has more humans (up to MaxTeamSize).
	return clamp(math.max(cfg.Match.TeamSize, counts[other]), cfg.Match.TeamSize, cfg.Match.MaxTeamSize)
end

function MatchService:reconcileBots()
	local cfg = self.Config
	local sim = self.sim
	if not cfg.Bots.Enabled then
		return
	end
	for _, team in ipairs(cfg.Teams) do
		local target = self:desiredTeamSize(team)
		local entities = sim:teamEntities(team)

		-- Remove surplus bots, highest slot first. Humans are never removed here.
		if #entities > target then
			local bots = {}
			for _, e in ipairs(entities) do
				if e.isBot then
					table.insert(bots, e)
				end
			end
			table.sort(bots, function(a, b)
				return a.slot > b.slot
			end)
			local surplus = #entities - target
			for i = 1, math.min(surplus, #bots) do
				self:destroyModel(bots[i].id)
				sim:removeEntity(bots[i].id)
			end
			entities = sim:teamEntities(team)
		end

		-- Fill every empty slot up to target with a bot.
		if #entities < target then
			local used: { [number]: boolean } = {}
			for _, e in ipairs(entities) do
				used[e.slot] = true
			end
			local count = #entities
			for slot = 1, cfg.Match.MaxTeamSize do
				if count >= target then
					break
				end
				if not used[slot] then
					local botId = "BOT_" .. team .. "_" .. tostring(slot)
					if not sim.entities[botId] then
						local botName = self:botDisplayName(team, slot)
						local created = sim:addEntity(botId, team, true, botName, slot)
						if created then
							count += 1
						end
					end
				end
			end
		end
	end
end

-- Tries to seat a human record on `team`, replacing that team's lowest-slot
-- bot (keeping its exact position and ball links) or taking a free slot.
-- PROVISIONAL (O-16): slot 1 is the kickoff taker, so a joining human takes
-- over the most involved bot and is in the play immediately instead of
-- standing at a deep cover spot.
function MatchService:tryAdmitHuman(rec: any, team: string): boolean
	local sim = self.sim
	local bot: any = nil
	for _, e in ipairs(sim:teamEntities(team)) do
		if e.isBot and (not bot or e.slot < bot.slot) then
			bot = e
		end
	end
	if bot then
		local entity = sim:replaceEntity(bot.id, rec.id, false, rec.player.DisplayName)
		if entity then
			self:destroyModel(bot.id)
			rec.team = team
			rec.spectating = false
			return true
		end
	end
	-- No bot to swap with: only possible if bots are disabled or the team is
	-- below strength with no bots; addEntity enforces MaxTeamSize.
	local entity = sim:addEntity(rec.id, team, false, rec.player.DisplayName)
	if entity then
		rec.team = team
		rec.spectating = false
		return true
	end
	return false
end

function MatchService:promoteSpectators()
	for _, uid in ipairs(self.humanOrder) do
		local rec = self.humans[uid]
		if rec and rec.spectating then
			local team = self:chooseTeam()
			if team and self:tryAdmitHuman(rec, team) then
				self:sendAssignment(rec)
			end
		end
	end
end

function MatchService:onPlayerAdded(player: Player)
	if self.humans[player.UserId] then
		return
	end
	local rec = {
		player = player,
		id = tostring(player.UserId),
		team = nil :: string?,
		spectating = false,
	}
	self.humans[player.UserId] = rec
	table.insert(self.humanOrder, player.UserId)

	local team = self:chooseTeam()
	if team then
		if not self:tryAdmitHuman(rec, team) then
			rec.team = nil
			rec.spectating = true
		end
	else
		rec.spectating = true
	end

	self:promoteSpectators()
	self:reconcileBots()
	self:sendAssignment(rec)
	self:syncNow()
end

function MatchService:onPlayerRemoving(player: Player)
	local rec = self.humans[player.UserId]
	if not rec then
		return
	end
	self.humans[player.UserId] = nil
	for i, uid in ipairs(self.humanOrder) do
		if uid == player.UserId then
			table.remove(self.humanOrder, i)
			break
		end
	end

	if rec.team and self.sim.entities[rec.id] then
		local old = self.sim.entities[rec.id]
		local slot = old.slot
		local team = old.team
		if self:activeHumanCount() > 0 then
			if self.Config.Bots.Enabled then
				-- Hand the cat over to a bot at the same spot so play continues.
				local botId = "BOT_" .. team .. "_" .. tostring(slot)
				if self.sim.entities[botId] then
					self.sim:removeEntity(botId)
				end
				local entity = self.sim:replaceEntity(rec.id, botId, true, self:botDisplayName(team, slot))
				if not entity then
					self.sim:removeEntity(rec.id)
				end
			else
				self.sim:removeEntity(rec.id)
			end
			self:destroyModel(rec.id)
		else
			-- Last human left: clear the pitch and wait for the next player.
			self:clearMatch()
		end
	end

	if self:activeHumanCount() > 0 then
		self:promoteSpectators()
		self:reconcileBots()
	end
	self:syncNow()
end

function MatchService:clearMatch()
	for _, id in ipairs(table.clone(self.sim.order)) do
		self:destroyModel(id)
	end
	self.sim:clearEntities()
	self:destroyAllModels()
	self.sim:newMatch()
	self.sim:drainEvents()
	self.syncAccumulator = 0
	self:updateVisuals()
end

-- --------------------------------------------------------------- network ----

function MatchService:processEvents(events: { any })
	if #events == 0 then
		return
	end
	for _, event in ipairs(events) do
		pcall(function()
			self.remotes.MatchEvent:FireAllClients(event)
		end)
	end
end

function MatchService:syncNow()
	if self:activeHumanCount() <= 0 then
		return
	end
	local snapshot = self.sim:getSnapshot()
	pcall(function()
		self.remotes.StateSync:FireAllClients(snapshot)
	end)
end

function MatchService:step(dt: number)
	if self:activeHumanCount() <= 0 then
		return
	end
	local frameDt = clamp(dt, 0, self.Config.Runtime.MaxFrameDt)
	if frameDt <= 0 then
		return
	end
	self.brain:update(self.sim, frameDt)
	local events = self.sim:update(frameDt)
	self:processEvents(events)
	self:updateVisuals()

	self.syncAccumulator += frameDt
	local interval = 1 / self.Config.Runtime.StateSyncHz
	if self.syncAccumulator >= interval then
		self.syncAccumulator = self.syncAccumulator % interval
		self:syncNow()
	end
end

function MatchService:start()
	if self.started then
		return
	end
	self.started = true

	-- Client -> server: movement vector only. The server never accepts positions.
	self.remotes.Move.OnServerEvent:Connect(function(player: Player, dx: any, dz: any)
		local rec = self.humans[player.UserId]
		if not rec or rec.spectating or not rec.team then
			return
		end
		if not isFiniteNumber(dx) or not isFiniteNumber(dz) then
			return
		end
		if not self.sim.entities[rec.id] then
			return
		end
		self.sim:setInput(rec.id, dx, dz)
	end)

	-- Client -> server: request a pass. Timing/target rules live in MatchSim.
	self.remotes.Pass.OnServerEvent:Connect(function(player: Player)
		local rec = self.humans[player.UserId]
		if not rec or rec.spectating or not rec.team then
			return
		end
		if not self.sim.entities[rec.id] then
			return
		end
		self.sim:requestPass(rec.id)
	end)

	-- Client boot handshake: the client may load after PlayerAdded already
	-- fired, so it asks for its assignment and a fresh snapshot once ready.
	self.remotes.Ready.OnServerEvent:Connect(function(player: Player)
		local rec = self.humans[player.UserId]
		if not rec then
			return
		end
		self:sendAssignment(rec)
		pcall(function()
			self.remotes.StateSync:FireClient(player, self.sim:getSnapshot())
		end)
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

	self:updateVisuals()
	self:syncNow()
end

return MatchService
