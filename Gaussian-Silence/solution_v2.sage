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
