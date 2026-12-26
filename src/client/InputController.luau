--!strict
-- BALL HUNT — unified PC + mobile input (Master Prompt v2 controls).
--
-- PC:
--   W A S D / arrow keys  -> camera-relative movement
--   Space                 -> Pass
--   E                     -> Kick
--   hold right mouse + move -> rotate camera
-- Mobile:
--   left thumb joystick (dynamic anchor in the lower-left area) -> movement
--   Pass / Kick buttons (HUD, fire callbacks)                   -> actions
--   drag on the right half of the screen                        -> rotate camera
--
-- Movement is always converted through CameraMath.moveVector using the
-- camera's current yaw, so "up" is always away from the camera.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local CameraMath = require(Shared.CameraMath)

local InputController = {}
InputController.__index = InputController

local MOVE_KEYS = {
	[Enum.KeyCode.W] = true,
	[Enum.KeyCode.A] = true,
	[Enum.KeyCode.S] = true,
	[Enum.KeyCode.D] = true,
	[Enum.KeyCode.Up] = true,
	[Enum.KeyCode.Down] = true,
	[Enum.KeyCode.Left] = true,
	[Enum.KeyCode.Right] = true,
}

local JOYSTICK_RADIUS = 64

function InputController.new(hud: any)
	local self = setmetatable({}, InputController)
	self.hud = hud
	self.keys = {} :: { [Enum.KeyCode]: boolean }
	self.enabled = false
	self.touchMode = UserInputService.TouchEnabled
	self.joystickTouch = nil :: InputObject?
	self.joystickCenter = Vector2.zero
	self.joystickX = 0
	self.joystickForward = 0
	self.lookTouch = nil :: InputObject?
	self.lookDX = 0
	self.lookDY = 0
	self.rmbDown = false
	self.onPass = nil :: (() -> ())?
	self.onKick = nil :: (() -> ())?
	self.connections = {}

	local function connect(signal: RBXScriptSignal, fn: (...any) -> ())
		table.insert(self.connections, signal:Connect(fn))
	end

	connect(UserInputService.InputBegan, function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if not self.enabled then
			return
		end
		if MOVE_KEYS[input.KeyCode] then
			self.keys[input.KeyCode] = true
		elseif input.KeyCode == Enum.KeyCode.Space then
			if self.onPass then
				self.onPass()
			end
		elseif input.KeyCode == Enum.KeyCode.E then
			if self.onKick then
				self.onKick()
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			self.rmbDown = true
		end
	end)

	connect(UserInputService.InputEnded, function(input: InputObject)
		if MOVE_KEYS[input.KeyCode] then
			self.keys[input.KeyCode] = false
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			self.rmbDown = false
		end
	end)

	connect(UserInputService.InputChanged, function(input: InputObject)
		if not self.enabled then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement and self.rmbDown then
			self.lookDX += input.Delta.X
			self.lookDY += input.Delta.Y
		end
	end)

	-- ------------------------------------------------------- touch paths ----
	local function endTouch(touch: InputObject)
		if touch == self.joystickTouch then
			self.joystickTouch = nil
			self.joystickX = 0
			self.joystickForward = 0
			if self.hud then
				self.hud:resetJoystick()
			end
		end
		if touch == self.lookTouch then
			self.lookTouch = nil
		end
	end

	connect(UserInputService.TouchStarted, function(touch: InputObject, processed: boolean)
		if not self.enabled then
			return
		end
		if not self.touchMode then
			self.touchMode = true
			if self.hud then
				self.hud:setTouchVisible(true)
			end
		end
		if processed then
			return
		end
		local cam = workspace.CurrentCamera
		local vw = if cam then cam.ViewportSize.X else 1280
		local vh = if cam then cam.ViewportSize.Y else 720
		-- InputObject.Position is a Vector3; convert once to a 2D Vector2.
		local pos = Vector2.new(touch.Position.X, touch.Position.Y)
		if self.hud and self.hud:isPointOnActionButton(pos) then
			return
		end
		if pos.X < vw * 0.46 and pos.Y > vh * 0.38 then
			-- Dynamic joystick: the base appears where the thumb lands.
			self.joystickTouch = touch
			self.joystickCenter = pos
			self.joystickX = 0
			self.joystickForward = 0
			if self.hud then
				self.hud:showJoystickAt(pos)
			end
		elseif pos.X >= vw * 0.40 and pos.Y > vh * 0.12 then
			self.lookTouch = touch
		end
	end)

	connect(UserInputService.TouchMoved, function(touch: InputObject, processed: boolean)
		if not self.enabled then
			return
		end
		local pos = Vector2.new(touch.Position.X, touch.Position.Y)
		if touch == self.joystickTouch then
			if processed and self.hud and self.hud:isPointOnActionButton(pos) then
				return
			end
			local delta = pos - self.joystickCenter
			local nx = math.clamp(delta.X / JOYSTICK_RADIUS, -1, 1)
			local ny = math.clamp(delta.Y / JOYSTICK_RADIUS, -1, 1)
			local mag = math.sqrt(nx * nx + ny * ny)
			if mag > 1 then
				nx /= mag
				ny /= mag
			end
			if mag < 0.14 then
				nx, ny = 0, 0
			end
			self.joystickX = nx
			self.joystickForward = -ny
			if self.hud then
				self.hud:updateJoystick(nx, ny)
			end
		elseif touch == self.lookTouch then
			self.lookDX += touch.Delta.X
			self.lookDY += touch.Delta.Y
		end
	end)

	connect(UserInputService.TouchEnded, function(touch: InputObject)
		endTouch(touch)
	end)

	return self
end

function InputController:setEnabled(enabled: boolean)
	if self.enabled == enabled then
		return
	end
	self.enabled = enabled
	if not enabled then
		self.keys = {}
		self.rmbDown = false
		self.joystickTouch = nil
		self.lookTouch = nil
		self.joystickX = 0
		self.joystickForward = 0
		self.lookDX = 0
		self.lookDY = 0
		if self.hud then
			self.hud:resetJoystick()
		end
	end
end

function InputController:consumeLookDelta(): (number, number)
	local dx, dy = self.lookDX, self.lookDY
	self.lookDX = 0
	self.lookDY = 0
	return dx, dy
end

-- Returns the world-space movement direction (dx, dz) relative to camera yaw.
function InputController:readMove(yawDeg: number): (number, number)
	if not self.enabled then
		return 0, 0
	end
	local right, forward = 0, 0
	local k = self.keys
	if k[Enum.KeyCode.D] or k[Enum.KeyCode.Right] then
		right += 1
	end
	if k[Enum.KeyCode.A] or k[Enum.KeyCode.Left] then
		right -= 1
	end
	if k[Enum.KeyCode.W] or k[Enum.KeyCode.Up] then
		forward += 1
	end
	if k[Enum.KeyCode.S] or k[Enum.KeyCode.Down] then
		forward -= 1
	end
	right += self.joystickX
	forward += self.joystickForward
	if right == 0 and forward == 0 then
		return 0, 0
	end
	local mag = math.sqrt(right * right + forward * forward)
	if mag > 1 then
		right /= mag
		forward /= mag
	end
	return CameraMath.moveVector(right, forward, yawDeg)
end

function InputController:destroy()
	for _, conn in ipairs(self.connections) do
		conn:Disconnect()
	end
	self.connections = {}
end

return InputController
