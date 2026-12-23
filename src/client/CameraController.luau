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
		-- Height needed to fit the arena's width and height bounds at the same time.
		local heightForZ = camConfig.HalfExtentZ / tanHalfFov
		local heightForX = camConfig.HalfExtentX / (aspect * tanHalfFov)
		local height = math.clamp(math.max(heightForZ, heightForX), camConfig.MinHeight, camConfig.MaxHeight)
		lastHeight = height

		-- Looking straight down with world -Z mapped to screen up:
		--   +X = right (Blue attacks right), -Z = up, +Z = down.
		camera.CFrame = CFrame.lookAt(Vector3.new(0, height, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0, -1))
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
