--!strict
-- BALL HUNT — client-side world renderer for the pixel-art sprites.
--
-- The server only owns numbers (positions, facing, scores). This module turns
-- them into SpriteEntity billboards:
--   * lobby / hall : walking cats for the local player and everyone in the zone
--   * match        : every cat + the rugby ball, with Idle/Run switching,
--                    Kick/Pass/Celebrate one-shots, front/back facing and
--                    ball hop/frames.
--
-- Coordinates: server sends zone-local (x, z). Lobby is at world origin, the
-- hall is shifted by Config.Hall.Origin.z and the stadium by
-- Config.Arena.Origin.z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local Config = require(Shared.Config)
local Theme = require(Shared.Theme)
local SpriteEntity = require(script.Parent.SpriteKit.SpriteEntity)

local WorldRenderer = {}
WorldRenderer.__index = WorldRenderer

local TEAM_COLOR = {
	Blue = Color3.fromRGB(150, 204, 255),
	Red = Color3.fromRGB(255, 164, 152),
	Neutral = Color3.fromRGB(255, 240, 208),
}

local function hashTeam(id: string): string
	local sum = 0
	for i = 1, #id do
		sum += string.byte(id, i)
	end
	return if sum % 2 == 0 then "Blue" else "Red"
end

local function makeNameTag(entity: any, text: string, color: Color3)
	local part = entity:getPart()
	local old = part:FindFirstChild("NameTag")
	if old then
		old:Destroy()
	end
	if text == "" then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromOffset(190, 30)
	gui.StudsOffset = Vector3.new(0, entity.heightStuds * 0.5 + 1.15, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 110
	gui.LightInfluence = 0
	gui.Adornee = part
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Theme.Fonts.Bold
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.15
	label.TextStrokeColor3 = Color3.fromRGB(8, 16, 40)
	label.TextScaled = true
	label.Parent = gui
end

function WorldRenderer.new(callbacks: { [string]: any }?)
	local self = setmetatable({}, WorldRenderer)
	self.callbacks = callbacks or {}
	self.zone = "none"
	self.entities = {} :: { [string]: any }
	self.order = {} :: { string }
	self.ballEntity = nil
	self.selfId = nil
	self.ballHop = 0
	self.shield = nil
	self.shieldActive = false
	self.ambient = nil
	return self
end

-- Decorative plaza cats (Reference 5 top-right shows several blue and red cats
-- milling around the lobby). Purely client-side scenery: they have no name
-- tags, never block anything and only exist while the local player is in the
-- lobby (hidden in the hall / match).
local AMBIENT_CATS = {
	{ x = -21, z = -5, team = "Red", phase = 0.0, radius = 3.0 },
	{ x = -9, z = -13, team = "Blue", phase = 1.3, radius = 2.6 },
	{ x = 12, z = -11, team = "Blue", phase = 2.1, radius = 3.0 },
	{ x = 23, z = -4, team = "Red", phase = 3.4, radius = 2.5 },
	{ x = 4, z = -19, team = "Red", phase = 4.6, radius = 2.0 },
}

function WorldRenderer:_clearAmbient()
	if not self.ambient then
		return
	end
	for _, a in ipairs(self.ambient) do
		a.entity:destroy()
	end
	self.ambient = nil
end

function WorldRenderer:_ensureAmbient()
	if self.ambient then
		return
	end
	local list = {}
	for _, def in ipairs(AMBIENT_CATS) do
		local entity = SpriteEntity.new("cat", {
			team = def.team,
			name = "LobbyCat_" .. def.team,
			parent = workspace,
		})
		list[#list + 1] = {
			entity = entity,
			team = def.team,
			baseX = def.x,
			baseZ = def.z,
			phase = def.phase,
			radius = def.radius,
			x = def.x,
			z = def.z,
			px = def.x,
			pz = def.z,
			fx = 0,
			fz = 1,
			moving = nil,
		}
	end
	self.ambient = list
end

function WorldRenderer:_updateAmbient(dt: number, camCFrame: CFrame)
	local list = self.ambient
	if not list then
		return
	end
	local t = os.clock()
	local camPos = camCFrame.Position
	for _, a in ipairs(list) do
		-- Slow figure-eight drift around the plaza with pauses at the turns.
		local tx = a.baseX + math.cos(t * 0.22 + a.phase) * a.radius
		local tz = a.baseZ + math.sin(t * 0.31 + a.phase * 1.7) * a.radius * 0.8
		local dx, dz = tx - a.px, tz - a.pz
		local step = math.min(1, dt * 1.6)
		a.px += dx * step
		a.pz += dz * step
		local speed = math.sqrt(dx * dx + dz * dz)
		local moving = speed > 0.06
		if a.moving ~= moving then
			a.moving = moving
			a.entity:setMoving(moving)
		end
		if speed > 1e-4 then
			a.fx = dx / speed
			a.fz = dz / speed
		end
		local vx, vz = camPos.X - a.px, camPos.Z - a.pz
		local vlen = math.sqrt(vx * vx + vz * vz)
		local dot = 1
		if vlen > 1e-3 then
			dot = (a.fx * vx + a.fz * vz) / vlen
		end
		a.entity:setPosition(a.px, 0, a.pz)
		a.entity:setFacingDot(dot)
		a.entity:update(dt)
		a.entity:faceCamera(camCFrame)
	end
end

function WorldRenderer:destroyEntity(id: string)
	local rec = self.entities[id]
	if rec then
		rec.entity:destroy()
		self.entities[id] = nil
		for i, other in ipairs(self.order) do
			if other == id then
				table.remove(self.order, i)
				break
			end
		end
	end
end

function WorldRenderer:clearEntities()
	for id in pairs(self.entities) do
		self:destroyEntity(id)
	end
	self.entities = {}
	self.order = {}
end

function WorldRenderer:_pruneUnseen(seen: { [string]: boolean })
	-- Remove ids the latest payload no longer contains. Iterate a copy because
	-- destroyEntity edits self.order in place.
	local stale = {}
	for _, id in ipairs(self.order) do
		if not seen[id] then
			table.insert(stale, id)
		end
	end
	for _, id in ipairs(stale) do
		self:destroyEntity(id)
	end
end

function WorldRenderer:clearBall()
	if self.ballEntity then
		self.ballEntity:destroy()
		self.ballEntity = nil
	end
end

function WorldRenderer:clearAll()
	self:clearEntities()
	self:clearBall()
	self:_clearAmbient()
	self:updateGoalShield(false, nil)
	self.zone = "none"
end

-- Glowing cyan protected zone around the centre ball during KickoffReset
-- (Reference §15 preview): a translucent energy dome, a bright outer neon
-- ring, an inner ring, a soft centre glow and four paw-print floor marks.
-- Visual only: the server freezes the players and blocks the ball, so this
-- never decides gameplay.
local SHIELD_SEGMENTS = 36
local SHIELD_INNER_SEGMENTS = 24
local SHIELD_PAWS = {
	{ angle = 45 },
	{ angle = 135 },
	{ angle = 225 },
	{ angle = 315 },
}

function WorldRenderer:_ensureShield()
	if self.shield then
		return self.shield
	end
	local origin = Config.Arena.Origin
	local folder = Instance.new("Folder")
	folder.Name = "BallHuntGoalShield"
	folder.Parent = workspace
	local function make(name: string, shape: Enum.PartType, color: Color3, material: Enum.Material)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Shape = shape
		p.Material = material
		p.Color = color
		p.Transparency = 1
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = CFrame.new(origin.x, origin.y, origin.z)
		p.Parent = folder
		return p
	end
	local segs = {}
	for i = 1, SHIELD_SEGMENTS do
		segs[i] = make("RingSegment", Enum.PartType.Block, Color3.fromRGB(96, 230, 255), Enum.Material.Neon)
	end
	local inner = {}
	for i = 1, SHIELD_INNER_SEGMENTS do
		inner[i] = make("InnerSegment", Enum.PartType.Block, Color3.fromRGB(165, 240, 255), Enum.Material.Neon)
	end
	local paws = {}
	for i = 1, #SHIELD_PAWS do
		local pieces = {}
		local names = { "Pad", "ToeA", "ToeB", "ToeC", "ToeD" }
		for j = 1, #names do
			pieces[j] = make("Paw" .. names[j], Enum.PartType.Cylinder, Color3.fromRGB(120, 225, 255), Enum.Material.Neon)
		end
		paws[i] = pieces
	end
	local shield = {
		folder = folder,
		segs = segs,
		inner = inner,
		paws = paws,
		ring = segs[1],
		pad = make("CentrePad", Enum.PartType.Cylinder, Color3.fromRGB(150, 236, 255), Enum.Material.Neon),
		wall = make("Dome", Enum.PartType.Ball, Color3.fromRGB(70, 190, 255), Enum.Material.ForceField),
		skin = make("DomeGlass", Enum.PartType.Ball, Color3.fromRGB(150, 236, 255), Enum.Material.SmoothPlastic),
	}
	self.shield = shield
	return shield
end

function WorldRenderer:updateGoalShield(active: boolean, radius: number?)
	if not active and not self.shield then
		self.shieldActive = false
		return
	end
	local shield = self:_ensureShield()
	self.shieldActive = active == true
	if not active then
		for _, seg in ipairs(shield.segs) do
			seg.Transparency = 1
		end
		for _, seg in ipairs(shield.inner) do
			seg.Transparency = 1
		end
		for _, pieces in ipairs(shield.paws) do
			for _, piece in ipairs(pieces) do
				piece.Transparency = 1
			end
		end
		shield.pad.Transparency = 1
		shield.wall.Transparency = 1
		shield.skin.Transparency = 1
		return
	end
	local origin = Config.Arena.Origin
	local r = math.max(2, math.min(radius or Config.Match.KickoffProtectRadius, Config.Match.ShieldVisualRadius or 6.2))
	local d = r * 2
	-- Outer ring of short blocks laid tangentially around the circle.
	local segLen = (2 * math.pi * r / SHIELD_SEGMENTS) * 1.24
	local segThick = math.clamp(r * 0.105, 0.36, 2.0)
	local segH = math.clamp(r * 0.055, 0.16, 1.0)
	for i, seg in ipairs(shield.segs) do
		local theta = (i - 1) / SHIELD_SEGMENTS * 2 * math.pi
		local cx = origin.x + math.cos(theta) * r
		local cz = origin.z + math.sin(theta) * r
		local pos = Vector3.new(cx, origin.y + 0.26, cz)
		local tangent = Vector3.new(-math.sin(theta), 0, math.cos(theta))
		seg.Size = Vector3.new(segThick, segH, segLen)
		seg.CFrame = CFrame.lookAt(pos, pos + tangent)
		seg.Transparency = 0
	end
	-- Inner energy ring (~0.62 r) for depth.
	local r2 = r * 0.62
	local innerLen = (2 * math.pi * r2 / SHIELD_INNER_SEGMENTS) * 1.26
	for i, seg in ipairs(shield.inner) do
		local theta = (i - 1) / SHIELD_INNER_SEGMENTS * 2 * math.pi
		local cx = origin.x + math.cos(theta) * r2
		local cz = origin.z + math.sin(theta) * r2
		local pos = Vector3.new(cx, origin.y + 0.16, cz)
		local tangent = Vector3.new(-math.sin(theta), 0, math.cos(theta))
		seg.Size = Vector3.new(math.clamp(r * 0.05, 0.2, 0.5), segH * 0.7, innerLen)
		seg.CFrame = CFrame.lookAt(pos, pos + tangent)
		seg.Transparency = 0.05
	end
	-- Four cyan paw prints flat on the floor inside the dome.
	local ps = r * 0.085
	local pawR = r * 0.5
	for i, def in ipairs(SHIELD_PAWS) do
		local ang = math.rad(def.angle)
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local perp = Vector3.new(-dir.Z, 0, dir.X)
		local c = Vector3.new(origin.x, origin.y + 0.1, origin.z) + dir * pawR
		local pieces = shield.paws[i]
		local function place(piece: Part, pos: Vector3, rad: number)
			piece.Size = Vector3.new(0.07, rad * 2, rad * 2)
			piece.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
			piece.Transparency = 0.28
		end
		place(pieces[1], c, ps)
		pieces[1].Transparency = 0.12
		place(pieces[2], c + dir * (ps * 1.35) + perp * (ps * 0.72), ps * 0.5)
		place(pieces[3], c + dir * (ps * 1.35) - perp * (ps * 0.72), ps * 0.5)
		place(pieces[4], c + dir * (ps * 0.55) + perp * (ps * 1.35), ps * 0.5)
		place(pieces[5], c + dir * (ps * 0.55) - perp * (ps * 1.35), ps * 0.5)
	end
	-- Soft glowing centre pad under the ball (flat cylinder).
	shield.pad.Size = Vector3.new(0.1, d * 0.5, d * 0.5)
	shield.pad.CFrame = CFrame.new(origin.x, origin.y + 0.07, origin.z) * CFrame.Angles(0, 0, math.rad(90))
	shield.pad.Transparency = 0.55
	-- Translucent ForceField dome: a shallow energy hemisphere on the ground
	-- (Reference 15 preview: wide base ring, dome height ~= 0.8 x radius).
	shield.wall.Size = Vector3.new(d * 1.02, d * 0.464, d * 1.02)
	shield.wall.CFrame = CFrame.new(origin.x, origin.y + 0.02, origin.z)
	shield.wall.Transparency = 0.22
	-- Smooth translucent cyan glass shell over the ForceField gives the dome
	-- a solid readable surface against the bright pitch.
	shield.skin.Size = Vector3.new(d * 1.03, d * 0.472, d * 1.03)
	shield.skin.CFrame = shield.wall.CFrame
	shield.skin.Transparency = 0.58
end

function WorldRenderer:setZone(zone: string)
	if self.zone ~= zone then
		self:clearAll()
		self.zone = zone
	end
end

function WorldRenderer:_getOrCreateCat(id: string, team: string, name: string, color: Color3, opts: any?): any
	local rec = self.entities[id]
	if rec then
		if rec.team ~= team then
			rec.team = team
			rec.entity:setTeam(team)
			rec.color = color
			makeNameTag(rec.entity, rec.nameTag, color)
		end
		if rec.nameTag ~= name then
			rec.nameTag = name
			makeNameTag(rec.entity, name, color)
		elseif rec.color ~= color then
			rec.color = color
			makeNameTag(rec.entity, name, color)
		end
		return rec
	end
	local entity = SpriteEntity.new("cat", {
		team = team,
		name = "Cat_" .. id,
		parent = workspace,
	})
	rec = {
		id = id,
		entity = entity,
		team = team,
		nameTag = name,
		color = color,
		x = opts and opts.x or 0,
		z = opts and opts.z or 0,
		fx = 0,
		fz = 1,
		moving = false,
		renderX = nil :: number?,
		renderZ = nil :: number?,
	}
	self.entities[id] = rec
	table.insert(self.order, id)
	makeNameTag(entity, name, color)
	return rec
end

-- ------------------------------------------------------------ lobby / hall --

-- Client-side prediction for the local cat in the lobby / hall: the server
-- still owns the authoritative position (which triggers portal / exit zone
-- changes); this only keeps local walking smooth between State updates.
-- The hall shows the mode-select overlay in the middle of the screen, so
-- floating name tags ("YOU") are hidden there to keep the cards readable.
function WorldRenderer:setNameTagsEnabled(enabled: boolean)
	for _, rec in pairs(self.entities) do
		local part = rec.entity:getPart()
		local tag = part and part:FindFirstChild("NameTag")
		if tag and tag:IsA("BillboardGui") then
			tag.Enabled = enabled
		end
	end
end

function WorldRenderer:setLocalPosition(x: number, z: number, fx: number, fz: number, moving: boolean)
	local rec = self.entities[self.selfId or ""]
	if not rec then
		return
	end
	rec.x = x
	rec.z = z
	rec.fx = fx
	rec.fz = fz
	if rec.moving ~= moving then
		rec.moving = moving
		rec.entity:setMoving(moving)
	end
end

-- payload: server State while phase == "lobby" or "hall"
function WorldRenderer:applyLobbyState(phase: string, payload: any, selfId: string)
	self:setZone(phase)
	self.selfId = selfId
	local baseZ = 0
	if phase == "hall" then
		baseZ = Config.Hall.Origin.z
	end
	local seen: { [string]: boolean } = {}

	-- Local player (always shown as a Blue cat).
	local selfRec = self:_getOrCreateCat(selfId, "Blue", "YOU", TEAM_COLOR.Blue, { x = payload.x or 0, z = payload.z or 0 })
	selfRec.x = payload.x or selfRec.x
	selfRec.z = payload.z or selfRec.z
	selfRec.fx = payload.fx or 0
	selfRec.fz = payload.fz or -1
	selfRec.moving = payload.moving == true
	seen[selfId] = true

	if type(payload.players) == "table" then
		for _, p in ipairs(payload.players) do
			local id = tostring(p.id)
			seen[id] = true
			local team = hashTeam(id)
			local color = if p.queued then Color3.fromRGB(255, 214, 120) else TEAM_COLOR[team]
			local rec = self:_getOrCreateCat(id, team, tostring(p.name or "Player"), color, { x = p.x, z = p.z })
			local px = p.x or rec.x
			local pz = p.z or rec.z
			local moved = math.abs(px - rec.x) + math.abs(pz - rec.z) > 0.02
			rec.x = px
			rec.z = pz
			rec.fx = p.fx or 0
			rec.fz = p.fz or -1
			if rec.moving ~= moved then
				rec.moving = moved
				rec.entity:setMoving(moved)
			end
			rec.baseZ = baseZ
		end
	end

	self:_pruneUnseen(seen)
	for _, rec in pairs(self.entities) do
		rec.baseZ = baseZ
		rec.inMatch = false
	end
	-- Only the plaza shows floating tags; the hall overlay and the match HUD
	-- stay clean like the references.
	self:setNameTagsEnabled(phase == "lobby")
	if phase == "lobby" then
		self:_ensureAmbient()
	end
end

-- ---------------------------------------------------------------- match -----

function WorldRenderer:applyMatchSnapshot(payload: any, selfId: string)
	local snap = payload.snapshot
	if type(snap) ~= "table" then
		return
	end
	self:setZone("match")
	self.selfId = selfId
	local baseZ = Config.Arena.Origin.z
	local seen: { [string]: boolean } = {}

	for _, e in ipairs(snap.entities or {}) do
		local id = tostring(e.id)
		seen[id] = true
		local team = e.team or "Blue"
		local isSelf = id == selfId
		local tag = tostring(e.displayName or "Cat")
		if isSelf then
			tag = "YOU"
		end
		local color = if isSelf then Color3.fromRGB(255, 214, 120) else (TEAM_COLOR[team] or TEAM_COLOR.Blue)
		local rec = self:_getOrCreateCat(id, team, tag, color, { x = e.x, z = e.z })
		rec.x = e.x or 0
		rec.z = e.z or 0
		rec.fx = e.facingX or 0
		rec.fz = e.facingZ or 1
		local speed = math.sqrt((e.vx or 0) * (e.vx or 0) + (e.vz or 0) * (e.vz or 0))
		local moving = speed > 1.5
		if snap.phase == "Countdown" then
			moving = false
		end
		if rec.moving ~= moving then
			rec.moving = moving
			rec.entity:setMoving(moving)
		end
		rec.baseZ = baseZ
		rec.inMatch = true
		rec.team = team
	end

	self:_pruneUnseen(seen)
	self:setNameTagsEnabled(false)

	-- Ball ------------------------------------------------------------------
	if not self.ballEntity then
		self.ballEntity = SpriteEntity.new("ball", { name = "MatchBall", parent = workspace })
	end
	local ball = snap.ball
	if ball then
		self.ballX = ball.x or 0
		self.ballZ = ball.z or 0
		local speed = math.sqrt((ball.vx or 0) * (ball.vx or 0) + (ball.vz or 0) * (ball.vz or 0))
		local frameName = "Tilt"
		local hop = 0
		if ball.state == "held" then
			frameName = "Tilt"
		elseif ball.inFlight then
			frameName = "Spin"
			local arc = ball.arc or 0
			hop = math.sin(math.clamp(arc, 0, 1) * math.pi) * 2.6
		elseif ball.kicked then
			frameName = "Spin"
			local arc = ball.arc or 0
			hop = math.sin(math.clamp(arc, 0, 1) * math.pi) * 1.6
		elseif speed > 3 then
			frameName = "TiltAlt"
			hop = 0.25 + 0.25 * math.abs(math.sin((snap.serverTime or 0) * 9))
		end
		self.ballHop = hop
		self.ballEntity:setBallFrame(frameName)
	end

	-- Protected circle: on only while the server snapshot says KickoffReset.
	local gr = snap.goalReset
	local shieldOn = snap.phase == "KickoffReset" and gr ~= nil and gr.active == true
	self:updateGoalShield(shieldOn, gr and gr.radius or nil)
end

-- ------------------------------------------------------------- actions ------

function WorldRenderer:playAction(id: string, action: string)
	local rec = self.entities[tostring(id)]
	if rec then
		rec.entity:play(action)
	end
end

function WorldRenderer:celebrateTeam(team: string)
	for _, rec in pairs(self.entities) do
		if rec.team == team or team == "All" then
			rec.entity:play("Celebrate")
		end
	end
end

-- ---------------------------------------------------------------- render ----

function WorldRenderer:render(camCFrame: CFrame, dt: number)
	if self.zone == "none" then
		return
	end
	local camPos = camCFrame.Position
	local alpha = 1 - math.exp(-16 * math.max(0, dt))

	for _, id in ipairs(self.order) do
		local rec = self.entities[id]
		if rec then
			local baseZ = rec.baseZ or 0
			local rx = rec.renderX
			local rz = rec.renderZ
			if rx == nil or rz == nil then
				rx = rec.x
				rz = rec.z
			else
				local dx = rec.x - rx
				local dz = rec.z - rz
				if dx * dx + dz * dz > 144 then
					rx, rz = rec.x, rec.z
				else
					rx += dx * alpha
					rz += dz * alpha
				end
			end
			rec.renderX = rx
			rec.renderZ = rz
			local wx, wz = rx, baseZ + rz
			local entity = rec.entity
			entity:setPosition(wx, 0, wz)

			-- facing dot = facing . direction-to-camera (positive -> front)
			local tx, tz = camPos.X - wx, camPos.Z - wz
			local len = math.sqrt(tx * tx + tz * tz)
			local dot = 1
			if len > 1e-3 then
				dot = (rec.fx * tx + rec.fz * tz) / len
			end
			entity:setFacingDot(dot)
			entity:update(dt)
		end
	end

	if self.zone == "match" and self.shieldActive and self.shield then
		local pulse = 0.5 + 0.5 * math.sin(os.clock() * 5.5)
		self.shield.pad.Transparency = 0.45 + 0.12 * pulse
		self.shield.wall.Transparency = 0.20 + 0.05 * pulse
		self.shield.skin.Transparency = 0.54 + 0.06 * pulse
	end

	if self.zone == "match" and self.ballEntity then
		local bx = self.ballX or 0
		local bz = self.ballZ or 0
		local wx, wz = bx, Config.Arena.Origin.z + bz
		self.ballEntity:setPosition(wx, 0, wz)
		self.ballEntity:faceCamera(camCFrame)
		-- Hop while keeping the ground shadow at y = 0.
		local hop = self.ballHop or 0
		if hop > 0.001 then
			local part = self.ballEntity:getPart()
			part.CFrame = part.CFrame + Vector3.new(0, hop, 0)
		end
	end

	-- Turn every sprite toward the camera after moving.
	for _, id in ipairs(self.order) do
		local rec = self.entities[id]
		if rec then
			rec.entity:faceCamera(camCFrame)
		end
	end

	if self.zone == "lobby" and self.ambient then
		self:_updateAmbient(dt, camCFrame)
	end
end

function WorldRenderer:getBallPosition(): Vector3?
	if self.zone == "match" and self.ballEntity then
		return Vector3.new(self.ballX or 0, 1.5 + (self.ballHop or 0), Config.Arena.Origin.z + (self.ballZ or 0))
	end
	return nil
end

return WorldRenderer
