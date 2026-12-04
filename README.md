# space

one-knob reverb for norns - a tiny Lua library that turns the built-in reverb into a single "space" control on tuned curves.

norns has a nice reverb in its mix menu, but it has a lot of separate settings: how much goes in, how long the lows and mids ring, how dark the tail is, how late the first reflections come. space ties them together into one value from 0 to 1. Turning it up always sounds like more room: louder, longer, darker and further away. Drop it into any script, give it a param or an encoder, and you get a reverb control that's always in a good place.

**work in progress** - the maths is tested, the curves are still being tuned by ear.

## requirements

- norns (it uses the system reverb params that norns adds to the mix menu)

## install

```
;install https://github.com/mattbx/space
```

This puts the library in `dust/code/space`. It isn't a script, so nothing new shows up in SELECT: other scripts load it.

## use it in a script

```lua
local Space = include("space/lib/space")
local space

function init()
  -- what feeds the reverb: any of the system send params
  -- (rev_cut_input = softcut, rev_eng_input = the engine,
  --  rev_monitor_input = the input monitor, rev_tape_input = tape)
  space = Space.new({inputs = {"rev_cut_input"}})
  space:add_param("space", "space", 0.3)  -- a 0-1 control in PARAMS
  -- ...your own params...
  params:bang()
end

function enc(n, d)
  if n == 3 then params:delta("space", d) end
end

function cleanup()
  space:restore()  -- puts the reverb back how the user had it
end
```

- `Space.new(opts)` - `opts.inputs` lists the send params it drives (default `{"rev_cut_input"}`). It saves the current reverb settings so they can be put back.
- `space:add_param(id, name, default)` - adds a 0-1 control to PARAMS, wired to `set`.
- `space:set(x)` - sets everything from one value, 0 to 1. Use it directly if you'd rather not have a param.
- `space:restore()` - puts back every setting `new()` saved. Call it in `cleanup()`.
- `Space.curves(x)` - just the numbers, for your own screen or tests.

Because it drives the system params themselves, the mix menu shows what space has done, and you can still fine-tune there. Calling `set` switches the reverb on.

## the curves

x is the space value, 0 to 1.

| setting | curve | range | why |
| --- | --- | --- | --- |
| send | off at 0, then -30 dB + 30 dB × √x | -30 to 0 dB | the first small turn is already audible, and the top gets bigger rather than much louder |
| mid time | 0.8 s + 9.2 s × x² | 0.8 to 10 s | a room for most of the range, long tails only near the top, where small moves matter most |
| low time | mid time × 1.2 | 0.96 to 12 s | lows ring a little longer, like a real hall |
| damping | 12 kHz × (3.5 / 12)^x | 12 kHz to 3.5 kHz | exponential, so each step darkens by the same musical amount; bigger, further rooms lose more highs |
| pre delay | 20 ms + 60 ms × x | 20 to 80 ms | a bigger room puts the first reflections later |

The idea of one knob that changes reverb amount, length and tone together comes from hardware effects that have a single space control. The curves here are our own.

## tests

```
lua test/run.lua
```

Plain Lua 5.3 or later, no norns needed. Each check compares the result with a number worked out by hand from the curves (for example, x = 0.25 gives -15 dB, because √0.25 = 0.5). It also checks that `restore` puts every setting back. Bending a curve on purpose makes the checks fail.

## how it was made

Claude (Anthropic's AI) and I made this together. I'd love to say I wrote every line myself, but that would be a bit of a fib: Claude did the heavy lifting, and I planned, steered and listened with real ears. The checks above run before every change.

## licence

MIT, see `LICENSE`. Use it in anything.
