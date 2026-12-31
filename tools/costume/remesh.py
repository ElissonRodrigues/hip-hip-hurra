"""Funde camisa e calça num macacão liso. Chamado pelo mesh.gd: lê e regrava o JSON."""

import json
import sys

import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.signal import fftconvolve
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

VOXEL = 0.016  # metros
BLUR = 0.020  # apaga gola, botões e barras
LEVEL = 0.32  # abaixo de 0,5 o tecido fica folgado


def winding_number(triangles, low, shape):
    """Quanto cada ponto da grade está dentro do corpo (0 a 1), mesmo com o pescoço aberto."""
    # Cada pedacinho de superfície contribui com o ângulo sólido visto do ponto: uma convolução.
    steps = 8
    uv = [(i, j) for i in range(steps) for j in range(steps - i)]
    u, v = (np.array(uv).T + 1 / 3) / steps
    a, b, c = triangles[:, 0], triangles[:, 1], triangles[:, 2]
    share = np.cross(b - a, c - a) / 2 / len(uv)
    flow = np.zeros((3, *shape))
    for s, t in zip(u, v):
        cell = np.rint((a + (b - a) * s + (c - a) * t - low) / VOXEL).astype(int)
        for axis in range(3):
            np.add.at(flow[axis], tuple(cell.T), share[:, axis])
    reach = [np.arange(-n + 1, n) * VOXEL for n in shape]
    offset = np.stack(np.meshgrid(*reach, indexing="ij"))
    cube = (offset**2).sum(0) ** 1.5
    cube[cube == 0] = np.inf
    kernel = offset / cube / (4 * np.pi)
    return abs(
        sum(fftconvolve(f, k, "same") for f, k in zip(flow, kernel, strict=True))
    )


data = json.load(open(sys.argv[1]))
vertices = np.array(data["vertices"], np.float32)
indices = np.array(data["indices"], int).reshape(-1, 3)
influences = len(data["bones"]) // len(vertices)
bones = np.array(data["bones"], int).reshape(-1, influences)
weights = np.array(data["weights"]).reshape(-1, influences)

low = vertices.min(0) - 0.08
shape = np.ceil((vertices.max(0) + 0.08 - low) / VOXEL).astype(int)
inside = winding_number(vertices[indices], low, shape)
field = gaussian_filter(np.clip(inside, 0, 1), BLUR / VOXEL)
new_vertices, faces, normals, _ = marching_cubes(field, LEVEL, spacing=(VOXEL,) * 3)
new_vertices += low

# Junta pontos quase iguais: triângulo fino demais vira risco escuro na tela.
_, first, merged = np.unique(
    np.rint(new_vertices / 0.005), axis=0, return_index=True, return_inverse=True
)
new_vertices, normals, faces = (
    new_vertices[first],
    normals[first],
    merged.ravel()[faces],
)
a, b, c = faces.T
faces = faces[(a != b) & (b != c) & (c != a)]

# Cada ponto novo segue os ossos dos pontos originais mais próximos.
distance, near = cKDTree(vertices).query(new_vertices, k=6)
share = 1 / (distance + 0.004)
share /= share.sum(1, keepdims=True)
full = np.zeros((len(new_vertices), bones.max() + 1))
for k in range(near.shape[1]):
    for j in range(influences):
        np.add.at(
            full,
            (np.arange(len(near)), bones[near[:, k], j]),
            share[:, k] * weights[near[:, k], j],
        )
new_bones = np.argsort(-full, 1)[:, :4]
new_weights = np.take_along_axis(full, new_bones, 1)
new_weights /= new_weights.sum(1, keepdims=True)


is_hand_bone = np.isin(np.arange(full.shape[1]), data["hand_bones"])
in_mitten = (full[:, is_hand_bone].sum(1) > 0.8)[faces].all(1)
hand_share = np.where(np.isin(bones, data["hand_bones"]), weights, 0).sum(1)
# Só a mão: o punho da camisa fica de fora e a manga do macacão cobre a emenda.
in_hand = (hand_share > 0.6)[indices].all(1)

json.dump(
    {
        "vertices": new_vertices.round(5).tolist(),
        "normals": normals.round(4).tolist(),
        "bones": new_bones.ravel().tolist(),
        "weights": new_weights.round(4).ravel().tolist(),
        "body": faces[~in_mitten].ravel().tolist(),
        "mittens": faces[in_mitten].ravel().tolist(),
        "hands": indices[in_hand].ravel().tolist(),
    },
    open(sys.argv[1], "w"),
)
