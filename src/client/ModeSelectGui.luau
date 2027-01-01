--!strict
-- BALL HUNT — Matchmaking Hall mode selection overlay (Reference 5 bottom-left).
-- Shown while the local player is inside the navy neon hall. A centered navy
-- header panel ("Select Match Mode" + gold trophy), five tall blue-framed mode
-- cards (1 vs 1 .. 5 vs 5) showing cat faces, live queue counts and status,
-- a JOIN / LEAVE QUEUE button on each, and a red Back button below the cards.
-- Queue data comes straight from the server State payload (`queues[1..5]` from
-- Matchmaking.getAllInfo).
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

local NAVY = Color3.fromRGB(10, 20, 48)
local NAVY_PANEL = Color3.fromRGB(13, 30, 78)
local NAVY_PANEL_DARK = Color3.fromRGB(8, 18, 52)
-- Reference 5 bottom-left: cards are a bright royal-blue glass gradient with a
-- saturated cyan border so they read against the navy hall.
local CARD_TOP = Color3.fromRGB(58, 128, 255)
local CARD_MID = Color3.fromRGB(30, 84, 214)
local CARD_BOTTOM = Color3.fromRGB(14, 42, 142)
local WHITE = Color3.fromRGB(255, 252, 243)
local CREAM = Color3.fromRGB(255, 240, 208)
local GOLD = Color3.fromRGB(255, 201, 64)
local CYAN = Color3.fromRGB(82, 228, 255)
local BLUE = Color3.fromRGB(40, 104, 244)
local BLUE_LIGHT = Color3.fromRGB(96, 168, 255)
local RED = Color3.fromRGB(226, 58, 62)
local DIM_TEXT = Color3.fromRGB(216, 232, 255)
local DISABLED = Color3.fromRGB(72, 86, 122)
local NEON_FRAME = Color3.fromRGB(104, 220, 255)

local MODE_STYLE = {
	{ mode = 1, title = "1 vs 1", sub = "DUEL", color = Color3.fromRGB(70, 225, 255) },
	{ mode = 2, title = "2 vs 2", sub = "DOUBLE UP", color = Color3.fromRGB(96, 156, 255) },
	{ mode = 3, title = "3 vs 3", sub = "TRIPLE THREAT", color = Color3.fromRGB(255, 124, 212) },
	{ mode = 4, title = "4 vs 4", sub = "QUAD SQUAD", color = Color3.fromRGB(255, 204, 76) },
	{ mode = 5, title = "5 vs 5", sub = "FULL HOUSE", color = Color3.fromRGB(154, 240, 96) },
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

	-- -------------------------------------------------------- header panel ----
	self.header = new("Frame", {
		Name = "Header",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 60),
		Size = UDim2.fromOffset(520, 78),
		BackgroundColor3 = NAVY_PANEL,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, self.root)
	new("UICorner", { CornerRadius = UDim.new(0, 22) }, self.header)
	addStroke(self.header, NEON_FRAME, 3.5)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 52, 124)),
			ColorSequenceKeypoint.new(0.5, NAVY_PANEL),
			ColorSequenceKeypoint.new(1, NAVY_PANEL_DARK),
		}),
		Rotation = 90,
	}, self.header)
	self.trophyIcon = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "trophy",
		name = "Trophy",
		parent = self.header,
		fallbackColor = GOLD,
		fallbackText = "T",
	})
	self.trophyIcon.ScaleType = Enum.ScaleType.Fit
	self.trophyIcon.AnchorPoint = Vector2.new(0, 0.5)
	self.trophyIcon.Position = UDim2.new(0, 30, 0.5, 0)
	self.trophyIcon.Size = UDim2.fromOffset(56, 56)
	self.trophyIcon.ZIndex = 4
	self.title = new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 102, 0.5, 0),
		Size = UDim2.new(1, -126, 1, 0),
		Font = Theme.Fonts.Display,
		Text = "Select Match Mode",
		TextColor3 = WHITE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	}, self.header)
	addStroke(self.title, NAVY, 3)
	self.trophyShine = new("Frame", {
		Name = "HeaderShine",
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.new(1, -28, 0, 14),
		ZIndex = 4,
	}, self.header)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, self.trophyShine)

	-- ----------------------------------------------------------- back button --
	self.backButton = new("TextButton", {
		Name = "BackToPlaza",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 502),
		Size = UDim2.fromOffset(224, 62),
		BackgroundColor3 = RED,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		ZIndex = 3,
	}, self.root)
	new("UICorner", { CornerRadius = UDim.new(0, 20) }, self.backButton)
	addStroke(self.backButton, Color3.fromRGB(104, 16, 22), 4)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 110, 104)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(232, 62, 64)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 28, 36)),
		}),
		Rotation = 90,
	}, self.backButton)
	local backRim = new("Frame", {
		Name = "Rim",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, -8),
		ZIndex = 3,
	}, self.backButton)
	new("UICorner", { CornerRadius = UDim.new(0, 16) }, backRim)
	addStroke(backRim, Color3.fromRGB(255, 255, 255), 2, 0.68)
	self.backIcon = SpriteFactory.newImageLabel({
		kind = "icon",
		key = "back",
		name = "BackIcon",
		parent = self.backButton,
		fallbackColor = WHITE,
		fallbackText = "<",
	})
	self.backIcon.ScaleType = Enum.ScaleType.Fit
	self.backIcon.AnchorPoint = Vector2.new(0, 0.5)
	self.backIcon.Position = UDim2.new(0, 34, 0.5, 0)
	self.backIcon.Size = UDim2.fromOffset(42, 42)
	self.backIcon.ZIndex = 5
	self.backLabel = new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 88, 0.5, 0),
		Size = UDim2.new(1, -110, 1, 0),
		Font = Theme.Fonts.Display,
		Text = "Back",
		TextColor3 = WHITE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
	}, self.backButton)
	addStroke(self.backLabel, Color3.fromRGB(96, 14, 20), 3.5)
	self.backButton.Activated:Connect(function()
		if self.callbacks.onBack then
			self.callbacks.onBack()
		end
	end)

	-- ---------------------------------------------------------------- cards ----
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
	card.mode = style.mode

	local frame = new("Frame", {
		Name = "Card_" .. style.mode .. "v" .. style.mode,
		BackgroundColor3 = CARD_BOTTOM,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = false,
		ZIndex = 2,
	}, self.root)
	card.frame = frame
	new("UICorner", { CornerRadius = UDim.new(0, 20) }, frame)
	card.stroke = addStroke(frame, NEON_FRAME, 3.5)
	-- Deep-blue glass gradient (lighter at the top like the reference cards).
	local grad = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, CARD_TOP),
			ColorSequenceKeypoint.new(0.5, CARD_MID),
			ColorSequenceKeypoint.new(1, CARD_BOTTOM),
		}),
		Rotation = 90,
	}, frame)
	card.grad = grad
	-- Bright inner line for the neon-glass look.
	local inner = new("Frame", {
		Name = "InnerLine",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -12, 1, -12),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, frame)
	new("UICorner", { CornerRadius = UDim.new(0, 15) }, inner)
	addStroke(inner, Color3.fromRGB(140, 220, 255), 2, 0.62)

	-- Small mode-colour accent bar at the top.
	card.strip = new("Frame", {
		Name = "Strip",
		BackgroundColor3 = style.color,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -88, 0, 6),
		ZIndex = 4,
	}, frame)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, card.strip)

	card.title = new("TextLabel", {
		Name = "ModeTitle",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = style.title,
		TextColor3 = WHITE,
		TextScaled = true,
		ZIndex = 4,
	}, frame)
	addStroke(card.title, Color3.fromRGB(8, 20, 60), 3.5)

	card.sub = new("TextLabel", {
		Name = "ModeSub",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = style.sub,
		TextColor3 = style.color,
		TextScaled = true,
		ZIndex = 4,
	}, frame)

	-- Cat faces: one per player slot, blue side first then red side.
	local slots = style.mode * 2
	local blueCount = math.ceil(slots / 2)
	card.faces = {}
	for i = 1, slots do
		local team = if i <= blueCount then "Blue" else "Red"
		local face = SpriteFactory.newImageLabel({
			kind = "icon",
			key = if team == "Blue" then "cat_face_blue" else "cat_face_red",
			name = "Face" .. i,
			parent = frame,
			fallbackColor = if team == "Blue" then Color3.fromRGB(40, 104, 244) else Color3.fromRGB(232, 68, 62),
			fallbackText = if team == "Blue" then "B" else "R",
		})
		face.ScaleType = Enum.ScaleType.Fit
		face.ZIndex = 4
		card.faces[i] = face
	end

	card.count = new("TextLabel", {
		Name = "Count",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Display,
		Text = "0 / 2",
		TextColor3 = WHITE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	}, frame)
	addStroke(card.count, Color3.fromRGB(6, 14, 40), 2.5)

	card.status = new("TextLabel", {
		Name = "Status",
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Bold,
		Text = "OPEN - be the first to join!",
		TextColor3 = DIM_TEXT,
		TextScaled = false,
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 4,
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
		ZIndex = 4,
	}, frame)
	card.button = btn
	new("UICorner", { CornerRadius = UDim.new(0, 15) }, btn)
	card.buttonStroke = addStroke(btn, Color3.fromRGB(8, 26, 84), 3)
	card.buttonGrad = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, BLUE_LIGHT),
			ColorSequenceKeypoint.new(0.45, BLUE),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 54, 170)),
		}),
		Rotation = 90,
	}, btn)
	local pad = new("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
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
		-- Header below the top bar, then five stacked rows and the Back button.
		self.header.Position = UDim2.new(0.5, 0, 0, 74)
		self.header.Size = UDim2.fromOffset(620, 76)
		self.trophyIcon.Position = UDim2.new(0, 34, 0.5, 0)
		self.trophyIcon.Size = UDim2.fromOffset(52, 52)
		self.title.Position = UDim2.new(0, 100, 0.5, 0)
		self.title.Size = UDim2.new(1, -124, 1, 0)
		local cardW, cardH = 672, 152
		for i, card in ipairs(self.cards) do
			card.frame.Position = UDim2.fromOffset(24, 166 + (i - 1) * (cardH + 12))
			card.frame.Size = UDim2.fromOffset(cardW, cardH)
			card.strip.Position = UDim2.fromOffset(0, 0)
			card.strip.Size = UDim2.new(0, 8, 1, 0)
			card.title.Position = UDim2.fromOffset(26, 12)
			card.title.Size = UDim2.fromOffset(150, 46)
			card.title.TextXAlignment = Enum.TextXAlignment.Left
			card.sub.Position = UDim2.fromOffset(26, 58)
			card.sub.Size = UDim2.fromOffset(150, 18)
			card.sub.TextXAlignment = Enum.TextXAlignment.Left
			-- Faces sit on the left under the title.
			local n = #card.faces
			local face = if n <= 3 then 44 else 36
			local gap = 4
			local total = n * face + (n - 1) * gap
			local startX = 26
			for j, f in ipairs(card.faces) do
				f.AnchorPoint = Vector2.new(0, 0)
				f.Position = UDim2.fromOffset(startX + (j - 1) * (face + gap), 92)
				f.Size = UDim2.fromOffset(face, face)
			end
			card.count.AnchorPoint = Vector2.new(1, 0)
			card.count.Position = UDim2.new(1, -26, 0, 10)
			card.count.Size = UDim2.fromOffset(190, 30)
			card.count.TextXAlignment = Enum.TextXAlignment.Right
			card.status.AnchorPoint = Vector2.new(0, 0)
			card.status.Position = UDim2.fromOffset(26 + math.min(total, 220) + 16, 14)
			card.status.Size = UDim2.fromOffset(170, 64)
			card.status.TextSize = 15
			card.status.TextXAlignment = Enum.TextXAlignment.Left
			card.button.AnchorPoint = Vector2.new(1, 0.5)
			card.button.Position = UDim2.new(1, -22, 0.5, 14)
			card.button.Size = UDim2.fromOffset(182, 62)
		end
		self.backButton.AnchorPoint = Vector2.new(0.5, 0)
		self.backButton.Position = UDim2.new(0.5, 0, 0, 1048)
		self.backButton.Size = UDim2.fromOffset(250, 66)
		self.backIcon.Position = UDim2.new(0, 40, 0.5, 0)
		self.backIcon.Size = UDim2.fromOffset(44, 44)
		self.backLabel.Position = UDim2.new(0, 96, 0.5, 0)
		self.backLabel.Size = UDim2.new(1, -118, 1, 0)
	else
		-- Landscape: centered header panel, five tall cards, red Back below.
		self.header.Position = UDim2.new(0.5, 0, 0, 42)
		self.header.Size = UDim2.fromOffset(540, 76)
		self.trophyIcon.Position = UDim2.new(0, 28, 0.5, 0)
		self.trophyIcon.Size = UDim2.fromOffset(54, 54)
		self.title.Position = UDim2.new(0, 96, 0.5, 0)
		self.title.Size = UDim2.new(1, -120, 1, 0)
		local cardW, cardH, gap = 208, 336, 22
		local total = 5 * cardW + 4 * gap
		local startX = (1280 - total) * 0.5
		for i, card in ipairs(self.cards) do
			card.frame.Position = UDim2.fromOffset(startX + (i - 1) * (cardW + gap), 138)
			card.frame.Size = UDim2.fromOffset(cardW, cardH)
			card.strip.Position = UDim2.fromOffset(54, 0)
			card.strip.Size = UDim2.new(1, -108, 0, 6)
			card.title.Position = UDim2.fromOffset(8, 18)
			card.title.Size = UDim2.fromOffset(cardW - 16, 52)
			card.title.TextXAlignment = Enum.TextXAlignment.Center
			card.sub.Position = UDim2.fromOffset(8, 70)
			card.sub.Size = UDim2.fromOffset(cardW - 16, 18)
			card.sub.TextXAlignment = Enum.TextXAlignment.Center
			local n = #card.faces
			local face = if n <= 2 then 54 elseif n == 3 then 46 elseif n == 4 then 40 else 34
			local fgap = if n >= 5 then 2 else 6
			local totalFaces = n * face + (n - 1) * fgap
			local fx0 = (cardW - totalFaces) * 0.5
			-- Blue faces cluster left, red faces cluster right (small gap between teams).
			local blueN = math.ceil(n / 2)
			for j, f in ipairs(card.faces) do
				local col = if j <= blueN then j - 1 else j - 1
				local x = fx0 + col * (face + fgap) + (if j > blueN then 4 else 0)
				f.AnchorPoint = Vector2.new(0, 0)
				f.Position = UDim2.fromOffset(x, 96)
				f.Size = UDim2.fromOffset(face, face)
			end
			card.count.Position = UDim2.fromOffset(8, 156)
			card.count.Size = UDim2.fromOffset(cardW - 16, 32)
			card.count.TextXAlignment = Enum.TextXAlignment.Center
			card.status.AnchorPoint = Vector2.new(0, 0)
			card.status.Position = UDim2.fromOffset(14, 194)
			card.status.Size = UDim2.fromOffset(cardW - 28, 54)
			card.status.TextSize = 14
			card.status.TextXAlignment = Enum.TextXAlignment.Center
			card.button.AnchorPoint = Vector2.new(0, 0)
			card.button.Position = UDim2.fromOffset(14, cardH - 68)
			card.button.Size = UDim2.fromOffset(cardW - 28, 52)
		end
		self.backButton.AnchorPoint = Vector2.new(0.5, 0)
		self.backButton.Position = UDim2.new(0.5, 0, 0, 502)
		self.backButton.Size = UDim2.fromOffset(226, 62)
		self.backIcon.Position = UDim2.new(0, 34, 0.5, 0)
		self.backIcon.Size = UDim2.fromOffset(42, 42)
		self.backLabel.Position = UDim2.new(0, 88, 0.5, 0)
		self.backLabel.Size = UDim2.new(1, -110, 1, 0)
	end

	for _, card in ipairs(self.cards) do
		card.count.TextSize = if portrait then 28 else 30
	end
	self:_refreshVisuals()
end

function ModeSelectGui:_refreshVisuals()
	for _, card in ipairs(self.cards) do
		local info = self.queues and self.queues[card.mode]
		local queuedHere = self.queuedMode == card.mode
		local otherQueued = self.queuedMode ~= nil and not queuedHere
		card.disabled = otherQueued
		card.button.Text = if queuedHere then "LEAVE QUEUE" elseif otherQueued then "IN ANOTHER QUEUE" else "JOIN QUEUE"
		if queuedHere then
			card.button.BackgroundColor3 = RED
			card.buttonGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 116, 108)),
				ColorSequenceKeypoint.new(0.45, Color3.fromRGB(232, 62, 64)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 26, 34)),
			})
			card.buttonStroke.Color = Color3.fromRGB(96, 16, 22)
			card.stroke.Color = GOLD
			card.stroke.Transparency = 0
			card.status.TextColor3 = GOLD
			card.count.TextColor3 = GOLD
		elseif otherQueued then
			card.button.BackgroundColor3 = DISABLED
			card.buttonGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 124, 156)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(62, 74, 104)),
			})
			card.buttonStroke.Color = Color3.fromRGB(30, 40, 64)
			card.stroke.Color = NEON_FRAME
			card.stroke.Transparency = 0.6
			card.status.TextColor3 = DIM_TEXT
			card.count.TextColor3 = WHITE
		else
			card.button.BackgroundColor3 = BLUE
			card.buttonGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, BLUE_LIGHT),
				ColorSequenceKeypoint.new(0.45, BLUE),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 54, 170)),
			})
			card.buttonStroke.Color = Color3.fromRGB(8, 26, 84)
			card.stroke.Color = NEON_FRAME
			card.stroke.Transparency = 0.05
			card.status.TextColor3 = if info and (info.status == "ready" or info.status == "stadium_busy") then GOLD else DIM_TEXT
			card.count.TextColor3 = WHITE
		end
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
		local info = self.queues[card.mode]
		local countText, statusText = queueTexts(info)
		card.count.Text = countText
		card.status.Text = statusText
	end
	self:_refreshVisuals()
end

-- Called every frame (or at State rate) so the bot-fill countdown ticks down.
function ModeSelectGui:tick()
	if self.destroyed or not self.gui.Enabled then
		return
	end
	for _, card in ipairs(self.cards) do
		local info = self.queues[card.mode]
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
