-- Spec: third-person camera math and lobby/hall movement helpers (pure Luau).

local Config = require("../src/shared/Config")
local CameraMath = require("../src/shared/CameraMath")
local LobbyLogic = require("../src/shared/LobbyLogic")

local suite = { name = "World: camera math, lobby portal and hall zones", tests = {} }
local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

test("CameraMath.orbitOffset: yaw and pitch place the camera on the orbit", function(t)
	local ox, oy, oz = CameraMath.orbitOffset(0, 0, 10)
	t.near(ox, 0, 1e-9)
	t.near(oy, 0, 1e-9)
	t.near(oz, 10, 1e-9)
	ox, oy, oz = CameraMath.orbitOffset(-90, 0, 10)
	t.near(ox, -10, 1e-9, "yaw -90 sits at -X")
	t.near(oy, 0, 1e-9)
	t.near(oz, 0, 1e-9)
	ox, oy, oz = CameraMath.orbitOffset(90, 0, 10)
	t.near(ox, 10, 1e-9, "yaw +90 sits at +X")
	ox, oy, oz = CameraMath.orbitOffset(0, 30, 10)
	t.near(ox, 0, 1e-9)
	t.near(oy, 5, 1e-9, "sin(30) * 10")
	t.near(oz, 8.660254, 1e-5, "cos(30) * 10")
end)

test("CameraMath.pose returns camera position plus look target", function(t)
	local px, py, pz, tx, ty, tz = CameraMath.pose(1, 2, 3, 0, 0, 5)
	t.near(px, 1, 1e-9)
	t.near(py, 2, 1e-9)
	t.near(pz, 8, 1e-9)
	t.near(tx, 1, 1e-9)
	t.near(ty, 2, 1e-9)
	t.near(tz, 3, 1e-9)
end)

test("CameraMath.moveVector is camera-relative and keeps diagonal length", function(t)
	-- yaw 0: camera at +Z looking toward -Z; screen-up is -Z, screen-right is +X.
	local dx, dz = CameraMath.moveVector(0, 1, 0)
	t.near(dx, 0, 1e-9)
	t.near(dz, -1, 1e-9)
	dx, dz = CameraMath.moveVector(1, 0, 0)
	t.near(dx, 1, 1e-9)
	t.near(dz, 0, 1e-9)
	-- yaw -90: camera at -X looking toward +X; forward is +X, right is +Z.
	dx, dz = CameraMath.moveVector(0, 1, -90)
	t.near(dx, 1, 1e-9)
	t.near(dz, 0, 1e-9)
	dx, dz = CameraMath.moveVector(1, 0, -90)
	t.near(dx, 0, 1e-9)
	t.near(dz, 1, 1e-9)
	-- Any yaw: length is preserved for arbitrary stick input.
	for _, yaw in ipairs({ 0, 37, -90, 90, 143 }) do
		local rx, rz = CameraMath.moveVector(0.6, -0.8, yaw)
		t.near(math.sqrt(rx * rx + rz * rz), 1, 1e-9, "length preserved at yaw " .. yaw)
	end
end)

test("CameraMath pitch clamps, follow smoothing and default match yaw", function(t)
	local m = Config.Camera.Match
	t.near(CameraMath.clampPitch(2, m.MinPitchDegrees, m.MaxPitchDegrees), m.MinPitchDegrees, 1e-9)
	t.near(CameraMath.clampPitch(89, m.MinPitchDegrees, m.MaxPitchDegrees), m.MaxPitchDegrees, 1e-9)
	t.near(CameraMath.clampPitch(34, m.MinPitchDegrees, m.MaxPitchDegrees), 34, 1e-9)
	t.near(CameraMath.followAlpha(9, 0), 1, 1e-9)
	t.near(CameraMath.followAlpha(9, 1 / 60), 1 - math.exp(-0.15), 1e-9)
	t.equal(CameraMath.defaultMatchYawDeg("Blue"), -90, "Blue looks toward +X goal")
	t.equal(CameraMath.defaultMatchYawDeg("Red"), 90, "Red looks toward -X goal")
	-- Blue's default forward matches the attack direction (+X).
	local fx, fz = CameraMath.moveVector(0, 1, CameraMath.defaultMatchYawDeg("Blue"))
	t.near(fx, 1, 1e-9)
	local rx, rz = CameraMath.moveVector(0, 1, CameraMath.defaultMatchYawDeg("Red"))
	t.near(rx, -1, 1e-9)
	t.near(fz, 0, 1e-9)
	t.near(rz, 0, 1e-9)
end)

test("CameraMath.aimPoint biases toward the ball only when near", function(t)
	local x, z = CameraMath.aimPoint(0, 0, 0, 0, 0.22, 20)
	t.near(x, 0, 1e-9)
	t.near(z, 0, 1e-9)
	x, z = CameraMath.aimPoint(0, 0, 10, 0, 0.22, 20)
	t.near(x, 1.1, 1e-9, "weight = 0.22 * (1 - 10/20) = 0.11")
	x, z = CameraMath.aimPoint(0, 0, 30, 0, 0.22, 20)
	t.near(x, 0, 1e-9, "far ball gives no bias")
	x, z = CameraMath.aimPoint(0, 0, 0, 15, 0.22, 20)
	t.near(z, 0.22 * 0.25 * 15, 1e-9, "near ball pulls the aim slightly toward it")
	x, z = CameraMath.aimPoint(0, 0, 0, 20, 0.22, 20)
	t.near(z, 0, 1e-9, "ball at the max distance gives no bias")
end)

test("LobbyLogic: bounds clamp, normalized step and degenerate input", function(t)
	local b = Config.Lobby.Bounds
	local x, z = LobbyLogic.clampToBounds(999, -999, b)
	t.equal(x, b.MaxX)
	t.equal(z, b.MinZ)
	local moved
	x, z, moved = LobbyLogic.step(0, 0, 0, 0, 1, 18, b)
	t.equal(moved, false)
	t.equal(x, 0)
	-- Speed 18 for 1s along +X lands at 18.
	x, z, moved = LobbyLogic.step(0, 0, 1, 0, 1, 18, b)
	t.equal(moved, true)
	t.near(x, 18, 1e-9)
	t.near(z, 0, 1e-9)
	-- Diagonal input is normalized: total distance stays 18, not 25.4.
	x, z = LobbyLogic.step(0, 0, 1, 1, 1, 18, b)
	t.near(math.sqrt(x * x + z * z), 18, 1e-9)
	-- Oversized input cannot exceed speed.
	x, z = LobbyLogic.step(0, 0, 5, 0, 1, 18, b)
	t.near(x, 18, 1e-9)
	-- Clamps at the plaza edge.
	x, z = LobbyLogic.step(40, 30, 1, 1, 10, 18, b)
	t.equal(x, b.MaxX)
	t.equal(z, b.MaxZ)
	-- NaN / infinity input is ignored.
	x, z, moved = LobbyLogic.step(5, 5, 0 / 0, math.huge, 1, 18, b)
	t.equal(moved, false)
	t.equal(x, 5)
	t.equal(z, 5)
end)

test("LobbyLogic: walking into the neon doorway enters the portal", function(t)
	local p = Config.Lobby.Portal
	t.equal(LobbyLogic.inPortal(p.x, p.TriggerZ, p), true, "on the trigger line counts")
	t.equal(LobbyLogic.inPortal(p.x, p.TriggerZ - 1, p), true)
	t.equal(LobbyLogic.inPortal(p.x, p.TriggerZ + 0.5, p), false, "just outside the trigger")
	t.equal(LobbyLogic.inPortal(p.x + p.HalfWidth - 0.01, p.TriggerZ, p), true)
	t.equal(LobbyLogic.inPortal(p.x + p.HalfWidth + 0.1, p.TriggerZ, p), false, "outside the doorway width")
	t.equal(LobbyLogic.inPortal(Config.Lobby.Spawn.x, Config.Lobby.Spawn.z, p), false, "spawn is not in the portal")
	t.equal(LobbyLogic.inPortal(Config.Lobby.BackSpawn.x, Config.Lobby.BackSpawn.z, p), false, "back spawn is in front of the portal")
end)

test("LobbyLogic: hall-local and world coordinates round-trip", function(t)
	local origin = Config.Hall.Origin
	local wx, wz = LobbyLogic.hallToWorld(3, -4, origin)
	t.near(wx, origin.x + 3, 1e-9)
	t.near(wz, origin.z - 4, 1e-9)
	local lx, lz = LobbyLogic.worldToHall(wx, wz, origin)
	t.near(lx, 3, 1e-9)
	t.near(lz, -4, 1e-9)
end)

return suite
