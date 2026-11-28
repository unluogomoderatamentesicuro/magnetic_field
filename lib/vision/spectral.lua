-- SPECTRAL: what is sounding, as an aurora. the horizontal axis is pitch, the
-- height is where the particle is in space, the folds are its shell. beneath,
-- a photographic plate slowly records every line.
local Z = { name = "SPECTRAL" }
local L, C, U, S
local floor, sqrt, sin, cos, exp, abs, min, max, pi, rnd, log =
  math.floor, math.sqrt, math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.pi, math.random, math.log
local plate = {}
for i = 0, 127 do plate[i] = 0 end
local ph = 0
local last = 0
local amps = {}
function Z.init(l, c, u, s) L, C, U, S = l, c, u, s end
function Z.enter() end
local function X(hz) return log(max(26, hz) / 26) / log(2) * 17.4 + 3 end
local function burn(x, v)
  x = floor(x)
  if x >= 0 and x < 128 then plate[x] = min(13, plate[x] + v) end
end
local function curtain(x, cy, h, a, folds, p, sway, v)
  local y0, y1 = max(1, floor(cy - h * 1.5)), min(53, floor(cy + h * 1.5))
  local b = L.buffer()
  for y = y0, y1 do
    local d = (y - cy) / h
    local g = 1 / (1 + d * d * d * d * 1.6)
    local xx = x + sin(y * folds + p) * sway * (.4 + abs(d) * .7)
    local l = a * g
    L.dot(xx, y, l * v)
    -- the veil: light bleeds downwards in pitch
    if l > 1.1 then
      local ix = floor(xx)
      local j = y * 128 + ix + 1
      local k = l * .34
      local q = 1
      while k > .28 and q < 7 and ix - q >= 0 and ix < 128 do
        b[j - q] = b[j - q] + k * v
        k = k * .66
        q = q + 1
      end
    end
  end
end
function Z.draw(v)
  local now = U.rt or 0
  local dt = min(.2, now - last)
  last = now
  if not U.frozen then ph = ph + dt end
  local dis, ent = U.E.distortion, U.ent
  -- sustained particles
  local sl = S.voices()
  for i = 1, #sl do
    local s = sl[i]
    amps[i] = amps[i] or { a = 0, x = 64, y = 32, f = .1, p = nil }
    local m = amps[i]
    m.a = m.a + (s.a - m.a) * min(1, dt * 5)
    if s.p then
      local p = s.p
      if m.p ~= p then m.p, m.x = p, X(p.hz) end
      m.x = m.x + (X(p.hz) - m.x) * min(1, dt * 8)
      m.y = m.y + (28 + p.y * .62 - m.y) * min(1, dt * 6)
      m.f = .1 + p.shell * .05
      m.r, m.e = p.ratio, p.e + (p.lit or 0) * .5
    end
    if m.a > .002 then
      local a = min(8, 1.2 + 2.1 * log(1 + m.a * 420))
      local sway = 1.2 + (m.e or 0) * 2.4 + dis * 5
      curtain(m.x, m.y, 8 + min(15, 4 * log(1 + m.a * 260)), a, m.f, ph * (1.1 + i * .13) + i, sway, v)
      -- fm sidebands: fainter sheets either side
      local hz = 26 * 2 ^ ((m.x - 3) / 17.4)
      local r = m.r or 1
      local side = (dis * .6 + (m.e or 0) * .5) * a * .5
      if side > .35 then
        curtain(X(hz * (1 + r)), m.y - 4, 5, side, m.f * 1.6, ph * 1.7 + i, sway * 1.4, v)
        if r ~= 1 then curtain(X(abs(hz * (1 - r)) + 24), m.y + 4, 4, side * .7, m.f * 1.6, -ph * 1.4, sway, v) end
      end
      burn(m.x, m.a * 9)
    end
  end
  -- events
  for i = 1, S.np do
    local p = S.partials[i]
    if p.a > 0 then
      local x = X(p.hz)
      local a = min(13, 3.2 * log(1 + p.a * 260))
      local y = 28 + p.y * .62
      local k = p.kind
      local age = p.t
      if k == "ping" or k == "swell" then
        local h = 3 + min(22, age * (k == "ping" and 30 or 12))
        L.line(x, y - h, x, y, .2 * v, a * v) L.line(x, y, x, y + h, a * v, .2 * v)
        if age < .12 then L.glow(x, y, 5, a * .8 * v) end
        burn(x, p.a * 5)
      elseif k == "metal" then
        for q = 0, 3 do
          local xx = x + ({ 0, 9.5, 16, 24 })[q + 1]
          local h = (14 - q * 2.4) * (.4 + min(1, p.a * 5))
          local w = sin(age * (50 + q * 23)) * min(1.6, p.a * 12)
          L.line(xx + w, y - h, xx - w, y + h, a * (1 - q * .22) * v, a * .3 * v)
          burn(xx, p.a * (3 - q * .6))
        end
        if age < .1 then L.glow(x, y, 7, a * .7 * v) end
      elseif k == "click" then
        L.line(x - 2, y, x + 3, y, a * 1.3 * v)
        burn(x, p.a * 6)
      elseif k == "sub" then
        L.glow(x, 46, 9 + p.a * 14, a * .75 * v)
        L.line(1, 53, min(127, x + p.a * 60), 53, a * .5 * v, 0)
        burn(x, p.a * 6)
      elseif k == "burst" or k == "glitch" then
        local w = k == "burst" and (14 + age * 40) or 18
        for _ = 1, floor(6 + a * 5) do
          local xx, yy = x + (rnd() - .5) * 2 * w * rnd(), y + (rnd() - .5) * 44 * rnd()
          if yy < 53 then
            if k == "burst" then L.dot(xx, yy, a * .55 * v)
            else L.line(floor(xx / 4) * 4, floor(yy / 3) * 3, floor(xx / 4) * 4 + 3, floor(yy / 3) * 3, a * .5 * v) end
          end
        end
        burn(x + (rnd() - .5) * w, p.a * 5)
      elseif k == "shock" then
        -- a wave crosses the whole spectrum
        local xx = age * 105
        for y2 = 0, 53 do
          local c = xx - abs(y2 - y) ^ 1.6 * .07
          if c > 0 and c < 128 then L.dot(c, y2, a * .55 * v) L.dot(c - 3, y2, a * .25 * v) L.dot(c - 8, y2, a * .12 * v) end
        end
        burn(xx, p.a * 7)
      end
    end
  end
  -- the plate
  local keep = exp(-dt * (U.frozen and 0 or .32))
  for x = 0, 127 do
    local p = plate[x]
    if p > .15 then
      plate[x] = p * keep
      local n = ent > .2 and (rnd() - .5) * ent * p or 0
      -- rays: the plate glows upwards, like ionised air
      if p > .8 then
        local h = min(40, p * 5 + sin(ph * .9 + x * .31) * 4)
        L.line(x + .5, 55, x + .5 + sin(ph * .3 + x * .05) * 4, 55 - h, min(2.6, p * .55) * v, 0)
      end
      for y = 57, 62 do L.px(x, y, (p + n) * (y == 57 and .35 or .62) * v) end
    end
  end
  -- octaves
  for o = 0, 7 do
    local x = floor(o * 17.4 + 3)
    L.px(x, 55, 2.6 * v)
    L.px(x, 56, (o % 2 == 0) and 2.6 * v or 0)
  end
  if U.sing.w > .3 then
    local x = X(U.fund * 2)
    for k = 1, 5 do L.line(x - k * k, 28, x + k * k, 28, 1.5 * U.sing.w * v) end
  end
end
return Z
