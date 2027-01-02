"""Alguien se va enfadado: un golpe en la mesa y un suspiro más fuerte. Sale de place.wav y sigh_*.wav. Se lanza desde la raíz."""
import wave
import numpy as np
D = 'skins/tavern/sounds/'; RATE = 44100
def read(f):
    w = wave.open(D + f); assert (w.getframerate(), w.getnchannels()) == (RATE, 1); return np.frombuffer(w.readframes(-1), '<i2') / 32768
def slow(d, k): return np.interp(np.arange(0, len(d) - 1, k), np.arange(len(d)), d)
def loud(d, k): d = d / abs(d).max(); return np.tanh(d * k) / np.tanh(k)
hit = loud(slow(read('place.wav'), .62), 2.2)
t = np.arange(int(.22 * RATE)) / RATE; thump = np.sin(2 * np.pi * (95 * t - 90 * t * t)) * np.exp(-t * 20)
for i in (1, 2):
    sigh = loud(read(f'sigh_{i}.wav'), 2.6); at = int(.16 * RATE); out = np.zeros(max(at + len(sigh), len(hit)))
    out[:len(hit)] += hit * .55; out[:len(t)] += thump * .6; out[at:at + len(sigh)] += sigh * .72
    out *= .92 / abs(out).max(); w = wave.open(D + f'lost_{i}.wav', 'wb'); w.setparams((1, 2, RATE, 0, 'NONE', '')); w.writeframes((out * 32767).astype('<i2').tobytes()); print(i, round(len(out) / RATE, 2), 's rms', round((out ** 2).mean() ** .5, 3))
