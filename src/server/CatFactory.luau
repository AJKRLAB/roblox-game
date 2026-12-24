--!strict
-- BALL HUNT — builds original top-down pixel-art cats from the grids in Theme.
-- Each cat is a fully anchored model of SmoothPlastic voxel parts, so it needs
-- no uploaded sprites and behaves like a crisp 2D sprite seen from overhead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local Theme = require(Shared.Theme)

local CatFactory = {}

local PIXEL = Theme.CatFootprintStuds / #Theme.CatRows[1]
local PIXEL_THICKNESS = 0.42
local PIXEL_Y = 0.3
local ROW_MID = (#Theme.CatRows - 1) / 2

local templateCache: { [string]: Model } = {}

local function newPixel(name: string, size: Vector3, cframe: CFrame, color: Color3, transparency: number?): Part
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
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Transparency = transparency or 0
	p.Size = size
	p.CFrame = cframe
	p.Locked = true
	return p
end

local function buildTemplate(team: string): Model
	local palette = Theme.CatPalettes[team]
	assert(palette, "Unknown cat team: " .. tostring(team))
	assert(#Theme.CatRows == 21, "Cat grid must have 21 rows")

	local model = Instance.new("Model")
	model.Name = "CatTemplate_" .. team

	-- Invisible root at local origin acts as the gameplay pivot (feet level).
	local root = newPixel("Root", Vector3.new(0.12, 0.12, 0.12), CFrame.new(0, 0, 0), Color3.new(1, 1, 1), 1)
	root.Parent = model
	model.PrimaryPart = root

	-- Soft ground shadow, sized from the footprint so it scales with the cats.
	local shadow = newPixel(
		"Shadow",
		Vector3.new(Theme.CatFootprintStuds * 0.8, 0.06, Theme.CatFootprintStuds * 0.9),
		CFrame.new(0.12, 0.052, 0.16),
		Theme.Colors.Shadow,
		0.7
	)
	shadow.Shape = Enum.PartType.Ball
	shadow.Parent = model

	-- Voxel pixels from the grid. Column 0 is the cat's left; row 0 is the front.
	for row, line in ipairs(Theme.CatRows) do
		local colCount = #line
		for col = 0, colCount - 1 do
			local key = string.sub(line, col + 1, col + 1)
			if key ~= "." then
				local color = palette[key]
				if color then
					local px = (col - Theme.CatCenterColumn) * PIXEL
					local pz = (row - 1 - ROW_MID) * PIXEL
					local pixel = newPixel(
						"Px_" .. tostring(row) .. "_" .. tostring(col),
						Vector3.new(PIXEL * 1.04, PIXEL_THICKNESS, PIXEL * 1.04),
						CFrame.new(px, PIXEL_Y, pz),
						color
					)
					pixel.Parent = model
				end
			end
		end
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	model:SetAttribute("Team", team)
	model:SetAttribute("IsTemplate", true)
	return model
end

function CatFactory.prewarm()
	for _, team in ipairs({ "Blue", "Red" }) do
		if not templateCache[team] then
			templateCache[team] = buildTemplate(team)
		end
	end
end

-- Returns a fresh anchored cat model. The caller parents it and positions it
-- with Model:PivotTo(CFrame.lookAt(...)).
function CatFactory.create(team: string, isBot: boolean, displayName: string?): Model
	if not templateCache[team] then
		templateCache[team] = buildTemplate(team)
	end
	local model = templateCache[team]:Clone()
	model.Name = "Cat_" .. team .. (if isBot then "_Bot" else "_Player")
	model:SetAttribute("Team", team)
	model:SetAttribute("IsBot", isBot)
	model:SetAttribute("IsTemplate", false)
	model:SetAttribute("DisplayName", displayName or (team .. " Cat"))
	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

-- Number of visible pixels in a cat template (for docs/tests/performance notes).
function CatFactory.getPixelCount(team: string?): number
	local function countFor(t: string): number
		local n = 0
		for _, line in ipairs(Theme.CatRows) do
			for col = 0, #line - 1 do
				local key = string.sub(line, col + 1, col + 1)
				if key ~= "." and Theme.CatPalettes[t][key] then
					n += 1
				end
			end
		end
		return n
	end
	if team then
		return countFor(team)
	end
	return countFor("Blue")
end

return CatFactory
