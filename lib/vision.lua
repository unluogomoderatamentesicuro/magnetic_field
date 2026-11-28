-- VISION
-- directs the environments: transitions, traces, annotations, disturbances.

local V = {}
local U, S, Z, L, C
local floor, sqrt, sin, cos, exp, abs, min, max, pi, rnd =
  math.floor, math.sqrt, math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.pi, math.random

V.modes = {}
V.mode = 1
V.hands = { { "field", "polarity" }, { "density", "collision" }, { "chaos", "distortion" }, { "gravity", "inertia" }, { "friction", "entropy" } }
V.hand = 1

-- transient annotations: how visible each one is, 0..1 (held at > 1 for a while)
local ann = { force = 0, mode = 0, world = 0, memory = 0, state = 0, word = 0, flow = 0 }
V.ann = ann
V.word = ""
V.memory = nil       -- { slots, cursor, shown }
V.worldpick = nil    -- { name, note, live }
V.resetting = 0
local trans, from = nil, 1
local tear, flash = 0, 0
local boot = 0
V.showstate = true
V.noise = true

function V.show(k, t) ann[k] = t or 1.8 end
function V.say(w) V.word = w ann.word = 1.6 end

function V.set_mode(m, quick)
  m = (m - 1) % #V.modes + 1
  if m == V.mode then return end
  from = V.mode
  V.mode = m
  V.modes[m].enter()
  if not quick then
    trans = 0
    -- the wavefront leaves from the brightest matter
    local bx, by, be = 0, 0, .3
    for i = 1, #U.parts do local p = U.parts[i] if p.e > be and not p.dark then bx, by, be = p.x, p.y, p.e end end
    L.center_at(floor(bx + 64), floor(by + 32))
  else trans = nil end
end

function V.ear(kind, a, b, c)
  if kind == "annihilate" then tear = max(tear, .14 + c * .12) flash = max(flash, .14)
  elseif kind == "impulse" then tear = max(tear, .1 + a.a * .18) flash = max(flash, .12 + a.a * .22)
  elseif kind == "nova" then tear, flash = .5, .8
  elseif kind == "storm" then tear = .5
  elseif kind == "fission" then flash = max(flash, .2)
  elseif kind == "state" then ann.state = 3.4
  elseif kind == "world" then ann.state = 2.5 flash = max(flash, .5) L.darken() end
end

local function smooth(k) if k > 1 then k = 1 elseif k < 0 then k = 0 end return k * k * (3 - 2 * k) end
local function lit(k) return smooth(ann[k] / .5) end

-- once per physics tick
local tickn = 0
function V.tick(dt)
  tickn = tickn + 1
  if U.frozen then return end
  for i = 1, #U.parts do
    local p = U.parts[i]
    if not p.dark then
      L.expose(p.x + 64, p.y + 32, (.85 + p.e * 1.6) * p.env * (p.virtual and 1.4 or 1))
      if tickn % 2 == 0 then
        local t = p.track
        if not t then t = { x = {}, y = {}, e = {}, n = 0, i = 0 } p.track = t end
        t.i = t.i % 48 + 1
        t.x[t.i], t.y[t.i], t.e[t.i] = p.x, p.y, p.e + (p.lit or 0) * .4
        if t.n < 48 then t.n = t.n + 1 end
      end
    end
  end
end

-- annotations ---------------------------------------------------------------
local SYM = { field = "FIELD STRENGTH", polarity = "POLARITY", density = "DENSITY", gravity = "GRAVITY", chaos = "CHAOS", inertia = "INERTIA", friction = "FRICTION", collision = "COLLISION", distortion = "DISTORTION", entropy = "ENTROPY" }

-- a hairline scale. the tick is the hand; the point is what the universe
-- actually feels (they differ whenever a state is leaning on the force).
local function gauge(x, y, w, f, v)
  local p, e = U.P[f], U.E[f]
  local lo = f == "polarity" and -1 or 0
  p, e = (p - lo) / (1 - lo), (e - lo) / (1 - lo)
  for i = 0, w, 4 do L.px(x + i, y, 2 * v) end
  if lo < 0 then L.px(x + w / 2, y - 1, 4 * v) L.px(x + w / 2, y + 1, 4 * v) end
  local hx = x + floor(p * w + .5)
  L.line(hx + .5, y - 2, hx + .5, y + 3, 9 * v)
  local ex = x + e * w
  if e < p then L.line(ex, y + .5, hx, y + .5, 1 * v, 3.5 * v) else L.line(hx, y + .5, ex, y + .5, 3.5 * v, 1 * v) end
  L.dot(ex + .5, y + .5, 7 * v)
end

local function shade(y0, y1, k)
  local b = L.buffer()
  k = 1 - k
  for i = y0 * 128 + 1, y1 * 128 + 128 do b[i] = b[i] * k end
end

local function constellation(s, x, y, w, h, v)
  for i = 1, #s.poles do
    local p = s.poles[i]
    local X, Y = x + w / 2 + p.x / 64 * w / 2, y + h / 2 + p.y / 32 * h / 2
    L.dot(X, Y, 9 * v)
    L.ring(X, Y, 2, 2 * v)
  end
  for i = 1, #s.parts do
    local p = s.parts[i]
    if not p.dark then L.dot(x + w / 2 + p.x / 64 * w / 2, y + h / 2 + p.y / 32 * h / 2, 5.5 * v) end
  end
end

local function hud()
  local now = U.rt or 0
  -- the frame of the instrument
  local c = U.frozen and (5 + 2 * sin(now * 3)) or 1.8
  for k = 0, 2 do
    L.px(k, 0, c) L.px(127 - k, 0, c) L.px(k, 63, c) L.px(127 - k, 63, c)
    if k > 0 then L.px(0, k, c) L.px(127, k, c) L.px(0, 63 - k, c) L.px(127, 63 - k, c) end
  end
  if U.frozen then L.px(62, 1, 8) L.px(62, 2, 8) L.px(62, 3, 8) L.px(65, 1, 8) L.px(65, 2, 8) L.px(65, 3, 8) end
  -- accumulated disorder climbs the right edge
  local n = floor(U.ent * 26)
  for i = 1, n do
    if rnd() > U.ent * .5 then L.px(127, 58 - i * 2, 2 + U.ent * 4) end
  end

  -- probe: the hand inside the field
  local pr = U.probe
  local pv = max(min(1, pr.seen), pr.charge)
  if pv > .02 then
    local x, y = pr.x + 64, pr.y + 32
    local b = 7 * pv
    L.line(x - 5, y + .5, x - 2, y + .5, b) L.line(x + 3, y + .5, x + 6, y + .5, b)
    L.line(x + .5, y - 5, x + .5, y - 2, b) L.line(x + .5, y + 3, x + .5, y + 6, b)
    if pr.seen > 0 then
      local pl = U.near_pole(pr.x, pr.y, 10)
      local pt = not pl and U.near_part(pr.x, pr.y, 10)
      if pl then L.ring(pl.x + 64, pl.y + 32, 9, 5 * pv, 2, now) elseif pt then L.ring(pt.x + 64, pt.y + 32, 6, 4 * pv, 2, now) end
    end
    if pr.charge > 0 then
      -- gathering: rings fall towards the point of release
      local ch = pr.charge
      for k = 0, 3 do
        local f = (now * (.7 + ch * 1.8) + k / 4) % 1
        L.ring(x, y, (1 - f) * (9 + 26 * ch) + 1, f * 8 * (.3 + ch), k % 2 == 0 and 0 or 3, now * 2)
      end
      L.glow(x, y, 3 + ch * 9, 3 + ch * 9)
      L.arc(x, y, 7, -pi / 2, -pi / 2 + 2 * pi * ch, 10)
    end
  end

  local quiet = 1 - lit("world")
  local fv = lit("force") * quiet
  local sv = lit("state") * quiet
  local mv = lit("memory")
  if mv > .02 and V.memory then
    shade(44, 63, .92 * mv)
    for i = 1, 8 do
      local x = 2 + (i - 1) * 15.6
      local s = V.memory.slots[i]
      local cur = V.memory.cursor == i
      local b = (cur and 1.2 or .75) * mv
      local x0, x1 = floor(x), floor(x) + 14
      if cur then
        L.line(x0, 46.5, x0 + 3, 46.5, 8 * b) L.line(x1 - 2, 46.5, x1 + 1, 46.5, 8 * b)
        L.line(x0, 60.5, x0 + 3, 60.5, 8 * b) L.line(x1 - 2, 60.5, x1 + 1, 60.5, 8 * b)
      end
      if s then constellation(s, x0, 47, 14, 13, b * 1.3) else L.px(x0 + 7, 53, 3 * b) end
    end
  elseif fv > .02 then
    local h = V.hands[V.hand]
    shade(51, 63, .8 * fv)
    for k = 1, 2 do
      local x = k == 1 and 5 or 69
      L.text(SYM[h[k]], x, 52, 5.5 * fv)
      gauge(x, 60, 54, h[k], fv)
    end
    for i = 1, #V.hands do L.px(61 + (i - 3) * 3 + 2, 62, (i == V.hand and 10 or 2) * fv) end
  elseif sv > .02 and V.showstate then
    local x = 5
    shade(54, 62, .55 * sv)
    L.text(S.now, x, 56, 7 * sv, 2)
  end

  local md = lit("mode")
  if md > .02 then
    local nm = V.modes[V.mode].name
    shade(0, 9, .6 * md)
    L.center(nm, 3, 7 * md, 3)
    for i = 1, #V.modes do L.px(64 + (i - 3) * 4, 10, (i == V.mode and 8 or 1.6) * md) end
  end

  local wd = lit("word")
  if wd > .02 then
    shade(27, 37, .55 * wd)
    L.center(V.word, 30, 9 * wd, 3)
  end
  local fl = lit("flow")
  if fl > .02 then
    shade(54, 62, .6 * fl)
    local w = 72
    local x0 = 28
    for i = 0, 8 do L.px(x0 + i * 9, 59, 2.5 * fl) end
    local f = (math.log(U.flow) / math.log(2) + 4) / 6
    L.line(x0 + f * w + .5, 56, x0 + f * w + .5, 63, 9 * fl)
    L.text("T", x0 - 8, 57, 4 * fl)
    L.px(x0 + 4 / 6 * w, 57, 4 * fl)
  end

  local w = lit("world")
  if w > .02 and V.worldpick then
    shade(0, 63, .72 * w)
    L.line(64 - 44 * w, 24.5, 64 + 44 * w, 24.5, .6, 3 * w)
    L.center(V.worldpick.name, 29, 12 * w, 4)
    L.center(V.worldpick.note, 39, 3.6 * w, 1)
    for i = 1, V.worldpick.n do L.px(64 + (i - (V.worldpick.n + 1) / 2) * 5, 49, (i == V.worldpick.i and 9 or 1.6) * w) end
  end

  -- reset: everything is drawn back to a point
  if V.resetting > 0 then
    local k = V.resetting
    shade(0, 63, k * .7)
    L.ring(64, 32, (1 - k) * 70 + 1, 4 + k * 9)
    L.ring(64, 32, (1 - k) * 92 + 1, 1 + k * 4, 3, now)
    L.glow(64, 32, 2 + k * 14, k * 12)
  end

  if U.ent > .1 and V.noise then
    for _ = 1, floor(U.ent * U.ent * 70) do L.px(rnd(0, 127), rnd(0, 63), rnd() * 5) end
  end
end

-- ignition -------------------------------------------------------------------
local function ignition(t)
  -- one point, one line, then light
  local k = smooth(t / 1.1)
  L.line(64 - 60 * k, 32.5, 64 + 60 * k, 32.5, .6, 2 + (1 - k) * 4)
  L.line(64 + 60 * k, 32.5, 64, 32.5, .3, (1 - k) * 4)
  L.glow(64, 32, 4 + (1 - k) * 8, (1 - smooth((t - 1.2) / 1.2)) * 12)
  local a = smooth((t - .7) / .9) * (1 - smooth((t - 3) / .9))
  for i = 1, 5 do
    local r = max(0, t - .4 - i * .16) * 30
    if r > 0 and r < 130 then L.ring(64, 32, r, max(0, 5 - r * .04) * (1 - i * .12), i % 2 == 0 and 3 or 0, t * .3, .62) end
  end
  if a > .02 then
    shade(24, 42, a * .8)
    L.center("MAGNETIC", 25, 11 * a, 5)
    L.center("FIELD", 35, 11 * a, 5)
  end
end

local lastt = 0
function V.draw()
  local now = U.rt or 0
  local dt = min(.25, now - lastt)
  lastt = now
  for k, v in pairs(ann) do if v > 0 then ann[k] = max(0, v - dt) end end
  tear = max(0, tear - dt)
  flash = max(0, flash - dt * 1.4)
  boot = boot + dt

  local R
  local fade = smooth((boot - 2.2) / 2)
  L.target(L.A)
  if trans then
    trans = trans + dt
    R = -8 + (trans / 1.15) ^ 1.5 * 165
    if R > 158 then trans = nil else V.modes[from].draw(1) end
  end
  if trans then
    hud()
    L.target(L.B)
    V.modes[V.mode].draw(1)
    hud()
    L.present(R)
    return
  end
  V.modes[V.mode].draw(fade)
  if boot < 4.2 then ignition(boot) end
  if fade > .5 then hud() end

  -- the instrument's own instability
  local sh = L.shift
  if tear > 0 and V.noise then
    local y = 1
    while y <= 64 do
      local h = rnd(2, 12)
      local s = rnd() < .4 and floor((rnd() - .5) * 22 * min(1, tear * 4)) or 0
      for q = y, min(64, y + h) do sh[q] = s end
      y = y + h + 1
    end
  elseif U.rev > 0 or U.ent > .45 then
    for q = 1, 64 do sh[q] = floor(sin(q * .22 + now * 5) * (U.rev * .5 + max(0, U.ent - .45) * 3.4) + .5) end
  else
    for q = 1, 64 do sh[q] = 0 end
  end
  L.present(nil, 1 + flash * 1.5)
end

function V.boot() boot = 0 end
function V.booted() return boot > 4 end
function V.busy() return trans ~= nil end

function V.init(deps)
  U, S, Z, L, C = deps.U, deps.S, deps.Z, deps.L, deps.C
  C.init(L, U)
  V.modes = deps.modes
  for i = 1, #V.modes do V.modes[i].init(L, C, U, Z) end
  U.listen(V.ear)
end

return V
