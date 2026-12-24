--!strict
-- BALL HUNT — pure third-person camera math (no Roblox APIs, Lune-testable).
--
-- yawDeg is the camera's orbit azimuth: the camera sits at target + offset
-- where offset = (sin(yaw)*cos(pitch)*dist, sin(pitch)*dist, cos(yaw)*cos(pitch)*dist).
-- yaw = 0    -> camera at +Z looking toward -Z (north).
-- yaw = -90  -> camera at -X looking toward +X (Blue attacks +X).
-- yaw = +90  -> camera at +X looking toward -X (Red attacks -X).

local CameraMath = {}

function CameraMath.clamp(value: number, lo: number, hi: number): number
	if value < lo then
		return lo
	elseif value > hi then
		return hi
	end
	return value
end

function CameraMath.clampPitch(pitchDeg: number, minDeg: number, maxDeg: number): number
	return CameraMath.clamp(pitchDeg, minDeg, maxDeg)
end

-- Camera position offset from the orbit target for the given orbit angles.
function CameraMath.orbitOffset(yawDeg: number, pitchDeg: number, distance: number): (number, number, number)
	local yaw = math.rad(yawDeg)
	local pitch = math.rad(pitchDeg)
	local horizontal = math.cos(pitch) * distance
	return math.sin(yaw) * horizontal, math.sin(pitch) * distance, math.cos(yaw) * horizontal
end

-- Full pose: returns camera position (px, py, pz) and look target (tx, ty, tz).
function CameraMath.pose(targetX: number, targetY: number, targetZ: number, yawDeg: number, pitchDeg: number, distance: number): (number, number, number, number, number, number)
	local ox, oy, oz = CameraMath.orbitOffset(yawDeg, pitchDeg, distance)
	return targetX + ox, targetY + oy, targetZ + oz, targetX, targetY, targetZ
end

-- Converts a local move input (right, forward, each -1..1) into a world X/Z
-- direction relative to the camera yaw. Screen-up = camera forward.
function CameraMath.moveVector(right: number, forward: number, yawDeg: number): (number, number)
	local yaw = math.rad(yawDeg)
	local sy, cy = math.sin(yaw), math.cos(yaw)
	-- Camera forward = (-sin(yaw), -cos(yaw)); camera right = (cos(yaw), -sin(yaw)).
	local dx = cy * right - sy * forward
	local dz = -sy * right - cy * forward
	return dx, dz
end

-- Smooth-follow alpha from a per-second lerp rate.
function CameraMath.followAlpha(lerpRate: number, dt: number): number
	if dt <= 0 then
		return 1
	end
	return 1 - math.exp(-math.max(0, lerpRate) * dt)
end

-- Blends the look target toward the ball when it is close (so the carrier and
-- the ball stay visible). Returns the aim X/Z.
function CameraMath.aimPoint(entityX: number, entityZ: number, ballX: number, ballZ: number, bias: number, maxDistance: number): (number, number)
	local dx = ballX - entityX
	local dz = ballZ - entityZ
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist <= 0.001 or maxDistance <= 0 then
		return entityX, entityZ
	end
	local weight = bias * CameraMath.clamp(1 - dist / maxDistance, 0, 1)
	return entityX + dx * weight, entityZ + dz * weight
end

-- Default orbit yaw so the camera starts behind the local cat looking toward
-- the opponent goal.
function CameraMath.defaultMatchYawDeg(team: string): number
	if team == "Red" then
		return 90
	end
	return -90
end

-- Nudges a horizontal position out of an obstacle by keeping the camera above
-- a minimum world height (simple ground/occlusion guard).
function CameraMath.minCameraY(cameraY: number, minY: number): number
	return math.max(cameraY, minY)
end

return CameraMath
