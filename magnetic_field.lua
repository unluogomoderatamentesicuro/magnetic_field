-- MAGNETIC FIELD
-- a universe in which sound
-- emerges from invisible forces
--
-- v1.0.0
-- @ un luogo
-- moderatamente sicuro
--
-- E1  environment
-- E2 E3  the two forces in hand
-- K2  next pair of forces
--     hold: freeze time
-- K3  FIELD IMPULSE
--     hold to charge, release
--
-- K1 held: hand in the field
--  E1 world  E2 E3 move probe
--  K2 pole (again: flip,
--     hold: remove)
--  K3 disturb  (hold: reset)
--
-- K2 held: outside time
--  E1 behaviour  E2 memory
--  E3 flow of time
--  K3 capture

engine.name = "MagneticField"

local M = include("lib/matter")
local U = include("lib/universe")
local S = include("lib/states")
local W = include("lib/worlds")
local Z = include("lib/sonify")
local L = include("lib/vision/light")
local C = include("lib/vision/common")
local V = include("lib/vision")
local modes = {
  include("lib/vision/field"),
  include("lib/vision/particle"),
  include("lib/vision/interference"),
  include("lib/vision/spectral"),
  include("lib/vision/void"),
}

local min, max, floor, abs = math.min, math.max, math.floor, math.abs
local clamp = U.clamp
local HOLD, REMOVE, RESET = 0.35, 0.5, 1.1

local world = 1
local memory, memcur, memdir = {}, 1, nil
local ticker
local ready = false

-- keys remember the layer in which they were pressed
local k = { { down = false }, { down = false }, { down = false } }
local pick = 1
local picked, used, recalling = false, false, false
local acc = { 0, 0, 0 }

-- forces -------------------------------------------------------------------
local function set_force(f, v)
  params:set("mf_" .. f, v)
end
local function sync_forces()
  for i = 1, #U.FORCES do params:set("mf_" .. U.FORCES[i], U.P[U.FORCES[i]], true) end
end

local function enter_world(i)
  world = (i - 1) % #W + 1
  U.enter(W[world], ready and params:get("mf_keep") == 1)
  sync_forces()
  Z.apparatus()
end

-- gestures -----------------------------------------------------------------
local function impulse(power)
  U.probe.charge = 0
  U.impulse(U.probe.x, U.probe.y, power)
end

local function freeze(on)
  if on == nil then on = not U.frozen end
  U.frozen = on
  engine.freeze(on and 1 or 0)
end

local function reset()
  freeze(false)
  U.reset(true)
  U.impulse(0, 0, .8)
  V.show("state", 2.4)
end

local function save_memory()
  if memdir then pcall(tab.save, memory, memdir .. "memory.data") end
end

local function capture()
  local slot = memcur
  if not recalling then
    slot = nil
    for i = 1, 8 do if not memory[i] then slot = i break end end
    slot = slot or (memcur % 8 + 1)
  end
  memory[slot] = U.capture()
  memory[slot].mode = V.mode
  memcur = slot
  V.memory = { slots = memory, cursor = slot }
  V.show("memory", 2.2)
  save_memory()
end

local function recall(i)
  local m = memory[i]
  if not m then return end
  freeze(false)
  if U.recall(m, W) then
    for q = 1, #W do if W[q].name == m.world then world = q end end
    params:set("mf_world", world, true)
    sync_forces()
    Z.apparatus()
    if m.mode and m.mode ~= V.mode then params:set("mf_env", m.mode) end
    U.wave(0, 0, .8, false)
  end
end

local function pole_gesture(held)
  local x, y = U.probe.x, U.probe.y
  local pl = U.near_pole(x, y, 10)
  U.probe.seen = 2
  if held then
    if pl then U.remove_pole(pl) V.say("UNBOUND") end
  elseif pl then
    pl.s = -pl.s
    pl.glow = 1.5
    U.wave(pl.x, pl.y, .6, false)
    U.say("pole", pl, "flip")
    V.say(pl.s > 0 and "NORTH" or "SOUTH")
  else
    -- nature prefers neutrality: the new pole answers the sum of the others
    local sum = 0
    for i = 1, #U.poles do sum = sum + U.poles[i].s * U.poles[i].str end
    U.add_pole({ x = x, y = y, s = sum > 0 and -1 or 1, str = .9, mode = "drift" })
    U.wave(x, y, .8, false)
  end
end

local function disturb()
  U.probe.seen = 2
  V.say(U.disturb(U.probe.x, U.probe.y))
end

local function release_keys()
  for i = 1, 3 do k[i].down = false k[i].layer = nil end
  U.probe.charge, V.resetting, picked, used, recalling = 0, 0, false, false, false
end

function key(n, z)
  if not ready then return end
  local now = util.time()
  local me = k[n]
  if z == 1 then
    me.down, me.t = true, now
    if n == 1 then
      me.layer = "hand"
      pick, picked = world, false
      U.probe.seen = 2
    elseif k[1].down then
      me.layer = "hand"
      me.done = false
    elseif n == 3 and k[2].down then
      me.layer = "time"
      used = true
      capture()
    else
      me.layer = "free"
      if n == 2 then used, recalling = false, false end
    end
    return
  end

  if not me.down then return end
  local held = now - (me.t or now)
  me.down = false
  if n == 1 then
    if picked then
      picked = false
      V.show("world", .5)
      if pick ~= world then params:set("mf_world", pick) end
    end
  elseif n == 2 then
    if me.layer == "hand" then
      if not me.done then pole_gesture(held > REMOVE) end
    elseif recalling then
      if memory[memcur] and not (k[3].layer == "time" and k[3].t and k[3].t > me.t) then recall(memcur) end
      V.show("memory", .6)
    elseif not used then
      if held < HOLD then
        -- first press only reveals what is in the hand
        if V.ann.force > .15 then V.hand = V.hand % #V.hands + 1 end
        V.show("force", 2.2)
      else freeze() end
    end
    recalling, used = false, false
  else
    if me.layer == "hand" then
      V.resetting = 0
      if not me.done then disturb() end
    elseif me.layer == "free" then
      impulse(.24 + U.probe.charge * .86)
    end
  end
  me.layer = nil
end

function enc(n, d)
  if not ready then return end
  if k[1].down then
    U.probe.seen = 2
    if n == 1 then
      acc[1] = acc[1] + d
      if abs(acc[1]) >= 2 then
        pick = clamp(pick + (acc[1] > 0 and 1 or -1), 1, #W)
        acc[1] = 0
        picked = true
      end
      V.worldpick = { name = W[pick].name, note = W[pick].note, i = pick, n = #W }
      V.show("world", 3600)
    elseif n == 2 then U.probe.x = clamp(U.probe.x + d * 1.2, -60, 60)
    else U.probe.y = clamp(U.probe.y - d * .9, -29, 29) end
  elseif k[2].down and k[2].layer == "free" then
    used = true
    if n == 1 then
      acc[1] = acc[1] + d
      if abs(acc[1]) >= 3 then S.step(U, acc[1] > 0 and 1 or -1) acc[1] = 0 end
    elseif n == 2 then
      recalling = true
      acc[2] = acc[2] + d
      if abs(acc[2]) >= 2 then memcur = clamp(memcur + (acc[2] > 0 and 1 or -1), 1, 8) acc[2] = 0 end
      V.memory = { slots = memory, cursor = memcur }
      V.show("memory", 3600)
    else
      U.flow = clamp(U.flow * 2 ^ (d * .06), 1 / 16, 4)
      V.show("flow", 1.8)
    end
  elseif n == 1 then
    acc[1] = acc[1] + d
    if abs(acc[1]) >= 3 then
      if not V.busy() then params:set("mf_env", clamp(V.mode + (acc[1] > 0 and 1 or -1), 1, #modes)) end
      acc[1] = 0
    end
    V.show("mode", 1.6)
  else
    local f = V.hands[V.hand][n - 1]
    set_force(f, U.P[f] + d * (f == "polarity" and .016 or .01))
    V.show("force", 2.2)
  end
end

-- time ---------------------------------------------------------------------
local lastt, frame, cost, skip, awake = 0, 0, 0.02, 2, 0
local function tick()
  local now = util.time()
  local dt = clamp(now - lastt, .012, .066)
  lastt = now

  local ok, menu = pcall(function() return norns.menu.status() end)
  if ok and menu and (k[1].down or k[2].down or k[3].down) then release_keys() V.show("world", 0) V.show("memory", 0) end
  if k[3].down then
    local h = now - k[3].t
    if k[3].layer == "free" and h > .12 then U.probe.charge = clamp((h - .12) / 1.7, 0.02, 1)
    elseif k[3].layer == "hand" and not k[3].done and h > HOLD then
      V.resetting = clamp((h - HOLD) / (RESET - HOLD), 0, 1)
      if h > RESET then k[3].done = true V.resetting = 0 reset() end
    end
  end
  if k[1].down then U.probe.seen = 2 end

  U.step(dt)
  Z.update(dt)
  V.tick(dt)

  -- draw as often as this machine comfortably can
  frame = frame + 1
  if frame % skip == 0 and not (ok and menu) then
    local t0 = util.time()
    redraw()
    cost = cost + ((util.time() - t0) - cost) * .08
    if skip == 1 and cost > .016 then skip = 2
    elseif skip == 2 and cost > .034 then skip = 3
    elseif skip == 2 and cost < .010 then skip = 1
    elseif skip == 3 and cost > .055 then skip = 4
    elseif skip == 3 and cost < .024 then skip = 2
    elseif skip == 4 and cost < .040 then skip = 3 end
  end
  awake = awake + dt
  if awake > 30 then
    awake = 0
    if params:get("mf_awake") == 2 and screen.ping then screen.ping() end
  end
end

function redraw()
  if ready then V.draw() end
end

-- setup ----------------------------------------------------------------------
local function names(t) local r = {} for i = 1, #t do r[i] = t[i].name end return r end

local function add_params()
  params:add_separator("mf_sep", "MAGNETIC FIELD")
  params:add_option("mf_world", "world", names(W), 1)
  params:set_action("mf_world", function(v) enter_world(v) end)
  params:add_option("mf_env", "environment", names(modes), 1)
  params:set_action("mf_env", function(v) V.set_mode(v, not ready) end)

  params:add_group("mf_forces", "forces", #U.FORCES)
  for i = 1, #U.FORCES do
    local f = U.FORCES[i]
    params:add_control("mf_" .. f, f, controlspec.new(f == "polarity" and -1 or 0, 1, "lin", 0, U.P[f], "", .005))
    params:set_action("mf_" .. f, function(v) U.P[f] = v end)
  end

  params:add_group("mf_evolution", "evolution", 4)
  params:add_control("mf_autonomy", "autonomy", controlspec.new(0, 1, "lin", 0, .5, "", .01))
  params:set_action("mf_autonomy", function(v) S.autonomy = v end)
  params:add_option("mf_state", "behaviour", S.names, 2)
  params:set_action("mf_state", function(v) if ready then S.enter(U, S.names[v]) end end)
  params:add_number("mf_transpose", "transpose", -24, 24, 0)
  params:set_action("mf_transpose", function(v)
    U.transpose = 2 ^ (v / 12)
    if U.world then U.fund = U.world.fund * U.transpose end
  end)
  params:add_option("mf_keep", "changing world", { "keeps forces", "takes forces" }, 2)

  params:add_group("mf_apparatus", "apparatus", 4)
  params:add_control("mf_level", "level", controlspec.new(0, 1.5, "lin", 0, 1, "", .01))
  params:set_action("mf_level", function(v) Z.level = v if ready then Z.apparatus() end end)
  params:add_control("mf_space", "space", controlspec.new(0, 1.5, "lin", 0, 1, "", .01))
  params:set_action("mf_space", function(v) Z.space = v end)
  params:add_control("mf_drive", "saturation", controlspec.new(0, 2, "lin", 0, 1, "", .01))
  params:set_action("mf_drive", function(v) Z.drive = v end)
  params:add_control("mf_hum", "hum", controlspec.new(0, 2, "lin", 0, 1, "", .01))
  params:set_action("mf_hum", function(v) Z.hum = v end)

  params:add_group("mf_gestures", "gestures", 6)
  params:add_trigger("mf_impulse", "field impulse")
  params:set_action("mf_impulse", function() if ready then impulse(.6) end end)
  params:add_trigger("mf_disturb", "disturbance")
  params:set_action("mf_disturb", function() if ready then disturb() end end)
  params:add_trigger("mf_pole", "pole at probe")
  params:set_action("mf_pole", function() if ready then pole_gesture(false) end end)
  params:add_binary("mf_freeze", "freeze", "momentary", 0)
  params:set_action("mf_freeze", function(v) if ready then freeze(v == 1) end end)
  params:add_trigger("mf_capture", "capture")
  params:set_action("mf_capture", function() if ready then capture() end end)
  params:add_trigger("mf_reset", "reset universe")
  params:set_action("mf_reset", function() if ready then reset() end end)

  params:add_group("mf_display", "display", 3)
  params:add_option("mf_names", "behaviour names", { "hidden", "shown" }, 2)
  params:set_action("mf_names", function(v) V.showstate = v == 2 end)
  params:add_option("mf_noise", "interference", { "off", "on" }, 2)
  params:set_action("mf_noise", function(v) V.noise = v == 2 end)
  params:add_option("mf_awake", "keep screen awake", { "no", "yes" }, 2)
end

function init()
  math.randomseed(floor(util.time() * 1000) % 2147483647)
  U.init(M, S)
  Z.init(U, S, M)
  V.init({ U = U, S = S, Z = Z, L = L, C = C, modes = modes })
  memdir = norns.state and norns.state.data
  if memdir then
    util.make_dir(memdir)
    local ok, t = pcall(tab.load, memdir .. "memory.data")
    if ok and type(t) == "table" then memory = t end
  end
  add_params()
  enter_world(1)
  params:bang()
  engine.silence(1)
  V.boot()
  lastt = util.time()
  ready = true
  ticker = metro.init(tick, 1 / 30, -1)
  ticker:start()
end

function cleanup()
  if ticker then ticker:stop() end
  ready = false
end
