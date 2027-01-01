--!strict
-- BALL HUNT — client entry point (Master Prompt v2, Stages 3-8).
--
-- Orchestrates the whole presentation layer:
--   MenuGui (main menu) -> State(phase = lobby) -> WorldRenderer walking cat
--   -> State(phase = hall) -> ModeSelectGui + HUD queue card
--   -> State(phase = match) + StateSync (20 Hz) -> WorldRenderer + Hud + Effects
--   -> result overlay -> State(phase = lobby).
--
-- CameraController is driven every frame from predicted local positions (lobby
-- / hall) or from the match snapshot (stadium at world z = Arena.Origin.z).
-- InputController converts PC keys / touch joystick into camera-relative world
-- movement and sends it to the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local selfId = tostring(player.UserId)

-- The arena HUD and menus follow the references: no Roblox leaderboard list or
-- backpack drawer over the top-right corner (the goal toast lives there).
local function hideDefaultCoreGui()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)
end
hideDefaultCoreGui()

-- Last-resort diagnostics: if the client cannot finish starting, say so on
-- screen instead of leaving the player frozen on the default camera.
local function showBootError(message: string)
	warn("[BallHunt] boot error: " .. message)
	pcall(function()
		local playerGui = player:WaitForChild("PlayerGui", 10)
		if not playerGui then
			return
		end
		local old = playerGui:FindFirstChild("BallHuntBootError")
		if old then
			old:Destroy()
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "BallHuntBootError"
		gui.DisplayOrder = 1000
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = false
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(10, 22, 50)
		bg.BorderSizePixel = 0
		bg.Parent = gui
		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromScale(0, 0.3)
		title.Size = UDim2.new(1, 0, 0, 60)
		title.Font = Enum.Font.FredokaOne
		title.TextScaled = true
		title.TextColor3 = Color3.fromRGB(255, 201, 64)
		title.Text = "BALL HUNT"
		title.Parent = bg
		local body = Instance.new("TextLabel")
		body.BackgroundTransparency = 1
		body.Position = UDim2.fromScale(0.1, 0.45)
		body.Size = UDim2.new(0.8, 0, 0, 120)
		body.Font = Enum.Font.GothamBold
		body.TextWrapped = true
		body.TextSize = 22
		body.TextColor3 = Color3.fromRGB(255, 248, 230)
		body.Text = "The game could not finish starting.\n" .. message .. "\nPlease rejoin the experience."
		body.Parent = bg
		gui.Parent = playerGui
	end)
end

-- Keep the camera on a sensible framing even when startup fails below.
local function fallbackCamera(camCtrl: any)
	if not camCtrl then
		return
	end
	pcall(function()
		camCtrl:setPhase("menu")
		camCtrl:snapNext()
		camCtrl:update(1 / 60)
	end)
end

local camera = workspace.CurrentCamera
local cameraWait = 0
while not camera and cameraWait < 10 do
	task.wait(0.1)
	cameraWait += 0.1
	camera = workspace.CurrentCamera
end
if not camera then
	showBootError("No camera is available yet.")
	return
end
camera.CameraType = Enum.CameraType.Scriptable
-- Point the scriptable camera at the planned menu framing immediately, so even
-- if something below stalls, the player never looks at empty sky.
pcall(function()
	camera.FieldOfView = 60
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 21, 1662), Vector3.new(0, 5, 1590))
end)

local Shared = ReplicatedStorage:WaitForChild("BallHunt", 20)
if not Shared then
	showBootError("Server data (ReplicatedStorage.BallHunt) did not arrive.")
	return
end
local okCfg, Config = pcall(require, Shared:WaitForChild("Config", 10))
local okTheme, Theme = pcall(require, Shared:WaitForChild("Theme", 10))
local okLobby, LobbyLogic = pcall(require, Shared:WaitForChild("LobbyLogic", 10))
local Remotes = Shared:WaitForChild("Remotes", 20)
if not (okCfg and okTheme and okLobby) or not Remotes then
	showBootError("Shared modules or remotes are missing.")
	return
end

local CameraController = require(script.CameraController)
local InputController = require(script.InputController)
local Hud = require(script.Hud)
local Effects = require(script.Effects)
local MenuGui = require(script.MenuGui)
local ModeSelectGui = require(script.ModeSelectGui)
local WorldRenderer = require(script.WorldRenderer)

-- RemoteEvents can arrive a moment after WaitForChild; wait for each of them.
local function remote(name: string): RemoteEvent?
	return Remotes:WaitForChild(name, 15) :: RemoteEvent?
end
local RemoteMove = remote("Move")
local RemotePass = remote("Pass")
local RemoteKick = remote("Kick")
local RemotePlay = remote("Play")
local RemoteQueueJoin = remote("QueueJoin")
local RemoteQueueLeave = remote("QueueLeave")
local RemoteLeaveMatch = remote("LeaveMatch")
local RemoteLeaveHall = remote("LeaveHall")
local RemoteReplay = remote("Replay")
local RemoteReady = remote("Ready")
local RemoteState = remote("State")
local RemoteStateSync = remote("StateSync")
local RemoteMatchEvent = remote("MatchEvent")
local RemoteNotice = remote("Notice")
if
	not (
		RemoteMove
		and RemotePass
		and RemoteKick
		and RemotePlay
		and RemoteQueueJoin
		and RemoteQueueLeave
		and RemoteLeaveMatch
		and RemoteLeaveHall
		and RemoteReplay
		and RemoteReady
		and RemoteState
		and RemoteStateSync
		and RemoteMatchEvent
		and RemoteNotice
	)
then
	showBootError("Server remotes did not finish loading.")
	return
end

-- ------------------------------------------------------------- UI instances --

local stats = { matches = 0, wins = 0, losses = 0, goals = 0, name = player.DisplayName }
local effects: any
local camCtrl: any
local zone = "none"

local menuGui = MenuGui.new(player, {
	onPlay = function()
		if zone == "menu" then
			RemotePlay:FireServer()
		end
	end,
	onSettingsChanged = function(settings: any)
		if effects then
			effects:setSoundEnabled(settings.sound ~= false)
		end
		if camCtrl then
			camCtrl:setSensitivityLevel(tonumber(settings.cameraSensitivity) or 2)
		end
	end,
})

local modeGui = ModeSelectGui.new({
	onQueueJoin = function(mode: number)
		RemoteQueueJoin:FireServer(mode)
	end,
	onQueueLeave = function()
		RemoteQueueLeave:FireServer()
	end,
	onBack = function()
		RemoteLeaveHall:FireServer()
	end,
})

local actionCallbacks = {
	onPass = function()
		if zone == "match" then
			RemotePass:FireServer()
		end
	end,
	onKick = function()
		if zone == "match" then
			RemoteKick:FireServer()
		end
	end,
	onQueueLeave = function()
		RemoteQueueLeave:FireServer()
	end,
	onLeaveMatch = function()
		RemoteLeaveMatch:FireServer()
	end,
	onReplay = function()
		if zone == "match" then
			RemoteReplay:FireServer()
		end
	end,
}

-- Loading feedback: a lightweight navy screen shown until the first State
-- payload arrives (or the boot-error label replaces it). Prevents a blank
-- view while the server remotes/state are still starting up.
local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "BallHuntLoading"
loadingGui.IgnoreGuiInset = true
loadingGui.ResetOnSpawn = false
loadingGui.DisplayOrder = 60
do
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = Color3.fromRGB(18, 52, 148)
	bg.Parent = loadingGui
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(54, 128, 250)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(22, 62, 168)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 24, 74)),
	})
	grad.Parent = bg
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.44)
	title.Size = UDim2.fromScale(0.8, 0.2)
	title.Font = Enum.Font.FredokaOne
	title.Text = "BALL HUNT"
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 208, 64)
	title.TextStrokeColor3 = Color3.fromRGB(8, 18, 48)
	title.TextStrokeTransparency = 0
	title.Parent = bg
	local sub = Instance.new("TextLabel")
	sub.Name = "Dots"
	sub.BackgroundTransparency = 1
	sub.AnchorPoint = Vector2.new(0.5, 0.5)
	sub.Position = UDim2.fromScale(0.5, 0.60)
	sub.Size = UDim2.fromScale(0.5, 0.06)
	sub.Font = Enum.Font.GothamBold
	sub.Text = "Loading"
	sub.TextScaled = true
	sub.TextColor3 = Color3.fromRGB(255, 252, 243)
	sub.Parent = bg
	task.spawn(function()
		local dots = 0
		while loadingGui.Enabled and loadingGui.Parent do
			dots = (dots % 3) + 1
			sub.Text = "Loading" .. string.rep(".", dots)
			task.wait(0.35)
		end
	end)
end
loadingGui.Parent = player:WaitForChild("PlayerGui")

local hud = Hud.new(actionCallbacks)
effects = Effects.new(Config, Theme, selfId)
camCtrl = CameraController.new(camera)
local world = WorldRenderer.new()
local input = InputController.new(hud)
input.onPass = actionCallbacks.onPass
input.onKick = actionCallbacks.onKick
camCtrl:setSensitivityLevel(2)
effects:setSoundEnabled(true)

-- -------------------------------------------------------------- local state --

local state = {
	x = 0,
	z = 0,
	fx = 0,
	fz = -1,
	queuedMode = nil :: number?,
	players = {} :: { any },
	queues = nil :: any,
}
local myTeam: string? = nil
local myMode: number? = nil
local resultRecorded = false

-- Predicted local lobby/hall position.
local predX, predZ = 0, 0
local predFx, predFz = 0, -1
local lastSentDx, lastSentDz = 0, 0
local moveAcc = 0
local lastSentMatchNumber: number? = nil

local function setTouchModeFromInput(inputType: Enum.UserInputType)
	if inputType == Enum.UserInputType.Touch then
		hud:setTouchVisible(true)
	elseif inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Keyboard then
		hud:setTouchVisible(false)
	end
end

if UserInputService.TouchEnabled and not UserInputService.MouseEnabled and not UserInputService.KeyboardEnabled then
	hud:setTouchVisible(true)
end

local function enterPhase(phase: string, payload: any?)
	local changed = phase ~= zone
	zone = phase
	if changed then
		lastSentDx, lastSentDz = 0, 0
		moveAcc = 0
		if payload then
			predX = payload.x or 0
			predZ = payload.z or 0
			predFx = payload.fx or 0
			predFz = payload.fz or -1
		end
		if phase == "menu" then
			world:clearAll()
			modeGui:hide()
			hud:hideResult()
			hud:setQueue(nil, nil)
			hud:setZone("menu")
			input:setEnabled(false)
			camCtrl:setPhase("menu")
			effects:setZoneOffset(0)
			menuGui:setStats(stats)
			menuGui:show()
		elseif phase == "lobby" then
			menuGui:hide()
			modeGui:hide()
			hud:setQueue(nil, nil)
			hud:setZone("lobby")
			input:setEnabled(true)
			camCtrl:setPhase("lobby")
			effects:setZoneOffset(0)
		elseif phase == "hall" then
			menuGui:hide()
			hud:setQueue(nil, nil)
			hud:setZone("hall")
			input:setEnabled(true)
			camCtrl:setPhase("hall")
			effects:setZoneOffset(0)
			modeGui:show()
		elseif phase == "match" then
			menuGui:hide()
			modeGui:hide()
			hud:hideResult()
			hud:setQueue(nil, nil)
			hud:setZone("match")
			input:setEnabled(true)
			camCtrl:setPhase("match", (payload and payload.team) or myTeam or "Blue")
			effects:setZoneOffset(Config.Arena.Origin.z)
			resultRecorded = false
		end
		pcall(function()
			RemoteMove:FireServer(0, 0)
		end)
	end
end

-- ------------------------------------------------------------------ remotes --

RemoteState.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" then
		return
	end
	if loadingGui then
		loadingGui.Enabled = false
	end
	hideDefaultCoreGui()
	local phase = payload.phase or "menu"
	enterPhase(phase, payload)

	state.x = payload.x or state.x
	state.z = payload.z or state.z
	state.fx = payload.fx or state.fx
	state.fz = payload.fz or state.fz
	state.queuedMode = payload.queuedMode
	if type(payload.players) == "table" then
		state.players = payload.players
	end
	if payload.queues then
		state.queues = payload.queues
	end

	if phase == "lobby" or phase == "hall" then
		local baseZ = if phase == "hall" then Config.Hall.Origin.z else 0
		-- Snap local prediction only when the server teleported us (portal /
		-- exit transition teleports are already handled by enterPhase).
		local ddx = state.x - predX
		local ddz = state.z - predZ
		if ddx * ddx + ddz * ddz > 196 then
			predX, predZ = state.x, state.z
		end
		world:applyLobbyState(phase, payload, selfId)
		world:setLocalPosition(predX, predZ, predFx, predFz, false)
		if phase == "lobby" then
			local n = 1
			if type(payload.players) == "table" then
				n += #payload.players
			end
			hud:setLobbyCount(n)
		end
	end

	if phase == "hall" then
		-- Hall queue state lives on the mode cards; the HUD queue card stays off.
		modeGui:setState(payload.queues, payload.queuedMode)
		hud:setQueue(nil, nil)
	elseif phase == "lobby" or phase == "menu" then
		hud:setQueue(nil, nil)
	elseif phase == "match" then
		if payload.team then
			myTeam = payload.team
		end
		if payload.mode then
			myMode = payload.mode
		end
	end
end)

RemoteStateSync.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" or type(payload.snapshot) ~= "table" then
		return
	end
	local snap = payload.snapshot
	if payload.team then
		myTeam = payload.team
	end
	if payload.mode then
		myMode = payload.mode
	end

	if zone == "match" then
		camCtrl:onMatchData(payload.team, snap.matchNumber)
		camCtrl:setResetShot(snap.phase == "GoalCelebration" or snap.phase == "KickoffReset")
		world:applyMatchSnapshot(payload, selfId)
		hud:setSnapshot(payload)
		effects:onSnapshot(snap)

		-- Camera follows the local cat and biases toward the ball.
		local baseZ = Config.Arena.Origin.z
		local me = nil
		for _, e in ipairs(snap.entities or {}) do
			if tostring(e.id) == selfId then
				me = e
				break
			end
		end
		if me then
			local ball = snap.ball
			if ball then
				camCtrl:setTarget(me.x, 2.6, baseZ + me.z, ball.x, baseZ + ball.z)
			else
				camCtrl:setTarget(me.x, 2.6, baseZ + me.z)
			end
		end
	end

	if type(payload.result) == "table" and not resultRecorded then
		resultRecorded = true
		stats.matches += 1
		local winner = payload.result.winner
		if winner == (myTeam or payload.team) then
			stats.wins += 1
		elseif winner == "Blue" or winner == "Red" then
			stats.losses += 1
		end
		menuGui:setStats(stats)
	end
end)

RemoteMatchEvent.OnClientEvent:Connect(function(event: any)
	if type(event) ~= "table" then
		return
	end
	effects:handleEvent(event)
	local kind = event.type
	if kind == "kick" then
		if event.playerId then
			world:playAction(tostring(event.playerId), "Kick")
		end
		if event.playerId == selfId then
			camCtrl:pulseShake(0.22, 0.16)
		end
	elseif kind == "pass" then
		if event.playerId then
			world:playAction(tostring(event.playerId), "Pass")
		end
	elseif kind == "goal" then
		if event.team then
			world:celebrateTeam(event.team)
		end
		-- The GOAL! banner and the KickoffReset countdown are drawn by the HUD
		-- from the server snapshot, so they never run on a local timer.
		camCtrl:pulseShake(0.38, 0.3)
		if event.playerId == selfId then
			stats.goals += 1
			menuGui:setStats(stats)
		end
	elseif kind == "match_end" then
		if event.winner == "Blue" or event.winner == "Red" then
			world:celebrateTeam(event.winner)
		end
	elseif kind == "go" then
		hud:flashAnnounce("GO!", Color3.fromRGB(255, 201, 64), 0.9)
	elseif kind == "kickoff" then
		hud:flashAnnounce("KICKOFF!", Color3.fromRGB(255, 240, 208), 0.8)
	elseif kind == "steal" or kind == "intercept" then
		if event.playerId == selfId then
			camCtrl:pulseShake(0.14, 0.12)
		end
	end
end)

RemoteNotice.OnClientEvent:Connect(function(text: any)
	if type(text) == "string" then
		hud:showToast(text, 2.8)
	end
end)

UserInputService.LastInputTypeChanged:Connect(function(inputType: Enum.UserInputType)
	setTouchModeFromInput(inputType)
end)

-- -------------------------------------------------------------- main loop ---

local function sendMove(dx: number, dz: number, dt: number)
	moveAcc += dt
	if moveAcc < 1 / Config.Runtime.InputSendHz then
		return
	end
	moveAcc = 0
	if dx ~= lastSentDx or dz ~= lastSentDz then
		lastSentDx, lastSentDz = dx, dz
		RemoteMove:FireServer(dx, dz)
	end
end

-- Initial UI (the server's first State confirms "menu").
enterPhase("menu", nil)

RunService.RenderStepped:Connect(function(dt: number)
	local frameDt = math.clamp(dt, 0, 0.1)

	-- Determine movement input relative to the current camera yaw.
	local dx, dz = 0, 0
	if zone == "lobby" or zone == "hall" or zone == "match" then
		dx, dz = input:readMove(camCtrl:getYawDeg())
		local ldx, ldy = input:consumeLookDelta()
		if ldx ~= 0 or ldy ~= 0 then
			camCtrl:orbit(ldx, ldy)
		end
	else
		input:consumeLookDelta()
	end

	if zone == "lobby" or zone == "hall" then
		local isHall = zone == "hall"
		local cfg = if isHall then Config.Hall else Config.Lobby
		local moving = false
		if dx ~= 0 or dz ~= 0 then
			local nx, nz, moved = LobbyLogic.step(predX, predZ, dx, dz, frameDt, cfg.Speed, cfg.Bounds)
			if moved then
				predX, predZ = nx, nz
				moving = true
				local len = math.sqrt(dx * dx + dz * dz)
				if len > 1e-4 then
					predFx, predFz = dx / len, dz / len
				end
			end
		end
		world:setLocalPosition(predX, predZ, predFx, predFz, moving)
		local baseZ = if isHall then Config.Hall.Origin.z else 0
		camCtrl:setTarget(predX, 2.2, baseZ + predZ)
		sendMove(dx, dz, frameDt)
	elseif zone == "match" then
		sendMove(dx, dz, frameDt)
	end

	camCtrl:update(frameDt)
	local cam = workspace.CurrentCamera
	if cam then
		world:render(cam.CFrame, frameDt)
	end
	effects:onRender()
	if zone == "hall" then
		modeGui:tick()
	end
end)

-- Tell the server we are ready to receive our initial State payload.
task.spawn(function()
	task.wait(0.2)
	pcall(function()
		RemoteReady:FireServer()
	end)
	-- Safety: if the first State was missed, ask again once a bit later.
	task.wait(3)
	if zone == "none" then
		pcall(function()
			RemoteReady:FireServer()
		end)
	end
end)

print("[BallHunt] client ready")
