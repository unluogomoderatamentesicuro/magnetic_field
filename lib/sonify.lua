-- SONIFY
-- listens to the universe and gives its events a body. no note is chosen
-- here: pitch is position, rhythm is precession, timbre is matter and field,
-- loudness is energy.

local Z = {}
local U, S, matter
local rnd, min, max, exp, abs, sqrt, log, sin = math.random, math.min, math.max, math.exp, math.abs, math.sqrt, math.log, math.sin

Z.NV = 10
Z.level, Z.space, Z.drive, Z.hum = 1, 1, 1, 1
Z.partials = {}   -- what is sounding now (read by the spectral environment)
Z.np = 48
Z.act = 0         -- recent loudness
local pi_ = 1
local slots = {}
local ends, weights, ne = {}, {}, 0
local tokens = 8
local clockt = 0

local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

-- budget: the hardware is finite, so the weakest events stay silent
local COST = { click = .45, ping = .8, metal = 1.7, sub = .8, burst = 1, glitch = 1, swell = 1, shock = 3 }
local function allow(kind, dur, amp)
  local c = COST[kind]
  local live = 0
  local j = 0
  for i = 1, ne do
    if ends[i] > clockt then
      j = j + 1
      ends[j], weights[j] = ends[i], weights[i]
      live = live + weights[i]
    end
  end
  ne = j
  local need = c * clamp(1.3 - amp * 3, 0.5, 1.3)
  if tokens < need or live > 13 - need * 2 then return false end
  tokens = tokens - c
  ne = ne + 1
  ends[ne], weights[ne] = clockt + dur, c
  return true
end

local function mark(hz, amp, x, y, dec, kind)
  local p = Z.partials[pi_]
  pi_ = pi_ % Z.np + 1
  p.hz, p.a, p.x, p.y, p.dec, p.kind, p.t = hz, amp, x, y, max(0.12, dec), kind, 0
  Z.act = min(2, Z.act + amp)
end

local function pan(x) return clamp(x / 66, -.95, .95) end
-- the ear is kinder to low tones: balance the spectrum
local function tilt(hz) return clamp((220 / hz) ^ 0.22, 0.5, 1.4) end
local function duck() return 1 / (1 + Z.act * 0.5) end

local V = {}
function V.ping(p, a, long)
  local hz = p.hz
  local fx = U.world.fx
  local dec = (0.18 + (p.r or 20) * 0.022) * (long or 1) * (0.7 + U.E.inertia) * (1.25 - .85 * U.E.friction)
  local ix = p.s.index * (0.3 + p.e) + U.E.distortion * 0.9 + U.ent * 0.8
  a = a * tilt(hz) * duck()
  if a < 0.004 or not allow("ping", dec * .6, a) then return end
  engine.ping(hz, a, pan(p.x), dec, p.ratio, ix, 0.35 + fx.rmix * .5)
  mark(hz, a, p.x, p.y, dec, "ping")
end
function V.metal(p, a, long)
  local hz = p.hz
  local dec = (0.35 + (p.m or 1) * 0.35) * (long or 1) * (1.25 - U.E.friction * .7)
  local spread = clamp(0.25 + p.harm * 0.7 + U.E.distortion * 0.5 - U.sync * 0.3, 0.1, 1.4)
  a = a * tilt(hz) * duck()
  if a < 0.004 or not allow("metal", dec * .8, a) then return end
  engine.metal(hz, a * 1.1, pan(p.x), dec, spread, clamp(.15 + p.e * .5 + U.E.chaos * .3, 0, 1), 0.3 + U.world.fx.rmix * .5)
  mark(hz, a, p.x, p.y, dec, "metal")
end
function V.click(p, a)
  local hz = clamp(p.hz * 4, 500, 9000)
  local dec = 0.012 + (1 - U.E.friction) * 0.05 * (0.3 + p.harm)
  a = a * duck()
  if a < 0.004 or not allow("click", .06, a) then return end
  engine.click(hz, a * 1.3, pan(p.x), dec, clamp(.35 + U.sync * .5, 0, .95))
  mark(hz, a * .6, p.x, p.y, .15, "click")
end
function V.sub(p, a)
  local hz = p.hz
  while hz > 84 do hz = hz * .5 end
  a = min(.5, a * 1.5) * duck()
  if a < 0.008 or not allow("sub", .4, a) then return end
  local dec = 0.22 + p.m * 0.16
  engine.sub(hz, a, pan(p.x), dec, 0.4 + p.e * 2.4)
  mark(hz, a, p.x, p.y, dec, "sub")
end
function V.burst(p, a, dec)
  local hz = clamp(p.hz * 2.5, 180, 7000)
  a = a * duck()
  dec = dec or (.12 + U.E.inertia * .5)
  if a < 0.004 or not allow("burst", dec * .7, a) then return end
  engine.burst(hz, a, pan(p.x), dec, clamp(.75 - U.E.chaos * .6 + U.sync * .2, 0, 1), U.ent > .5 and -.4 or .5)
  mark(hz, a, p.x, p.y, dec, "burst")
end
function V.glitch(p, a)
  local hz = clamp(p.hz * 2, 120, 5000)
  a = a * duck()
  local dec = .04 + rnd() * .16 + U.ent * .25
  if a < 0.004 or not allow("glitch", dec, a) then return end
  engine.glitch(hz, a * .8, pan(p.x), dec, clamp(.3 + U.E.distortion * .5 + U.ent * .3, 0, 1))
  mark(hz, a, p.x, p.y, dec, "glitch")
end
function V.swell(p, a, dec)
  local hz = p.hz
  a = a * tilt(hz) * duck()
  dec = dec or clamp(1.6 / max(.2, p.rate), 1, 5)
  if a < 0.006 or not allow("swell", dec, a) then return end
  engine.swell(hz, a, pan(p.x), dec, p.ratio, p.s.index * .6 + U.E.distortion)
  mark(hz, a * .8, p.x, p.y, dec, "swell")
end

local pseudo = { s = {}, e = .5, m = 1, harm = .5, ratio = 1.5, r = 20, rate = 1 }
local function at(hz, x, y, e, m)
  pseudo.hz, pseudo.x, pseudo.y, pseudo.e, pseudo.m, pseudo.s = hz, x, y, e or .5, m or 1, matter.species.boson
  return pseudo
end

local H = {}
function H.pulse(p)
  local w = U.world
  if p.dark then
    V.sub(p, (.1 + p.b * .12) * w.mix.pulse)
    return
  end
  local drive = p.e * .9 + p.b * (.12 + .62 * U.E.field) + p.near * .05
  if drive < .2 then return end
  local a = w.mix.pulse * p.env * (0.02 + 0.1 * min(1.4, drive))
  p.lit = 1
  V[p.s.pulse](p, a)
end
function H.jump(p, from)
  if p.dark or p.virtual then return end
  p.lit = 1
  local w = U.world
  local up = p.shell < from
  local a = w.mix.jump * p.env * (0.045 + p.e * .06) * (up and 1 or .75)
  if p.s.pulse == "click" then V.click(p, a) elseif p.s.oct < 0 then V.sub(p, a)
  elseif p.s.pulse == "metal" and p.e > .6 then V.metal(p, a * .7, 1.5)
  elseif p.s.pulse == "swell" and not up then V.swell(p, a * 1.3)
  else V.ping(p, a, up and 1.1 or 2) end
end
function H.hit(a, b, pw, x, y)
  local w = U.world
  local g = w.mix.hit * (0.04 + pw * .2) * (.35 + 1.2 * U.E.collision)
  local p, o = a, b
  if b.m > a.m then p, o = b, a end
  p.lit, o.lit = 1, 1
  if p.s.hit == "burst" and pw < .4 then V.swell(p, g, 1.4) else V[p.s.hit](p, g) end
  if pw > .35 then V[o.s.hit](o, g * .6) end
  if pw > .6 and U.E.chaos + U.ent > .55 then V.glitch(o, g * .5) end
end
function H.annihilate(x, y, pw, a, b)
  local w = U.world
  local hz = sqrt(a.hz * b.hz)
  local p = at(hz, x, y, 1, 1)
  if a.virtual or b.virtual then V.click(p, .06) return end
  V.burst(p, w.mix.hit * (.1 + pw * .12), .25 + pw * .5)
  -- two photons leave, back to back
  V.ping(at(a.hz * 2, x - 20, y, .9), w.mix.jump * .07, 2)
  V.ping(at(b.hz * 2, x + 20, y, .9), w.mix.jump * .07, 2)
end
function H.bond(a, b)
  if a.dark or b.dark then return end
  local o = a.hz < b.hz and a or b
  V.swell(o, U.world.mix.voice * .08, 2 + U.E.inertia * 2)
end
function H.unbond(a, b)
  if not a.dead and not a.dark then V.click(a, .05) end
end
function H.birth(p)
  if p.dark then return end
  if p.virtual then V.ping(p, .03, .6) return end
  V.swell(p, U.world.mix.jump * .045, 1.2 + rnd())
end
function H.death(p, cause)
  if cause == "age" and not p.dark and not p.virtual then
    if U.ent > .35 then V.glitch(p, .07 * p.env + .03) else V.ping(p, U.world.mix.jump * .03, 3) end
  end
end
function H.absorb(p)
  local q = at(p.hz, p.x, p.y, 1, 2.5)
  V.sub(q, .2)
  V.burst(q, .05, .5)
end
function H.rim(p, v) p.lit = 1 V.metal(p, U.world.mix.hit * (.05 + v * .12), 1.4) end
function H.beam(p)
  p.lit = 1
  local a = U.world.mix.pulse * .11 * p.env
  V[p.s.pulse](p, a)
end
function H.wavehit(p, w, f)
  if p.dark then return end
  p.lit = 1
  local a = U.world.mix.pulse * (.03 + f * .12)
  V[(p.s.pulse == "swell") and "ping" or p.s.pulse](p, a)
end
function H.polehit(pl, w)
  V.metal(at(U.fund * pl.root * 2, pl.x, pl.y, .8, 2), .06 + w.a * .06, 1.6)
end
function H.impulse(w)
  local hz = U.fund
  while hz > 62 do hz = hz * .5 end
  engine.shock(clamp(.2 + w.a * .45, 0, .85), hz, pan(w.x), 1.2 + w.a * 2.2)
  allow("shock", 2, 1)
  mark(hz, .5 * w.a, w.x, w.y, 1.2, "shock")
  Z.act = min(2, Z.act + w.a * .4)
end
function H.nova(x, y, pw)
  for i = 1, 3 do V.swell(at(U.fund * (1 + i), x + (i - 2) * 30, y, 1), .09, 3 + i) end
end
function H.storm(x, y)
  V.glitch(at(U.fund * 6, x, y, 1), .12)
  V.burst(at(U.fund * 8, x, y, 1), .12, 1.4)
end
function H.vortex(x, y) V.swell(at(U.fund * 2, x, y, 1), .1, 3) V.burst(at(U.fund * 3, x, y, 1), .06, 2) end
function H.fission(p) V.metal(p, .14, 1.3) V.burst(p, .1, .4) end
function H.pole(pl, what)
  if what == "in" then V.swell(at(U.fund * pl.root * 2, pl.x, pl.y, .6), .07, 1.8)
  elseif what == "out" then V.sub(at(U.fund * pl.root, pl.x, pl.y, 1, 2), .16) V.burst(at(U.fund * 4, pl.x, pl.y, .5), .05, .9)
  else V.metal(at(U.fund * pl.root * 2, pl.x, pl.y, .7, 1.5), .1, 1) end
end
function H.state(name)
  -- the universe changes its mind almost silently
  V.ping(at(U.fund * 4, 0, 0, .4), .03, 4)
end

function Z.ear(kind, ...)
  local h = H[kind]
  if h and not Z.muted then h(...) end
end

-- continuous tones ------------------------------------------------------
local function score(p)
  if p.dark then return (.5 + p.b * .3) * p.env end
  return p.s.sustain * p.env * (0.32 + min(1, p.e) * .6 + min(1, p.b) * .25)
end
local taken = {}
local function voices()
  local parts = U.parts
  for k in pairs(taken) do taken[k] = nil end
  for i = 1, Z.NV do
    local s = slots[i]
    if s.p and (s.p.dead or (s.p.s.sustain <= 0)) then s.p = nil s.hold = 4 end
    if s.p then taken[s.p] = true end
    if s.hold > 0 then s.hold = s.hold - 1 end
  end
  for q = 1, #parts do
    local p = parts[q]
    if not taken[p] and p.s.sustain > 0 and p.env > .05 then
      local sc = score(p)
      local free, weak, ws
      for i = 1, Z.NV do
        local s = slots[i]
        if not s.p and s.hold <= 0 then free = s break end
        if s.p then
          local v = score(s.p)
          if not ws or v < ws then weak, ws = s, v end
        end
      end
      if free then free.p = p taken[p] = true
      elseif weak and sc > ws * 2 + .05 then
        -- fade the weaker one; its voice is free again shortly
        taken[weak.p] = nil
        weak.p, weak.hold = nil, 4
      end
    end
  end
  local w = U.world
  local E = U.E
  local n = 0
  for i = 1, Z.NV do if slots[i].p then n = n + 1 end end
  local norm = 0.17 / (1 + n * 0.16)
  for i = 1, Z.NV do
    local s = slots[i]
    local p = s.p
    if p then
      local hz = p.hz
      local a = score(p) * norm * tilt(hz) * w.mix.voice * (.45 + E.field) * (U.frozen and .9 or 1)
      -- doppler: approaching the centre of the field bends upwards
      local vr = (p.x * p.vx + p.y * p.vy) / (sqrt(p.x * p.x + p.y * p.y) + 8)
      hz = hz * (1 - vr * 0.00016 * (1 + E.chaos * 2 + E.distortion * 2))
      local bond = min(1, p.near * .25)
      local ix = p.s.index * (.12 + p.e * .5) + E.distortion * (.2 + p.b * .7) + bond * .35 + U.ent * .5
      local tone = clamp(p.s.tone + E.field * .15 + p.e * .25 + E.distortion * .3, 0, 1)
      s.a = a
      engine.voice(i - 1, hz, a, pan(p.x), p.ratio, ix, tone, E.chaos * .5 + U.ent, .25 + w.fx.rmix * .6)
    elseif s.a > 0 then
      s.a = 0
      engine.voice(i - 1, 100, 0, 0, 1, 0, 0, 0, 0)
    end
  end
end

local cav = { 55, 82, 110, 165 }
local function apparatus()
  local w, E, X = U.world, U.E, U.X
  local fx, bed = w.fx, w.bed
  local ch = U.probe.charge
  local tr = U.transpose or 1
  local quiet = U.frozen and .5 or 1
  engine.bed(bed.hz * tr * (1 + ch * .25) * (1 - (X.unison or 0) * .12), bed.amp * Z.hum * (.35 + .9 * E.field) * quiet * (1 + ch * .6),
    clamp(bed.bright * (.6 + E.chaos) + ch * .7 + E.distortion * .2, 0, 1.2), clamp(U.ent * .8 + ch * .5 + E.chaos * .15, 0, 1),
    U.frozen and 0 or clamp(bed.dust * (.3 + E.entropy) + U.ent * .5 + U.temp * .12, 0, 1))
  for i = 1, 4 do
    local pl = U.poles[i]
    local hz = U.fund * (pl and pl.root or ({ 1, 1.5, 2, 3 })[i])
    while hz < 50 do hz = hz * 2 end
    cav[i] = hz
  end
  engine.cavity(cav[1], cav[2], cav[3], cav[4], clamp(fx.cav * (.4 + E.field * 1.1) * Z.space, 0, 1), clamp(fx.cfb * (.75 + E.field * .4), 0, 1))
  engine.delay(clamp(fx.dtime * (1 - E.gravity * .15) * (1 - (X.unison or 0) * .5), .01, 1.5), clamp(fx.dfb + U.ent * .15, 0, .82), fx.dmix * Z.space)
  engine.level(Z.level * (w.gain or 1))
  local open = (X.reach or 1)
  engine.vacuum(clamp(fx.size * open, .4, 2), clamp(fx.rt * (open * open) * (1.3 - 1.1 * E.friction), .3, 40), clamp(fx.damp + (1 - open) * .6, 0, 1), fx.rmix * Z.space)
  engine.drive(clamp((fx.drive + E.distortion * .28 + U.ent * .12) * Z.drive, 0, 1))
end
Z.apparatus = apparatus

local vt, at_ = 0, 0
function Z.update(dt)
  clockt = clockt + dt
  tokens = min(9, tokens + dt * 12.5)
  Z.act = Z.act * exp(-dt * 2.4)
  for i = 1, Z.np do
    local p = Z.partials[i]
    if p.a > 0 then
      p.t = p.t + dt
      p.a = p.a * exp(-dt * 3.2 / p.dec)
      if p.a < 0.0015 then p.a = 0 end
    end
  end
  vt = vt - dt
  if vt <= 0 then vt = 1 / 15 voices() end
  at_ = at_ - dt
  if at_ <= 0 then at_ = .2 apparatus() end
  local parts = U.parts
  for i = 1, #parts do local p = parts[i] p.lit = (p.lit or 0) * exp(-dt * 5) end
end

function Z.voices() return slots end

function Z.hush()
  for i = 1, Z.NV do slots[i].p, slots[i].a, slots[i].hold = nil, 0, 0 engine.voice(i - 1, 100, 0, 0, 1, 0, 0, 0, 0) end
end

function Z.init(u, s, m)
  U, S, matter = u, s, m
  for i = 1, Z.NV do slots[i] = { p = nil, a = 0, hold = 0 } end
  for i = 1, Z.np do Z.partials[i] = { hz = 100, a = 0, x = 0, y = 0, dec = 1, t = 0, kind = "" } end
  U.listen(Z.ear)
end

return Z
