-- FIELD: the whole universe. poles, lines of force, matter and its traces.
local F = { name = "FIELD" }
local L, C, U
local min, max = math.min, math.max
function F.init(l, c, u) L, C, U = l, c, u end
function F.enter() end
function F.draw(v)
  C.grid(9)
  C.waves()
  local E = U.E
  C.lines((1.15 + E.field * 1.7) * v, #U.poles > 3 and 8 or 10, 12 + E.field * 30)
  L.phosphor(U.frozen and 1 or (.945 - E.friction * .04 + E.inertia * .03), .85 * v)
  for i = 1, #U.bonds do C.filament(U.bonds[i], 0, 0, 1, 4.5 * v) end
  for i = 1, #U.waves do C.wavefront(U.waves[i], v) end
  C.beams(v)
  C.hole(v)
  for i = 1, #U.poles do C.pole(U.poles[i], v) end
  C.singularity(v)
  for i = 1, #U.parts do
    local p = U.parts[i]
    if not p.dark then
      local x, y = C.bend(p.x, p.y)
      C.part(p, x + 64, y + 32, v)
    end
  end
end
return F
