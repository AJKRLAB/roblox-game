--!strict
-- BALL HUNT — original football built from a few anchored parts.
-- Local +X is the long axis; the caller rotates the model along its velocity.

local BallFactory = {}

local BROWN = Color3.fromRGB(153, 72, 36)
local BROWN_DARK = Color3.fromRGB(112, 48, 25)
local CREAM = Color3.fromRGB(255, 246, 228)
local LACE = Color3.fromRGB(255, 252, 244)

local BALL_Y = 0.72

local function newPart(name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = cframe
	p.Locked = true
	return p
end

function BallFactory.create(parent: Instance?): Model
	local model = Instance.new("Model")
	model.Name = "MatchBall"

	local root = newPart("Root", Vector3.new(0.12, 0.12, 0.12), CFrame.new(0, 0, 0), Color3.new(1, 1, 1))
	root.Transparency = 1
	root.Parent = model
	model.PrimaryPart = root

	-- Ground shadow.
	local shadow = newPart("Shadow", Vector3.new(1.25, 0.06, 1.02), CFrame.new(0, 0.055, 0.08), Color3.new(0, 0, 0))
	shadow.Shape = Enum.PartType.Ball
	shadow.Transparency = 0.7
	shadow.Parent = model

	-- Main brown body (ellipsoid along X).
	local body = newPart("Body", Vector3.new(1.42, 0.76, 0.9), CFrame.new(0, BALL_Y, 0), BROWN)
	body.Shape = Enum.PartType.Ball
	body.Parent = model

	-- Slightly darker underside accent adds depth from above.
	local belly = newPart("Belly", Vector3.new(1.2, 0.55, 0.8), CFrame.new(0, BALL_Y - 0.12, 0), BROWN_DARK)
	belly.Shape = Enum.PartType.Ball
	belly.Parent = model

	-- Cream bands near both pointed ends.
	for _, sgn in ipairs({ -1, 1 }) do
		local band = newPart(
			"EndBand",
			Vector3.new(0.34, 0.77, 0.915),
			CFrame.new(sgn * 0.47, BALL_Y, 0),
			CREAM
		)
		band.Shape = Enum.PartType.Ball
		band.Parent = model
	end

	-- Laces across the top.
	local laceBar = newPart("LaceBar", Vector3.new(0.52, 0.065, 0.09), CFrame.new(0, BALL_Y + 0.365, 0), LACE)
	laceBar.Parent = model
	for _, x in ipairs({ -0.19, 0, 0.19 }) do
		local stitch = newPart("LaceStitch", Vector3.new(0.075, 0.07, 0.3), CFrame.new(x, BALL_Y + 0.37, 0), LACE)
		stitch.Parent = model
	end

	-- Warm little glow so the ball stays readable in the grass clutter.
	local light = Instance.new("PointLight")
	light.Name = "BallGlow"
	light.Color = Color3.fromRGB(255, 226, 166)
	light.Brightness = 0.65
	light.Range = 6
	light.Shadows = false
	light.Parent = body

	if parent then
		model.Parent = parent
	end
	return model
end

return BallFactory
