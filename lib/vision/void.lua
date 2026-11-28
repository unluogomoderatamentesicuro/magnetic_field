-- VOID: almost nothing. the field is only known from dust that remembers.
local V = { name = "VOID" }
local L, C, U
local floor, sqrt, sin, cos, exp, abs, min, max, pi, rnd =
  math.floor, math.sqrt, math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.pi, math.random
local dust = {}
local state = 11
local function r() state = (state * 16807) % 2147483647 return state / 2147483647 end
for i = 1, 130 do dust[i] = { x = r() * 124 - 62, y = r() * 60 - 30, g = 0 } end
local seen = {}
local last = 0
function V.init(l, c, u) L, C, U = l, c, u end
function V.enter() end
function V.draw(v)
  local now = U.rt or 0
  local dt = min(.2, now - last)
  last = now
  C.grid(4)
  L.phosphor(U.frozen and 1 or .985, .34 * v, .4)
  -- only three particles are permitted to be seen: those nearest the hand
  for k in pairs(seen) do seen[k] = nil end
  for n = 1, 3 do
    local best, bd
    for i = 1, #U.parts do
      local p = U.parts[i]
      if not seen[p] and not p.dark then
        local d = (p.x - U.probe.x) ^ 2 + (p.y - U.probe.y) ^ 2 - (p.vis or 0) * 500
        if not bd or d < bd then best, bd = p, d end
      end
    end
    if best then seen[best] = true end
  end
  for i = 1, #U.parts do
    local p = U.parts[i]
    p.vis = (p.vis or 0) + ((seen[p] and 1 or 0) - (p.vis or 0)) * min(1, dt * .8)
    local vis = p.vis
    if vis > .03 then
      local x, y = p.x + 64, p.y + 32
      L.dot(x, y, (4 + 9 * min(1, p.e + (p.lit or 0))) * vis * p.env * v)
      if (p.lit or 0) > .1 then L.glow(x, y, 6 + p.m * 2, 2.6 * p.lit * vis * v) end
    elseif p.dark then
      L.hole(p.x + 64, p.y + 32, 7, .1)
    end
  end
  -- dust: everything passing nearby, seen or unseen, stirs it
  local keep = exp(-dt * .55)
  for i = 1, #dust do
    local d = dust[i]
    if not U.frozen then d.g = d.g * keep end
    for j = 1, #U.parts do
      local p = U.parts[j]
      local dx, dy = p.x - d.x, p.y - d.y
      local q = dx * dx + dy * dy
      if q < 70 then d.g = min(1, d.g + (1 - q / 70) * dt * (1.6 + p.e * 4)) end
    end
    for j = 1, #U.waves do
      local w = U.waves[j]
      local dd = abs(sqrt((w.x - d.x) ^ 2 + (w.y - d.y) ^ 2) - w.r)
      if dd < 4 then d.g = min(1, d.g + w.a * (w.hard and .5 or .2)) end
    end
    if d.g > .06 then
      local bx, by = C.at(d.x, d.y)
      local m = sqrt(bx * bx + by * by) + .0001
      bx, by = bx / m, by / m
      local l = 1 + d.g * 2.2
      L.line(d.x + 64 - bx * l, d.y + 32 - by * l, d.x + 64 + bx * l, d.y + 32 + by * l, d.g * 4.6 * v)
    elseif i % 3 == 0 then
      L.px(d.x + 64, d.y + 32, .9 * v)
    end
  end
  for i = 1, #U.waves do
    local w = U.waves[i]
    if w.hard then L.ring(w.x + 64, w.y + 32, w.r, 5 * w.a * (1 - w.age / w.life) * v, 5, w.age) end
  end
  for i = 1, #U.poles do
    local pl = U.poles[i]
    local b = .5 + .5 * sin(pl.ph * 2 * pi)
    L.dot(pl.x + 64, pl.y + 32, (1.5 + 3.5 * b + pl.glow * 5) * v)
  end
  if U.sing.w > .1 then
    L.ring(U.sing.x + 64, U.sing.y + 32, 4 + U.sing.m * 3, 5 * U.sing.w * v, 2, now)
  end
  -- a horizon, curved by what cannot be seen
  local k = 4 + U.temp * 3
  for x = 0, 127, 3 do
    local y = 58 - sin(x / 127 * pi) * k
    L.px(x, y, 1.1 * v)
  end
end
return V
