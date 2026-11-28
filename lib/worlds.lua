-- WORLDS
-- not snapshots: each one is a cosmology. its own matter, harmonic lattice,
-- arrangement of poles, laws of motion, rhythm of precession and acoustics.
--
--   lattice   structure of pitch space       fund   fundamental (hz)
--   base      precession in hz               ratios precession per shell (inner to outer)
--   couple    how strongly rhythms entrain   stiff  resistance to quantum jumps
--   mix       voice / pulse / jump / hit gains
--   bed       hum, brightness, dust          affinity  which states it drifts towards

local rnd, sin, cos, pi, floor, sqrt = math.random, math.sin, math.cos, math.pi, math.floor, math.sqrt
local TAU = pi * 2

local function ring(U, n, r, v, o)
  for i = 1, n do
    local a = TAU * i / n
    local c = {}
    for k, val in pairs(o or {}) do c[k] = val end
    c.x, c.y, c.vx, c.vy = cos(a) * r * 1.5, sin(a) * r * 0.85, -sin(a) * v, cos(a) * v
    c.silent = true
    U.birth(c)
  end
end
local function cloud(U, n, o)
  for i = 1, n do
    local c = {}
    for k, val in pairs(o or {}) do c[k] = val end
    c.silent = true
    local p = U.birth(c)
    if p then p.env = rnd() * 0.4 end
  end
end

local W = {}

W[#W + 1] = {
  name = "ZERO POINT", gain = 1.5, note = "VACUUM FLUCTUATION",
  forces = { field = .34, polarity = 0, density = .13, gravity = .04, chaos = .06, inertia = .6, friction = .3, collision = .35, distortion = .05, entropy = .04 },
  lattice = "hollow", fund = 65.4, lo = 65, hi = 2600, roots = { 1, 3 / 2, 4 / 3 },
  species = { lepton = 3, boson = 2, neutrino = 2, dyon = .6 },
  base = 0.16, ratios = { 2, 2, 3 / 2, 1, 1, 2 / 3, 1 / 2 }, couple = 1.2, stiff = .25, glide = 4, life = 1.6,
  mix = { voice = .55, pulse = .7, jump = .9, hit = .8 },
  bed = { hz = 32.7, amp = .05, bright = .12, dust = .12 },
  fx = { cav = .12, cfb = .6, dtime = .71, dfb = .45, dmix = .35, size = 1.8, rt = 14, damp = .35, rmix = .75, drive = 0 },
  poles = { { x = 0, y = 0, s = 1, str = .7, mode = "drift" } },
  state = "STABLE", affinity = { STABLE = 1, FLUID = .8, EXPANSION = .3, COLLAPSE = .2, ENTROPY = .2, SINGULARITY = .1, CHAOTIC = .05 },
  seed = function(U) cloud(U, 3) end,
  -- virtual pairs: matter borrowed from nothing, returned at once
  law = function(U, dt)
    if #U.parts < U.MAXN - 2 and rnd() < dt * 0.22 then
      local x, y, a = (rnd() - .5) * 96, (rnd() - .5) * 46, rnd() * TAU
      for s = -1, 1, 2 do
        U.birth({ x = x + cos(a) * 3 * s, y = y + sin(a) * 3 * s, vx = cos(a) * 11 * s, vy = sin(a) * 11 * s, q = s * .8,
          species = "lepton", life = 1 + rnd() * 1.5, virtual = true, silent = s > 0, e = .7 })
      end
    end
  end,
}

W[#W + 1] = {
  name = "SOLAR STORM", gain = 1.0, note = "CORONAL EJECTION",
  forces = { field = .72, polarity = .05, density = .78, gravity = .3, chaos = .48, inertia = .35, friction = .12, collision = .7, distortion = .4, entropy = .3 },
  lattice = "plasma", fund = 49, lo = 48, hi = 3200, roots = { 1, 3 / 2, 1.2311, 2 },
  species = { lepton = 2, boson = 3, hadron = 2.5, neutrino = 2, muon = 1, dyon = .5 },
  hush = 1.3, base = 0.9, ratios = { 4, 3, 2, 3 / 2, 1, 3 / 4, 1 / 2 }, couple = 1, stiff = .15, glide = 12, life = .5,
  mix = { voice = .6, pulse = .85, jump = .6, hit = 1 },
  bed = { hz = 36.7, amp = .13, bright = .5, dust = .5 },
  fx = { cav = .35, cfb = .55, dtime = .23, dfb = .4, dmix = .3, size = 1, rt = 4, damp = .35, rmix = .35, drive = .3 },
  poles = { { x = -30, y = 6, s = 1, str = 1.2, mode = "drift" }, { x = 30, y = -8, s = -1, str = 1.1, mode = "drift" }, { x = 4, y = -20, s = 1, str = .6, mode = "orbit", cx = 0, cy = 0, rad = 18, w = .5 } },
  state = "FLUID", affinity = { CHAOTIC = 1.3, FLUID = .9, EXPANSION = .8, ENTROPY = .5, SINGULARITY = .35, COLLAPSE = .4, STABLE = .2 },
  seed = function(U) cloud(U, 14) end,
  -- prominences: at intervals a pole throws a jet of matter across the field
  law = function(U, dt)
    local L = U.lawstate
    L.t = (L.t or 5) - dt
    if L.t <= 0 and #U.poles > 0 then
      L.t = 4 + rnd() * 9
      local pl = U.poles[rnd(1, #U.poles)]
      local a = rnd() * TAU
      pl.glow = 1.8
      U.wave(pl.x, pl.y, .7, false)
      for i = 1, 4 do
        U.birth({ x = pl.x + cos(a) * 6, y = pl.y + sin(a) * 6, vx = cos(a + i * .12) * (40 + i * 9), vy = sin(a + i * .12) * (40 + i * 9), e = 1.2, life = 4 + rnd() * 8, silent = i > 1 })
      end
    end
  end,
}

W[#W + 1] = {
  name = "CRYSTALLINE", gain = 1.8, note = "PHONON LATTICE",
  forces = { field = .4, polarity = 0, density = .68, gravity = .05, chaos = .1, inertia = .3, friction = .1, collision = .55, distortion = .05, entropy = .05 },
  lattice = "crystal", fund = 110, lo = 110, hi = 3800, roots = { 1, 3 / 2, 4 / 3 },
  species = { hadron = 3, boson = 3, lepton = 2 },
  base = 0.75, ratios = { 2, 2, 1, 1, 1 / 2, 1 / 2, 1 / 4 }, couple = 1.8, stiff = .1, glide = 20, life = 3,
  mix = { voice = .25, pulse = .9, jump = .8, hit = 1.1 },
  bed = { hz = 55, amp = .035, bright = .5, dust = .06 },
  fx = { cav = .45, cfb = .75, dtime = .3333, dfb = .5, dmix = .4, size = .8, rt = 7, damp = .12, rmix = .5, drive = .02 },
  poles = { { x = -26, y = 0, s = 1, str = .6, mode = "breathe", rad = .3, w = .3 }, { x = 26, y = 0, s = -1, str = .6, mode = "breathe", rad = .3, w = .3 } },
  state = "STABLE", affinity = { STABLE = 1.4, FLUID = .6, EXPANSION = .4, COLLAPSE = .4, CHAOTIC = .15, ENTROPY = .2, SINGULARITY = .15 },
  -- atoms sit on a hexagonal lattice and ring around their sites: energy
  -- travels through the crystal as sound
  seed = function(U)
    local k = 0
    for row = -2, 2 do
      for col = -2, 2 do
        if k < 17 and not (row % 2 ~= 0 and col == 2) then
          local x = col * 21 + (row % 2 ~= 0 and 10.5 or 0)
          local y = row * 11.5
          if rnd() < .85 then
            k = k + 1
            local p = U.birth({ x = x, y = y, vx = 0, vy = 0, site = { x, y }, q = (row + col) % 2 == 0 and .8 or -.8, silent = true })
            if p then p.ph = ((col + row * .5) * .25) % 1 end
          end
        end
      end
    end
  end,
  spawn = function(U)
    -- an interstitial: it travels, striking the lattice
    local a = rnd() * TAU
    U.birth({ x = cos(a) * 58, y = sin(a) * 27, vx = -cos(a) * 42, vy = -sin(a) * 30, species = "lepton", life = 18 })
  end,
  law = function(U, dt)
    local L = U.lawstate
    L.t = (L.t or 3) - dt
    if L.t <= 0 then
      L.t = 2.6666 * rnd(1, 3)
      local n = #U.parts
      if n > 0 then
        local p = U.parts[rnd(1, n)]
        local a = rnd() * TAU
        p.vx, p.vy, p.e = p.vx + cos(a) * 26, p.vy + sin(a) * 26, 1
      end
    end
  end,
}

W[#W + 1] = {
  name = "DARK MATTER", gain = 1.7, note = "UNSEEN MASS",
  forces = { field = .5, polarity = .15, density = .26, gravity = .5, chaos = .1, inertia = .85, friction = .15, collision = .4, distortion = .25, entropy = .12 },
  lattice = "dark", fund = 36.7, lo = 36, hi = 420, roots = { 1, 16 / 15, 3 / 2, 6 / 5 },
  species = { muon = 3, dyon = 2.5, hadron = 1, neutrino = .5 },
  base = 0.21, ratios = { 2, 1, 1, 2 / 3, 1 / 2, 1 / 3, 1 / 4 }, couple = .7, stiff = .3, glide = 2, life = 2,
  mix = { voice = .95, pulse = .8, jump = .5, hit = .8 },
  bed = { hz = 27.5, amp = .22, bright = .1, dust = .05 },
  fx = { cav = .3, cfb = .7, dtime = .93, dfb = .5, dmix = .25, size = 2, rt = 12, damp = .8, rmix = .5, drive = .12 },
  poles = { { x = 14, y = 4, s = -1, str = 1, mode = "orbit", cx = 0, cy = 0, rad = 14, w = .07 } },
  state = "FLUID", affinity = { FLUID = 1, STABLE = .7, COLLAPSE = .9, SINGULARITY = .7, ENTROPY = .4, EXPANSION = .25, CHAOTIC = .05 },
  -- two masses that are never drawn: known only by what they deflect
  seed = function(U)
    cloud(U, 5)
    for s = -1, 1, 2 do
      U.birth({ species = "muon", dark = true, x = 38 * s, y = -10 * s, vx = 0, vy = 7 * s, m = 5, q = .9 * s, life = 1e9, silent = true })
    end
  end,
}

W[#W + 1] = {
  name = "PLASMA", gain = 0.8, note = "TWO-STREAM INSTABILITY",
  forces = { field = .85, polarity = -.12, density = .85, gravity = .25, chaos = .62, inertia = .2, friction = .08, collision = .85, distortion = .65, entropy = .4 },
  lattice = "plasma", fund = 73.4, lo = 55, hi = 5200, roots = { 1, 1.4142, 1.8661, 1.2311 },
  species = { lepton = 2, boson = 3, neutrino = 3, hadron = 1.5, dyon = 1 },
  hush = 1.6, base = 1.35, ratios = { 4, 3, 2, 3 / 2, 4 / 3, 1, 1 / 2 }, couple = .5, stiff = .08, glide = 25, life = .35,
  mix = { voice = .5, pulse = .75, jump = .55, hit = .95 },
  bed = { hz = 49, amp = .12, bright = .9, dust = .8 },
  fx = { cav = .4, cfb = .45, dtime = .11, dfb = .55, dmix = .28, size = .6, rt = 2.2, damp = .15, rmix = .25, drive = .55 },
  poles = { { x = -44, y = -12, s = 1, str = 1, mode = "drift" }, { x = 44, y = 12, s = -1, str = 1, mode = "drift" }, { x = 0, y = 16, s = -1, str = .7, mode = "drift" }, { x = 0, y = -16, s = 1, str = .7, mode = "drift" } },
  state = "CHAOTIC", affinity = { CHAOTIC = 1.4, FLUID = .6, ENTROPY = .8, EXPANSION = .6, COLLAPSE = .4, SINGULARITY = .4, STABLE = .12 },
  seed = function(U) cloud(U, 16, { e = 1 }) end,
  -- opposite charges stream in opposite directions until the streams break
  law = function(U, dt)
    local L = U.lawstate
    L.a = (L.a or 0) + dt * .23
    local c, s = cos(L.a) * 24, sin(L.a) * 12
    for i = 1, #U.parts do
      local p = U.parts[i]
      p.vx, p.vy = p.vx + c * p.q * dt, p.vy + s * p.q * dt
      if rnd() < dt * .05 then p.q = -p.q p.e = math.min(1.5, p.e + .4) end
    end
  end,
}

W[#W + 1] = {
  name = "ORBITAL", gain = 2.1, note = "KEPLER RESONANCE", pairs = .3,
  forces = { field = .6, polarity = .35, density = .42, gravity = .1, chaos = 0, inertia = .5, friction = 0, collision = .3, distortion = .03, entropy = .03 },
  lattice = "orbit", fund = 73.4, lo = 55, hi = 2400, roots = { 1, 3 / 2, 4 / 3 },
  species = { boson = 3, lepton = 2, hadron = 1.5, muon = 1 },
  base = 0.5, ratios = { 8, 6, 4, 3, 2, 3 / 2, 1 }, couple = .9, stiff = .16, glide = 14, life = 3,
  mix = { voice = .35, pulse = 1, jump = .8, hit = .8 },
  bed = { hz = 36.7, amp = .07, bright = .25, dust = .04 },
  fx = { cav = .22, cfb = .6, dtime = .375, dfb = .5, dmix = .42, size = 1.1, rt = 5, damp = .4, rmix = .38, drive = .04 },
  poles = { { x = 0, y = 0, s = 1, str = 1.35, mode = "fix" }, { x = 40, y = 0, s = -1, str = .35, mode = "orbit", cx = 0, cy = 0, rad = 27, w = .19 } },
  state = "STABLE", affinity = { STABLE = 1.4, FLUID = .7, EXPANSION = .4, COLLAPSE = .4, SINGULARITY = .25, CHAOTIC = .15, ENTROPY = .15 },
  seed = function(U)
    for i = 1, 10 do
      local a, r = rnd() * TAU, 8 + i * 2.3
      local v = 40 / sqrt(r) * 2.3
      U.birth({ x = cos(a) * r * 1.25, y = sin(a) * r * .85, vx = -sin(a) * v, vy = cos(a) * v, silent = true })
    end
  end,
  -- orbits are gently corrected towards closed ellipses: rhythm is geometry
  law = function(U, dt)
    local pl = U.poles[1]
    if not pl then return end
    for i = 1, #U.parts do
      local p = U.parts[i]
      local dx, dy = p.x - pl.x, (p.y - pl.y) * 1.4
      local r = sqrt(dx * dx + dy * dy) + 2
      local v = 92 / sqrt(r + 6) * 1.6
      local tx, ty = -dy / r * v, dx / r * v * .72
      local k = dt * .9
      p.vx, p.vy = p.vx + (tx - p.vx) * k, p.vy + (ty - p.vy) * k
    end
  end,
}

W[#W + 1] = {
  name = "COLLAPSE", gain = 1.45, note = "INFALL",
  forces = { field = .55, polarity = .4, density = .6, gravity = .55, chaos = .16, inertia = .55, friction = .25, collision = .65, distortion = .3, entropy = .22 },
  lattice = "subharm", fund = 55, lo = 40, hi = 1400, roots = { 1, 8 / 7, 4 / 3 },
  species = { hadron = 3, dyon = 2, muon = 1.5, boson = 1.5 },
  hush = .5, base = 0.45, ratios = { 6, 4, 3, 2, 1, 2 / 3, 1 / 2 }, couple = 1.5, stiff = .2, glide = 5, life = 1,
  mix = { voice = .7, pulse = .8, jump = .7, hit = 1 },
  bed = { hz = 41.2, amp = .14, bright = .3, dust = .2 },
  fx = { cav = .5, cfb = .8, dtime = .52, dfb = .45, dmix = .3, size = 1.4, rt = 7, damp = .6, rmix = .42, drive = .22 },
  poles = { { x = -34, y = -12, s = 1, str = .8, mode = "breathe", rad = .3, w = .12 }, { x = 34, y = 12, s = 1, str = .8, mode = "breathe", rad = .3, w = .12 }, { x = 0, y = 0, s = -1, str = 1, mode = "fix" } },
  state = "COLLAPSE", affinity = { COLLAPSE = 1.6, SINGULARITY = 1.2, EXPANSION = .8, FLUID = .5, ENTROPY = .5, CHAOTIC = .3, STABLE = .2 },
  seed = function(U) ring(U, 14, 30, 16) end,
  -- infall in cycles: the orbit of everything slowly shrinks, then lets go
  law = function(U, dt)
    local L = U.lawstate
    L.c = ((L.c or 0) + dt / 24) % 1
    local k = -14 * L.c * L.c
    if L.c < (L.last or 0) then
      U.impulse(0, 0, .5)
      k = 0
    end
    L.last = L.c
    for i = 1, #U.parts do
      local p = U.parts[i]
      p.vx, p.vy = p.vx + p.x * k * .06 * dt, p.vy + p.y * k * .08 * dt
    end
  end,
}

W[#W + 1] = {
  name = "INFINITE", gain = 1.8, note = "SLOW MANIFOLD",
  forces = { field = .4, polarity = .05, density = .4, gravity = .12, chaos = .1, inertia = .9, friction = .3, collision = .2, distortion = .15, entropy = .06 },
  lattice = "pure", fund = 49, lo = 48, hi = 1600, roots = { 1, 3 / 2, 5 / 4, 9 / 8 },
  species = { dyon = 3.5, boson = 1.5, lepton = 1.2, muon = .8 },
  base = 0.11, ratios = { 2, 3 / 2, 1, 1, 2 / 3, 1 / 2, 1 / 2 }, couple = .6, stiff = .35, glide = .9, life = 3, flow = .7,
  mix = { voice = 1, pulse = .5, jump = .55, hit = .45 },
  bed = { hz = 49, amp = .12, bright = .3, dust = .03 },
  fx = { cav = .2, cfb = .7, dtime = 1.17, dfb = .55, dmix = .35, size = 2, rt = 18, damp = .45, rmix = .7, drive = .03 },
  poles = { { x = -28, y = 8, s = 1, str = .8, mode = "orbit", cx = 0, cy = 0, rad = 17, w = .04, a = 0 }, { x = 28, y = -8, s = -1, str = .8, mode = "orbit", cx = 0, cy = 0, rad = 17, w = .04, a = pi } },
  state = "FLUID", affinity = { FLUID = 1.3, STABLE = .9, EXPANSION = .7, COLLAPSE = .35, ENTROPY = .25, SINGULARITY = .15, CHAOTIC = .04 },
  seed = function(U) cloud(U, 9) end,
}

W[#W + 1] = {
  name = "MAGNETAR", gain = 1.2, note = "BEAMED EMISSION", pairs = .45,
  forces = { field = .7, polarity = .2, density = .55, gravity = .2, chaos = .15, inertia = .5, friction = .15, collision = .55, distortion = .2, entropy = .12 },
  lattice = "septimal", fund = 58.3, lo = 55, hi = 2800, roots = { 1, 7 / 4, 3 / 2 },
  species = { hadron = 2.5, boson = 2.5, muon = 1.5, lepton = 1.5, neutrino = 1 },
  base = 0.25, ratios = { 4, 3, 2, 1, 1, 1 / 2, 1 / 2 }, couple = .4, stiff = .18, glide = 14, life = 1.4,
  mix = { voice = .3, pulse = .8, jump = .7, hit = 1 },
  bed = { hz = 29.1, amp = .16, bright = .35, dust = .15 },
  fx = { cav = .4, cfb = .6, dtime = .4286, dfb = .5, dmix = .38, size = 1, rt = 4.5, damp = .4, rmix = .34, drive = .18 },
  poles = { { x = 0, y = 0, s = 1, str = 1.3, mode = "fix", b = 1 } },
  state = "STABLE", affinity = { STABLE = 1, FLUID = .9, CHAOTIC = .5, COLLAPSE = .5, SINGULARITY = .5, EXPANSION = .5, ENTROPY = .25 },
  seed = function(U) ring(U, 12, 22, 12) end,
  -- a neutron star: two beams sweep the field. what they cross, sings.
  beams = true,
  law = function(U, dt)
    local L = U.lawstate
    local a0 = L.a or 0
    local a1 = a0 + dt * 1.8 * (1 + U.X.rate) * (.6 + U.E.field * .6)
    L.a = a1
    local pl = U.poles[1]
    if not pl then return end
    for i = 1, #U.parts do
      local p = U.parts[i]
      local th = math.atan(p.y - pl.y, p.x - pl.x)
      local r = sqrt((p.x - pl.x) ^ 2 + (p.y - pl.y) ^ 2) + 4
      local sp, kk = 120 / sqrt(r + 12), dt * .55
      p.vx, p.vy = p.vx + (-sin(th) * sp - p.vx) * kk, p.vy + (cos(th) * sp * .8 - p.vy) * kk
      for b = 0, 1 do
        local rel = (th - a0 - b * pi) % TAU
        if rel > 0 and rel <= a1 - a0 and not p.dark then
          p.e = math.min(1.5, p.e + .5)
          p.ph = 0
          U.say("beam", p)
        end
      end
    end
  end,
}

W[#W + 1] = {
  name = "LACUNA", gain = 1.5, note = "FALSE VACUUM",
  forces = { field = .5, polarity = -.35, density = .45, gravity = .4, chaos = .18, inertia = .6, friction = .2, collision = .5, distortion = .5, entropy = .2 },
  lattice = "bohlen", fund = 61.7, lo = 60, hi = 2200, roots = { 1, 9 / 7, 7 / 5, 5 / 3 },
  species = { boson = 2, dyon = 2, neutrino = 2, lepton = 1.5, hadron = 1 },
  base = 0.33, ratios = { 3, 2, 3 / 2, 1, 1, 2 / 3, 1 / 3 }, couple = -1, stiff = .22, glide = 3, life = 1.2,
  mix = { voice = .7, pulse = .65, jump = .9, hit = .8 },
  bed = { hz = 41.2, amp = .1, bright = .45, dust = .3 },
  fx = { cav = .4, cfb = .85, dtime = .66, dfb = .6, dmix = .4, size = 1.6, rt = 9, damp = .3, rmix = .5, drive = .12 },
  poles = { { x = -46, y = 14, s = 1, str = .6, mode = "drift" }, { x = 46, y = -14, s = -1, str = .6, mode = "drift" } },
  state = "FLUID", affinity = { FLUID = 1, STABLE = .5, ENTROPY = .7, CHAOTIC = .5, EXPANSION = .4, COLLAPSE = .4, SINGULARITY = .3 },
  seed = function(U) ring(U, 10, 24, 10) end,
  -- a wandering hole that nothing can enter. matter circles its edge.
  hole = true,
  law = function(U, dt)
    local L = U.lawstate
    L.t = (L.t or 0) + dt
    L.x, L.y = sin(L.t * .13) * 24, sin(L.t * .19 + 1) * 9
    L.r = 12 + sin(L.t * .31) * 4 + U.E.distortion * 3
    for i = 1, #U.parts do
      local p = U.parts[i]
      local dx, dy = p.x - L.x, p.y - L.y
      local d = sqrt(dx * dx + dy * dy) + .1
      if d < L.r + 8 then
        local k = (L.r + 8 - d) * 9 * dt
        p.vx, p.vy = p.vx + dx / d * k - dy / d * k * .5, p.vy + dy / d * k + dx / d * k * .5
        if d < L.r and (p.vx * dx + p.vy * dy) < 0 then
          local vn = (p.vx * dx + p.vy * dy) / d
          p.vx, p.vy = p.vx - dx / d * vn * 1.7, p.vy - dy / d * vn * 1.7
          if vn < -9 and U.t - p.hitw > .2 then
            p.hitw = U.t
            p.e = math.min(1.5, p.e + .4)
            U.say("rim", p, math.min(1, -vn / 40))
          end
        end
      end
    end
  end,
}

return W
