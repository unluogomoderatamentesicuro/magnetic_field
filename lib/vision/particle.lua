-- PARTICLE: a bubble chamber. the plate follows whatever matter is most alive,
-- fiducial marks slide past, and every track is kept.
local P = { name = "PARTICLE" }
local L, C, U, S
local floor, sqrt, sin, cos, exp, abs, min, max, pi, rnd =
  math.floor, math.sqrt, math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.pi, math.random
local TAU = 2 * pi
local cx, cy, zoom, focus, hold = 0, 0, 2.6, nil, 0
local last = 0
function P.init(l, c, u) L, C, U = l, c, u end
function P.enter() focus, hold = nil, 0 end
local function choose(dt)
  hold = hold - dt
  if focus and (focus.dead or focus.env < .1) then focus, hold = nil, 0 end
  if hold > 0 and focus then return end
  local best, bs
  for i = 1, #U.parts do
    local p = U.parts[i]
    if not p.dark and p.env > .2 then
      local s = p.e + (p.lit or 0) * .4 + p.near * .5 + (p == focus and .3 or 0)
      if p.virtual then s = s * .3 end
      if not bs or s > bs then best, bs = p, s end
    end
  end
  if best then
    focus = best
    hold = 5 + rnd() * 5
  end
end
function P.draw(v)
  local now = U.rt or 0
  local dt = min(.2, now - last)
  last = now
  choose(dt)
  local tz = 2.5
  if focus then
    local k = min(1, dt * 2.6)
    cx, cy = cx + (focus.x + focus.vx * .12 - cx) * k, cy + (focus.y + focus.vy * .12 - cy) * k
    tz = 3.1 - min(1.2, focus.spd * .02)
  end
  zoom = zoom + (tz - zoom) * min(1, dt * .8)
  -- fiducials
  local g = 20
  for gx = floor((cx - 64 / zoom) / g), floor((cx + 64 / zoom) / g) + 1 do
    for gy = floor((cy - 32 / zoom) / g), floor((cy + 32 / zoom) / g) + 1 do
      local x, y = (gx * g - cx) * zoom + 64, (gy * g - cy) * zoom + 32
      local e = U.E.distortion
      if e > .05 then x, y = x + sin(gy * 1.7 + now) * e * 6, y + cos(gx * 1.3 + now * .8) * e * 4 end
      L.px(x, y, 3 * v) L.px(x - 1, y, 2 * v) L.px(x + 1, y, 2 * v) L.px(x, y - 1, 2 * v) L.px(x, y + 1, 2 * v)
    end
  end
  -- poles are presences beyond the plate
  for i = 1, #U.poles do
    local pl = U.poles[i]
    local x, y = (pl.x - cx) * zoom + 64, (pl.y - cy) * zoom + 32
    if x > -40 and x < 168 and y > -40 and y < 104 then
      for k = 0, 3 do
        local ph = (pl.ph * .6 + k / 4) % 1
        if pl.sv < 0 then ph = 1 - ph end
        L.ring(x, y, 4 + ph * 34, (1 - ph) * (2.2 + pl.glow * 3) * v)
      end
      L.glow(x, y, 6, 4 * v)
      if pl.sv < 0 then L.hole(x, y, 3.4, 0) end
      L.ring(x, y, 3.6, 5 * v)
    end
  end
  -- tracks
  for i = 1, #U.parts do
    local p = U.parts[i]
    local tr = p.track
    if tr and not p.dark then
      local n = tr.n
      local k = tr.i
      local x1, y1 = (p.x - cx) * zoom + 64, (p.y - cy) * zoom + 32
      local near = abs(x1 - 64) < 190 and abs(y1 - 32) < 150
      if near then
        for q = 0, n - 1 do
          local j = (k - 1 - q) % 48 + 1
          local x0, y0 = (tr.x[j] - cx) * zoom + 64, (tr.y[j] - cy) * zoom + 32
          local f = 1 - q / 48
          local b = f * f * (2.6 + p.e * 2.2) * v * p.env
          if (p == focus) then b = b * 1.9 end
          if abs(x1 - x0) + abs(y1 - y0) < 60 then
            if p.q >= 0 then L.line(x1, y1, x0, y0, b)
            else L.dot(x0, y0, b * 2) L.dot((x0 + x1) * .5, (y0 + y1) * .5, b * 1.4) end
            -- bubbles: where it was struck, it boiled
            local e = tr.e[j]
            if e > .5 and q % 2 == 0 then L.dot(x0 + (j % 3 - 1) * e, y0 + (j % 5 - 2) * .6 * e, e * 4 * f * v) end
          end
          x1, y1 = x0, y0
        end
      end
    end
  end
  for i = 1, #U.bonds do C.filament(U.bonds[i], cx, cy, zoom, 4.5 * v) end
  for i = 1, #U.waves do
    local w = U.waves[i]
    local a = w.a * (1 - w.age / w.life)
    local x, y = (w.x - cx) * zoom + 64, (w.y - cy) * zoom + 32
    L.ring(x, y, w.r * zoom, (w.hard and 9 or 4) * a * v, w.hard and 0 or 3, w.age * 2)
    if w.hard then L.ring(x, y, w.r * zoom - 5, 4 * a * v, 3, -w.age * 2) end
  end
  -- matter, enlarged: nucleus, shells, and the hand of its precession
  for i = 1, #U.parts do
    local p = U.parts[i]
    if not p.dark then
      local x, y = (p.x - cx) * zoom + 64, (p.y - cy) * zoom + 32
      if x > -16 and x < 144 and y > -16 and y < 80 then
        local e = p.env * v
        local lit = p.lit or 0
        local r = 2 + p.m * 1.3
        L.glow(x, y, r + 3 + min(1.4, p.e) * 5, (1.6 + p.e * 3 + lit * 4) * e)
        if p.q >= 0 then L.glow(x, y, r * .8, 7 * e) L.ring(x, y, r, 5 * e)
        else L.hole(x, y, r - .6, .2) L.ring(x, y, r, (6 + 4 * lit) * e) end
        if p.s.inert < .5 then
          local n = min(3, p.shell + 1)
          for s = 1, n do
            local rr = r + 1.6 + s * 2.4
            L.orbit(x, y, rr, .5 + .22 * sin(p.id * 2.1 + s), p.id * 1.7 + s * 1.25 + now * .22 * (s % 2 == 0 and -1 or 1), (2.2 + (lit > .3 and s == n and 5 or 0)) * e, 4 + s, p.ph * TAU * (s % 2 == 0 and -1 or 1))
          end
          local a = p.ph * TAU - pi / 2
          L.dot(x + cos(a) * (r + 4), y + sin(a) * (r + 4), (5 + 8 * lit) * e)
        end
      end
    end
  end
  if focus and not focus.dead then
    local x, y = (focus.x - cx) * zoom + 64, (focus.y - cy) * zoom + 32
    local s = 11 + focus.m * 2 + sin(now * 2) * .6
    local c = 3.4 * v
    for sx = -1, 1, 2 do
      for sy = -1, 1, 2 do
        L.line(x + sx * s, y + sy * s, x + sx * (s - 4), y + sy * s, c)
        L.line(x + sx * s, y + sy * s, x + sx * s, y + sy * (s - 4), c)
      end
    end
    -- the readout keeps a dark margin of its own
    local b = L.buffer()
    local wd = L.width(string.upper(focus.species)) + 2
    for yy = 2, 22 do for xx = 124 - max(22, wd), 125 do local j = yy * 128 + xx + 1 b[j] = b[j] * .12 end end
    L.right(string.format("%.1f", focus.hz), 124, 3, 5 * v)
    L.right((focus.q >= 0 and "+" or "-") .. string.format("%.2f", abs(focus.q)):sub(2), 124, 10, 3.4 * v)
    L.right(string.upper(focus.species), 124, 17, 2.4 * v)
  end
end
return P
