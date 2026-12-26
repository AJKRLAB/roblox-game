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

-- Circular glossy action button with a text label and a small key caption.
local function makeActionButton(parent: Instance, text: string, caption: string, c1: Color3, c2: Color3, c3: Color3): TextButton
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
	addStroke(btn, Color3.fromRGB(8, 18, 52), 4)
	local gloss = new("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.12, 0.07),
		Size = UDim2.fromScale(0.76, 0.3),
	}, btn)
	addCorner(gloss, 999)
	local label = new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0.1),
		Size = UDim2.fromScale(1, 0.62),
		Font = Theme.Fonts.Display,
		Text = text,
		TextColor3 = WHITE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
	}, btn)
	addStroke(label, Color3.fromRGB(8, 22, 60), 3)
	local cap = new("TextLabel", {
		Name = "Caption",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0.68),
		Size = UDim2.fromScale(1, 0.24),
		Font = Theme.Fonts.Bold,
		Text = caption,
		TextColor3 = Color3.fromRGB(236, 242, 255),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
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

	self.topBar = new("Frame", {
		Name = "Scoreboard",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = NAVY,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
	}, self.matchGroup)
	addCorner(self.topBar, 26)
	addStroke(self.topBar, Color3.fromRGB(255, 232, 168), 3)
	local topGrad = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 42, 92)),
			ColorSequenceKeypoint.new(0.5, NAVY),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(22, 42, 92)),
		}),
		Rotation = 90,
	}, self.topBar)
	topGrad.Transparency = NumberSequence.new(0.05)

	self.blueFace = SpriteFactory.newImageLabel({ kind = "icon", key = "cat_face_blue", name = "BlueFace", parent = self.topBar, fallbackColor = BLUE })
	self.blueFace.ScaleType = Enum.ScaleType.Fit
	self.blueScore = new("TextLabel", {
		Name = "BlueScore",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "0",
		TextColor3 = WHITE,
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.2,
	}, self.topBar)
	self.midGroup = new("Frame", { Name = "Mid", BackgroundTransparency = 1 }, self.topBar)
	self.modeLabel = new("TextLabel", {
		Name = "Mode",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "3v3",
		TextColor3 = GOLD,
	}, self.midGroup)
	self.timerLabel = new("TextLabel", {
		Name = "Timer",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "2:00",
		TextColor3 = WHITE,
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.2,
	}, self.midGroup)
	self.redScore = new("TextLabel", {
		Name = "RedScore",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "0",
		TextColor3 = WHITE,
		TextStrokeColor3 = Color3.fromRGB(8, 20, 60),
		TextStrokeTransparency = 0.2,
	}, self.topBar)
	self.redFace = SpriteFactory.newImageLabel({ kind = "icon", key = "cat_face_red", name = "RedFace", parent = self.topBar, fallbackColor = RED })
	self.redFace.ScaleType = Enum.ScaleType.Fit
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
	self.goalBanner = new("TextLabel", {
		Name = "GoalBanner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "GOAL!",
		TextColor3 = BLUE_LIGHT,
		TextStrokeColor3 = Color3.fromRGB(8, 18, 48),
		TextStrokeTransparency = 0,
		Rotation = -3,
		ZIndex = 7,
	}, self.goalGroup)
	addStroke(self.goalBanner, Color3.fromRGB(8, 18, 48), 8)
	self.goalSub = new("TextLabel", {
		Name = "GoalSub",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "BLUE SCORED!",
		TextColor3 = CREAM,
		TextStrokeColor3 = Color3.fromRGB(8, 18, 48),
		TextStrokeTransparency = 0,
		ZIndex = 7,
	}, self.goalGroup)
	addStroke(self.goalSub, Color3.fromRGB(8, 18, 48), 3)
	self.resetLabel = new("TextLabel", {
		Name = "ResetCountdown",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "3s",
		TextColor3 = CYAN,
		TextStrokeColor3 = Color3.fromRGB(8, 18, 48),
		TextStrokeTransparency = 0,
		ZIndex = 7,
	}, self.goalGroup)
	addStroke(self.resetLabel, Color3.fromRGB(8, 18, 48), 6)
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

	self.zoneHint = new("Frame", {
		Name = "ZoneHint",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = NAVY,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Visible = false,
	}, self.root)
	addCorner(self.zoneHint, 22)
	addStroke(self.zoneHint, CYAN, 2, 0.2)
	self.zoneHintText = new("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = Theme.Fonts.Bold,
		Text = "",
		TextColor3 = CREAM,
		TextScaled = true,
	}, self.zoneHint)

	-- ---------------------------------------------------------- toast -------
	self.toast = new("Frame", {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(14, 28, 62),
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 8,
	}, self.root)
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
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
	}, self.root)
	addCorner(self.joystick, 999)
	self.joystickRing = new("Frame", {
		Name = "Ring",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.94),
		BackgroundTransparency = 1,
	}, self.joystick)
	addCorner(self.joystickRing, 999)
	addStroke(self.joystickRing, Color3.fromRGB(255, 255, 255), 3, 0.35)
	self.joystickKnob = new("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.44, 0.44),
		BackgroundColor3 = Color3.fromRGB(96, 176, 255),
		BorderSizePixel = 0,
	}, self.joystick)
	addCorner(self.joystickKnob, 999)
	addStroke(self.joystickKnob, WHITE, 3, 0.15)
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
	self.passButton = makeActionButton(self.root, "PASS", "SPACE", BLUE_LIGHT, BLUE, Color3.fromRGB(18, 62, 176))
	self.passButton.Visible = false
	self.kickButton = makeActionButton(self.root, "KICK", "E", Color3.fromRGB(255, 168, 110), Color3.fromRGB(238, 80, 84), Color3.fromRGB(172, 32, 56))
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

	-- Scoreboard ----
	local barW = math.clamp(vw * 0.56, 380 * s, 720)
	if portrait then
		barW = math.min(vw - 24, 600)
	end
	local barH = 78 * s
	self.topBar.Size = UDim2.fromOffset(barW, barH)
	self.topBar.Position = UDim2.new(0.5, 0, 0, 10 + safeTop)
	local face = 64 * s
	self.blueFace.Size = UDim2.fromOffset(face, face)
	self.blueFace.Position = UDim2.fromOffset(10 * s, (barH - face) * 0.5)
	self.redFace.Size = UDim2.fromOffset(face, face)
	self.redFace.AnchorPoint = Vector2.new(1, 0)
	self.redFace.Position = UDim2.new(1, -10 * s, 0, (barH - face) * 0.5)
	local scoreW = 78 * s
	self.blueScore.Size = UDim2.fromOffset(scoreW, barH)
	self.blueScore.Position = UDim2.fromOffset(10 * s + face, 0)
	self.blueScore.TextSize = 50 * s
	self.redScore.Size = UDim2.fromOffset(scoreW, barH)
	self.redScore.AnchorPoint = Vector2.new(1, 0)
	self.redScore.Position = UDim2.new(1, -(10 * s + face), 0, 0)
	self.redScore.TextSize = 50 * s
	local pipW = 34 * s
	self.bluePip.Size = UDim2.fromOffset(pipW, pipW * 0.85)
	self.bluePip.AnchorPoint = Vector2.new(1, 0.5)
	self.bluePip.Position = UDim2.new(0, 10 * s + face + scoreW + 4 * s + pipW, 0.5, 0)
	self.bluePip.Visible = false
	self.redPip.Size = UDim2.fromOffset(pipW, pipW * 0.85)
	self.redPip.AnchorPoint = Vector2.new(0, 0.5)
	self.redPip.Position = UDim2.new(1, -(10 * s + face + scoreW + 4 * s + pipW), 0.5, 0)
	self.redPip.Visible = false
	local midW = barW - (10 * s + face + scoreW + pipW) * 2 - 12 * s
	self.midGroup.AnchorPoint = Vector2.new(0.5, 0)
	self.midGroup.Position = UDim2.new(0.5, 0, 0, 0)
	self.midGroup.Size = UDim2.fromOffset(math.max(60, midW), barH)
	self.modeLabel.Position = UDim2.fromOffset(0, 8 * s)
	self.modeLabel.Size = UDim2.fromOffset(self.midGroup.Size.X.Offset, 22 * s)
	self.modeLabel.TextSize = 18 * s
	self.timerLabel.Position = UDim2.fromOffset(0, 28 * s)
	self.timerLabel.Size = UDim2.fromOffset(self.midGroup.Size.X.Offset, barH - 34 * s)
	self.timerLabel.TextSize = 42 * s

	-- Announce ----
	self.announceLabel.Position = UDim2.new(0.5, 0, 0.36, 0)
	self.announceLabel.Size = UDim2.fromOffset(math.min(vw - 40, 560 * s), 130 * s)
	self.announceLabel.TextSize = 104 * s

	-- Goal celebration / kickoff reset overlay (below the scoreboard) ----
	self.goalGroup.Size = UDim2.fromOffset(vw, vh)
	local gh = 10 + safeTop + barH
	self.goalBanner.Position = UDim2.new(0.5, 0, 0, gh + 44 * s)
	self.goalBanner.Size = UDim2.fromOffset(math.min(vw - 40, 460 * s), 86 * s)
	self.goalBanner.TextSize = 76 * s
	self.goalSub.Position = UDim2.new(0.5, 0, 0, gh + 92 * s)
	self.goalSub.Size = UDim2.fromOffset(math.min(vw - 40, 320 * s), 28 * s)
	self.goalSub.TextSize = 23 * s
	self.resetLabel.Position = UDim2.new(0.5, 0, 0, gh + 142 * s)
	self.resetLabel.Size = UDim2.fromOffset(180 * s, 54 * s)
	self.resetLabel.TextSize = 44 * s
	self.resetSub.Position = UDim2.new(0.5, 0, 0, gh + 176 * s)
	self.resetSub.Size = UDim2.fromOffset(math.min(vw - 40, 340 * s), 26 * s)
	self.resetSub.TextSize = 18 * s

	-- PC hint bar ----
	local hintW = math.clamp(vw * 0.54, 380, 620)
	self.hintBar.Size = UDim2.fromOffset(hintW, 34 * s)
	self.hintBar.Position = UDim2.new(0, 16 + safeLeft, 1, -14 - safeBottom)
	self.hintText.TextSize = 16 * s

	-- Zone hint ----
	self.zoneHint.Size = UDim2.fromOffset(math.min(vw - 32, 640 * s), 46 * s)
	self.zoneHint.Position = UDim2.new(0.5, 0, 1, -18 - safeBottom)
	self.zoneHintText.TextSize = 21 * s

	-- Toast ----
	self.toast.Size = UDim2.fromOffset(math.min(vw - 40, 460 * s), 46 * s)
	self.toast.Position = UDim2.new(0.5, 0, 0, 10 + safeTop + barH + 12)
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

	-- Action buttons ----
	local passSize = 108 * s
	local kickSize = 136 * s
	local margin = 24 * s
	local passX = vw - safeRight - margin - passSize * 0.5
	local passY = vh - safeBottom - margin - passSize * 0.5
	local kickX = passX - passSize * 0.5 - 10 * s - kickSize * 0.5
	local kickY = vh - safeBottom - margin - kickSize * 0.5
	self.passButton.Size = UDim2.fromOffset(passSize, passSize)
	self.passButton.Position = UDim2.fromOffset(passX, passY)
	self.kickButton.Size = UDim2.fromOffset(kickSize, kickSize)
	self.kickButton.Position = UDim2.fromOffset(kickX, kickY)
	self.passCenter = Vector2.new(passX, passY)
	self.kickCenter = Vector2.new(kickX, kickY)
	self.passRadius = passSize * 0.5
	self.kickRadius = kickSize * 0.5

	-- Result panel ----
	local rw = math.min(vw - 32, 640 * s)
	local rh = math.min(vh - 48, 400 * s)
	self.resultPanel.Size = UDim2.fromOffset(rw, rh)
	self.resultTitle.Position = UDim2.new(0.5, 0, 0, 22 * s)
	self.resultTitle.Size = UDim2.fromOffset(rw - 48 * s, 62 * s)
	self.resultTitle.TextSize = 54 * s
	local faceS = 110 * s
	self.resultBlueFace.Size = UDim2.fromOffset(faceS, faceS)
	self.resultBlueFace.Position = UDim2.fromOffset(48 * s, 100 * s)
	self.resultRedFace.Size = UDim2.fromOffset(faceS, faceS)
	self.resultRedFace.AnchorPoint = Vector2.new(1, 0)
	self.resultRedFace.Position = UDim2.new(1, -48 * s, 0, 100 * s)
	local scW = 150 * s
	self.resultBlueScore.Size = UDim2.fromOffset(scW, 100 * s)
	self.resultBlueScore.Position = UDim2.fromOffset(150 * s, 104 * s)
	self.resultBlueScore.TextSize = 74 * s
	self.resultRedScore.Size = UDim2.fromOffset(scW, 100 * s)
	self.resultRedScore.AnchorPoint = Vector2.new(1, 0)
	self.resultRedScore.Position = UDim2.new(1, -150 * s, 0, 104 * s)
	self.resultRedScore.TextSize = 74 * s
	self.resultReason.Position = UDim2.new(0.5, 0, 0, 214 * s)
	self.resultReason.Size = UDim2.fromOffset(rw - 100 * s, 30 * s)
	self.resultReason.TextSize = 22 * s
	self.resultCountdown.Position = UDim2.new(0.5, 0, 0, 250 * s)
	self.resultCountdown.Size = UDim2.fromOffset(rw - 140 * s, 26 * s)
	self.resultCountdown.TextSize = 18 * s
	self.resultButton.Size = UDim2.fromOffset(math.min(rw - 140 * s, 320 * s), 58 * s)
	self.resultButton.Position = UDim2.new(0.5, 0, 1, -24 * s)
	self.resultButton.TextSize = 28 * s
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
	if phase == "lobby" then
		self.zoneHintText.Text = "Walk into the glowing PLAY portal to enter the Matchmaking Hall"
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
	end
	self:refreshVisibility()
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
	self.timerLabel.Text = string.format("%d:%02d", mm, ss)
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
		self.resultCountdown.Text = string.format("Returning to the Victory Plaza in %d...", remain)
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
		local isRed = scorer == "Red"
		self.goalBanner.TextColor3 = if isRed then RED_LIGHT else BLUE_LIGHT
		self.goalSub.Text = if isRed then "RED SCORED!" else "BLUE SCORED!"
	end
	self.resetLabel.Visible = resetting
	self.resetSub.Visible = resetting
	if resetting then
		local n = math.max(1, math.ceil((gr.remaining or 0) - 0.001))
		self.resetLabel.Text = tostring(n) .. "s"
	end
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
		reason = "Time up — full time"
	end
	self.resultReason.Text = string.format("%dv%d  ·  %s", result.mode or 1, result.mode or 1, reason)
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
	if not queuedMode then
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
end

return Hud
