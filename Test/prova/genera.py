#!/usr/bin/env python3
"""Partita di padel finta: CSV nello stesso formato del Watch.

Le forme dei colpi sono inventate (non ci sono registrazioni vere di dritti e rovesci):
servono a vedere come reagisce il modello, non a misurarne la precisione.

Uso: python3 genera.py cartella [minuti]
Crea cartella/padel_prova.csv e cartella/verita.csv (cosa succede in ogni istante).
"""
import math
import random
import sys

HZ = 50
INIZIO = 1_798_000_000.0

# (accelerazione in g, rotazione in rad/s) di picco
COLPI = {"volee": (1.3, 6), "normale": (2.8, 12), "forte": (5.0, 20)}


class Partita:
    def __init__(self, seme=1):
        self.caso = random.Random(seme)
        self.righe = []      # righe del CSV
        self.verita = []     # (inizio, fine, cosa)
        self.n = 0           # campioni scritti
        self.ultimo_bpm = -5.0
        self.bpm = 95.0
        self.sforzo = 100.0

    @property
    def secondi(self):
        return self.n / HZ

    def campione(self, a, g):
        t = INIZIO + self.secondi
        self.righe.append("%.3f,%s" % (t, ",".join("%.5f" % v for v in (*a, *g))))
        if self.secondi - self.ultimo_bpm >= 5:
            self.ultimo_bpm = self.secondi
            self.bpm += (self.sforzo - self.bpm) * 0.12 + self.caso.gauss(0, 1.2)
            self.righe.append("bpm,%.3f,%d" % (t, round(self.bpm)))
        self.n += 1

    def rumore(self, sa, sg):
        return ([self.caso.gauss(0, sa) for _ in range(3)],
                [self.caso.gauss(0, sg) for _ in range(3)])

    def scena(self, cosa, durata):
        inizio = self.secondi
        fase = self.caso.random() * 6.28
        for i in range(int(durata * HZ)):
            t = i / HZ
            if cosa == "fermo":
                a, g = self.rumore(0.006, 0.08)
            elif cosa == "braccio":          # sistemarsi, asciugarsi, bere
                a, g = self.rumore(0.02, 0.15)
                for k in range(3):
                    g[k] += 0.9 * math.sin(2 * math.pi * (0.4 + 0.2 * k) * t + fase + k)
                    a[k] += 0.08 * math.sin(2 * math.pi * (0.5 + 0.2 * k) * t + fase)
            elif cosa in ("camminata", "corsa"):
                f, amp = (1.8, 0.25) if cosa == "camminata" else (2.7, 0.9)
                a, g = self.rumore(0.03, 0.2)
                onda = math.sin(2 * math.pi * f * t + fase)
                a[1] += amp * onda
                a[2] += 0.5 * amp * math.sin(4 * math.pi * f * t + fase)
                g[0] += 4 * amp * onda
            elif cosa == "palleggio":        # far rimbalzare la palla prima del servizio
                a, g = self.rumore(0.02, 0.2)
                colpetto = max(0.0, math.sin(2 * math.pi * 1.6 * t)) ** 8
                a[2] += 0.7 * colpetto
                g[1] += 3 * colpetto
            self.campione(a, g)
        self.verita.append((inizio, self.secondi, cosa))

    def colpo(self, lato, tipo):
        """Caricamento, impatto e accompagnamento in poco più di un secondo."""
        picco_a, picco_g = COLPI[tipo]
        forza = self.caso.uniform(0.8, 1.2)
        verso = 1 if lato == "dritto" else -1
        inizio = self.secondi
        for i in range(int(1.2 * HZ)):
            t = i / HZ - 0.6                 # 0 = impatto
            swing = math.exp(-(t / 0.11) ** 2)
            carico = math.exp(-((t + 0.3) / 0.13) ** 2)
            urto = math.exp(-(t / 0.025) ** 2)
            a, g = self.rumore(0.05, 0.3)
            a[0] += forza * picco_a * verso * (swing - 0.35 * carico)
            a[1] += forza * picco_a * 0.5 * swing
            a[2] += forza * picco_a * (0.3 * swing + 0.6 * urto)
            g[0] += forza * picco_g * 0.5 * verso * (swing - 0.4 * carico)
            g[1] += forza * picco_g * 0.3 * swing
            g[2] += forza * picco_g * verso * (swing - 0.3 * carico)
            self.campione(a, g)
        self.verita.append((inizio, self.secondi, lato))

    def punto(self, nostro):
        self.righe.append("punto,%.3f,%d" % (INIZIO + self.secondi, 0 if nostro else 1))

    def scambio(self):
        """Un punto: servizio, colpi, poi la pausa fino al punto dopo."""
        self.sforzo = self.caso.uniform(145, 172)
        self.scena("palleggio", self.caso.uniform(1.5, 3))
        for _ in range(self.caso.randint(1, 7)):
            self.colpo(self.caso.choice(["dritto", "rovescio"]),
                       self.caso.choice(["volee", "normale", "normale", "forte"]))
            self.scena(self.caso.choice(["corsa", "camminata", "braccio"]), self.caso.uniform(0.8, 2.5))
        self.sforzo = 115


def partita(minuti=90, seme=1):
    p = Partita(seme)
    p.righe.append("regole,puntoDeOro,6,tieBreak,3,normale")
    p.scena("fermo", 30)
    game = [0, 0]
    set_vinti = [0, 0]
    punti = [0, 0]
    # Si gioca finché una coppia vince due set o finisce il tempo
    while p.secondi < minuti * 60 and max(set_vinti) < 2:
        p.scambio()
        chi = 0 if p.caso.random() < 0.54 else 1
        p.punto(chi == 0)
        punti[chi] += 1
        p.scena("camminata", p.caso.uniform(4, 9))
        p.scena("fermo", p.caso.uniform(2, 8))
        if punti[chi] == 4 or (game == [6, 6] and punti[chi] >= 7 and punti[chi] - punti[1 - chi] >= 2):
            if game == [6, 6] and punti[chi] < 7:
                continue
            punti = [0, 0]
            game[chi] += 1
            if game == [7, 6] or game == [6, 7] or (game[chi] >= 6 and game[chi] - game[1 - chi] >= 2):
                set_vinti[chi] += 1
                game = [0, 0]
                p.scena("braccio", 60)
                p.scena("fermo", 30)
            elif sum(game) % 2 == 1:
                p.scena("braccio", 45)       # cambio campo
    p.scena("fermo", 20)
    return p


def scrivi(p, cartella):
    with open(cartella + "/padel_prova.csv", "w") as f:
        f.write("timestamp,ax,ay,az,gx,gy,gz\n" + "\n".join(p.righe) + "\n")
    with open(cartella + "/verita.csv", "w") as f:
        f.write("inizio,fine,cosa\n" + "".join("%.2f,%.2f,%s\n" % v for v in p.verita))


if __name__ == "__main__":
    minuti = float(sys.argv[2]) if len(sys.argv) > 2 else 90
    p = partita(minuti)
    scrivi(p, sys.argv[1])
    print("%.0f minuti, %d campioni, %d colpi veri" % (
        p.secondi / 60, p.n, sum(c in ("dritto", "rovescio") for _, _, c in p.verita)))
