-- MATTER
-- what the particles are made of, and the harmonic lattices space is made of.

local M = {}

-- every species is a sonic identity.
--   oct     octave offset from the world's fundamental
--   rate    multiplies the precession (its rhythm)
--   sustain how much of it is a continuous tone (0 = only heard when it acts)
--   pulse   the sound of its precession, hit = the sound of its collisions
M.species = {
  lepton = { -- light, pure, quick
    m = { 0.5, 0.9 }, oct = 2, rate = 1.5, sustain = 0.35, pulse = "ping", hit = "click",
    ratio = { 1, 2, 3 }, index = 0.25, tone = 0.05, life = { 30, 80 }, inert = 0,
  },
  boson = { -- carries force: bells, FM
    m = { 0.8, 1.3 }, oct = 1, rate = 1, sustain = 0.5, pulse = "ping", hit = "ping",
    ratio = { 1.4142, 2.005, 3.5, 5.03 }, index = 1.5, tone = 0.15, life = { 35, 90 }, inert = 0,
  },
  hadron = { -- heavy, metallic
    m = { 1.6, 2.6 }, oct = 0, rate = 0.5, sustain = 0.3, pulse = "metal", hit = "metal",
    ratio = { 1, 1.5, 2.76 }, index = 0.6, tone = 0.35, life = { 40, 110 }, inert = 0,
  },
  muon = { -- sub-bass
    m = { 2.2, 3.2 }, oct = -1, rate = 0.5, sustain = 0.5, pulse = "sub", hit = "sub",
    ratio = { 0.5, 1 }, index = 0.3, tone = 0.3, life = { 40, 120 }, inert = 0,
  },
  neutrino = { -- almost nothing: passes through matter
    m = { 0.4, 0.6 }, oct = 3, rate = 2, sustain = 0, pulse = "click", hit = "glitch",
    ratio = { 1 }, index = 0, tone = 0, life = { 15, 50 }, inert = 0.75,
  },
  dyon = { -- electric and magnetic at once: unstable clusters, drones
    m = { 1.2, 2.0 }, oct = 0, rate = 0.25, sustain = 1, pulse = "swell", hit = "burst",
    ratio = { 1.002, 0.5, 1.498, 2.01 }, index = 0.8, tone = 0.4, life = { 60, 160 }, inert = 0,
  },
}
M.order = { "lepton", "boson", "hadron", "muon", "neutrino", "dyon" }

-- lattices: the quantised structure of space. a particle's distance from the
-- pole that holds it (its shell) selects a degree. changing shell = quantum jump.
M.lattices = {
  overtone  = { period = 2, 1, 9 / 8, 5 / 4, 11 / 8, 3 / 2, 13 / 8, 7 / 4 },
  septimal  = { period = 2, 1, 7 / 6, 4 / 3, 3 / 2, 7 / 4 },
  pure      = { period = 2, 1, 9 / 8, 5 / 4, 3 / 2, 5 / 3 },
  crystal   = { period = 2.02, 1, 1.1892, 1.3348, 1.4983, 1.7818 },
  dark      = { period = 2, 1, 16 / 15, 6 / 5, 3 / 2, 8 / 5 },
  plasma    = { period = 2, 1, 1.0718, 1.2311, 1.4142, 1.5157, 1.8661 },
  bohlen    = { period = 3, 1, 25 / 21, 9 / 7, 7 / 5, 5 / 3, 9 / 5, 7 / 3 },
  orbit     = { period = 2, 1, 32 / 27, 4 / 3, 3 / 2, 16 / 9 },
  subharm   = { period = 2, 1, 16 / 15, 8 / 7, 4 / 3, 16 / 11, 8 / 5 },
  hollow    = { period = 2, 1, 3 / 2, 9 / 8, 27 / 16 },
}

-- continuous degree -> ratio
function M.ratio(lat, deg)
  local n = #lat
  local o = deg // n
  return lat[deg - o * n + 1] * lat.period ^ o
end

return M
