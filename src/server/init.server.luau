--!strict
-- BALL HUNT — server entry point.
-- 1. Disables Roblox avatar spawning (cats are anchored voxel models).
-- 2. MatchService builds the arena first, then starts the match loop.

local Players = game:GetService("Players")
Players.CharacterAutoLoads = false

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("BallHunt")

local MatchService = require(script.MatchService)
local service = MatchService.new(Shared)
service:start()

print(string.format("[BallHunt] server ready (v%s) — %d arena instances", tostring(service.Config.Version), #service.arena.Root:GetDescendants()))
