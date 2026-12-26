//
//  Card.swift
//  PadelHits
//
//  Cosa scrivere sulla card da condividere. Solo calcoli, senza interfaccia (Test/main.swift).
//  I colpi non compaiono: il modello non è ancora abbastanza preciso per vantarli.
//

import Foundation

nonisolated struct Card: Sendable, Equatable {
    var titolo: String
    var risultato: String   // il numero grande: il risultato, o la durata se non c'è
    var vinta = false
    var percentualePunti: Int?  // accende i fori della racchetta; nil senza punteggio
    var datoForte: String?

    init(durata: Double, battitoMassimo: Int?, film: Film, punti: [Bool]) {
        if let risultato = film.risultato, !risultato.isEmpty {
            vinta = film.vincitore == 0
            titolo = vinta ? "Partita vinta" : "Partita di padel"
            self.risultato = risultato
            let nostri = punti.filter { $0 }.count
            percentualePunti = punti.isEmpty ? nil : Int((Double(nostri) / Double(punti.count) * 100).rounded())
            datoForte = Self.rimonta(film) ?? Self.serie(film) ?? Self.puntiDeOro(film)
                ?? Self.cuore(battitoMassimo) ?? Self.inCampo(durata)
        } else {
            titolo = "Partita di padel"
            risultato = Self.minuti(durata)
            datoForte = Self.cuore(battitoMassimo)
        }
    }

    // Un set vinto dopo essere stati sotto di almeno tre game
    private static func rimonta(_ film: Film) -> String? {
        var peggiore: [Int]?
        var migliore: (passivo: Int, frase: String)?
        var set = 0
        for g in film.game {
            if g.set != set { set = g.set; peggiore = nil }
            let passivo = g.dopo[1] - g.dopo[0]
            if passivo >= 3, passivo > peggiore.map({ $0[1] - $0[0] }) ?? 0 { peggiore = g.dopo }
            if let era = peggiore, film.setFiniti.contains(g.secondi), g.vincitore == 0,
               era[1] - era[0] > migliore?.passivo ?? 0 {
                migliore = (era[1] - era[0], "Da \(era[0])-\(era[1]) a \(g.dopo[0])-\(g.dopo[1]): il set è nostro")
            }
        }
        return migliore?.frase
    }

    // La serie più lunga di game vinti nello stesso set, da tre in su
    private static func serie(_ film: Film) -> String? {
        var inizio = [0, 0]
        var quanti = 0
        var set = 0
        var migliore: (quanti: Int, frase: String)?
        for g in film.game {
            if g.set != set { set = g.set; quanti = 0 }
            guard g.vincitore == 0 else { quanti = 0; continue }
            if quanti == 0 { inizio = g.prima }
            quanti += 1
            if quanti >= 3, quanti >= migliore?.quanti ?? 0 {
                let parola = ["tre", "quattro", "cinque", "sei", "sette"]
                let numero = quanti - 3 < parola.count ? parola[quanti - 3] : "\(quanti)"
                migliore = (quanti, "Da \(inizio[0])-\(inizio[1]) a \(g.dopo[0])-\(g.dopo[1]): \(numero) game di fila")
            }
        }
        return migliore?.frase
    }

    private static func puntiDeOro(_ film: Film) -> String? {
        let (vinti, giocati) = film.puntiDeOro
        return giocati >= 3 && vinti * 2 > giocati ? "Punti de oro: \(vinti) vinti su \(giocati)" : nil
    }

    private static func cuore(_ massimo: Int?) -> String? {
        massimo.map { "Il cuore fino a \($0) bpm" }
    }

    private static func inCampo(_ durata: Double) -> String {
        "\(minuti(durata)) in campo"
    }

    private static func minuti(_ durata: Double) -> String {
        let minuti = max(1, Int((durata / 60).rounded()))
        return minuti == 1 ? "1 minuto" : "\(minuti) minuti"
    }
}
