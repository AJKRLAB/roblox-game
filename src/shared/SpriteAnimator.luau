--!strict
-- BALL HUNT — pure sprite animation state (no Roblox APIs, Lune-testable).
--
-- Drives the generated cat frames in SpriteData:
--   base actions: Idle (loop), Run (loop)
--   one-shot actions: Kick, Pass, Celebrate (play once, hold, then revert to base)
-- Facing picks the "front" or "back" frame set using the dot product between the
-- cat's movement/facing direction and the direction to the camera, with a small
-- hysteresis band so side-on cats do not flicker between the two sheets.

local SpriteAnimator = {}
SpriteAnimator.__index = SpriteAnimator

export type Actions = { [string]: { frames: number, fps: number, loop: boolean?, hold: number? } }

function SpriteAnimator.new(actions: Actions)
	local self = setmetatable({}, SpriteAnimator)
	self.actions = actions
	self.baseAction = "Idle"
	self.action = "Idle"
	self.frame = 1
	self.time = 0
	self.oneShot = false
	self.facing = "front"
	self.facingDot = 1
	return self
end

-- Starts playing `action`. Looping actions become the base; non-looping actions
-- lock the animator until their frames + hold time finish.
function SpriteAnimator:play(action: string)
	local meta = self.actions[action]
	if not meta then
		return
	end
	self.action = action
	self.frame = 1
	self.time = 0
	if meta.loop then
		self.oneShot = false
		self.baseAction = action
	else
		self.oneShot = true
	end
end

-- Switches the looping base between Idle and Run (while no one-shot is active).
function SpriteAnimator:setMoving(moving: boolean)
	local wanted = if moving then "Run" else "Idle"
	if self.baseAction == wanted and (self.oneShot or self.action == wanted) then
		return
	end
	self.baseAction = wanted
	if not self.oneShot then
		self.action = wanted
		self.frame = 1
		self.time = 0
	end
end

-- dot = facing · (camera - entity), both normalised in X/Z. Positive means the
-- cat faces the camera ("front"), negative means its back is toward the camera.
function SpriteAnimator:setFacingDot(dot: number)
	if dot ~= dot then
		return
	end
	self.facingDot = dot
	if dot > 0.12 then
		self.facing = "front"
	elseif dot < -0.12 then
		self.facing = "back"
	end
end

function SpriteAnimator:isPlayingOneShot(): boolean
	return self.oneShot
end

function SpriteAnimator:update(dt: number)
	local meta = self.actions[self.action]
	if not meta or dt <= 0 then
		return
	end
	self.time += dt
	local frameDur = 1 / meta.fps
	local total = meta.frames * frameDur
	if meta.loop then
		self.frame = (math.floor(self.time / frameDur) % meta.frames) + 1
		return
	end
	if self.time < total then
		self.frame = math.min(meta.frames, math.floor(self.time / frameDur) + 1)
		return
	end
	self.frame = meta.frames
	if self.time >= total + (meta.hold or 0) then
		-- One-shot finished: drop back to the looping base action.
		self.oneShot = false
		self.action = self.baseAction
		self.frame = 1
		self.time = 0
	end
end

-- Key into SpriteData.CatFrames, e.g. "Run_front_2".
function SpriteAnimator:frameName(): string
	return string.format("%s_%s_%d", self.action, self.facing, self.frame)
end

return SpriteAnimator
