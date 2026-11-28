-- LIGHT
-- a small software renderer: everything is additive light on black, like a
-- phosphor screen. 1.0 = one step of the display. the finished frame is sent
-- with a single screen.poke.

local L = {}
local floor, sqrt, sin, cos, exp, abs, min, max, pi, rnd =
  math.floor, math.sqrt, math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.pi, math.random
local schar, unpack, concat = string.char, table.unpack, table.concat
local W, H, N = 128, 64, 8192

local A, B, PH = {}, {}, {}
for i = 1, N do A[i], B[i], PH[i] = 0, 0, 0 end
local buf = A
L.A, L.B, L.PH = A, B, PH
function L.target(b) buf = b or A end
function L.buffer() return buf end

-- points -----------------------------------------------------------------
function L.px(x, y, v)
  x, y = x // 1 | 0, y // 1 | 0
  if x >= 0 and x < W and y >= 0 and y < H then
    local i = y * W + x + 1
    buf[i] = buf[i] + v
  end
end
local px = L.px

-- sub-pixel point
local function dot(x, y, v)
  x, y = x - .5, y - .5
  local ix, iy = x // 1 | 0, y // 1 | 0
  if ix < 0 or ix >= 127 or iy < 0 or iy >= 63 then
    px(x + .5, y + .5, v)
    return
  end
  local fx, fy = x - ix, y - iy
  local i = iy * W + ix + 1
  local a, b = v * (1 - fy), v * fy
  buf[i] = buf[i] + a * (1 - fx)
  buf[i + 1] = buf[i + 1] + a * fx
  buf[i + 128] = buf[i + 128] + b * (1 - fx)
  buf[i + 129] = buf[i + 129] + b * fx
end
L.dot = dot

-- soft light. kernels are built once per radius.
local kern = {}
for r = 1, 18 do
  local k = { dx = {}, dy = {}, w = {}, n = 0 }
  for y = -r, r do
    for x = -r, r do
      local d = sqrt(x * x + y * y) / (r + .3)
      if d < 1 then
        local w = (1 - d) ^ 2
        if w > 0.015 then
          k.n = k.n + 1
          k.dx[k.n], k.dy[k.n], k.w[k.n] = x, y, w
        end
      end
    end
  end
  kern[r] = k
end
function L.glow(x, y, r, v)
  r = floor(r + .5)
  if r < 1 then dot(x, y, v) return end
  if r > 18 then r = 18 end
  x, y = floor(x), floor(y)
  local k = kern[r]
  local dx, dy, w = k.dx, k.dy, k.w
  if x - r >= 0 and x + r < W and y - r >= 0 and y + r < H then
    local c = y * W + x + 1
    for i = 1, k.n do
      local j = c + dy[i] * W + dx[i]
      buf[j] = buf[j] + v * w[i]
    end
  else
    for i = 1, k.n do
      local X, Y = x + dx[i], y + dy[i]
      if X >= 0 and X < W and Y >= 0 and Y < H then
        local j = Y * W + X + 1
        buf[j] = buf[j] + v * w[i]
      end
    end
  end
end

-- darkness: the only thing that subtracts
function L.hole(x, y, r, edge)
  local r2 = r * r
  for Y = max(0, floor(y - r)), min(63, floor(y + r)) do
    local dy = Y + .5 - y
    local hw = r2 - dy * dy
    if hw > 0 then
      hw = sqrt(hw)
      local base = Y * W + 1
      for X = max(0, floor(x - hw + .5)), min(127, floor(x + hw - .5)) do
        local j = base + X
        buf[j] = buf[j] * (edge or 0)
      end
    end
  end
end

-- fine anti-aliased line, brightness from v0 to v1
function L.line(x0, y0, x1, y1, v0, v1)
  v1 = v1 or v0
  local dx, dy = x1 - x0, y1 - y0
  local n = max(abs(dx), abs(dy))
  if n > 260 or n ~= n then return end
  n = floor(n + .999)
  if n < 1 then n = 1 end
  dx, dy = dx / n, dy / n
  local dv = (v1 - v0) / n
  local x, y, v = x0 - .5, y0 - .5, v0
  if abs(dx) >= abs(dy) then
    for _ = 1, n do
      local ix, iy = (x + .5) // 1 | 0, y // 1 | 0
      if ix >= 0 and ix < W then
        local f = y - iy
        local i = iy * W + ix + 1
        if iy >= 0 and iy < H then buf[i] = buf[i] + v * (1 - f) end
        if iy >= -1 and iy < 63 then buf[i + W] = buf[i + W] + v * f end
      end
      x, y, v = x + dx, y + dy, v + dv
    end
  else
    for _ = 1, n do
      local ix, iy = x // 1 | 0, (y + .5) // 1 | 0
      if iy >= 0 and iy < H then
        local f = x - ix
        local i = iy * W + ix + 1
        if ix >= 0 and ix < W then buf[i] = buf[i] + v * (1 - f) end
        if ix >= -1 and ix < 127 then buf[i + 1] = buf[i + 1] + v * f end
      end
      x, y, v = x + dx, y + dy, v + dv
    end
  end
end

-- ring / arc, with an optional shimmer (frequency, phase, depth)
function L.ring(x, y, r, v, gap, ph, sq)
  if r < .5 then dot(x, y, v) return end
  sq = sq or 1
  local n = floor(2 * pi * r * .9)
  if n < 8 then n = 8 elseif n > 300 then n = 300 end
  local st = 2 * pi / n
  local c, s = cos(st), sin(st)
  local ux, uy = cos(ph or 0), sin(ph or 0)
  gap = gap or 0
  for i = 1, n do
    if gap == 0 or i % gap ~= 0 then
      local X, Y = x + ux * r, y + uy * r * sq
      if X >= 0 and X < 128 and Y >= 0 and Y < 64 then dot(X, Y, v) end
    end
    ux, uy = ux * c - uy * s, ux * s + uy * c
  end
end

-- inclined orbit
function L.orbit(x, y, r, flat, tilt, v, gap, ph)
  local n = floor(2 * pi * r * .8)
  if n < 10 then n = 10 elseif n > 160 then n = 160 end
  local ct, st = cos(tilt), sin(tilt)
  local c, s = cos(2 * pi / n), sin(2 * pi / n)
  local ux, uy = cos(ph or 0), sin(ph or 0)
  for i = 1, n do
    if not gap or i % gap ~= 0 then
      local a, b = ux * r, uy * r * flat
      dot(x + a * ct - b * st, y + a * st + b * ct, v)
    end
    ux, uy = ux * c - uy * s, ux * s + uy * c
  end
end

function L.arc(x, y, r, a0, a1, v)
  local n = floor(abs(a1 - a0) * r) + 2
  local st = (a1 - a0) / n
  for i = 0, n do
    local a = a0 + st * i
    dot(x + cos(a) * r, y + sin(a) * r, v)
  end
end

-- type: a 3x5 engraving ---------------------------------------------------
local G = {
  A = "25755", B = "65656", C = "34443", D = "65556", E = "74647", F = "74644", G = "34553", H = "55755", I = "72227",
  J = "11152", K = "55655", L = "44447", M = "57755", N = "57775", O = "25552", P = "65644", Q = "25573", R = "65655",
  S = "34216", T = "72222", U = "55557", V = "55552", W = "55775", X = "55255", Y = "55222", Z = "71247",
  ["0"] = "25552", ["1"] = "26222", ["2"] = "61247", ["3"] = "61216", ["4"] = "55711", ["5"] = "74616", ["6"] = "34652",
  ["7"] = "71222", ["8"] = "25252", ["9"] = "25316", ["."] = "00002", ["-"] = "00700", ["+"] = "02720", ["="] = "07070",
  ["/"] = "11244", [":"] = "02020", ["<"] = "12421", [">"] = "42124", ["^"] = "25000", ["|"] = "22222", ["_"] = "00007", ["*"] = "05250",
}
local glyph = {}
for ch, rows in pairs(G) do
  local t = {}
  for r = 1, 5 do
    local b = tonumber(rows:sub(r, r))
    if b >= 4 then t[#t + 1] = { 0, r - 1 } end
    if b % 4 >= 2 then t[#t + 1] = { 1, r - 1 } end
    if b % 2 == 1 then t[#t + 1] = { 2, r - 1 } end
  end
  glyph[ch] = t
end
-- three letters need more room than the grid allows
local wide = { N = { "1001", "1101", "1011", "1001", "1001" }, M = { "10001", "11011", "10101", "10001", "10001" }, W = { "10001", "10001", "10101", "11011", "10001" } }
local gw = {}
for ch, rows in pairs(wide) do
  local t = {}
  for r = 1, 5 do for c = 1, #rows[r] do if rows[r]:sub(c, c) == "1" then t[#t + 1] = { c - 1, r - 1 } end end end
  glyph[ch], gw[ch] = t, #rows[1]
end
function L.width(s, track)
  local w = 0
  for c = 1, #s do w = w + (gw[s:sub(c, c)] or 3) + (track or 1) end
  return w - (track or 1)
end
function L.text(s, x, y, v, track)
  if v < .3 then return end
  x, y = floor(x), floor(y)
  local adv = 3 + (track or 1)
  for c = 1, #s do
    local ch = s:sub(c, c)
    local g = glyph[ch]
    if g then for k = 1, #g do px(x + g[k][1], y + g[k][2], v) end end
    x = x + adv + (gw[ch] or 3) - 3
  end
end
function L.center(s, y, v, track) L.text(s, floor((128 - L.width(s, track)) / 2 + .5), y, v, track) end
function L.right(s, x, y, v, track) L.text(s, x - L.width(s, track), y, v, track) end

-- phosphor: light that stays ------------------------------------------------
local act, na = {}, 0
function L.expose(x, y, v)
  x, y = floor(x), floor(y)
  if x >= 0 and x < W and y >= 0 and y < H then
    local i = y * W + x + 1
    local p = PH[i]
    if p == 0 then na = na + 1 act[na] = i end
    p = p + v
    if p > 11 then p = 11 end
    PH[i] = p
  end
end
-- decay = fraction kept per frame
function L.phosphor(decay, gain, floor_)
  local j = 0
  local f = floor_ or .12
  for k = 1, na do
    local i = act[k]
    local p = PH[i] * decay
    if p < f then PH[i] = 0
    else
      PH[i] = p
      j = j + 1
      act[j] = i
      buf[i] = buf[i] + p * gain
    end
  end
  na = j
end
function L.darken() for k = 1, na do PH[act[k]] = 0 end na = 0 end

-- finishing -----------------------------------------------------------------
-- ordered dither keeps dim gradients smooth on sixteen levels
local bayer = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 }
local dith = {}
for y = 0, 63 do
  for x = 0, 127 do dith[y * W + x + 1] = (bayer[(y % 4) * 4 + x % 4 + 1] / 16 - .47) * 2 end
end
local lut = {}
for i = 0, 400 do
  local v = i / 4
  -- linear at the bottom, soft shoulder above level 9
  if v > 9 then v = 9 + 6 * (1 - exp(-(v - 9) / 7)) end
  v = floor(v + .25)
  lut[i] = v > 15 and 15 or v
end
local dist = {}
for y = 0, 63 do for x = 0, 127 do dist[y * W + x + 1] = 0 end end
local dcx, dcy
function L.center_at(cx, cy)
  if dcx == cx and dcy == cy then return end
  dcx, dcy = cx, cy
  for y = 0, 63 do
    for x = 0, 127 do dist[y * W + x + 1] = sqrt((x - cx) ^ 2 + (y - cy) ^ 2) end
  end
end

local rows, row = {}, {}
local shift = {}
for y = 1, 64 do shift[y] = 0 end
L.shift = shift

-- one picture
local function compose(gain)
  gain = gain * 4
  for y = 0, 63 do
    local base = y * W
    local s = shift[y + 1]
    for x = 1, 128 do
      local j = base + x
      local v = A[j]
      if v > 0 then
        A[j] = 0
        v = (v * gain + dith[j]) // 1 | 0
        row[x] = v > 400 and 15 or (v > 0 and lut[v] or 0)
      else row[x] = 0 if v < 0 then A[j] = 0 end end
    end
    if s ~= 0 then
      s = s % 128
      rows[y + 1] = schar(unpack(row, s + 1, 128)) .. (s > 0 and schar(unpack(row, 1, s)) or "")
    else
      rows[y + 1] = schar(unpack(row, 1, 128))
    end
  end
end

-- two pictures, divided by a travelling wavefront that bends what it crosses
local function compose2(R)
  local w = 7
  for y = 0, 63 do
    local base = y * W
    for x = 1, 128 do
      local j = base + x
      local d = dist[j] - R
      local v
      if d > w then v = A[j]
      elseif d < -w then v = B[j]
      else
        local k = 1 - abs(d) / w
        local dx = floor((x - 1 - dcx) / (dist[j] + 1) * k * 5)
        local dy = floor((y - dcy) / (dist[j] + 1) * k * 5)
        local X, Y = x - dx, y - dy
        local q = (X >= 1 and X <= 128 and Y >= 0 and Y < 64) and Y * W + X or j
        v = (d > 0 and (A[q] * (1 - k * .5)) or (B[q] * (1 - k * .5))) + k * k * k * 5
      end
      if v > 0 then
        v = (v * 4 + dith[j]) // 1 | 0
        row[x] = v > 400 and 15 or (v > 0 and lut[v] or 0)
      else row[x] = 0 end
    end
    rows[y + 1] = schar(unpack(row, 1, 128))
  end
  for j = 1, N do A[j], B[j] = 0, 0 end
end

function L.present(R, gain)
  if R then compose2(R) else compose(gain or 1) end
  local s = concat(rows, "", 1, 64)
  if screen.poke then
    screen.poke(0, 0, 128, 64, s)
  else
    -- older systems: pixels, one brightness at a time
    screen.clear()
    screen.aa(0)
    for l = 1, 15 do
      local any = false
      for i = 1, N do
        if s:byte(i) == l then
          if not any then screen.level(l) any = true end
          screen.pixel((i - 1) % W, (i - 1) // W)
        end
      end
      if any then screen.fill() end
    end
  end
  screen.update()
end

return L
