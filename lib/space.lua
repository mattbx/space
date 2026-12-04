-- space: one "space" control for norns' built-in reverb
-- https://github.com/mattbx/space - MIT licence
--
-- One value from 0 to 1 sets four of the system reverb's settings at once,
-- each on its own curve, so turning it up always sounds like "more room":
-- louder, longer, further away and darker. Reusable in any norns script.
-- Install this repo (it lands in dust/code/space), then:
--
--   local Space = include("space/lib/space")
--   local space = Space.new({inputs = {"rev_cut_input"}})  -- what feeds the reverb
--   space:add_param("space", "space", 0.3)                  -- a 0-1 control in PARAMS
--   -- and in cleanup(): space:restore()
--
-- It drives the system params (the ones in the mix menu), so the menu shows
-- what the macro did. new() remembers their values and restore() puts them
-- back, so leaving the script doesn't leave the user's mix changed.
--
-- The curves (x = the space value):
--   send      -inf at 0, then -30 dB + 30 * sqrt(x)  (-30 to 0 dB)
--             square root: the first small turn is already audible, and the
--             top of the range doesn't get much louder, only bigger
--   mid time  0.8 s + 9.2 s * x^2                     (0.8 to 10 s)
--             squared: a short room for most of the range, long tails only
--             near the top, where small moves matter most
--   low time  mid time * 1.2   (lows ring a little longer, like a real hall)
--   damping   12 kHz * (3.5 / 12)^x                  (12 kHz down to 3.5 kHz)
--             exponential, so each step darkens by the same musical amount;
--             bigger, further rooms lose more highs
--   pre delay 20 ms + 60 ms * x                       (20 to 80 ms)
--             a bigger room puts the first reflections later

local Space = {}
Space.__index = Space

local OWNED = {"rev_mid_time", "rev_low_time", "rev_hf_damping", "rev_pre_delay", "reverb"}

function Space.new(opts)
  opts = opts or {}
  local self = setmetatable({}, Space)
  self.inputs = opts.inputs or {"rev_cut_input"}
  self.saved = {}
  for _, id in ipairs(OWNED) do self.saved[id] = params:get(id) end
  for _, id in ipairs(self.inputs) do self.saved[id] = params:get(id) end
  self.value = 0
  return self
end

-- the four curves, as plain numbers (handy for tests and screens)
function Space.curves(x)
  x = util.clamp(x, 0, 1)
  local send = x <= 0 and -math.huge or (-30 + 30 * math.sqrt(x))
  local mid = 0.8 + 9.2 * x * x
  return {
    send = send,
    mid = mid,
    low = mid * 1.2,
    damp = 12000 * (3500 / 12000) ^ x,
    pre = 20 + 60 * x,
  }
end

function Space:set(x)
  self.value = util.clamp(x, 0, 1)
  local c = Space.curves(self.value)
  params:set("reverb", 2) -- on
  for _, id in ipairs(self.inputs) do params:set(id, c.send) end
  params:set("rev_mid_time", c.mid)
  params:set("rev_low_time", c.low)
  params:set("rev_hf_damping", c.damp)
  params:set("rev_pre_delay", c.pre)
end

function Space:add_param(id, name, default)
  params:add_control(id, name, controlspec.new(0, 1, "lin", 0.001, default or 0.3))
  params:set_action(id, function(x) self:set(x) end)
end

function Space:restore()
  for id, v in pairs(self.saved) do params:set(id, v) end
end

return Space
