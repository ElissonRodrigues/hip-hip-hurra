import sys

mode = sys.argv[1]
from base import *
import pickle
from multiprocessing import Pool


def build_example(a):
    f, c, sem = a
    rng = np.random.default_rng(sem)
    x = read_wav(f) if isinstance(f, str) else None
    if x is None:
        x = np.concatenate(
            [
                np.concatenate(
                    [read_wav(g), np.zeros(int(rng.uniform(0, 2500)), np.float32)]
                )
                for g in f
            ]
        )
        if len(f) == 2 and rng.random() < 0.8:  # duas palavras curtas reais coladas
            ps = []
            for g in f:
                y = read_wav(g)
                i, j = speech_bounds(y)
                ps += [
                    y[i * 320 : j * 320] / (np.abs(y).max() + 1) * 9000,
                    np.zeros(int(rng.uniform(600, 5000)), np.float32),
                ]
            x = np.concatenate(ps)
    i, j = speech_bounds(x)
    d = j - i
    if c and rng.random() < 0.45:  # "hip hip" emendado em outra palavra, como hurra
        y = read_wav(TAILS[int(rng.integers(len(TAILS)))])
        k, l = speech_bounds(y)
        y = y[k * 320 : min(l, k + 30) * 320]
        y = y / (np.abs(y).max() + 1) * np.abs(x).max() * rng.uniform(0.6, 1.2)
        x = np.concatenate(
            [x[: j * 320], np.zeros(int(rng.uniform(300, 4000)), np.float32), y]
        )
    X = feat(augment(pad(x), rng))
    W = []
    Y = []
    if c:
        if d <= T - 2:
            for o in rng.integers(1, 14, 5):
                W.append(window(X, min(PRE + j + o, len(X))))
                Y.append(1)
        for _ in range(2):
            W.append(window(X, max(T, PRE + i + int(d * rng.uniform(0.05, 0.42)))))
            Y.append(0)
    else:
        for _ in range(4):
            W.append(window(X, int(rng.integers(max(T, PRE + i), len(X) + 1))))
            Y.append(0)
        W.append(window(X, min(PRE + j + int(rng.integers(1, 14)), len(X))))
        Y.append(0)
    return np.array(W, np.float32), np.array(Y, np.float32)


def is_held_out(f):
    s = f.split("/")[-1].split("_")
    if mode == "final":
        return False
    return s[1] == "jeff" or (s[1] == "en" and int(s[2]) % 5 == 0)


g = sorted(glob.glob("g16/*.wav"))
rng = random.Random(1)
tr = [f for f in g if not is_held_out(f)]
pt = [f for f in tr if "_en_" not in f]
msc = sorted(glob.glob("msc/mini_speech_commands/*/*.wav"))
rng.shuffle(msc)
mtr = msc[:4000]
bn = [
    f
    for f in sorted(glob.glob("b16/neg*"))
    if mode == "final"
    or not ("jeff" in f or ("_en_" in f and int(f.split("_")[2][:3]) % 5 == 0))
]
L = (
    [(f, "/pos" in f, k) for k in range(3) for f in tr]
    + [(f, False, k + 30) for k in range(9) for f in bn]
    + [(f, "/pos" in f, k + 9) for k in range(10) for f in pt]
)
L += [(f, False, 5) for f in mtr[:1500]] + [
    (
        (rng.choice(mtr),) * 2
        if rng.random() < 0.5
        else (rng.choice(mtr), rng.choice(mtr)),
        False,
        k,
    )
    for k in range(2500)
]
TAILS = [f for f in bn if "_en_" in f]
L = [(f, c, n) for n, (f, c, _) in enumerate(L)]  # cada item sorteia o proprio ruido
if __name__ == "__main__":
    with Pool(6) as p:
        R = p.map(build_example, L, 64)
    X = np.concatenate([r[0] for r in R]).reshape(-1, T * NB)
    Y = np.concatenate([r[1] for r in R])
    q = np.random.default_rng(0)
    ru = np.stack(
        [
            window(
                feat(
                    q.normal(0, 10 ** q.uniform(0.5, 3), T * 320 + 400).astype(
                        np.float32
                    )
                ),
                T,
            )
            for _ in range(600)
        ]
    ).reshape(-1, T * NB)
    X = np.concatenate([X, ru])
    Y = np.concatenate([Y, np.zeros(600, np.float32)])
    print(X.shape, Y.mean())
    import torch, torch.nn as nn

    torch.manual_seed(0)
    torch.set_num_threads(6)
    network = nn.Sequential(
        nn.Conv1d(NB, 32, 5, 2),
        nn.BatchNorm1d(32),
        nn.ReLU(),
        nn.Dropout(0.1),
        nn.Conv1d(32, 32, 5, 2),
        nn.BatchNorm1d(32),
        nn.ReLU(),
        nn.Dropout(0.2),
        nn.Conv1d(32, 32, 3, 2),
        nn.BatchNorm1d(32),
        nn.ReLU(),
        nn.Flatten(),
        nn.Dropout(0.3),
        nn.Linear(224, 1),
    )
    X = torch.from_numpy(X.reshape(-1, T, NB).transpose(0, 2, 1).copy())
    Y = torch.from_numpy(Y)
    ep = int(sys.argv[2])
    BS = 256
    passos = ep * (len(X) // BS)
    ot = torch.optim.AdamW(network.parameters(), lr=4e-3, weight_decay=0.01)
    ag = torch.optim.lr_scheduler.OneCycleLR(ot, 4e-3, total_steps=passos)
    for e in range(ep):
        o = torch.randperm(len(X))
        tot = 0
        for a in range(0, len(X) // BS * BS, BS):
            k = o[a : a + BS]
            x = X[k].clone()
            f = int(torch.randint(0, NB - 3, (1,)))
            x[:, f : f + int(torch.randint(0, 4, (1,)))] = (
                -1 if torch.rand(1) < 0.5 else x.mean()
            )  # tapa faixas
            x = (x + torch.randn(len(k), 1, 1) * 0.04).clamp(-1, 1)
            z = network(x)[:, 0]
            p = nn.functional.binary_cross_entropy_with_logits(z, Y[k] * 0.96 + 0.02)
            ot.zero_grad()
            p.backward()
            ot.step()
            ag.step()
            tot += float(p)
        print(e, round(tot / (len(X) // BS), 3), end=" ", flush=True)
    network.eval()
    cam = []
    for i in (0, 4, 8):  # junta a normalizacao nos pesos
        c, b = network[i], network[i + 1]
        g = (b.weight / torch.sqrt(b.running_var + b.eps)).detach()
        cam.append(
            (
                (c.weight.detach() * g[:, None, None]).tolist(),
                ((c.bias.detach() - b.running_mean) * g + b.bias.detach()).tolist(),
                c.stride[0],
            )
        )
    pickle.dump(
        (cam, network[13].weight[0].tolist(), float(network[13].bias)),
        open(f"model_{mode}.pkl", "wb"),
    )
