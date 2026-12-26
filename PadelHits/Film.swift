//
//  Film.swift
//  PadelHits
//
//  Il film della partita: punteggio, battito e momenti chiave in ordine di tempo.
//  Solo calcoli, senza interfaccia, così si verifica anche senza Xcode (Test/main.swift).
//

import Foundation

nonisolated struct Film: Sendable {
    struct Battito: Sendable, Equatable {
        var secondi: Double
        var bpm: Int
    }

    // Il punteggio subito dopo un punto
    struct Passo: Sendable {
        var secondi: Double
        var punteggio: Punteggio
    }

    // Un game (o il tie-break) concluso; squadra 0 = noi, 1 = loro
    struct Game: Sendable {
        var secondi: Double
        var vincitore: Int
        var set: Int
        var prima: [Int]
        var dopo: [Int]
    }

    struct Momento: Sendable, Equatable {
        var secondi: Double
        var frase: String
        var priorita: Int // più è bassa, più conta
    }

    let durata: Double
    let regole: RegolePartita?
    private(set) var battito: [Battito] = []
    private(set) var passi: [Passo] = []
    private(set) var game: [Game] = []
    private(set) var setFiniti: [Double] = [] // quando si è chiuso ogni set
    private(set) var momenti: [Momento] = []
    private(set) var puntiDeOro = (vinti: 0, giocati: 0)

    static let massimoMomenti = 9

    // secondi ha un valore per ogni punto; se non corrispondono il film va senza punteggio
    init(durata: Double, battito: [Battito], partita: (regole: RegolePartita, punti: [Bool])?, secondi: [Double]) {
        self.durata = max(durata, secondi.last ?? 0, battito.last?.secondi ?? 0, 1)
        self.battito = battito.sorted { $0.secondi < $1.secondi }
        let conPunti = partita.flatMap { !$0.punti.isEmpty && $0.punti.count == secondi.count ? $0 : nil }
        regole = conPunti?.regole
        if let conPunti { ripercorri(conPunti.regole, conPunti.punti, secondi) }
        momenti = scegli(candidati())
    }

    var massimo: Int? { battito.map(\.bpm).max() }
    var vincitore: Int? { passi.last?.punteggio.vincitore }
    var risultato: String? { passi.last?.punteggio.risultato }

    // L'ultimo valore letto fino a quel momento (il primo, se non è ancora arrivato niente)
    func bpm(a secondi: Double) -> Int? {
        var basso = 0, alto = battito.count
        while basso < alto {
            let medio = (basso + alto) / 2
            if battito[medio].secondi <= secondi { basso = medio + 1 } else { alto = medio }
        }
        return basso > 0 ? battito[basso - 1].bpm : battito.first?.bpm
    }

    func punteggio(a secondi: Double) -> Punteggio? {
        guard let regole else { return nil }
        return passi.last { $0.secondi <= secondi }?.punteggio ?? Punteggio(regole: regole)
    }

    // Secondi di ogni punto rimasto valido, contati dal primo campione dei sensori
    static func orariPunti(csv: String) -> [Double] {
        var primo: Double?
        var orari: [Double] = []
        for riga in csv.split(whereSeparator: \.isNewline).dropFirst() {
            let colonne = riga.split(separator: ",")
            if colonne.first == "punto" {
                if colonne.count == 3 { orari.append(Double(colonne[1]) ?? 0) }
            } else if colonne.first == "annulla" {
                _ = orari.popLast()
            } else if primo == nil, colonne.count >= 7 {
                primo = Double(colonne[0])
            }
        }
        guard let primo else { return [] }
        return orari.map { max(0, $0 - primo) }
    }

    private mutating func ripercorri(_ regole: RegolePartita, _ punti: [Bool], _ secondi: [Double]) {
        var corrente = Punteggio(regole: regole)
        for (nostro, istante) in zip(punti, secondi) {
            if corrente.proponeDiContinuare { corrente.continuaAContare() }
            let prima = corrente
            corrente.segna(nostro: nostro)
            let squadra = nostro ? 0 : 1
            if regole.parita == .puntoDeOro, !prima.inTieBreak, prima.punti == [3, 3] {
                puntiDeOro.giocati += 1
                if nostro { puntiDeOro.vinti += 1 }
            }
            passi.append(Passo(secondi: istante, punteggio: corrente))
            if corrente.setChiusi.count > prima.setChiusi.count {
                game.append(Game(secondi: istante, vincitore: squadra, set: prima.setChiusi.count,
                                 prima: prima.game, dopo: corrente.setChiusi[prima.setChiusi.count]))
                setFiniti.append(istante)
            } else if corrente.game != prima.game {
                game.append(Game(secondi: istante, vincitore: squadra, set: prima.setChiusi.count,
                                 prima: prima.game, dopo: corrente.game))
            }
        }
    }

    private func candidati() -> [Momento] {
        var lista: [Momento] = []
        func aggiungi(_ secondi: Double, _ priorita: Int, _ frase: String) {
            lista.append(Momento(secondi: secondi, frase: frase, priorita: priorita))
        }

        aggiungi(0, 0, bpm(a: 0).map { "Si comincia. Sei a \($0) bpm." } ?? "Si comincia.")

        var chiusura = "Fine della registrazione."
        if let risultato, !risultato.isEmpty {
            switch vincitore {
            case 0: chiusura = "Partita vostra: \(risultato)."
            case 1: chiusura = "Partita a loro: \(risultato)."
            default: chiusura = "Finisce qui: \(risultato)."
            }
        }
        aggiungi(durata, 0, chiusura)

        if let massimo, let picco = battito.first(where: { $0.bpm == massimo }) {
            aggiungi(picco.secondi, 2, "Il battito più alto della partita: \(massimo).")
        }

        guard let regole else { return lista }

        if let decisa = passi.first(where: { $0.punteggio.vincitore != nil }), let chi = decisa.punteggio.vincitore {
            aggiungi(decisa.secondi, 1, chi == 0 ? "La partita è vostra." : "La partita va a loro.")
        }

        var serie = (squadra: -1, quanti: 0)
        var sotto = [0, 0] // il passivo più pesante di ogni squadra nel set in corso
        var peggiore = [[0, 0], [0, 0]]
        for g in game {
            let chiudeSet = setFiniti.contains(g.secondi)
            serie = g.vincitore == serie.squadra ? (g.vincitore, serie.quanti + 1) : (g.vincitore, 1)

            if chiudeSet {
                let nome = Self.ordinale(g.set)
                let punti = "\(g.dopo[0])-\(g.dopo[1])"
                if sotto[g.vincitore] >= 3 {
                    let era = "\(peggiore[g.vincitore][0])-\(peggiore[g.vincitore][1])"
                    aggiungi(g.secondi, 2, g.vincitore == 0
                        ? "Rimonta: da \(era), il set è vostro \(punti)."
                        : "Rimontano loro: da \(era) a \(punti).")
                } else {
                    aggiungi(g.secondi, 2, g.vincitore == 0 ? "\(nome) set vostro, \(punti)." : "\(nome) set a loro, \(punti).")
                }
                sotto = [0, 0]
                serie = (-1, 0)
                continue
            }

            for squadra in 0..<2 where g.dopo[1 - squadra] - g.dopo[squadra] > sotto[squadra] {
                sotto[squadra] = g.dopo[1 - squadra] - g.dopo[squadra]
                peggiore[squadra] = g.dopo
            }

            let n = regole.gamePerSet
            if g.prima == [n - 1, n - 1] {
                let inizio = "Sul \(n - 1)-\(n - 1)"
                if let valore = bpm(a: g.secondi) {
                    aggiungi(g.secondi, 3, g.vincitore == 0
                        ? "\(inizio) eri a \(valore) bpm e hai vinto il game."
                        : "\(inizio) eri a \(valore) bpm e il game è andato a loro.")
                } else {
                    aggiungi(g.secondi, 3, g.vincitore == 0 ? "\(inizio) hai vinto il game." : "\(inizio) il game va a loro.")
                }
            }
            if regole.fineSet == .tieBreak, g.dopo == [n, n] {
                aggiungi(g.secondi, 3, "\(n)-\(n): si va al tie-break.")
            }
            if serie.quanti == 3 {
                let punti = "\(g.dopo[0])-\(g.dopo[1])"
                aggiungi(g.secondi, 4, g.vincitore == 0 ? "Tre game di fila: \(punti)." : "Loro, tre game di fila: \(punti).")
            }
        }
        return lista
    }

    // I più importanti, uno solo per istante, in ordine di tempo
    private func scegli(_ candidati: [Momento]) -> [Momento] {
        var scelti: [Momento] = []
        let perImportanza = candidati.enumerated().sorted {
            ($0.element.priorita, $0.offset) < ($1.element.priorita, $1.offset)
        }
        for momento in perImportanza.map(\.element) where scelti.count < Self.massimoMomenti {
            if scelti.allSatisfy({ abs($0.secondi - momento.secondi) > 1 }) { scelti.append(momento) }
        }
        return scelti.sorted { $0.secondi < $1.secondi }
    }

    static func ordinale(_ indice: Int) -> String {
        let nomi = ["Primo", "Secondo", "Terzo", "Quarto", "Quinto"]
        return indice < nomi.count ? nomi[indice] : "Altro"
    }
}
