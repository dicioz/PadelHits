// Verifica delle regole del punteggio, senza Xcode:
//   swiftc Punteggio.swift PadelHits/Film.swift PadelHits/Card.swift PadelHits/Racconto.swift Test/main.swift -o /tmp/test_punteggio && /tmp/test_punteggio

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

// Film della partita
let csv = "timestamp,ax,ay,az,gx,gy,gz\nregole,puntoDeOro,6,tieBreak,3,normale\n100.0,0,0,0,0,0,0\npunto,110,0\npunto,120,1\nannulla,121\nbpm,122,130\npunto,130,0\n"
verifica(Film.orariPunti(csv: csv) == [10, 30], "orari dei punti")

// Set vinto 6-0 (un punto ogni 10 secondi), poi 6-4 per loro
var puntiFilm: [Bool] = Array(repeating: true, count: 24)
for _ in 0..<4 { puntiFilm += Array(repeating: true, count: 4) + Array(repeating: false, count: 4) }
puntiFilm += Array(repeating: false, count: 8)
let orari = puntiFilm.indices.map { Double($0 + 1) * 10 }
let battiti = (0..<70).map { Film.Battito(secondi: Double($0) * 10, bpm: $0 == 33 ? 170 : 120) }
let film = Film(durata: 700, battito: battiti, partita: (regole(), puntiFilm), secondi: orari)
verifica(film.game.count == 16 && film.setFiniti.count == 2, "game e set del film")
verifica(film.risultato == "6-0  4-6" && film.vincitore == nil, "risultato del film")
verifica(film.momenti.first?.secondi == 0 && film.momenti.last?.secondi == 700, "inizio e fine")
verifica(film.momenti.contains { $0.frase == "Primo set vostro, 6-0." }, "frase del set")
verifica(film.momenti.contains { $0.frase.contains("170") }, "battito massimo")
verifica(film.momenti.count <= Film.massimoMomenti, "non troppi momenti")
verifica(zip(film.momenti, film.momenti.dropFirst()).allSatisfy { $0.secondi < $1.secondi }, "momenti in ordine")
verifica(film.bpm(a: 335) == 170 && film.bpm(a: 340) == 120, "battito in un istante")
verifica(film.punteggio(a: 45)?.game == [1, 0], "punteggio in un istante")

let senzaOrari = Film(durata: 700, battito: battiti, partita: (regole(), puntiFilm), secondi: [])
verifica(senzaOrari.punteggio(a: 100) == nil && senzaOrari.momenti.count == 3, "senza orari resta il battito")
let soloPunti = Film(durata: 700, battito: [], partita: (regole(), puntiFilm), secondi: orari)
verifica(soloPunti.bpm(a: 100) == nil && soloPunti.massimo == nil, "senza battito")

// Card da condividere
let card = Card(durata: 700, battitoMassimo: 170, film: film, punti: puntiFilm)
verifica(card.titolo == "Partita di padel" && !card.vinta && card.risultato == "6-0  4-6", "card a partita non decisa")
verifica(card.datoForte == "Da 0-0 a 6-0: sei game di fila", "card: serie di game")
verifica(card.percentualePunti == Int((Double(puntiFilm.filter { $0 }.count) / Double(puntiFilm.count) * 100).rounded()), "card: punti vinti")

// Sotto 0-3, poi sei game di fila e partita in un set
var puntiRimonta = Array(repeating: false, count: 12)
puntiRimonta += Array(repeating: true, count: 24)
let filmRimonta = Film(durata: 700, battito: [], partita: (regole { $0.numeroSet = 1 }, puntiRimonta),
                       secondi: puntiRimonta.indices.map { Double($0 + 1) * 10 })
let cardRimonta = Card(durata: 700, battitoMassimo: nil, film: filmRimonta, punti: puntiRimonta)
verifica(cardRimonta.vinta && cardRimonta.titolo == "Partita vinta", "card vinta")
verifica(cardRimonta.datoForte == "Da 0-3 a 6-3: il set è nostro", "card: rimonta")

let cardSenzaPunteggio = Card(durata: 3450, battitoMassimo: 155, film: senzaOrari, punti: [])
verifica(cardSenzaPunteggio.risultato == "58 minuti" && cardSenzaPunteggio.percentualePunti == nil, "card senza punteggio")
verifica(cardSenzaPunteggio.datoForte == "Il cuore fino a 155 bpm", "card: battito")
verifica(Card(durata: 40, battitoMassimo: nil, film: senzaOrari, punti: []).datoForte == nil, "card senza niente")

// La frase del diario: un set è fatto di 6 game da 4 punti
func unSet(_ nostro: Bool) -> [Bool] { Array(repeating: nostro, count: 24) }
func frase(_ punti: [Bool]) -> String {
    Racconto.frase(punteggio: Punteggio(regole: regole(), punti: punti), secondi: 3600, battitoMedio: 130, battitoMassimo: 170)
}
verifica(frase(unSet(false) + unSet(true) + unSet(true)) == "Sotto di un set, l'hai ribaltata.", "racconto: rimonta")
verifica(frase(unSet(true) + unSet(true)) == "Vinta senza lasciare un set.", "racconto: netta")
verifica(frase(unSet(false) + unSet(false)) == "Giornata loro.", "racconto: persa netta")
verifica(frase(unSet(true)) == "Partita rimasta aperta.", "racconto: aperta")
// Senza nemmeno un game non c'è un risultato: si racconta il resto
verifica(frase([true]) == "Cuore fino a 170: partita tirata.", "racconto: nessun game")
verifica(Racconto.frase(punteggio: nil, secondi: 5280, battitoMedio: 138, battitoMassimo: 150)
         == "1h 28m in campo, 138 bpm di media.", "racconto: battito medio")
verifica(Racconto.frase(punteggio: nil, secondi: 33, battitoMedio: nil, battitoMassimo: nil)
         == "33 secondi in campo.", "racconto: solo durata")

print(errori == 0 ? "Tutto a posto" : "\(errori) errori")
exit(errori == 0 ? 0 : 1)
