--!strict
-- BALL HUNT — server entry point (Master Prompt v2).
-- 1. Disables Roblox avatar spawning (cats are client-side 2D pixel sprites).
-- 2. Sets bright daytime lighting for the plaza / hall / stadium worlds.
-- 3. MatchService builds the world, wires remotes, lobby, queues and matches.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

Players.CharacterAutoLoads = false

pcall(function()
	Lighting.ClockTime = 14.3
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(132, 142, 158)
	Lighting.OutdoorAmbient = Color3.fromRGB(148, 158, 174)
	Lighting.GeographicLatitude = 35
	Lighting.ShadowSoftness = 0.35
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.5
end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("BallHunt")

local MatchService = require(script.MatchService)
local service = MatchService.new(Shared)
service:start()

local world = service.world
local count = #(world:GetDescendants())
print(string.format("[BallHunt] server ready (v%s) — %d world instances", tostring(service.Config.Version), count))
