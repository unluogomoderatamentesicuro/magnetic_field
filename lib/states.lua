-- STATES
-- the seven behaviours of the universe. a state never sets a force directly:
-- it leans on it. what the hand has chosen always remains audible underneath.

local S = {}
local rnd, min, max, floor = math.random, math.min, math.max, math.floor

S.names = { "STABLE", "FLUID", "CHAOTIC", "COLLAPSE", "EXPANSION", "SINGULARITY", "ENTROPY" }

-- leanings on the forces, and the extra laws (x)
S.law = {
  STABLE      = { field = .12, chaos = -.3, friction = .08, inertia = .1, distortion = -.1, entropy = -.15, dur = { 30, 90 },
                  x = { births = 1, reach = 1 } },
  FLUID       = { friction = -.15, chaos = .02, inertia = .1, gravity = -.08, dur = { 25, 80 },
                  x = { births = 1, reach = 1, flow = 1 } },
  CHAOTIC     = { chaos = .45, collision = .25, inertia = -.2, distortion = .22, field = .1, dur = { 12, 35 },
                  x = { births = 1.6, reach = 1, rate = .35, detune = .15, flow = .4 } },
  COLLAPSE    = { gravity = .45, density = -.4, friction = .12, collision = .15, dur = { 18, 45 },
                  x = { births = 0, reach = .72, push = -17, stretch = -.12, rate = .2 } },
  EXPANSION   = { gravity = -.4, density = .4, friction = -.15, chaos = .05, dur = { 14, 40 },
                  x = { births = 3, reach = 1.12, push = 15, stretch = .05 } },
  SINGULARITY = { field = .15, gravity = .2, chaos = -.25, friction = .05, dur = { 16, 38 },
                  x = { births = 0, reach = .9, sing = 1, unison = .86, rate = .55 } },
  ENTROPY     = { entropy = .35, chaos = .18, field = -.35, friction = .06, distortion = .15, dur = { 24, 60 },
                  x = { births = .5, reach = 1.08, decay = 1, detune = 1, rate = -.2 } },
}
local XK = { "births", "reach", "push", "stretch", "unison", "detune", "rate", "flow", "sing", "decay" }

S.now, S.prev, S.age, S.span, S.shown = "FLUID", "FLUID", 0, 40, 9
S.autonomy = 0.5
S.w = {}
for i = 1, #S.names do S.w[S.names[i]] = 0 end
S.w.FLUID = 1

local LO = { polarity = -1 }

-- weights glide; forces follow
function S.mix(U, dt)
  local k = min(1, dt * 0.42)
  local w = S.w
  local tot = 0
  for i = 1, #S.names do
    local n = S.names[i]
    w[n] = w[n] + ((n == S.now and 1 or 0) - w[n]) * k
    if w[n] < 0.001 then w[n] = 0 end
    tot = tot + w[n]
  end
  local E, X, P = U.E, U.X, U.P
  local ke = min(1, dt * 7)
  for i = 1, #U.FORCES do
    local f = U.FORCES[i]
    local v = P[f]
    for j = 1, #S.names do
      local n = S.names[j]
      if w[n] > 0 then v = v + (S.law[n][f] or 0) * w[n] / tot end
    end
    if f == "chaos" then v = v + U.ent * 0.25 elseif f == "field" then v = v * (1 - U.ent * 0.35) end
    if v > 1 then v = 1 elseif v < (LO[f] or 0) then v = LO[f] or 0 end
    E[f] = E[f] + (v - E[f]) * ke
  end
  -- an empty hand is an empty universe, whatever the state would like
  if P.density <= 0 then E.density = 0 end
  for i = 1, #XK do
    local x = XK[i]
    local v = 0
    for j = 1, #S.names do
      local n = S.names[j]
      if w[n] > 0 then v = v + (S.law[n].x[x] or 0) * w[n] / tot end
    end
    X[x] = v
  end
end

function S.enter(U, name, quick)
  if not S.law[name] then return end
  S.prev = S.now
  S.now, S.age, S.shown = name, 0, 0
  local d = S.law[name].dur
  S.span = d[1] + (d[2] - d[1]) * rnd()
  if quick then for i = 1, #S.names do local n = S.names[i] S.w[n] = (n == name) and 1 or 0 end end
  if name == "SINGULARITY" then
    U.sing.x, U.sing.y, U.sing.m = (U.bx or 0) * 0.5, (U.by or 0) * 0.5, 0
  end
  if not quick then U.say("state", name, S.prev) end
end

function S.step(U, d)
  local k = 1
  for i = 1, #S.names do if S.names[i] == S.now then k = i end end
  k = (k - 1 + d) % #S.names + 1
  S.enter(U, S.names[k])
end

local function nova(U)
  local sg = U.sing
  local pw = 0.6 + min(0.6, sg.m * 0.35)
  U.impulse(sg.x, sg.y, pw)
  for i = 1, #U.poles do
    local pl = U.poles[i]
    pl.glow = 2
  end
  local n = 3 + floor(sg.m * 5)
  for i = 1, n do
    local a = math.pi * 2 * i / n + rnd() * .4
    local v = 35 + rnd() * 40
    U.birth({ x = sg.x + math.cos(a) * 4, y = sg.y + math.sin(a) * 4, vx = math.cos(a) * v, vy = math.sin(a) * v, e = 1.3, silent = true })
  end
  U.ent = U.ent * 0.25
  sg.m, sg.w = 0, 0
  U.say("nova", sg.x, sg.y, pw)
  S.enter(U, "EXPANSION")
end
S.nova = nova

-- where each state tends to go, weighed by what the matter is doing
local function weigh(U, name)
  local T, R, n, e = U.temp, U.sync, #U.parts, U.ent
  local full = n / max(1, U.MAXN)
  if name == "STABLE" then return 0.5 + R * 1.2 + (T < 0.35 and 0.5 or 0) - e
  elseif name == "FLUID" then return 0.9 + (T > 0.2 and T < 0.8 and 0.5 or 0)
  elseif name == "CHAOTIC" then return T * 0.8 + U.P.chaos
  elseif name == "COLLAPSE" then return full * 1.1 + U.P.gravity * 0.7
  elseif name == "EXPANSION" then return (1 - full) * 0.8 + (U.P.density - .2) * 0.5
  elseif name == "SINGULARITY" then return (full > 0.25) and (0.12 + U.P.field * 0.35 + U.P.gravity * 0.25) or 0
  else return e * 1.6 + U.P.entropy * 0.5 end
end

S.tick = 0
function S.evolve(U, dt)
  S.age = S.age + dt
  S.shown = S.shown + dt
  local now, n = S.now, #U.parts

  -- inevitable transitions: physics, not chance
  if now == "SINGULARITY" then
    local done = (n <= 1 and S.age > 6) or (U.sing.m > 1.3) or (S.age > S.span and U.sing.m > 0.3) or S.age > 55
    if done and S.age > 5 then nova(U) return end
    return
  elseif now == "COLLAPSE" and S.age > 9 and n <= 2 and S.autonomy > 0 then
    S.enter(U, rnd() < 0.6 and "EXPANSION" or "FLUID")
    return
  elseif now == "ENTROPY" and U.ent > 0.97 and S.age > 18 and S.autonomy > 0 then
    -- heat death: either everything falls inwards, or a new order crystallises
    if rnd() < 0.5 then S.enter(U, "SINGULARITY") else U.ent = 0.1 S.enter(U, "STABLE") end
    return
  elseif now ~= "ENTROPY" and U.ent > 0.92 and S.age > 8 and S.autonomy > 0 then
    S.enter(U, "ENTROPY")
    return
  end

  -- organic transitions
  S.tick = S.tick + dt
  if S.tick < 1 then return end
  S.tick = 0
  local a = S.autonomy
  if a <= 0 then return end
  local over = S.age * (0.25 + a * 1.5) / S.span
  if over < 0.45 then return end
  local hazard = 0.012 + (over - 0.45) * 0.07
  if rnd() > hazard then return end
  local aff = U.world.affinity or {}
  local tot, ws = 0, {}
  for i = 1, #S.names do
    local s = S.names[i]
    local w = 0
    if s ~= now then w = max(0, weigh(U, s)) * (aff[s] or 0.4) end
    ws[i] = w
    tot = tot + w
  end
  if tot <= 0 then return end
  local r = rnd() * tot
  for i = 1, #S.names do
    r = r - ws[i]
    if r <= 0 and ws[i] > 0 then S.enter(U, S.names[i]) return end
  end
end

return S
