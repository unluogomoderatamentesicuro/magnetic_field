-- INTERFERENCE: no objects, only superposition. the strongest emitters radiate;
-- wavelength is pitch, brightness is agreement.
local I = { name = "INTERFERENCE" }
local L, C, U
local floor, sqrt, sin, cos, exp, abs, min, max, pi, rnd =
  math.floor, math.sqrt, math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.pi, math.random
local K = 3
local src = {}
for i = 1, K do src[i] = { p = nil, a = 0, x = 0, y = 0, ph = 0, k = .5 } end
-- tables instead of functions: 4096 samples per frame
local SN, SQ = {}, {}
for i = 0, 1023 do SN[i] = sin(i / 1024 * 2 * pi) end
for i = 0, 12000 do SQ[i] = sqrt(i * 4) end
local FA = {}
for i = 0, 12000 do FA[i] = 1 / (1 + sqrt(i * 4) * .016) end
local last = 0
local expo = .6
function I.init(l, c, u) L, C, U = l, c, u end
function I.enter() end
local function emitters(dt)
  for i = 1, K do
    local s = src[i]
    if s.p and (s.p.dead) then s.p = nil end
    if not s.p and s.a < .04 then
      local best, bs = nil, .02
      for j = 1, #U.parts do
        local p = U.parts[j]
        local used = false
        for q = 1, K do if src[q].p == p then used = true end end
        local sc = p.env * (.1 + p.e + p.m * .1)
        if not used and sc > bs then best, bs = p, sc end
      end
      s.p = best
      if best then s.x, s.y = best.x, best.y end
    end
    local t = 0
    if s.p then
      t = s.p.env * min(1.5, .42 + s.p.e * .8 + (s.p.lit or 0) * .4)
      local f = min(1, dt * 5)
      s.x, s.y = s.x + (s.p.x - s.x) * f, s.y + (s.p.y - s.y) * f
      -- low tones are long waves
      local lam = max(4.6, 17 - math.log(max(30, s.p.hz) / 30) * 3.1)
      local k = 1024 / lam
      s.k = s.k + (k - s.k) * min(1, dt * 2)
      if not U.frozen then s.ph = s.ph + dt * (700 + s.p.rate * 260) * U.flow end
      -- an emitter that has fallen silent gives way to a louder one
      s.age = (s.age or 0) + dt
      if s.age > 7 and s.p.e < .15 and rnd() < dt * .4 then s.p = nil s.age = 0 end
    end
    s.a = s.a + (t - s.a) * min(1, dt * 3)
  end
end
function I.draw(v)
  local now = U.rt or 0
  local dt = min(.2, now - last)
  last = now
  emitters(dt)
  local buf = L.buffer()
  local s1, s2, s3 = src[1], src[2], src[3]
  local x1, x2, x3 = floor(s1.x + 64), floor(s2.x + 64), floor(s3.x + 64)
  local y1, y2, y3 = s1.y + 32, s2.y + 32, s3.y + 32
  local k1, k2, k3 = s1.k, s2.k, s3.k
  local p1, p2, p3 = s1.ph % 1024, s2.ph % 1024, s3.ph % 1024
  -- the eye adapts: a quiet universe is seen as clearly as a loud one
  local tot = s1.a + s2.a + s3.a
  expo = expo + (tot - expo) * min(1, dt * 1.2)
  local g = 1.5 / (.35 + expo) * min(1, tot * 3)
  local a1, a2, a3 = s1.a * g, s2.a * g, s3.a * g
  local loud = 5 + min(1.6, expo) * 2.6
  local dis = U.E.distortion
  local w1, w2 = 2 + dis * 10, dis * 5
  local ent = U.ent
  for y = 0, 63 do
    local base = y * 128 + 1
    -- the medium itself is warped
    local o = floor(sin(y * .09 + now * .7) * w2 + sin(y * .23 - now * 1.1) * dis * 3)
    local dy1, dy2, dy3 = (y - y1) ^ 2, (y - y2) ^ 2, (y - y3) ^ 2
    for x = y % 2, 127, 2 do
      local X = x + o
      local d = X - x1
      local i = (d * d + dy1) // 4 | 0
      local s = SN[(SQ[i] * k1 - p1) // 1 & 1023] * FA[i] * a1
      d = X - x2
      i = (d * d + dy2) // 4 | 0
      s = s + SN[(SQ[i] * k2 - p2) // 1 & 1023] * FA[i] * a2
      d = X - x3
      i = (d * d + dy3) // 4 | 0
      s = s + SN[(SQ[i] * k3 - p3) // 1 & 1023] * FA[i] * a3
      if s > .05 then
        s = (s * .55 + s * s * .6) * loud
        local j = base + x
        buf[j] = buf[j] + s * v
        -- crests close the halftone and become solid light
        if s > 2.6 and x < 127 then buf[j + 1] = buf[j + 1] + (s - 2.6) * .85 * v end
      end
    end
  end
  -- wavefronts tear the pattern
  for i = 1, #U.waves do
    local w = U.waves[i]
    local a = w.a * (1 - w.age / w.life)
    local x, y = w.x + 64, w.y + 32
    if w.hard then
      for k = 0, 4 do L.ring(x, y, w.r - k * 3.2, 9 * a * v * (1 - k * .18), k > 0 and 2 or 0, w.age * k) end
    else L.ring(x, y, w.r, 6 * a * v) end
  end
  -- poles: perfect silence at the centre of each
  for i = 1, #U.poles do
    local pl = U.poles[i]
    local r = 2.5 + pl.str * 2.2 + sin(pl.ph * 6.28) * .8
    L.hole(pl.x + 64, pl.y + 32, r, 0)
    if pl.sv >= 0 then L.dot(pl.x + 64.5, pl.y + 32.5, 9 * v) else L.ring(pl.x + 64.5, pl.y + 32.5, r, 2.5 * v) end
  end
  if U.sing.w > .1 then C.singularity(v) end
  C.hole(v)
end
return I
