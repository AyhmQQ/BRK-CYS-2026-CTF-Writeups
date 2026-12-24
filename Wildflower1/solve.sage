# Wildflower's Fading Echoes - solver
# Runs in SageMath or in plain Python 3:  sage solve.sage   or   python3 solve.sage
#
# j1 = j0^x mod p, where x is the flag read as one big integer.
# p - 1 has a 341-bit part made only of small primes, and the flag is shorter
# than that, so Pohlig-Hellman on those primes recovers x completely.

p = 2**521 - 1          # the Mersenne prime M521
j0 = 1728
j1 = 1556624166204933151995134940131592904797968101661905303881796534990155466655258968419640796132508747873108491950984979468271331142331385510439881031690688419

# Prime factors of p - 1 below 2^40 (p - 1 = 2 * (2^520 - 1)), with exponents
SMALL = [(2, 1), (3, 1), (5, 2), (11, 1), (17, 1), (31, 1), (41, 1), (53, 1),
         (131, 1), (157, 1), (521, 1), (1613, 1), (2731, 1), (8191, 1),
         (42641, 1), (51481, 1), (61681, 1), (409891, 1), (858001, 1),
         (5746001, 1), (7623851, 1), (34110701, 1), (308761441, 1),
         (2400573761, 1), (65427463921, 1)]

def bsgs(g, y, n):
    """x in [0, n) with g^x = y mod p, or None."""
    m = int(n**0.5) + 1
    table = {}
    e = 1
    for i in range(m):
        table.setdefault(e, i)
        e = e * g % p
    step = pow(g, -m, p)
    for j in range(m + 1):
        if y in table:
            return (j * m + table[y]) % n
        y = y * step % p
    return None

def log_prime_power(g, y, q, e):
    """x mod q^k, where q^k is the order of g in this subgroup."""
    k = 0
    while pow(g, q**k, p) != 1:
        k += 1
    x = 0
    gq = pow(g, q**(k - 1), p) if k else 1
    for i in range(k):
        t = pow(y * pow(g, -x, p) % p, q**(k - 1 - i), p)
        d = bsgs(gq, t, q)
        if d is None:
            raise ValueError("no logarithm modulo %d" % q)
        x += d * q**i
    return x, q**k

def crt(residues):
    x, n = 0, 1
    for r, m in residues:
        x += n * ((r - x) * pow(n, -1, m) % m)
        n *= m
    return x, n

assert all((p - 1) % (q**e) == 0 for q, e in SMALL)
print("[*] Solving the discrete logarithm with Pohlig-Hellman...")
parts = []
for q, e in SMALL:
    c = (p - 1) // q**e
    parts.append(log_prime_power(pow(j0, c, p), pow(j1, c, p), q, e))
x, n = crt([r for r in parts if r[1] > 1])
assert pow(j0, x, p) == j1
print("[+] x is known modulo a %d-bit number" % int(n).bit_length())

flag = int(x).to_bytes((int(x).bit_length() + 7) // 8, "big").decode()
print("[+] Flag:", flag)
