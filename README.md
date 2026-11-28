# MAGNETIC FIELD

*a universe in which sound emerges from invisible forces*

![MAGNETIC FIELD](doc/img/cover.png)

**English** · [Italiano](#italiano)

**MAGNETIC FIELD** is an audiovisual instrument for [monome norns](https://monome.org/docs/norns/). It needs nothing but the norns itself: no grid, no MIDI, no samples.

Imagine an apparatus found in an abandoned laboratory, still switched on. Inside it, magnetic poles and up to twenty-four particles attract, repel, orbit, bond, collide and annihilate. Nobody chooses the notes. There are no sequences, chords or grids: every sound is a physical event, and everything on the screen is something you are hearing.

You can bend the laws, plant poles, reverse charges, launch waves and stop time. You will never be completely in control, but every gesture has a consequence. You may also touch nothing, and watch.

The illustrated manual: **[English](doc/manual_en.pdf)** · **[Italiano](doc/manuale_it.pdf)**

## Install

From [maiden](http://norns.local), type on the command line at the bottom:

```
;install https://github.com/unluogomoderatamentesicuro/magnetic_field
```

Then run **SYSTEM > RESTART** (the script brings its own sound engine: do this after the first install and after every update) and choose **MAGNETIC_FIELD** from **SELECT**.

<details><summary><b>Installing by hand</b></summary>

Download the ZIP from GitHub, rename the folder to `magnetic_field` and copy it into `dust/code`. From a Mac, use Terminal rather than Finder (which may stop with *error -8062*):

```
scp -r magnetic_field we@norns.local:~/dust/code/
```

Then **SYSTEM > RESTART**.
</details>

<details><summary><b>Updating</b></summary>

From maiden's project manager, or over ssh, followed by **SYSTEM > RESTART**:

```
cd ~/dust/code/magnetic_field && git pull
```
</details>

The script has its own reverb: you may want to turn the norns reverb off.

## Controls

| | alone | **K1 held**: in the field | **K2 held**: outside time |
|---|---|---|---|
| **E1** | visual environment | world (entered on releasing K1) | behaviour |
| **E2** | first force | probe, horizontal | memory (recalled on releasing K2) |
| **E3** | second force | probe, vertical | flow of time |
| **K2** | next pair of forces · *hold:* freeze / release time | new pole · *on a pole:* flip it · *hold:* remove it | |
| **K3** | **FIELD IMPULSE** · *hold:* charge it | disturbance · *hold 1 s:* reset | capture |

All forces and gestures are in PARAMETERS and can be MIDI-mapped.

## How sound is born

| in the field | in the sound |
|---|---|
| a particle's distance from its pole, in **shells** | pitch: a degree of the world's harmonic lattice |
| changing shell (**quantum jump**) | a plucked note, usually a bell |
| a **pole** | a harmonic root, and a resonant cavity tuned to it |
| **precession** | rhythm: every turn is a pulse |
| nearness | rhythms entrain: opposite charges lock, like charges syncopate |
| collision, annihilation, bond | struck metal, a burst and two photons, a swelling tone |
| disorder | detuning, lost rhythm, digital debris |

### Field impulse

| | | | |
|---|---|---|---|
| ![](doc/img/imp1.png) | ![](doc/img/imp2.png) | ![](doc/img/imp3.png) | ![](doc/img/imp4.png) |

Hold **K3** and the field is drawn towards the probe. Release it and a wavefront leaves, throwing every particle it meets, resetting its rhythm and making it sound. An impulse performs the universe *in order of distance*: the phrase you hear depends on where you launch it.

## Five environments

| FIELD | PARTICLE |
|---|---|
| ![](doc/img/env_field.png) | ![](doc/img/env_particle.png) |
| the whole universe, with lines of force and phosphor traces | a bubble chamber that follows the most energetic matter |

| INTERFERENCE | SPECTRAL | VOID |
|---|---|---|
| ![](doc/img/env_interference.png) | ![](doc/img/env_spectral.png) | ![](doc/img/env_void.png) |
| only superposed waves: wavelength is pitch | what is sounding, as an aurora | three particles, and dust that remembers the rest |

## Ten worlds

| | |
|---|---|
| **ZERO POINT** | near silence; pairs of particles borrowed from nothing, and returned |
| **SOLAR STORM** | poles hurl jets of matter across the field |
| **CRYSTALLINE** | atoms ring on a hexagonal lattice, and energy travels through it |
| **DARK MATTER** | two enormous masses are never drawn: you know them by what they bend |
| **PLASMA** | opposite streams, until they break |
| **ORBITAL** | closed orbits: rhythm is geometry |
| **COLLAPSE** | infall, in cycles of twenty-four seconds |
| **INFINITE** | slow, endless; made to be left running |
| **MAGNETAR** | two beams turn like a lighthouse; what they cross, sings |
| **LACUNA** | a hole wanders through space and nothing can enter it |

The universe moves by itself between seven behaviours: STABLE, FLUID, CHAOTIC, COLLAPSE, EXPANSION, SINGULARITY and ENTROPY. `PARAMETERS > evolution > autonomy` sets how restless it is.

| | | |
|---|---|---|
| ![](doc/img/state_chaotic.png) | ![](doc/img/state_singularity.png) | ![](doc/img/state_entropy.png) |

## If something is wrong

- **missing engine**: SYSTEM > RESTART. If it persists, check that there are not two copies of the folder in `dust/code`.
- **no sound**: ZERO POINT is almost mute. Try SOLAR STORM.
- **less fluid picture**: the frame rate adapts to the machine (30 to 7 per second). In crowded fields, lower DENSITY.

---

<a name="italiano"></a>
## Italiano

*un universo in cui il suono emerge da forze invisibili*

**MAGNETIC FIELD** è uno strumento audiovisivo per monome norns. Non serve altro: né grid, né MIDI, né campioni.

Immagina un apparecchio trovato in un laboratorio abbandonato, ancora acceso. Dentro, poli magnetici e fino a ventiquattro particelle si attraggono, si respingono, orbitano, si legano, si scontrano, si annientano. Nessuno sceglie le note. Non ci sono sequenze, né accordi, né griglie: ogni suono è un fatto fisico, e tutto quello che vedi sullo schermo è qualcosa che stai ascoltando.

Puoi piegare le leggi, piantare poli, rovesciare cariche, lanciare onde, fermare il tempo. Non avrai mai il controllo completo, ma ogni gesto ha una conseguenza. Puoi anche non toccare nulla, e guardare.

Il manuale completo è in **[doc/manuale_it.pdf](doc/manuale_it.pdf)**.

**Installazione** da maiden:

```
;install https://github.com/unluogomoderatamentesicuro/magnetic_field
```

poi **SYSTEM > RESTART** (al primo avvio e dopo ogni aggiornamento) e scegli **MAGNETIC_FIELD** da **SELECT**. A mano: scarica lo ZIP, rinomina la cartella in `magnetic_field`, copiala in `dust/code` e riavvia. Dal Mac è meglio il Terminale del Finder: `scp -r magnetic_field we@norns.local:~/dust/code/`

| | da soli | **K1 tenuto**: nel campo | **K2 tenuto**: fuori dal tempo |
|---|---|---|---|
| **E1** | ambiente visivo | mondo (si entra lasciando K1) | comportamento |
| **E2** | prima forza | sonda, orizzontale | memoria (si richiama lasciando K2) |
| **E3** | seconda forza | sonda, verticale | scorrere del tempo |
| **K2** | coppia di forze successiva · *tenuto:* ferma / libera il tempo | nuovo polo · *su un polo:* lo inverte · *tenuto:* lo toglie | |
| **K3** | **FIELD IMPULSE** · *tenuto:* lo carica | perturbazione · *tenuto 1 s:* reset | cattura |

---

MIT License · *un luogo moderatamente sicuro*
