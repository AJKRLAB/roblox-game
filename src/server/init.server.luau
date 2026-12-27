--!strict
-- BALL HUNT — server entry point (Master Prompt v2).
-- 1. Disables Roblox avatar spawning (cats are client-side 2D pixel sprites).
-- 2. Sets bright daytime lighting for the plaza / hall / stadium worlds.
-- 3. MatchService builds the world, wires remotes, lobby, queues and matches.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Terrain = game:GetService("Terrain")

Players.CharacterAutoLoads = false

pcall(function()
	-- Bright midday look of the reference images: saturated blue sky, vivid
	-- greens. Brightness/ambient are kept moderate so Roblox's tone mapping
	-- does not wash the pitch and stands out to pastel (Reference 3 / 5).
	Lighting.ClockTime = 12.6
	Lighting.Brightness = 2.0
	Lighting.Ambient = Color3.fromRGB(96, 104, 122)
	Lighting.OutdoorAmbient = Color3.fromRGB(136, 148, 170)
	Lighting.GeographicLatitude = 20
	Lighting.ShadowSoftness = 0.35
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.35
	Lighting.ExposureCompensation = 0
end)

pcall(function()
	-- Bright blue sky with puffy white clouds (Reference §15 preview).
	Terrain.Clouds.Enabled = true
	Terrain.Clouds.Density = 0.55
	Terrain.Clouds.Cover = 0.62
	Terrain.Clouds.Color = Color3.fromRGB(255, 255, 255)
end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("BallHunt")

local MatchService = require(script.MatchService)
local service = MatchService.new(Shared)
service:start()

local world = service.world
local count = #(world:GetDescendants())
print(string.format("[BallHunt] server ready (v%s) — %d world instances", tostring(service.Config.Version), count))
