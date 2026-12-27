-- BALL HUNT — client-side feedback: built-in Studio sounds, goal confetti,
-- floating event labels, goal flash and a pass trail on the ball.
-- No uploaded audio or image assets are used; every sound is optional and
-- wrapped in pcall so a missing file can never break gameplay.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local SpriteFactory = require(script.Parent.SpriteKit.SpriteFactory)

local Effects = {}
Effects.__index = Effects

-- Every file below was verified to exist in the installed Studio's
-- content/sounds folder. See TESTING.md.
Effects.Sounds = {
	go = { file = "action_get_up.mp3", volume = 0.42, pitch = 1.35 },
	kickoff = { file = "action_jump.mp3", volume = 0.32, pitch = 0.95 },
	pass = { file = "action_jump.mp3", volume = 0.3, pitch = 1.55 },
	catch = { file = "action_jump_land.mp3", volume = 0.42, pitch = 1.25 },
	intercept = { file = "action_get_up.mp3", volume = 0.38, pitch = 1.2 },
	steal = { file = "impact_explosion_03.mp3", volume = 0.22, pitch = 1.7 },
	bounce = { file = "action_falling.ogg", volume = 0.22, pitch = 1.45 },
	goal = { file = "impact_explosion_03.mp3", volume = 0.5, pitch = 1.05 },
	goalCheer = { file = "action_jump.mp3", volume = 0.5, pitch = 0.8 },
	countdown = { file = "action_footsteps_plastic.mp3", volume = 0.28, pitch = 1.3 },
	final = { file = "action_jump.mp3", volume = 0.45, pitch = 0.7 },
	drop = { file = "action_falling.ogg", volume = 0.28, pitch = 1.05 },
	deny = { file = "volume_slider.ogg", volume = 0.28, pitch = 1.45 },
	loose = { file = "action_falling.ogg", volume = 0.16, pitch = 1.25 },
}

function Effects.new(config: any, theme: any, localId: string)
	local self = setmetatable({}, Effects)
	self.config = config
	self.theme = theme
	self.localId = localId
	self.destroyed = false
	self.lastCountdown = nil
	self.lastResetCount = nil
	self.lastBounceSound = 0
	self.stars = {}
	self.starT0 = nil
	self.starSeeds = {}
	self.trail = nil
	self.soundEnabled = true
	self.snapshot = nil
	self.zOffset = 0

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "BallHuntFx"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 12
	gui.Parent = playerGui
	self.gui = gui

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui
	self.root = root

	return self
end

-- Optional pass/kick trail handed in by the world renderer; Effects toggles it
-- on/off while the ball is flying in a live match.
function Effects:setTrail(trail: Trail?)
	self.trail = trail
end

-- World-space Z shift for floating labels (stadium sits at Config.Arena.Origin.z).
function Effects:setZoneOffset(zOffset: number)
	self.zOffset = zOffset or 0
end

function Effects:setSoundEnabled(enabled: boolean)
	self.soundEnabled = enabled == true
end

-- ----------------------------------------------------------------- sounds ----

function Effects:playSound(key: string, volumeScale: number?)
	if not self.soundEnabled then
		return
	end
	local entry = Effects.Sounds[key]
	if not entry then
		return
	end
	local scale = volumeScale or 1
	pcall(function()
		local s = Instance.new("Sound")
		s.Name = "BH_" .. key
		s.SoundId = "rbxasset://sounds/" .. entry.file
		s.Volume = math.clamp(entry.volume * scale, 0, 2)
		s.PlaybackSpeed = entry.pitch
		s.Parent = SoundService
		s.Ended:Connect(function()
			s:Destroy()
		end)
		local localPlayed = pcall(function()
			SoundService:PlayLocalSound(s)
		end)
		if not localPlayed then
			s:Play()
		end
		task.delay(8, function()
			if s and s.Parent then
				s:Destroy()
			end
		end)
	end)
end

-- ------------------------------------------------------------ 2D feedback ----

function Effects:confetti(team: string?)
	local theme = self.theme
	local teamInfo = theme.Team[team or "Blue"] or theme.Team.Blue
	local palette = {
		teamInfo.Main,
		teamInfo.Light,
		theme.Colors.Gold,
		theme.Colors.White,
		theme.Colors.Pink,
		theme.Colors.Lime,
	}
	local cam = workspace.CurrentCamera
	local vpX = if cam then cam.ViewportSize.X else 1280
	local vpY = if cam then cam.ViewportSize.Y else 720
	local count = math.clamp(math.floor(vpX / 24), 24, 52)
	for i = 1, count do
		local size = 6 + math.random() * 7
		local startX = math.random() * vpX
		local drift = (math.random() - 0.5) * 220
		local fallTime = 1.15 + math.random() * 0.75
		local delay = math.random() * 0.22
		local piece = Instance.new("Frame")
		piece.Name = "Confetti"
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Size = UDim2.fromOffset(size, size * (1.1 + math.random() * 0.9))
		piece.BackgroundColor3 = palette[(i % #palette) + 1]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random() * 360
		piece.Position = UDim2.fromOffset(startX, -24 - math.random() * 40)
		piece.Parent = self.root
		local function launch()
			local t = TweenService:Create(
				piece,
				TweenInfo.new(fallTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{
					Position = UDim2.fromOffset(startX + drift, vpY + 40),
					Rotation = piece.Rotation + (if i % 2 == 0 then 1 else -1) * (360 + math.random() * 360),
				}
			)
			t.Completed:Connect(function()
				piece:Destroy()
			end)
			t:Play()
		end
		if delay > 0 then
			piece.Visible = false
			task.delay(delay, function()
				if piece and piece.Parent and not self.destroyed then
					piece.Visible = true
					launch()
				end
			end)
		else
			launch()
		end
	end
end

function Effects:flash(team: string?)
	local teamInfo = self.theme.Team[team or "Blue"] or self.theme.Team.Blue
	local f = Instance.new("Frame")
	f.Name = "GoalFlash"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = teamInfo.Light
	f.BackgroundTransparency = 0.72
	f.BorderSizePixel = 0
	f.ZIndex = -5
	f.Parent = self.root
	local t = TweenService:Create(f, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
	t:Play()
	t.Completed:Connect(function()
		f:Destroy()
	end)
end

function Effects:floatText(text: string, x: number, z: number, color: Color3, size: number?)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local vp, onScreen = cam:WorldToViewportPoint(Vector3.new(x, 2.2, (z or 0) + self.zOffset))
	if not onScreen then
		return
	end
	local l = Instance.new("TextLabel")
	l.Name = "FloatLabel"
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(vp.X, vp.Y - 26)
	l.Size = UDim2.fromOffset(360, 40)
	l.Font = self.theme.Fonts.Display
	l.Text = text
	l.TextSize = size or 22
	l.TextColor3 = color
	l.TextTransparency = 0
	l.ZIndex = 4
	l.Parent = self.root
	local s = Instance.new("UIStroke")
	s.Color = self.theme.Colors.DeepNavy
	s.Thickness = 2.5
	s.Transparency = 0
	s.Parent = l
	local info = TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local t1 = TweenService:Create(l, info, { Position = UDim2.fromOffset(vp.X, vp.Y - 82), TextTransparency = 1 })
	local t2 = TweenService:Create(s, info, { Transparency = 1 })
	t1:Play()
	t2:Play()
	t1.Completed:Connect(function()
		l:Destroy()
	end)
end

-- Pooled radial sparkle burst (Reference 4 "star burst" effect): a fixed pool
-- of pixel sparkle labels reused for goals and wins, animated in onRender.
function Effects:starBurst()
	if self.destroyed then
		return
	end
	local cam = workspace.CurrentCamera
	local vpX = if cam then cam.ViewportSize.X else 1280
	local vpY = if cam then cam.ViewportSize.Y else 720
	local scale = math.clamp(math.min(vpX, vpY) / 720, 0.6, 1.4)
	local cx, cy = vpX * 0.5, vpY * 0.42
	local n = 16
	table.clear(self.starSeeds)
	for i = 1, n do
		local s = self.stars[i]
		if not s then
			s = SpriteFactory.newImageLabel({
				kind = "icon",
				key = "sparkle",
				name = "GoalSparkle",
				parent = self.root,
				fallbackColor = self.theme.Colors.Gold or Color3.fromRGB(255, 201, 64),
				fallbackText = "+",
			})
			s.AnchorPoint = Vector2.new(0.5, 0.5)
			s.ScaleType = Enum.ScaleType.Fit
			s.ZIndex = 6
			self.stars[i] = s
		end
		local ang = (i - 1) / n * 2 * math.pi + (math.random() - 0.5) * 0.25
		local dist = (120 + math.random() * 190) * scale
		local size = (22 + math.random() * 26) * scale
		self.starSeeds[i] = { ang = ang, dist = dist, size = size }
		s.Position = UDim2.fromOffset(cx, cy)
		s.Size = UDim2.fromOffset(size, size)
		s.Rotation = math.random() * 360
		s.Visible = true
	end
	for i = n + 1, #self.stars do
		self.stars[i].Visible = false
	end
	self.starT0 = os.clock()
end

function Effects:onRender()
	if self.destroyed then
		return
	end
	-- Animate the pooled goal sparkles (ease-out radial flight + shrink out).
	if self.starT0 then
		local t = (os.clock() - self.starT0) / 0.9
		if t >= 1 then
			self.starT0 = nil
			for _, s in ipairs(self.stars) do
				s.Visible = false
			end
		else
			local cam = workspace.CurrentCamera
			local vpX = if cam then cam.ViewportSize.X else 1280
			local vpY = if cam then cam.ViewportSize.Y else 720
			local cx, cy = vpX * 0.5, vpY * 0.42
			local rise = 1 - (1 - t) * (1 - t) * (1 - t)
			local fade = math.clamp(1 - math.max(0, (t - 0.5) / 0.5), 0, 1)
			for i = 1, #self.starSeeds do
				local seed = self.starSeeds[i]
				local s = self.stars[i]
				if s then
					local d = seed.dist * rise
					s.Position = UDim2.fromOffset(cx + math.cos(seed.ang) * d, cy + math.sin(seed.ang) * d)
					local size = seed.size * fade
					s.Size = UDim2.fromOffset(size, size)
					s.Rotation = (s.Rotation + 9 * fade)
					s.Visible = size > 1
				end
			end
		end
	end
	if not self.trail then
		return
	end
	local snap = self.snapshot
	local flying = false
	if snap and snap.phase == "Playing" and snap.ball then
		local b = snap.ball
		local vx, vz = b.vx or 0, b.vz or 0
		flying = b.inFlight == true or b.kicked == true or (vx * vx + vz * vz) > 140
	end
	self.trail.Enabled = flying
end

-- ------------------------------------------------------------ entry points ---

function Effects:onSnapshot(snap: any)
	if self.destroyed or type(snap) ~= "table" then
		return
	end
	self.snapshot = snap
	if snap.phase == "Countdown" then
		local n = math.max(1, math.ceil((snap.phaseRemaining or 0) - 0.001))
		if n ~= self.lastCountdown then
			self.lastCountdown = n
			if n <= 5 then
				self:playSound("countdown")
			end
		end
	else
		self.lastCountdown = nil
	end
	-- Synced 3-2-1 ticks during the protected kickoff reset (server snapshot).
	if snap.phase == "KickoffReset" then
		local n = math.max(1, math.ceil((snap.phaseRemaining or 0) - 0.001))
		if n ~= self.lastResetCount then
			self.lastResetCount = n
			if n <= 5 then
				self:playSound("countdown")
			end
		end
	else
		self.lastResetCount = nil
	end
end

function Effects:handleEvent(event: any)
	if self.destroyed or type(event) ~= "table" then
		return
	end
	local theme = self.theme
	local kind = event.type
	if kind == "go" then
		self:playSound("go")
	elseif kind == "kickoff" then
		self:playSound("kickoff")
	elseif kind == "pass" then
		self:playSound("pass")
	elseif kind == "catch" then
		self:playSound("catch")
		if event.playerId == self.localId then
			self:floatText("CAUGHT!", event.x or 0, event.z or 0, theme.Colors.Lime, 22)
		end
	elseif kind == "intercept" then
		self:playSound("intercept")
		local col = theme.Team[event.team or "Blue"].Light
		self:floatText("INTERCEPTED!", event.x or 0, event.z or 0, col, 24)
	elseif kind == "steal" then
		self:playSound("steal")
		local col = theme.Team[event.team or "Blue"].Light
		self:floatText("STEAL!", event.x or 0, event.z or 0, col, 24)
	elseif kind == "ball_bounce" then
		local now = os.clock()
		if now - self.lastBounceSound > 0.07 then
			self.lastBounceSound = now
			self:playSound("bounce", if event.team then 1 else 0.75)
		end
	elseif kind == "ball_loose" then
		self:playSound("loose")
	elseif kind == "goal" then
		self:playSound("goal")
		self:playSound("goalCheer")
		self:flash(event.team)
		self:starBurst()
		self:confetti(event.team)
	elseif kind == "goal_reset" then
		self:playSound("kickoff")
	elseif kind == "match_end" then
		self:playSound("final")
		if event.winner == "Blue" or event.winner == "Red" then
			self:starBurst()
			self:confetti(event.winner)
		end
	elseif kind == "drop" then
		self:playSound("drop")
	elseif kind == "pass_fail" then
		if event.playerId == self.localId then
			self:playSound("deny")
		end
	end
end

function Effects:destroy()
	if self.destroyed then
		return
	end
	self.destroyed = true
	if self.gui then
		self.gui:Destroy()
	end
end

return Effects
