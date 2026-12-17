"""Render the original 16-second music-box loop for the Android client."""
import array
import math
import pathlib
import sys
import wave

dest = pathlib.Path(__file__).resolve().parent.parent / 'uniapp-qiqi/static/audio/bgm.wav'
dest.parent.mkdir(exist_ok=True)
rate = 22050
song = [
    (48, 55, 64, 67, 72), (43, 55, 62, 71, 67),
    (45, 52, 60, 64, 72), (41, 53, 60, 69, 67),
    (48, 55, 64, 72, 76), (43, 50, 62, 74, 71),
    (41, 48, 60, 69, 65), (43, 55, 62, 67, 71),
]
# Keep the original timing. Bring the quieter passing notes forward rather
# than letting the bass and melody downbeat consume all the headroom.
offsets = (0, .5, .95, .05, 1.45)
strengths = (.086, .080, .084, .095, .073)
audio = [0.0] * (16 * rate)
for bar, notes in enumerate(song):
    for offset, note, amp in zip(offsets, notes, strengths):
        base = int(rate * (bar * 2 + offset))
        freq = 440 * 2 ** ((note - 69) / 12)
        # Carry low notes into the midrange on small speakers.
        second, third = (.32, .15) if freq < 240 else (.21, .09)
        for i in range(3 * rate):
            t = i / rate
            phase = 2 * math.pi * freq * t
            envelope = min(1, t / .028) * math.exp(-2.4 * t) * min(1, (3 - t) / .2)
            tone = math.sin(phase) + second * math.sin(2 * phase) + third * math.sin(3 * phase)
            # Wrap the decay across the loop boundary.
            audio[(base + i) % len(audio)] += amp * envelope * tone

# One linear gain for the whole loop. Leave 1.5 dB of sample peak headroom.
gain = 10 ** (-1.5 / 20) / max(map(abs, audio))
pcm = array.array('h', (round(a * gain * 32767) for a in audio))
if sys.byteorder != 'little':
    pcm.byteswap()
with wave.open(str(dest), 'wb') as f:
    f.setparams((1, 2, rate, 0, 'NONE', 'not compressed'))
    f.writeframes(pcm.tobytes())
