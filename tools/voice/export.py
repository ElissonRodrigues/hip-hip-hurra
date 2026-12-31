# uso: python3 export.py model_final.pkl destination/model.bin
import sys
from base import *
import pickle, struct

cam, w, b = pickle.load(open(sys.argv[1], "rb"))
with open(sys.argv[2], "wb") as f:
    f.write(
        struct.pack(f">2i{NB + 1}i", NB, T, *map(int, band_edges))
        + struct.pack(">i", len(cam))
    )
    for p, v, s in cam:
        p = np.asarray(p)
        f.write(
            struct.pack(">3i", p.shape[0], p.shape[2], s)
            + p.astype(">f4").tobytes()
            + np.asarray(v, ">f4").tobytes()
        )
    f.write(
        struct.pack(">i", len(w))
        + np.asarray(w, ">f4").tobytes()
        + np.asarray([b], ">f4").tobytes()
    )
