--!strict
-- BALL HUNT — pure Luau match rules and simulation.
--
-- No Roblox APIs are used here, so the exact rules that run on the Roblox
-- server can be exercised deterministically in Lune (see tests/).
--
-- Coordinates: X runs along the pitch (-40 Blue goal .. +40 Red goal), Z runs
-- across it (-22.5 .. +22.5). Blue attacks toward +X, Red attacks toward -X.

local MatchSim = {}
MatchSim.__index = MatchSim

local EPSILON = 0.0001
local SQRT2 = math.sqrt(2)

local function clamp(v: number, lo: number, hi: number): number
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

local function clampInput(v: number): number
	if v ~= v or v == math.huge or v == -math.huge then -- NaN / infinity guard
		return 0
	end
	return clamp(v, -1, 1)
end

local function otherTeam(team: string): string
	return if team == "Blue" then "Red" else "Blue"
end

local function attackDirection(team: string): number
	return if team == "Blue" then 1 else -1
end

local function copyScores(scores: { [string]: number }): { [string]: number }
	return { Blue = scores.Blue, Red = scores.Red }
end

local function newBallTable()
	return {
		x = 0,
		z = 0,
		vx = 0,
		vz = 0,
		carrierId = nil :: string?,
		flight = nil :: any,
		lastTeam = nil :: string?,
		graceUntil = 0,
		pickupBlockedId = nil :: string?,
		pickupBlockedUntil = 0,
		bounces = 0,
		kick = nil :: any,
	}
end

function MatchSim.new(config: any)
	assert(type(config) == "table", "MatchSim.new requires Config")
	assert(config.Arena and config.Ball and config.Match, "Config is missing required sections")

	local self = setmetatable({}, MatchSim)
	self.config = config
	self.now = 0
	self.matchNumber = 0
	self.entities = {} :: { [string]: any }
	self.order = {} :: { string }
	self.events = {} :: { any }
	self.scores = { Blue = 0, Red = 0 }
	self.winner = nil :: string?
	self.matchEndReason = nil :: string?
	self.phase = "Countdown"
	self.clock = config.Match.DurationSeconds
	self.phaseTimer = config.Match.CountdownSeconds
	self.kickoffTeam = config.Match.InitialKickoffTeam
	self.lastScorer = nil :: string?
	self.nextKickoffOverride = nil :: string?
	self.ball = newBallTable()

	self:newMatch()
	return self
end

-- ------------------------------------------------------------------ events --

function MatchSim:pushEvent(event: any)
	event.time = self.now
	table.insert(self.events, event)
end

function MatchSim:drainEvents(): { any }
	local events = self.events
	self.events = {}
	return events
end

-- ------------------------------------------------------------------ lookup --

function MatchSim:getEntity(id: string?): any
	if id == nil then
		return nil
	end
	return self.entities[id]
end

function MatchSim:getCarrier(): any
	return self.entities[self.ball.carrierId or ""]
end

function MatchSim:teamEntities(team: string): { any }
	local list = {}
	for _, id in ipairs(self.order) do
		local e = self.entities[id]
		if e and e.team == team then
			table.insert(list, e)
		end
	end
	return list
end

function MatchSim:formationSpot(team: string, slot: number): (number, number)
	local f = self.config.Formation[slot] or self.config.Formation[1]
	local dir = attackDirection(team)
	-- Blue starts on the left (-X), Red on the right (+X).
	return -dir * f.x, f.z
end

-- --------------------------------------------------------------- lifecycle --

local function resetBallPos(self: any)
	local ball = self.ball
	ball.carrierId = nil
	ball.flight = nil
	ball.vx = 0
	ball.vz = 0
	ball.lastTeam = nil
	ball.graceUntil = 0
	ball.pickupBlockedId = nil
	ball.pickupBlockedUntil = 0
	ball.bounces = 0
	ball.kick = nil
end

function MatchSim:updateHeldBallPosition()
	local ball = self.ball
	local carrier = self:getCarrier()
	if not carrier then
		return
	end
	local cfg = self.config
	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	ball.x = clamp(carrier.x + carrier.facingX * cfg.Ball.HoldDistance, -maxX, maxX)
	ball.z = clamp(carrier.z + carrier.facingZ * cfg.Ball.HoldDistance, -maxZ, maxZ)
	ball.vx = carrier.vx
	ball.vz = carrier.vz
	ball.lastTeam = carrier.team
end

-- Places every cat at a formation table (team attacking +X, mirrored in X).
local function placeTeamAtFormation(self: any, spots: any)
	for _, id in ipairs(self.order) do
		local e = self.entities[id]
		if e then
			local f = spots[e.slot] or spots[1]
			local dir = attackDirection(e.team)
			e.x = -dir * f.x
			e.z = f.z
			e.inputX = 0
			e.inputZ = 0
			e.vx = 0
			e.vz = 0
			e.facingX = dir
			e.facingZ = 0
			e.passReadyAt = 0
			e.stealReadyAt = 0
			e.kickReadyAt = 0
		end
	end
end

-- Lowest-slot cat of a team (the kickoff / restart taker).
local function lowestSlotEntity(self: any, team: string): any?
	local receiver = nil
	local bestSlot = math.huge
	for _, id in ipairs(self.order) do
		local e = self.entities[id]
		if e and e.team == team and e.slot < bestSlot then
			bestSlot = e.slot
			receiver = e
		end
	end
	return receiver
end

-- Places every cat at its team's formation for the given kickoff team and
-- gives the ball to the lowest-slot cat of that team.
function MatchSim:resetPositions(kickoffTeam: string)
	self.kickoffTeam = kickoffTeam
	resetBallPos(self)
	placeTeamAtFormation(self, self.config.Formation)

	-- Lowest slot number on the kickoff team gets the restart.
	local receiver = lowestSlotEntity(self, kickoffTeam)

	if receiver then
		self.ball.carrierId = receiver.id
		self.ball.graceUntil = self.now + self.config.Ball.InitialStealGrace
		self.ball.lastTeam = kickoffTeam
		self:updateHeldBallPosition()
	else
		self.ball.x = 0
		self.ball.z = 0
	end
end

-- Starts a brand-new match (scores reset, countdown begins, next kickoff team
-- alternates when Config.Match.AlternateKickoff is true).
function MatchSim:newMatch()
	local cfg = self.config
	local previousKickoff = self.kickoffTeam
	self.matchNumber += 1
	self.scores = { Blue = 0, Red = 0 }
	self.winner = nil
	self.matchEndReason = nil
	self.lastScorer = nil
	self.clock = cfg.Match.DurationSeconds
	self.phaseTimer = cfg.Match.CountdownSeconds
	self.phase = "Countdown"

	if self.matchNumber == 1 or not cfg.Match.AlternateKickoff then
		self.kickoffTeam = self.nextKickoffOverride or cfg.Match.InitialKickoffTeam
	else
		self.kickoffTeam = otherTeam(previousKickoff)
	end

	self:resetPositions(self.kickoffTeam)
	self:pushEvent({ type = "new_match", matchNumber = self.matchNumber, kickoffTeam = self.kickoffTeam })
end

-- ---------------------------------------------------------------- roster ----

function MatchSim:addEntity(id: string, team: string, isBot: boolean, displayName: string?, preferredSlot: number?): (any?, string?)
	assert(type(id) == "string" and #id > 0, "Entity id must be a non-empty string")
	if self.entities[id] then
		return nil, "duplicate"
	end
	if team ~= "Blue" and team ~= "Red" then
		return nil, "bad_team"
	end

	local maxTeam = self.config.Match.MaxTeamSize
	local usedSlots: { [number]: boolean } = {}
	local count = 0
	for _, e in pairs(self.entities) do
		if e.team == team then
			usedSlots[e.slot] = true
			count += 1
		end
	end
	if count >= maxTeam then
		return nil, "team_full"
	end

	local slot = preferredSlot
	if not slot or slot < 1 or slot > maxTeam or usedSlots[slot] then
		slot = nil
		for s = 1, maxTeam do
			if not usedSlots[s] then
				slot = s
				break
			end
		end
	end
	if not slot then
		return nil, "no_slot"
	end

	local dir = attackDirection(team)
	local x, z = self:formationSpot(team, slot)
	local entity = {
		id = id,
		team = team,
		isBot = isBot == true,
		displayName = displayName or id,
		slot = slot :: number,
		x = x,
		z = z,
		vx = 0,
		vz = 0,
		inputX = 0,
		inputZ = 0,
		facingX = dir,
		facingZ = 0,
		passReadyAt = 0,
		stealReadyAt = 0,
		kickReadyAt = 0,
	}
	self.entities[id] = entity
	table.insert(self.order, id)

	-- If the ball is waiting for a kickoff-taker in Countdown, hand it over.
	if
		self.phase == "Countdown"
		and self.kickoffTeam == team
		and self.ball.carrierId == nil
		and self.ball.flight == nil
	then
		self.ball.carrierId = id
		self.ball.graceUntil = self.now + self.config.Ball.InitialStealGrace
		self.ball.lastTeam = team
		self:updateHeldBallPosition()
	end

	return entity, nil
end

function MatchSim:removeEntity(id: string): any?
	local e = self.entities[id]
	if not e then
		return nil
	end
	self.entities[id] = nil
	for i, existingId in ipairs(self.order) do
		if existingId == id then
			table.remove(self.order, i)
			break
		end
	end

	local ball = self.ball
	local wasCarrier = ball.carrierId == id
	if wasCarrier then
		-- Ball becomes live and loose where the carrier dropped it.
		local dirX, dirZ = e.facingX, e.facingZ
		local speed = self.config.Movement.HumanSpeed * 0.35
		ball.carrierId = nil
		ball.flight = nil
		ball.kick = nil
		ball.x = clamp(e.x, -(self.config.Arena.HalfLength - self.config.Arena.BoundsInsetX), self.config.Arena.HalfLength - self.config.Arena.BoundsInsetX)
		ball.z = clamp(e.z, -(self.config.Arena.HalfWidth - self.config.Arena.BoundsInsetZ), self.config.Arena.HalfWidth - self.config.Arena.BoundsInsetZ)
		ball.vx = dirX * speed
		ball.vz = dirZ * speed
		ball.graceUntil = 0
		ball.pickupBlockedId = id
		ball.pickupBlockedUntil = self.now + self.config.Ball.PickupBlockSeconds
		ball.lastTeam = e.team
		self:pushEvent({ type = "drop", playerId = id, team = e.team, x = ball.x, z = ball.z })
	else
		if ball.flight and ball.flight.toId == id then
			-- Pass keeps flying toward the vacated space; others may still catch it.
			ball.flight.toId = nil
		end
		-- A removed non-carrier loses any pickup block it was serving.
		if ball.pickupBlockedId == id then
			ball.pickupBlockedId = nil
			ball.pickupBlockedUntil = 0
		end
	end
	return e
end

-- Swaps an entity for another id while keeping the exact same slot, position,
-- velocity, facing and ball relationships. Used by the server when a human
-- replaces a bot (or a bot replaces a departing human) mid-match.
function MatchSim:replaceEntity(oldId: string, newId: string, isBot: boolean, displayName: string?): (any?, string?)
	local old = self.entities[oldId]
	if not old then
		return nil, "missing"
	end
	if newId == oldId then
		return old, nil
	end
	if type(newId) ~= "string" or #newId == 0 then
		return nil, "bad_id"
	end
	if self.entities[newId] then
		return nil, "duplicate"
	end

	local entity = {
		id = newId,
		team = old.team,
		isBot = isBot == true,
		displayName = displayName or newId,
		slot = old.slot,
		x = old.x,
		z = old.z,
		vx = old.vx,
		vz = old.vz,
		inputX = 0,
		inputZ = 0,
		facingX = old.facingX,
		facingZ = old.facingZ,
		passReadyAt = old.passReadyAt,
		stealReadyAt = old.stealReadyAt or 0,
		kickReadyAt = old.kickReadyAt or 0,
	}
	self.entities[oldId] = nil
	self.entities[newId] = entity
	for i, existingId in ipairs(self.order) do
		if existingId == oldId then
			self.order[i] = newId
			break
		end
	end

	local ball = self.ball
	if ball.carrierId == oldId then
		ball.carrierId = newId
	end
	if ball.flight then
		if ball.flight.toId == oldId then
			ball.flight.toId = newId
		end
		if ball.flight.fromId == oldId then
			ball.flight.fromId = newId
		end
	end
	if ball.pickupBlockedId == oldId then
		ball.pickupBlockedId = newId
	end

	self:pushEvent({
		type = "replace",
		oldId = oldId,
		newId = newId,
		team = entity.team,
		slot = entity.slot,
		isBot = entity.isBot,
	})
	return entity, nil
end

-- Remove every entity without producing drop events (used when a server
-- empties out and the round is about to be reset).
function MatchSim:clearEntities()
	for _, id in ipairs(self.order) do
		self.entities[id] = nil
	end
	self.order = {}
	self.ball.carrierId = nil
	self.ball.flight = nil
	self.ball.vx = 0
	self.ball.vz = 0
	self.ball.pickupBlockedId = nil
	self.ball.pickupBlockedUntil = 0
	self.ball.graceUntil = 0
	self.ball.kick = nil
end

-- ----------------------------------------------------------------- input ----

function MatchSim:setInput(id: string, dx: number, dz: number)
	local e = self.entities[id]
	if not e then
		return
	end
	dx = clampInput(dx or 0)
	dz = clampInput(dz or 0)
	local m = math.sqrt(dx * dx + dz * dz)
	if m > 1 then
		dx /= m
		dz /= m
	end
	if m < self.config.Movement.FacingDeadzone then
		e.inputX = 0
		e.inputZ = 0
	else
		e.inputX = dx
		e.inputZ = dz
	end
end

function MatchSim:clearInputs()
	for _, e in pairs(self.entities) do
		e.inputX = 0
		e.inputZ = 0
		e.vx = 0
		e.vz = 0
	end
end

-- ------------------------------------------------------------------ pass ----

function MatchSim:selectPassTarget(carrier: any, aimX: number, aimZ: number): any?
	local cfg = self.config
	local bestAligned = nil
	local bestAlignedScore = -math.huge
	local nearest = nil
	local nearestScore = math.huge

	for _, id in ipairs(self.order) do
		local mate = self.entities[id]
		if mate and mate.team == carrier.team and mate.id ~= carrier.id then
			local dx = mate.x - carrier.x
			local dz = mate.z - carrier.z
			local dist = math.sqrt(dx * dx + dz * dz)
			if dist > 0.01 and dist <= cfg.Ball.MaxPassRange then
				local dot = (dx * aimX + dz * aimZ) / dist
				local alignedScore = dot * 3.0 - dist * 0.025
				if dot >= cfg.Ball.PassAimMinDot and alignedScore > bestAlignedScore then
					bestAligned = mate
					bestAlignedScore = alignedScore
				end
				if dist < nearestScore then
					nearest = mate
					nearestScore = dist
				end
			end
		end
	end

	return bestAligned or nearest
end

-- Requests a pass from `id`. Returns (accepted, targetOrReason). The caller
-- should pass a movement vector via setInput first to aim the pass; when idle
-- the carrier's facing direction is used.
function MatchSim:requestPass(id: string): (boolean, string?)
	if self.phase ~= "Playing" then
		return false, "not_playing"
	end
	local ball = self.ball
	local carrier = self.entities[id]
	if not carrier or ball.carrierId ~= id then
		return false, "not_carrier"
	end
	if self.now < carrier.passReadyAt then
		return false, "cooldown"
	end

	local cfg = self.config
	local aimX = carrier.inputX
	local aimZ = carrier.inputZ
	local mag = math.sqrt(aimX * aimX + aimZ * aimZ)
	if mag < 0.15 then
		aimX = carrier.facingX
		aimZ = carrier.facingZ
	else
		aimX /= mag
		aimZ /= mag
	end

	local target = self:selectPassTarget(carrier, aimX, aimZ)
	if not target then
		self:pushEvent({ type = "pass_fail", playerId = id, reason = "no_target" })
		return false, "no_target"
	end

	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	local lead = cfg.Ball.PassLeadSeconds
	local targetX = clamp(target.x + target.vx * lead, -maxX, maxX)
	local targetZ = clamp(target.z + target.vz * lead, -maxZ, maxZ)

	local startX = clamp(carrier.x + carrier.facingX * 0.95, -maxX, maxX)
	local startZ = clamp(carrier.z + carrier.facingZ * 0.95, -maxZ, maxZ)
	local dx = targetX - startX
	local dz = targetZ - startZ
	local dist = math.sqrt(dx * dx + dz * dz)
	local dirX: number
	local dirZ: number
	if dist < 0.05 then
		dirX, dirZ = carrier.facingX, carrier.facingZ
	else
		dirX, dirZ = dx / dist, dz / dist
	end

	ball.carrierId = nil
	ball.kick = nil
	ball.x = startX
	ball.z = startZ
	ball.vx = dirX * cfg.Ball.PassSpeed
	ball.vz = dirZ * cfg.Ball.PassSpeed
	ball.lastTeam = carrier.team
	ball.graceUntil = 0
	ball.pickupBlockedId = nil
	ball.pickupBlockedUntil = 0
	ball.flight = {
		fromId = carrier.id,
		toId = target.id,
		team = carrier.team,
		time = 0,
		bounces = 0,
		startX = startX,
		startZ = startZ,
		targetX = targetX,
		targetZ = targetZ,
	}

	carrier.passReadyAt = self.now + cfg.Ball.PassCooldownSeconds
	self:pushEvent({
		type = "pass",
		playerId = carrier.id,
		fromId = carrier.id,
		targetId = target.id,
		team = carrier.team,
		x = startX,
		z = startZ,
		targetX = targetX,
		targetZ = targetZ,
		vx = ball.vx,
		vz = ball.vz,
	})
	return true, target.id
end


-- Requests a long, loose directional kick from `id` (the carrier). The ball
-- leaves with high speed and light drag for a short attribution window; any
-- cat (including the kicker after a short self-block) can pick it up, and if
-- the kicked ball crosses the opponent goal line it counts for the kicker's
-- team exactly once. Uses the carrier's movement input as aim, else facing.
function MatchSim:requestKick(id: string): (boolean, string?)
	if self.phase ~= "Playing" then
		return false, "not_playing"
	end
	local ball = self.ball
	local carrier = self.entities[id]
	if not carrier or ball.carrierId ~= id then
		return false, "not_carrier"
	end
	if self.now < (carrier.kickReadyAt or 0) then
		return false, "cooldown"
	end

	local cfg = self.config
	local aimX = carrier.inputX
	local aimZ = carrier.inputZ
	local mag = math.sqrt(aimX * aimX + aimZ * aimZ)
	if mag < 0.15 then
		aimX = carrier.facingX
		aimZ = carrier.facingZ
	else
		aimX /= mag
		aimZ /= mag
	end

	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	local startX = clamp(carrier.x + aimX * 0.95, -maxX, maxX)
	local startZ = clamp(carrier.z + aimZ * 0.95, -maxZ, maxZ)

	ball.carrierId = nil
	ball.flight = nil
	ball.x = startX
	ball.z = startZ
	ball.vx = aimX * cfg.Ball.KickSpeed
	ball.vz = aimZ * cfg.Ball.KickSpeed
	ball.lastTeam = carrier.team
	ball.graceUntil = 0
	ball.bounces = 0
	ball.pickupBlockedId = carrier.id
	ball.pickupBlockedUntil = self.now + (cfg.Ball.KickPickupBlockSeconds or 0.4)
	ball.kick = {
		fromId = carrier.id,
		team = carrier.team,
		time = 0,
	}
	carrier.kickReadyAt = self.now + cfg.Ball.KickCooldownSeconds
	self:pushEvent({
		type = "kick",
		playerId = carrier.id,
		team = carrier.team,
		x = startX,
		z = startZ,
		dirX = aimX,
		dirZ = aimZ,
		vx = ball.vx,
		vz = ball.vz,
	})
	return true, nil
end

-- ------------------------------------------------------------ possession ----

local function giveBall(self: any, entity: any, method: string)
	local cfg = self.config
	local ball = self.ball
	ball.carrierId = entity.id
	ball.flight = nil
	ball.kick = nil
	ball.vx = entity.vx
	ball.vz = entity.vz
	ball.lastTeam = entity.team
	ball.bounces = 0
	ball.pickupBlockedId = nil
	ball.pickupBlockedUntil = 0
	local grace = if method == "kickoff" then cfg.Ball.InitialStealGrace else cfg.Ball.StealGraceSeconds
	ball.graceUntil = self.now + grace
	self:updateHeldBallPosition()
end

local function trySteal(self: any, carrier: any): any?
	local ball = self.ball
	if self.now < ball.graceUntil then
		return nil
	end
	local radius = self.config.Ball.StealRadius
	local bestOpponent = nil
	local bestDist = radius + EPSILON
	for _, id in ipairs(self.order) do
		local e = self.entities[id]
		if e and e.team ~= carrier.team and self.now >= (e.stealReadyAt or 0) then
			local dx = e.x - carrier.x
			local dz = e.z - carrier.z
			local dist = math.sqrt(dx * dx + dz * dz)
			if dist <= bestDist then
				bestDist = dist
				bestOpponent = e
			end
		end
	end
	if not bestOpponent then
		return nil
	end

	local tackler = bestOpponent
	local oldCarrier = carrier
	-- The dispossessed cat is locked out of stealing back for a short while.
	oldCarrier.stealReadyAt = self.now + self.config.Ball.StealBackBlockSeconds
	tackler.stealReadyAt = 0
	giveBall(self, tackler, "steal")
	self:pushEvent({
		type = "steal",
		playerId = tackler.id,
		fromId = oldCarrier.id,
		team = tackler.team,
		fromTeam = oldCarrier.team,
		x = oldCarrier.x,
		z = oldCarrier.z,
		ballX = self.ball.x,
		ballZ = self.ball.z,
	})
	return tackler
end

local function resolveFlightCatch(self: any): any?
	local ball = self.ball
	local flight = ball.flight
	if not flight then
		return nil
	end
	local cfg = self.config
	if flight.time < 0.035 then
		return nil
	end

	local best: any = nil
	local bestMetric = math.huge
	for _, id in ipairs(self.order) do
		local e = self.entities[id]
		if e and e.id ~= flight.fromId then
			local dx = e.x - ball.x
			local dz = e.z - ball.z
			local dist = math.sqrt(dx * dx + dz * dz)
			local radius: number
			local bonus = 0
			if e.team == flight.team then
				if e.id == flight.toId then
					radius = cfg.Ball.CatchRadius
					bonus = 0.25
				else
					radius = cfg.Ball.AssistCatchRadius
				end
			else
				radius = cfg.Ball.InterceptRadius
			end
			if dist <= radius then
				local metric = dist - bonus
				if metric < bestMetric then
					bestMetric = metric
					best = e
				end
			end
		end
	end

	if not best then
		return nil
	end

	local wasInterception = best.team ~= flight.team
	local fromId = flight.fromId
	giveBall(self, best, "catch")
	if wasInterception then
		self:pushEvent({
			type = "intercept",
			playerId = best.id,
			fromId = fromId,
			team = best.team,
			fromTeam = flight.team,
			x = best.x,
			z = best.z,
		})
	else
		self:pushEvent({
			type = "catch",
			playerId = best.id,
			fromId = fromId,
			team = best.team,
			x = best.x,
			z = best.z,
			target = best.id == flight.toId,
		})
	end
	return best
end

local function resolveLoosePickup(self: any): any?
	local ball = self.ball
	local radius = self.config.Ball.LoosePickupRadius
	local best: any = nil
	local bestDist = radius + EPSILON
	local blockedId = ball.pickupBlockedId
	local blockedActive = blockedId ~= nil and self.now < ball.pickupBlockedUntil
	for _, id in ipairs(self.order) do
		local e = self.entities[id]
		if e then
			local eligible = not (blockedActive and e.id == blockedId)
			if eligible then
				local dx = e.x - ball.x
				local dz = e.z - ball.z
				local dist = math.sqrt(dx * dx + dz * dz)
				if dist <= bestDist then
					bestDist = dist
					best = e
				end
			end
		end
	end
	if not best then
		return nil
	end
	giveBall(self, best, "pickup")
	self:pushEvent({ type = "pickup", playerId = best.id, team = best.team, x = best.x, z = best.z })
	return best
end

-- ------------------------------------------------------------------ ball ----

local function bounceBallInBounds(self: any, damping: number): boolean
	local cfg = self.config
	local ball = self.ball
	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	local hitX = false
	local hitZ = false
	if ball.x < -maxX then
		ball.x = -maxX
		ball.vx = math.abs(ball.vx) * damping
		hitX = true
	elseif ball.x > maxX then
		ball.x = maxX
		ball.vx = -math.abs(ball.vx) * damping
		hitX = true
	end
	if ball.z < -maxZ then
		ball.z = -maxZ
		ball.vz = math.abs(ball.vz) * damping
		hitZ = true
	elseif ball.z > maxZ then
		ball.z = maxZ
		ball.vz = -math.abs(ball.vz) * damping
		hitZ = true
	end
	return hitX or hitZ
end

local function updateBall(self: any, dt: number)
	local cfg = self.config
	local ball = self.ball

	if ball.flight then
		local flight = ball.flight
		flight.time += dt
		ball.x += ball.vx * dt
		ball.z += ball.vz * dt

		local hit = bounceBallInBounds(self, cfg.Ball.BounceDamping)
		if hit then
			flight.bounces += 1
			ball.bounces += 1
			ball.pickupBlockedId = flight.fromId
			ball.pickupBlockedUntil = self.now + cfg.Ball.PickupBlockSeconds
			self:pushEvent({
				type = "ball_bounce",
				x = ball.x,
				z = ball.z,
				team = flight.team,
				bounces = ball.bounces,
			})
		end

		if flight.time >= cfg.Ball.PassFlightSeconds then
			-- Pass ran out of time: it becomes a normal loose ball.
			ball.flight = nil
			ball.graceUntil = 0
			self:pushEvent({ type = "ball_loose", x = ball.x, z = ball.z })
		end
		return
	end

	-- Loose ball: drag to a stop with soft bounces. A recently kicked ball
	-- keeps its attribution for a short flight window and uses lighter drag.
	local kicked = ball.kick ~= nil
	if ball.kick then
		ball.kick.time += dt
		if ball.kick.time > cfg.Ball.KickFlightSeconds then
			ball.kick = nil
			kicked = false
		end
	end
	local speed = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	if speed > 0 then
		local drag = if kicked then cfg.Ball.KickDrag else cfg.Ball.LooseDrag
		local decay = math.exp(-drag * dt)
		ball.vx *= decay
		ball.vz *= decay
		if speed * decay < cfg.Ball.LooseStopSpeed then
			ball.vx = 0
			ball.vz = 0
		end
	end
	ball.x += ball.vx * dt
	ball.z += ball.vz * dt
	local hit = bounceBallInBounds(self, cfg.Ball.BounceDamping)
	if hit then
		-- A kick that reaches the opponent end line is evaluated by
		-- checkKickGoal right after updateBall; keep its attribution for that
		-- check even though the ball has already touched the back wall.
		local keepKick = false
		if ball.kick then
			local scoreX = cfg.Arena.HalfLength - cfg.Arena.ScoreLineInset
			if ball.kick.team == "Blue" and ball.x >= scoreX - EPSILON then
				keepKick = true
			elseif ball.kick.team == "Red" and ball.x <= -scoreX + EPSILON then
				keepKick = true
			end
		end
		if not keepKick then
			ball.kick = nil
		end
		local remaining = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
		if remaining > 1.2 then
			self:pushEvent({ type = "ball_bounce", x = ball.x, z = ball.z, team = nil, bounces = ball.bounces })
		end
	end
end

-- ----------------------------------------------------------------- score ----

local function finishMatch(self: any, reason: string)
	if self.phase == "MatchOver" then
		return
	end
	self.phase = "MatchOver"
	self.phaseTimer = self.config.Match.MatchOverSeconds
	self.matchEndReason = reason
	if reason == "time" then
		self.clock = 0
	end
	if self.scores.Blue > self.scores.Red then
		self.winner = "Blue"
	elseif self.scores.Red > self.scores.Blue then
		self.winner = "Red"
	else
		self.winner = "Draw"
	end
	self.ball.carrierId = nil
	self.ball.flight = nil
	self.ball.vx = 0
	self.ball.vz = 0
	self:clearInputs()
	self:pushEvent({
		type = "match_end",
		reason = reason,
		winner = self.winner,
		scores = copyScores(self.scores),
		matchNumber = self.matchNumber,
	})
end

local function awardGoal(self: any, team: string, scorerId: string, x: number, z: number, viaKick: boolean, timeWouldExpire: boolean): boolean
	local cfg = self.config
	self.scores[team] += 1
	self.lastScorer = team
	self.ball.kick = nil
	self:pushEvent({
		type = "goal",
		team = team,
		playerId = scorerId,
		x = x,
		z = z,
		scores = copyScores(self.scores),
		matchNumber = self.matchNumber,
		viaKick = viaKick,
	})

	local limitReached = self.scores[team] >= cfg.Match.ScoreLimit
	if limitReached or timeWouldExpire then
		finishMatch(self, if limitReached then "score_limit" else "time")
	else
		-- GoalCelebration: gameplay is locked, the score is already updated and
		-- the GOAL! banner is shown. KickoffReset starts when this timer ends.
		self.phase = "GoalCelebration"
		self.phaseTimer = cfg.Match.GoalCelebrationSeconds
		self.ball.carrierId = nil
		self.ball.flight = nil
		self.ball.kick = nil
		self.ball.vx = 0
		self.ball.vz = 0
		self:clearInputs()
	end
	return true
end

local function checkGoal(self: any, carrier: any, timeWouldExpire: boolean): boolean
	local cfg = self.config
	local scoreX = cfg.Arena.HalfLength - cfg.Arena.ScoreLineInset
	local team: string? = nil
	if carrier.team == "Blue" and carrier.x >= scoreX - EPSILON then
		team = "Blue"
	elseif carrier.team == "Red" and carrier.x <= -scoreX + EPSILON then
		team = "Red"
	end
	if not team then
		return false
	end
	return awardGoal(self, team, carrier.id, carrier.x, carrier.z, false, timeWouldExpire)
end

-- A kicked ball that crosses the opponent goal line while still attributed to
-- the kick scores for the kicker's team (never for the other side / own goal).
local function checkKickGoal(self: any, timeWouldExpire: boolean): boolean
	local ball = self.ball
	local kick = ball.kick
	if not kick then
		return false
	end
	local cfg = self.config
	local scoreX = cfg.Arena.HalfLength - cfg.Arena.ScoreLineInset
	local team: string? = nil
	if kick.team == "Blue" and ball.x >= scoreX - EPSILON then
		team = "Blue"
	elseif kick.team == "Red" and ball.x <= -scoreX + EPSILON then
		team = "Red"
	end
	if not team then
		return false
	end
	return awardGoal(self, team, kick.fromId, ball.x, ball.z, true, timeWouldExpire)
end

-- Goal celebration & kickoff reset (Master Specification §15).
-- Moves the ball to the centre, puts both teams on their reset formation
-- (outside the protected circle) and starts the server-owned countdown.
local function startKickoffReset(self: any)
	local cfg = self.config
	local conceding = otherTeam(self.lastScorer or self.kickoffTeam)
	self.kickoffTeam = conceding
	resetBallPos(self)
	self.ball.x = 0
	self.ball.z = 0
	self.ball.lastTeam = nil
	placeTeamAtFormation(self, cfg.FormationReset or cfg.Formation)
	self.phase = "KickoffReset"
	self.phaseTimer = cfg.Match.KickoffResetSeconds
	self:pushEvent({
		type = "goal_reset",
		scorer = self.lastScorer,
		team = conceding,
		seconds = cfg.Match.KickoffResetSeconds,
		radius = cfg.Match.KickoffProtectRadius,
		scores = copyScores(self.scores),
		matchNumber = self.matchNumber,
	})
end

-- Server-authoritative shield: players are frozen at their reset spots and
-- pushed out of the protected circle if anything placed them inside it.
local function updateKickoffReset(self: any, dt: number)
	self.phaseTimer -= dt
	local radius = self.config.Match.KickoffProtectRadius + 0.4
	for _, id in ipairs(self.order) do
		local e = self.entities[id]
		if e then
			e.inputX = 0
			e.inputZ = 0
			e.vx = 0
			e.vz = 0
			local d = math.sqrt(e.x * e.x + e.z * e.z)
			if d < radius then
				if d < 1e-3 then
					e.x = -attackDirection(e.team) * radius
					e.z = 0
				else
					e.x = e.x / d * radius
					e.z = e.z / d * radius
				end
			end
		end
	end
	if self.phaseTimer <= 0 then
		local cfg = self.config
		local conceding = self.kickoffTeam
		self.ball.x = 0
		self.ball.z = 0
		local receiver = lowestSlotEntity(self, conceding)
		if receiver then
			giveBall(self, receiver, "kickoff")
			self.ball.graceUntil = self.now + cfg.Ball.InitialStealGrace
		end
		self.phase = "Playing"
		self.phaseTimer = self.clock
		self:pushEvent({
			type = "kickoff",
			team = conceding,
			clock = self.clock,
			matchNumber = self.matchNumber,
		})
	end
end

-- ---------------------------------------------------------- playing tick ----

local function updatePlaying(self: any, dt: number)
	local cfg = self.config
	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	local ball = self.ball
	local timeWouldExpire = (self.clock - dt) <= EPSILON

	-- 1. Integrate every cat on the flat plane.
	for _, id in ipairs(self.order) do
		local e = self.entities[id]
		if e then
			local ix = e.inputX
			local iz = e.inputZ
			local mag = math.sqrt(ix * ix + iz * iz)
			if mag > 1 then
				ix /= mag
				iz /= mag
				mag = 1
			end
			if mag >= cfg.Movement.FacingDeadzone then
				e.facingX = ix / mag
				e.facingZ = iz / mag
			end
			local isCarrier = ball.carrierId == e.id
			local speed: number
			if e.isBot then
				speed = if isCarrier then cfg.Movement.BotCarrierSpeed else cfg.Movement.BotSpeed
			else
				speed = if isCarrier then cfg.Movement.HumanCarrierSpeed else cfg.Movement.HumanSpeed
			end
			e.vx = ix * speed
			e.vz = iz * speed
			e.x = clamp(e.x + e.vx * dt, -maxX, maxX)
			e.z = clamp(e.z + e.vz * dt, -maxZ, maxZ)
		end
	end

	-- 2a. Ball is held: follow carrier, check score, then look for a tackle.
	if ball.carrierId ~= nil then
		local carrier = self:getCarrier()
		if not carrier then
			-- Defensive: a stale carrier id should never freeze the ball.
			ball.carrierId = nil
			ball.flight = nil
			ball.x = clamp(ball.x, -maxX, maxX)
			ball.z = clamp(ball.z, -maxZ, maxZ)
		else
			self:updateHeldBallPosition()
			if checkGoal(self, carrier, timeWouldExpire) then
				return
			end
			local tackler = trySteal(self, carrier)
			if tackler then
				-- A steal happens right at the old carrier; check for a score in
				-- case the new carrier is somehow already on their attack line.
				if checkGoal(self, tackler, timeWouldExpire) then
					return
				end
			end
		end
	else
		-- 2b. Ball is in flight or loose.
		updateBall(self, dt)
		if checkKickGoal(self, timeWouldExpire) then
			return
		end

		local winner = nil
		if ball.flight then
			winner = resolveFlightCatch(self)
		else
			winner = resolveLoosePickup(self)
		end

		if winner then
			if checkGoal(self, winner, timeWouldExpire) then
				return
			end
		end
	end

	-- 3. Advance the regulation clock only while the ball is in live play.
	self.clock = math.max(0, self.clock - dt)
	if self.clock <= EPSILON then
		self.clock = 0
		finishMatch(self, "time")
	end
end

function MatchSim:update(dt: number): { any }
	if type(dt) ~= "number" or dt <= 0 then
		return self:drainEvents()
	end
	dt = math.min(dt, self.config.Runtime.MaxFrameDt or 0.1)
	self.now += dt
	local cfg = self.config

	if self.phase == "Countdown" then
		if #self.order > 0 then
			self.phaseTimer -= dt
			if self.phaseTimer <= 0 then
				self.phase = "Playing"
				self.clock = cfg.Match.DurationSeconds
				self.phaseTimer = self.clock
				-- Make sure a kickoff-taker exists even if the roster changed.
				if self.ball.carrierId == nil and self.ball.flight == nil then
					local receiver = nil
					local bestSlot = math.huge
					for _, id in ipairs(self.order) do
						local e = self.entities[id]
						if e and e.team == self.kickoffTeam and e.slot < bestSlot then
							bestSlot = e.slot
							receiver = e
						end
					end
					if receiver then
						giveBall(self, receiver, "kickoff")
					end
				end
				self.ball.graceUntil = math.max(self.ball.graceUntil, self.now + cfg.Ball.InitialStealGrace)
				self:pushEvent({
					type = "go",
					clock = self.clock,
					kickoffTeam = self.kickoffTeam,
					matchNumber = self.matchNumber,
				})
			end
		end
	elseif self.phase == "Playing" then
		updatePlaying(self, dt)
	elseif self.phase == "GoalCelebration" then
		self.phaseTimer -= dt
		if self.phaseTimer <= 0 then
			startKickoffReset(self)
		end
	elseif self.phase == "KickoffReset" then
		updateKickoffReset(self, dt)
	elseif self.phase == "MatchOver" then
		self.phaseTimer -= dt
		if self.phaseTimer <= 0 then
			self:newMatch()
		end
	end

	return self:drainEvents()
end

-- -------------------------------------------------------------- snapshots ---

function MatchSim:getSnapshot()
	local cfg = self.config
	local ball = self.ball
	local ballState = "loose"
	local ballTeam: string? = nil
	if ball.carrierId ~= nil then
		local carrier = self.entities[ball.carrierId]
		if carrier then
			ballState = "held"
			ballTeam = carrier.team
		end
	elseif ball.flight then
		ballState = "flight"
		ballTeam = ball.flight.team
	end

	local entities = {}
	for _, id in ipairs(self.order) do
		local e = self.entities[id]
		if e then
			table.insert(entities, {
				id = e.id,
				team = e.team,
				isBot = e.isBot,
				displayName = e.displayName,
				slot = e.slot,
				x = e.x,
				z = e.z,
				facingX = e.facingX,
				facingZ = e.facingZ,
				vx = e.vx,
				vz = e.vz,
				hasBall = ball.carrierId == e.id,
			})
		end
	end

	return {
		phase = self.phase,
		clock = self.clock,
		phaseRemaining = if self.phase == "Playing" then self.clock else math.max(0, self.phaseTimer),
		scores = copyScores(self.scores),
		winner = self.winner,
		matchNumber = self.matchNumber,
		matchEndReason = self.matchEndReason,
		kickoffTeam = self.kickoffTeam,
		lastScorer = self.lastScorer,
		-- Goal celebration / kickoff reset state (server-owned, synced).
		goalReset = {
			celebrating = self.phase == "GoalCelebration",
			active = self.phase == "KickoffReset",
			remaining = math.max(0, self.phaseTimer),
			seconds = cfg.Match.KickoffResetSeconds,
			radius = cfg.Match.KickoffProtectRadius,
			scorer = self.lastScorer,
			kickoffTeam = otherTeam(self.lastScorer or self.kickoffTeam),
		},
		ball = {
			x = ball.x,
			z = ball.z,
			vx = ball.vx,
			vz = ball.vz,
			carrierId = ball.carrierId,
			team = ballTeam,
			state = ballState,
			inFlight = ball.flight ~= nil,
			flightTeam = if ball.flight then ball.flight.team else nil,
			kicked = ball.kick ~= nil,
			kickerTeam = if ball.kick then ball.kick.team else nil,
			kickerId = if ball.kick then ball.kick.fromId else nil,
			arc = if ball.flight
				then math.clamp(ball.flight.time / cfg.Ball.PassFlightSeconds, 0, 1)
				elseif ball.kick then math.clamp(ball.kick.time / cfg.Ball.KickFlightSeconds, 0, 1)
				else 0,
		},
		entities = entities,
		serverTime = self.now,
	}
end

return MatchSim
