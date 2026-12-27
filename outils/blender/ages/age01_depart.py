# Âge I, le premier jour : la charrette à bras qui apporte la grande tente. Essieu au-dessus de l'origine,
# brancards vers -Y (l'avant du jeu) ; les roues et la charge sont à part : le jeu fait tourner les unes et
# retire l'autre quand la tente est debout.

import math

import age02_village as village
import pieces as p

R = 0.44          # rayon des roues
BOUT = -2.62      # bout des brancards : qui la tire marche juste derrière cette barre


def charrette(m, d, r):
    """Un châssis de rondins liés, un plancher de claies, deux ridelles et deux longs brancards."""
    z = R
    m.barre((-0.66, 0, z), (0.66, 0, z), 0.06, "bois_brut", 7)
    for s in (-1, 1):
        m.barre((s * 0.42, 1.0, z + 0.1), (s * 0.4, -0.75, z + 0.12), 0.05, "bois_brut", 6)
        m.barre((s * 0.4, -0.7, z + 0.12), (s * 0.36, BOUT, z + 0.5), 0.045, "bois_brut", 6, 0.036)
        for y in (-0.6, 0.15, 0.9):                                   # ridelles
            m.barre((s * 0.44, y, z + 0.08), (s * 0.56, y, z + 0.52), 0.028, "bois_brut", 5)
        for h in (0.26, 0.46):
            m.barre((s * (0.44 + 0.12 * h / 0.5), -0.68, z + h), (s * (0.44 + 0.12 * h / 0.5), 0.98, z + h), 0.022, "bois_brut", 5)
        m.cylindre((s * 0.42, 0, z + 0.03), 0.085, 0.12, "corde", 7)   # l'essieu est lié au châssis
    m.barre((-0.44, BOUT + 0.05, z + 0.49), (0.44, BOUT + 0.05, z + 0.49), 0.036, "bois_taille", 6)
    for k in range(9):                                                 # plancher
        y = -0.68 + 0.205 * k
        m.barre((-0.47, y, z + 0.17), (0.47, y + r.uniform(-0.03, 0.03), z + 0.17), 0.036, "bois_brut", 5, 0.03)
    for s in (-1, 1):
        m.cylindre((s * 0.38, BOUT + 0.05, z + 0.47), 0.06, 0.09, "corde", 6)


def charge(m, d, r):
    """Ce qu'il faut pour la grande tente : ses perches, ses peaux roulées, des cordes, les pierres du foyer."""
    z = R + 0.2
    for k in range(7):                                                 # perches, elles dépassent derrière
        x = -0.34 + 0.112 * k
        m.barre((x + r.uniform(-0.02, 0.02), -0.85, z + 0.05 + 0.05 * (k % 2)), (x * 0.8, 2.75 + r.uniform(-0.3, 0.3), z + 0.16 + 0.05 * (k % 2)), 0.047, "bois_brut", 5, 0.034)
    for (y, h, q) in ((-0.42, 0.3, 0.2), (0.06, 0.32, 0.22), (0.55, 0.3, 0.2), (0.3, 0.62, 0.19), (-0.18, 0.62, 0.18)):   # peaux roulées, en travers
        m.barre((-0.5, y, z + h), (0.5, y + r.uniform(-0.05, 0.05), z + h), q, "peau", 10 if d else 6, q * 0.96)
        for x in (-0.28, 0.28):
            m.barre((x - 0.03, y, z + h), (x + 0.03, y, z + h), q * 1.05, "corde", 10 if d else 6)
    for (x, y, q) in ((-0.24, 0.93, 0.15), (0.05, 0.95, 0.17), (0.3, 0.9, 0.14)):   # pierres du foyer
        p.rocher(m, r, (x, y, z + 0.18), q, "roche")
    p.panier(m, 0.3, -0.78, 0.16, 0.26, "baie", True, z + 0.1)
    p.panier(m, -0.28, -0.8, 0.17, 0.24, None, True, z + 0.1)
    m.barre((-0.52, -0.1, z + 0.34), (-0.52, 0.35, z + 0.34), 0.1, "corde", 7)      # rouleau de corde


def roue(m, d, r):
    village.roue(m, d, r, R=R)
