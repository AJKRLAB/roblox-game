-- BALL HUNT — responsive HUD, overlays, tips, mobile controls and markers.
-- Everything is native Roblox GUI created in code (no uploaded images).

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Hud = {}
Hud.__index = Hud

local function tween(obj: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local info = TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function corner(parent: Instance, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function stroke(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.Parent = parent
	return s
end

local function gradient(parent: Instance, keys: { [number]: Color3 }, rotation: number?): UIGradient
	local color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, keys[0]),
		ColorSequenceKeypoint.new(0.5, keys[5]),
		ColorSequenceKeypoint.new(1, keys[10]),
	})
	local g = Instance.new("UIGradient")
	g.Color = color
	g.Rotation = rotation or 0
	g.Parent = parent
	return g
end

local function label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Text = ""
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextSize = 16
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(l :: any)[k] = v
		end
	end
	if props.Parent then
		l.Parent = props.Parent
	end
	return l
end

local function frame(props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 0
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(f :: any)[k] = v
		end
	end
	if props.Parent then
		f.Parent = props.Parent
	end
	return f
end

-- A tiny code-built paw mark (pad + four toes) used beside the wordmark.
local function pawIcon(parent: Instance, size: number, color: Color3): Frame
	local holder = Instance.new("Frame")
	holder.Name = "PawIcon"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size)
	holder.Parent = parent
	local function dot(name: string, x: number, y: number, w: number, h: number)
		local d = Instance.new("Frame")
		d.Name = name
		d.BackgroundColor3 = color
		d.BorderSizePixel = 0
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.fromScale(x, y)
		d.Size = UDim2.fromScale(w, h)
		d.Parent = holder
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = d
	end
	dot("Pad", 0.5, 0.68, 0.52, 0.4)
	dot("Toe1", 0.17, 0.34, 0.22, 0.26)
	dot("Toe2", 0.39, 0.2, 0.22, 0.26)
	dot("Toe3", 0.61, 0.2, 0.22, 0.26)
	dot("Toe4", 0.83, 0.34, 0.22, 0.26)
	return holder
end

local function formatClock(seconds: number): string
	local s = math.max(0, math.ceil(seconds - 0.0001))
	local m = math.floor(s / 60)
	local sec = s % 60
	return string.format("%d:%02d", m, sec)
end

local function teamUpper(team: string?): string
	if team == "Blue" then
		return "BLUE"
	elseif team == "Red" then
		return "RED"
	end
	return ""
end

function Hud.new(player: Player, config: any, theme: any)
	local self = setmetatable({}, Hud)
	self.player = player
	self.config = config
	self.theme = theme
	self.localId = tostring(player.UserId)
	self.snapshot = nil
	self.assignment = { team = nil, spectating = true }
	self.spectating = true
	self.input = nil
	self.touchMode = false
	self.tweens = {}
	self.lastCountdownNumber = nil
	self.flashUntil = 0
	self.flashText = nil
	self.flashColor = nil
	self.announceToken = 0
	self.announceTweens = {}
	self.shownScores = { Blue = -1, Red = -1 }
	self.destroyed = false

	local playerGui = player:WaitForChild("PlayerGui")

	local topInset = 46
	pcall(function()
		local inset = GuiService:GetGuiInset()
		if inset and inset.Y and inset.Y > 0 then
			topInset = inset.Y
		end
	end)
	topInset = math.max(topInset, 40)

	-- ------------------------------------------------------------ screen gui --
	local gui = Instance.new("ScreenGui")
	gui.Name = "BallHuntHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 10
	gui.Parent = playerGui
	self.gui = gui

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui
	self.root = root

	-- -------------------------------------------------------------- top HUD --
	local top = Instance.new("Frame")
	top.Name = "TopCluster"
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, topInset + 6)
	top.Size = UDim2.fromOffset(560, 150)
	top.BackgroundTransparency = 1
	top.Parent = root
	self.topCluster = top
	local topScale = Instance.new("UIScale")
	topScale.Scale = 1
	topScale.Parent = top
	self.topScale = topScale

	local bar = frame({
		Name = "ScoreBar",
		Position = UDim2.fromOffset(49, 0),
		Size = UDim2.fromOffset(462, 92),
		BackgroundColor3 = theme.Colors.Navy,
		Parent = top,
	})
	corner(bar, 22)
	gradient(bar, { [0] = theme.Colors.PanelNavy, [5] = theme.Colors.Navy, [10] = theme.Colors.DeepNavy }, 90)
	stroke(bar, theme.Colors.Gold, 2.5, 0.15)

	local blue = theme.Team.Blue
	local red = theme.Team.Red

	-- Blue pill + score (compact reference-style scoreboard).
	local bluePill = frame({
		Name = "BluePill",
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(140, 40),
		BackgroundColor3 = blue.UI,
		Parent = bar,
	})
	corner(bluePill, 20)
	gradient(bluePill, { [0] = blue.Light, [5] = blue.Main, [10] = blue.UI }, 25)
	stroke(bluePill, Color3.fromRGB(255, 255, 255), 1.5, 0.72)
	label({
		Name = "TeamName",
		Text = "BLUE",
		Font = theme.Fonts.Display,
		TextSize = 24,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = bluePill,
	})
	local blueScore = label({
		Name = "Score",
		Text = "0",
		Font = theme.Fonts.Display,
		TextSize = 46,
		Position = UDim2.fromOffset(156, 0),
		Size = UDim2.fromOffset(62, 58),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = bar,
	})
	local blueStroke = stroke(blueScore, theme.Colors.DeepNavy, 2.5, 0.25)
	local blueScale = Instance.new("UIScale")
	blueScale.Scale = 1
	blueScale.Parent = blueScore
	self.blueScore = blueScore
	self.blueScoreScale = blueScale
	self.blueStroke = blueStroke

	-- Red pill + score.
	local redPill = frame({
		Name = "RedPill",
		Position = UDim2.fromOffset(312, 10),
		Size = UDim2.fromOffset(140, 40),
		BackgroundColor3 = red.UI,
		Parent = bar,
	})
	corner(redPill, 20)
	gradient(redPill, { [0] = red.UI, [5] = red.Main, [10] = red.Light }, 25)
	stroke(redPill, Color3.fromRGB(255, 255, 255), 1.5, 0.72)
	label({
		Name = "TeamName",
		Text = "RED",
		Font = theme.Fonts.Display,
		TextSize = 24,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = redPill,
	})
	local redScore = label({
		Name = "Score",
		Text = "0",
		Font = theme.Fonts.Display,
		TextSize = 46,
		Position = UDim2.fromOffset(244, 0),
		Size = UDim2.fromOffset(62, 58),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = bar,
	})
	local redStroke = stroke(redScore, theme.Colors.DeepNavy, 2.5, 0.25)
	local redScale = Instance.new("UIScale")
	redScale.Scale = 1
	redScale.Parent = redScore
	self.redScore = redScore
	self.redScoreScale = redScale
	self.redStroke = redStroke

	-- Centre paw divider between the scores.
	local paw = pawIcon(bar, 24, theme.Colors.Gold)
	paw.Position = UDim2.fromOffset(219, 17)

	-- Second row: clock on the left, possession chip on the right.
	self.timerLabel = label({
		Name = "Timer",
		Text = formatClock(config.Match.DurationSeconds),
		Font = theme.Fonts.Display,
		TextSize = 24,
		Position = UDim2.fromOffset(86, 56),
		Size = UDim2.fromOffset(130, 28),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = bar,
	})
	stroke(self.timerLabel, theme.Colors.DeepNavy, 2, 0.35)

	local chip = frame({
		Name = "PossessionChip",
		Position = UDim2.fromOffset(226, 60),
		Size = UDim2.fromOffset(150, 22),
		BackgroundColor3 = Color3.fromRGB(62, 76, 104),
		Parent = nil,
	})
	chip.Parent = bar
	corner(chip, 11)
	local chipStroke = stroke(chip, Color3.fromRGB(255, 255, 255), 1.5, 0.55)
	self.possChip = chip
	self.possChipStroke = chipStroke
	self.possLabel = label({
		Name = "PossessionLabel",
		Text = "KICKOFF",
		Font = theme.Fonts.Heading,
		TextSize = 11,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = chip,
	})

	-- Tip pill under the bar.
	local tipPill = frame({
		Name = "TipPill",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 100),
		Size = UDim2.fromOffset(520, 32),
		BackgroundColor3 = theme.Colors.Navy,
		BackgroundTransparency = 0.18,
		Parent = top,
	})
	corner(tipPill, 16)
	local tipStroke = stroke(tipPill, theme.Colors.Gold, 1.5, 0.55)
	self.tipPill = tipPill
	self.tipStroke = tipStroke
	self.tipLabel = label({
		Name = "TipText",
		Text = "GET READY",
		Font = theme.Fonts.Bold,
		TextSize = 15,
		TextColor3 = theme.Colors.White,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = tipPill,
	})

	-- Spectator banner (screen-space, not scaled with the bar).
	local specBanner = frame({
		Name = "SpectatorBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, topInset + 146),
		Size = UDim2.fromOffset(600, 46),
		BackgroundColor3 = theme.Colors.Navy,
		BackgroundTransparency = 0.06,
		Visible = false,
		Parent = root,
	})
	corner(specBanner, 23)
	stroke(specBanner, theme.Colors.Gold, 2, 0.1)
	label({
		Name = "SpectatorText",
		Text = "SPECTATING  •  TEAMS FULL  •  YOU'LL JOIN WHEN A SLOT OPENS",
		Font = theme.Fonts.Heading,
		TextSize = 15,
		TextColor3 = theme.Colors.Gold,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = specBanner,
	})
	self.spectatorBanner = specBanner

	-- ------------------------------------------------------- result panel -----
	local result = frame({
		Name = "ResultPanel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.68, 0),
		Size = UDim2.fromOffset(480, 98),
		BackgroundColor3 = theme.Colors.PanelNavy,
		Visible = false,
		Parent = root,
	})
	corner(result, 24)
	gradient(result, { [0] = theme.Colors.PanelNavy, [5] = theme.Colors.Navy, [10] = theme.Colors.DeepNavy }, 90)
	stroke(result, theme.Colors.Gold, 2.5, 0.05)
	label({
		Name = "ResultTitle",
		Text = "FULL TIME",
		Font = theme.Fonts.Heading,
		TextSize = 13,
		TextColor3 = theme.Colors.Gold,
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(1, 0, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = result,
	})
	self.resultScore = label({
		Name = "ResultScore",
		Text = "BLUE 0  –  0 RED",
		Font = theme.Fonts.Display,
		TextSize = 36,
		Position = UDim2.fromOffset(0, 25),
		Size = UDim2.new(1, 0, 0, 42),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = result,
	})
	self.resultNext = label({
		Name = "ResultNext",
		Text = "NEXT MATCH SOON",
		Font = theme.Fonts.Bold,
		TextSize = 13,
		TextColor3 = theme.Colors.Cream,
		Position = UDim2.fromOffset(0, 69),
		Size = UDim2.new(1, 0, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = result,
	})
	local resultScale = Instance.new("UIScale")
	resultScale.Scale = 1
	resultScale.Parent = result
	self.resultPanel = result
	self.resultScale = resultScale

	-- ---------------------------------------------------------- vanish text ---
	local announce = Instance.new("Frame")
	announce.Name = "Announce"
	announce.AnchorPoint = Vector2.new(0.5, 0.5)
	announce.Position = UDim2.new(0.5, 0, 0.58, 0)
	announce.Size = UDim2.fromOffset(900, 220)
	announce.BackgroundTransparency = 1
	announce.Visible = false
	announce.Parent = root
	local announceScale = Instance.new("UIScale")
	announceScale.Scale = 1
	announceScale.Parent = announce
	self.announceBox = announce
	self.announceScale = announceScale
	self.announceMain = label({
		Name = "Main",
		Text = "",
		Font = theme.Fonts.Display,
		TextSize = 112,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(900, 150),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTransparency = 1,
		Parent = announce,
	})
	self.announceMainStroke = stroke(self.announceMain, theme.Colors.DeepNavy, 8, 0.05)
	self.announceSub = label({
		Name = "Sub",
		Text = "",
		Font = theme.Fonts.Heading,
		TextSize = 24,
		TextColor3 = theme.Colors.Gold,
		Position = UDim2.fromOffset(0, 148),
		Size = UDim2.fromOffset(900, 48),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTransparency = 1,
		Parent = announce,
	})
	self.announceSubStroke = stroke(self.announceSub, theme.Colors.DeepNavy, 3.5, 0.15)

	-- -------------------------------------------------- mobile Pass button ----
	local passBtn = frame({
		Name = "PassButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -26),
		Size = UDim2.fromOffset(120, 120),
		BackgroundColor3 = theme.Colors.Navy,
		Visible = true,
		Parent = root,
	})
	corner(passBtn, 60)
	gradient(passBtn, { [0] = theme.Colors.PanelNavy, [5] = theme.Colors.Navy, [10] = theme.Colors.DeepNavy }, 90)
	stroke(passBtn, theme.Colors.Lime, 4.5, 0.02)
	local passScale = Instance.new("UIScale")
	passScale.Scale = 1
	passScale.Parent = passBtn
	self.passBtn = passBtn
	self.passScale = passScale

	local passRing = frame({
		Name = "PassRing",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(102, 102),
		BackgroundTransparency = 1,
		Parent = passBtn,
		ZIndex = 2,
	})
	corner(passRing, 51)
	stroke(passRing, theme.Colors.Lime, 2.5, 0.3)

	local passCool = frame({
		Name = "PassCooldown",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = theme.Colors.DeepNavy,
		BackgroundTransparency = 0.32,
		Parent = passBtn,
		ZIndex = 3,
		Visible = false,
	})
	corner(passCool, 60)
	local passCoolScale = Instance.new("UIScale")
	passCoolScale.Scale = 1
	passCoolScale.Parent = passCool
	self.passCool = passCool
	self.passCoolScale = passCoolScale

	label({
		Name = "PassText",
		Text = "PASS",
		Font = theme.Fonts.Display,
		TextSize = 32,
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = passBtn,
		ZIndex = 5,
	})
	stroke((passBtn:FindFirstChild("PassText") :: TextLabel), theme.Colors.DeepNavy, 2.5, 0.15)
	self.passHint = label({
		Name = "PassHint",
		Text = "SPACE",
		Font = theme.Fonts.Heading,
		TextSize = 12,
		TextColor3 = theme.Colors.Lime,
		Position = UDim2.fromOffset(0, 66),
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = passBtn,
		ZIndex = 5,
	})
	self.passHintStroke = stroke(self.passHint, theme.Colors.DeepNavy, 1.5, 0.3)

	local passDim = frame({
		Name = "PassDim",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = theme.Colors.DeepNavy,
		BackgroundTransparency = 0.45,
		Parent = passBtn,
		ZIndex = 6,
		Visible = false,
	})
	corner(passDim, 60)
	self.passDim = passDim

	local passHit = Instance.new("TextButton")
	passHit.Name = "PassHit"
	passHit.Text = ""
	passHit.AutoButtonColor = false
	passHit.BackgroundTransparency = 1
	passHit.Size = UDim2.fromScale(1, 1)
	passHit.ZIndex = 8
	passHit.Active = true
	passHit.Parent = passBtn
	passHit.Activated:Connect(function()
		self:onPassPressed()
	end)
	passHit.MouseButton1Down:Connect(function()
		tween(passScale, 0.07, { Scale = 0.9 })
	end)
	passHit.MouseButton1Up:Connect(function()
		tween(passScale, 0.14, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end)
	self.passHit = passHit

	-- ---------------------------------------------------------- joystick ------
	local joyBase = frame({
		Name = "JoystickBase",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0, 118, 1, -34),
		Size = UDim2.fromOffset(156, 156),
		BackgroundColor3 = theme.Colors.Navy,
		BackgroundTransparency = 0.58,
		Visible = false,
		Parent = root,
		ZIndex = 2,
	})
	corner(joyBase, 78)
	local joyBaseStroke = stroke(joyBase, Color3.fromRGB(255, 255, 255), 3, 0.35)
	self.joyBase = joyBase
	self.joyBaseStroke = joyBaseStroke
	local joyInner = frame({
		Name = "Inner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(104, 104),
		BackgroundTransparency = 1,
		Parent = joyBase,
	})
	corner(joyInner, 52)
	stroke(joyInner, theme.Colors.Gold, 1.5, 0.6)
	local joyKnob = frame({
		Name = "JoystickKnob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(66, 66),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		Parent = joyBase,
		ZIndex = 3,
	})
	corner(joyKnob, 33)
	gradient(joyKnob, {
		[0] = Color3.fromRGB(255, 255, 255),
		[5] = Color3.fromRGB(226, 238, 255),
		[10] = Color3.fromRGB(150, 190, 255),
	}, 55)
	stroke(joyKnob, theme.Colors.Navy, 3, 0)
	self.joyKnob = joyKnob

	-- ----------------------------------------------------------- PC hint ------
	local pcHint = frame({
		Name = "PcHint",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 26, 1, -22),
		Size = UDim2.fromOffset(470, 28),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = root,
	})
	local hint = label({
		Name = "PcHintText",
		Text = "WASD / ARROWS  MOVE      SPACE  PASS",
		Font = theme.Fonts.Heading,
		TextSize = 14,
		TextColor3 = theme.Colors.White,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 1),
		Parent = pcHint,
	})
	stroke(hint, theme.Colors.DeepNavy, 2.5, 0.1)
	self.pcHint = pcHint

	-- ------------------------------------------------------ world markers -----
	local worldGui = Instance.new("ScreenGui")
	worldGui.Name = "BallHuntWorldMarkers"
	worldGui.ResetOnSpawn = false
	worldGui.IgnoreGuiInset = true
	worldGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	worldGui.DisplayOrder = 5
	worldGui.Parent = playerGui
	self.worldGui = worldGui

	local ballMarker = frame({
		Name = "BallMarker",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(54, 20),
		BackgroundColor3 = theme.Colors.Gold,
		Visible = false,
		Parent = worldGui,
	})
	corner(ballMarker, 10)
	stroke(ballMarker, theme.Colors.Navy, 2, 0)
	label({
		Text = "BALL",
		Font = theme.Fonts.Heading,
		TextSize = 11,
		TextColor3 = theme.Colors.DeepNavy,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = ballMarker,
	})
	self.ballMarker = ballMarker

	local youMarker = frame({
		Name = "YouMarker",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(50, 22),
		BackgroundColor3 = theme.Colors.Lime,
		Visible = false,
		Parent = worldGui,
	})
	corner(youMarker, 11)
	stroke(youMarker, theme.Colors.DeepNavy, 2, 0)
	label({
		Text = "YOU",
		Font = theme.Fonts.Heading,
		TextSize = 12,
		TextColor3 = theme.Colors.DeepNavy,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = youMarker,
	})
	self.youMarker = youMarker

	-- ------------------------------------------------------- connections ------
	self.renderConn = RunService.RenderStepped:Connect(function()
		self:onRender()
	end)

	do
		local cam = workspace.CurrentCamera
		if cam then
			self.viewportConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				self:relayout()
			end)
		end
	end

	self:relayout()
	self:updateTip()
	return self
end

-- ----------------------------------------------------------------- layout ----

function Hud:relayout()
	if self.destroyed then
		return
	end
	local cam = workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	if vp.X < 1 or vp.Y < 1 then
		return
	end
	local s = math.clamp((vp.X - 14) / 560, 0.52, 1.04)
	-- On very short landscape screens keep some vertical room for gameplay.
	s = math.min(s, math.max(0.5, vp.Y / 520))
	self.topScale.Scale = s
	local ps = math.clamp(math.min(vp.X / 860, vp.Y / 560), 0.7, 1.05)
	self.passScale.Scale = ps
	self.resultScale.Scale = math.clamp((vp.X - 24) / 520, 0.62, 1)
	self.markerScale = math.clamp(vp.X / 1000, 0.8, 1.1)
end

function Hud:bindInput(input: any)
	self.input = input
	self.touchMode = input.touchMode == true
	self.passHint.Text = if self.touchMode then "TAP" else "SPACE"
	if self.touchMode then
		self.joyBase.Visible = not self.spectating
		self.pcHint.Visible = false
	else
		self.joyBase.Visible = false
		self.pcHint.Visible = not self.spectating
	end
	input:setActive(not self.spectating, not self.spectating)
	self:updateTip()
end

-- ------------------------------------------------------------- assignment ----

function Hud:setAssignment(payload: any)
	payload = payload or {}
	self.assignment = payload
	local spectating = payload.spectating == true or payload.team == nil
	self.spectating = spectating
	self.spectatorBanner.Visible = spectating
	self.passBtn.Visible = not spectating
	self.passDim.Visible = false
	if self.touchMode and self.input then
		self.joyBase.Visible = not spectating
		self.pcHint.Visible = false
	elseif self.input then
		self.pcHint.Visible = not spectating
	end
	if self.input then
		self.input:setActive(not spectating, not spectating)
	end
	if spectating then
		self.youMarker.Visible = false
	end
	self:updateTip()
end

-- --------------------------------------------------------------- snapshot ----

function Hud:popScore(team: string?)
	if team == "Blue" then
		self.blueScoreScale.Scale = 1.45
		tween(self.blueScoreScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	elseif team == "Red" then
		self.redScoreScale.Scale = 1.45
		tween(self.redScoreScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
end

function Hud:setScores(scores: any, popTeam: string?)
	if not scores then
		return
	end
	local blueChanged = scores.Blue ~= self.shownScores.Blue
	local redChanged = scores.Red ~= self.shownScores.Red
	if not blueChanged and not redChanged then
		return
	end
	self.shownScores = { Blue = scores.Blue, Red = scores.Red }
	self.blueScore.Text = tostring(scores.Blue)
	self.redScore.Text = tostring(scores.Red)
	if popTeam then
		self:popScore(popTeam)
	elseif blueChanged and scores.Blue > 0 then
		self:popScore("Blue")
	elseif redChanged and scores.Red > 0 then
		self:popScore("Red")
	end
end

function Hud:updatePossession(snap: any)
	local chip = self.possChip
	local text = "LOOSE BALL"
	local bg = Color3.fromRGB(62, 76, 104)
	local team: string? = nil

	if snap.phase == "Countdown" then
		team = snap.kickoffTeam
		text = teamUpper(team) .. " KICKOFF"
	elseif snap.phase == "GoalPause" then
		team = snap.lastScorer
		text = "GOAL!"
	elseif snap.phase == "MatchOver" then
		text = "FULL TIME"
	else
		local ball = snap.ball
		if ball.carrierId ~= nil and ball.team then
			team = ball.team
			text = teamUpper(team) .. " BALL"
		elseif ball.inFlight and ball.flightTeam then
			team = ball.flightTeam
			text = teamUpper(team) .. " PASS"
		end
	end

	if team and self.theme.Team[team] then
		bg = self.theme.Team[team].UI
	elseif snap.phase == "Countdown" then
		bg = self.theme.Colors.GoldDeep
	end
	chip.BackgroundColor3 = bg
	self.possLabel.Text = text
	if snap.phase == "Countdown" then
		self.possLabel.TextColor3 = self.theme.Colors.White
	elseif team then
		self.possLabel.TextColor3 = self.theme.Colors.White
	else
		self.possLabel.TextColor3 = self.theme.Colors.Cream
	end
	self.possChipStroke.Transparency = 0.45
end

function Hud:applySnapshot(snap: any)
	if self.destroyed or type(snap) ~= "table" then
		return
	end
	self.snapshot = snap
	local theme = self.theme

	self.timerLabel.Text = formatClock(snap.clock or 0)
	self:setScores(snap.scores, nil)
	self:updatePossession(snap)

	local phase = snap.phase
	if phase == "Countdown" then
		self.resultPanel.Visible = false
		local n = math.max(1, math.ceil((snap.phaseRemaining or 0) - 0.001))
		if n ~= self.lastCountdownNumber then
			self.lastCountdownNumber = n
			self:showAnnounce(tostring(n), teamUpper(snap.kickoffTeam) .. " KICKOFF", theme.Colors.Gold, 0.8, 108)
		end
	else
		self.lastCountdownNumber = nil
		if phase == "MatchOver" then
			self.resultPanel.Visible = true
			local scores = snap.scores or { Blue = 0, Red = 0 }
			self.resultScore.Text = "BLUE " .. tostring(scores.Blue) .. "  –  " .. tostring(scores.Red) .. " RED"
			local remaining = math.max(1, math.ceil((snap.phaseRemaining or 0) - 0.001))
			self.resultNext.Text = "NEXT MATCH IN " .. tostring(remaining) .. "s"
		else
			self.resultPanel.Visible = false
		end
	end

	if self.flashUntil <= os.clock() then
		self:updateTip()
	end
end

-- --------------------------------------------------------------- announce ----

function Hud:applyAnnounceVisibility(mainAlpha: number, subAlpha: number)
	self.announceMain.TextTransparency = mainAlpha
	self.announceSub.TextTransparency = subAlpha
	self.announceMainStroke.Transparency = math.min(1, mainAlpha + 0.05)
	self.announceSubStroke.Transparency = math.min(1, subAlpha + 0.15)
end

function Hud:showAnnounce(mainText: string, subText: string, color: Color3, hold: number, mainSize: number?)
	self.announceToken += 1
	local token = self.announceToken
	for _, t in ipairs(self.announceTweens) do
		pcall(function()
			t:Cancel()
		end)
	end
	self.announceTweens = {}

	local box = self.announceBox
	box.Visible = true
	self.announceMain.Text = mainText
	self.announceMain.TextColor3 = color or self.theme.Colors.White
	self.announceMain.TextSize = mainSize or 112
	self.announceSub.Text = subText or ""
	self.announceSub.TextColor3 = self.theme.Colors.Gold
	self:applyAnnounceVisibility(0, 0)

	self.announceScale.Scale = 0.4
	local t1 = tween(self.announceScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	table.insert(self.announceTweens, t1)

	task.delay(hold, function()
		if self.destroyed or self.announceToken ~= token then
			return
		end
		local tMain = tween(self.announceMain, 0.3, { TextTransparency = 1 })
		local tSub = tween(self.announceSub, 0.3, { TextTransparency = 1 })
		local tMainStroke = tween(self.announceMainStroke, 0.3, { Transparency = 1 })
		local tSubStroke = tween(self.announceSubStroke, 0.3, { Transparency = 1 })
		table.insert(self.announceTweens, tMain)
		table.insert(self.announceTweens, tSub)
		table.insert(self.announceTweens, tMainStroke)
		table.insert(self.announceTweens, tSubStroke)
		tSub.Completed:Connect(function()
			if not self.destroyed and self.announceToken == token then
				box.Visible = false
			end
		end)
	end)
end

-- ------------------------------------------------------------------- tips ----

function Hud:updateTip()
	if self.destroyed then
		return
	end
	local text = "GET READY"
	local ring = false
	if self.spectating then
		text = "TEAMS ARE FULL — YOU'LL JOIN WHEN A SLOT OPENS"
	elseif not self.snapshot then
		text = "JOINING THE MATCH…"
	else
		local snap = self.snapshot
		local myTeam = self.assignment.team
		local phase = snap.phase
		local touch = self.touchMode
		local passHint = if touch then "TAP PASS" else "SPACE"
		if phase == "Countdown" then
			text = "GET READY  •  " .. teamUpper(snap.kickoffTeam) .. " KICKS OFF"
		elseif phase == "GoalPause" then
			text = "GOAL!  •  RESETTING FOR KICKOFF…"
		elseif phase == "MatchOver" then
			text = "FULL TIME  •  NEXT MATCH STARTING SOON"
		elseif phase == "Playing" then
			local ball = snap.ball or {}
			local enemyZone = if myTeam == "Blue" then "RED ZONE" else "BLUE ZONE"
			if ball.carrierId == self.localId then
				text = "RUN TO THE " .. enemyZone .. "  •  " .. passHint .. " TO PASS"
			elseif ball.carrierId ~= nil and ball.team == myTeam then
				text = "SUPPORT THE CARRIER  •  GET OPEN AHEAD OF THE BALL"
			elseif ball.carrierId ~= nil and ball.team and ball.team ~= myTeam then
				text = "TOUCH THE CARRIER TO STEAL THE BALL!"
			elseif ball.inFlight then
				if ball.flightTeam == myTeam then
					text = "MOVE ONTO THE PASS TO CATCH IT!"
				else
					text = "CUT OUT THE PASS!"
				end
			else
				text = "GRAB THE LOOSE BALL!"
				ring = true
			end
		end
	end
	self.tipLabel.Text = text
	self.tipPill.BackgroundColor3 = self.theme.Colors.Navy
	self.tipPill.BackgroundTransparency = 0.18
	self.tipStroke.Color = self.theme.Colors.Gold
	self.tipStroke.Transparency = 0.55
	self.tipLabel.TextColor3 = self.theme.Colors.White
	self.tipRingActive = ring
end

function Hud:flashTip(text: string, color: Color3?)
	self.flashUntil = os.clock() + 1.35
	self.flashText = text
	self.flashColor = color or self.theme.Colors.Gold
	self.tipLabel.Text = text
	self.tipPill.BackgroundColor3 = self.flashColor
	self.tipPill.BackgroundTransparency = 0.04
	self.tipStroke.Color = self.theme.Colors.White
	self.tipStroke.Transparency = 0.35
	self.tipLabel.TextColor3 = self.theme.Colors.DeepNavy
end

-- ----------------------------------------------------------------- events ----

function Hud:handleEvent(event: any)
	if self.destroyed or type(event) ~= "table" then
		return
	end
	local theme = self.theme
	local kind = event.type
	if kind == "go" then
		self:showAnnounce("GO!", teamUpper(event.kickoffTeam) .. " BALL", theme.Colors.Lime, 0.7, 112)
	elseif kind == "kickoff" then
		self:showAnnounce("GO!", teamUpper(event.team) .. " RESTART", theme.Colors.Lime, 0.8, 92)
	elseif kind == "goal" then
		local color = if event.team == "Blue" then theme.Team.Blue.Light else theme.Team.Red.Light
		local scores = event.scores or { Blue = 0, Red = 0 }
		self:setScores(scores, event.team)
		self:showAnnounce("GOAL!", teamUpper(event.team) .. " SCORES  •  " .. tostring(scores.Blue) .. " – " .. tostring(scores.Red), color, 1.55, 118)
		self:flashTip(teamUpper(event.team) .. " SCORES!", color)
	elseif kind == "match_end" then
		local scores = event.scores or { Blue = 0, Red = 0 }
		self:setScores(scores, nil)
		local main = "DRAW!"
		local color = theme.Colors.Gold
		if event.winner == "Blue" then
			main = "BLUE WINS!"
			color = theme.Team.Blue.Light
		elseif event.winner == "Red" then
			main = "RED WINS!"
			color = theme.Team.Red.Light
		end
		self:showAnnounce(main, "BLUE " .. tostring(scores.Blue) .. " – " .. tostring(scores.Red) .. " RED  •  NEXT MATCH SOON", color, 4.2, 104)
		self.resultPanel.Visible = true
		self.resultScore.Text = "BLUE " .. tostring(scores.Blue) .. "  –  " .. tostring(scores.Red) .. " RED"
		self.resultNext.Text = "NEXT MATCH IN " .. tostring(self.config.Match.MatchOverSeconds) .. "s"
	elseif kind == "pass_fail" then
		self:flashTip("NO TEAMMATE OPEN  •  KEEP RUNNING!", theme.Colors.Gold)
	elseif kind == "steal" then
		if event.playerId == self.localId then
			self:flashTip("STEAL!  •  YOU HAVE THE BALL", theme.Colors.Lime)
		elseif event.fromId == self.localId then
			self:flashTip("BALL STOLEN  •  CHASE THEM DOWN!", theme.Team.Red.Light)
		end
	elseif kind == "intercept" then
		if event.playerId == self.localId then
			self:flashTip("INTERCEPTED!  •  TURN ATTACK!", theme.Colors.Lime)
		end
	elseif kind == "catch" then
		if event.playerId == self.localId then
			self:flashTip("CAUGHT IT!", theme.Colors.Lime)
		end
	end
end

-- ------------------------------------------------------------ interactions ---

function Hud:onPassPressed()
	if self.spectating or not self.input then
		return
	end
	self.input:triggerPass()
	tween(self.passScale, 0.16, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

-- --------------------------------------------------------------- per frame ---

function Hud:updateMarkers()
	local snap = self.snapshot
	local you = self.youMarker
	local ballM = self.ballMarker
	local cam = workspace.CurrentCamera
	if self.spectating or not snap or not cam or snap.entities == nil then
		you.Visible = false
		ballM.Visible = false
		return
	end
	local byId: { [string]: any } = {}
	for _, e in ipairs(snap.entities) do
		byId[e.id] = e
	end
	local scale = self.markerScale or 1
	local function place(marker: Frame, entity: any, lift: number)
		if not entity then
			marker.Visible = false
			return
		end
		local vp, onScreen = cam:WorldToViewportPoint(Vector3.new(entity.x, 0.2, entity.z))
		if onScreen and vp.Z > 0 then
			marker.Visible = true
			marker.Position = UDim2.fromOffset(vp.X, vp.Y - lift * scale)
		else
			marker.Visible = false
		end
	end

	local mine = byId[self.localId]
	if mine then
		you.Size = UDim2.fromOffset(50 * scale, 22 * scale)
		place(you, mine, 26)
	else
		you.Visible = false
	end

	local carrierId = snap.ball and snap.ball.carrierId
	if carrierId ~= nil and carrierId ~= self.localId then
		local carrier = byId[carrierId]
		ballM.Size = UDim2.fromOffset(54 * scale, 20 * scale)
		place(ballM, carrier, 26)
	else
		ballM.Visible = false
	end
end

function Hud:updatePassButton()
	local input = self.input
	if not input then
		return
	end
	local ready = input:getPassReadiness()
	if ready < 0.999 then
		self.passCool.Visible = true
		self.passCoolScale.Scale = math.max(0.02, ready)
		self.passCool.BackgroundTransparency = 0.3
	else
		self.passCool.Visible = false
	end
	self.passDim.Visible = not self.spectating and not input.canPass
end

function Hud:updateJoystick()
	local base = self.joyBase
	local knob = self.joyKnob
	if not self.touchMode or self.spectating or not self.input then
		return
	end
	local j = self.input.joystick
	if j.active then
		base.AnchorPoint = Vector2.new(0.5, 0.5)
		base.Position = UDim2.fromOffset(j.originX, j.originY)
		base.BackgroundTransparency = 0.38
		self.joyBaseStroke.Transparency = 0.12
		knob.Position = UDim2.new(0.5, j.dx, 0.5, j.dy)
	else
		base.AnchorPoint = Vector2.new(0.5, 1)
		base.Position = UDim2.new(0, 118, 1, -34)
		base.BackgroundTransparency = 0.58
		self.joyBaseStroke.Transparency = 0.35
		knob.Position = UDim2.fromScale(0.5, 0.5)
	end
end

function Hud:onRender()
	if self.destroyed then
		return
	end
	local now = os.clock()
	if self.flashUntil > 0 and now >= self.flashUntil then
		self.flashUntil = 0
		self.flashText = nil
		self:updateTip()
	end
	self:updatePassButton()
	self:updateJoystick()
	self:updateMarkers()
end

function Hud:destroy()
	if self.destroyed then
		return
	end
	self.destroyed = true
	if self.renderConn then
		self.renderConn:Disconnect()
	end
	if self.viewportConn then
		self.viewportConn:Disconnect()
	end
	if self.gui then
		self.gui:Destroy()
	end
	if self.worldGui then
		self.worldGui:Destroy()
	end
end

return Hud
