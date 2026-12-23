-- BALL HUNT — client entry point.
-- Starts the fixed overhead camera, hides default Roblox HUD clutter, then
-- wires pure input, HUD and feedback to the server remotes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("BallHunt")
local Config = require(Shared.Config)
local Theme = require(Shared.Theme)

local CameraController = require(script.CameraController)
local InputController = require(script.InputController)
local Hud = require(script.Hud)
local Effects = require(script.Effects)

local player = Players.LocalPlayer

-- Hide default Roblox HUD clutter; every failure is non-fatal.
for _, coreType in ipairs({
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Health,
	Enum.CoreGuiType.EmotesMenu,
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.Chat,
}) do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(coreType, false)
	end)
end
pcall(function()
	local TextChatService = game:GetService("TextChatService")
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		TextChatService.ChatWindowConfiguration.Enabled = false
		TextChatService.ChatWindowConfiguration.TextBoxVisible = false
	end
end)

CameraController.start()

local remotesFolder = Shared:WaitForChild("Remotes", 30)
if not remotesFolder then
	warn("[BallHunt] client: server remotes never appeared")
	return
end

local remotes: { [string]: RemoteEvent } = {}
for _, name in ipairs({ "Move", "Pass", "StateSync", "MatchEvent", "Notice", "Ready" }) do
	local remote = remotesFolder:WaitForChild(name, 15)
	if remote and remote:IsA("RemoteEvent") then
		remotes[name] = remote
	end
end
if not (remotes.Move and remotes.Pass and remotes.StateSync and remotes.MatchEvent and remotes.Notice) then
	warn("[BallHunt] client: remotes incomplete")
	return
end

local localId = tostring(player.UserId)
local input = InputController.new(Config, remotes)
input.onPass = function()
	remotes.Pass:FireServer()
end

local hud = Hud.new(player, Config, Theme)
hud:bindInput(input)
local effects = Effects.new(Config, Theme, localId)

remotes.Notice.OnClientEvent:Connect(function(kind: any, payload: any)
	if kind == "assignment" then
		hud:setAssignment(payload)
	end
end)

remotes.StateSync.OnClientEvent:Connect(function(snapshot: any)
	hud:applySnapshot(snapshot)
	effects:onSnapshot(snapshot)
end)

remotes.MatchEvent.OnClientEvent:Connect(function(event: any)
	hud:handleEvent(event)
	effects:handleEvent(event)
end)

input:start()

if remotes.Ready then
	pcall(function()
		remotes.Ready:FireServer()
	end)
end

print("[BallHunt] client ready (touchMode=" .. tostring(input.touchMode) .. ")")
