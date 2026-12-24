--!strict
-- BALL HUNT — pure lobby / hall movement and portal helpers (no Roblox APIs).
-- Zone positions are local to their zone; the server adds the zone origin when
-- syncing world positions to clients. Config values are passed in by callers so
-- this module stays free of Roblox APIs and runs unchanged in Lune tests.

local LobbyLogic = {}

local function clamp(v: number, lo: number, hi: number): number
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

-- Clamps zone-local (x, z) into the rectangle bounds.
function LobbyLogic.clampToBounds(x: number, z: number, bounds: any): (number, number)
	return clamp(x, bounds.MinX, bounds.MaxX), clamp(z, bounds.MinZ, bounds.MaxZ)
end

-- Integrates one movement step inside a zone. Input is a world-space vector
-- (dx, dz) with length <= 1. Returns new local x, z and whether it moved.
function LobbyLogic.step(x: number, z: number, dx: number, dz: number, dt: number, speed: number, bounds: any): (number, number, boolean)
	if dx ~= dx or dz ~= dz or dx == math.huge or dz == math.huge or dx == -math.huge or dz == -math.huge then
		dx, dz = 0, 0
	end
	local mag = math.sqrt(dx * dx + dz * dz)
	if mag > 1 then
		dx /= mag
		dz /= mag
		mag = 1
	end
	if mag < 0.05 then
		return x, z, false
	end
	local nx = x + dx * speed * dt
	local nz = z + dz * speed * dt
	nx, nz = LobbyLogic.clampToBounds(nx, nz, bounds)
	return nx, nz, true
end

-- True when lobby-local (x, z) has entered the glowing PLAY doorway region.
function LobbyLogic.inPortal(x: number, z: number, portal: any): boolean
	local p = portal
	if math.abs(x - p.x) > p.HalfWidth then
		return false
	end
	return z <= p.TriggerZ
end

-- Converts hall-local coordinates to world coordinates.
function LobbyLogic.hallToWorld(lx: number, lz: number, origin: any): (number, number)
	return origin.x + lx, origin.z + lz
end

-- Converts world coordinates to hall-local coordinates.
function LobbyLogic.worldToHall(wx: number, wz: number, origin: any): (number, number)
	return wx - origin.x, wz - origin.z
end

return LobbyLogic
