// MAGNETIC FIELD - sound engine
//
// sources (written to a dry bus and a space bus)
//   mf_voice   one sustained particle (a pool of persistent synths)
//   mf_bed     the hum of the apparatus itself
//   mf_ping    quantum jump     : bell / FM
//   mf_metal   collision        : modal resonator
//   mf_click   precession pulse : short percussive impulse
//   mf_sub     heavy pulse      : sub-bass
//   mf_burst   annihilation     : noise
//   mf_glitch  decay / tearing  : digital debris
//   mf_swell   birth, capture   : reversed FM tone
//   mf_shock   field impulse    : the wave of energy
// apparatus
//   mf_fx      pole cavities -> retarded field (delay) -> vacuum (reverb)
//              -> spacetime warp -> saturation -> limiter
//
// only core UGens are used: no sc3-plugins needed.

Engine_MagneticField : CroneEngine {

	classvar <numVoices = 10;

	var grpSrc, grpFx, busMix, busSpc, voices, vAmp, vRun, bed, fx;

	*new { arg context, doneCallback;
		^super.new(context, doneCallback);
	}

	*defs {
		^[
			SynthDef(\mf_voice, {
				arg out = 0, spc = 0, freq = 100, amp = 0, pan = 0, ratio = 1, index = 0, tone = 0.3, send = 0.4, drift = 0.1;
				var f, a, wob, mod, car, body, sig, st;
				a = Lag2.kr(amp, 0.22);
				f = Lag2.kr(freq.clip(16, 9000), 0.16);
				wob = LFNoise2.kr(Rand(0.11, 0.4)).range(-1, 1) * drift.lag(0.5) * 0.02;
				f = f * (1 + wob);
				mod = SinOsc.ar(f * ratio.lag(0.3), 0, index.lag(0.2) * f);
				// particle and antiparticle: two oscillators a hair apart
				car = SinOsc.ar(f + mod) + SinOsc.ar((f * 1.0017) + (mod * 0.7) + Rand(0.05, 0.3), 0, 0.6);
				body = (car * (1 + (tone.lag(0.3) * 4))).softclip;
				sig = (car * 0.42) + (body * 0.4 * tone.lag(0.3));
				sig = OnePole.ar(sig, (1 - (tone.lag(0.3))).linlin(0, 1, 0.05, 0.6));
				// breathing that never repeats
				sig = sig * a * LFNoise2.kr(Rand(0.2, 0.7)).range(0.72, 1);
				st = Pan2.ar(sig, pan.lag(0.15));
				Out.ar(out, st);
				Out.ar(spc, st * send);
			}),

			SynthDef(\mf_bed, {
				arg out = 0, spc = 0, hz = 40, amp = 0.1, bright = 0.2, unrest = 0, dust = 0;
				var f, sub, hum, air, tick, sig, u;
				u = unrest.lag(1);
				f = Lag3.kr(hz.clip(18, 200), 2.5);
				sub = SinOsc.ar(f * [1, 1.0031]) * 0.5;
				sub = sub + (SinOsc.ar(f * [2.003, 1.998], 0, LFNoise2.kr([0.13, 0.17]).range(0.02, 0.2)));
				// the hum: odd partials opening with the field
				hum = Mix.fill(4, { arg i;
					SinOsc.ar(f * [3, 5, 7, 11][i] * (1 + (LFNoise2.kr(0.2 + (i * 0.07)) * 0.006 * (0.2 + u))), 0,
						LFNoise2.kr(0.09 + (i * 0.05)).range(0, 1).squared * [0.12, 0.09, 0.06, 0.05][i]);
				}) * bright.lag(1);
				air = BPF.ar(PinkNoise.ar([1, 1]), (f * LFNoise2.kr(0.07).exprange(9, 40)).clip(60, 8000), 0.22, 0.9) * (0.06 + (u * 0.5)) * (0.3 + bright.lag(1));
				tick = Ringz.ar(Dust2.ar([1, 1] * dust.lag(0.5) * 9, 0.3), TExpRand.kr(1400, 6800, Dust.kr(6)), 0.006) * 0.35;
				sig = (sub + hum + air) * amp.lag(0.8);
				sig = sig + (tick * 0.14);
				Out.ar(out, sig);
				Out.ar(spc, (hum + air + (tick * 0.3)) * amp.lag(0.8) * 0.5);
			}),

			SynthDef(\mf_ping, {
				arg out = 0, spc = 0, freq = 440, amp = 0.1, pan = 0, dec = 1, ratio = 1.4, index = 1, send = 0.5;
				var env, ienv, mod, sig, st;
				env = EnvGen.ar(Env.perc(0.002, dec, 1, -5), doneAction: 2);
				ienv = EnvGen.ar(Env.perc(0.001, dec * 0.35, 1, -6));
				mod = SinOsc.ar(freq * ratio) * index * (ienv + 0.08);
				sig = SinOsc.ar(freq, mod) + SinOsc.ar(freq * 2.0024, mod * 0.5, 0.3 * ienv)
					+ SinOsc.ar(freq * ratio * 1.501, 0, 0.12 * ienv);
				sig = sig * env * amp;
				st = Pan2.ar(sig, pan);
				Out.ar(out, st * 0.8);
				Out.ar(spc, st * send);
			}),

			SynthDef(\mf_metal, {
				arg out = 0, spc = 0, freq = 220, amp = 0.1, pan = 0, dec = 1.5, spread = 1, bright = 0.5, send = 0.5;
				var exc, sig, st, n = 6, base, frs, amps, decs;
				base = [1, 2.756, 5.404, 8.933, 1.508, 3.94];
				// spread 0 = harmonic string, 1 = free bar, beyond = torn plate
				frs = base.collect({ arg b, i; (freq * (1 + ((b - 1) * spread))).clip(20, 13000) });
				amps = [1, 0.6, 0.45, 0.3, 0.5, 0.35].collect({ arg a, i; a * (bright.linlin(0, 1, 0.25, 1) ** (i * 0.6)) });
				decs = [1, 0.62, 0.4, 0.26, 0.8, 0.5];
				exc = (Impulse.ar(0) * 0.6) + (HPF.ar(WhiteNoise.ar, 500 + (bright * 3500)) * EnvGen.ar(Env.perc(0.0005, 0.012), levelScale: 0.16));
				sig = DynKlank.ar(`[frs, amps, decs], exc, 1, 0, dec);
				sig = (sig * 0.55).softclip * amp * 2.2;
				DetectSilence.ar(sig + Impulse.ar(0), 0.0004, 0.15, doneAction: 2);
				sig = sig * EnvGen.kr(Env.new([1, 1, 0], [dec * 1.4, 0.3]), doneAction: 2);
				st = Pan2.ar(sig, pan);
				Out.ar(out, st * 0.75);
				Out.ar(spc, st * send);
			}),

			SynthDef(\mf_click, {
				arg out = 0, spc = 0, freq = 1800, amp = 0.1, pan = 0, dec = 0.06, res = 0.5, send = 0.25;
				var env, sig, st;
				env = EnvGen.ar(Env.perc(0.0004, dec, 1, -6), doneAction: 2);
				sig = Resonz.ar(WhiteNoise.ar, freq, res.linexp(0, 1, 0.7, 0.03)) * res.linlin(0, 1, 1.2, 9);
				sig = sig + SinOsc.ar(freq * (1 + (env.squared * 0.6)), 0, 0.5 * res);
				sig = sig * env * amp;
				st = Pan2.ar(sig, pan);
				Out.ar(out, st);
				Out.ar(spc, st * send);
			}),

			SynthDef(\mf_sub, {
				arg out = 0, spc = 0, freq = 48, amp = 0.3, pan = 0, dec = 0.6, drop = 2, send = 0.08;
				var env, sig, st, f;
				env = EnvGen.ar(Env.perc(0.004, dec, 1, -3.5), doneAction: 2);
				f = freq * (1 + (EnvGen.ar(Env.perc(0.001, 0.07, 1, -5)) * drop));
				sig = SinOsc.ar(f);
				sig = (sig * 1.8).tanh + (SinOsc.ar(f * 2, 0, 0.14) * env);
				sig = sig * env * amp;
				st = Pan2.ar(sig, pan * 0.35);
				Out.ar(out, st);
				Out.ar(spc, st * send);
			}),

			SynthDef(\mf_burst, {
				arg out = 0, spc = 0, freq = 1200, amp = 0.1, pan = 0, dec = 0.5, q = 0.4, sweep = 0.5, send = 0.5;
				var env, sig, st, f;
				env = EnvGen.ar(Env.perc(0.001, dec, 1, -4.5), doneAction: 2);
				f = (freq * (2 ** (sweep * 3 * (EnvGen.kr(Env.new([1, 0], [dec], -3)) - 0.3)))).clip(40, 12000);
				sig = BPF.ar(WhiteNoise.ar + Dust2.ar(900, 0.8), f, q.linexp(0, 1, 1.4, 0.06)) * q.linlin(0, 1, 1.2, 4);
				sig = sig * env * amp;
				st = Pan2.ar(sig, pan);
				Out.ar(out, st * 0.8);
				Out.ar(spc, st * send);
			}),

			SynthDef(\mf_glitch, {
				arg out = 0, spc = 0, freq = 600, amp = 0.1, pan = 0, dec = 0.25, crush = 0.5, send = 0.2;
				var env, sig, st, r, gate;
				env = EnvGen.ar(Env.perc(0.0008, dec, 1, -3), doneAction: 2);
				r = Line.kr(1, Rand(0.4, 2.2), dec) * Rand(22, 70);
				sig = LFPulse.ar(freq * LFNoise0.kr(r).exprange(0.5, 3.1), 0, LFNoise0.kr(r).range(0.1, 0.5)) * 2 - 1;
				sig = Latch.ar(sig + (WhiteNoise.ar * 0.25), Impulse.ar(crush.linexp(0, 1, 14000, 900)));
				gate = LFNoise0.ar(r * 2.1) > -0.25;
				sig = LeakDC.ar(sig) * Lag.ar(gate, 0.0006);
				sig = LPF.ar(sig, 8200) * env * amp * 0.5;
				st = Pan2.ar(sig, (pan + LFNoise0.kr(r, 0.4)).clip(-1, 1));
				Out.ar(out, st);
				Out.ar(spc, st * send);
			}),

			SynthDef(\mf_swell, {
				arg out = 0, spc = 0, freq = 330, amp = 0.1, pan = 0, dec = 2, ratio = 2, index = 1, send = 0.8;
				var env, sig, st, mod;
				env = EnvGen.ar(Env.new([0, 1, 0], [dec * 0.72, dec * 0.28], [3, -3]), doneAction: 2);
				mod = SinOsc.ar(freq * ratio, 0, index * env.squared);
				sig = SinOsc.ar(freq * [0.9985, 1.0015], mod) * env * amp;
				st = Balance2.ar(sig[0], sig[1], pan);
				Out.ar(out, st * 0.55);
				Out.ar(spc, st * send);
			}),

			SynthDef(\mf_shock, {
				arg out = 0, spc = 0, amp = 0.5, hz = 40, pan = 0, dec = 2.4;
				var env, thump, wind, ring, sig, st;
				env = EnvGen.ar(Env.perc(0.003, dec, 1, -4), doneAction: 2);
				thump = (SinOsc.ar(hz * (1 + (EnvGen.ar(Env.perc(0.001, 0.22, 4.5, -6))))) * 2.2).tanh * EnvGen.ar(Env.perc(0.002, 0.9, 1, -4));
				wind = BPF.ar(WhiteNoise.ar([1, 1]), EnvGen.ar(Env.new([5200, 1300, 160], [dec * 0.12, dec * 0.88], \exp)) * [0.97, 1.05], 0.5) * env * 0.55;
				ring = Mix(SinOsc.ar(hz * [4, 6.02, 9.07, 13.1] * EnvGen.ar(Env.new([1.06, 1, 0.985], [0.1, dec])), 0, [0.2, 0.14, 0.1, 0.07])) * env;
				sig = (Pan2.ar(thump * 0.7 + ring, pan * 0.4) + wind) * amp;
				Out.ar(out, sig * 0.8);
				Out.ar(spc, (wind + (ring * 0.5)) * amp * 0.8);
			}),

			SynthDef(\mf_fx, {
				arg mix = 0, spc = 0, out = 0,
				c0 = 60, c1 = 90, c2 = 120, c3 = 180, cav = 0.25, cfb = 0.6,
				dtime = 0.38, dfb = 0.35, dmix = 0.25,
				size = 1, rt = 5, damp = 0.4, rmix = 0.4,
				drive = 0.1, warp = 0, t_wave = 0, frz = 0, level = 1, shut = 1;
				var dry, snd, f, cavs, cavIn, dl, dlIn, lines, fbk, rin, rv, sig, w, wenv, times, gs, frl, ap, dsig;
				dry = In.ar(mix, 2);
				snd = In.ar(spc, 2);
				frl = Lag.kr(frz, 0.4);

				// pole cavities: the space between the magnets resonates at their pitch
				cavIn = LeakDC.ar(snd + (dry * 0.25)) * (1 - (frl * 0.6));
				cavs = [c0, c1, c2, c3].collect({ arg c, i;
					CombL.ar(cavIn[i % 2], 0.05, (Lag2.kr(c.clip(24, 1200), 0.6)).reciprocal, (Lag.kr(cfb, 0.4) ** 2 * 5) + 0.05) * 0.2;
				});
				cavs = LPF.ar([cavs[0] + (cavs[2] * 0.8) + (cavs[3] * 0.4), cavs[1] + (cavs[3] * 0.8) + (cavs[2] * 0.4)], 3800);
				cavs = cavs.softclip * Lag.kr(cav, 0.3);

				// retarded field + vacuum share one feedback path
				fbk = LocalIn.ar(6);
				dlIn = snd + ([fbk[5], fbk[4]] * Lag.kr(dfb, 0.2));
				dl = DelayC.ar(dlIn, 1.6, (Lag2.kr(dtime, 1.2) * [1, 0.754] * (1 + (LFNoise2.kr([0.13, 0.19]) * 0.004))).clip(0.004, 1.55));
				dl = LPF.ar(HPF.ar(dl, 90), 4200);

				rin = (snd * 0.8 + cavs * 1 + (dl * Lag.kr(dmix, 0.2) * 0.7)) * (1 - frl);
				ap = AllpassC.ar(rin, 0.03, [0.0071, 0.0083], 0.12);
				ap = AllpassC.ar(ap, 0.05, [0.0217, 0.0193] + (LFNoise2.kr([0.31, 0.27]) * 0.0006), 0.2);
				times = [0.0437, 0.0571, 0.0693, 0.0811] * size.lag(2).clip(0.4, 2);
				gs = times.collect({ arg t; ((10 ** (-3 * t / Lag.kr(rt, 0.5).clip(0.2, 60))) * (1 - frl)) + (frl * 0.9985) });
				lines = [
					ap[0] + (fbk[1] * 1) + (fbk[2] * 1),
					ap[1] - (fbk[0] * 1) - (fbk[3] * 1),
					ap[0] * 0.7 + (fbk[0] * 1) - (fbk[3] * 1),
					ap[1] * 0.7 + (fbk[1] * 1) - (fbk[2] * 1)
				];
				// orthogonal 4x4 (each input appears in two outputs): scaled by 1/sqrt 2
				lines = lines * 0.7071;
				lines = DelayC.ar(lines, 0.2, (times * (1 + (LFNoise2.kr([0.11, 0.17, 0.23, 0.14]) * 0.0022 * (1 - (frl * 0.8))))) - ControlDur.ir);
				lines = lines.collect({ arg l, i; LeakDC.ar(OnePole.ar(l, (damp.lag(0.5) * 0.75 * (1 - (frl * 0.97))))) * gs[i] });
				LocalOut.ar((lines ++ dl).clip2(4));
				rv = [lines[0] + (lines[2] * 0.7), lines[1] + (lines[3] * 0.7)];

				sig = dry + cavs + (dl * Lag.kr(dmix, 0.2)) + (rv * Lag.kr(rmix, 0.2));

				// a passing wave bends the medium: everything doppler-shifts together
				w = Latch.kr(warp, t_wave);
				wenv = EnvGen.kr(Env.new([0, 0, 1, 0], [0, 0.09, 1.1], [0, 3, -3]), t_wave);
				dsig = DelayC.ar(sig, 0.06, (wenv * w * 0.024) + 0.0005 + ([0.0004, 0.0006] * SinOsc.kr([0.07, 0.09]).range(0, 1)));

				// field distortion
				f = Lag.kr(drive, 0.3);
				dsig = (dsig * (1 - (f * 0.35))) + ((dsig * (1 + (f * 7))).fold2(1.2).softclip * f * 0.55);
				dsig = LeakDC.ar(dsig) * Lag.kr(level, 0.1) * Lag.kr(shut, 0.4);
				dsig = Limiter.ar((dsig * 0.9).tanh, 0.95, 0.008);
				dsig = Select.ar(CheckBadValues.ar(dsig, 0, 0) > 0, [dsig, DC.ar([0, 0])]);
				Out.ar(out, dsig);
			})
		];
	}

	alloc {
		var srv = context.server;

		Engine_MagneticField.defs.do({ arg d; d.add });
		busMix = Bus.audio(srv, 2);
		busSpc = Bus.audio(srv, 2);
		srv.sync;

		grpSrc = Group.new(context.xg, \addToTail);
		grpFx = Group.after(grpSrc);
		fx = Synth.new(\mf_fx, [\mix, busMix, \spc, busSpc, \out, context.out_b], grpFx);
		bed = Synth.new(\mf_bed, [\out, busMix, \spc, busSpc, \amp, 0], grpSrc);
		vAmp = Array.fill(numVoices, 0);
		vRun = Array.fill(numVoices, false);
		voices = Array.fill(numVoices, {
			Synth.newPaused(\mf_voice, [\out, busMix, \spc, busSpc], grpSrc);
		});

		// a sustained particle: index, hz, amp, pan, ratio, index, tone, drift
		this.addCommand(\voice, "iffffffff", { arg msg;
			var i = msg[1].clip(0, numVoices - 1).asInteger;
			voices[i].set(\freq, msg[2], \amp, msg[3], \pan, msg[4], \ratio, msg[5],
				\index, msg[6], \tone, msg[7], \drift, msg[8], \send, msg[9]);
			vAmp[i] = msg[3];
			if (msg[3] > 0.0001) {
				if (vRun[i].not) { vRun[i] = true; voices[i].run(true) };
			} {
				// a silent particle costs nothing
				if (vRun[i]) {
					SystemClock.sched(2, {
						if (vRun[i] and: { vAmp[i] <= 0.0001 }) { vRun[i] = false; voices[i].run(false) };
						nil
					});
				};
			};
		});

		this.addCommand(\bed, "fffff", { arg msg;
			bed.set(\hz, msg[1], \amp, msg[2], \bright, msg[3], \unrest, msg[4], \dust, msg[5]);
		});

		this.addCommand(\ping, "fffffff", { arg msg;
			this.shot(\mf_ping, [\freq, msg[1], \amp, msg[2], \pan, msg[3], \dec, msg[4], \ratio, msg[5], \index, msg[6], \send, msg[7]]);
		});
		this.addCommand(\metal, "fffffff", { arg msg;
			this.shot(\mf_metal, [\freq, msg[1], \amp, msg[2], \pan, msg[3], \dec, msg[4], \spread, msg[5], \bright, msg[6], \send, msg[7]]);
		});
		this.addCommand(\click, "fffff", { arg msg;
			this.shot(\mf_click, [\freq, msg[1], \amp, msg[2], \pan, msg[3], \dec, msg[4], \res, msg[5]]);
		});
		this.addCommand(\sub, "fffff", { arg msg;
			this.shot(\mf_sub, [\freq, msg[1], \amp, msg[2], \pan, msg[3], \dec, msg[4], \drop, msg[5]]);
		});
		this.addCommand(\burst, "ffffff", { arg msg;
			this.shot(\mf_burst, [\freq, msg[1], \amp, msg[2], \pan, msg[3], \dec, msg[4], \q, msg[5], \sweep, msg[6]]);
		});
		this.addCommand(\glitch, "fffff", { arg msg;
			this.shot(\mf_glitch, [\freq, msg[1], \amp, msg[2], \pan, msg[3], \dec, msg[4], \crush, msg[5]]);
		});
		this.addCommand(\swell, "ffffff", { arg msg;
			this.shot(\mf_swell, [\freq, msg[1], \amp, msg[2], \pan, msg[3], \dec, msg[4], \ratio, msg[5], \index, msg[6]]);
		});
		this.addCommand(\shock, "ffff", { arg msg;
			this.shot(\mf_shock, [\amp, msg[1], \hz, msg[2], \pan, msg[3], \dec, msg[4]]);
			fx.set(\warp, msg[1], \t_wave, 1);
		});

		this.addCommand(\cavity, "ffffff", { arg msg;
			fx.set(\c0, msg[1], \c1, msg[2], \c2, msg[3], \c3, msg[4], \cav, msg[5], \cfb, msg[6]);
		});
		this.addCommand(\delay, "fff", { arg msg; fx.set(\dtime, msg[1], \dfb, msg[2].clip(0, 0.85), \dmix, msg[3]) });
		this.addCommand(\vacuum, "ffff", { arg msg; fx.set(\size, msg[1], \rt, msg[2], \damp, msg[3], \rmix, msg[4]) });
		this.addCommand(\drive, "f", { arg msg; fx.set(\drive, msg[1]) });
		this.addCommand(\freeze, "f", { arg msg; fx.set(\frz, msg[1]) });
		this.addCommand(\level, "f", { arg msg; fx.set(\level, msg[1].clip(0, 4)) });
		this.addCommand(\silence, "f", { arg msg; fx.set(\shut, msg[1]) });
	}

	shot { arg name, args;
		Synth.new(name, [\out, busMix, \spc, busSpc] ++ args, grpSrc);
	}

	free {
		grpSrc.free;
		grpFx.free;
		busMix.free;
		busSpc.free;
	}
}
