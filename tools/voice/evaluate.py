import sys
from base import *
import pickle, collections

P = pickle.load(open(f"model_{sys.argv[1]}.pkl", "rb"))


def score(x, rng, snr):
    X = feat(
        augment(
            np.concatenate(
                [np.zeros(24000, np.float32), x, np.zeros(9600, np.float32)]
            ),
            rng,
            snr,
        )
    )
    W = np.stack([window(X, f) for f in range(T, len(X) + 1, 2)])
    s = run_network(P, W)
    return float(np.minimum(s[1:], s[:-1]).max())  # duas janelas seguidas


g = sorted(glob.glob("g16/*.wav"))
rng = np.random.default_rng(5)
C = collections.OrderedDict()


def add_group(n, L):
    C[n] = L


add_group("POS jeff (voz nunca vista)", [f for f in g if "/pos_jeff" in f])
add_group(
    "POS en nunca vistos",
    [f for f in g if "/pos_en" in f and int(f.split("_")[2]) % 5 == 0],
)
add_group("NEG jeff", [f for f in g if "/neg_jeff" in f])
add_group("NEG en", [f for f in g if "/neg_en" in f and int(f.split("_")[2]) % 5 == 0])
import random as rr

msc = sorted(glob.glob("msc/mini_speech_commands/*/*.wav"))
rr.Random(1).shuffle(msc)
add_group("NEG palavra humana real", msc[4000:4500])
add_group(
    "NEG frases",
    [
        f
        for f in sorted(glob.glob("b16/neg*"))
        if "jeff" in f or ("_en_" in f and int(f.split("_")[2][:3]) % 5 == 0)
    ],
)
None
for snr in (30, 12):
    for n, L in C.items():
        s = np.array([score(read_wav(f), rng, snr) for f in L])
        print(
            f"snr{snr} {n:28s} n={len(L)}",
            " ".join(f">{c}:{(s > c).mean():.2f}" for c in (0.3, 0.5, 0.7, 0.85, 0.95)),
            flush=True,
        )
        if "NEG" in n and snr == 30:
            print("    ", [L[i].split("/")[-1] for i in np.argsort(-s)[:5]])
