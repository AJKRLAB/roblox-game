-- BALL HUNT — Stage 2 sprite viewer (development tool only).
-- Showcases the generated pixel-art sprites rendered in-engine through
-- SpriteFactory/SpriteEntity (EditableImage -> SurfaceGui/ImageLabel).
--
-- Phases (keys 1-4 switch and pin; otherwise auto-cycles):
--   1 hero  : Blue/Red cats (front + back) and the rugby ball on a small stage
--   2 blue  : all 32 Blue cat frames (front block | back block)
--   3 red   : all 32 Red cat frames (front block | back block)
--   4 icons : every UI/effect icon + the three ball frames
--
-- This script is NOT part of the shipped game; it lives in viewer/ and is only
-- built by `rojo build viewer` for screenshots.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local SpriteData = require(Shared.SpriteData)

local kit = script.Parent:WaitForChild("SpriteKit")
local SpriteFactory = require(kit.SpriteFactory)
local SpriteEntity = require(kit.SpriteEntity)

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)

local ACTIONS = { "Idle", "Run", "Kick", "Pass", "Celebrate" }
local PHASE_ORDER = { "hero", "blue", "red", "icons" }
local PHASE_SECONDS = 12

-- ------------------------------------------------------------- scene bits ---

local showcase = Instance.new("Folder")
showcase.Name = "SpriteShowcase"
showcase.Parent = workspace

local function makePart(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Transparency = transparency or 0
	p.Parent = parent
	return p
end

-- Hero stage: grass plane + lighter pitch panel + cream border.
local heroFolder = Instance.new("Folder")
heroFolder.Name = "HeroStage"
heroFolder.Parent = showcase

makePart("Grass", Vector3.new(140, 0.4, 90), CFrame.new(0, -0.22, -6), Color3.fromRGB(84, 154, 92), heroFolder)
makePart("Stage", Vector3.new(34, 0.1, 14), CFrame.new(0, 0.01, 2.5), Color3.fromRGB(108, 190, 108), heroFolder)
local borderColor = Color3.fromRGB(246, 236, 208)
makePart("BorderN", Vector3.new(34.6, 0.12, 0.3), CFrame.new(0, 0.05, 9.5), borderColor, heroFolder)
makePart("BorderS", Vector3.new(34.6, 0.12, 0.3), CFrame.new(0, 0.05, -4.5), borderColor, heroFolder)
makePart("BorderW", Vector3.new(0.3, 0.12, 14.3), CFrame.new(-17.2, 0.05, 2.5), borderColor, heroFolder)
makePart("BorderE", Vector3.new(0.3, 0.12, 14.3), CFrame.new(17.2, 0.05, 2.5), borderColor, heroFolder)
-- Centre circle line hint on the stage.
makePart("MidLine", Vector3.new(0.25, 0.13, 14), CFrame.new(0, 0.06, 2.5), borderColor, heroFolder, 0.35)

local heroEntities: { any } = {}
local function addHero(kind: string, team: string?, frame: string?, x: number, y: number, z: number, spp: number)
	local e = SpriteEntity.new(kind, { team = team, studsPerPixel = spp, parent = heroFolder })
	e:setPosition(x, y, z)
	if kind == "cat" then
		e:setFacingDot(if frame == "back" then -1 else 1)
		e:setMoving(false)
	else
		e:setBallFrame(frame or "Tilt")
	end
	table.insert(heroEntities, e)
	return e
end

-- Hero layout: Blue front/back on the left, Red front/back on the right,
-- rugby ball front and centre.
addHero("cat", "Blue", "front", -10.2, 0, -0.6, 0.125)
addHero("cat", "Blue", "back", -3.4, 0, -0.6, 0.125)
addHero("cat", "Red", "front", 3.4, 0, -0.6, 0.125)
addHero("cat", "Red", "back", 10.2, 0, -0.6, 0.125)
addHero("ball", nil, "Tilt", 0, 0.35, 4.6, 0.12)

-- Sheet backdrop with header/row labels.
local sheetFolder = Instance.new("Folder")
sheetFolder.Name = "Sheets"
sheetFolder.Parent = showcase

local SHEET_CAM_POS = Vector3.new(0, 10.4, 34)
local SHEET_CAM_LOOK = Vector3.new(0, 10.4, 0)
local SHEET_BACK = { z = -1.4, centerY = 10.4, width = 40, height = 24 }

local backdrop = makePart(
	"SheetBackdrop",
	Vector3.new(SHEET_BACK.width, SHEET_BACK.height, 0.2),
	CFrame.new(0, SHEET_BACK.centerY, SHEET_BACK.z),
	Color3.fromRGB(12, 26, 58),
	sheetFolder
)
local backdropGui = Instance.new("SurfaceGui")
backdropGui.Name = "SheetGui"
backdropGui.Face = Enum.NormalId.Front
backdropGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
backdropGui.CanvasSize = Vector2.new(800, 480)
backdropGui.LightInfluence = 0
backdropGui.Parent = backdrop

-- World (x, y) on the backdrop -> canvas offset (px).
local function worldToCanvas(x: number, y: number): (number, number)
	local u = (x + SHEET_BACK.width * 0.5) / SHEET_BACK.width * 800
	local v = (SHEET_BACK.centerY + SHEET_BACK.height * 0.5 - y) / SHEET_BACK.height * 480
	return u, v
end

local function makeSheetLabel(text: string, x: number, y: number, widthPx: number, sizePx: number, color: Color3): TextLabel
	local u, v = worldToCanvas(x, y)
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Label_" .. text
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromOffset(u, v)
	lbl.Size = UDim2.fromOffset(widthPx, sizePx + 6)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextScaled = false
	lbl.TextSize = sizePx
	lbl.Font = Enum.Font.GothamBold
	lbl.TextColor3 = color
	lbl.Parent = backdropGui
	return lbl
end

local sheetTitle = makeSheetLabel("CAT FRAMES", 0, 21.9, 320, 20, Color3.fromRGB(255, 236, 170))
makeSheetLabel("FRONT (faces camera)", -7.575, 20.7, 220, 13, Color3.fromRGB(150, 200, 255))
makeSheetLabel("BACK (facing away)", 7.1, 20.7, 220, 13, Color3.fromRGB(255, 168, 150))
for row, action in ipairs(ACTIONS) do
	local y = 17.0 - (row - 1) * 3.95
	makeSheetLabel(string.upper(action), -17.6, y, 120, 13, Color3.fromRGB(214, 224, 240))
end

local COL_X = { -12.9, -9.35, -5.8, -2.25, 1.75, 5.3, 8.85, 12.4 }
local SHEET_SPP = 0.062

local function buildSheet(team: string): { any }
	local list: { any } = {}
	for _, facing in ipairs({ "front", "back" }) do
		local blockCol = if facing == "back" then 4 else 0
		for row, action in ipairs(ACTIONS) do
			local count = SpriteData.CatActions[action].frames
			local y = 17.0 - (row - 1) * 3.95
			for i = 1, count do
				local frameKey = string.format("%s_%s_%d", action, facing, i)
				local x = COL_X[blockCol + i]
				local e = SpriteEntity.new("cat", { team = team, studsPerPixel = SHEET_SPP, parent = sheetFolder })
				e:setStaticFrame(frameKey)
				e:setPosition(x, y, 0)
				e.shadow.Transparency = 1
				table.insert(list, e)
			end
		end
	end
	return list
end

local sheetBlue = buildSheet("Blue")
local sheetRed = buildSheet("Red")

-- 2D UI: title pill + icons panel.
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SpriteViewerGui"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

local titlePill = Instance.new("Frame")
titlePill.Name = "TitlePill"
titlePill.AnchorPoint = Vector2.new(0.5, 0)
titlePill.Position = UDim2.new(0.5, 0, 0, 10)
titlePill.Size = UDim2.fromOffset(560, 34)
titlePill.BackgroundColor3 = Color3.fromRGB(10, 22, 50)
titlePill.BackgroundTransparency = 0.15
titlePill.Parent = screenGui
local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(1, 0)
titleCorner.Parent = titlePill
local titleText = Instance.new("TextLabel")
titleText.Name = "Title"
titleText.Size = UDim2.fromScale(1, 1)
titleText.BackgroundTransparency = 1
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 17
titleText.TextColor3 = Color3.fromRGB(255, 250, 240)
titleText.Text = "BALL HUNT — sprite viewer"
titleText.Parent = titlePill

local iconsPanel = Instance.new("Frame")
iconsPanel.Name = "IconsPanel"
iconsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
iconsPanel.Position = UDim2.fromScale(0.5, 0.5)
iconsPanel.Size = UDim2.fromOffset(1160, 640)
iconsPanel.BackgroundColor3 = Color3.fromRGB(10, 22, 50)
iconsPanel.BackgroundTransparency = 0.08
iconsPanel.Visible = false
iconsPanel.Parent = screenGui
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 18)
panelCorner.Parent = iconsPanel
local iconsTitle = Instance.new("TextLabel")
iconsTitle.Name = "Header"
iconsTitle.Position = UDim2.fromOffset(0, 12)
iconsTitle.Size = UDim2.new(1, 0, 0, 34)
iconsTitle.BackgroundTransparency = 1
iconsTitle.Font = Enum.Font.GothamBold
iconsTitle.TextSize = 24
iconsTitle.TextColor3 = Color3.fromRGB(255, 236, 170)
iconsTitle.Text = "UI ICONS + RUGBY BALL FRAMES"
iconsTitle.Parent = iconsPanel

local ICON_ORDER = {
	"cat_face_blue",
	"cat_face_red",
	"paw",
	"trophy",
	"ball",
	"star",
	"gear",
	"play",
	"pause",
	"back",
	"profile",
	"clock",
	"cart",
	"burst",
	"dust",
	"sparkle",
	"streak",
}
for index, iconName in ipairs(ICON_ORDER) do
	local col = (index - 1) % 9
	local row = math.floor((index - 1) / 9)
	local x = 52 + col * 118
	local y = 62 + row * 122
	local img = SpriteFactory.newImageLabel({
		kind = "icon",
		key = iconName,
		name = iconName,
		parent = iconsPanel,
		fallbackColor = Color3.fromRGB(60, 90, 150),
		fallbackText = string.sub(iconName, 1, 2),
	})
	img.Position = UDim2.fromOffset(x + 22, y)
	img.Size = UDim2.fromOffset(74, 74)
	img.ScaleType = Enum.ScaleType.Fit
	local lbl = Instance.new("TextLabel")
	lbl.Position = UDim2.fromOffset(x - 6, y + 78)
	lbl.Size = UDim2.fromOffset(128, 18)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.TextColor3 = Color3.fromRGB(200, 214, 236)
	lbl.Text = iconName
	lbl.Parent = iconsPanel
end

local BALL_ROW = { "Tilt", "TiltAlt", "Spin" }
for i, frameName in ipairs(BALL_ROW) do
	local x = 236 + (i - 1) * 240
	local img = SpriteFactory.newImageLabel({
		kind = "ball",
		key = frameName,
		name = "Ball_" .. frameName,
		parent = iconsPanel,
		fallbackColor = Color3.fromRGB(255, 232, 198),
		fallbackText = "o",
	})
	img.Position = UDim2.fromOffset(x, 330)
	img.Size = UDim2.fromOffset(200, 170)
	img.ScaleType = Enum.ScaleType.Fit
	local lbl = Instance.new("TextLabel")
	lbl.Position = UDim2.fromOffset(x, 504)
	lbl.Size = UDim2.fromOffset(200, 22)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 16
	lbl.TextColor3 = Color3.fromRGB(200, 214, 236)
	lbl.Text = "BallFrames." .. frameName .. " (40 x 34)"
	lbl.Parent = iconsPanel
end
local footer = Instance.new("TextLabel")
footer.Position = UDim2.fromOffset(0, 548)
footer.Size = UDim2.new(1, 0, 0, 26)
footer.BackgroundTransparency = 1
footer.Font = Enum.Font.GothamBold
footer.TextSize = 16
footer.TextColor3 = Color3.fromRGB(255, 250, 240)
footer.Text = "Original pixel grids rendered at runtime via EditableImage (no uploaded assets)"
footer.Parent = iconsPanel

-- ------------------------------------------------------------- phases -------

local currentPhase = ""
local phaseIndex = 1
local phaseTime = 0
local pinned = false

local HERO_CAM_POS = Vector3.new(0, 7.7, 23)
local HERO_CAM_LOOK = Vector3.new(0, 3.9, 0)
local HERO_FOV = 38
local SHEET_FOV = 40

local function setFolderVisible(folder: Instance, visible: boolean)
	folder.Parent = if visible then showcase else nil
end

local function enterPhase(name: string)
	currentPhase = name
	phaseTime = 0
	player:SetAttribute("SpriteViewerPhase", name)

	local isHero = name == "hero"
	local isSheet = name == "blue" or name == "red"
	local isIcons = name == "icons"

	setFolderVisible(heroFolder, isHero)
	setFolderVisible(sheetFolder, isSheet)
	iconsPanel.Visible = isIcons

	-- Sheet visibility: only the active team's entities.
	for _, e in ipairs(sheetBlue) do
		e:getModel().Parent = if name == "blue" then sheetFolder else nil
	end
	for _, e in ipairs(sheetRed) do
		e:getModel().Parent = if name == "red" then sheetFolder else nil
	end
	backdrop.Parent = if isSheet then sheetFolder else nil
	if isSheet then
		local team = if name == "blue" then "Blue" else "Red"
		sheetTitle.Text = string.upper(team) .. " CATS - 32 FRAMES (Idle 3 / Run 4 / Kick 3 / Pass 3 / Celebrate 3)"
		titleText.Text = string.format("%d/4  %s cats: FRONT (left) and BACK (right) in-engine sheets", phaseIndex, team)
	elseif isHero then
		titleText.Text = "1/4  Hero: Blue & Red pixel cats (front + back) and rugby ball on the 3D stage"
	else
		titleText.Text = "4/4  UI icons + rugby ball frames (runtime EditableImage sprites)"
	end
	print(string.format("[BallHunt] viewer phase=%s sprites=%s", name, tostring(SpriteFactory.isAvailable())))
end

local function nextPhase()
	phaseIndex = (phaseIndex % #PHASE_ORDER) + 1
	enterPhase(PHASE_ORDER[phaseIndex])
end

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then
		return
	end
	local key = input.KeyCode
	local wanted: string? = nil
	if key == Enum.KeyCode.One then
		phaseIndex = 1
		wanted = "hero"
	elseif key == Enum.KeyCode.Two then
		phaseIndex = 2
		wanted = "blue"
	elseif key == Enum.KeyCode.Three then
		phaseIndex = 3
		wanted = "red"
	elseif key == Enum.KeyCode.Four then
		phaseIndex = 4
		wanted = "icons"
	elseif key == Enum.KeyCode.Five then
		pinned = false
	end
	if wanted then
		pinned = true
		enterPhase(wanted)
	end
end)

enterPhase("hero")

local cam = workspace.CurrentCamera
local function applyCamera(pos: Vector3, look: Vector3, fov: number)
	if not cam then
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = fov
	cam.CFrame = CFrame.lookAt(pos, look)
end

task.wait(0.4)
print("[BallHunt] viewer READY (4 phases: hero, blue, red, icons; keys 1-4 pin, 5 resumes auto)")

local lastNow = os.clock()
RunService.RenderStepped:Connect(function()
	if not cam then
		cam = workspace.CurrentCamera
		return
	end
	local now = os.clock()
	local dt = math.min(now - lastNow, 0.1)
	lastNow = now
	phaseTime += dt
	if not pinned and phaseTime >= PHASE_SECONDS then
		nextPhase()
	end

	if currentPhase == "hero" then
		applyCamera(HERO_CAM_POS, HERO_CAM_LOOK, HERO_FOV)
		local frame = cam.CFrame
		for _, e in ipairs(heroEntities) do
			e:faceCamera(frame)
			e:update(dt)
		end
	elseif currentPhase == "blue" or currentPhase == "red" then
		applyCamera(SHEET_CAM_POS, SHEET_CAM_LOOK, SHEET_FOV)
		local frame = cam.CFrame
		local list = if currentPhase == "blue" then sheetBlue else sheetRed
		for _, e in ipairs(list) do
			e:faceCamera(frame)
		end
	else
		-- Icons are a flat 2D overlay; keep a neutral camera behind it.
		applyCamera(HERO_CAM_POS, HERO_CAM_LOOK, HERO_FOV)
	end
end)
