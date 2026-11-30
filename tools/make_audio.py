"""Generates the show's plain audio cues as WAV files in media/ (SuspiciousChestStudios).

Synthesised from sine tones and filtered noise, so there is no licence to track.
Run: python tools/make_audio.py
  vote.wav           90 s table-talk bed: a soft tick each second, a low pulse every two
  result.wav         neutral single chime (a result should not sound right or wrong)
  alert.wav          two-tone alert, twice
  ending-full.wav    major chord that swells and settles (resolved)
  ending-partial.wav suspended chord that thins out without resolving
  hangup.wav         a handset put down: a click, then a low clunk (after each 911 call)
Name files to make only those: python tools/make_audio.py hangup.wav
"""
import math, random, struct, wave, os, sys

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "media")


def save(name, samples):
	peak = max(1e-9, max(abs(s) for s in samples))
	gain = 0.7 / peak  # normalise every cue to the same peak level
	with wave.open(os.path.join(OUT, name), "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(RATE)
		w.writeframes(b"".join(struct.pack("<h", int(s * gain * 32767)) for s in samples))
	print(name, round(len(samples) / RATE, 1), "s")


def tone(freqs, secs, attack, decay, harmonics=(1.0, 0.3, 0.1)):
	"""Sum of sines with a linear attack and exponential decay."""
	out = []
	for n in range(int(secs * RATE)):
		t = n / RATE
		env = min(1.0, t / attack) * math.exp(-t / decay)
		s = 0.0
		for f in freqs:
			for k, a in enumerate(harmonics, 1):
				s += a * math.sin(2 * math.pi * f * k * t)
		out.append(s * env / len(freqs))
	return out


def mix(dst, src, at):
	start = int(at * RATE)
	for n, s in enumerate(src):
		if start + n < len(dst):
			dst[start + n] += s


def vote():
	random.seed(1)
	bed = [0.0] * (90 * RATE)
	tick, last = [], 0.0
	for n in range(int(0.012 * RATE)):  # 12 ms of high-passed noise
		x = random.uniform(-1, 1)
		tick.append((x - last) * math.exp(-n / (0.003 * RATE)) * 0.25)
		last = x
	pulse = tone([55.0], 1.6, 0.05, 0.5, harmonics=(1.0, 0.4))
	for sec in range(90):
		mix(bed, tick, sec)
		if sec % 2 == 0:
			mix(bed, [s * 0.5 for s in pulse], sec)
	return bed


def chord(freqs, secs, swell, tail):
	out = []
	for n in range(int(secs * RATE)):
		t = n / RATE
		env = min(1.0, t / swell) * (1.0 if t < secs - tail else max(0.0, (secs - t) / tail))
		out.append(sum(math.sin(2 * math.pi * f * t) + 0.25 * math.sin(4 * math.pi * f * t) for f in freqs) * env / len(freqs))
	return out


def hangup():
	random.seed(2)
	out = [0.0] * int(0.4 * RATE)  # the clunk, then a moment of dead line
	click, last = [], 0.0
	for n in range(int(0.006 * RATE)):  # plastic contact: 6 ms of bright noise
		x = random.uniform(-1, 1)
		click.append((x - last) * math.exp(-n / (0.0015 * RATE)))
		last = x
	mix(out, click, 0.0)
	mix(out, [s * 0.4 for s in click], 0.035)  # the cradle hook rattling back
	mix(out, tone([95.0], 0.25, 0.002, 0.05, harmonics=(1.0, 0.5, 0.2)), 0.008)  # the handset's weight landing
	return out


def alert():
	out = [0.0] * int(1.6 * RATE)
	for k, f in enumerate([880.0, 660.0, 880.0, 660.0]):
		mix(out, tone([f], 0.35, 0.01, 0.15), k * 0.38)
	return out


CUES = {
	"vote.wav": vote,
	"result.wav": lambda: tone([523.25], 2.5, 0.01, 0.6, harmonics=(1.0, 0.5, 0.25, 0.12)),
	"alert.wav": alert,
	"ending-full.wav": lambda: chord([130.81, 196.0, 261.63, 329.63], 5.0, 1.2, 2.0),  # C major, settles
	"ending-partial.wav": lambda: chord([130.81, 174.61, 233.08], 5.0, 0.6, 3.5),  # C sus4 with flat 7, unresolved
	"hangup.wav": hangup,
}

if __name__ == "__main__":
	for name in sys.argv[1:] or CUES:
		save(name, CUES[name]())
