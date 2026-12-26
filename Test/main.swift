// Verifica delle regole del punteggio, senza Xcode:
//   swiftc Punteggio.swift Test/main.swift -o /tmp/test_punteggio && /tmp/test_punteggio

import Foundation

var errori = 0
func verifica(_ condizione: Bool, _ nome: String) {
    if !condizione { errori += 1; print("FALLITO: \(nome)") }
}

func regole(_ modifica: (inout RegolePartita) -> Void = { _ in }) -> RegolePartita {
    var r = RegolePartita()
    modifica(&r)
    return r
}

func game(_ p: inout Punteggio, _ nostro: Bool, _ quanti: Int = 1) {
    for _ in 0..<quanti * 4 { p.segna(nostro: nostro) }
}

// Porta il set sul 6-6 partendo da zero
func pari(_ p: inout Punteggio, _ n: Int = 6) {
    for _ in 0..<n { game(&p, true); game(&p, false) }
}

var p = Punteggio(regole: regole(), punti: [true, true, false])
verifica(p.etichetta(0) == "30" && p.etichetta(1) == "15", "30-15")

p = Punteggio(regole: regole(), punti: [true, false, true, false, true, false])
verifica(p.avviso == "Punto de oro", "avviso punto de oro")
p.segna(nostro: false)
verifica(p.game == [0, 1], "punto de oro chiude il game")

let pariA3 = [true, false, true, false, true, false]
p = Punteggio(regole: regole { $0.parita = .vantaggi }, punti: pariA3 + [true])
verifica(p.etichetta(0) == "V" && p.etichetta(1) == "40", "vantaggio")
p.segna(nostro: false)
verifica(p.etichetta(0) == "40" && p.etichetta(1) == "40" && p.game == [0, 0], "ritorno in parità")
p.segna(nostro: true); p.segna(nostro: true)
verifica(p.game == [1, 0], "game ai vantaggi")

p = Punteggio(regole: regole { $0.parita = .starPoint }, punti: pariA3 + [true, false, true, false])
verifica(p.avviso == "Star point" && p.game == [0, 0], "star point alla terza parità")
p.segna(nostro: false)
verifica(p.game == [0, 1], "star point chiude il game")

p = Punteggio(regole: regole())
game(&p, true, 5); game(&p, false, 5); game(&p, true)
verifica(p.game == [6, 5] && p.setChiusi.isEmpty, "6-5 non basta")
game(&p, true)
verifica(p.setChiusi == [[7, 5]], "7-5")

p = Punteggio(regole: regole())
pari(&p)
verifica(p.inTieBreak, "tie-break sul 6-6")
for _ in 0..<6 { p.segna(nostro: true); p.segna(nostro: false) }
p.segna(nostro: true)
verifica(p.inTieBreak && p.etichetta(0) == "7", "7-6 nel tie-break non basta")
p.segna(nostro: true)
verifica(p.setChiusi == [[7, 6]] && !p.inTieBreak, "tie-break vinto")

p = Punteggio(regole: regole { $0.fineSet = .primoArriva })
game(&p, true, 5); game(&p, false, 5); game(&p, false)
verifica(p.setChiusi == [[5, 6]], "primo a 6")

p = Punteggio(regole: regole { $0.fineSet = .oltranza })
pari(&p)
verifica(!p.inTieBreak, "oltranza senza tie-break")
game(&p, true, 2)
verifica(p.setChiusi == [[8, 6]], "8-6")

p = Punteggio(regole: regole { $0.gamePerSet = 4; $0.numeroSet = 1 })
pari(&p, 4)
verifica(p.inTieBreak, "tie-break sul 4-4")

p = Punteggio(regole: regole())
game(&p, true, 12)
verifica(p.vincitore == 0 && p.risultato == "6-0  6-0", "due set vinti")
p.segna(nostro: false)
verifica(p.punti == [0, 0], "a partita finita non si segna")

// Dopo il 2-0 si può continuare con il terzo set
p = Punteggio(regole: regole { $0.setDecisivo = .superTieBreak10 })
game(&p, true, 12)
verifica(p.proponeDiContinuare && p.finita, "proposta sul 2-0")
p.continuaAContare()
verifica(!p.proponeDiContinuare && !p.finita && !p.inTieBreak, "terzo set normale")
game(&p, false, 6)
verifica(p.finita && !p.proponeDiContinuare && p.vincitore == 0 && p.risultato == "6-0  6-0  0-6", "dopo il terzo set non si propone")

// Rileggendo i punti si ottiene lo stesso risultato
p = Punteggio(regole: regole(), punti: Array(repeating: true, count: 48) + Array(repeating: false, count: 8))
verifica(p.vincitore == 0 && p.risultato == "6-0  6-0  0-2", "punti dopo il 2-0 riletti")

p = Punteggio(regole: regole())
game(&p, true, 6); game(&p, false, 6); game(&p, true, 6)
verifica(p.finita && !p.proponeDiContinuare, "nessuna proposta sul 2-1")

p = Punteggio(regole: regole { $0.numeroSet = 1 })
game(&p, true, 6)
verifica(p.finita && !p.proponeDiContinuare, "nessuna proposta con un set")

p = Punteggio(regole: regole { $0.setDecisivo = .superTieBreak10 })
game(&p, true, 6); game(&p, false, 6)
verifica(p.inTieBreak && p.avviso == "Super tie-break", "super tie-break sul 1-1")
for _ in 0..<8 { p.segna(nostro: false) }
verifica(p.risultato == "6-0  0-6  0-8", "super tie-break in corso")
for _ in 0..<2 { p.segna(nostro: false) }
verifica(p.vincitore == 1 && p.risultato == "6-0  0-6  0-10", "super tie-break perso")

p = Punteggio(regole: regole { $0.numeroSet = 0 })
game(&p, true, 30)
verifica(p.vincitore == nil && p.setChiusi.count == 5, "set senza limite")

let r = regole { $0.parita = .starPoint; $0.numeroSet = 5 }
verifica(RegolePartita(colonne: r.rigaCSV.split(separator: ",")) == r, "riga CSV")
verifica(RegolePartita.leggi(r.dati) == r, "JSON")

print(errori == 0 ? "Tutto a posto" : "\(errori) errori")
exit(errori == 0 ? 0 : 1)
