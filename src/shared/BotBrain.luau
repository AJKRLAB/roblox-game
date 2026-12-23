-- BALL HUNT — pure bot decision logic (no Roblox APIs, fully Lune-testable).
--
-- BotBrain turns the current MatchSim state into movement inputs for every bot
-- and calls the same public sim methods (setInput / requestPass) a human uses.
-- Roles are assigned per team from the live ball state:
--   carrier  -> run at the opponent goal, dodge defenders, pass under pressure
--   own ball -> fan out into lanes ahead of the ball, receiver runs onto passes
--   enemy    -> closest bots chase the carrier / flight, others drop into lanes
--   loose    -> closest bots chase the rolling ball, others hold shape

local BotBrain = {}
BotBrain.__index = BotBrain

local function clamp(v, lo, hi)
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

local function sign(v)
	if v >= 0 then
		return 1
	end
	return -1
end

function BotBrain.new(config)
	local self = setmetatable({}, BotBrain)
	self.config = config
	self.passLock = {}
	self.version = "1.0.0"
	return self
end

local function dist2D(ax, az, bx, bz)
	local dx = ax - bx
	local dz = az - bz
	return math.sqrt(dx * dx + dz * dz)
end

local function attackDir(team)
	return if team == "Blue" then 1 else -1
end

-- Predicts where the ball (or its carrier) will be after `leadTime` seconds.
-- Pure approximation: flights follow their straight aim line (clamped),
-- loose balls use the exact exponential-drag travel integral.
function BotBrain:predictBall(sim, leadTime)
	local cfg = self.config
	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	local ball = sim.ball
	if ball.carrierId ~= nil then
		local carrier = sim.entities[ball.carrierId]
		if carrier then
			local t = clamp(leadTime, 0, 0.45)
			return clamp(carrier.x + carrier.vx * t, -maxX, maxX), clamp(carrier.z + carrier.vz * t, -maxZ, maxZ)
		end
		return ball.x, ball.z
	end
	local flight = ball.flight
	if flight then
		local remaining = math.max(0, cfg.Ball.PassFlightSeconds - flight.time)
		local t = clamp(leadTime, 0, remaining)
		return clamp(ball.x + ball.vx * t, -maxX, maxX), clamp(ball.z + ball.vz * t, -maxZ, maxZ)
	end
	local speed = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	if speed < 0.35 then
		return ball.x, ball.z
	end
	local drag = math.max(0.01, cfg.Ball.LooseDrag)
	local t = clamp(leadTime, 0, 1.5)
	local travel = speed * (1 - math.exp(-drag * t)) / drag
	local ratio = travel / speed
	return clamp(ball.x + ball.vx * ratio, -maxX, maxX), clamp(ball.z + ball.vz * ratio, -maxZ, maxZ)
end

-- Distance from point (px, pz) to the closest opponent of `team`.
local function nearestOpponentDist(sim, team, px, pz)
	local best = math.huge
	local bestEntity = nil
	for _, id in ipairs(sim.order) do
		local e = sim.entities[id]
		if e and e.team ~= team then
			local d = dist2D(e.x, e.z, px, pz)
			if d < best then
				best = d
				bestEntity = e
			end
		end
	end
	return best, bestEntity
end

local function moveToward(sim, entity, tx, tz, speedScale)
	local dx = tx - entity.x
	local dz = tz - entity.z
	local mag = math.sqrt(dx * dx + dz * dz)
	if mag < 0.25 then
		sim:setInput(entity.id, 0, 0)
		return
	end
	local scale = clamp(mag / 1.4, 0.35, 1)
	if speedScale then
		scale *= speedScale
	end
	sim:setInput(entity.id, (dx / mag) * scale, (dz / mag) * scale)
end

function BotBrain:laneZ(entity)
	local lanes = self.config.Bots.LaneZ
	local n = #lanes
	if n == 0 then
		return 0
	end
	local index = ((entity.slot - 1) % n) + 1
	return lanes[index]
end

-- Chooses the best open teammate to pass to, or nil when nobody is clearly
-- ahead and safe. Returns mate, targetX, targetZ.
function BotBrain:choosePassTarget(sim, carrier)
	local cfg = self.config
	local dir = attackDir(carrier.team)
	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	local best = nil
	local bestScore = -math.huge
	local bestX, bestZ = 0, 0

	for _, id in ipairs(sim.order) do
		local mate = sim.entities[id]
		if mate and mate.team == carrier.team and mate.id ~= carrier.id then
			local ahead = (mate.x - carrier.x) * dir
			local dz = math.abs(mate.z - carrier.z)
			local d = dist2D(mate.x, mate.z, carrier.x, carrier.z)
			if ahead >= cfg.Bots.PassMinAhead and dz <= 22 and d <= cfg.Ball.MaxPassRange then
				local clearance = nearestOpponentDist(sim, carrier.team, mate.x, mate.z)
				if clearance >= cfg.Bots.PassReceiverClearance then
					local score = ahead * 1.0 - d * 0.12 + clearance * 0.55 - dz * 0.05
					-- Prefer passes that do not cross back through a defender.
					local laneBlocked = false
					for _, oid in ipairs(sim.order) do
						local opp = sim.entities[oid]
						if opp and opp.team ~= carrier.team then
							local ux, uz = mate.x - carrier.x, mate.z - carrier.z
							local len = d
							if len > 0.01 then
								local tt = clamp(((opp.x - carrier.x) * ux + (opp.z - carrier.z) * uz) / (len * len), 0, 1)
								local qx = carrier.x + ux * tt
								local qz = carrier.z + uz * tt
								if dist2D(opp.x, opp.z, qx, qz) < 1.9 and tt > 0.1 and tt < 0.9 then
									laneBlocked = true
									break
								end
							end
						end
					end
					if not laneBlocked and score > bestScore then
						bestScore = score
						best = mate
						bestX = clamp(mate.x + mate.vx * cfg.Ball.PassLeadSeconds, -maxX, maxX)
						bestZ = clamp(mate.z + mate.vz * cfg.Ball.PassLeadSeconds, -maxZ, maxZ)
					end
				end
			end
		end
	end
	return best, bestX, bestZ
end

function BotBrain:onCarrier(sim, e, dir, enemyGoalX)
	local cfg = self.config
	local ball = sim.ball
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	local toGoal = (enemyGoalX - e.x) * dir

	-- Pass under pressure, but shoot when close to the line.
	if toGoal > 4 and sim.now >= (self.passLock[e.id] or 0) then
		local nearest, opp = nearestOpponentDist(sim, e.team, e.x, e.z)
		if nearest <= cfg.Bots.PassPressureDistance and opp then
			local mate, tx, tz = self:choosePassTarget(sim, e)
			if mate then
				local dx = tx - e.x
				local dz = tz - e.z
				local mag = math.sqrt(dx * dx + dz * dz)
				if mag > 0.01 then
					sim:setInput(e.id, dx / mag, dz / mag)
				end
				self.passLock[e.id] = sim.now + cfg.Ball.PassCooldownSeconds + 0.12
				local ok = sim:requestPass(e.id)
				if not ok then
					-- Keep the aim but resume running next tick if the pass failed.
					self.passLock[e.id] = sim.now + 0.15
				end
				return
			end
		end
	end

	-- Dribble toward the enemy goal, steering around a defender in the path.
	-- When a defender is close ahead, commit early to the sideline on the
	-- side away from them; once past, cut straight for the line.
	local goalX = enemyGoalX
	local dodgeZ = e.z * 0.92
	local nearestAhead = math.huge
	local blocker = nil
	for _, id in ipairs(sim.order) do
		local opp = sim.entities[id]
		if opp and opp.team ~= e.team then
			local ahead = (opp.x - e.x) * dir
			local sideGap = math.abs(opp.z - e.z)
			if ahead > -1.2 and ahead < cfg.Bots.DodgeLookahead and sideGap < cfg.Bots.DodgeLaneWidth then
				local score = ahead + sideGap
				if score < nearestAhead then
					nearestAhead = score
					blocker = opp
				end
			end
		end
	end
	if blocker then
		local away = e.z - blocker.z
		if math.abs(away) < 0.25 then
			-- Dead centre: break toward the side with more room.
			away = if e.z <= 0 then 1 else -1
		end
		dodgeZ = e.z + sign(away) * cfg.Bots.DodgeSideStep
		-- Never dodge out of the pitch or behind our own goal line.
		local limit = maxZ - 0.8
		dodgeZ = clamp(dodgeZ, -limit, limit)
		if math.abs(dodgeZ - e.z) < 1.5 then
			dodgeZ = clamp(e.z - sign(away) * cfg.Bots.DodgeSideStep, -limit, limit)
		end
		-- Do not stop short of the line once past the defender.
		if toGoal < 6 then
			goalX = enemyGoalX + dir * 2.0
		end
	end
	local tz = clamp(dodgeZ, -maxZ + 0.4, maxZ - 0.4)
	moveToward(sim, e, goalX, tz)
end

function BotBrain:support(sim, e, dir, anchorX, anchorZ, isNearest)
	local cfg = self.config
	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	local lane = self:laneZ(e)
	-- Nearest supporter runs a short trail option behind the ball if the ball
	-- is already deep in the attacking half; everyone else pushes wide lanes.
	local tx = clamp(anchorX + dir * cfg.Bots.SupportLead, -maxX, maxX)
	local tz = clamp(lane, -maxZ + 1.2, maxZ - 1.2)
	if anchorX * dir > cfg.Arena.HalfLength - 14 then
		-- Deep attack: spread beside the carrier rather than beyond the goal.
		tx = clamp(anchorX + dir * 3.0, -maxX, maxX)
		if math.abs(tz - anchorZ) < 3.5 then
			tz = clamp(lane + sign(lane - anchorZ) * 4.0, -maxZ + 1.2, maxZ - 1.2)
		end
	end
	if isNearest and math.abs(tx - anchorX) < 2.5 then
		tz = clamp(lane * 0.5 + anchorZ * 0.5, -maxZ + 1.2, maxZ - 1.2)
	end
	moveToward(sim, e, tx, tz)
end

function BotBrain:defend(sim, e, dir, ownGoalX, anchorX, anchorZ)
	local cfg = self.config
	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	local maxZ = cfg.Arena.HalfWidth - cfg.Arena.BoundsInsetZ
	local lane = self:laneZ(e)
	local ownDist = math.abs(anchorX - ownGoalX)
	local tx = clamp(anchorX - dir * 7.0, -maxX, maxX)
	local tz
	if ownDist < 14 then
		-- Near our goal: mark lanes closer to the ball.
		tz = anchorZ + lane * 0.42
	else
		tz = lane
	end
	tz = clamp(tz, -maxZ + 1.2, maxZ - 1.2)
	moveToward(sim, e, tx, tz)
end

function BotBrain:chase(sim, e, lead)
	local cfg = self.config
	local bx, bz = self:predictBall(sim, lead)
	local d = dist2D(e.x, e.z, bx, bz)
	local speed = cfg.Movement.BotSpeed
	-- Re-predict with a travel-time lead for moving targets.
	if d > 2.5 then
		bx, bz = self:predictBall(sim, clamp(d / speed, 0.05, 0.8))
	end
	-- Chasing a held ball is jockeying speed in midfield, but once the carrier
	-- breaks into the chaser's own half the defender sprints to run it down.
	local scale = nil
	local carrierId = sim.ball.carrierId
	if carrierId ~= nil then
		local carrier = sim.entities[carrierId]
		if carrier and carrier.team ~= e.team then
			local ownGoalSide = carrier.x * attackDir(e.team) < 2
			scale = if ownGoalSide then cfg.Bots.UrgentChaseSpeedScale else cfg.Bots.ChaseSpeedScale
		end
	end
	moveToward(sim, e, bx, bz, scale)
end

function BotBrain:update(sim, dt)
	local cfg = self.config
	if sim.phase ~= "Playing" then
		for _, id in ipairs(sim.order) do
			local e = sim.entities[id]
			if e and e.isBot and (e.inputX ~= 0 or e.inputZ ~= 0) then
				sim:setInput(id, 0, 0)
			end
		end
		return
	end

	local ball = sim.ball
	local carrier = if ball.carrierId ~= nil then sim.entities[ball.carrierId] else nil
	local flight = ball.flight
	local maxX = cfg.Arena.HalfLength - cfg.Arena.BoundsInsetX
	-- Aim past the goal line so the carrier crosses the scoring line instead
	-- of stopping a fraction short of it.
	local enemyGoalXBase = maxX + 1.0

	-- Ball anchor used for loose/held positioning.
	local anchorX, anchorZ
	if carrier then
		anchorX, anchorZ = carrier.x, carrier.z
	elseif flight then
		anchorX, anchorZ = self:predictBall(sim, 0.25)
	else
		anchorX, anchorZ = self:predictBall(sim, 0.3)
	end

	for _, team in ipairs(cfg.Teams) do
		local dir = attackDir(team)
		local enemyGoalX = dir * enemyGoalXBase
		local ownGoalX = -dir * enemyGoalXBase
		local teamState
		if carrier then
			teamState = if carrier.team == team then "own" else "enemy"
		elseif flight then
			teamState = if flight.team == team then "flight_own" else "flight_enemy"
		else
			teamState = "loose"
		end

		local bots = {}
		for _, id in ipairs(sim.order) do
			local e = sim.entities[id]
			if e and e.isBot and e.team == team then
				table.insert(bots, e)
			end
		end
		if #bots > 0 then
			-- Rank bots by proximity to the point they would chase.
			local referenceX, referenceZ = ball.x, ball.z
			if carrier and carrier.team ~= team then
				referenceX, referenceZ = carrier.x, carrier.z
			elseif not carrier then
				referenceX, referenceZ = anchorX, anchorZ
			end
			table.sort(bots, function(a, b)
				local da = dist2D(a.x, a.z, referenceX, referenceZ)
				local db = dist2D(b.x, b.z, referenceX, referenceZ)
				if da == db then
					return a.slot < b.slot
				end
				return da < db
			end)

			for index, e in ipairs(bots) do
				local rank = index
				if carrier and carrier.id == e.id then
					self:onCarrier(sim, e, dir, enemyGoalX)
				elseif teamState == "own" then
					self:support(sim, e, dir, anchorX, anchorZ, rank == 1)
				elseif teamState == "flight_own" then
					if flight.toId == e.id then
						-- Receiver sprints onto (or back to) the pass.
						local d = dist2D(e.x, e.z, ball.x, ball.z)
						local bx, bz = self:predictBall(sim, clamp(d / cfg.Movement.BotSpeed, 0.05, 0.8))
						moveToward(sim, e, bx, bz)
					else
						self:support(sim, e, dir, flight.targetX, flight.targetZ, false)
					end
				elseif teamState == "enemy" then
					local dc = dist2D(e.x, e.z, carrier.x, carrier.z)
					if rank == 1 then
						self:chase(sim, e, 0.12)
					elseif rank == 2 and dc < 16 then
						self:chase(sim, e, 0.2)
					else
						self:defend(sim, e, dir, ownGoalX, carrier.x, carrier.z)
					end
				elseif teamState == "flight_enemy" then
					if rank <= 2 then
						self:chase(sim, e, 0.18)
					else
						self:defend(sim, e, dir, ownGoalX, anchorX, anchorZ)
					end
				else -- loose ball
					if rank == 1 then
						self:chase(sim, e, 0.2)
					elseif rank == 2 then
						local d = dist2D(e.x, e.z, ball.x, ball.z)
						if d < 20 then
							self:chase(sim, e, 0.3)
						else
							self:defend(sim, e, dir, ownGoalX, anchorX, anchorZ)
						end
					else
						self:defend(sim, e, dir, ownGoalX, anchorX, anchorZ)
					end
				end
			end
		end
	end
end

return BotBrain
