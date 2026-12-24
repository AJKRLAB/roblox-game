--!strict
-- Stage 2 sprite viewer (development tool, not shipped gameplay):
-- minimal server side. Players never spawn avatars; the client camera and the
-- sprite showcase are entirely client-side.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

Players.CharacterAutoLoads = false
Lighting.ClockTime = 14.5
Lighting.Brightness = 2

print("[BallHunt] sprite viewer server ready")
