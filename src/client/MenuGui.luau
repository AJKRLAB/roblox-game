-- BALL HUNT — main menu overlay (Reference 5 top-left + Reference 6 logo).
-- Shown over the bright 3D plaza framed by the menu camera. Contains the
-- stacked pixel-style BALL HUNT wordmark (blue BALL / white HUNT, rugby ball
-- and blue + red paws), tagline, large Blue/Red pixel cats and the green Play
-- / navy Settings / navy Profile buttons, plus session-only Settings and
-- Profile panels. All artwork comes from the generated SpriteData icons/sprites.
--
-- Responsive: landscape uses the side-by-side layout (1280x720 design canvas);
-- portrait reflows into a stacked 720x1280 design canvas.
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

-- Button palettes (Reference 5 top-left: green Play, blue Settings/Profile).
local STYLE_GREEN = {
	top = Color3.fromRGB(138, 240, 104),
	mid = Color3.fromRGB(60, 188, 68),
	bottom = Color3.fromRGB(22, 116, 40),
	stroke = Color3.fromRGB(10, 58, 22),
}
local STYLE_BLUE = {
	top = Color3.fromRGB(68, 132, 252),
	mid = Color3.fromRGB(36, 84, 204),
	bottom = Color3.fromRGB(16, 46, 146),
	stroke = Color3.fromRGB(8, 22, 72),
}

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

-- Glossy rounded menu button (icon on the left, outlined label).
local function makeButton(parent: Instance, text: string, iconName: string, style: any): TextButton
	local btn = new("TextButton", {
		Name = "Btn_" .. text,
		BackgroundColor3 = style.mid,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 26) }, btn)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, style.top),
			ColorSequenceKeypoint.new(0.45, style.mid),
			ColorSequenceKeypoint.new(1, style.bottom),
		}),
		Rotation = 90,
	}, btn)
	addStroke(btn, style.stroke, 4)
	-- Inner light rim.
	local rim = new("Frame", {
		Name = "Rim",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, -8),
		ZIndex = 2,
	}, btn)
	new("UICorner", { CornerRadius = UDim.new(0, 22) }, rim)
	addStroke(rim, Color3.fromRGB(255, 255, 255), 2, 0.62)
	-- Soft highlight band near the top of the button.
	local gloss = new("Frame", {
		Name = "Gloss",
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(1, -20, 0.34, 0),
		ZIndex = 1,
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
	icon.ZIndex = 3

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
		ZIndex = 3,
	}, btn)
	addStroke(label, style.stroke, 3.5)

	return btn
end

-- Two-layer pixel lettering: a white halo label behind a gradient-filled label
-- with a thick navy stroke (Reference 6 logo sticker look).
local function makeWord(parent: Instance, name: string, text: string, halo: boolean): TextLabel
	if halo then
		local back = new("TextLabel", {
			Name = name .. "Halo",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = Theme.Fonts.Display,
			Text = text,
			TextColor3 = WHITE,
			TextScaled = true,
			ZIndex = 1,
		}, parent)
		back.Position = UDim2.fromScale(0, 0)
		addStroke(back, WHITE, 16)
		back.ZIndex = 1
	end
	local label = new("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(1, 1),
		Font = Theme.Fonts.Display,
		Text = text,
		TextColor3 = WHITE,
		TextScaled = true,
		ZIndex = 2,
	}, parent)
	addStroke(label, Color3.fromRGB(8, 18, 46), 8)
	return label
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

	-- Light sunny wash: keeps the bright plaza visible while the logo, cats and
	-- buttons stay readable (Reference 5 top-left has no dark overlay).
	self.wash = new("Frame", {
		Name = "Wash",
		BackgroundColor3 = Color3.fromRGB(190, 226, 255),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
	}, self.gui)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 208, 255)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(226, 242, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 246, 232)),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.86),
			NumberSequenceKeypoint.new(0.45, 0.9),
			NumberSequenceKeypoint.new(1, 0.78),
		}),
		Rotation = 90,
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
	logoBall.Rotation = 18
	logoBall.ScaleType = Enum.ScaleType.Fit
	logoBall.ZIndex = 4
	self.logoBall = logoBall

	-- "BALL" — blue gradient fill, navy stroke inside a white halo.
	local ballRow = new("Frame", {
		Name = "BallRow",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(40, 6),
		Size = UDim2.fromOffset(360, 122),
		Rotation = -3,
	}, self.logoBox)
	ballRow.ZIndex = 1
	self.ballWord = makeWord(ballRow, "BallWord", "BALL", true)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(140, 206, 255)),
			ColorSequenceKeypoint.new(0.42, Color3.fromRGB(56, 136, 252)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 70, 200)),
		}),
		Rotation = 90,
	}, self.ballWord)

	-- "HUNT" — bold yellow-to-orange fill, navy stroke (Reference 6 logo).
	local huntRow = new("Frame", {
		Name = "HuntRow",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(98, 112),
		Size = UDim2.fromOffset(420, 150),
		Rotation = -3,
	}, self.logoBox)
	huntRow.ZIndex = 1
	self.huntWord = makeWord(huntRow, "HuntWord", "HUNT", false)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 120)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 200, 56)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 128, 24)),
		}),
		Rotation = 90,
	}, self.huntWord)

	-- Blue + red paw marks (Reference 6).
	local pawBlue = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "paw",
		name = "PawBlue",
		parent = self.logoBox,
		fallbackColor = Color3.fromRGB(38, 108, 240),
		fallbackText = "P",
	})
	pawBlue.Position = UDim2.fromOffset(2, 178)
	pawBlue.Size = UDim2.fromOffset(92, 92)
	pawBlue.Rotation = -18
	pawBlue.ScaleType = Enum.ScaleType.Fit
	self.pawBlue = pawBlue

	local pawRed = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "paw_red",
		name = "PawRed",
		parent = self.logoBox,
		fallbackColor = Color3.fromRGB(235, 66, 62),
		fallbackText = "P",
	})
	pawRed.Position = UDim2.fromOffset(478, 174)
	pawRed.Size = UDim2.fromOffset(96, 96)
	pawRed.Rotation = 16
	pawRed.ScaleType = Enum.ScaleType.Fit
	self.pawRed = pawRed

	local sparkle = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "sparkle",
		name = "Sparkle",
		parent = self.logoBox,
		fallbackColor = GOLD,
		fallbackText = "+",
	})
	sparkle.Position = UDim2.fromOffset(542, 38)
	sparkle.Size = UDim2.fromOffset(44, 44)
	sparkle.ScaleType = Enum.ScaleType.Fit

	local sparkle2 = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "sparkle",
		name = "Sparkle2",
		parent = self.logoBox,
		fallbackColor = GOLD,
		fallbackText = "+",
	})
	sparkle2.Position = UDim2.fromOffset(8, 66)
	sparkle2.Size = UDim2.fromOffset(32, 32)
	sparkle2.ScaleType = Enum.ScaleType.Fit

	self.tagline = new("TextLabel", {
		Name = "Tagline",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(70, 266),
		Size = UDim2.fromOffset(460, 42),
		Font = Theme.Fonts.Bold,
		Text = "Team up  •  Play  •  Score!",
		TextColor3 = WHITE,
		TextSize = 30,
	}, self.logoBox)
	self.tagline.ZIndex = 5
	addStroke(self.tagline, NAVY, 3)

	self.tagPawL = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "paw",
		name = "TagPawL",
		parent = self.logoBox,
		fallbackColor = Color3.fromRGB(38, 108, 240),
		fallbackText = "",
	})
	self.tagPawL.Size = UDim2.fromOffset(30, 30)
	self.tagPawL.ScaleType = Enum.ScaleType.Fit
	self.tagPawR = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "paw",
		name = "TagPawR",
		parent = self.logoBox,
		fallbackColor = Color3.fromRGB(38, 108, 240),
		fallbackText = "",
	})
	self.tagPawR.Size = UDim2.fromOffset(30, 30)
	self.tagPawR.ScaleType = Enum.ScaleType.Fit
	self.tagPawR.Rotation = 180

	self.logoBox.Size = UDim2.fromOffset(600, 320)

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

	self.playButton = makeButton(self.buttonsBox, "Play", "play", STYLE_GREEN)
	self.settingsButton = makeButton(self.buttonsBox, "Settings", "gear", STYLE_BLUE)
	self.profileButton = makeButton(self.buttonsBox, "Profile", "profile", STYLE_BLUE)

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
		Size = UDim2.fromOffset(560, 470),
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

	self.panelClose = makeButton(self.panelFrame, "Back", "back", STYLE_BLUE)
	self.panelClose.AnchorPoint = Vector2.new(0.5, 0)
	self.panelClose.Position = UDim2.new(0.5, 0, 1, -88)
	self.panelClose.Size = UDim2.fromOffset(240, 62)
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
	self.soundButton = makeButton(body, "On", "play", STYLE_GREEN)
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
	self.sensButton = makeButton(body, "Medium", "gear", STYLE_BLUE)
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
	faceBlue.Position = UDim2.fromOffset(100, 0)
	faceBlue.Size = UDim2.fromOffset(100, 100)
	faceBlue.ScaleType = Enum.ScaleType.Fit

	local faceRed = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "cat_face_red",
		name = "FaceRed",
		parent = body,
		fallbackColor = Color3.fromRGB(235, 66, 62),
		fallbackText = "R",
	})
	faceRed.Position = UDim2.fromOffset(250, 0)
	faceRed.Size = UDim2.fromOffset(100, 100)
	faceRed.ScaleType = Enum.ScaleType.Fit

	self.nameLabel = new("TextLabel", {
		Name = "PlayerName",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 100),
		Size = UDim2.new(1, 0, 0, 44),
		Font = Theme.Fonts.Display,
		Text = self.stats.name,
		TextColor3 = CREAM,
		TextSize = 36,
	}, body)

	self.statsLabel = new("TextLabel", {
		Name = "Stats",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 150),
		Size = UDim2.new(1, 0, 0, 70),
		Font = Theme.Fonts.Bold,
		Text = "",
		TextColor3 = Color3.fromRGB(226, 238, 255),
		TextSize = 24,
	}, body)

	local note = new("TextLabel", {
		Name = "Note",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 198),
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
		-- Restore the menu under the panel if the menu is still showing.
		if self.visible then
			self.wash.Visible = true
			self.root.Visible = true
		end
		return
	end
	-- Panels take over the screen: hide the wash and menu buttons behind them
	-- so they cannot bleed through or intercept clicks.
	self.wash.Visible = false
	self.root.Visible = false
	self.overlay.Visible = true
	self.panelFrame.Visible = true
	self.settingsBody.Visible = kind == "settings"
	self.profileBody.Visible = kind == "profile"
	self.panelTitle.Text = if kind == "settings" then "Settings" else "Profile"
	self:_refreshSettingsRows()
	self:_refreshProfile()
	self.panelClose.Parent = self.panelFrame
	-- Panels sit above the dim overlay.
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

	local function setButtonFont(b: any, size: number)
		local lbl = b:FindFirstChild("Label")
		if lbl then
			lbl.TextSize = size
		end
	end

	if portrait then
		local dw, dh = 720, 1280
		self.root.Size = UDim2.fromOffset(dw, dh)
		local scale = math.min(vw / dw, (vh - topInset) / dh)
		self.rootScale.Scale = scale
		self.root.Position = UDim2.new(0.5, 0, 0.5, topInset * 0.5)

		self.logoBox.Size = UDim2.fromOffset(600, 320)
		self.logoBox.Position = UDim2.fromOffset(60, 66)
		self.catsBox.Position = UDim2.fromOffset(10, 392)
		self.catsBox.Size = UDim2.fromOffset(700, 340)
		self.blueCat.Position = UDim2.fromOffset(50, 0)
		self.blueCat.Size = UDim2.fromOffset(300, 340)
		self.redCat.Position = UDim2.fromOffset(370, 0)
		self.redCat.Size = UDim2.fromOffset(300, 340)

		self.buttonsBox.Position = UDim2.fromOffset(140, 770)
		self.buttonsBox.Size = UDim2.fromOffset(440, 400)
		self.playButton.Position = UDim2.fromOffset(0, 0)
		self.playButton.Size = UDim2.fromOffset(440, 116)
		self.settingsButton.Position = UDim2.fromOffset(0, 136)
		self.settingsButton.Size = UDim2.fromOffset(440, 92)
		self.profileButton.Position = UDim2.fromOffset(0, 244)
		self.profileButton.Size = UDim2.fromOffset(440, 92)
		setButtonFont(self.playButton, 54)
		setButtonFont(self.settingsButton, 46)
		setButtonFont(self.profileButton, 46)

		local panelScale = math.min(vw / 620, vh / 520)
		self.panelFrame.Size = UDim2.fromOffset(560, 470)
		self.panelFrame.UIScale.Scale = math.clamp(panelScale, 0.55, 1.25)
	else
		local dw, dh = 1280, 720
		self.root.Size = UDim2.fromOffset(dw, dh)
		local scale = math.min(vw / dw, (vh - topInset) / dh)
		self.rootScale.Scale = scale
		self.root.Position = UDim2.new(0.5, 0, 0.5, topInset * 0.5)

		self.logoBox.Size = UDim2.fromOffset(600, 320)
		self.logoBox.Position = UDim2.fromOffset(56, 18)
		-- Reference 5 top-left: both cats fully visible (paws included) with
		-- breathing room below, tagline tucked above them.
		self.catsBox.Position = UDim2.fromOffset(62, 322)
		self.catsBox.Size = UDim2.fromOffset(680, 336)
		self.blueCat.Position = UDim2.fromOffset(0, 0)
		self.blueCat.Size = UDim2.fromOffset(330, 336)
		self.redCat.Position = UDim2.fromOffset(320, 0)
		self.redCat.Size = UDim2.fromOffset(330, 336)

		self.buttonsBox.Position = UDim2.fromOffset(852, 156)
		self.buttonsBox.Size = UDim2.fromOffset(376, 344)
		self.playButton.Position = UDim2.fromOffset(0, 0)
		self.playButton.Size = UDim2.fromOffset(376, 112)
		self.settingsButton.Position = UDim2.fromOffset(0, 126)
		self.settingsButton.Size = UDim2.fromOffset(376, 94)
		self.profileButton.Position = UDim2.fromOffset(0, 234)
		self.profileButton.Size = UDim2.fromOffset(376, 94)
		setButtonFont(self.playButton, 56)
		setButtonFont(self.settingsButton, 46)
		setButtonFont(self.profileButton, 46)

		local panelScale = math.min(vw / 620, vh / 520)
		self.panelFrame.UIScale.Scale = math.clamp(panelScale, 0.55, 1.25)
	end

	-- Tagline paws flank the text (portrait uses the same logo box offsets).
	self.tagPawL.Position = UDim2.fromOffset(28, 272)
	self.tagPawR.Position = UDim2.fromOffset(542, 272)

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
