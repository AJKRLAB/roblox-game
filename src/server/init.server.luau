--!strict
-- BALL HUNT — server entry point (Master Prompt v2).
-- 1. Disables Roblox avatar spawning (cats are client-side 2D pixel sprites).
-- 2. Sets bright daytime lighting for the plaza / hall / stadium worlds.
-- 3. MatchService builds the world, wires remotes, lobby, queues and matches.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

Players.CharacterAutoLoads = false

pcall(function()
	-- Bright midday look of the reference images: blue sky, vivid greens.
	Lighting.ClockTime = 13.8
	Lighting.Brightness = 2.85
	Lighting.Ambient = Color3.fromRGB(152, 164, 184)
	Lighting.OutdoorAmbient = Color3.fromRGB(188, 200, 220)
	Lighting.GeographicLatitude = 20
	Lighting.ShadowSoftness = 0.3
	Lighting.EnvironmentDiffuseScale = 0.62
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ExposureCompensation = 0.2
end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("BallHunt")

local MatchService = require(script.MatchService)
local service = MatchService.new(Shared)
service:start()

local world = service.world
local count = #(world:GetDescendants())
print(string.format("[BallHunt] server ready (v%s) — %d world instances", tostring(service.Config.Version), count))
