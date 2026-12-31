import sys, os

os.environ["OPENBLAS_NUM_THREADS"] = "1" if "UM" in os.environ else "6"
sys.path[:0] = ["../pil", "tor"]
import numpy as np, glob, wave, random

NB = 20
T = 70
band_edges = np.round(
    100 * (7000 / 100) ** (np.arange(NB + 1) / NB) * 512 / 16000
).astype(int)
for i in range(1, NB + 1):
    band_edges[i] = max(
        band_edges[i], band_edges[i - 1] + 1
    )  # faixas em indices da FFT
H = 0.5 - 0.5 * np.cos(2 * np.pi * np.arange(400) / 400)


def read_wav(f):
    w = wave.open(f)
    return np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(
        np.float32
    )


def feat(x):
    n = (len(x) - 400) // 160 + 1
    fr = np.lib.stride_tricks.sliding_window_view(x, 400)[::160][:n] * H
    P = np.abs(np.fft.rfft(fr, 512)) ** 2
    c = np.concatenate([np.zeros((n, 1)), np.cumsum(P, 1)], 1)
    e = (c[:, band_edges[1:]] - c[:, band_edges[:-1]]) / (
        band_edges[1:] - band_edges[:-1]
    )
    n -= n % 2
    e = e[:n]
    return np.log10((e[0::2] + e[1::2]) / 2 + 1e3).astype(np.float32)  # passos de 20 ms


def window(
    X, fim
):  # ultimos T passos ate fim (exclusivo), normalizados pelo mais forte
    a = X[fim - T : fim]
    return np.clip((a - a.max()) / 2.5 + 1, -1, 1)


def augment(x, rng, level=None):
    x = x.copy()
    if rng.random() < 0.5:
        x = np.convolve(x, [1, -rng.uniform(-0.7, 0.7)])[: len(x)]
    if rng.random() < 0.5:
        t = int(rng.uniform(1500, 6000))
        h = (
            rng.normal(0, 1, t)
            * np.exp(-np.arange(t) / (t / 5))
            * rng.uniform(0.03, 0.14)
        )
        h[0] = 1
        N = 1 << int(np.ceil(np.log2(len(x) + t)))
        x = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(h, N), N)[: len(x)]
    pico = np.abs(x).max() + 1
    x = x / pico * 10 ** rng.uniform(2.9, 4.4)
    snr = rng.uniform(5, 42) if level is None else level
    r = rng.normal(0, 1, len(x) + 8)
    r = np.convolve(r, np.ones(rng.integers(1, 8)), "same")[: len(x)]
    r *= (
        np.sqrt((x[np.abs(x) > np.abs(x).max() * 0.1] ** 2).mean())
        / r.std()
        * 10 ** (-snr / 20)
    )
    return x + r


def speech_bounds(x):  # inicio e fim da fala em passos de 20 ms
    n = len(x) // 320
    e = np.sqrt((x[: n * 320].reshape(n, 320) ** 2).mean(1))
    k = np.nonzero(e > e.max() * 0.04)[0]
    return k[0], k[-1] + 1


PRE = int(1.5 * 50)
POS = 25


def pad(x):
    return np.concatenate(
        [np.zeros(PRE * 320, np.float32), x, np.zeros(POS * 320, np.float32)]
    )


def run_network(P, W):  # W: (n,T,NB) -> notas de 0 a 1
    h = W.transpose(0, 2, 1)
    for w, b, s in P[0]:
        w = np.asarray(w, np.float32)
        k = w.shape[2]
        n = (h.shape[2] - k) // s + 1
        j = np.stack([h[:, :, i * s : i * s + k] for i in range(n)], 2)
        h = np.maximum(
            np.einsum("nctk,ock->not", j, w, optimize=True)
            + np.asarray(b, np.float32)[None, :, None],
            0,
        )
    return 1 / (
        1 + np.exp(-(h.reshape(len(h), -1) @ np.asarray(P[1], np.float32) + P[2]))
    )
