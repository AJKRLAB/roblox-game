--!strict
-- BALL HUNT — Matchmaking Hall mode selection overlay (Reference B style).
-- Shown while the local player is inside the neon hall. One card per exact
-- mode (1v1 .. 5v5) showing live queue counts and status, with JOIN / LEAVE
-- QUEUE and a BACK TO PLAZA button. Queue data comes straight from the server
-- State payload (`queues[1..5]` from Matchmaking.getAllInfo).
--
-- Responsive: landscape (1280x720 design canvas) = row of 5 cards;
-- portrait (720x1280 design canvas) = vertical list of 5 rows. The canvas is
-- uniformly scaled with UIScale from the live viewport size.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local Theme = require(Shared.Theme)
local Config = require(Shared.Config)
local SpriteFactory = require(script.Parent.SpriteKit.SpriteFactory)

local ModeSelectGui = {}
ModeSelectGui.__index = ModeSelectGui

local NAVY = Color3.fromRGB(10, 20, 46)
local NAVY_CARD = Color3.fromRGB(16, 32, 70)
local NAVY_CARD_ACTIVE = Color3.fromRGB(24, 48, 100)
local WHITE = Color3.fromRGB(255, 252, 243)
local CREAM = Color3.fromRGB(255, 240, 208)
local GOLD = Color3.fromRGB(255, 201, 64)
local CYAN = Color3.fromRGB(82, 228, 255)
local BLUE = Color3.fromRGB(38, 108, 240)
local BLUE_LIGHT = Color3.fromRGB(84, 160, 255)
local RED = Color3.fromRGB(222, 62, 68)
local DIM_TEXT = Color3.fromRGB(196, 210, 238)
local DISABLED = Color3.fromRGB(72, 86, 122)

local MODE_STYLE = {
	{ mode = 1, title = "1v1", sub = "DUEL", color = Color3.fromRGB(70, 225, 255) },
	{ mode = 2, title = "2v2", sub = "DOUBLE UP", color = Color3.fromRGB(96, 156, 255) },
	{ mode = 3, title = "3v3", sub = "TRIPLE THREAT", color = Color3.fromRGB(255, 124, 212) },
	{ mode = 4, title = "4v4", sub = "QUAD SQUAD", color = Color3.fromRGB(255, 204, 76) },
	{ mode = 5, title = "5v5", sub = "FULL HOUSE", color = Color3.fromRGB(154, 240, 96) },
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

local function queueTexts(info: any): (string, string)
	if not info then
		return "0 / ?", "No queue data yet."
	end
	local capacity = info.capacity or 2
	local real = info.real or 0
	local count = string.format("%d / %d", real, capacity)
	local status = "OPEN - be the first to join!"
	if info.status == "waiting" then
		if info.secondsToBotFill ~= nil then
			status = string.format("Waiting for players - bots fill in %ds as [BOT]", math.max(0, math.ceil(info.secondsToBotFill)))
		else
			status = "Waiting for players..."
		end
	elseif info.status == "ready" then
		status = "Queue full - match starting!"
	elseif info.status == "stadium_busy" then
		status = "Stadium busy - this match is next!"
	end
	if (info.bots or 0) > 0 then
		count = string.format("%d / %d (+%d bot)", real, capacity, info.bots)
	end
	return count, status
end

function ModeSelectGui.new(callbacks: { [string]: any }?)
	local self = setmetatable({}, ModeSelectGui)
	self.callbacks = callbacks or {}
	self.destroyed = false
	self.queues = {}
	self.queuedMode = nil
	self.portrait = false
	self.cards = {}

	self.gui = new("ScreenGui", {
		Name = "BallHuntModeSelect",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 16,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))

	self.root = new("Frame", {
		Name = "Root",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1280, 720),
		BackgroundTransparency = 1,
	}, self.gui)
	self.rootScale = new("UIScale", { Scale = 1 }, self.root)

	-- Soft top/bottom gradient wash keeps text readable over the 3D hall.
	local wash = new("Frame", {
		Name = "Wash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 12, 34),
		BackgroundTransparency = 0.0,
		BorderSizePixel = 0,
		ZIndex = -2,
	}, self.gui)
	wash.Visible = false

	-- ------------------------------------------------------------- header ----
	self.backButton = new("TextButton", {
		Name = "BackToPlaza",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(24, 20),
		Size = UDim2.fromOffset(230, 56),
		BackgroundColor3 = NAVY_CARD,
		AutoButtonColor = false,
		Text = "BACK TO PLAZA",
		Font = Theme.Fonts.Bold,
		TextColor3 = CREAM,
		TextScaled = true,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, self.root)
	new("UICorner", { CornerRadius = UDim.new(0, 20) }, self.backButton)
	addStroke(self.backButton, CYAN, 2.5, 0.15)
	local backPad = new("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 18),
		PaddingRight = UDim.new(0, 18),
	}, self.backButton)
	backPad.Name = "Pad"
	self.backButton.Activated:Connect(function()
		if self.callbacks.onBack then
			self.callbacks.onBack()
		end
	end)

	self.title = new("TextLabel", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(620, 54),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "MATCHMAKING HALL",
		TextColor3 = CREAM,
		TextScaled = true,
		ZIndex = 3,
	}, self.root)
	addStroke(self.title, NAVY, 3.5)

	self.subtitle = new("TextLabel", {
		Name = "Subtitle",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 68),
		Size = UDim2.fromOffset(760, 26),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "Pick a mode: 1v1 - 5v5. Empty slots fill with labelled [BOT] players after a short wait.",
		TextColor3 = CYAN,
		TextScaled = true,
		ZIndex = 3,
	}, self.root)

	-- -------------------------------------------------------------- cards ----
	for i, style in ipairs(MODE_STYLE) do
		local card = self:_buildCard(i, style)
		table.insert(self.cards, card)
	end

	self._viewportConn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		self:relayout()
	end)
	self:relayout()
	return self
end

function ModeSelectGui:_buildCard(index: number, style: any): any
	local card = {}
	card.style = style

	local frame = new("Frame", {
		Name = "Card_" .. style.title,
		BackgroundColor3 = NAVY_CARD,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = false,
	}, self.root)
	card.frame = frame
	new("UICorner", { CornerRadius = UDim.new(0, 22) }, frame)
	card.stroke = addStroke(frame, style.color, 3, 0.25)

	card.strip = new("Frame", {
		Name = "Strip",
		BackgroundColor3 = style.color,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.new(1, 0, 0, 9),
	}, frame)

	card.title = new("TextLabel", {
		Name = "ModeTitle",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = style.title,
		TextColor3 = style.color,
		TextScaled = true,
	}, frame)
	addStroke(card.title, Color3.fromRGB(6, 14, 40), 3)

	card.sub = new("TextLabel", {
		Name = "ModeSub",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = style.sub,
		TextColor3 = CREAM,
		TextScaled = true,
	}, frame)

	card.blueFace = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "cat_face_blue",
		name = "BlueFace",
		parent = frame,
		fallbackColor = BLUE,
	})
	card.blueFace.ScaleType = Enum.ScaleType.Fit
	card.redFace = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "cat_face_red",
		name = "RedFace",
		parent = frame,
		fallbackColor = Color3.fromRGB(232, 68, 62),
	})
	card.redFace.ScaleType = Enum.ScaleType.Fit

	card.vs = new("TextLabel", {
		Name = "Vs",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "v",
		TextColor3 = GOLD,
		TextScaled = true,
	}, frame)

	card.count = new("TextLabel", {
		Name = "Count",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "0 / 2",
		TextColor3 = WHITE,
		TextScaled = true,
	}, frame)
	addStroke(card.count, Color3.fromRGB(6, 14, 40), 2.5)

	card.status = new("TextLabel", {
		Name = "Status",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Body,
		Text = "OPEN - be the first to join!",
		TextColor3 = DIM_TEXT,
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
	}, frame)

	local btn = new("TextButton", {
		Name = "JoinButton",
		BackgroundColor3 = BLUE,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Text = "JOIN QUEUE",
		Font = Theme.Fonts.Display,
		TextColor3 = WHITE,
		TextScaled = true,
	}, frame)
	card.button = btn
	new("UICorner", { CornerRadius = UDim.new(0, 16) }, btn)
	card.buttonStroke = addStroke(btn, Color3.fromRGB(8, 26, 84), 3)
	local pad = new("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
	}, btn)
	pad.Name = "Pad"
	btn.Activated:Connect(function()
		if card.disabled then
			return
		end
		if self.queuedMode == style.mode then
			if self.callbacks.onQueueLeave then
				self.callbacks.onQueueLeave()
			end
		else
			if self.callbacks.onQueueJoin then
				self.callbacks.onQueueJoin(style.mode)
			end
		end
	end)

	card.disabled = false
	return card
end

function ModeSelectGui:relayout()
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
	local portrait = vw < vh * 0.92
	self.portrait = portrait
	local dw, dh = if portrait then 720 else 1280, if portrait then 1280 else 720
	self.root.Size = UDim2.fromOffset(dw, dh)

	-- Safe area: this ScreenGui ignores the Roblox top bar inset, so centre the
	-- canvas inside the usable area below the top bar / inside notches.
	local topInset, bottomInset, leftInset, rightInset = 0, 0, 0, 0
	pcall(function()
		local a, b = GuiService:GetGuiInset()
		if typeof(a) == "Vector2" then
			topInset, leftInset = a.Y, a.X
		end
		if typeof(b) == "Vector2" then
			bottomInset, rightInset = b.Y, b.X
		end
	end)
	local availW = math.max(100, vw - leftInset - rightInset)
	local availH = math.max(100, vh - topInset - bottomInset)
	self.rootScale.Scale = math.min(availW / dw, availH / dh)
	self.root.Position = UDim2.fromOffset(leftInset + availW * 0.5, topInset + availH * 0.5)

	if portrait then
		-- Keep the header below the Roblox top bar (about 58 px on phones and
		-- in Studio), so the top-bar buttons never cover the Back button or title.
		self.backButton.Position = UDim2.fromOffset(24, 76)
		self.backButton.Size = UDim2.fromOffset(230, 58)
		self.title.Position = UDim2.fromOffset(360 - 320, 152)
		self.title.Size = UDim2.fromOffset(640, 58)
		self.subtitle.Position = UDim2.fromOffset(360 - 320, 214)
		self.subtitle.Size = UDim2.fromOffset(640, 46)
		self.subtitle.TextSize = 18
		self.subtitle.TextWrapped = true
		local cardW, cardH = 672, 178
		for i, card in ipairs(self.cards) do
			local x, y = 24, 272 + (i - 1) * 190
			card.frame.Position = UDim2.fromOffset(x, y)
			card.frame.Size = UDim2.fromOffset(cardW, cardH)
			card.strip.Position = UDim2.fromScale(0, 0)
			card.strip.Size = UDim2.new(0, 10, 1, 0)
			card.title.Position = UDim2.fromOffset(26, 14)
			card.title.Size = UDim2.fromOffset(170, 62)
			card.title.TextXAlignment = Enum.TextXAlignment.Left
			card.sub.Position = UDim2.fromOffset(28, 80)
			card.sub.Size = UDim2.fromOffset(170, 22)
			card.sub.TextXAlignment = Enum.TextXAlignment.Left
			card.blueFace.Position = UDim2.fromOffset(212, 22)
			card.blueFace.Size = UDim2.fromOffset(46, 46)
			card.vs.Position = UDim2.fromOffset(258, 28)
			card.vs.Size = UDim2.fromOffset(26, 32)
			card.redFace.Position = UDim2.fromOffset(284, 22)
			card.redFace.Size = UDim2.fromOffset(46, 46)
			card.count.Position = UDim2.fromOffset(212, 74)
			card.count.Size = UDim2.fromOffset(260, 30)
			card.count.TextXAlignment = Enum.TextXAlignment.Left
			card.status.Position = UDim2.fromOffset(212, 108)
			card.status.Size = UDim2.fromOffset(264, 56)
			card.status.TextXAlignment = Enum.TextXAlignment.Left
			card.button.AnchorPoint = Vector2.new(1, 0.5)
			card.button.Position = UDim2.new(1, -22, 0.5, 0)
			card.button.Size = UDim2.fromOffset(162, 64)
		end
	else
		-- Landscape: the Roblox top-bar buttons sit in the top-left corner, so
		-- the header row starts below them (y = 70) instead of at the very top.
		self.backButton.Position = UDim2.fromOffset(24, 74)
		self.backButton.Size = UDim2.fromOffset(220, 54)
		self.title.Position = UDim2.fromOffset(640 - 300, 70)
		self.title.Size = UDim2.fromOffset(600, 52)
		self.subtitle.Position = UDim2.fromOffset(640 - 400, 128)
		self.subtitle.Size = UDim2.fromOffset(800, 26)
		self.subtitle.TextSize = 16
		self.subtitle.TextWrapped = false
		local cardW, cardH = 236, 282
		for i, card in ipairs(self.cards) do
			local x, y = 20 + (i - 1) * 248, 410
			card.frame.Position = UDim2.fromOffset(x, y)
			card.frame.Size = UDim2.fromOffset(cardW, cardH)
			card.strip.Position = UDim2.fromScale(0, 0)
			card.strip.Size = UDim2.new(1, 0, 0, 9)
			card.title.Position = UDim2.fromOffset(0, 16)
			card.title.Size = UDim2.fromOffset(cardW, 60)
			card.title.TextXAlignment = Enum.TextXAlignment.Center
			card.sub.Position = UDim2.fromOffset(0, 78)
			card.sub.Size = UDim2.fromOffset(cardW, 22)
			card.sub.TextXAlignment = Enum.TextXAlignment.Center
			card.blueFace.Position = UDim2.fromOffset(34, 108)
			card.blueFace.Size = UDim2.fromOffset(40, 40)
			card.vs.Position = UDim2.fromOffset(cardW * 0.5 - 14, 114)
			card.vs.Size = UDim2.fromOffset(28, 28)
			card.redFace.Position = UDim2.fromOffset(cardW - 74, 108)
			card.redFace.Size = UDim2.fromOffset(40, 40)
			card.count.Position = UDim2.fromOffset(0, 152)
			card.count.Size = UDim2.fromOffset(cardW, 30)
			card.count.TextXAlignment = Enum.TextXAlignment.Center
			card.status.Position = UDim2.fromOffset(12, 186)
			card.status.Size = UDim2.fromOffset(cardW - 24, 42)
			card.status.TextXAlignment = Enum.TextXAlignment.Center
			card.button.AnchorPoint = Vector2.new(0, 0)
			card.button.Position = UDim2.fromOffset(14, cardH - 54)
			card.button.Size = UDim2.fromOffset(cardW - 28, 40)
		end
	end

	-- Font scaling is based on the design-space text box, so TextScaled labels
	-- are already proportional. Keep per-card button text readable.
	for _, card in ipairs(self.cards) do
		card.status.TextSize = if portrait then 17 else 14
		card.count.TextSize = if portrait then 28 else 26
	end
end

-- ------------------------------------------------------------------ state ----

function ModeSelectGui:setState(queues: any, queuedMode: number?)
	if self.destroyed then
		return
	end
	self.queues = queues or {}
	self.queuedMode = queuedMode
	for _, card in ipairs(self.cards) do
		local mode = card.style.mode
		local info = self.queues[mode]
		local countText, statusText = queueTexts(info)
		card.count.Text = countText
		card.status.Text = statusText
		local queuedHere = queuedMode == mode
		local otherQueued = queuedMode ~= nil and not queuedHere
		card.disabled = otherQueued
		card.button.Text = if queuedHere then "LEAVE QUEUE" elseif otherQueued then "IN ANOTHER QUEUE" else "JOIN QUEUE"
		if queuedHere then
			card.button.BackgroundColor3 = RED
			card.buttonStroke.Color = Color3.fromRGB(90, 16, 22)
			card.stroke.Color = GOLD
			card.stroke.Transparency = 0
			card.frame.BackgroundColor3 = NAVY_CARD_ACTIVE
			card.status.TextColor3 = GOLD
		elseif otherQueued then
			card.button.BackgroundColor3 = DISABLED
			card.buttonStroke.Color = Color3.fromRGB(30, 40, 64)
			card.stroke.Color = card.style.color
			card.stroke.Transparency = 0.55
			card.frame.BackgroundColor3 = NAVY_CARD
			card.status.TextColor3 = DIM_TEXT
		else
			card.button.BackgroundColor3 = BLUE
			card.buttonStroke.Color = Color3.fromRGB(8, 26, 84)
			card.stroke.Color = card.style.color
			card.stroke.Transparency = 0.25
			card.frame.BackgroundColor3 = NAVY_CARD
			card.status.TextColor3 = if info and (info.status == "ready" or info.status == "stadium_busy")
				then GOLD
				else DIM_TEXT
		end
	end
end

-- Called every frame (or at State rate) so the bot-fill countdown ticks down.
function ModeSelectGui:tick()
	if self.destroyed or not self.gui.Enabled then
		return
	end
	for _, card in ipairs(self.cards) do
		local info = self.queues[card.style.mode]
		if info and info.status == "waiting" and info.secondsToBotFill ~= nil then
			card.status.Text = string.format(
				"Waiting for players - bots fill in %ds as [BOT]",
				math.max(0, math.ceil(info.secondsToBotFill))
			)
		end
	end
end

function ModeSelectGui:show()
	if self.destroyed then
		return
	end
	self.gui.Enabled = true
	self:relayout()
end

function ModeSelectGui:hide()
	if self.destroyed then
		return
	end
	self.gui.Enabled = false
end

function ModeSelectGui:isVisible(): boolean
	return not self.destroyed and self.gui.Enabled
end

function ModeSelectGui:destroy()
	if self.destroyed then
		return
	end
	self.destroyed = true
	if self._viewportConn then
		self._viewportConn:Disconnect()
	end
	self.gui:Destroy()
end

return ModeSelectGui
