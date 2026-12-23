-- BALL HUNT — PC + mobile input.
--
-- PC:     WASD / arrow keys move, Space passes.
-- Mobile: left-half touch joystick moves, on-screen Pass button passes.
--
-- This controller only produces a normalised movement vector and a pass
-- request; it never moves anything locally. The server stays authoritative.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local InputController = {}
InputController.__index = InputController

local MOVE_KEYS = {
	[Enum.KeyCode.W] = "up",
	[Enum.KeyCode.Up] = "up",
	[Enum.KeyCode.S] = "down",
	[Enum.KeyCode.Down] = "down",
	[Enum.KeyCode.A] = "left",
	[Enum.KeyCode.Left] = "left",
	[Enum.KeyCode.D] = "right",
	[Enum.KeyCode.Right] = "right",
}

function InputController.new(config, remotes)
	local self = setmetatable({}, InputController)
	self.config = config
	self.remotes = remotes
	self.enabled = false
	self.canPass = false
	self.keys = {}
	self.touchMode = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	self.joystick = {
		active = false,
		touch = nil,
		originX = 0,
		originY = 0,
		dx = 0,
		dy = 0,
		x = 0,
		z = 0,
		radius = 62,
		deadzone = 0.14,
	}
	self.moveX = 0
	self.moveZ = 0
	self.lastSentX = 0
	self.lastSentZ = 0
	self.sentZero = true
	self.sendAccumulator = 0
	self.nextPassAt = 0
	self.onPass = nil
	self.started = false
	self.touchConnections = {}
	return self
end

function InputController:triggerPass(): boolean
	if not self.canPass then
		return false
	end
	local now = os.clock()
	if now < self.nextPassAt then
		return false
	end
	self.nextPassAt = now + self.config.Ball.PassCooldownSeconds
	if self.onPass then
		self.onPass()
	end
	return true
end

-- 1 = ready, 0 = just pressed (used by the Pass button overlay).
function InputController:getPassReadiness(): number
	local remaining = self.nextPassAt - os.clock()
	if remaining <= 0 then
		return 1
	end
	return math.clamp(1 - remaining / self.config.Ball.PassCooldownSeconds, 0, 1)
end

function InputController:setActive(enabled: boolean, canPass: boolean)
	self.enabled = enabled
	self.canPass = canPass
	if not enabled then
		self.keys = {}
		self.joystick.active = false
		self.joystick.touch = nil
		self.joystick.dx = 0
		self.joystick.dy = 0
		self.joystick.x = 0
		self.joystick.z = 0
	end
end

function InputController:releaseJoystick()
	local j = self.joystick
	j.active = false
	j.touch = nil
	j.dx = 0
	j.dy = 0
	j.x = 0
	j.z = 0
end

function InputController:computeMoveVector(): (number, number)
	local j = self.joystick
	if j.active then
		return j.x, j.z
	end
	local dx = (if self.keys.right then 1 else 0) - (if self.keys.left then 1 else 0)
	local dz = (if self.keys.down then 1 else 0) - (if self.keys.up then 1 else 0)
	if dx ~= 0 and dz ~= 0 then
		local inv = 1 / math.sqrt(2)
		dx *= inv
		dz *= inv
	end
	return dx, dz
end

function InputController:onTouchStart(input: InputObject)
	if not self.touchMode then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local j = self.joystick
	if j.active then
		return
	end
	local pos = input.Position
	local cam = workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	if pos.X <= vp.X * 0.5 and pos.Y >= vp.Y * 0.45 then
		j.active = true
		j.touch = input
		j.originX = pos.X
		j.originY = pos.Y
		j.dx = 0
		j.dy = 0
		j.x = 0
		j.z = 0
	end
end

function InputController:onTouchMove(input: InputObject)
	local j = self.joystick
	if not j.active or j.touch ~= input then
		return
	end
	local pos = input.Position
	local dx = pos.X - j.originX
	local dy = pos.Y - j.originY
	local mag = math.sqrt(dx * dx + dy * dy)
	local maxR = j.radius
	if mag > maxR then
		dx = dx / mag * maxR
		dy = dy / mag * maxR
		mag = maxR
	end
	j.dx = dx
	j.dy = dy
	local norm = mag / maxR
	if norm < j.deadzone then
		j.x = 0
		j.z = 0
	else
		-- Screen +Y is world +Z (camera looks straight down with -Z up).
		j.x = dx / maxR
		j.z = dy / maxR
	end
end

function InputController:start()
	if self.started then
		return
	end
	self.started = true

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			if gameProcessed then
				return
			end
			local action = MOVE_KEYS[input.KeyCode]
			if action then
				self.keys[action] = true
			elseif input.KeyCode == Enum.KeyCode.Space then
				self:triggerPass()
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			self:onTouchStart(input)
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject, _gameProcessed: boolean)
		if input.UserInputType == Enum.UserInputType.Touch then
			self:onTouchMove(input)
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject, _gameProcessed: boolean)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local action = MOVE_KEYS[input.KeyCode]
			if action then
				self.keys[action] = false
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			local j = self.joystick
			if j.active and j.touch == input then
				self:releaseJoystick()
			end
		end
	end)

	UserInputService.WindowFocusReleased:Connect(function()
		self.keys = {}
		self:releaseJoystick()
	end)

	RunService.Heartbeat:Connect(function(dt: number)
		self:step(dt)
	end)
end

function InputController:step(dt: number)
	local x, z = 0, 0
	if self.enabled then
		x, z = self:computeMoveVector()
	end
	self.moveX = x
	self.moveZ = z

	local hz = self.config.Runtime.InputSendHz
	local interval = 1 / hz
	local changed = math.abs(x - self.lastSentX) > 0.02 or math.abs(z - self.lastSentZ) > 0.02
	local moving = x ~= 0 or z ~= 0 or self.lastSentX ~= 0 or self.lastSentZ ~= 0

	if self.enabled then
		self.sendAccumulator += dt
		if self.sendAccumulator >= interval and (changed or moving or not self.sentZero) then
			self.sendAccumulator = 0
			self.lastSentX = x
			self.lastSentZ = z
			self.sentZero = x == 0 and z == 0
			pcall(function()
				self.remotes.Move:FireServer(x, z)
			end)
		end
	else
		self.sendAccumulator = 0
		if not self.sentZero then
			self.lastSentX = 0
			self.lastSentZ = 0
			self.sentZero = true
			pcall(function()
				self.remotes.Move:FireServer(0, 0)
			end)
		end
	end
end

return InputController
