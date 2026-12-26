-- BALL HUNT — main menu overlay (Reference B style).
-- Shown over the 3D lobby plaza framed by the menu camera. Contains the stacked
-- BALL HUNT logo with rugby ball, tagline, big Blue/Red pixel cats and the
-- Play / Settings / Profile buttons, plus session-only Settings and Profile
-- panels. All artwork comes from the generated SpriteData icons/sprites.
--
-- Responsive: landscape uses the side-by-side Reference B layout (1280x720
-- design canvas); portrait reflows into a stacked 720x1280 design canvas.
-- Safe areas: GuiService insets are read on relayout (notch/status bar).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local Theme = require(Shared.Theme)
local SpriteFactory = require(script.Parent.SpriteKit.SpriteFactory)

local MenuGui = {}
MenuGui.__index = MenuGui

local NAVY = Color3.fromRGB(10, 22, 50)
local NAVY_SOFT = Color3.fromRGB(16, 34, 72)
local WHITE = Color3.fromRGB(255, 252, 243)
local CREAM = Color3.fromRGB(255, 240, 208)
local GOLD = Color3.fromRGB(255, 201, 64)
local BLUE_BTN = Color3.fromRGB(38, 108, 240)
local BLUE_BTN_LIGHT = Color3.fromRGB(84, 160, 255)
local BLUE_BTN_DARK = Color3.fromRGB(18, 62, 176)

local function new(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		inst[k] = v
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

-- Blue glossy rounded button like Reference B's right-hand column.
local function makeButton(parent: Instance, text: string, iconName: string): TextButton
	local btn = new("TextButton", {
		Name = "Btn_" .. text,
		BackgroundColor3 = BLUE_BTN,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 26) }, btn)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, BLUE_BTN_LIGHT),
			ColorSequenceKeypoint.new(0.45, BLUE_BTN),
			ColorSequenceKeypoint.new(1, BLUE_BTN_DARK),
		}),
		Rotation = 90,
	}, btn)
	addStroke(btn, Color3.fromRGB(8, 26, 84), 4)
	-- Soft highlight band near the top of the button.
	local gloss = new("Frame", {
		Name = "Gloss",
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.04, 0.08),
		Size = UDim2.fromScale(0.92, 0.3),
	}, btn)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, gloss)

	local icon = SpriteFactory.newImageLabel({
		kind = "icon",
		key = iconName,
		name = "Icon",
		parent = btn,
		fallbackColor = Color3.fromRGB(255, 255, 255),
		fallbackText = string.sub(text, 1, 1),
	})
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 26, 0.5, 0)
	icon.Size = UDim2.fromOffset(54, 54)
	icon.ScaleType = Enum.ScaleType.Fit

	local label = new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 100, 0.5, 0),
		Size = UDim2.new(1, -120, 1, 0),
		Font = Theme.Fonts.Display,
		Text = text,
		TextColor3 = WHITE,
		TextScaled = false,
		TextSize = 44,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, btn)
	addStroke(label, Color3.fromRGB(8, 24, 70), 3.5)

	return btn
end

function MenuGui.new(player: Player, callbacks: { [string]: any }?)
	local self = setmetatable({}, MenuGui)
	self.player = player
	self.callbacks = callbacks or {}
	self.destroyed = false
	self.visible = false
	self.panel = nil
	self.settings = { sound = true, cameraSensitivity = 2 }
	self.stats = { matches = 0, wins = 0, losses = 0, goals = 0, name = player.DisplayName }

	self.gui = new("ScreenGui", {
		Name = "BallHuntMenu",
		IgnoreGuiInset = false,
		ResetOnSpawn = false,
		DisplayOrder = 20,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))

	-- Translucent gradient wash so the logo stays readable over the 3D plaza.
	self.wash = new("Frame", {
		Name = "Wash",
		BackgroundColor3 = Color3.fromRGB(12, 24, 60),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
	}, self.gui)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 26, 62)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(18, 36, 84)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 20, 46)),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(0.55, 0.5),
			NumberSequenceKeypoint.new(1, 0.72),
		}),
		Rotation = 20,
	}, self.wash)

	-- Design-space root: 1280x720 landscape or 720x1280 portrait, centred.
	self.root = new("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1280, 720),
	}, self.gui)
	self.rootScale = new("UIScale", { Scale = 1 }, self.root)

	-- ------------------------------------------------------------ logo box --
	self.logoBox = new("Frame", {
		Name = "LogoBox",
		BackgroundTransparency = 1,
	}, self.root)

	local logoBall = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "ball",
		name = "LogoBall",
		parent = self.logoBox,
		fallbackColor = Color3.fromRGB(255, 232, 198),
		fallbackText = "o",
	})
	logoBall.AnchorPoint = Vector2.new(0.5, 0.5)
	logoBall.Position = UDim2.fromOffset(474, 122)
	logoBall.Size = UDim2.fromOffset(128, 108)
	logoBall.Rotation = -14
	logoBall.ScaleType = Enum.ScaleType.Fit
	self.logoBall = logoBall

	local sparkle = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "sparkle",
		name = "Sparkle",
		parent = self.logoBox,
		fallbackColor = GOLD,
		fallbackText = "+",
	})
	sparkle.Position = UDim2.fromOffset(514, 52)
	sparkle.Size = UDim2.fromOffset(42, 42)
	sparkle.ScaleType = Enum.ScaleType.Fit

	local sparkle2 = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "sparkle",
		name = "Sparkle2",
		parent = self.logoBox,
		fallbackColor = GOLD,
		fallbackText = "+",
	})
	sparkle2.Position = UDim2.fromOffset(58, 34)
	sparkle2.Size = UDim2.fromOffset(30, 30)
	sparkle2.ScaleType = Enum.ScaleType.Fit

	local ballText = new("TextLabel", {
		Name = "BallWord",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(18, 8),
		Size = UDim2.fromOffset(330, 126),
		Font = Theme.Fonts.Display,
		Text = "BALL",
		TextColor3 = WHITE,
		TextSize = 122,
		TextScaled = false,
		Rotation = -4,
	}, self.logoBox)
	addStroke(ballText, NAVY, 10)

	local huntText = new("TextLabel", {
		Name = "HuntWord",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(74, 116),
		Size = UDim2.fromOffset(390, 138),
		Font = Theme.Fonts.Display,
		Text = "HUNT",
		TextColor3 = Color3.fromRGB(255, 224, 130),
		TextSize = 134,
		TextScaled = false,
		Rotation = -4,
	}, self.logoBox)
	addStroke(huntText, NAVY, 10)

	self.tagline = new("TextLabel", {
		Name = "Tagline",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(26, 252),
		Size = UDim2.fromOffset(520, 42),
		Font = Theme.Fonts.Bold,
		Text = "Team up  •  Play  •  Score!",
		TextColor3 = Color3.fromRGB(232, 240, 255),
		TextSize = 30,
	}, self.logoBox)
	addStroke(self.tagline, NAVY, 2.5)
	self.logoBox.Size = UDim2.fromOffset(560, 300)

	-- ------------------------------------------------------------ cats box --
	self.catsBox = new("Frame", {
		Name = "CatsBox",
		BackgroundTransparency = 1,
	}, self.root)

	local function makeCat(name: string, team: string, frameKey: string): ImageLabel
		local img = SpriteFactory.newImageLabel({
			kind = "cat",
			key = frameKey,
			team = team,
			name = name,
			parent = self.catsBox,
			fallbackColor = if team == "Blue" then Color3.fromRGB(38, 108, 240) else Color3.fromRGB(235, 66, 62),
			fallbackText = string.sub(team, 1, 1),
		})
		img.ScaleType = Enum.ScaleType.Fit
		return img
	end
	self.blueCat = makeCat("BlueCat", "Blue", "Idle_front_1")
	self.redCat = makeCat("RedCat", "Red", "Idle_front_1")

	-- --------------------------------------------------------- buttons box --
	self.buttonsBox = new("Frame", {
		Name = "ButtonsBox",
		BackgroundTransparency = 1,
	}, self.root)

	self.playButton = makeButton(self.buttonsBox, "Play", "play")
	self.settingsButton = makeButton(self.buttonsBox, "Settings", "gear")
	self.profileButton = makeButton(self.buttonsBox, "Profile", "profile")

	self.playButton.Activated:Connect(function()
		if not self.visible or self.panel then
			return
		end
		if self.callbacks.onPlay then
			self.callbacks.onPlay()
		end
	end)
	self.settingsButton.Activated:Connect(function()
		if self.visible then
			self:showPanel(if self.panel == "settings" then nil else "settings")
		end
	end)
	self.profileButton.Activated:Connect(function()
		if self.visible then
			self:showPanel(if self.panel == "profile" then nil else "profile")
		end
	end)

	self.version = new("TextLabel", {
		Name = "Version",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "BALL HUNT — 3D Redesign",
		TextColor3 = Color3.fromRGB(200, 214, 240),
		TextTransparency = 0.25,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	}, self.gui)
	self.version.AnchorPoint = Vector2.new(1, 1)
	self.version.Size = UDim2.fromOffset(360, 26)
	addStroke(self.version, NAVY, 1.5, 0.4)

	-- ------------------------------------------------------------- panels ---
	self.overlay = new("Frame", {
		Name = "PanelOverlay",
		BackgroundColor3 = Color3.fromRGB(2, 6, 18),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
	}, self.gui)
	self.overlay.Active = true

	self.panelFrame = new("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(560, 430),
		BackgroundColor3 = NAVY_SOFT,
		BorderSizePixel = 0,
		Visible = false,
	}, self.gui)
	new("UICorner", { CornerRadius = UDim.new(0, 28) }, self.panelFrame)
	addStroke(self.panelFrame, Color3.fromRGB(120, 170, 255), 3, 0.1)
	new("UIScale", { Name = "UIScale", Scale = 1 }, self.panelFrame)

	self.panelTitle = new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 54),
		Font = Theme.Fonts.Display,
		Text = "Settings",
		TextColor3 = CREAM,
		TextSize = 44,
	}, self.panelFrame)
	addStroke(self.panelTitle, NAVY, 3)

	self.panelBody = new("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(40, 96),
		Size = UDim2.new(1, -80, 1, -190),
	}, self.panelFrame)

	self.panelClose = makeButton(self.panelFrame, "Back", "back")
	self.panelClose.AnchorPoint = Vector2.new(0.5, 0)
	self.panelClose.Position = UDim2.new(0.5, 0, 1, -96)
	self.panelClose.Size = UDim2.fromOffset(240, 72)
	self.panelClose:FindFirstChild("Label").TextSize = 34
	self.panelClose.Activated:Connect(function()
		self:showPanel(nil)
	end)

	self:_buildSettingsBody()
	self:_buildProfileBody()
	self:hide()

	local function onViewport()
		self:relayout()
	end
	self._viewportConn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(onViewport)
	self:relayout()
	return self
end

function MenuGui:_buildSettingsBody()
	local body = new("Frame", {
		Name = "SettingsBody",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, self.panelBody)
	self.settingsBody = body

	local function row(y: number, labelText: string): TextLabel
		local lbl = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(220, 56),
			Font = Theme.Fonts.Bold,
			Text = labelText,
			TextColor3 = WHITE,
			TextSize = 26,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, body)
		return lbl
	end

	row(8, "Sound")
	self.soundButton = makeButton(body, "On", "play")
	self.soundButton.Position = UDim2.fromOffset(240, 4)
	self.soundButton.Size = UDim2.fromOffset(200, 60)
	self.soundButton:FindFirstChild("Label").TextSize = 28
	self.soundButton:FindFirstChild("Label").Position = UDim2.new(0, 86, 0.5, 0)
	self.soundButton:FindFirstChild("Icon").Size = UDim2.fromOffset(42, 42)
	self.soundButton.Activated:Connect(function()
		self.settings.sound = not self.settings.sound
		self:_refreshSettingsRows()
		self:_emitSettings()
	end)

	row(88, "Camera speed")
	self.sensButton = makeButton(body, "Medium", "gear")
	self.sensButton.Position = UDim2.fromOffset(240, 84)
	self.sensButton.Size = UDim2.fromOffset(200, 60)
	self.sensButton:FindFirstChild("Label").TextSize = 26
	self.sensButton:FindFirstChild("Label").Position = UDim2.new(0, 86, 0.5, 0)
	self.sensButton:FindFirstChild("Icon").Size = UDim2.fromOffset(42, 42)
	self.sensButton.Activated:Connect(function()
		self.settings.cameraSensitivity = (self.settings.cameraSensitivity % 3) + 1
		self:_refreshSettingsRows()
		self:_emitSettings()
	end)

	self.controlsHint = new("TextLabel", {
		Name = "ControlsHint",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 158),
		Size = UDim2.new(1, 0, 0, 88),
		Font = Theme.Fonts.Body,
		TextWrapped = true,
		Text = "PC: WASD / arrows move, Space pass, E kick, right-mouse drag rotates the camera.\nMobile: left joystick moves, Pass and Kick buttons, drag on the right half to rotate.",
		TextColor3 = Color3.fromRGB(198, 214, 240),
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, body)
	self:_refreshSettingsRows()
end

function MenuGui:_refreshSettingsRows()
	if self.soundButton then
		local lbl = self.soundButton:FindFirstChild("Label")
		if lbl then
			lbl.Text = if self.settings.sound then "On" else "Off"
		end
	end
	if self.sensButton then
		local lbl = self.sensButton:FindFirstChild("Label")
		if lbl then
			local names = { "Low", "Medium", "High" }
			lbl.Text = names[self.settings.cameraSensitivity] or "Medium"
		end
	end
end

function MenuGui:_emitSettings()
	if self.callbacks.onSettingsChanged then
		self.callbacks.onSettingsChanged(self.settings)
	end
end

function MenuGui:_buildProfileBody()
	local body = new("Frame", {
		Name = "ProfileBody",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
	}, self.panelBody)
	self.profileBody = body

	local faceBlue = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "cat_face_blue",
		name = "FaceBlue",
		parent = body,
		fallbackColor = Color3.fromRGB(38, 108, 240),
		fallbackText = "B",
	})
	faceBlue.Position = UDim2.fromOffset(100, 4)
	faceBlue.Size = UDim2.fromOffset(110, 110)
	faceBlue.ScaleType = Enum.ScaleType.Fit

	local faceRed = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "cat_face_red",
		name = "FaceRed",
		parent = body,
		fallbackColor = Color3.fromRGB(235, 66, 62),
		fallbackText = "R",
	})
	faceRed.Position = UDim2.fromOffset(250, 4)
	faceRed.Size = UDim2.fromOffset(110, 110)
	faceRed.ScaleType = Enum.ScaleType.Fit

	self.nameLabel = new("TextLabel", {
		Name = "PlayerName",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 122),
		Size = UDim2.new(1, 0, 0, 44),
		Font = Theme.Fonts.Display,
		Text = self.stats.name,
		TextColor3 = CREAM,
		TextSize = 36,
	}, body)

	self.statsLabel = new("TextLabel", {
		Name = "Stats",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 176),
		Size = UDim2.new(1, 0, 0, 70),
		Font = Theme.Fonts.Bold,
		Text = "",
		TextColor3 = Color3.fromRGB(226, 238, 255),
		TextSize = 24,
	}, body)

	local note = new("TextLabel", {
		Name = "Note",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 236),
		Size = UDim2.new(1, 0, 0, 40),
		Font = Theme.Fonts.Body,
		Text = "Session stats only — nothing is saved between servers.",
		TextColor3 = Color3.fromRGB(176, 196, 230),
		TextSize = 16,
	}, body)
	self:_refreshProfile()
end

function MenuGui:_refreshProfile()
	if not self.statsLabel then
		return
	end
	self.nameLabel.Text = self.stats.name or self.player.DisplayName
	self.statsLabel.Text = string.format(
		"Matches  %d     Wins  %d     Losses  %d     Goals  %d",
		self.stats.matches or 0,
		self.stats.wins or 0,
		self.stats.losses or 0,
		self.stats.goals or 0
	)
end

function MenuGui:setStats(stats: { [string]: any })
	for k, v in pairs(stats) do
		self.stats[k] = v
	end
	self:_refreshProfile()
end

function MenuGui:setSettings(settings: { [string]: any })
	if settings.sound ~= nil then
		self.settings.sound = settings.sound
	end
	if settings.cameraSensitivity ~= nil then
		self.settings.cameraSensitivity = settings.cameraSensitivity
	end
	self:_refreshSettingsRows()
end

function MenuGui:showPanel(kind: string?)
	self.panel = kind
	if not kind then
		self.overlay.Visible = false
		self.panelFrame.Visible = false
		return
	end
	self.overlay.Visible = true
	self.panelFrame.Visible = true
	self.settingsBody.Visible = kind == "settings"
	self.profileBody.Visible = kind == "profile"
	self.panelTitle.Text = if kind == "settings" then "Settings" else "Profile"
	self:_refreshSettingsRows()
	self:_refreshProfile()
	self.panelClose.Parent = self.panelFrame
	-- Panels should sit above the dim overlay.
	self.overlay.Parent = self.gui
	self.panelFrame.Parent = self.gui
end

function MenuGui:relayout()
	if self.destroyed then
		return
	end
	local cam = workspace.CurrentCamera
	local vw, vh = 1280, 720
	if cam then
		local vs = cam.ViewportSize
		vw, vh = vs.X, vs.Y
	end
	local portrait = vw < vh * 0.92

	local topLeftInset = GuiService:GetGuiInset()
	local topInset = topLeftInset.Y

	if portrait then
		local dw, dh = 720, 1280
		self.root.Size = UDim2.fromOffset(dw, dh)
		local scale = math.min(vw / dw, (vh - topInset) / dh)
		self.rootScale.Scale = scale
		self.root.Position = UDim2.new(0.5, 0, 0.5, topInset * 0.5)

		self.logoBox.Size = UDim2.fromOffset(640, 320)
		self.logoBox.Position = UDim2.fromOffset(40, 70)
		self.catsBox.Position = UDim2.fromOffset(10, 400)
		self.catsBox.Size = UDim2.fromOffset(700, 330)
		self.blueCat.Position = UDim2.fromOffset(70, 0)
		self.blueCat.Size = UDim2.fromOffset(270, 320)
		self.redCat.Position = UDim2.fromOffset(360, 0)
		self.redCat.Size = UDim2.fromOffset(270, 320)

		self.buttonsBox.Position = UDim2.fromOffset(140, 780)
		self.buttonsBox.Size = UDim2.fromOffset(440, 420)
		self.playButton.Position = UDim2.fromOffset(0, 0)
		self.playButton.Size = UDim2.fromOffset(440, 96)
		self.settingsButton.Position = UDim2.fromOffset(0, 124)
		self.settingsButton.Size = UDim2.fromOffset(440, 96)
		self.profileButton.Position = UDim2.fromOffset(0, 248)
		self.profileButton.Size = UDim2.fromOffset(440, 96)
		for _, b in ipairs({ self.playButton, self.settingsButton, self.profileButton }) do
			local lbl = b:FindFirstChild("Label")
			if lbl then
				lbl.TextSize = 48
			end
		end

		local panelScale = math.min(vw / 620, vh / 520)
		self.panelFrame.Size = UDim2.fromOffset(560, 430)
		self.panelFrame.UIScale.Scale = math.clamp(panelScale, 0.55, 1.25)
	else
		local dw, dh = 1280, 720
		self.root.Size = UDim2.fromOffset(dw, dh)
		local scale = math.min(vw / dw, (vh - topInset) / dh)
		self.rootScale.Scale = scale
		self.root.Position = UDim2.new(0.5, 0, 0.5, topInset * 0.5)

		self.logoBox.Size = UDim2.fromOffset(560, 300)
		self.logoBox.Position = UDim2.fromOffset(64, 44)
		self.catsBox.Position = UDim2.fromOffset(86, 344)
		self.catsBox.Size = UDim2.fromOffset(540, 340)
		self.blueCat.Position = UDim2.fromOffset(0, 0)
		self.blueCat.Size = UDim2.fromOffset(260, 330)
		self.redCat.Position = UDim2.fromOffset(270, 0)
		self.redCat.Size = UDim2.fromOffset(260, 330)

		self.buttonsBox.Position = UDim2.fromOffset(880, 196)
		self.buttonsBox.Size = UDim2.fromOffset(350, 320)
		self.playButton.Position = UDim2.fromOffset(0, 0)
		self.playButton.Size = UDim2.fromOffset(350, 88)
		self.settingsButton.Position = UDim2.fromOffset(0, 116)
		self.settingsButton.Size = UDim2.fromOffset(350, 88)
		self.profileButton.Position = UDim2.fromOffset(0, 232)
		self.profileButton.Size = UDim2.fromOffset(350, 88)
		for _, b in ipairs({ self.playButton, self.settingsButton, self.profileButton }) do
			local lbl = b:FindFirstChild("Label")
			if lbl then
				lbl.TextSize = 44
			end
		end
		local panelScale = math.min(vw / 620, vh / 520)
		self.panelFrame.UIScale.Scale = math.clamp(panelScale, 0.55, 1.25)
	end

	-- Version label in the bottom-right corner (safe-area aware).
	self.version.Position = UDim2.new(1, -14, 1, -10)
end

function MenuGui:show()
	if self.destroyed then
		return
	end
	self.visible = true
	self.gui.Enabled = true
	self:relayout()
	self:_refreshSettingsRows()
	self:_refreshProfile()
end

function MenuGui:hide()
	if self.destroyed then
		return
	end
	self.visible = false
	self.gui.Enabled = false
	self:showPanel(nil)
end

function MenuGui:destroy()
	if self.destroyed then
		return
	end
	self.destroyed = true
	if self._viewportConn then
		self._viewportConn:Disconnect()
	end
	self.gui:Destroy()
end

return MenuGui
