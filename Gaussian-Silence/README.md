<a href="../README.md"><img src="../assets/gaussian-silence.svg" width="100%" alt="The Gaussian Silence. A little AI robot watches a shifted copy of the Gaussian primes slide into line, and fails"></a>

# The Gaussian Silence: Transcendental Shift — BRK-CYS 2026

## 🧠 Challenge Information

* **Category:** Crypto
* **Difficulty:** Insane
* **Author:** Ayham Alderbashi
* **Event:** BRK-CYS 2026

---

## 📖 Description

The singularity of the Gaussian manifold has been perturbed by a non-linear transcendental shift. In this dual-space, the echoes are no longer coherent; they are modulated by the very essence of the hidden kernel.

To recover the primitive root of the flag, one must first deconvolve the secret-dependent bias from the lattice-point projections.

The silence is not empty; it is shifted.

---

## 📂 Files Provided

This challenge includes multiple files:

* `Gaussian_Silence.py` → Public reference script (for understanding the algorithm)
* `output_v2.txt` → Public keys + encrypted flag bits
* `solution_v2.sage` → Solver script (LLL attack)
* `challenge_v2.py` → Original generator (internal version)

The public script keeps the same structure but hides the real flag.

---

## 🔍 Overview

Each bit is encrypted using a secret Gaussian integer:

```
c = k · z + 2r + m + shift
```

Where:

* `z = z_re + z_im i` → secret (2048-bit each part)
* `k` → large random value
* `r` → small noise (128-bit)
* `m ∈ {0,1}` → bit of the flag
* `shift` → hidden secret-dependent value

The hidden shift is:

```
shift = (z_re mod 5) + (z_im mod 7)
```

This is the main trap in the challenge.

---

## ⚠️ Why This Challenge Is Hard

### 1. Gaussian Integers ℤ[i]

The problem is not over normal integers — it works in complex integer space.

---

### 2. Approximate Samples

Public keys are encryptions of zero, but still noisy:

```
c ≈ k · z
```

Not exact multiples.

---

### 3. Hidden Shift (Trap)

Even after recovering `z`, decryption fails unless you remove:

```
shift = (z_re % 5) + (z_im % 7)
```

---

## 💣 Attack Strategy

The intended attack is:

### Step 1 — Use Public Keys

Public keys are encryptions of zero:

```
c ≈ k · z
```

Use them to extract structure.

---

### Step 2 — Build Lattice

Write each public key as `pk_i = k_i · z + e_i`, where `e_i = 2r_i + shift·(1 + i)` is tiny.
Then, for every pair of keys,

```
k0 · pk_i − k_i · pk_0 = k0 · e_i − k_i · e_0
```

is small too: about 2^2178, while each key is about 2^4096. Build a lattice whose
short vectors are exactly these combinations. Every value is a Gaussian integer
`a + bi`, so each one takes two integer coordinates, kept as exact integers.
Floating point would overflow on numbers this size.

---

### Step 3 — Apply LLL

Four extra keys are enough. With them the lattice has dimension 10, and LLL
finishes in a fraction of a second:

```
LLL reduction → shortest vector = (k0 · 2^130, …)
```

LLL can return `k0` multiplied by a unit (1, i, −1 or −i). The generator made both
parts of `z` positive, so the solver turns `z` until they are.

---

### Step 4 — Recover Secret z

```
z ≈ reference / k0
```

Round to get:

```
z_re, z_im
```

---

### Step 5 — Compute Hidden Shift

```
shift = (z_re % 5) + (z_im % 7)
```

---

### Step 6 — Decrypt Bits

For each ciphertext:

1. Subtract shift
2. Recover k
3. Extract bit m

---

### Step 7 — Rebuild Flag

Convert bits → bytes → string

---

## 🧪 Full Solver (SageMath)

This is [`solution_v2.sage`](./solution_v2.sage). Run it next to `output_v2.txt`.

```python
# The Gaussian Silence: Transcendental Shift - solver (SageMath)
# Run it next to output_v2.txt:  sage solution_v2.sage
#
# Every value is a Gaussian integer a + bi, kept as an exact pair (a, b).
# Each public key is  pk = k*z + e  with e = 2r + shift*(1 + i), and e is
# tiny next to k*z. LLL finds k0 from the simultaneous approximation
#   k0*pk_i - k_i*pk_0 = small   (i = 1..t).
import ast

def mul(a, b):
    return (a[0]*b[0] - a[1]*b[1], a[0]*b[1] + a[1]*b[0])

def rdiv(x, n):
    """x / n rounded to the nearest integer (n > 0)."""
    return (2*x + n) // (2*n)

def gdiv(a, b):
    """a / b rounded to the nearest Gaussian integer."""
    n = b[0]**2 + b[1]**2
    t = mul(a, (b[0], -b[1]))
    return (rdiv(t[0], n), rdiv(t[1], n))

with open("output_v2.txt") as f:
    keys, cts = f.read().split("Ciphertexts (Encrypted Flag Bits):")
pks = [ast.literal_eval(l) for l in keys.splitlines()[1:] if l.strip()]
cts = [ast.literal_eval(l) for l in cts.splitlines() if l.strip()]

# 1. Lattice: rows for k0 and i*k0, then rows for k_i and i*k_i.
t = 4                       # four extra keys are enough for 2048-bit z
R = 2**130                  # size of the error terms
dim = 2 + 2*t
rows = []
for u in ((1, 0), (0, 1)):
    row = [u[0]*R, u[1]*R]
    for pk in pks[1:t+1]:
        row += list(mul(u, pk))
    rows.append(row)
for i in range(t):
    for u in ((1, 0), (0, 1)):
        row = [0]*dim
        v = mul(u, pks[0])
        row[2 + 2*i], row[3 + 2*i] = -v[0], -v[1]
        rows.append(row)

print("[*] Running LLL (dimension %d)..." % dim)
B = Matrix(ZZ, rows).LLL()
k0 = next((int(r[0]) // R, int(r[1]) // R) for r in B if r[0] or r[1])

# 2. z is pk0 / k0. LLL can return k0 times a unit (1, i, -1, -i),
#    so turn z until both parts are positive, as the generator made them.
z = gdiv(pks[0], k0)
while not (z[0] > 0 and z[1] > 0):
    z = mul(z, (0, 1))
print("[*] Recovered z (%d and %d bits)" % (int(z[0]).bit_length(), int(z[1]).bit_length()))

# 3. The hidden shift, then every bit: remove the shift, divide by z,
#    and the real part of what is left is 2r + m.
shift = z[0] % 5 + z[1] % 7
print("[*] Hidden shift:", shift)
for pk in pks:
    c = (pk[0] - shift, pk[1] - shift)
    k = gdiv(c, z)
    w = mul(k, z)
    assert (c[0] - w[0]) % 2 == 0, "a public key did not decrypt to 0"

bits = ""
for c in cts:
    c = (c[0] - shift, c[1] - shift)
    k = gdiv(c, z)
    w = mul(k, z)
    bits += str(int((c[0] - w[0]) % 2))

flag = "".join(chr(int(bits[i:i+8], 2)) for i in range(0, len(bits), 8))
print("[+] Flag:", flag)
```

---

## 🏁 Final Flag

```
BRKCYS{AI_F4il3d_G4uss14n_Sh1ft_M4st3ry_9921}
```

---

## 💡 Key Takeaways

* Gaussian ACDP-style challenge
* Lattice (LLL) is the core attack
* Hidden shift is the main trick
* Proper modeling is everything

---

## 🧰 Tools Used

* SageMath
* LLL (Lattice Reduction)
* Python

---

## ⚡ Final Insight

This challenge is a perfect example of:

> “Break the structure → not the encryption”

Understanding the math is what solves the challenge — not brute force.

---
