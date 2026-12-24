--!strict
-- BALL HUNT — fixed, straight-down camera fitted to any viewport aspect ratio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local Config = require(Shared.Config)

local CameraController = {}

local function getCamera(): Camera
	local cam = Workspace.CurrentCamera
	while not cam do
		task.wait()
		cam = Workspace.CurrentCamera
	end
	return cam
end

function CameraController.start()
	local camera = getCamera()
	local camConfig = Config.Camera
	local tanHalfFov = math.tan(math.rad(camConfig.FieldOfView * 0.5))
	local tilt = math.rad(math.clamp(camConfig.TiltDegrees or 0, 0, 60))
	local sinTilt = math.sin(tilt)
	local cosTilt = math.cos(tilt)
	local lastViewportX = -1
	local lastViewportY = -1
	local lastHeight = -1

	local function apply()
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = camConfig.FieldOfView
		pcall(function()
			camera.FieldOfViewMode = Enum.FieldOfViewMode.Vertical
		end)

		local viewport = camera.ViewportSize
		if viewport.X < 1 or viewport.Y < 1 then
			return
		end
		if viewport.X == lastViewportX and viewport.Y == lastViewportY then
			return
		end
		lastViewportX = viewport.X
		lastViewportY = viewport.Y

		local aspect = viewport.X / viewport.Y
		-- Distance needed to fit the arena's width and height bounds at the same
		-- time. With a tilt the far edge of the pitch is the nearest-to-camera
		-- extreme of the projected extent, so it is the limiting depth.
		local farDepthShift = sinTilt * camConfig.HalfExtentZ
		local heightForZ = (camConfig.HalfExtentZ * cosTilt) / tanHalfFov + farDepthShift
		local heightForX = camConfig.HalfExtentX / (aspect * tanHalfFov) + farDepthShift
		local height = math.clamp(math.max(heightForZ, heightForX), camConfig.MinHeight, camConfig.MaxHeight)
		lastHeight = height

		-- World -Z maps to screen up (+X = right, Blue attacks right):
		--   +X = right, -Z = up, +Z = down. The small tilt looks toward -Z so
		--   vertical scenery stays visible without inverting the controls.
		local position = Vector3.new(0, height * cosTilt, height * sinTilt)
		camera.CFrame = CFrame.new(position) * CFrame.Angles(tilt - math.rad(90), 0, 0)
	end

	apply()
	local connection = RunService.RenderStepped:Connect(function()
		if Workspace.CurrentCamera ~= camera then
			camera = getCamera()
			lastViewportX = -1
		end
		apply()
	end)

	return {
		apply = apply,
		stop = function()
			connection:Disconnect()
		end,
		getHeight = function()
			return lastHeight
		end,
	}
end

return CameraController
