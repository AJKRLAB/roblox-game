--!strict
-- BALL HUNT — one 2D pixel-art sprite standing in the 3D world.
--
-- A cat or the rugby ball is a thin anchored quad (a "billboard") that turns
-- upright toward the camera every frame, with a SurfaceGui holding a single
-- pixelated ImageLabel fed by SpriteFactory's EditableImage. A soft dark disc
-- underneath acts as a ground shadow. Because the quad is world-space geometry
-- it scales with distance, is occluded correctly and stays crisp (no blur).
--
-- Usage:
--   local cat = SpriteEntity.new("cat", { team = "Blue", parent = folder })
--   cat:setPosition(x, 0, z)        -- ground point
--   cat:setFacingDot(0.8)           -- facing · direction-to-camera
--   cat:setMoving(true)             -- Idle / Run
--   cat:play("Kick")                -- one-shot Kick/Pass/Celebrate
--   cat:faceCamera(camera.CFrame)   -- call every RenderStep
--   cat:update(dt)                  -- advance animation

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local SpriteData = require(Shared.SpriteData)
local SpriteAnimator = require(Shared.SpriteAnimator)
local SpriteFactory = require(script.Parent.SpriteFactory)

local CAT_STUDS_PER_PIXEL = 0.085 -- 48 x 58 px -> ~4.1 x 4.9 studs
local BALL_STUDS_PER_PIXEL = 0.075 -- 40 x 34 px -> ~3.0 x 2.55 studs

local TEAM_FALLBACK = {
	Blue = Color3.fromRGB(38, 108, 240),
	Red = Color3.fromRGB(235, 66, 62),
}

local SpriteEntity = {}
SpriteEntity.__index = SpriteEntity

export type EntityOptions = {
	team: string?,
	parent: Instance?,
	position: Vector3?,
	studsPerPixel: number?,
	name: string?,
}

local function makeQuad(name: string, studsPerPixel: number, pxWidth: number, pxHeight: number): (Part, SurfaceGui, ImageLabel, number, number)
	local widthStuds = pxWidth * studsPerPixel
	local heightStuds = pxHeight * studsPerPixel

	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	part.Size = Vector3.new(widthStuds, heightStuds, 0.06)
	part.Transparency = 1
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = CFrame.new(0, heightStuds * 0.5, 0)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "SpriteGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(pxWidth, pxHeight)
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.AlwaysOnTop = false
	gui.ZOffset = 0
	gui.Parent = part

	local label = Instance.new("ImageLabel")
	label.Name = "Sprite"
	label.Position = UDim2.fromScale(0, 0)
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ScaleType = Enum.ScaleType.Stretch
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.ImageTransparency = 0
	label.Parent = gui

	return part, gui, label, widthStuds, heightStuds
end

local function makeShadow(name: string, radiusX: number, radiusZ: number): Part
	local shadow = Instance.new("Part")
	shadow.Name = name
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanTouch = false
	shadow.CanQuery = false
	shadow.CastShadow = false
	shadow.Massless = true
	shadow.Shape = Enum.PartType.Cylinder
	-- Cylinder axis is local X; rotate 90 deg around Z so the disc lies flat.
	-- Local Y -> world X (radiusX), local Z -> world Z (radiusZ).
	shadow.Size = Vector3.new(0.05, radiusX * 2, radiusZ * 2)
	shadow.CFrame = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90))
	shadow.Color = Color3.fromRGB(6, 12, 24)
	shadow.Material = Enum.Material.SmoothPlastic
	shadow.TopSurface = Enum.SurfaceType.Smooth
	shadow.BottomSurface = Enum.SurfaceType.Smooth
	shadow.Transparency = 0.62
	return shadow
end

function SpriteEntity.new(kind: string, opts: EntityOptions?)
	opts = opts or {}
	local self = setmetatable({}, SpriteEntity)
	self.kind = kind
	self.team = if kind == "cat" then (opts.team or "Blue") else nil
	self.destroyed = false

	local grid = if kind == "ball" then SpriteData.BallGrid else SpriteData.CatGrid
	local spp = opts.studsPerPixel or (if kind == "ball" then BALL_STUDS_PER_PIXEL else CAT_STUDS_PER_PIXEL)
	self.studsPerPixel = spp
	self.pxWidth = grid.Width
	self.pxHeight = grid.Height
	self.widthStuds = grid.Width * spp
	self.heightStuds = grid.Height * spp

	local modelName = if kind == "ball" then "SpriteBall" else ("SpriteCat_" .. tostring(self.team))
	local model = Instance.new("Model")
	model.Name = opts.name or modelName

	local part, gui, label, widthStuds, heightStuds = makeQuad(modelName .. "_Quad", spp, grid.Width, grid.Height)
	part.Parent = model
	model.PrimaryPart = part
	self.model = model
	self.part = part
	self.gui = gui
	self.label = label
	self.heightStuds = heightStuds
	self.widthStuds = widthStuds

	if kind == "ball" then
		local shadow = makeShadow("BallShadow", widthStuds * 0.32, heightStuds * 0.26)
		shadow.Parent = model
		self.shadow = shadow
		self.ballFrame = "Tilt"
		self.lastKey = nil
		self.lastTeam = nil
	else
		local shadow = makeShadow("CatShadow", widthStuds * 0.36, widthStuds * 0.22)
		shadow.Parent = model
		self.shadow = shadow
		self.animator = SpriteAnimator.new(SpriteData.CatActions)
		self.lastKey = nil
		self.lastTeam = nil
	end

	self.pos = opts.position or Vector3.zero
	self.camPos = Vector3.new(0, 14, 26)
	self:setPosition(self.pos.X, self.pos.Y, self.pos.Z)
	self:_refreshFrame(true)

	local parent = opts.parent or workspace
	model.Parent = parent
	return self
end

function SpriteEntity:_refreshFrame(force: boolean?)
	if self.destroyed then
		return
	end
	if self.kind == "cat" then
		local key = if self.staticFrame then self.staticFrame else self.animator:frameName()
		if force or key ~= self.lastKey or self.team ~= self.lastTeam then
			self.lastKey = key
			self.lastTeam = self.team
			local team = self.team or "Blue"
			SpriteFactory.applyToLabel(
				self.label,
				"cat",
				key,
				team,
				TEAM_FALLBACK[team] or TEAM_FALLBACK.Blue,
				string.upper(string.sub(team, 1, 1))
			)
		end
	else
		local key = self.ballFrame
		if force or key ~= self.lastKey then
			self.lastKey = key
			SpriteFactory.applyToLabel(self.label, "ball", key, nil, Color3.fromRGB(255, 232, 198), "o")
		end
	end
end

function SpriteEntity:getModel(): Model
	return self.model
end

function SpriteEntity:getPart(): Part
	return self.part
end

function SpriteEntity:getCurrentFrameKey(): string?
	return self.lastKey
end

-- Places the sprite on a ground point (Y is the ground height under it).
function SpriteEntity:setPosition(x: number, y: number, z: number)
	self.pos = Vector3.new(x, y, z)
	if self.destroyed then
		return
	end
	local center = Vector3.new(x, y + self.heightStuds * 0.5, z)
	local dx = self.camPos.X - x
	local dz = self.camPos.Z - z
	local len = math.sqrt(dx * dx + dz * dz)
	local dir = if len > 1e-3 then Vector3.new(dx / len, 0, dz / len) else Vector3.new(0, 0, 1)
	self.part.CFrame = CFrame.lookAt(center, center + dir)
	self.shadow.CFrame = CFrame.new(x, y + 0.05, z) * CFrame.Angles(0, 0, math.rad(90))
end

-- Turns the upright quad toward the camera's X/Z position (keeps world Y up).
function SpriteEntity:faceCamera(cameraCFrame: CFrame)
	if self.destroyed then
		return
	end
	local cp = cameraCFrame.Position
	self.camPos = cp
	local p = self.pos
	local dx = cp.X - p.X
	local dz = cp.Z - p.Z
	local len = math.sqrt(dx * dx + dz * dz)
	local dir = if len > 1e-3 then Vector3.new(dx / len, 0, dz / len) else Vector3.new(0, 0, 1)
	local center = Vector3.new(p.X, p.Y + self.heightStuds * 0.5, p.Z)
	self.part.CFrame = CFrame.lookAt(center, center + dir)
end

function SpriteEntity:setTeam(team: string)
	if self.kind ~= "cat" or self.team == team then
		return
	end
	self.team = team
	self:_refreshFrame(true)
end

-- Facing dot: cat facing · direction-to-camera (front = +1, back = -1).
function SpriteEntity:setFacingDot(dot: number)
	if self.kind == "cat" then
		self.animator:setFacingDot(dot)
		self:_refreshFrame()
	end
end

function SpriteEntity:setMoving(moving: boolean)
	if self.kind == "cat" then
		self.animator:setMoving(moving)
		self:_refreshFrame()
	end
end

-- Plays a one-shot action (Kick / Pass / Celebrate) immediately.
function SpriteEntity:play(action: string)
	if self.kind == "cat" then
		self.staticFrame = nil
		self.animator:play(action)
		self:_refreshFrame(true)
	end
end

-- Freezes the cat on one exact generated frame (sheet/preview use). Cleared by
-- play() or setStaticFrame(nil).
function SpriteEntity:setStaticFrame(frameKey: string?)
	if self.kind == "cat" then
		self.staticFrame = frameKey
		self:_refreshFrame(true)
	end
end

-- Ball only: "Tilt" (resting), "TiltAlt" (rolling), "Spin" (in flight).
function SpriteEntity:setBallFrame(frameName: string)
	if self.kind == "ball" then
		self.ballFrame = frameName
		self:_refreshFrame()
	end
end

function SpriteEntity:update(dt: number)
	if self.destroyed then
		return
	end
	if self.kind == "cat" then
		if self.staticFrame then
			return
		end
		self.animator:update(dt)
		self:_refreshFrame()
	end
end

function SpriteEntity:setVisible(visible: boolean)
	if self.destroyed then
		return
	end
	self.model.Parent = if visible then (self.model.Parent or workspace) else nil
end

function SpriteEntity:destroy()
	if self.destroyed then
		return
	end
	self.destroyed = true
	self.model:Destroy()
end

return SpriteEntity
