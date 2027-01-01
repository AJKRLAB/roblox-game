--!strict
-- BALL HUNT — third-person orbit camera (client adapter over pure CameraMath).
--
-- Zones:
--   menu  : fixed framed shot of the Victory Plaza (Config.Camera.Menu)
--   lobby : third-person follow behind the local cat (yaw starts at 0)
--   hall  : third-person follow inside the neon Matchmaking Hall
--   match : third-person stadium camera behind the local cat looking toward
--           the opponent goal (Blue yaw -90 -> +X, Red yaw +90 -> -X)
--
-- Dragging (right mouse button / right-half touch) calls orbit(dx, dy).
-- A single raycast from the orbit target to the camera pulls the camera in
-- when solid world geometry (walls, stands, floodlights) would block the view.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local Config = require(Shared.Config)
local CameraMath = require(Shared.CameraMath)

local CameraController = {}
CameraController.__index = CameraController

function CameraController.new(camera: Camera)
	local self = setmetatable({}, CameraController)
	self.camera = camera
	self.phase = "menu"
	self.yaw = 0
	self.pitch = 30
	self.distance = 22
	self.minPitch = 10
	self.maxPitch = 52
	self.lerp = 10
	self.fov = Config.Camera.FieldOfView
	self.targetX = 0
	self.targetY = 2.2
	self.targetZ = 0
	self.aimX = 0
	self.aimZ = 0
	self.smoothX = 0
	self.smoothTargetY = 2.2
	self.smoothZ = 0
	self.snap = true
	self.lastMatchNumber = nil
	self.resetShot = false
	self.sensitivityScale = 1
	self.shakeUntil = 0
	self.shakeAmp = 0
	self.rayParams = RaycastParams.new()
	self.rayParams.FilterType = Enum.RaycastFilterType.Exclude
	self.rayParams.FilterDescendantsInstances = {}
	self.camPos = Vector3.new(0, 12, 30)
	self.lookPos = Vector3.new(0, 2, 0)
	return self
end

function CameraController:setSensitivityLevel(level: number)
	-- 1 = Low, 2 = Medium, 3 = High
	if level == 1 then
		self.sensitivityScale = 0.7
	elseif level == 3 then
		self.sensitivityScale = 1.35
	else
		self.sensitivityScale = 1
	end
end

function CameraController:setPhase(phase: string, team: string?)
	if phase ~= self.phase then
		self.phase = phase
		self.snap = true
		if phase == "lobby" then
			local c = Config.Camera.Lobby
			self.yaw = 0
			self.pitch = c.PitchDegrees
			self.distance = c.Distance
			self.minPitch = c.MinPitchDegrees or 10
			self.maxPitch = c.MaxPitchDegrees or 52
			self.lerp = c.FollowLerp or 10
			self.fov = Config.Camera.FieldOfView
		elseif phase == "hall" then
			local c = Config.Camera.Hall
			self.yaw = 0
			self.pitch = c.PitchDegrees
			self.distance = c.Distance
			self.minPitch = c.MinPitchDegrees or 10
			self.maxPitch = c.MaxPitchDegrees or 52
			self.lerp = c.FollowLerp or 10
			self.fov = Config.Camera.FieldOfView
		elseif phase == "match" then
			local c = Config.Camera.Match
			self.yaw = CameraMath.defaultMatchYawDeg(team or "Blue")
			self.pitch = c.PitchDegrees
			self.distance = c.Distance
			self.minPitch = c.MinPitchDegrees or 18
			self.maxPitch = c.MaxPitchDegrees or 58
			self.lerp = c.FollowLerp or 9
			self.fov = Config.Camera.FieldOfView
		end
	end
	if phase == "match" and team then
		self.team = team
	end
end

-- Called on every StateSync while in a match; resets the orbit yaw for a brand
-- new match so the camera starts behind the player toward the enemy goal.
function CameraController:onMatchData(team: string?, matchNumber: number?)
	if team then
		self.team = team
		if self.phase ~= "match" then
			self:setPhase("match", team)
		end
	end
	if matchNumber ~= nil and matchNumber ~= self.lastMatchNumber then
		self.lastMatchNumber = matchNumber
		self.yaw = CameraMath.defaultMatchYawDeg(self.team or "Blue")
		self.pitch = Config.Camera.Match.PitchDegrees
		self.snap = true
	end
end

-- Goal celebration / kickoff reset set-piece camera (Reference 15 p.16):
-- locks the framing on the centre ball and dome from behind the restart
-- taker so the broadcast shot is identical whichever team scored.
function CameraController:setResetShot(active: boolean)
	if self.resetShot == active then
		return
	end
	self.resetShot = active
	self.snap = active
end

function CameraController:setTeam(team: string?)
	if team then
		self.team = team
	end
end

-- Drag delta in pixels (mouse or touch). Right drag turns the view right
-- (yaw decreases); dragging down tilts the camera up (pitch decreases).
function CameraController:orbit(dxPixels: number, dyPixels: number)
	if self.phase == "menu" then
		return
	end
	local c = Config.Camera
	if dxPixels ~= dxPixels or dyPixels ~= dyPixels then
		return
	end
	self.yaw -= dxPixels * c.YawSensitivity * self.sensitivityScale
	self.pitch = CameraMath.clampPitch(
		self.pitch + dyPixels * c.PitchSensitivity * self.sensitivityScale,
		self.minPitch,
		self.maxPitch
	)
	-- Keep yaw in a sane range.
	self.yaw = self.yaw % 360
	if self.yaw > 180 then
		self.yaw -= 360
	end
end

function CameraController:getYawDeg(): number
	return self.yaw
end

function CameraController:pulseShake(amp: number, duration: number)
	local now = os.clock()
	if now < self.shakeUntil and amp < self.shakeAmp then
		return
	end
	self.shakeAmp = amp
	self.shakeUntil = now + duration
end

function CameraController:setTarget(x: number, y: number, z: number, aimX: number?, aimZ: number?)
	self.targetX = x
	self.targetY = y
	self.targetZ = z
	self.aimX = aimX or x
	self.aimZ = aimZ or z
end

function CameraController:snapNext()
	self.snap = true
end

function CameraController:update(dt: number)
	local cam = self.camera
	if not cam then
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable

	if self.phase == "menu" then
		local m = Config.Camera.Menu
		cam.FieldOfView = m.FieldOfView
		local pos = Vector3.new(m.Position.x, m.Position.y, m.Position.z)
		local look = Vector3.new(m.LookAt.x, m.LookAt.y, m.LookAt.z)
		if self.snap then
			self.snap = false
			self.camPos = pos
			self.lookPos = look
		else
			local a = CameraMath.followAlpha(6, dt)
			self.camPos = self.camPos:Lerp(pos, a)
			self.lookPos = self.lookPos:Lerp(look, a)
		end
		cam.CFrame = CFrame.lookAt(self.camPos, self.lookPos)
		return
	end

	-- Smooth follow of the ground target (X/Z), aim bias toward the ball.
	local groundX, groundZ = self.targetX, self.targetZ
	if self.phase == "match" then
		local bias = Config.Camera.Match.BallBias
		groundX, groundZ = CameraMath.aimPoint(self.targetX, self.targetZ, self.aimX, self.aimZ, bias, 16)
	end
	-- Set-piece framing (goal celebration + kickoff reset): look at the
	-- centre ball from behind the restart taker with the dome centred.
	local effYaw, effPitch, effDist = self.yaw, self.pitch, self.distance
	local effTargetY = self.targetY
	local effFov = self.fov
	if self.resetShot and self.phase == "match" then
		local c = Config.Camera.ResetShot
		groundX = Config.Arena.Origin.x
		groundZ = Config.Arena.Origin.z
		effYaw = CameraMath.defaultMatchYawDeg(self.team or "Blue")
		effPitch = c.PitchDegrees
		effDist = c.Distance
		effTargetY = c.TargetY
		effFov = c.FieldOfView or self.fov
	end
	if self.snap then
		self.snap = false
		self.smoothX = groundX
		self.smoothZ = groundZ
		self.smoothTargetY = effTargetY
	else
		local alpha = CameraMath.followAlpha(self.lerp, dt)
		self.smoothX += (groundX - self.smoothX) * alpha
		self.smoothZ += (groundZ - self.smoothZ) * alpha
		self.smoothTargetY += (effTargetY - self.smoothTargetY) * alpha
	end

	local tx, ty, tz = self.smoothX, self.smoothTargetY, self.smoothZ
	local px, py, pz, lx, ly, lz = CameraMath.pose(tx, ty, tz, effYaw, effPitch, effDist)
	local target = Vector3.new(lx, ly, lz)
	local desired = Vector3.new(px, py, pz)
	local dir = desired - target
	local fullDist = dir.Magnitude
	if fullDist > 0.01 then
		dir = dir / fullDist
		-- Camera occlusion: pull in if solid world geometry is in the way.
		local hit = workspace:Raycast(target, dir * fullDist, self.rayParams)
		local allowed = fullDist
		if hit then
			allowed = math.clamp(hit.Distance - 0.8, 5.0, fullDist)
		end
		desired = target + dir * allowed
	end
	local minY = 1.4
	if self.phase == "hall" or self.phase == "lobby" then
		minY = 1.6
	end
	desired = Vector3.new(desired.X, CameraMath.minCameraY(desired.Y, minY), desired.Z)

	-- Smooth the camera position a little so occlusion pulls are not jarring.
	if (self.camPos - desired).Magnitude > 30 then
		self.camPos = desired
	else
		self.camPos = self.camPos:Lerp(desired, math.min(1, dt * 14))
	end

	local camPos = self.camPos
	local now = os.clock()
	if now < self.shakeUntil then
		local remain = (self.shakeUntil - now)
		local amp = self.shakeAmp * math.min(1, remain * 4)
		camPos += Vector3.new(math.sin(now * 53) * amp, math.sin(now * 71) * amp * 0.7, math.sin(now * 47) * amp)
	end
	self.lookPos = target
	cam.FieldOfView = effFov
	cam.CFrame = CFrame.lookAt(camPos, target)
end

return CameraController
