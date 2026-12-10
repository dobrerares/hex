#!/usr/bin/env python3
"""Blend two HXTM v3 models: P(w) and P(b|a) linearly interpolated (lam on A), a pair missing
from one model read as Hex's backoff 0.4 P(b) there. Written with Hex's own write_model, which
keeps the pairs that tell most within the 3.6 MB budget. Usage: blend-hextm.py A B LAM OUT

Romanian's ro.hextm is blend-hextm.py TATOEBA.hextm NEWS.hextm 0.7 ro.hextm, where TATOEBA.hextm is
the Clink autocorrect engine's Hex model (tools/hex_model.py: 0.6 FrequencyWords OpenSubtitles 2018
+ 0.4 Tatoeba words, Tatoeba word pairs) and NEWS.hextm is `build-layout-model.py ro`. On the
engine's Tatoeba dev bench (Hex's decoder, 5 seeds x 700 sentences, realistic tap noise) the blend
read 94.4% of words typed with diacritics and 89.0% typed without, against 94.5% and 89.8% for the
Tatoeba model alone and 93.5% and 86.7% for the news model, and changed fewer correct words into
wrong ones (0.62% and 0.34%, against 0.84% and 0.68%).
"""
import math, struct, sys, importlib
def read(path):
    b = open(path, "rb").read()
    _, ver, N, B, blob, A = struct.unpack_from("<4sIIIII", b, 0)
    at = 28; chars = {}
    for i in range(A):
        sc, code, base, _ = struct.unpack_from("<IBBH", b, at); chars[code] = chr(sc); at += 8
    offs = struct.unpack_from(f"<{N+1}I", b, at); at += 4*(N+1)
    costs = b[at:at+N]; at += N; at += -at % 4
    rows = struct.unpack_from(f"<{N+1}I", b, at); at += 4*(N+1)
    pw = struct.unpack_from(f"<{B}I", b, at); at += 4*B
    pc = b[at:at+B]; at += B
    bl = b[at:]
    words = ["".join(chars[c] for c in bl[offs[i]:offs[i+1]]) for i in range(N)]
    uni = {w: math.exp(-costs[i] / 8) for i, w in enumerate(words)}
    z = sum(uni.values()); uni = {w: p / z for w, p in uni.items()}
    pairs = {}
    for i in range(N):
        for j in range(rows[i], rows[i+1]):
            pairs[(words[i], words[pw[j]])] = math.exp(-pc[j] / 8)
    return uni, pairs
a_path, b_path, lam, out = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
ua, pa = read(a_path); ub, pb = read(b_path)
vocab = {w: lam * ua.get(w, 0) + (1 - lam) * ub.get(w, 0) for w in set(ua) | set(ub)}
maxw = 100_000  # the vocabulary Hex's other languages keep
vocab = dict(sorted(vocab.items(), key=lambda kv: (-kv[1], kv[0]))[:maxw])  # ties by spelling: the same file every run
pairs = {}
for (x, y) in sorted(set(pa) | set(pb)):
    if x not in vocab or y not in vocab:
        continue
    p = lam * pa.get((x, y), 0.4 * ua.get(y, 0)) + (1 - lam) * pb.get((x, y), 0.4 * ub.get(y, 0))
    pairs[(x, y)] = p
TOTAL = 1e12
counts = {w: p * TOTAL for w, p in vocab.items()}
bk = {f"{x} {y}".encode(): p * counts[x] for (x, y), p in pairs.items()}
sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
builder = importlib.import_module("build-typing-model")
builder.MIN_PAIR = 0
builder.write_model("ro", counts, TOTAL, bk, out)
