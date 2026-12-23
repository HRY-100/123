# Feu et fumée d'Age Of Serenity : petite simulation de fluide en 3D, puis planches d'images animées.
#
#   python feu_fumee.py [--sortie DOSSIER] [flamme] [brasier] [fumee]     (numpy, scipy, numba, pillow)
#
# flamme   : feu de camp (8 × 8 images, boucle) ; une seule valeur par point, l'intensité. La couleur est
#            donnée dans le jeu par une rampe (rouge sombre, orange, jaune, presque blanc).
# brasier  : même chose pour le grand foyer.
# fumee    : une bouffée qui gonfle et se dissipe ; densité et lumière reçue de six côtés, pour que la fumée
#            soit éclairée par le soleil du jeu.

import os
import sys
import time

import numpy as np
from numba import njit, prange
from PIL import Image
from scipy import fft, ndimage

F = np.float32


@njit(parallel=True, fastmath=True, cache=True)
def _advecter(q, u, v, w, dt, out, mini, maxi):
    nx, ny, nz = q.shape
    for i in prange(nx):
        for j in range(ny):
            for k in range(nz):
                x = i - dt * u[i, j, k]
                y = j - dt * v[i, j, k]
                z = k - dt * w[i, j, k]
                z = min(max(z, 0.0), nz - 1.001)
                xf = np.floor(x)
                yf = np.floor(y)
                zf = np.floor(z)
                fx, fy, fz = x - xf, y - yf, z - zf
                i0 = int(xf) % nx
                j0 = int(yf) % ny
                k0 = int(zf)
                i1 = i0 + 1 if i0 + 1 < nx else 0
                j1 = j0 + 1 if j0 + 1 < ny else 0
                k1 = k0 + 1
                a, b, c, d = q[i0, j0, k0], q[i0, j0, k1], q[i0, j1, k0], q[i0, j1, k1]
                e, f, g, h = q[i1, j0, k0], q[i1, j0, k1], q[i1, j1, k0], q[i1, j1, k1]
                out[i, j, k] = ((a * (1 - fz) + b * fz) * (1 - fy) + (c * (1 - fz) + d * fz) * fy) * (1 - fx) + (
                    (e * (1 - fz) + f * fz) * (1 - fy) + (g * (1 - fz) + h * fz) * fy) * fx
                mini[i, j, k] = min(a, b, c, d, e, f, g, h)
                maxi[i, j, k] = max(a, b, c, d, e, f, g, h)


@njit(parallel=True, fastmath=True, cache=True)
def _corriger(q, av, ar, mini, maxi, out):
    nx, ny, nz = q.shape
    for i in prange(nx):
        for j in range(ny):
            for k in range(nz):
                r = av[i, j, k] + 0.5 * (q[i, j, k] - ar[i, j, k])
                out[i, j, k] = min(max(r, mini[i, j, k]), maxi[i, j, k])


@njit(parallel=True, fastmath=True, cache=True)
def _tourbillons(u, v, w, force, fu, fv, fw, om):
    """Renforce les petits tourbillons que la grille efface (confinement de vorticité)."""
    nx, ny, nz = u.shape
    for i in prange(nx):
        a, b = (i + 1) % nx, i - 1
        for j in range(ny):
            c, d = (j + 1) % ny, j - 1
            for k in range(1, nz - 1):
                ox = 0.5 * ((w[i, c, k] - w[i, d, k]) - (v[i, j, k + 1] - v[i, j, k - 1]))
                oy = 0.5 * ((u[i, j, k + 1] - u[i, j, k - 1]) - (w[a, j, k] - w[b, j, k]))
                oz = 0.5 * ((v[a, j, k] - v[b, j, k]) - (u[i, c, k] - u[i, d, k]))
                fu[i, j, k], fv[i, j, k], fw[i, j, k] = ox, oy, oz
                om[i, j, k] = np.sqrt(ox * ox + oy * oy + oz * oz)
    for i in prange(nx):
        a, b = (i + 1) % nx, i - 1
        for j in range(ny):
            c, d = (j + 1) % ny, j - 1
            for k in range(2, nz - 2):
                gx = om[a, j, k] - om[b, j, k]
                gy = om[i, c, k] - om[i, d, k]
                gz = om[i, j, k + 1] - om[i, j, k - 1]
                n = np.sqrt(gx * gx + gy * gy + gz * gz) + 1e-6
                gx, gy, gz = gx / n, gy / n, gz / n
                ox, oy, oz = fu[i, j, k], fv[i, j, k], fw[i, j, k]
                u[i, j, k] += force * (gy * oz - gz * oy)
                v[i, j, k] += force * (gz * ox - gx * oz)
                w[i, j, k] += force * (gx * oy - gy * ox)


@njit(parallel=True, fastmath=True, cache=True)
def _agiter(u, v, w, masse, bruits, dec, force):
    """Agitation au hasard, là où il y a de la matière ; les champs de bruit sont décalés à chaque pas."""
    nx, ny, nz = u.shape
    a, b, c = dec[0], dec[1], dec[2]
    for i in prange(nx):
        for j in range(ny):
            for k in range(nz):
                m = masse[i, j, k]
                if m > 0.004:
                    m = force * min(1.0, m * 3.0)
                    u[i, j, k] += m * bruits[a[0], (i + a[1]) % nx, (j + a[2]) % ny, (k + a[3]) % nz]
                    v[i, j, k] += m * bruits[b[0], (i + b[1]) % nx, (j + b[2]) % ny, (k + b[3]) % nz]
                    w[i, j, k] += m * bruits[c[0], (i + c[1]) % nx, (j + c[2]) % ny, (k + c[3]) % nz]


class Fluide:
    """Air incompressible sur une grille ; bords latéraux raccordés, sol fermé, haut ouvert."""

    def __init__(self, nx, ny, nz, graine):
        self.n = (nx, ny, nz)
        self.u, self.v, self.w = (np.zeros(self.n, F) for _ in range(3))
        self.t = [np.zeros(self.n, F) for _ in range(6)]
        self.r = np.random.default_rng(graine)
        k = [fft.fftfreq(nx).astype(F), fft.fftfreq(ny).astype(F), fft.rfftfreq(nz).astype(F)]
        self.kx, self.ky, self.kz = k[0][:, None, None], k[1][None, :, None], k[2][None, None, :]
        k2 = self.kx ** 2 + self.ky ** 2 + self.kz ** 2
        k2[0, 0, 0] = 1.0
        self.k2 = k2
        self.bruits = np.stack([_bruit(self.r, self.n, t) for t in (20, 14, 9)])
        z = np.arange(nz)
        self.sol = np.clip((z - 1) / 3.0, 0, 1).astype(F)[None, None, :]
        self.haut = np.clip((nz - 3 - z) / (nz * 0.08), 0, 1).astype(F)[None, None, :]

    def agiter(self, masse, force):
        dec = np.stack([np.r_[self.r.integers(3), self.r.integers(0, self.n)] for _ in range(3)])
        _agiter(self.u, self.v, self.w, masse, self.bruits, dec, F(force))

    def transporter(self, q, dt, precis=True):
        a, b, mi, ma, m2, m3 = self.t
        _advecter(q, self.u, self.v, self.w, F(dt), a, mi, ma)
        if not precis:
            return a.copy()
        _advecter(a, self.u, self.v, self.w, F(-dt), b, m2, m3)
        r = np.empty_like(q)
        _corriger(q, a, b, mi, ma, r)
        return r

    def pas(self, dt, force):
        u, v, w = (self.transporter(q, dt) for q in (self.u, self.v, self.w))
        self.u, self.v, self.w = u, v, w
        if force:
            _tourbillons(self.u, self.v, self.w, F(force * dt), *self.t[:4])

    def projeter(self):
        self.w *= self.sol * self.haut
        U, V, W = (fft.rfftn(q, workers=4) for q in (self.u, self.v, self.w))
        p = (self.kx * U + self.ky * V + self.kz * W) / self.k2
        self.u = fft.irfftn(U - self.kx * p, self.n, workers=4).astype(F)
        self.v = fft.irfftn(V - self.ky * p, self.n, workers=4).astype(F)
        self.w = fft.irfftn(W - self.kz * p, self.n, workers=4).astype(F)


def _bruit(r, forme, taille):
    b = r.standard_normal(tuple(max(2, int(np.ceil(s / taille)) + 1) for s in forme))
    b = ndimage.zoom(b, [s / t for s, t in zip(forme, b.shape)], order=3, mode="grid-wrap")
    return b.astype(F)


def _lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def flammes(nom, sortie, graine, foyers, vie, portee, grille=(104, 104, 176), dx=0.0125, images=64, fondu=20,
            tourb=9.0, agite=0.8):
    """foyers : (x, y, rayon, force) des langues de feu à la base, en mètres."""
    nx, ny, nz = grille
    f = Fluide(nx, ny, nz, graine)
    y_ = np.zeros(grille, F)                                       # vie restante du gaz qui brûle
    ch = np.zeros(grille, F)                                       # chaleur
    X = (np.arange(nx) - nx / 2 + 0.5)[:, None] * dx
    Y = (np.arange(ny) - ny / 2 + 0.5)[None, :] * dx
    ips, sous = 30, 3
    dt = 1.0 / (ips * sous)
    sorties = []
    chauffe = 36
    phases = f.r.uniform(0, 6.28, (len(foyers), 3))
    t0 = time.time()
    for im in range(chauffe + images + fondu):
        for _ in range(sous):
            t = (im * sous + _) * dt
            # La base : plusieurs langues qui respirent chacune à leur rythme.
            src = np.zeros((nx, ny), F)
            for (x, y, ray, force), ph in zip(foyers, phases):
                ox = 0.03 * np.sin(5.1 * t + ph[0])
                oy = 0.03 * np.sin(4.3 * t + ph[1])
                bat = force * (0.72 + 0.28 * np.sin(11.0 * t + ph[2]) + 0.16 * np.sin(23.7 * t + ph[0]))
                d = np.hypot(X - x - ox, Y - y - oy) / (ray * (0.85 + 0.15 * bat))
                src = np.maximum(src, bat * _lisse(1.0, 0.55, d))
            src *= np.clip(0.9 + 0.35 * np.roll(f.bruits[2, :, :, f.r.integers(nz)], tuple(f.r.integers(0, nx, 2)), (0, 1)), 0, 1.4)
            for k in range(2, 11):                                  # source bombée : plus haute au cœur des bûches
                q = np.clip(src * _lisse((k - 2) / 11.0, (k - 2) / 11.0 + 0.25, src), 0, 1)
                y_[:, :, k] = np.maximum(y_[:, :, k], q)
                ch[:, :, k] = np.maximum(ch[:, :, k], q)
            f.w[:, :, 2:9] += (src * 5.0 * dt / dx)[:, :, None]
            f.w += (ch * portee * dt / dx)
            f.w *= 1 - 0.25 * dt
            f.u *= 1 - 0.6 * dt
            f.v *= 1 - 0.6 * dt
            f.agiter(ch, agite * dt / dx)
            f.pas(dt, tourb)
            f.projeter()
            y_ = f.transporter(y_, dt)
            ch = f.transporter(ch, dt)
            y_ = np.clip(y_ - dt / vie, 0, 1)
            ch *= 1 - dt * 1.5
            ch *= f.haut
            y_ *= f.haut
        if im == 2:
            print("   %.2f s par image" % ((time.time() - t0) / 3), flush=True)
        if im >= chauffe:
            # Lumière : la nappe brille où le gaz se mêle à l'air ; le cœur, trop riche, brille moins à la base.
            e = _lisse(0.03, 0.40, y_) * (0.30 + 0.70 * _lisse(1.0, 0.72, y_))
            e = ndimage.gaussian_filter(e, 0.6)
            sorties.append(e.sum(1).T[::-1] * dx)
    s = np.stack(sorties)
    b = s[:images].copy()
    for i in range(fondu):
        a = _lisse(0, 1, (i + 0.5) / fondu)
        b[i] = s[i] * a + s[images + i] * (1 - a)
    pied = _lisse(-0.02, 0.16, (np.arange(nz)[::-1]) * dx)[None, :, None]
    v = 1 - np.exp(-b * 7.5 * (0.25 + 0.75 * pied))
    _planche(v, (192, 320), os.path.join(sortie, nom + ".png"))
    return v


def _planche(v, taille, chemin, cols=8):
    lx, lz = taille
    lig = int(np.ceil(len(v) / cols))
    p = np.zeros((lig * lz, cols * lx), F)
    for i, im in enumerate(v):
        im = ndimage.zoom(im, (lz / im.shape[0], lx / im.shape[1]), order=3)
        # Marge nulle : deux images voisines ne débordent pas l'une sur l'autre quand on s'éloigne.
        bx = np.clip(np.minimum(np.arange(lx), np.arange(lx)[::-1]) / 10.0, 0, 1)
        bz = np.clip(np.arange(lz) / 14.0, 0, 1)
        l, c = divmod(i, cols)
        p[l * lz:(l + 1) * lz, c * lx:(c + 1) * lx] = im * bx[None, :] * bz[:, None]
    Image.fromarray((np.clip(p, 0, 1) * 255 + 0.5).astype(np.uint8)).save(chemin)
    print("  ", os.path.basename(chemin), p.shape)


def bouffee(nom, sortie, graine, grille=(112, 112, 112), images=64):
    """Une bouffée de fumée : elle monte sur place (la hauteur est donnée par le jeu), gonfle et se déchire."""
    n = grille[0]
    f = Fluide(*grille, graine)
    f.sol[:] = 1
    g = np.stack(np.meshgrid(*[np.linspace(-1, 1, n)] * 3, indexing="ij")).astype(F)
    r = np.sqrt((g ** 2).sum(0)) + 0.10 * _bruit(f.r, grille, 22) + 0.05 * _bruit(f.r, grille, 9)
    d = _lisse(0.34, 0.12, r)
    ch = d.copy()
    dt = 1 / 60
    cotes = []
    for im in range(images):
        for _ in range(2):
            f.w += ch * 110 * dt
            f.agiter(d, 95 * dt)
            f.w -= (f.w * d).sum() / (d.sum() + 1e-6)             # la bouffée reste au centre de l'image
            f.pas(dt, 14.0)
            f.projeter()
            d = f.transporter(d, dt)
            ch = f.transporter(ch, dt) * (1 - 1.1 * dt)
        # Gonflement : la fumée se dilue en s'étalant.
        e = 1 + 0.010
        d = ndimage.affine_transform(d, [1 / e] * 3, offset=[(n - 1) / 2 * (1 - 1 / e)] * 3, order=1)
        bord = _lisse(1.0, 0.70, np.sqrt((g ** 2).sum(0)))
        dv = d * bord
        cotes.append(_eclairer(dv, 0.16))
    c = np.stack(cotes)                                            # images, z, x, 7 valeurs
    lz = 128
    cols = 8
    a = np.zeros((8 * lz, 8 * lz, 4), F)
    b = np.zeros((8 * lz, 8 * lz, 4), F)
    for i in range(images):
        im = np.stack([ndimage.zoom(c[i, :, :, k], lz / n, order=1) for k in range(7)], -1)
        l, k = divmod(i, cols)
        z = (slice(l * lz, (l + 1) * lz), slice(k * lz, (k + 1) * lz))
        a[z] = im[:, :, (0, 1, 2, 6)]
        b[z] = im[:, :, (3, 4, 5, 6)]
    for t, s in ((a, "_a"), (b, "_b")):
        Image.fromarray((np.clip(t, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(sortie, nom + s + ".png"))
    print("  ", nom, a.shape)


def _eclairer(d, k):
    """Vue de face (axe y) : opacité et lumière reçue de la droite, du haut, de l'avant, de la gauche, du bas, de l'arrière."""
    tau = {}
    c = np.cumsum(d, 0)
    tau["g"], tau["d"] = c, c[-1:] - c + d
    c = np.cumsum(d, 2)
    tau["b"], tau["h"] = c, c[:, :, -1:] - c + d
    c = np.cumsum(d, 1)
    tau["v"], tau["r"] = c, c[:, -1:] - c + d
    alpha = 1 - np.exp(-d * k * 2.2)
    trans = np.exp(-(tau["v"] - d) * k * 2.2)                      # ce que l'œil voit encore à cette profondeur
    poids = alpha * trans
    op = poids.sum(1)
    im = [ (poids * np.exp(-tau[x] * k * 0.85)).sum(1) / (op + 1e-4) for x in ("d", "h", "v", "g", "b", "r") ]
    return np.stack([x.T[::-1] for x in im] + [op.T[::-1]], -1)


if __name__ == "__main__":
    a = sys.argv[1:]
    sortie = a[a.index("--sortie") + 1] if "--sortie" in a else "assets_blender/realiste/effets"
    os.makedirs(sortie, exist_ok=True)
    quoi = [x for x in a if x in ("flamme", "brasier", "fumee")] or ["flamme", "brasier", "fumee"]
    for q in quoi:
        t0 = time.time()
        if q == "flamme":
            flammes("flamme", sortie, 11, [(0.0, 0.0, 0.17, 1.0), (0.18, 0.05, 0.12, 0.85), (-0.17, 0.09, 0.13, 0.9),
                                           (0.03, -0.18, 0.12, 0.8), (-0.11, -0.14, 0.10, 0.75)], 0.60, 15.0)
        elif q == "brasier":
            flammes("brasier", sortie, 23, [(0.0, 0.0, 0.20, 1.0), (0.24, 0.08, 0.13, 0.95), (-0.22, 0.12, 0.14, 0.95),
                                            (0.06, -0.25, 0.13, 0.9), (-0.16, -0.19, 0.12, 0.9), (0.02, 0.27, 0.12, 0.9)],
                    0.80, 19.0, (128, 128, 208))
        else:
            bouffee("fumee", sortie, 5)
        print(q, "%.0f s" % (time.time() - t0), flush=True)
