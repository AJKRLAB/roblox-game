--!strict
-- BALL HUNT — small helper used by the world builders (server-side).

local BuildUtil = {}

function BuildUtil.part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = CFrame.new(0, 0, 0)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

function BuildUtil.block(
	parent: Instance,
	name: string,
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	queryable: boolean?
): Part
	return BuildUtil.part(parent, {
		Name = name,
		Size = size,
		CFrame = CFrame.new(pos),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Transparency = transparency or 0,
		CanQuery = queryable == true,
	})
end

function BuildUtil.ball(parent: Instance, name: string, diameter: number, pos: Vector3, color: Color3, material: Enum.Material?, transparency: number?): Part
	return BuildUtil.part(parent, {
		Name = name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(diameter, diameter, diameter),
		CFrame = CFrame.new(pos),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Transparency = transparency or 0,
	})
end

function BuildUtil.cylinder(parent: Instance, name: string, radius: number, height: number, pos: Vector3, color: Color3, material: Enum.Material?, transparency: number?): Part
	return BuildUtil.part(parent, {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Transparency = transparency or 0,
	})
end

-- Flat disc lying on the ground (cylinder rotated so its axis is vertical).
function BuildUtil.disc(parent: Instance, name: string, radius: number, thickness: number, pos: Vector3, color: Color3, material: Enum.Material?, transparency: number?): Part
	return BuildUtil.cylinder(parent, name, radius, thickness, pos, color, material, transparency)
end

function BuildUtil.pointLight(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

-- A signed board: a part with a SurfaceGui text label facing the given face.
-- `face` is a NormalId (Front = -Z face by default, Back = +Z face).
function BuildUtil.sign(
	parent: Instance,
	name: string,
	size: Vector3,
	pos: Vector3,
	face: Enum.NormalId,
	text: string,
	textColor: Color3,
	background: Color3,
	textScaled: boolean?,
	canvasPx: Vector2?,
	font: Enum.Font?
): Part
	local board = BuildUtil.part(parent, {
		Name = name,
		Size = size,
		CFrame = CFrame.new(pos),
		Color = background,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = face
	if textScaled then
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.Brightness = 1
	else
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = canvasPx or Vector2.new(400, 160)
		gui.LightInfluence = 0
		gui.Brightness = 1
	end
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.FredokaOne
	label.Text = text
	label.TextColor3 = textColor
	label.TextStrokeColor3 = Color3.fromRGB(8, 16, 40)
	label.TextStrokeTransparency = 0.25
	label.TextWrapped = false
	if textScaled then
		label.TextScaled = true
	else
		label.TextScaled = true
	end
	label.Parent = gui
	gui.Parent = board
	return board
end

return BuildUtil
