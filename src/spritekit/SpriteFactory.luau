--!strict
-- BALL HUNT — original pixel-art sprite factory (client-side).
--
-- Rasterises the generated grids in SpriteData into EditableImages at runtime:
--   grid -> RGBA buffer -> EditableImage:WritePixelsBuffer -> Content.fromObject
--        -> ImageLabel.ImageContent (+ Enum.ResamplerMode.Pixelated)
-- Studio 0.751 probe (see TESTING.md T-008b): WritePixels/ReadPixels do not
-- exist in this build; WritePixelsBuffer does. Every frame is rasterised once
-- and cached, so repeated cats/balls/icons share the same EditableImage.
--
-- If EditableImage/Content is unavailable the factory degrades gracefully: the
-- caller gets a labelled colour card (team colour fallback) so gameplay and UI
-- remain functional. No uploaded or copyrighted assets are used anywhere.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local SpriteData = require(Shared.SpriteData)

local SpriteFactory = {}

export type FrameEntry = {
	content: Content,
	image: EditableImage,
	width: number,
	height: number,
}

type Cache = { [string]: FrameEntry }

local cache: Cache = {}
local available: boolean? = nil
local hasContentFromObject: boolean? = nil

local function checkAvailable(): boolean
	if available ~= nil then
		return available :: boolean
	end
	available = false
	hasContentFromObject = false
	if typeof(AssetService.CreateEditableImage) ~= "function" then
		return false
	end
	local okIndex, contentLib = pcall(function()
		return (Content :: any).fromObject
	end)
	hasContentFromObject = okIndex and typeof(contentLib) == "function"
	if not hasContentFromObject then
		return false
	end
	local ok, probe = pcall(function()
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(2, 2) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(2, 2), buffer.create(16))
		local content = (Content :: any).fromObject(img)
		return content ~= nil
	end)
	available = ok and probe == true
	return available :: boolean
end

-- Public: whether runtime EditableImage sprites are supported on this client.
function SpriteFactory.isAvailable(): boolean
	return checkAvailable()
end

local function gridFor(kind: string, key: string, team: string?): ({ string }?, { [string]: { r: number, g: number, b: number } }?, string?)
	if kind == "cat" then
		local teamName = team or "Blue"
		local rows = SpriteData.CatFrames[key]
		local palette = SpriteData.CatPalettes[teamName] or SpriteData.CatPalettes.Blue
		if rows and palette then
			return rows, palette, teamName
		end
	elseif kind == "ball" then
		local rows = SpriteData.BallFrames[key]
		if rows then
			return rows, SpriteData.BallPalette, "ball"
		end
	elseif kind == "icon" then
		local rows = SpriteData.IconFrames[key]
		if rows then
			return rows, SpriteData.IconPalette, "icon"
		end
	end
	return nil, nil, nil
end

local function rasterise(rows: { string }, palette: { [string]: { r: number, g: number, b: number } }): FrameEntry?
	local height = #rows
	if height == 0 then
		return nil
	end
	local width = #rows[1]
	if width == 0 then
		return nil
	end

	local buf = buffer.create(width * height * 4)
	local i = 0
	for y = 1, height do
		local row = rows[y]
		for x = 1, width do
			local ch = string.sub(row, x, x)
			if ch ~= "." then
				local c = palette[ch]
				if c then
					buffer.writeu8(buf, i, c.r)
					buffer.writeu8(buf, i + 1, c.g)
					buffer.writeu8(buf, i + 2, c.b)
					buffer.writeu8(buf, i + 3, 255)
				end
			end
			i += 4
		end
	end

	local ok, result = pcall(function()
		local size = Vector2.new(width, height)
		local img = AssetService:CreateEditableImage({ Size = size })
		img:WritePixelsBuffer(Vector2.zero, size, buf)
		local content = (Content :: any).fromObject(img)
		return { content = content, image = img, width = width, height = height }
	end)
	if not ok then
		warn("[SpriteFactory] EditableImage frame failed: " .. tostring(result))
		available = false
		return nil
	end
	return (result :: any) :: FrameEntry
end

-- Returns the cached rasterised frame for (kind, key, team):
--   kind "cat":  key = "Idle_front_1" .. "Celebrate_back_3", team "Blue"/"Red"
--   kind "ball": key = "Tilt" / "TiltAlt" / "Spin"
--   kind "icon": key = "paw", "trophy", "cat_face_blue", ...
function SpriteFactory.getFrame(kind: string, key: string, team: string?): FrameEntry?
	if not checkAvailable() then
		return nil
	end
	local rows, palette, cacheTeam = gridFor(kind, key, team)
	if not rows or not palette then
		return nil
	end
	local cacheKey = kind .. "|" .. tostring(cacheTeam) .. "|" .. key
	local hit = cache[cacheKey]
	if hit then
		return hit
	end
	local entry = rasterise(rows, palette)
	if entry then
		cache[cacheKey] = entry
	end
	return entry
end

-- Applies a frame to an existing ImageLabel. Returns true when the real sprite
-- was applied, false when the colour-card fallback was used instead.
function SpriteFactory.applyToLabel(
	label: ImageLabel,
	kind: string,
	key: string,
	team: string?,
	fallbackColor: Color3?,
	fallbackText: string?
): boolean
	local entry = SpriteFactory.getFrame(kind, key, team)
	if entry then
		label.ImageContent = entry.content
		label.ImageTransparency = 0
		label.BackgroundTransparency = 1
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		return true
	end
	-- Fallback: a clear team-coloured card (ImageLabel has no Text member).
	label.ImageContent = nil :: any
	label.ImageTransparency = 1
	label.BackgroundColor3 = fallbackColor or Color3.fromRGB(38, 108, 240)
	label.BackgroundTransparency = 0.1
	return false
end

-- Creates a transparent ImageLabel already showing the requested frame.
function SpriteFactory.newImageLabel(props: {
	kind: string,
	key: string,
	team: string?,
	fallbackColor: Color3?,
	fallbackText: string?,
	name: string?,
	parent: Instance?,
}): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = props.name or ("Sprite_" .. props.key)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ScaleType = Enum.ScaleType.Stretch
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.ImageTransparency = 0
	SpriteFactory.applyToLabel(label, props.kind, props.key, props.team, props.fallbackColor, props.fallbackText)
	if props.parent then
		label.Parent = props.parent
	end
	return label
end

-- Clears the frame cache (used by tests/previews only).
function SpriteFactory.clearCache()
	cache = {}
end

return SpriteFactory
