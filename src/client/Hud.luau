--!strict
-- BALL HUNT — match HUD, queue card, result overlay and mobile controls
-- (Reference B style). All icons come from the generated pixel-art SpriteData
-- via SpriteFactory; no uploaded assets are used.
--
-- Layout is computed in relayout() from the live viewport size and adapted for
-- landscape, portrait / narrow aspect ratios and GuiService safe insets.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local Config = require(Shared.Config)
local Theme = require(Shared.Theme)
local SpriteFactory = require(script.Parent.SpriteKit.SpriteFactory)

local Hud = {}
Hud.__index = Hud

local NAVY = Color3.fromRGB(10, 20, 46)
local NAVY_MID = Color3.fromRGB(18, 34, 72)
local WHITE = Color3.fromRGB(255, 252, 243)
local CREAM = Color3.fromRGB(255, 240, 208)
local GOLD = Color3.fromRGB(255, 201, 64)
local BLUE = Color3.fromRGB(44, 112, 255)
local BLUE_LIGHT = Color3.fromRGB(104, 176, 255)
local RED = Color3.fromRGB(240, 72, 70)
local RED_LIGHT = Color3.fromRGB(255, 150, 140)
local CYAN = Color3.fromRGB(82, 228, 255)
local PINK = Color3.fromRGB(255, 130, 212)
local LIME = Color3.fromRGB(150, 240, 120)
local DIM = Color3.fromRGB(4, 8, 20)
-- Reference 5 / §15 palette additions (teal action buttons, timer capsule).
local TEAL_TOP = Color3.fromRGB(48, 134, 146)
local TEAL_MID = Color3.fromRGB(22, 86, 98)
local TEAL_BOT = Color3.fromRGB(8, 46, 58)
local TEAL_STROKE = Color3.fromRGB(130, 214, 224)
local GREEN_TOP = Color3.fromRGB(128, 236, 100)
local GREEN_MID = Color3.fromRGB(56, 184, 66)
local GREEN_BOT = Color3.fromRGB(20, 112, 38)
local GREEN_STROKE = Color3.fromRGB(10, 58, 22)

local function new(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function addStroke(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	return new("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	}, parent)
end

local function addCorner(parent: Instance, radius: number): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function getSafeInsets(): (number, number, number, number)
	-- Returns top, bottom, left, right inset in pixels (best effort).
	local ok, a, b = pcall(function()
		return GuiService:GetGuiInset()
	end)
	if not ok then
		return 0, 0, 0, 0
	end
	local top, bottom, left, right = 0, 0, 0, 0
	if typeof(a) == "Vector2" then
		top = a.Y
		left = a.X
	end
	if typeof(b) == "Vector2" then
		bottom = b.Y
		right = b.X
	end
	return top, bottom, left, right
end

-- Round glossy action button in the Reference 5 / §15 preview style: a pixel
-- icon above a white outlined label inside a translucent teal glass circle.
local function makeActionButton(parent: Instance, text: string, caption: string, iconKey: string, c1: Color3, c2: Color3, c3: Color3, strokeColor: Color3): TextButton
	local btn = new("TextButton", {
		Name = "Btn_" .. text,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		BackgroundColor3 = c2,
		AnchorPoint = Vector2.new(0.5, 0.5),
	}, parent)
	addCorner(btn, 999)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c1),
			ColorSequenceKeypoint.new(0.5, c2),
			ColorSequenceKeypoint.new(1, c3),
		}),
		Rotation = 90,
	}, btn)
	addStroke(btn, strokeColor, 3.5, 0.08)
	-- Inner highlight rim (dark-teal glass button with a light cyan ring, Ref §15).
	local rim = new("Frame", {
		Name = "Rim",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.9),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, btn)
	addCorner(rim, 999)
	addStroke(rim, Color3.fromRGB(190, 240, 246), 2, 0.72)

	if iconKey ~= "" then
		local icon = SpriteFactory.newImageLabel({
			kind = "icon",
			key = iconKey,
			name = "Icon",
			parent = btn,
			fallbackColor = Color3.fromRGB(255, 255, 255),
			fallbackText = "",
		})
		icon.ScaleType = Enum.ScaleType.Fit
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.36)
		icon.Size = UDim2.fromScale(0.56, 0.36)
		icon.ZIndex = 3
	end

	local label = new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.1, 0.56),
		Size = UDim2.fromScale(0.8, 0.24),
		Font = Theme.Fonts.Display,
		Text = text,
		TextColor3 = WHITE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 3,
	}, btn)
	addStroke(label, Color3.fromRGB(6, 30, 52), 2.5)
	local cap = new("TextLabel", {
		Name = "Caption",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.1, 0.81),
		Size = UDim2.fromScale(0.8, 0.12),
		Font = Theme.Fonts.Bold,
		Text = caption,
		TextColor3 = Color3.fromRGB(206, 240, 255),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	}, btn)
	return btn
end

function Hud.new(callbacks: { [string]: any }?)
	local self = setmetatable({}, Hud)
	self.callbacks = callbacks or {}
	self.touchMode = false
	self.phase = "menu"
	self.destroyed = false
	self.resultShownAt = nil
	self.resultSeconds = Config.Matchmaking.ResultSeconds
	self.toastToken = 0
	self.announceUntil = 0
	self.joystickDefault = Vector2.new(120, 500)
	self.matchPayload = nil

	self.gui = new("ScreenGui", {
		Name = "BallHuntHud",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 15,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))

	-- Transient notices live on their own top-most ScreenGui so queue messages
	-- ("Searching for 1v1...", "Queue is full...") stay readable over the
	-- Matchmaking Hall overlay (DisplayOrder 16) and the menu (20).
	self.toastGui = new("ScreenGui", {
		Name = "BallHuntHudToast",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 30,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))

	self.root = new("Frame", {
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, self.gui)

	-- ------------------------------------------------------- scoreboard -----
	self.matchGroup = new("Frame", {
		Name = "MatchGroup",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
	}, self.root)

	-- Reference 5 / §15 preview: one rounded pill with a blue half on the left,
	-- a red half on the right and a navy timer capsule in the middle.
	self.topBar = new("Frame", {
		Name = "Scoreboard",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = NAVY,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	}, self.matchGroup)
	addCorner(self.topBar, 28)
	addStroke(self.topBar, Color3.fromRGB(255, 236, 176), 3.5)
	local topGrad = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(62, 138, 255)),
			ColorSequenceKeypoint.new(0.3, Color3.fromRGB(28, 88, 238)),
			ColorSequenceKeypoint.new(0.42, Color3.fromRGB(10, 24, 60)),
			ColorSequenceKeypoint.new(0.58, Color3.fromRGB(10, 24, 60)),
			ColorSequenceKeypoint.new(0.7, Color3.fromRGB(204, 38, 46)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(250, 74, 68)),
		}),
		Rotation = 0,
	}, self.topBar)
	topGrad.Transparency = NumberSequence.new(0.02)

	-- Central navy score box ("1 - 0") sitting over the blue/red split.
	self.scoreBox = new("Frame", {
		Name = "ScoreBox",
		BackgroundColor3 = Color3.fromRGB(9, 20, 52),
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, self.topBar)
	addCorner(self.scoreBox, 18)
	addStroke(self.scoreBox, Color3.fromRGB(96, 130, 200), 2, 0.55)

	self.blueFace = SpriteFactory.newImageLabel({ kind = "icon", key = "cat_face_blue", name = "BlueFace", parent = self.topBar, fallbackColor = BLUE })
	self.blueFace.ScaleType = Enum.ScaleType.Fit
	self.blueScore = new("TextLabel", {
		Name = "BlueScore",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "0",
		TextColor3 = WHITE,
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.1,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, self.topBar)
	self.blueName = new("TextLabel", {
		Name = "BlueName",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "Blue",
		TextColor3 = Color3.fromRGB(214, 236, 255),
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.2,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, self.topBar)
	self.redScore = new("TextLabel", {
		Name = "RedScore",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "0",
		TextColor3 = WHITE,
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.1,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, self.topBar)
	self.redName = new("TextLabel", {
		Name = "RedName",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "Red",
		TextColor3 = Color3.fromRGB(255, 226, 222),
		TextStrokeColor3 = Color3.fromRGB(40, 8, 14),
		TextStrokeTransparency = 0.2,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, self.topBar)
	self.redFace = SpriteFactory.newImageLabel({ kind = "icon", key = "cat_face_red", name = "RedFace", parent = self.topBar, fallbackColor = RED })
	self.redFace.ScaleType = Enum.ScaleType.Fit

	-- Score separator ("1 - 0", Reference §15 preview).
	self.scoreDash = new("TextLabel", {
		Name = "ScoreDash",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Font = Theme.Fonts.Display,
		Text = "-",
		TextColor3 = Color3.fromRGB(170, 190, 230),
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.3,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, self.topBar)

	-- Centred timer capsule ("2:00" + tiny mode caption).
	self.timerPill = new("Frame", {
		Name = "TimerPill",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(7, 16, 40),
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
	}, self.topBar)
	addCorner(self.timerPill, 999)
	addStroke(self.timerPill, Color3.fromRGB(130, 224, 255), 2.5, 0.25)
	self.midGroup = self.timerPill
	self.modeLabel = new("TextLabel", {
		Name = "Mode",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "3v3",
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, self.timerPill)
	self.timerLabel = new("TextLabel", {
		Name = "Timer",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "2:00",
		TextColor3 = WHITE,
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.2,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, self.timerPill)

	self.bluePip = SpriteFactory.newImageLabel({ kind = "icon", key = "ball", name = "BluePip", parent = self.topBar, fallbackColor = GOLD, fallbackText = "o" })
	self.bluePip.ScaleType = Enum.ScaleType.Fit
	self.bluePip.Visible = false
	self.redPip = SpriteFactory.newImageLabel({ kind = "icon", key = "ball", name = "RedPip", parent = self.topBar, fallbackColor = GOLD, fallbackText = "o" })
	self.redPip.ScaleType = Enum.ScaleType.Fit
	self.redPip.Visible = false

	-- ------------------------------------------------------- announce -------
	self.announceLabel = new("TextLabel", {
		Name = "Announce",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "",
		TextColor3 = GOLD,
		TextStrokeColor3 = Color3.fromRGB(8, 18, 48),
		TextStrokeTransparency = 0,
		Visible = false,
		ZIndex = 5,
	}, self.root)
	addStroke(self.announceLabel, Color3.fromRGB(8, 18, 48), 6)

	-- ------------------------------------------- goal celebration -------
	-- Master Specification §15: GOAL! banner, "<TEAM> SCORED!" and the synced
	-- "3s / No one can reach the ball!" countdown shown during KickoffReset.
	self.goalGroup = new("Frame", {
		Name = "GoalGroup",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(1280, 720),
		Visible = false,
		ZIndex = 6,
	}, self.root)

	-- Top-right navy toast: ball icon + "Goal!" + "<Team> Scored!" (§15 preview).
	self.goalToast = new("Frame", {
		Name = "GoalToast",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = NAVY,
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		ZIndex = 8,
	}, self.goalGroup)
	addCorner(self.goalToast, 22)
	addStroke(self.goalToast, GOLD, 3, 0.1)
	self.goalToastBall = SpriteFactory.newImageLabel({ kind = "icon", key = "ball", name = "Ball", parent = self.goalToast, fallbackColor = WHITE, fallbackText = "o" })
	self.goalToastBall.ScaleType = Enum.ScaleType.Fit
	self.goalToastTitle = new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "Goal!",
		TextColor3 = GOLD,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, self.goalToast)
	addStroke(self.goalToastTitle, Color3.fromRGB(8, 18, 48), 2.5)
	self.goalSub = new("TextLabel", {
		Name = "GoalSub",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "Blue Scored!",
		TextColor3 = WHITE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, self.goalToast)
	addStroke(self.goalSub, Color3.fromRGB(8, 18, 48), 2)

	-- Gold "GOAL!" wordmark (the pixel-art burst grid scales into hard blocks,
	-- so the wordmark carries the celebration on its own).
	self.goalBanner = new("TextLabel", {
		Name = "GoalBanner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "GOAL!",
		TextColor3 = Color3.fromRGB(255, 214, 64),
		TextStrokeColor3 = Color3.fromRGB(8, 18, 48),
		TextStrokeTransparency = 0,
		Rotation = -3,
		ZIndex = 7,
	}, self.goalGroup)
	addStroke(self.goalBanner, Color3.fromRGB(8, 18, 48), 9)
	-- Yellow-to-orange vertical fill for the wordmark.
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 244, 120)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 208, 56)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 126, 20)),
		}),
		Rotation = 90,
	}, self.goalBanner)

	-- Blue lightning streaks fanning out behind the wordmark (Ref §15).
	self.goalStreaks = {}
	for i = 1, 4 do
		local streak = SpriteFactory.newImageLabel({
			kind = "icon",
			key = "streak",
			name = "GoalStreak" .. i,
			parent = self.goalGroup,
			fallbackColor = Color3.fromRGB(120, 200, 255),
			fallbackText = "",
		})
		streak.ScaleType = Enum.ScaleType.Fit
		streak.AnchorPoint = Vector2.new(0.5, 0.5)
		streak.ZIndex = 6
		self.goalStreaks[i] = streak
	end

	-- Navy paw badges flanking the wordmark.
	local function makePawChip(name: string)
		local chip = new("Frame", {
			Name = name,
			BackgroundColor3 = Color3.fromRGB(8, 26, 74),
			BackgroundTransparency = 0.04,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 7,
		}, self.goalGroup)
		addCorner(chip, 999)
		addStroke(chip, CYAN, 3, 0.08)
		local icon = SpriteFactory.newImageLabel({
			kind = "icon",
			key = "paw_white",
			name = "Paw",
			parent = chip,
			fallbackColor = WHITE,
			fallbackText = "",
		})
		icon.ScaleType = Enum.ScaleType.Fit
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(0.64, 0.64)
		icon.ZIndex = 8
		return chip
	end
	self.goalPawL = makePawChip("GoalPawLeft")
	self.goalPawR = makePawChip("GoalPawRight")

	-- Countdown capsule ("3s") shown during KickoffReset.
	self.resetChip = new("Frame", {
		Name = "ResetChip",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(9, 22, 54),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, self.goalGroup)
	addCorner(self.resetChip, 999)
	addStroke(self.resetChip, CYAN, 3, 0.1)
	self.resetLabel = new("TextLabel", {
		Name = "ResetCountdown",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(1, 1),
		Font = Theme.Fonts.Display,
		Text = "3s",
		TextColor3 = Color3.fromRGB(245, 252, 255),
		TextStrokeColor3 = Color3.fromRGB(8, 18, 48),
		TextStrokeTransparency = 0.1,
		TextScaled = true,
		ZIndex = 8,
	}, self.resetChip)
	addStroke(self.resetLabel, Color3.fromRGB(8, 18, 48), 5)
	self.resetClock = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "clock",
		name = "Clock",
		parent = self.resetChip,
		fallbackColor = WHITE,
		fallbackText = "",
	})
	self.resetClock.ScaleType = Enum.ScaleType.Fit
	self.resetClock.AnchorPoint = Vector2.new(0, 0.5)
	self.resetClock.ZIndex = 9
	self.resetSub = new("TextLabel", {
		Name = "ResetCaption",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "No one can reach the ball!",
		TextColor3 = WHITE,
		TextStrokeColor3 = Color3.fromRGB(8, 18, 48),
		TextStrokeTransparency = 0,
		ZIndex = 7,
	}, self.goalGroup)
	addStroke(self.resetSub, Color3.fromRGB(8, 18, 48), 3)

	-- ---------------------------------------------------------- hints -------
	self.hintBar = new("Frame", {
		Name = "PcHints",
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = NAVY,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
	}, self.root)
	addCorner(self.hintBar, 18)
	addStroke(self.hintBar, Color3.fromRGB(120, 160, 240), 1.5, 0.4)
	self.hintText = new("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = Theme.Fonts.Bold,
		Text = "WASD move  ·  Space Pass  ·  E Kick  ·  Right-drag camera",
		TextColor3 = Color3.fromRGB(228, 238, 255),
		TextScaled = true,
	}, self.hintBar)

	-- Lobby top pill (Reference 5 lobby): navy capsule with white outline and a
	-- white paw icon, centred at the top of the screen. A small caption under
	-- it explains the glowing PLAY portal.
	self.zoneHint = new("Frame", {
		Name = "ZoneHint",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(18, 34, 82),
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		Visible = false,
	}, self.root)
	addCorner(self.zoneHint, 26)
	addStroke(self.zoneHint, WHITE, 2.5, 0.06)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 60, 132)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(18, 34, 82)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 22, 60)),
		}),
		Rotation = 90,
	}, self.zoneHint)
	self.zoneHintIcon = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "paw_white",
		name = "Icon",
		parent = self.zoneHint,
		fallbackColor = WHITE,
		fallbackText = "P",
	})
	self.zoneHintIcon.AnchorPoint = Vector2.new(0, 0.5)
	self.zoneHintIcon.ScaleType = Enum.ScaleType.Fit
	self.zoneHintIcon.ZIndex = 2
	self.zoneHintText = new("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 54, 0.5, 0),
		Size = UDim2.new(1, -74, 1, 0),
		Font = Theme.Fonts.Bold,
		Text = "Waiting for players...  1 / 10",
		TextColor3 = WHITE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	}, self.zoneHint)
	self.zoneHintSub = new("TextLabel", {
		Name = "PlayHint",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 0, 60),
		Size = UDim2.fromOffset(420, 26),
		Font = Theme.Fonts.Bold,
		Text = "Walk into the glowing PLAY portal!",
		TextColor3 = WHITE,
		TextScaled = true,
		Visible = false,
		ZIndex = 3,
	}, self.root)
	addStroke(self.zoneHintSub, Color3.fromRGB(16, 30, 82), 3, 0.05)

	-- ---------------------------------------------------------- toast -------
	self.toast = new("Frame", {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(14, 28, 62),
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 8,
	}, self.toastGui)
	addCorner(self.toast, 20)
	addStroke(self.toast, GOLD, 2.5, 0.1)
	self.toastText = new("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -28, 1, 0),
		Position = UDim2.fromOffset(14, 0),
		Font = Theme.Fonts.Bold,
		Text = "",
		TextColor3 = WHITE,
		TextScaled = true,
	}, self.toast)

	-- ------------------------------------------------------- queue card -----
	self.queueCard = new("Frame", {
		Name = "QueueCard",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = NAVY,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Visible = false,
	}, self.root)
	addCorner(self.queueCard, 24)
	addStroke(self.queueCard, CYAN, 3, 0.1)
	self.queueTitle = new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(26, 14),
		Font = Theme.Fonts.Display,
		Text = "SEARCHING FOR 3v3",
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, self.queueCard)
	self.queueStatus = new("TextLabel", {
		Name = "Status",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(26, 62),
		Font = Theme.Fonts.Bold,
		Text = "Players 1 / 6",
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, self.queueCard)
	self.queueSub = new("TextLabel", {
		Name = "Sub",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(26, 96),
		Font = Theme.Fonts.Body,
		Text = "Bots fill empty slots after 8s and are labelled [BOT]",
		TextColor3 = Color3.fromRGB(190, 208, 240),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, self.queueCard)
	self.queueLeaveButton = new("TextButton", {
		Name = "LeaveQueue",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -24, 0.5, 0),
		BackgroundColor3 = Color3.fromRGB(196, 46, 52),
		AutoButtonColor = false,
		Text = "LEAVE QUEUE",
		Font = Theme.Fonts.Bold,
		TextColor3 = WHITE,
		TextScaled = true,
		BorderSizePixel = 0,
	}, self.queueCard)
	addCorner(self.queueLeaveButton, 18)
	addStroke(self.queueLeaveButton, Color3.fromRGB(90, 16, 22), 3)
	self.queueLeaveButton.Activated:Connect(function()
		if self.callbacks.onQueueLeave then
			self.callbacks.onQueueLeave()
		end
	end)

	-- --------------------------------------------------------- joystick -----
	self.joystick = new("Frame", {
		Name = "Joystick",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(150, 150),
		BackgroundColor3 = Color3.fromRGB(140, 170, 170),
		BackgroundTransparency = 0.74,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
	}, self.root)
	addCorner(self.joystick, 999)
	addStroke(self.joystick, Color3.fromRGB(226, 240, 236), 3, 0.4)
	self.joystickRing = new("Frame", {
		Name = "Ring",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.94),
		BackgroundTransparency = 1,
	}, self.joystick)
	addCorner(self.joystickRing, 999)
	addStroke(self.joystickRing, Color3.fromRGB(240, 250, 244), 2.5, 0.5)
	self.joystickKnob = new("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.44, 0.44),
		BackgroundColor3 = Color3.fromRGB(120, 200, 190),
		BorderSizePixel = 0,
	}, self.joystick)
	addCorner(self.joystickKnob, 999)
	addStroke(self.joystickKnob, Color3.fromRGB(236, 250, 246), 3, 0.3)
	new("Frame", {
		Name = "Shine",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.32),
		Size = UDim2.fromScale(0.5, 0.3),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
	}, self.joystickKnob)
	addCorner(self.joystickKnob, 999)

	-- --------------------------------------------------- action buttons -----
	self.passButton = makeActionButton(self.root, "Pass", "SPACE", "paw", TEAL_TOP, TEAL_MID, TEAL_BOT, TEAL_STROKE)
	self.passButton.Visible = false
	self.kickButton = makeActionButton(self.root, "Kick", "E", "ball", TEAL_TOP, TEAL_MID, TEAL_BOT, TEAL_STROKE)
	self.kickButton.Visible = false
	self.passButton.Activated:Connect(function()
		if self.callbacks.onPass then
			self.callbacks.onPass()
		end
	end)
	self.kickButton.Activated:Connect(function()
		if self.callbacks.onKick then
			self.callbacks.onKick()
		end
	end)

	-- ----------------------------------------------------- result overlay ---
	self.resultOverlay = new("Frame", {
		Name = "ResultOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = DIM,
		BackgroundTransparency = 0.42,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 10,
	}, self.root)
	self.resultOverlay.Active = true
	self.resultPanel = new("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = NAVY_MID,
		BorderSizePixel = 0,
		ZIndex = 11,
	}, self.resultOverlay)
	addCorner(self.resultPanel, 30)
	addStroke(self.resultPanel, GOLD, 4, 0.05)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 52, 112)),
			ColorSequenceKeypoint.new(0.55, NAVY_MID),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 26, 60)),
		}),
		Rotation = 90,
	}, self.resultPanel)
	self.resultTitle = new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 26),
		Font = Theme.Fonts.Display,
		Text = "BLUE TEAM WINS!",
		TextColor3 = GOLD,
		TextScaled = true,
	}, self.resultPanel)
	addStroke(self.resultTitle, Color3.fromRGB(8, 18, 48), 4)
	self.resultBlueFace = SpriteFactory.newImageLabel({ kind = "icon", key = "cat_face_blue", name = "BlueFace", parent = self.resultPanel, fallbackColor = BLUE })
	self.resultBlueFace.ScaleType = Enum.ScaleType.Fit
	self.resultRedFace = SpriteFactory.newImageLabel({ kind = "icon", key = "cat_face_red", name = "RedFace", parent = self.resultPanel, fallbackColor = RED })
	self.resultRedFace.ScaleType = Enum.ScaleType.Fit
	self.resultBlueScore = new("TextLabel", {
		Name = "BlueScore",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "0",
		TextColor3 = Color3.fromRGB(140, 196, 255),
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.1,
	}, self.resultPanel)
	self.resultRedScore = new("TextLabel", {
		Name = "RedScore",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "0",
		TextColor3 = Color3.fromRGB(255, 160, 150),
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.1,
	}, self.resultPanel)
	self.resultReason = new("TextLabel", {
		Name = "Reason",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Font = Theme.Fonts.Bold,
		Text = "",
		TextColor3 = Color3.fromRGB(214, 226, 250),
		TextScaled = true,
	}, self.resultPanel)
	self.resultCountdown = new("TextLabel", {
		Name = "Countdown",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Font = Theme.Fonts.Bold,
		Text = "",
		TextColor3 = Color3.fromRGB(190, 208, 240),
		TextScaled = true,
	}, self.resultPanel)
	self.resultButton = new("TextButton", {
		Name = "BackToLobby",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = BLUE,
		AutoButtonColor = false,
		Text = "BACK TO LOBBY",
		Font = Theme.Fonts.Display,
		TextColor3 = WHITE,
		TextScaled = true,
		BorderSizePixel = 0,
	}, self.resultPanel)
	addCorner(self.resultButton, 24)
	addStroke(self.resultButton, Color3.fromRGB(8, 26, 84), 4)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 20),
		PaddingRight = UDim.new(0, 20),
	}, self.resultButton)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, BLUE_LIGHT),
			ColorSequenceKeypoint.new(0.5, BLUE),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 62, 176)),
		}),
		Rotation = 90,
	}, self.resultButton)
	self.resultButton.Activated:Connect(function()
		if self.callbacks.onLeaveMatch then
			self.callbacks.onLeaveMatch()
		end
	end)
	-- Replay button (spec §4 step 6 "replay or return to lobby").
	self.replayButton = new("TextButton", {
		Name = "Replay",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = GREEN_MID,
		AutoButtonColor = false,
		Text = "REPLAY",
		Font = Theme.Fonts.Display,
		TextColor3 = WHITE,
		TextScaled = true,
		BorderSizePixel = 0,
	}, self.resultPanel)
	addCorner(self.replayButton, 24)
	addStroke(self.replayButton, GREEN_STROKE, 4)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 20),
		PaddingRight = UDim.new(0, 20),
	}, self.replayButton)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, GREEN_TOP),
			ColorSequenceKeypoint.new(0.5, GREEN_MID),
			ColorSequenceKeypoint.new(1, GREEN_BOT),
		}),
		Rotation = 90,
	}, self.replayButton)
	self.replayButton.Activated:Connect(function()
		if self.callbacks.onReplay then
			self.callbacks.onReplay()
		end
	end)

	self._viewportConn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		self:relayout()
	end)
	self:relayout()
	return self
end

-- --------------------------------------------------------------- layout -----

function Hud:relayout()
	if self.destroyed then
		return
	end
	local cam = workspace.CurrentCamera
	local vw, vh = 1280, 720
	if cam then
		local vs = cam.ViewportSize
		if vs.X > 0 and vs.Y > 0 then
			vw, vh = vs.X, vs.Y
		end
	end
	local safeTop, safeBottom, safeLeft, safeRight = getSafeInsets()
	local s = math.clamp(math.min(vw, vh) / 720, 0.62, 1.2)
	local portrait = vh > vw * 1.05

	-- Scoreboard (Reference §15 preview: split blue/red pill, score centred,
	-- timer capsule hanging under the pill) ----
	local barW = math.clamp(vw * 0.46, 430 * s, 640 * s)
	if portrait then
		barW = math.min(vw - 20, 640)
	end
	local barH = 64 * s
	-- Reference 15 preview places the score pill at the very top edge; the
	-- pill is centred and the toast is right-aligned, clear of the Roblox
	-- topbar icons on the left.
	local barTop = 8
	self.topBar.Size = UDim2.fromOffset(barW, barH)
	self.topBar.Position = UDim2.new(0.5, 0, 0, barTop)
	local face = 46 * s
	self.blueFace.Size = UDim2.fromOffset(face, face)
	self.blueFace.Position = UDim2.fromOffset(10 * s, (barH - face) * 0.5)
	self.redFace.Size = UDim2.fromOffset(face, face)
	self.redFace.AnchorPoint = Vector2.new(1, 0)
	self.redFace.Position = UDim2.new(1, -10 * s, 0, (barH - face) * 0.5)

	-- Score cluster in the middle: "1 - 0".
	local scoreGap = math.clamp(barW * 0.05, 20 * s, 34 * s)
	-- Central navy score box (Ref §15: blue half + navy "1 - 0" box + red half).
	local sbW = scoreGap * 2 + 62 * s
	self.scoreBox.Size = UDim2.fromOffset(sbW, barH - 10 * s)
	self.scoreBox.Position = UDim2.new(0.5, 0, 0.5, 0)
	self.blueScore.AnchorPoint = Vector2.new(0.5, 0.5)
	self.blueScore.Position = UDim2.new(0.5, -scoreGap, 0.5, 0)
	self.blueScore.Size = UDim2.fromOffset(52 * s, barH)
	self.blueScore.TextSize = 40 * s
	self.redScore.AnchorPoint = Vector2.new(0.5, 0.5)
	self.redScore.Position = UDim2.new(0.5, scoreGap, 0.5, 0)
	self.redScore.Size = UDim2.fromOffset(52 * s, barH)
	self.redScore.TextSize = 40 * s
	self.scoreDash.AnchorPoint = Vector2.new(0.5, 0.5)
	self.scoreDash.Position = UDim2.new(0.5, 0, 0.5, 0)
	self.scoreDash.Size = UDim2.fromOffset(20 * s, barH)
	self.scoreDash.TextSize = 30 * s

	-- Team names fill the space between the face and the score box.
	local nameH = 26 * s
	local nameX = 10 * s + face + 4 * s
	local nameW = math.max(40 * s, barW * 0.5 - scoreGap - 24 * s - nameX)
	self.blueName.AnchorPoint = Vector2.new(0, 0.5)
	self.blueName.Position = UDim2.fromOffset(nameX, barH * 0.5)
	self.blueName.Size = UDim2.fromOffset(nameW, nameH)
	self.blueName.TextSize = 25 * s
	self.blueName.TextScaled = true
	self.redName.AnchorPoint = Vector2.new(1, 0.5)
	self.redName.Position = UDim2.new(1, -nameX, 0.5, 0)
	self.redName.Size = UDim2.fromOffset(nameW, nameH)
	self.redName.TextSize = 25 * s
	self.redName.TextScaled = true

	-- Ball-possession pips perch on the top edge above each score.
	local pipW = 18 * s
	self.bluePip.Size = UDim2.fromOffset(pipW, pipW * 0.85)
	self.bluePip.AnchorPoint = Vector2.new(0.5, 1)
	self.bluePip.Position = UDim2.new(0.5, -scoreGap, 0, -1 * s)
	self.redPip.Size = UDim2.fromOffset(pipW, pipW * 0.85)
	self.redPip.AnchorPoint = Vector2.new(0.5, 1)
	self.redPip.Position = UDim2.new(0.5, scoreGap, 0, -1 * s)

	-- Timer capsule hangs under the middle of the pill, showing "mm:ss"
	-- (Reference §15 preview: attached to the bar's underside, never hidden
	-- behind the GOAL! wordmark below it).
	local capW = 128 * s
	local capH = 28 * s
	self.timerPill.AnchorPoint = Vector2.new(0.5, 0)
	self.timerPill.Position = UDim2.new(0.5, 0, 1, -6 * s)
	self.timerPill.Size = UDim2.fromOffset(capW, capH)
	self.modeLabel.Visible = false
	self.timerLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	self.timerLabel.Position = UDim2.fromScale(0.5, 0.5)
	self.timerLabel.Size = UDim2.fromOffset(capW - 16 * s, capH)
	self.timerLabel.TextSize = 24 * s
	self.timerLabel.TextXAlignment = Enum.TextXAlignment.Center

	-- Announce ----
	self.announceLabel.Position = UDim2.new(0.5, 0, 0.36, 0)
	self.announceLabel.Size = UDim2.fromOffset(math.min(vw - 40, 560 * s), 130 * s)
	self.announceLabel.TextSize = 104 * s

	-- Goal celebration / kickoff reset overlay (Reference §15 preview) ----
	self.goalGroup.Size = UDim2.fromOffset(vw, vh)
	local gk = if portrait then 0.82 else 1

	-- Top-right navy toast: ball icon + "Goal!" + "<Team> Scored!".
	local toastW = math.min(268 * gk * s, vw * 0.42)
	local toastH = 68 * gk * s
	self.goalToast.Position = UDim2.new(1, -(14 * s + safeRight * 0.5), 0, barTop)
	self.goalToast.Size = UDim2.fromOffset(toastW, toastH)
	local tBall = toastH * 0.66
	self.goalToastBall.Position = UDim2.fromOffset(10 * gk * s, (toastH - tBall) * 0.5)
	self.goalToastBall.Size = UDim2.fromOffset(tBall, tBall)
	local tX = 12 * gk * s + tBall
	self.goalToastTitle.Position = UDim2.fromOffset(tX, 6 * gk * s)
	self.goalToastTitle.Size = UDim2.fromOffset(toastW - tX - 8 * s, toastH * 0.44)
	self.goalToastTitle.TextSize = 26 * gk * s
	self.goalSub.Position = UDim2.fromOffset(tX, toastH * 0.5 + 2 * gk * s)
	self.goalSub.Size = UDim2.fromOffset(toastW - tX - 8 * s, toastH * 0.36)
	self.goalSub.TextSize = 18 * gk * s

	-- Gold "GOAL!" wordmark centred below the timer capsule with a clean gap
	-- so the countdown time is never covered (Reference §15 preview).
	local banW = math.min(vw - 24, 760 * gk * s)
	local banH = 150 * gk * s
	local banY = barTop + barH + capH + 4 * s
	self.goalBanner.AnchorPoint = Vector2.new(0.5, 0)
	self.goalBanner.Position = UDim2.new(0.5, 0, 0, banY)
	self.goalBanner.Size = UDim2.fromOffset(banW, banH)
	self.goalBanner.TextScaled = true

	-- Lightning streaks fanning out behind the wordmark.
	local streakW = banW * 0.56
	local streakH = 70 * gk * s
	local streakDefs = {
		{ x = -0.30, y = 0.32, rot = 16, flip = false },
		{ x = 0.30, y = 0.34, rot = -16, flip = true },
		{ x = -0.26, y = 0.66, rot = -11, flip = false },
		{ x = 0.27, y = 0.68, rot = 11, flip = true },
	}
	for i, def in ipairs(streakDefs) do
		local streak = self.goalStreaks[i]
		streak.Size = UDim2.fromOffset(streakW, streakH)
		streak.Position = UDim2.new(
			0.5,
			def.x * banW,
			0,
			banY + def.y * banH
		)
		streak.Rotation = def.rot
		streak.ImageTransparency = 0.12
	end

	-- Navy paw badges flanking the wordmark.
	local pawS = 54 * gk * s
	self.goalPawL.Size = UDim2.fromOffset(pawS, pawS)
	self.goalPawL.Position = UDim2.new(0.5, -(banW * 0.22 + 8 * s + pawS * 0.5), 0, banY + banH * 0.55)
	self.goalPawR.Size = UDim2.fromOffset(pawS, pawS)
	self.goalPawR.Position = UDim2.new(0.5, banW * 0.22 + 8 * s + pawS * 0.5, 0, banY + banH * 0.55)

	-- Countdown capsule ("3s" + clock icon) + caption, clear of the local cat.
	local chipW = 150 * gk * s
	local chipH = 54 * gk * s
	local chipY = banY + banH + 8 * gk * s
	self.resetChip.AnchorPoint = Vector2.new(0.5, 0)
	self.resetChip.Position = UDim2.new(0.5, 0, 0, chipY)
	self.resetChip.Size = UDim2.fromOffset(chipW, chipH)
	local clockS = 34 * gk * s
	self.resetClock.AnchorPoint = Vector2.new(0, 0.5)
	self.resetClock.Position = UDim2.fromOffset(18 * gk * s, chipH * 0.5)
	self.resetClock.Size = UDim2.fromOffset(clockS, clockS)
	self.resetLabel.AnchorPoint = Vector2.new(0, 0.5)
	self.resetLabel.Position = UDim2.fromOffset(58 * gk * s, chipH * 0.5)
	self.resetLabel.Size = UDim2.fromOffset(chipW - 66 * gk * s, chipH * 0.7)
	self.resetLabel.TextSize = 34 * gk * s
	self.resetSub.AnchorPoint = Vector2.new(0.5, 0)
	self.resetSub.Position = UDim2.new(0.5, 0, 0, chipY + chipH + 6 * gk * s)
	self.resetSub.Size = UDim2.fromOffset(math.min(vw - 40, 430 * gk * s), 30 * gk * s)
	self.resetSub.TextSize = 22 * gk * s
	self.resetSub.TextScaled = true

	-- PC hint bar ----
	local hintW = math.clamp(vw * 0.54, 380, 620)
	self.hintBar.Size = UDim2.fromOffset(hintW, 34 * s)
	self.hintBar.Position = UDim2.new(0, 16 + safeLeft, 1, -14 - safeBottom)
	self.hintText.TextSize = 16 * s

	-- Lobby waiting pill ----
	local pillW2 = math.min(vw - 32, 400 * s)
	self.zoneHint.Size = UDim2.fromOffset(pillW2, 46 * s)
	self.zoneHint.Position = UDim2.new(0.5, 0, 0, 10 + safeTop)
	self.zoneHintIcon.Position = UDim2.new(0, 20 * s, 0.5, 0)
	self.zoneHintIcon.Size = UDim2.fromOffset(28 * s, 28 * s)
	self.zoneHintText.TextSize = 21 * s
	self.zoneHintSub.Position = UDim2.new(0.5, 0, 0, 10 + safeTop + 52 * s)
	self.zoneHintSub.Size = UDim2.fromOffset(math.min(vw - 40, 380 * s), 26 * s)
	self.zoneHintSub.TextSize = 17 * s

	-- Toast ----
	self.toast.Size = UDim2.fromOffset(math.min(vw - 40, 460 * s), 46 * s)
	local toastY = 10 + safeTop + barH + 12
	if self.phase == "hall" then
		-- The hall's centred "Select Match Mode" header occupies the top of the
		-- screen; drop transient notices (e.g. "Searching for 2v2...") below it
		-- so they never overlap the header pill.
		local hallPortrait = vw < vh * 0.92
		local dw, dh = if hallPortrait then 720 else 1280, if hallPortrait then 1280 else 720
		local availW = math.max(100, vw - safeLeft - safeRight)
		local availH = math.max(100, vh - safeTop - safeBottom)
		local ms = math.min(availW / dw, availH / dh)
		local offY = safeTop + (availH - dh * ms) * 0.5
		local headerTop = if hallPortrait then 74 else 42
		toastY = math.max(toastY, offY + (headerTop + 76) * ms + 10)
	end
	self.toast.Position = UDim2.new(0.5, 0, 0, toastY)
	self.toastText.TextSize = 20 * s

	-- Queue card ----
	local qw = math.min(vw - 28, 560 * s)
	local qh = 148 * s
	self.queueCard.Size = UDim2.fromOffset(qw, qh)
	self.queueCard.Position = UDim2.new(0.5, 0, 1, -72 * s - safeBottom)
	self.queueTitle.Position = UDim2.fromOffset(24 * s, 12 * s)
	self.queueTitle.Size = UDim2.fromOffset(qw - 210 * s, 36 * s)
	self.queueTitle.TextSize = 30 * s
	self.queueStatus.Position = UDim2.fromOffset(24 * s, 56 * s)
	self.queueStatus.Size = UDim2.fromOffset(qw - 210 * s, 24 * s)
	self.queueStatus.TextSize = 19 * s
	self.queueSub.Position = UDim2.fromOffset(24 * s, 88 * s)
	self.queueSub.Size = UDim2.fromOffset(qw - 210 * s, 36 * s)
	self.queueSub.TextSize = 14 * s
	self.queueSub.TextWrapped = true
	self.queueLeaveButton.Size = UDim2.fromOffset(166 * s, 50 * s)
	self.queueLeaveButton.Position = UDim2.new(1, -20 * s, 0.5, 0)
	self.queueLeaveButton.TextSize = 18 * s

	-- Joystick default position (lower-left, safe area aware) ----
	local joySize = 150 * s
	self.joystick.Size = UDim2.fromOffset(joySize, joySize)
	self.joystickScale = s
	self.joystickDefault = Vector2.new(
		safeLeft + 30 * s + joySize * 0.5,
		vh - safeBottom - 30 * s - joySize * 0.5
	)
	if self.joystickTouchActive ~= true then
		self.joystick.Position = UDim2.fromOffset(self.joystickDefault.X, self.joystickDefault.Y)
	end

	-- Action buttons: Pass left, bigger Kick right (Reference §15 preview) ----
	local passSize = 106 * s
	local kickSize = 134 * s
	local margin = 22 * s
	local kickX = vw - safeRight - margin - kickSize * 0.5
	local kickY = vh - safeBottom - margin - kickSize * 0.5
	local passX = kickX - kickSize * 0.5 - 14 * s - passSize * 0.5
	local passY = vh - safeBottom - margin - passSize * 0.5
	self.passButton.Size = UDim2.fromOffset(passSize, passSize)
	self.passButton.Position = UDim2.fromOffset(passX, passY)
	self.kickButton.Size = UDim2.fromOffset(kickSize, kickSize)
	self.kickButton.Position = UDim2.fromOffset(kickX, kickY)
	self.passCenter = Vector2.new(passX, passY)
	self.kickCenter = Vector2.new(kickX, kickY)
	self.passRadius = passSize * 0.5
	self.kickRadius = kickSize * 0.5

	-- Result panel (navy card, team faces + score, Replay + Back to Lobby) ----
	local stacked = vw < 560
	local rw = math.min(vw - 28, 680 * s)
	local rh = math.min(vh - 40, (if stacked then 500 else 440) * s)
	self.resultPanel.Size = UDim2.fromOffset(rw, rh)
	self.resultTitle.Position = UDim2.new(0.5, 0, 0, 20 * s)
	self.resultTitle.Size = UDim2.fromOffset(rw - 48 * s, 58 * s)
	self.resultTitle.TextSize = 50 * s
	local faceS = 100 * s
	self.resultBlueFace.Size = UDim2.fromOffset(faceS, faceS)
	self.resultBlueFace.Position = UDim2.fromOffset(44 * s, 96 * s)
	self.resultRedFace.Size = UDim2.fromOffset(faceS, faceS)
	self.resultRedFace.AnchorPoint = Vector2.new(1, 0)
	self.resultRedFace.Position = UDim2.new(1, -44 * s, 0, 96 * s)
	local scW = 150 * s
	self.resultBlueScore.Size = UDim2.fromOffset(scW, 96 * s)
	self.resultBlueScore.Position = UDim2.fromOffset(44 * s + faceS + 6 * s, 98 * s)
	self.resultBlueScore.TextSize = 70 * s
	self.resultRedScore.Size = UDim2.fromOffset(scW, 96 * s)
	self.resultRedScore.AnchorPoint = Vector2.new(1, 0)
	self.resultRedScore.Position = UDim2.new(1, -(44 * s + faceS + 6 * s), 0, 98 * s)
	self.resultRedScore.TextSize = 70 * s
	self.resultReason.Position = UDim2.new(0.5, 0, 0, 204 * s)
	self.resultReason.Size = UDim2.fromOffset(rw - 80 * s, 30 * s)
	self.resultReason.TextSize = 22 * s
	self.resultCountdown.Position = UDim2.new(0.5, 0, 0, 238 * s)
	self.resultCountdown.Size = UDim2.fromOffset(rw - 90 * s, 26 * s)
	self.resultCountdown.TextSize = 18 * s
	if stacked then
		local bw = rw - 100 * s
		local bh = 58 * s
		self.replayButton.Size = UDim2.fromOffset(bw, bh)
		self.replayButton.Position = UDim2.new(0.5, 0, 1, -88 * s)
		self.replayButton.TextSize = 29 * s
		self.resultButton.Size = UDim2.fromOffset(bw, bh)
		self.resultButton.Position = UDim2.new(0.5, 0, 1, -22 * s)
		self.resultButton.TextSize = 26 * s
	else
		local gap = 16 * s
		local bw = (rw - 96 * s - gap) * 0.5
		local bh = 62 * s
		self.replayButton.AnchorPoint = Vector2.new(0.5, 1)
		self.replayButton.Size = UDim2.fromOffset(bw, bh)
		self.replayButton.Position = UDim2.new(0.5, -(gap * 0.5 + bw * 0.5), 1, -26 * s)
		self.replayButton.TextSize = 30 * s
		self.resultButton.Size = UDim2.fromOffset(bw, bh)
		self.resultButton.Position = UDim2.new(0.5, gap * 0.5 + bw * 0.5, 1, -26 * s)
		self.resultButton.TextSize = 27 * s
	end
end

-- ------------------------------------------------------------- zone/state ---

function Hud:setZone(phase: string)
	self.phase = phase
	if self.destroyed then
		return
	end
	self.matchGroup.Visible = phase == "match"
	local showHint = phase == "lobby"
	self.zoneHint.Visible = showHint
	self.zoneHintSub.Visible = showHint
	if phase == "lobby" then
		local n = math.clamp(self.lobbyCount or 1, 1, 10)
		self.zoneHintText.Text = string.format("Waiting for players...  %d / 10", n)
	end
	if phase ~= "match" then
		self.announceLabel.Visible = false
		self.goalGroup.Visible = false
		self.goalShownTeam = nil
		self.resultOverlay.Visible = false
		self.resultShownAt = nil
		self.passButton.Visible = false
		self.kickButton.Visible = false
		self.hintBar.Visible = false
	end
	if phase ~= "match" and phase ~= "lobby" and phase ~= "hall" then
		self.joystick.Visible = false
	end
	if phase == "hall" then
		self.zoneHint.Visible = false
		self.zoneHintSub.Visible = false
	end
	self:refreshVisibility()
	self:relayout()
end

-- Lobby pill count: everyone currently in the plaza (local player included).
function Hud:setLobbyCount(n: number)
	self.lobbyCount = math.clamp(n or 1, 1, 10)
	if self.phase == "lobby" and self.zoneHintText then
		self.zoneHintText.Text = string.format("Waiting for players...  %d / 10", self.lobbyCount)
	end
end

function Hud:refreshVisibility()
	if self.destroyed then
		return
	end
	local inMovableZone = self.phase == "lobby" or self.phase == "hall" or self.phase == "match"
	local showTouch = self.touchMode and inMovableZone and self.resultOverlay.Visible ~= true
	self.joystick.Visible = showTouch
	local inMatch = self.phase == "match"
	self.passButton.Visible = inMatch and self.resultOverlay.Visible ~= true
	self.kickButton.Visible = inMatch and self.resultOverlay.Visible ~= true
	self.hintBar.Visible = (not self.touchMode) and inMovableZone and self.zoneHint.Visible ~= true and self.resultOverlay.Visible ~= true
	-- PC hint bar shows in lobby/hall/match on desktop; keep the action key
	-- text only where it applies.
	if self.phase == "lobby" or self.phase == "hall" then
		self.hintText.Text = "WASD / arrows move  ·  Right-drag camera"
	elseif self.phase == "match" then
		self.hintText.Text = "WASD move  ·  Space Pass  ·  E Kick  ·  Right-drag camera"
	end
end

function Hud:setTouchVisible(touchMode: boolean)
	self.touchMode = touchMode
	local function setCaption(btn: Instance, text: string)
		local cap = btn:FindFirstChild("Caption")
		if cap and cap:IsA("TextLabel") then
			cap.Text = text
		end
	end
	setCaption(self.passButton, if touchMode then "" else "SPACE")
	setCaption(self.kickButton, if touchMode then "" else "E")
	self:relayout()
	self:refreshVisibility()
end

-- -------------------------------------------------------------- snapshot ---

function Hud:setSnapshot(payload: any)
	if self.destroyed or type(payload) ~= "table" then
		return
	end
	self.matchPayload = payload
	local snap = payload.snapshot
	if not snap then
		return
	end
	local scores = snap.scores or { Blue = 0, Red = 0 }
	self.blueScore.Text = tostring(scores.Blue or 0)
	self.redScore.Text = tostring(scores.Red or 0)
	self.modeLabel.Text = string.format("%dv%d", payload.mode or 1, payload.mode or 1)
	local clock = math.max(0, math.ceil((snap.clock or 0) - 0.0001))
	local mm = math.floor(clock / 60)
	local ss = clock % 60
	self.timerLabel.Text = string.format("%02d:%02d", mm, ss)
	if snap.phase == "GoalCelebration" or snap.phase == "KickoffReset" then
		self.timerLabel.TextColor3 = GOLD
	elseif snap.phase == "Countdown" then
		self.timerLabel.TextColor3 = CYAN
	else
		self.timerLabel.TextColor3 = WHITE
	end

	local ball = snap.ball
	local ballTeam = if ball then ball.team else nil
	self.bluePip.Visible = ballTeam == "Blue"
	self.redPip.Visible = ballTeam == "Red"

	-- Countdown / phase announcements (unless a flash override is active).
	local now = os.clock()
	if now >= self.announceUntil then
		if payload.result then
			self.announceLabel.Visible = false
		elseif snap.phase == "Countdown" then
			local n = math.max(1, math.ceil((snap.phaseRemaining or 0) - 0.001))
			self.announceLabel.Visible = true
			self.announceLabel.Text = tostring(n)
			self.announceLabel.TextColor3 = GOLD
		else
			self.announceLabel.Visible = false
		end
	end

	self:updateGoalReset(snap, payload.result ~= nil)

	if payload.result then
		self:showResult(payload.result)
		local elapsed = os.clock() - (self.resultShownAt or os.clock())
		local remain = math.max(0, math.ceil(self.resultSeconds - elapsed))
		self.resultCountdown.Text = string.format("Replay or return to lobby  ·  auto in %ds", remain)
	end
end

-- Goal celebration / kickoff reset overlay driven by the server snapshot.
function Hud:updateGoalReset(snap: any, hasResult: boolean)
	if self.destroyed or not self.goalGroup then
		return
	end
	local gr = snap.goalReset
	local celebrating = snap.phase == "GoalCelebration" and gr ~= nil and gr.celebrating == true
	local resetting = snap.phase == "KickoffReset" and gr ~= nil and gr.active == true
	if hasResult or (not celebrating and not resetting) then
		if self.goalGroup.Visible then
			self.goalGroup.Visible = false
		end
		self.goalShownTeam = nil
		return
	end
	self.goalGroup.Visible = true
	local scorer = (gr and gr.scorer) or snap.lastScorer
	if self.goalShownTeam ~= scorer then
		self.goalShownTeam = scorer
		local teamName = if scorer == "Red" then "Red" else "Blue"
		self.goalSub.Text = teamName .. " Scored!"
	end
	-- The wordmark, toast and flanking paw badges belong to both phases;
	-- the countdown capsule and caption belong to KickoffReset.
	self.goalBanner.Visible = true
	self.goalToast.Visible = true
	self.goalPawL.Visible = true
	self.goalPawR.Visible = true
	for _, streak in ipairs(self.goalStreaks) do
		streak.Visible = true
	end
	self.resetChip.Visible = resetting
	self.resetLabel.Visible = resetting
	self.resetClock.Visible = resetting
	self.resetSub.Visible = resetting
	if resetting then
		local n = math.max(1, math.ceil((gr.remaining or 0) - 0.001))
		self.resetLabel.Text = tostring(n) .. "s"
	end
	self.goalPulse = (self.goalPulse or 0) + 1
end

function Hud:flashAnnounce(text: string, color: Color3, seconds: number?)
	self.announceLabel.Visible = true
	self.announceLabel.Text = text
	self.announceLabel.TextColor3 = color
	self.announceUntil = os.clock() + (seconds or 1.1)
end

-- ---------------------------------------------------------------- result ---

function Hud:showResult(result: any)
	if self.destroyed then
		return
	end
	local winner = result.winner or "Draw"
	if self.resultOverlay.Visible ~= true then
		self.resultShownAt = os.clock()
		self.resultSeconds = result.resultSeconds or Config.Matchmaking.ResultSeconds
	end
	self.resultOverlay.Visible = true
	self.announceLabel.Visible = false
	self.goalGroup.Visible = false
	if winner == "Blue" then
		self.resultTitle.Text = "BLUE TEAM WINS!"
		self.resultTitle.TextColor3 = Color3.fromRGB(150, 204, 255)
	elseif winner == "Red" then
		self.resultTitle.Text = "RED TEAM WINS!"
		self.resultTitle.TextColor3 = Color3.fromRGB(255, 160, 150)
	else
		self.resultTitle.Text = "DRAW!"
		self.resultTitle.TextColor3 = GOLD
	end
	self.resultBlueScore.Text = tostring(result.blue or 0)
	self.resultRedScore.Text = tostring(result.red or 0)
	local reason = "Full time"
	if result.reason == "score_limit" then
		reason = string.format("First to %d goals", Config.Match.ScoreLimit)
	elseif result.reason == "time" then
		reason = "Time up - full time"
	end
	self.resultReason.Text = string.format("%dv%d  -  %s", result.mode or 1, result.mode or 1, reason)
	self:refreshVisibility()
	self:relayout()
end

function Hud:hideResult()
	self.resultOverlay.Visible = false
	self.resultShownAt = nil
	self:refreshVisibility()
end

-- ----------------------------------------------------------------- queue ---

function Hud:setQueue(queuedMode: number?, queues: any)
	if self.destroyed then
		return
	end
	-- The Matchmaking Hall draws queue state on its own cards and button.
	if not queuedMode or self.phase == "hall" then
		self.queueCard.Visible = false
		self:refreshVisibility()
		return
	end
	self.queueCard.Visible = true
	self.queueLeaveButton.Visible = true
	local info = queues and queues[queuedMode]
	local dots = string.rep(".", (math.floor(os.clock() * 2) % 3) + 1)
	self.queueTitle.Text = string.format("SEARCHING FOR %dv%d%s", queuedMode, queuedMode, dots)
	local mode = queuedMode
	if info then
		if info.status == "stadium_busy" then
			self.queueStatus.Text = string.format("Stadium busy — your %dv%d match is next!", mode, mode)
			self.queueSub.Text = "Your queue is full and ready. The match starts as soon as the current one ends."
		elseif info.status == "ready" then
			self.queueStatus.Text = "Queue full — starting your match!"
			self.queueSub.Text = "Get ready!"
		else
			if info.secondsToBotFill ~= nil then
				self.queueStatus.Text = string.format(
					"Players %d / %d  ·  bots fill in %ds",
					info.real,
					info.capacity,
					math.ceil(info.secondsToBotFill)
				)
				self.queueSub.Text = string.format(
					"Need %d more player(s), or bots will join after %ds and play as [BOT].",
					math.max(0, info.capacity - info.total),
					Config.Matchmaking.BotFillDelaySeconds
				)
			else
				self.queueStatus.Text = string.format("Players %d / %d  ·  waiting for players", info.real, info.capacity)
				self.queueSub.Text = "Invite friends or wait — bots fill empty slots when available."
			end
			if info.bots and info.bots > 0 then
				self.queueStatus.Text = string.format("Players %d / %d  ·  %d bot(s) ready", info.real, info.capacity, info.bots)
			end
		end
	else
		self.queueStatus.Text = "Waiting in queue..."
		self.queueSub.Text = "Bots fill empty slots and are labelled [BOT]."
	end
end

-- ----------------------------------------------------------------- toast ---

function Hud:showToast(text: string, seconds: number?)
	self.toastToken += 1
	local token = self.toastToken
	self.toastText.Text = text
	self.toast.Visible = true
	task.delay(seconds or 2.6, function()
		if not self.destroyed and self.toastToken == token then
			self.toast.Visible = false
		end
	end)
end

-- ------------------------------------------------------------- joystick ----

function Hud:showJoystickAt(pos: Vector2)
	self.joystickTouchActive = true
	self.joystick.Position = UDim2.fromOffset(pos.X, pos.Y)
	self.joystickKnob.Position = UDim2.fromScale(0.5, 0.5)
end

function Hud:updateJoystick(nx: number, ny: number)
	local reach = (self.joystick.Size.X.Offset * 0.34)
	self.joystickKnob.Position = UDim2.new(0.5, nx * reach, 0.5, ny * reach)
end

function Hud:resetJoystick()
	self.joystickTouchActive = false
	self.joystick.Position = UDim2.fromOffset(self.joystickDefault.X, self.joystickDefault.Y)
	self.joystickKnob.Position = UDim2.fromScale(0.5, 0.5)
end

function Hud:isPointOnActionButton(pos: Vector2): boolean
	if self.passButton.Visible and self.passCenter then
		if (pos - self.passCenter).Magnitude <= self.passRadius + 14 then
			return true
		end
	end
	if self.kickButton.Visible and self.kickCenter then
		if (pos - self.kickCenter).Magnitude <= self.kickRadius + 14 then
			return true
		end
	end
	return false
end

function Hud:destroy()
	if self.destroyed then
		return
	end
	self.destroyed = true
	if self._viewportConn then
		self._viewportConn:Disconnect()
	end
	self.gui:Destroy()
	if self.toastGui then
		self.toastGui:Destroy()
	end
end

return Hud
