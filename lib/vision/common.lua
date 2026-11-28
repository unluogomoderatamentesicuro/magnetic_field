-- shared by the environments: the field grid, matter, poles, waves

local C = {}
local L, U
local floor, sqrt, sin, cos, exp, abs, min, max, pi, rnd =
  math.floor, math.sqrt, math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.pi, math.random
local TAU = 2 * pi

-- field sampled on a 33 x 17 grid, refreshed a few rows at a time. its slow
-- refresh is what gives the lines of force their weight.
local GW, GH = 33, 17
local gx, gy, ge = {}, {}, {}
for i = 1, GW * GH do gx[i], gy[i], ge[i] = 0, 0, 0 end
local nextrow = 0
function C.grid(nrows)
  local poles, parts, t = U.poles, U.parts, U.rt or 0
  local dis = U.E.distortion
  local sg = U.sing
  for _ = 1, nrows do
    local r = nextrow
    nextrow = (nextrow + 1) % GH
    local y0 = r * 4 - 32
    for c = 0, GW - 1 do
      local x, y = c * 4 - 64, y0
      local i = r * GW + c + 1
      local bx, by, e = 0, 0, 0
      local ox = x + dis * 9 * sin(y * .13 + t * .5)
      local oy = y + dis * 7 * sin(x * .11 - t * .43)
      for k = 1, #poles do
        local pl = poles[k]
        local dx, dy = ox - pl.x, oy - pl.y
        local f = pl.sv * pl.str * pl.grown / (dx * dx + dy * dy + 40)
        bx, by = bx + dx * f, by + dy * f
      end
      for k = 1, #parts do
        local p = parts[k]
        local dx, dy = ox - p.x, oy - p.y
        local d2 = dx * dx + dy * dy
        if d2 < 500 then
          local f = p.q * (.16 + p.e * .3) * p.m * p.env / (d2 + 22)
          bx, by = bx + dx * f, by + dy * f
          e = e + p.e * 30 / (d2 + 30)
        end
      end
      if sg.w > .05 then
        local dx, dy = sg.x - ox, sg.y - oy
        local f = sg.w * 1.6 / (sqrt(dx * dx + dy * dy) + 6) ^ 1.3
        bx, by = bx + (dx - dy * .9) * f, by + (dy + dx * .9) * f
      end
      gx[i], gy[i], ge[i] = gx[i] + (bx - gx[i]) * .55, gy[i] + (by - gy[i]) * .55, ge[i] + (e - ge[i]) * .5
    end
  end
end
function C.at(x, y)
  local fx, fy = (x + 64) * .25, (y + 32) * .25
  if fx < 0 then fx = 0 elseif fx > 31.99 then fx = 31.99 end
  if fy < 0 then fy = 0 elseif fy > 15.99 then fy = 15.99 end
  local ix, iy = fx // 1 | 0, fy // 1 | 0
  fx, fy = fx - ix, fy - iy
  local i = iy * GW + ix + 1
  local a, b, c, d = (1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy
  return gx[i] * a + gx[i + 1] * b + gx[i + GW] * c + gx[i + GW + 1] * d,
    gy[i] * a + gy[i + 1] * b + gy[i + GW] * c + gy[i + GW + 1] * d, ge[i]
end

-- what a passing wavefront does to geometry
local wx, wy, wr, wa, ww, wn = {}, {}, {}, {}, {}, 0
function C.waves()
  wn = 0
  for i = 1, #U.waves do
    local w = U.waves[i]
    local a = w.a * (1 - w.age / w.life)
    if a > .04 then
      wn = wn + 1
      wx[wn], wy[wn], wr[wn], wa[wn], ww[wn] = w.x, w.y, w.r, a * (w.hard and 6 or 3), w.hard and 9 or 5
    end
  end
end
function C.bend(x, y)
  for i = 1, wn do
    local dx, dy = x - wx[i], y - wy[i]
    local d = sqrt(dx * dx + dy * dy) + .01
    local k = (d - wr[i]) / ww[i]
    if k > -1 and k < 1 then
      local a = wa[i] * (1 - k * k) * (k < 0 and -.6 or 1)
      x, y = x + dx / d * a, y + dy / d * a
    end
  end
  return x, y
end

-- lines of force
function C.lines(bright, seeds, reach)
  local t = U.rt or 0
  local dis = U.E.distortion
  local tw = dis * .7 + (U.ent * .5)
  for k = 1, #U.poles do
    local pl = U.poles[k]
    local dir = pl.sv >= 0 and 1 or -1
    local str = abs(pl.sv) * pl.grown
    local n = floor(seeds * (.6 + .4 * pl.str) + .5)
    for s = 1, n do
      local a = TAU * (s + .5 * (k % 2)) / n + sin(t * .07 + k) * .25
      local x, y = pl.x + cos(a) * 4, pl.y + sin(a) * 4
      local lx, ly = C.bend(x, y)
      local steps = floor(.77 * reach * (.55 + .45 * pl.str))
      for q = 1, steps do
        local bx, by, e = C.at(x, y)
        local m = sqrt(bx * bx + by * by)
        if m < .0008 then break end
        bx, by = bx / m * dir, by / m * dir
        if tw > .02 then
          local r = tw * sin(q * .4 + t * 1.1 + s)
          bx, by = bx - by * r, by + bx * r
        end
        x, y = x + bx * 3.4, y + by * 3.4
        if x < -66 or x > 66 or y < -34 or y > 34 then break end
        local ux, uy = C.bend(x, y)
        -- pulses of flux run along the line at the speed of the field
        local fl = (q * .078 - t * (.25 + U.E.field * .9) * dir * dir + s * .37 + k * .5) % 1
        local v = bright * str * (1.25 - q / steps) * (.75 + min(2.2, e * 1.6)) + (fl < .14 and bright * 1.3 * str or 0)
        L.line(lx + 64, ly + 32, ux + 64, uy + 32, v)
        lx, ly = ux, uy
        if U.sing.w > .4 and (x - U.sing.x) ^ 2 + (y - U.sing.y) ^ 2 < 16 then break end
        -- arrived at another pole
        local hit = false
        for j = 1, #U.poles do
          local o = U.poles[j]
          if o ~= pl and q > 2 and (o.x - x) ^ 2 + (o.y - y) ^ 2 < 15 then hit = true break end
        end
        if hit then break end
      end
    end
  end
end

function C.pole(pl, v)
  local x, y = pl.x + 64, pl.y + 32
  local g = pl.grown
  local s = pl.sv
  local ph = pl.ph % 1
  if U.sing.w > .6 then v = v * .4 end
  L.glow(x, y, 4 + 3 * pl.glow + 2 * pl.str, (2.2 + pl.glow * 4) * v * g)
  -- rings leave a north pole, and enter a south pole
  for i = 0, 1 do
    local k = (ph + i * .5) % 1
    if s < 0 then k = 1 - k end
    local a = (1 - k) * (s < 0 and 1 or 1)
    L.ring(x, y, 2.5 + k * (6 + 5 * pl.str), 3.2 * a * g * v, 0, 0)
  end
  if s >= 0 then
    L.line(x - 2, y, x + 2.6, y, 9 * v * g) L.line(x, y - 2, x, y + 2.6, 9 * v * g)
  else
    L.hole(x, y, 2.4, .15)
    L.ring(x, y, 2.2, 8 * v * g)
  end
end

-- one particle. size = mass, light = energy, solid = positive, hollow = negative
function C.part(p, x, y, v)
  local e = p.env * v
  local lit = p.lit or 0
  local r = 1 + p.m * .55
  if p.e > .1 or lit > .05 then L.glow(x, y, 2 + p.m * .7 + min(1.4, p.e) * 4 + lit * 2, (1 + p.e * 3.2 + lit * 3.5) * e) end
  if p.s.inert > .5 then
    L.dot(x, y, (3 + 6 * lit) * e)
  elseif p.q >= 0 then
    L.dot(x, y, (7 + 8 * lit) * e)
    if r > 1.6 then L.glow(x, y, 1, 4.5 * e) end
    if r > 2.1 then L.ring(x, y, r - .3, 2.6 * e) end
  else
    if r > 1.6 then L.ring(x, y, r, (3.4 + 4 * lit) * e)
    else
      L.px(x - 1, y, 4 * e) L.px(x + 1, y, 4 * e) L.px(x, y - 1, 4 * e) L.px(x, y + 1, 4 * e)
    end
    if lit > .2 then L.dot(x, y, 8 * lit * e) end
  end
end

-- wavefronts: double, broken, brightest at birth
function C.wavefront(w, v)
  local a = w.a * (1 - w.age / w.life) * v
  if a < .03 then return end
  local x, y = w.x + 64, w.y + 32
  if w.hard then
    L.ring(x, y, w.r, 11 * a, 0)
    L.ring(x, y, w.r - 2.2, 4 * a, 3, w.age * 2)
    L.ring(x, y, w.r - 5.5, 2.6 * a, 4, -w.age * 3)
    L.ring(x, y, w.r + 2, 2.2 * a, 5, w.age)
    -- interference: where two fronts meet, light doubles
    if w.age < .35 then L.glow(x, y, 16 * (w.age * 2 + .3), (1 - w.age / .35) * 11 * a) end
  else
    L.ring(x, y, w.r, 6 * a, w.r > 7 and 4 or 0, w.age * 5)
    if w.age < .16 then L.glow(x, y, 6, 8 * a) end
  end
end

function C.filament(bo, sx, sy, zoom, v)
  local a, b = bo.a, bo.b
  if a.dark or b.dark then return end
  local x0, y0, x1, y1 = (a.x - sx) * zoom + 64, (a.y - sy) * zoom + 32, (b.x - sx) * zoom + 64, (b.y - sy) * zoom + 32
  local k = min(1, bo.age) * v
  local dx, dy = x1 - x0, y1 - y0
  local d = sqrt(dx * dx + dy * dy) + .1
  -- vibrates at the beat between the two tones
  local amp = min(d * .22, (.6 + (a.e + b.e)) * zoom)
  local beat = sin((U.rt or 0) * (6 + abs(a.hz - b.hz) % 17))
  local n = max(2, floor(d / 3))
  local modes = 1 + (a.shell + b.shell) % 3
  local px, py = x0, y0
  for i = 1, n do
    local f = i / n
    local o = sin(f * pi * modes) * beat * amp
    local x, y = x0 + dx * f - dy / d * o, y0 + dy * f + dx / d * o
    L.line(px, py, x, y, k)
    px, py = x, y
  end
end

function C.singularity(v)
  local sg = U.sing
  if sg.w < .05 then return end
  local x, y, t = sg.x + 64, sg.y + 32, U.rt or 0
  local r = 2 + 4.5 * sg.w + sg.m * 2.2
  L.glow(x, y, r + 7, 5 * sg.w * v)
  L.hole(x, y, r, 0)
  L.ring(x, y, r + .6, 9 * sg.w * v)
  -- accretion
  for i = 1, 3 do
    local rr = r + 2.5 + i * 2.6
    L.orbit(x, y, rr, .42 + .1 * sin(t * .3 + i), .35 + sin(t * .17) * .3, (5.4 - i) * sg.w * v, 3 + i, -t * (3.2 - i * .6))
  end
end

function C.hole(v)
  local w = U.world
  if not (w and w.hole and U.lawstate and U.lawstate.r) then return end
  local l = U.lawstate
  L.hole(l.x + 64, l.y + 32, l.r, 0)
  L.ring(l.x + 64, l.y + 32, l.r + .5, 2.4 * v, 3, U.t * .4)
end

function C.beams(v)
  local w = U.world
  local pl = U.poles[1]
  if not (w and w.beams and pl and U.lawstate and U.lawstate.a) then return end
  local a = U.lawstate.a
  for b = 0, 1 do
    for k = -1, 1 do
      local an = a + b * pi - .035 + k * .045
      local c, s = cos(an), sin(an)
      local x, y = pl.x + 64, pl.y + 32
      L.line(x + c * 5, y + s * 5, x + c * 74, y + s * 74, (k == 0 and 5.5 or 2.4) * v, .4 * v)
    end
  end
end

function C.init(l, u) L, U = l, u end
return C
