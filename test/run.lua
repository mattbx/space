-- checks for lib/space.lua with plain Lua 5.3 or 5.4, no norns needed:
--   lua test/run.lua
-- Every expected number is worked out from the curves by hand.

util = {clamp = function(x, a, b) return math.max(a, math.min(b, x)) end}
controlspec = {new = function(mn, mx, warp, step, default) return {default = default} end}
local P, acts = {}, {}
params = {
  get = function(_, id) return P[id] end,
  set = function(_, id, v) P[id] = v; if acts[id] then acts[id](v) end end,
  add_control = function(_, id, name, spec) P[id] = spec.default end,
  set_action = function(_, id, f) acts[id] = f end,
}
-- a user's own reverb settings before the script starts
local before = {reverb = 1, rev_cut_input = -9, rev_eng_input = -12,
  rev_mid_time = 6, rev_low_time = 6, rev_hf_damping = 6000, rev_pre_delay = 60}
for id, v in pairs(before) do P[id] = v end

local here = arg[0]:match("(.*/)") or "./"
local Space = dofile(here .. "../lib/space.lua")
local fails = 0
local function near(name, got, want)
  local ok = (got == want) or math.abs(got - want) < 1e-9
  print(string.format("%-34s want %-10s got %s %s", name, tostring(want), tostring(got), ok and "ok" or "FAIL"))
  if not ok then fails = fails + 1 end
end

local space = Space.new({inputs = {"rev_cut_input", "rev_eng_input"}})
space:add_param("space", "space", 0.3)

-- null case: space 0 sends nothing
space:set(0)
near("x=0 send (dB)", P.rev_cut_input, -math.huge)
near("x=0 engine send (dB)", P.rev_eng_input, -math.huge)
near("x=0 mid time (s)", P.rev_mid_time, 0.8)
near("x=0 damping (Hz)", P.rev_hf_damping, 12000)
near("x=0 pre delay (ms)", P.rev_pre_delay, 20)
near("reverb switched on", P.reverb, 2)

-- x=0.25: sqrt is 0.5, so -15 dB; x^2 is 1/16
params:set("space", 0.25)
near("x=0.25 send (dB)", P.rev_cut_input, -15)
near("x=0.25 mid time (s)", P.rev_mid_time, 0.8 + 9.2 / 16)
near("x=0.25 low time = mid * 1.2", P.rev_low_time, (0.8 + 9.2 / 16) * 1.2)
near("x=0.25 pre delay (ms)", P.rev_pre_delay, 35)

-- x=0.5: damping is the geometric mean of 12k and 3.5k
space:set(0.5)
near("x=0.5 damping (Hz)", P.rev_hf_damping, math.sqrt(12000 * 3500))

-- x=1: the top of every range
space:set(1)
near("x=1 send (dB)", P.rev_cut_input, 0)
near("x=1 mid time (s)", P.rev_mid_time, 10)
near("x=1 low time (s)", P.rev_low_time, 12)
near("x=1 damping (Hz)", P.rev_hf_damping, 3500)
near("x=1 pre delay (ms)", P.rev_pre_delay, 80)

-- out of range values clamp
space:set(7)
near("x=7 clamps to 1", space.value, 1)

-- restore puts every setting back
space:restore()
for id, v in pairs(before) do near("restored " .. id, P[id], v) end

print(fails == 0 and "all ok" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
