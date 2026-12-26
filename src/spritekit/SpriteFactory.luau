--!strict
-- BALL HUNT - original pixel-art sprite factory (client-side).
--
-- Rasterises the generated grids in SpriteData into EditableImages at runtime:
--   grid -> RGBA buffer -> EditableImage:WritePixelsBuffer -> Content.fromObject
--        -> ImageLabel.ImageContent (+ Enum.ResamplerMode.Pixelated)
-- Studio 0.751 probe (see TESTING.md T-008b): WritePixels/ReadPixels do not
-- exist in this build; WritePixelsBuffer does. Every frame is rasterised once
-- and cached, so repeated cats/balls/icons share the same EditableImage.
--
-- IMPORTANT (published-experience fix, 2026-12-25):
-- In a published experience AssetService:CreateEditableImage throws
-- "EditableImage is not accessible" unless the place owner is ID-verified and
-- has enabled Experience Settings > Security > "Allow Mesh / Image APIs".
-- Studio Play Solo always allows it, so the sprites looked right locally but
-- the published game fell back to a colour card with a letter (the blue "B"
-- square). The fallback now draws the real pixel art: every grid is merged
-- into rectangles (horizontal runs merged vertically) and rendered as small
-- Frames inside the ImageLabel. Frames use no restricted API and work in any
-- published place, on PC and mobile, with no uploaded assets. The Frame pool
-- is reused per label, so animation only moves/recolours existing Frames.
--   * ImageContent is never assigned nil (fallback hides the image instead).
--   * Every risky property write is pcall-protected; this module never throws.
--   * The colour card + letter glyph remains only as a last resort for labels
--     whose grid is missing.
-- No uploaded or copyrighted assets are used anywhere.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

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
local warnedUnavailable = false
local GLYPH_NAME = "SpriteFallbackGlyph"
local PIXEL_PREFIX = "Px"

type Rect = { x: number, y: number, w: number, h: number, r: number, g: number, b: number }
type RectEntry = { rects: { Rect }, width: number, height: number }
type PixelCanvas = { frames: { Frame } }

local rectCache: { [string]: RectEntry } = {}
local canvasByLabel = setmetatable({}, { __mode = "k" }) :: { [ImageLabel]: PixelCanvas }

local function safeSet(inst: Instance, prop: string, value: any): boolean
	local ok = pcall(function()
		(inst :: any)[prop] = value
	end)
	return ok
end

-- Test hook: a server/test harness may set Workspace:SetAttribute(
-- "ForceSpriteFallback", true) to exercise the published-experience fallback
-- path inside Studio Play Solo. Never set in normal play.
local function isForcedFallback(): boolean
	local ok, value = pcall(function()
		return Workspace:GetAttribute("ForceSpriteFallback")
	end)
	return ok and value == true
end

local function checkAvailable(): boolean
	if available ~= nil then
		return available :: boolean
	end
	available = false
	if isForcedFallback() then
		return false
	end
	if typeof(AssetService.CreateEditableImage) ~= "function" then
		return false
	end
	local okIndex, contentFromObject = pcall(function()
		return (Content :: any).fromObject
	end)
	if not okIndex or typeof(contentFromObject) ~= "function" then
		return false
	end
	local ok, probe = pcall(function()
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(2, 2) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(2, 2), buffer.create(16))
		local content = (Content :: any).fromObject(img)
		return content ~= nil
	end)
	available = ok and probe == true
	if not available and not warnedUnavailable then
		warnedUnavailable = true
		warn("[SpriteFactory] EditableImage unavailable - using colour-card sprite fallback (enable Security > Allow Mesh / Image APIs to see pixel art in published places)")
	end
	return available :: boolean
end

-- Public: whether runtime EditableImage sprites are supported on this client.
function SpriteFactory.isAvailable(): boolean
	return checkAvailable()
end

-- Public: re-probe on the next call (tests only).
function SpriteFactory.resetAvailability()
	available = nil
	warnedUnavailable = false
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

local function updateGlyph(label: ImageLabel, text: string?, visible: boolean)
	local glyph = label:FindFirstChild(GLYPH_NAME)
	if not visible or not text or text == "" then
		if glyph and glyph:IsA("TextLabel") then
			glyph.Visible = false
		end
		return
	end
	if not glyph then
		local ok, created = pcall(function()
			local t = Instance.new("TextLabel")
			t.Name = GLYPH_NAME
			t.BackgroundTransparency = 1
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.fromScale(0.5, 0.5)
			t.Size = UDim2.fromScale(0.72, 0.72)
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.TextColor3 = Color3.fromRGB(255, 255, 255)
			t.TextStrokeTransparency = 0.35
			t.TextStrokeColor3 = Color3.fromRGB(8, 16, 40)
			t.ZIndex = label.ZIndex + 1
			t.Parent = label
			return t
		end)
		if ok then
			glyph = created
		end
	end
	if glyph and glyph:IsA("TextLabel") then
		glyph.Text = text
		glyph.Visible = true
	end
end

-- Merges a pixel grid into opaque rectangles: horizontal runs per row, then
-- extended downward while the next row has the same run and colour.
local function buildRects(rows: { string }, palette: { [string]: { r: number, g: number, b: number } }): RectEntry
	local height = #rows
	local width = #rows[1]
	local rects: { Rect } = {}
	local active: { [string]: Rect } = {}
	for y = 1, height do
		local row = rows[y]
		local nextActive: { [string]: Rect } = {}
		local x = 1
		while x <= width do
			local ch = string.sub(row, x, x)
			local c = if ch ~= "." then palette[ch] else nil
			if not c then
				x += 1
			else
				local x2 = x
				while x2 <= width and string.sub(row, x2, x2) == ch do
					x2 += 1
				end
				local key = tostring(x) .. ":" .. tostring(x2) .. ":" .. ch
				local prev = active[key]
				if prev then
					prev.h += 1
					nextActive[key] = prev
				else
					local rect: Rect = { x = x - 1, y = y - 1, w = x2 - x, h = 1, r = c.r, g = c.g, b = c.b }
					table.insert(rects, rect)
					nextActive[key] = rect
				end
				x = x2
			end
		end
		active = nextActive
	end
	return { rects = rects, width = width, height = height }
end

local function getRects(kind: string, key: string, team: string?): RectEntry?
	local rows, palette, cacheTeam = gridFor(kind, key, team)
	if not rows or not palette then
		return nil
	end
	local cacheKey = kind .. "|" .. tostring(cacheTeam) .. "|" .. key
	local entry = rectCache[cacheKey]
	if not entry then
		entry = buildRects(rows, palette)
		rectCache[cacheKey] = entry
	end
	return entry
end

local function hidePixelArt(label: ImageLabel)
	local canvas = canvasByLabel[label]
	if not canvas then
		return
	end
	for _, frame in ipairs(canvas.frames) do
		frame.Visible = false
	end
end

-- Draws the real pixel art (or hides it when entry is nil) into the label using
-- pooled Frames. Returns true when the grid was drawn.
local function drawPixelArt(label: ImageLabel, entry: RectEntry?): boolean
	if not entry then
		hidePixelArt(label)
		return false
	end
	local canvas = canvasByLabel[label]
	if not canvas then
		canvas = { frames = {} }
		canvasByLabel[label] = canvas
	end
	local frames = canvas.frames
	local rects = entry.rects
	local w = entry.width
	local h = entry.height
	-- Tiny overlap (0.15 px) hides seams between neighbouring rectangles.
	local pad = 0.15
	local ok = pcall(function()
		for i = 1, #rects do
			local r = rects[i]
			local frame = frames[i]
			if not frame then
				frame = Instance.new("Frame")
				frame.Name = PIXEL_PREFIX .. tostring(i)
				frame.BorderSizePixel = 0
				frame.BackgroundTransparency = 0
				frame.Active = false
				frame.ZIndex = label.ZIndex
				frame.Parent = label
				frames[i] = frame
			end
			frame.Position = UDim2.fromScale(r.x / w, r.y / h)
			frame.Size = UDim2.fromScale((r.w + pad) / w, (r.h + pad) / h)
			frame.BackgroundColor3 = Color3.fromRGB(r.r, r.g, r.b)
			frame.Visible = true
		end
		for i = #rects + 1, #frames do
			frames[i].Visible = false
		end
	end)
	if not ok then
		hidePixelArt(label)
		return false
	end
	return true
end

local function applyFallback(
	label: ImageLabel,
	fallbackColor: Color3?,
	fallbackText: string?,
	kind: string?,
	key: string?,
	team: string?
)
	-- Never assign nil to ImageContent (that throws and used to abort startup).
	safeSet(label, "ImageTransparency", 1)
	local entry = if kind and key then getRects(kind, key, team) else nil
	if entry and drawPixelArt(label, entry) then
		safeSet(label, "BackgroundTransparency", 1)
		updateGlyph(label, fallbackText, false)
		pcall(function()
			label:SetAttribute("SpriteIsFallback", true)
			label:SetAttribute("SpriteRenderMode", "Pixels")
		end)
		return
	end
	-- Last resort: colour card with a letter glyph.
	safeSet(label, "BackgroundTransparency", 0.06)
	safeSet(label, "BackgroundColor3", fallbackColor or Color3.fromRGB(38, 108, 240))
	updateGlyph(label, fallbackText, true)
	pcall(function()
		label:SetAttribute("SpriteIsFallback", true)
		label:SetAttribute("SpriteRenderMode", "Card")
	end)
end

-- Applies a frame to an existing ImageLabel. Returns true when the real sprite
-- was applied, false when the colour-card fallback was used instead.
-- Never throws: safe to call from any UI construction path.
function SpriteFactory.applyToLabel(
	label: ImageLabel,
	kind: string,
	key: string,
	team: string?,
	fallbackColor: Color3?,
	fallbackText: string?
): boolean
	local okFrame, entry = pcall(function()
		return SpriteFactory.getFrame(kind, key, team)
	end)
	if okFrame and entry then
		local okApply = pcall(function()
			label.ImageContent = entry.content
			label.ImageTransparency = 0
			label.BackgroundTransparency = 1
			label.ResampleMode = Enum.ResamplerMode.Pixelated
		end)
		if okApply then
			updateGlyph(label, fallbackText, false)
			hidePixelArt(label)
			pcall(function()
				label:SetAttribute("SpriteIsFallback", false)
				label:SetAttribute("SpriteRenderMode", "EditableImage")
			end)
			return true
		end
		-- Assignment failed on this client (e.g. API blocked): remember that
		-- real frames cannot be shown and fall through to the pixel fallback.
		available = false
	end
	applyFallback(label, fallbackColor, fallbackText, kind, key, team)
	return false
end

-- Creates an ImageLabel already showing the requested frame (or its fallback).
-- Never throws.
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
	label.Name = props.name or ("Sprite_" .. tostring(props.key))
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	safeSet(label, "ScaleType", Enum.ScaleType.Stretch)
	safeSet(label, "ResampleMode", Enum.ResamplerMode.Pixelated)
	label.ImageTransparency = 1
	pcall(function()
		if props.parent then
			label.Parent = props.parent
		end
	end)
	SpriteFactory.applyToLabel(label, props.kind, props.key, props.team, props.fallbackColor, props.fallbackText)
	return label
end

-- Clears the frame cache (used by tests/previews only).
function SpriteFactory.clearCache()
	cache = {}
	rectCache = {}
end

-- Public: the rectangles a fallback label draws for (kind, key, team). Tests
-- and diagnostics only; no Roblox API is needed to call this.
function SpriteFactory.getFallbackRectCount(kind: string, key: string, team: string?): number
	local entry = getRects(kind, key, team)
	return if entry then #entry.rects else 0
end

return SpriteFactory
