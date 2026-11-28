-- UNIVERSE
-- physics. coordinates are screen pixels around the centre: x -64..64, y -32..32.
-- nothing here draws or plays: it only lets things happen and announces them.

local U = {}
local matter, S -- injected (matter, states)

local rnd, sin, cos, sqrt, exp, abs, floor, pi, max, min, log =
  math.random, math.sin, math.cos, math.sqrt, math.exp, math.abs, math.floor, math.pi, math.max, math.min, math.log
local TAU = 2 * pi

U.MAXN = 24
U.MAXPOLES = 5
U.FORCES = { "field", "polarity", "density", "gravity", "chaos", "inertia", "friction", "collision", "distortion", "entropy" }

local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
local function rrange(t) return t[1] + (t[2] - t[1]) * rnd() end
U.clamp = clamp

-- what the hand sets (P), what the universe feels (E), what the state adds (X)
U.P = { field = .5, polarity = 0, density = .4, gravity = .2, chaos = .2, inertia = .4, friction = .2, collision = .5, distortion = .2, entropy = .1 }
U.E = {}
for k, v in pairs(U.P) do U.E[k] = v end
U.X = {}

U.parts, U.poles, U.waves, U.bonds = {}, {}, {}, {}
U.t, U.flow, U.frozen = 0, 1, false
U.ent = 0              -- accumulated entropy 0..1
U.temp, U.sync, U.mid = 0, 0, 0
U.probe = { x = 22, y = -8, seen = 0, charge = 0 }
U.sing = { x = 0, y = 0, m = 0, w = 0 }
U.vortex = { x = 0, y = 0, a = 0 }
U.rev = 0              -- polarity storm (seconds left)
U.lens = 0
U.breath = 1
U.serial = 0
U.world = nil

-- announcements -------------------------------------------------------
local ears = {}
function U.listen(f) ears[#ears + 1] = f end
local function say(kind, a, b, c, d, e)
  for i = 1, #ears do ears[i](kind, a, b, c, d, e) end
end
U.say = say

-- birth ---------------------------------------------------------------
local update_shell, update_pitch -- below

local function pick_species()
  local w, tot = U.world.species, 0
  for i = 1, #matter.order do tot = tot + (w[matter.order[i]] or 0) end
  local r = rnd() * tot
  for i = 1, #matter.order do
    local n = matter.order[i]
    r = r - (w[n] or 0)
    if r <= 0 and (w[n] or 0) > 0 then return n end
  end
  return "boson"
end

function U.birth(o)
  if #U.parts >= U.MAXN then return end
  o = o or {}
  local name = o.species or pick_species()
  local s = matter.species[name]
  U.serial = U.serial + 1
  local q = o.q or ((rnd() < 0.5 and -1 or 1) * (0.45 + 0.55 * rnd()))
  local life = rrange(s.life) * (U.world.life or 1)
  local p = {
    id = U.serial, species = name, s = s,
    x = o.x or (rnd() - .5) * 90, y = o.y or (rnd() - .5) * 44,
    vx = o.vx or (rnd() - .5) * 14, vy = o.vy or (rnd() - .5) * 14,
    m = o.m or rrange(s.m), q = q,
    e = o.e or 0.5, age = 0, life = o.life or life, env = 0, dying = false,
    ph = rnd(), rate = 1, shell = -1, deg = rnd(0, 2), detune = 0, wander = rnd() * 100,
    ratio = s.ratio[rnd(1, #s.ratio)], harm = rnd(), hz = 0, hzt = 0,
    pole = nil, b = 0, r = 30, spd = 0, ax = 0, ay = 0, sx = 0, hitw = 0,
    dark = o.dark or false, virtual = o.virtual or false, site = o.site, dang = 0, sup = 0,
  }
  U.parts[#U.parts + 1] = p
  p.since = 0
  update_shell(p, 0)
  update_pitch(p, 1)
  p.jumped = nil
  if not o.silent then say("birth", p) end
  return p
end

local function kill(i, cause)
  local p = U.parts[i]
  p.dead = true
  table.remove(U.parts, i)
  say("death", p, cause)
end

function U.add_pole(o)
  if #U.poles >= U.MAXPOLES then
    -- the field can only hold so many: the oldest is torn out
    say("pole", table.remove(U.poles, 1), "out")
  end
  local roots = U.world.roots or { 1, 3 / 2, 4 / 3, 5 / 4, 9 / 8 }
  local pl = {
    x = o.x or 0, y = o.y or 0, s = o.s or 1, str = o.str or 1, root = o.root or roots[(#U.poles % #roots) + 1],
    ph = rnd(), glow = 1, mode = o.mode or "drift", cx = o.x or 0, cy = o.y or 0,
    rad = o.rad or 0, w = o.w or 0.2, a = o.a or rnd() * TAU, grown = 0, s0 = o.s or 1, sv = o.s or 1, b = o.b or 0,
  }
  if o.mode == "orbit" then pl.cx, pl.cy = o.cx or 0, o.cy or 0 end
  U.poles[#U.poles + 1] = pl
  say("pole", pl, "in")
  return pl
end

function U.remove_pole(pl)
  for i = 1, #U.poles do
    if U.poles[i] == pl then table.remove(U.poles, i) say("pole", pl, "out") return end
  end
end

function U.near_pole(x, y, r)
  local best, bd = nil, r or 9
  for i = 1, #U.poles do
    local pl = U.poles[i]
    local d = sqrt((pl.x - x) ^ 2 + (pl.y - y) ^ 2)
    if d < bd then best, bd = pl, d end
  end
  return best, bd
end

function U.near_part(x, y, r)
  local best, bd = nil, r or 6
  for i = 1, #U.parts do
    local p = U.parts[i]
    local d = sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2)
    if d < bd then best, bd = p, d end
  end
  return best, bd
end

-- waves ---------------------------------------------------------------
-- soft waves are only light. hard waves carry momentum.
function U.wave(x, y, power, hard)
  local w = { x = x, y = y, r = 0, v = hard and (46 + 30 * power) or (24 + 20 * power), a = power, age = 0, hard = hard, wd = hard and 7 or 3.5, life = hard and 3.2 or 1.1 }
  if #U.waves >= 7 then
    local k = 1
    for i = 1, #U.waves do if not U.waves[i].hard then k = i break end end
    table.remove(U.waves, k)
  end
  U.waves[#U.waves + 1] = w
  return w
end

-- FIELD IMPULSE
function U.impulse(x, y, power)
  local w = U.wave(x, y, power, true)
  U.ent = clamp(U.ent + (U.ent > 0.6 and -0.12 or 0.02) * power, 0, 1)
  say("impulse", w)
  return w
end

-- temporary disturbances: what happens depends on what the hand touches
function U.disturb(x, y)
  local pl = U.near_pole(x, y, 10)
  if pl then
    U.rev = 5
    for i = 1, #U.poles do U.poles[i].glow = 1.6 end
    U.wave(pl.x, pl.y, 0.6, false)
    say("storm", pl.x, pl.y)
    return "REVERSAL"
  end
  local p = U.near_part(x, y, 10)
  if p then
    -- fission: the particle tears into fragments
    local n = min(3, U.MAXN - #U.parts)
    for i = 1, n do
      local a = TAU * i / n + rnd()
      U.birth({ x = p.x + cos(a) * 3, y = p.y + sin(a) * 3, vx = cos(a) * 34, vy = sin(a) * 34, species = p.species,
        q = -p.q * (0.6 + 0.4 * rnd()), m = p.m * 0.55, life = 6 + rnd() * 8, e = 1, silent = true })
    end
    p.e = 1.5
    U.wave(p.x, p.y, 0.8, false)
    say("fission", p)
    return "FISSION"
  end
  U.vortex.x, U.vortex.y, U.vortex.a = x, y, 1
  U.wave(x, y, 0.5, false)
  say("vortex", x, y)
  return "VORTEX"
end

-- the five shells ------------------------------------------------------
function update_shell(p, dt)
  local best, bs, bd = nil, -1, 60
  local poles = U.poles
  for i = 1, #poles do
    local pl = poles[i]
    local dx, dy = pl.x - p.x, pl.y - p.y
    local d = sqrt(dx * dx + dy * dy)
    local s = pl.str / (d + 6)
    if pl == p.pole then s = s * 1.25 end
    if s > bs then best, bs, bd = pl, s, d end
  end
  if U.sing.w > 0.4 then
    bd = sqrt((U.sing.x - p.x) ^ 2 + (U.sing.y - p.y) ^ 2)
  elseif not best then
    bd = sqrt(p.x * p.x + p.y * p.y)
  end
  p.r = bd
  local v = clamp(log(1 + bd / 5) * 2.31, 0, 6.99)
  if p.shell < 0 then
    p.shell, p.pole = floor(v), best
  elseif best ~= p.pole or abs(v - (p.shell + .5)) > 0.5 + U.world.stiff then
    local from, fp = p.shell, p.pole
    p.shell, p.pole = floor(v), best
    if from ~= p.shell or fp ~= best then
      if p.since > U.world.hush then
        p.since = 0
        p.e = min(1.5, p.e + 0.22)
        p.jumped = from
      end
    end
  end
  p.since = p.since + dt
end

function update_pitch(p, dt)
  local w, X, E = U.world, U.X, U.E
  local deg = (6 - p.shell) + p.deg + (w.degoff or 0)
  -- repulsion tears the register apart, attraction gathers it around the root
  deg = max(0, floor(3.5 + (deg - 3.5) * (1 - E.polarity * .6) + .5))
  local ratio = matter.ratio(w.lat, deg)
  local lr = log(ratio) * (1 + (X.stretch or 0))
  local uni = X.unison or 0
  lr = lr * (1 - uni)
  local root = p.pole and p.pole.root or 1
  root = root ^ (1 - uni)
  p.wander = p.wander + dt
  local det = sin(p.wander * 0.37 + p.id) * (U.ent * U.ent * 0.11 + (X.detune or 0) * 0.06) + p.detune
  local hz = U.fund * root * 2 ^ p.s.oct * exp(lr + det)
  local lo, hi = w.lo or 40, w.hi or 2400
  -- gravity weighs on pitch as it does on matter
  hi = max(lo * 2, hi * 2 ^ (-2.6 * max(0, E.gravity - .2)))
  if p.s.oct < 0 then lo, hi = 28, 110 end
  while hz > hi do hz = hz * 0.5 end
  while hz < lo do hz = hz * 2 end
  if p.jumped or p.hz <= 0 or p.hzt <= 0 then p.hzt = hz else p.hzt = p.hzt + (hz - p.hzt) * min(1, dt * 6) end
  if p.hz <= 0 then p.hz = hz end
  local k = min(1, dt * (w.glide or 7) * (1.7 - 1.4 * E.inertia))
  p.hz = p.hz + (p.hzt - p.hz) * k
end

-- the step ---------------------------------------------------------------
U.fund = 55
local speedcap = 95

function U.step(rdt)
  local world = U.world
  local dt = rdt * U.flow * U.breath
  if U.frozen then dt = 0 end
  U.rt = (U.rt or 0) + rdt
  local probe = U.probe
  probe.seen = max(0, probe.seen - rdt)

  S.mix(U, rdt)
  local E, X, P = U.E, U.X, U.P
  if dt <= 0 then return end
  U.t = U.t + dt
  local t = U.t

  U.rev = max(0, U.rev - dt)
  U.lens = max(0, U.lens - dt)
  U.vortex.a = U.vortex.a * exp(-dt * 0.28)
  local revs = U.rev > 0 and -1 or 1

  -- poles
  local poles = U.poles
  local sg = U.sing
  local targetw = X.sing
  sg.w = sg.w + (targetw - sg.w) * min(1, dt * 0.7)
  for i = 1, #poles do
    local pl = poles[i]
    pl.grown = min(1, pl.grown + dt * 0.8)
    pl.ph = pl.ph + dt * (0.25 + 0.5 * E.field) * (0.6 + 0.4 * pl.root)
    pl.glow = pl.glow * exp(-dt * 1.4)
    pl.sv = pl.sv + (pl.s * revs - pl.sv) * min(1, dt * 5)
    pl.a = pl.a + pl.w * dt * (1 + X.rate * 0.5)
    local tx, ty = pl.x, pl.y
    if pl.mode == "orbit" then
      tx, ty = pl.cx + cos(pl.a) * pl.rad * 1.5, pl.cy + sin(pl.a) * pl.rad * 0.85
    elseif pl.mode == "drift" then
      tx, ty = pl.cx + sin(t * 0.11 + pl.a) * 4 * (1 + 3 * E.chaos), pl.cy + cos(t * 0.137 + pl.a * 1.7) * 3 * (1 + 2 * E.chaos)
    elseif pl.mode == "breathe" then
      tx, ty = pl.cx * (1 + pl.rad * sin(pl.a)), pl.cy * (1 + pl.rad * sin(pl.a))
    end
    if sg.w > 0.05 then
      local k = sg.w * 0.8
      tx, ty = tx + (sg.x + cos(pl.a * 3) * 7 - tx) * k, ty + (sg.y + sin(pl.a * 3) * 5 - ty) * k
    end
    pl.x = pl.x + (tx - pl.x) * min(1, dt * 1.6)
    pl.y = pl.y + (ty - pl.y) * min(1, dt * 1.6)
  end

  if world.law then world.law(U, dt) end

  local parts = U.parts
  local n = #parts
  local pol = E.polarity * revs
  local kfield = E.field * 5200
  local kpair = E.field * 760 * (world.pairs or 1)
  local kinv = 1 / (0.35 + E.inertia * 2.6)
  local fr = exp(-dt * (0.05 + E.friction * 1.9) / (0.5 + E.inertia * 1.5))
  local grav = E.gravity * 22
  local flow = (1.5 + E.chaos * 26 + X.flow * 12)
  local lens = E.distortion
  local coll = E.collision
  local couple = world.couple or 1

  -- barycentre
  local bx, by, bm = 0, 0, 0.001
  for i = 1, n do
    local p = parts[i]
    bx, by, bm = bx + p.x * p.m, by + p.y * p.m, bm + p.m
    p.ax, p.ay, p.sync = 0, 0, 0
    p.near = 0
  end
  bx, by = bx / bm, by / bm
  U.bx, U.by = bx, by

  -- pair interactions
  local bonds = U.bonds
  for i = 1, #bonds do bonds[i].live = false end
  local dead
  for i = 1, n - 1 do
    local a = parts[i]
    local aq, ax, ay = a.q, a.x, a.y
    for j = i + 1, n do
      local b = parts[j]
      local dx, dy = b.x - ax, b.y - ay
      local d2 = dx * dx + dy * dy
      if d2 < 1500 then
        local d = sqrt(d2) + 0.01
        local qq = aq * b.q
        local inert = (1 - a.s.inert) * (1 - b.s.inert)
        -- natural law: opposites attract. polarity bends the law.
        local s = -qq * (1 - abs(pol)) + pol * 0.8
        local f = kpair * s / (d2 + 22) * inert
        -- short range: matter cannot overlap
        if d < 8 then f = f - (8 - d) * (5 + 8 * coll) * inert end
        -- orbiting companions: a lateral force for bound opposites
        local ux, uy = dx / d, dy / d
        local lat = (d < 16 and qq < 0) and f * 0.35 or 0
        local fx, fy = ux * f - uy * lat, uy * f + ux * lat
        a.ax, a.ay = a.ax + fx, a.ay + fy
        b.ax, b.ay = b.ax - fx, b.ay - fy
        if d < 26 then
          local w = 1 - d / 26
          a.near, b.near = a.near + w, b.near + w
          -- rhythms entrain one another: opposites lock, likes syncopate
          local c = (qq < 0 and 1 or -0.6) * w * couple
          local sd = sin((b.ph - a.ph) * TAU) * c
          a.sync, b.sync = a.sync + sd, b.sync - sd
          if d < 13 and qq < 0 and inert > 0.5 then
            -- bond: a filament between two particles
            local found
            for k = 1, #bonds do
              local bo = bonds[k]
              if (bo.a == a and bo.b == b) then found = bo break end
            end
            if found then
              found.live, found.age, found.d = true, found.age + dt, d
              if found.age > 0.8 and not found.sung then
                found.sung = true
                say("bond", a, b)
              end
            elseif #bonds < 10 then
              bonds[#bonds + 1] = { a = a, b = b, age = 0, live = true, d = d, sung = false }
            end
          end
        end
        -- collision
        if d < 4.4 and inert > 0.05 then
          local rv = (b.vx - a.vx) * ux + (b.vy - a.vy) * uy
          if rv < -1 and t - a.hitw > 0.07 and t - b.hitw > 0.07 then
            a.hitw, b.hitw = t, t
            local pw = clamp(-rv / 62, 0, 1.3) * (0.25 + 0.85 * coll)
            local im = -rv * (0.85 + coll * 0.6) / (1 / a.m + 1 / b.m)
            a.vx, a.vy = a.vx - ux * im / a.m, a.vy - uy * im / a.m
            b.vx, b.vy = b.vx + ux * im / b.m, b.vy + uy * im / b.m
            a.e, b.e = min(1.5, a.e + pw), min(1.5, b.e + pw)
            local mx, my = (a.x + b.x) * .5, (a.y + b.y) * .5
            if pw > 0.12 then U.wave(mx, my, pw, false) end
            U.ent = min(1, U.ent + pw * 0.004 * E.entropy)
            say("hit", a, b, pw, mx, my)
            -- annihilation
            if qq < -0.25 and pw > 0.5 and rnd() < coll * 0.5 and not (a.dark or b.dark) then
              dead = dead or {}
              dead[a], dead[b] = true, true
              U.wave(mx, my, 0.5 + pw * .5, false)
              say("annihilate", mx, my, pw, a, b)
            elseif pw > 0.75 and rnd() < E.chaos * 0.35 then
              a.q = -a.q
            end
          end
        end
      end
    end
  end
  for i = #bonds, 1, -1 do
    local bo = bonds[i]
    if not bo.live or bo.a.dead or bo.b.dead then
      if bo.age > 1.5 then say("unbond", bo.a, bo.b) end
      table.remove(bonds, i)
    end
  end

  -- motion
  local R = X.reach
  local tsum, cx, sx = 0, 0, 0
  local i = 1
  while i <= #parts do
    local p = parts[i]
    local x, y = p.x, p.y
    local b = 0
    local fx, fy = p.ax, p.ay
    local free = 1 - p.s.inert * 0.7
    for k = 1, #poles do
      local pl = poles[k]
      local dx, dy = pl.x - x, pl.y - y
      local d2 = dx * dx + dy * dy
      local g = pl.str * pl.grown
      local s = -p.q * pl.sv * (1 - abs(pol)) + pol * 0.8
      -- gravity-like binding keeps orbits possible whatever the charge
      local f = kfield * g * (s * 0.6 + 0.28) / (d2 + 90)
      if d2 < 60 then f = f - (60 - d2) * 1.6 end
      local d = sqrt(d2) + 0.01
      dx, dy = dx / d, dy / d
      fx, fy = fx + dx * f, fy + dy * f
      -- stirring: every pole drags space around itself
      local sw = pl.sv * g * E.field * 620 / (d2 + 260)
      fx, fy = fx - dy * sw, fy + dx * sw
      b = b + pl.sv * g * 420 / (d2 + 420)
    end
    p.b = abs(b)
    -- gravity
    local gx, gy = bx - x, by - y
    local gd = sqrt(gx * gx + gy * gy) + 6
    fx, fy = fx + gx / gd * grav, fy + gy / gd * grav * 0.8
    -- flow (curl of slow noise): the weather of the universe
    local n1 = sin(y * 0.11 + t * 0.31 + p.id * .7) + sin(y * 0.043 - t * 0.17 + x * 0.02)
    local n2 = sin(x * 0.083 - t * 0.27 + p.id * 1.3) + sin(x * 0.037 + t * 0.19 - y * 0.03)
    fx, fy = fx + n1 * flow, fy + n2 * flow
    -- chaos: kicks
    if rnd() < E.chaos * E.chaos * dt * 2.4 then
      local a = rnd() * TAU
      local k = 18 + 40 * E.chaos
      p.vx, p.vy = p.vx + cos(a) * k, p.vy + sin(a) * k
      p.e = min(1.5, p.e + 0.25)
    end
    -- expansion / collapse
    local cd = sqrt(x * x + y * y) + 3
    fx, fy = fx + x / cd * X.push, fy + y / cd * X.push
    -- vortex
    local vo = U.vortex
    if vo.a > 0.03 then
      local dx, dy = vo.x - x, vo.y - y
      local d = sqrt(dx * dx + dy * dy) + 4
      local k = vo.a * 340 / (d + 7)
      fx, fy = fx + (dx / d * 2.4 - dy / d * 3.4) * k, fy + (dy / d * 2.4 + dx / d * 3.4) * k
    end
    -- the hand, gathering an impulse
    if probe.charge > 0 then
      local dx, dy = probe.x - x, probe.y - y
      local d = sqrt(dx * dx + dy * dy) + 8
      local k = probe.charge * 900 / d
      fx, fy = fx + dx / d * k, fy + dy / d * k
    end
    -- singularity
    if sg.w > 0.05 then
      local dx, dy = sg.x - x, sg.y - y
      local d = sqrt(dx * dx + dy * dy) + 1
      local k = sg.w * (700 + 900 * sg.m) / (d + 6)
      fx, fy = fx + (dx * 1 - dy * 0.75) / d * k, fy + (dy * 1 + dx * 0.75) / d * k
      if d < 3.4 and p.age > 1 and sg.w > 0.5 then
        sg.m = min(2, sg.m + 0.12)
        dead = dead or {}
        dead[p] = true
        say("absorb", p)
      end
    end
    -- distortion warps the metric
    if lens > 0.02 then
      local w = lens * 16
      fx, fy = fx + sin(y * 0.21 + t * 0.9) * w, fy + sin(x * 0.17 - t * 0.7) * w
    end
    -- crystal site
    if p.site then
      local dx, dy = p.site[1] - x, p.site[2] - y
      fx, fy = fx + dx * 9, fy + dy * 9
    end
    -- magnetic bottle
    local ex, ey = x / (56 * R), y / (26.5 * R)
    local el = sqrt(ex * ex + ey * ey)
    if el > 1 then
      local k = (el - 1) * 620
      fx, fy = fx - ex / el * k * 1.0, fy - ey / el * k * 0.9
    end

    local im = kinv * free / (0.35 + 0.65 * p.m)
    local vx, vy = (p.vx + fx * im * dt) * fr, (p.vy + fy * im * dt) * fr
    -- lorentz force: moving charges curl
    local om = clamp(b * p.q * E.field * 2.6, -5, 5) * dt
    vx, vy = vx - vy * om, vy + vx * om
    local sp = sqrt(vx * vx + vy * vy)
    if sp > speedcap then vx, vy, sp = vx * speedcap / sp, vy * speedcap / sp, speedcap end
    p.vx, p.vy, p.spd = vx, vy, sp
    p.x, p.y = x + vx * dt, y + vy * dt
    if p.x ~= p.x or p.y ~= p.y then p.x, p.y, p.vx, p.vy = 0, 0, 0, 0 end
    tsum = tsum + sp

    -- life
    p.age = p.age + dt
    p.e = p.e * exp(-dt * 1.15)
    if p.age > p.life or p.dying then p.dying = true end
    if p.dying then p.env = p.env - dt / 2.4 else p.env = min(1, p.env + dt / (p.virtual and 0.4 or 1.6)) end

    if dead and dead[p] then
      kill(i, "matter")
    elseif p.env <= 0 and p.dying then
      kill(i, "age")
    else
      p.since = p.since or 1
      update_shell(p, dt)
      update_pitch(p, dt)
      if p.jumped then
        local from = p.jumped
        p.jumped = nil
        say("jump", p, from)
      end
      -- precession
      local rr = world.ratios[p.shell + 1] or 1
      -- (larmor: the stronger the field, the faster it turns)
      p.rate = world.base * rr * p.s.rate * (.55 + .9 * E.field) * (1 + X.rate) * (1 + (p.b - 0.4) * 0.16 * E.chaos)
      local adv = (p.rate + p.sync * p.rate * 0.55) * dt
      if U.ent > 0.3 then adv = adv * (1 + (rnd() - .5) * U.ent * 1.4) end
      p.ph = p.ph + max(0, adv)
      if p.ph >= 1 then
        p.ph = p.ph - floor(p.ph)
        say("pulse", p)
      end
      cx, sx = cx + cos(p.ph * TAU), sx + sin(p.ph * TAU)
      i = i + 1
    end
  end
  n = #parts
  if n > 0 then
    U.temp = U.temp + (tsum / n / 34 - U.temp) * min(1, dt * 1.2)
    U.sync = U.sync + (sqrt(cx * cx + sx * sx) / n - U.sync) * min(1, dt * 1.2)
  end

  -- waves
  for k = #U.waves, 1, -1 do
    local w = U.waves[k]
    local r0 = w.r
    w.r = w.r + w.v * dt
    w.age = w.age + dt
    if w.hard then
      for q = 1, n do
        local p = parts[q]
        local dx, dy = p.x - w.x, p.y - w.y
        local d = sqrt(dx * dx + dy * dy) + 0.01
        if d > r0 - 0.01 and d <= w.r and p.lastw ~= w then
          p.lastw = w
          local f = w.a * exp(-w.age * 0.5)
          local kick = f * 62 / (0.4 + 0.6 * p.m)
          p.vx, p.vy = p.vx + dx / d * kick, p.vy + dy / d * kick
          p.e = min(1.5, p.e + f)
          p.ph = 0
          if f > 0.7 and rnd() < 0.3 then p.q = -p.q end
          say("wavehit", p, w, f)
        end
      end
      for q = 1, #poles do
        local pl = poles[q]
        local d = sqrt((pl.x - w.x) ^ 2 + (pl.y - w.y) ^ 2)
        if d > r0 and d <= w.r then pl.glow = min(2, pl.glow + w.a) say("polehit", pl, w) end
      end
    end
    if w.age > w.life or w.r > 190 then table.remove(U.waves, k) end
  end

  -- population
  local target = 1 + floor(E.density * (U.MAXN - 1) + 0.5)
  U.target = target
  U.born = (U.born or 0) - dt
  if n < target and X.births > 0.05 and U.born <= 0 then
    U.born = (0.25 + rnd() * 0.9) / X.births * (n < target * 0.5 and 0.45 or 1)
    if world.spawn then world.spawn(U)
    elseif #poles > 0 and rnd() < 0.7 then
      local pl = poles[rnd(1, #poles)]
      local a = rnd() * TAU
      local sp = 10 + rnd() * 20
      U.birth({ x = pl.x + cos(a) * 9, y = pl.y + sin(a) * 9, vx = -sin(a) * sp, vy = cos(a) * sp })
    else
      U.birth()
    end
  elseif n > target then
    local extra = n - target
    for q = 1, n do
      if extra <= 0 then break end
      local p = parts[q]
      if p.dying then extra = extra - 1
      elseif not p.virtual and rnd() < dt * 0.11 then p.dying = true extra = extra - 1 end
    end
  end

  -- entropy
  local de = E.entropy * E.entropy * 0.03 * (0.5 + U.temp) - (1 - E.entropy) * 0.012 + X.decay * 0.02
  U.ent = clamp(U.ent + de * dt, 0, 1)

  S.evolve(U, dt)
end

-- creation -------------------------------------------------------------
function U.reset(keep_forces)
  local w = U.world
  for i = #U.parts, 1, -1 do local p = U.parts[i] p.dead = true say("death", p, "reset") U.parts[i] = nil end
  for i = #U.poles, 1, -1 do U.poles[i] = nil end
  for i = #U.bonds, 1, -1 do U.bonds[i] = nil end
  for i = #U.waves, 1, -1 do U.waves[i] = nil end
  U.ent, U.rev, U.vortex.a, U.sing.m, U.sing.w, U.sing.x, U.sing.y = 0, 0, 0, 0, 0, 0, 0
  U.temp, U.sync, U.flow, U.frozen = 0.2, 0, w.flow or 1, false
  if not keep_forces then for k, v in pairs(w.forces) do U.P[k] = v end end
  for k, v in pairs(U.P) do U.E[k] = v end
  U.lawstate = {}
  for i = 1, #w.poles do
    local o = {}
    for k, v in pairs(w.poles[i]) do o[k] = v end
    U.add_pole(o)
  end
  S.enter(U, w.state, true)
  S.mix(U, 10)
  U.fund = w.fund * (U.transpose or 1)
  if w.seed then w.seed(U) end
end

function U.enter(world, keep_forces)
  U.world = world
  world.lat = matter.lattices[world.lattice]
  world.stiff = world.stiff or 0.2
  world.hush = world.hush or 0.3
  U.reset(keep_forces)
  say("world", world)
end

-- memory ---------------------------------------------------------------
local PK = { "species", "x", "y", "vx", "vy", "m", "q", "e", "age", "life", "env", "ph", "deg", "detune", "ratio", "harm", "dark", "virtual", "id", "site" }
local LK = { "x", "y", "s", "str", "root", "mode", "cx", "cy", "rad", "w", "a", "b" }
function U.capture()
  local s = { world = U.world.name, state = S.now, ent = U.ent, fund = U.fund, flow = U.flow, parts = {}, poles = {}, P = {} }
  for k, v in pairs(U.P) do s.P[k] = v end
  for i = 1, #U.parts do
    local o, p = {}, U.parts[i]
    for k = 1, #PK do o[PK[k]] = p[PK[k]] end
    s.parts[i] = o
  end
  for i = 1, #U.poles do
    local o, p = {}, U.poles[i]
    for k = 1, #LK do o[LK[k]] = p[LK[k]] end
    s.poles[i] = o
  end
  return s
end

function U.recall(s, worlds)
  local w
  for i = 1, #worlds do if worlds[i].name == s.world then w = worlds[i] end end
  if not w then return false end
  U.enter(w)
  for i = #U.parts, 1, -1 do local p = U.parts[i] p.dead = true say("death", p, "reset") U.parts[i] = nil end
  for i = #U.poles, 1, -1 do U.poles[i] = nil end
  for k, v in pairs(s.P) do U.P[k] = v end
  for k, v in pairs(s.P) do U.E[k] = v end
  for i = 1, #s.poles do U.add_pole(s.poles[i]) end
  for i = 1, #s.parts do
    local c = s.parts[i]
    if matter.species[c.species] then
      local p = U.birth({ species = c.species, silent = true })
      if p then for k = 1, #PK do if PK[k] ~= "id" and c[PK[k]] ~= nil then p[PK[k]] = c[PK[k]] end end end
    end
  end
  S.enter(U, s.state, true)
  S.mix(U, 10)
  U.ent, U.fund, U.flow = s.ent, s.fund, s.flow or 1
  for i = 1, #U.parts do U.parts[i].age = 0 end
  return true
end

function U.init(m, s)
  matter, S = m, s
  ears = {}
end

return U
