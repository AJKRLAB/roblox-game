-- Spec: pure sprite animator driving SpriteData cat frames.

local SpriteData = require("../src/shared/SpriteData")
local SpriteAnimator = require("../src/shared/SpriteAnimator")

local suite = { name = "Sprites: animator state machine", tests = {} }
local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

test("Defaults to Idle front frame 1 and every produced frame exists in SpriteData", function(t)
	local a = SpriteAnimator.new(SpriteData.CatActions)
	t.equal(a:frameName(), "Idle_front_1")
	t.ok(SpriteData.CatFrames["Idle_front_1"] ~= nil, "sanity: Idle_front_1 must exist")
	t.equal(a:isPlayingOneShot(), false)
	-- Step through a full loop: every frame name must be a real generated frame.
	for _ = 1, 40 do
		a:update(1 / 30)
		t.ok(SpriteData.CatFrames[a:frameName()] ~= nil, "missing frame " .. a:frameName())
	end
end)

test("Idle loops at 2.6 fps and Run loops at 10 fps through 4 frames", function(t)
	local a = SpriteAnimator.new(SpriteData.CatActions)
	-- Idle: 3 frames, frame duration 1/2.6 = 0.3846 s.
	a:update(0.39)
	t.equal(a:frameName(), "Idle_front_2")
	a:update(0.39)
	t.equal(a:frameName(), "Idle_front_3")
	a:update(0.39)
	t.equal(a:frameName(), "Idle_front_1", "Idle wraps after 3 frames")

	a:setMoving(true)
	t.equal(a:frameName(), "Run_front_1")
	a:update(0.11)
	t.equal(a:frameName(), "Run_front_2")
	a:update(0.10)
	t.equal(a:frameName(), "Run_front_3")
	a:update(0.10)
	t.equal(a:frameName(), "Run_front_4")
	a:update(0.10)
	t.equal(a:frameName(), "Run_front_1", "Run wraps after 4 frames")

	-- Stopping returns to Idle (restarting at frame 1).
	a:update(0.10)
	a:setMoving(false)
	t.equal(a:frameName(), "Idle_front_1")
	t.equal(a:isPlayingOneShot(), false)
end)

test("Facing chooses front/back with hysteresis against flicker", function(t)
	local a = SpriteAnimator.new(SpriteData.CatActions)
	a:setFacingDot(0.8)
	t.equal(a:frameName(), "Idle_front_1")
	a:setFacingDot(-0.8)
	t.equal(a:frameName(), "Idle_back_1")
	-- Small positive value inside the dead-band keeps the previous facing.
	a:setFacingDot(0.05)
	t.equal(a:frameName(), "Idle_back_1")
	a:setFacingDot(0.15)
	t.equal(a:frameName(), "Idle_front_1")
	a:setFacingDot(-0.15)
	t.equal(a:frameName(), "Idle_back_1")
	-- NaN is ignored.
	a:setFacingDot(0 / 0)
	t.equal(a:frameName(), "Idle_back_1")
	-- Facing survives a running change.
	a:setMoving(true)
	a:setFacingDot(0.9)
	t.equal(a:frameName(), "Run_front_1")
	t.ok(SpriteData.CatFrames["Run_front_1"] ~= nil)
	t.ok(SpriteData.CatFrames["Run_back_1"] ~= nil)
end)

test("One-shot actions play their frames, hold, then revert to the base action", function(t)
	local a = SpriteAnimator.new(SpriteData.CatActions)
	a:setMoving(true) -- base is Run
	a:play("Kick")
	t.equal(a:isPlayingOneShot(), true)
	t.equal(a:frameName(), "Kick_front_1")
	-- Kick: 3 frames at 11 fps => frame duration 0.0909, total 0.2727, hold 0.3.
	a:update(0.05)
	t.equal(a:frameName(), "Kick_front_1")
	a:update(0.05) -- t=0.10
	t.equal(a:frameName(), "Kick_front_2")
	a:update(0.10) -- t=0.20
	t.equal(a:frameName(), "Kick_front_3")
	a:update(0.20) -- t=0.40: still holding the last kick frame
	t.equal(a:frameName(), "Kick_front_3")
	t.equal(a:isPlayingOneShot(), true)
	a:update(0.20) -- t=0.60 > 0.2727 + 0.3 => back to base (Run)
	t.equal(a:isPlayingOneShot(), false)
	t.equal(a:frameName(), "Run_front_1")

	-- Base change during a one-shot only takes effect afterwards.
	a:setMoving(false)
	a:play("Pass")
	a:update(0.05)
	a:setMoving(true) -- while Pass is still playing
	t.equal(a:frameName(), "Pass_front_1", "one-shot is not interrupted by base change")
	a:update(0.60) -- Pass total 0.2727 + hold 0.26 = 0.53 => finished, base is now Run
	t.equal(a:isPlayingOneShot(), false)
	t.equal(a:frameName(), "Run_front_1")
end)

test("Celebrate holds its final frame longer and unknown actions are ignored", function(t)
	local a = SpriteAnimator.new(SpriteData.CatActions)
	a:play("Celebrate")
	t.equal(a:frameName(), "Celebrate_front_1")
	-- 3 frames at 5.5 fps: frame dur ~0.1818, total ~0.5455, hold 1.1 -> ~1.645 s.
	a:update(0.20)
	t.equal(a:frameName(), "Celebrate_front_2")
	a:update(0.20)
	t.equal(a:frameName(), "Celebrate_front_3")
	a:update(1.0) -- t=1.40 still holding
	t.equal(a:frameName(), "Celebrate_front_3")
	t.equal(a:isPlayingOneShot(), true)
	a:update(0.30) -- t=1.70 finished
	t.equal(a:frameName(), "Idle_front_1")

	local before = a:frameName()
	a:play("Dance") -- not a real action
	t.equal(a:frameName(), before)
end)

return suite
