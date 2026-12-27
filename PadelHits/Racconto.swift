//
//  Racconto.swift
//  PadelHits
//
//  La frase che racconta una partita. Solo calcoli, senza interfaccia (Test/main.swift).
//  I colpi non compaiono: il modello non è ancora abbastanza preciso per raccontarli.
//

import Foundation

nonisolated enum Racconto {
    static func frase(punteggio: Punteggio?, secondi: Double, battitoMedio: Int?, battitoMassimo: Int?) -> String {
        if let punteggio, !punteggio.risultato.isEmpty {
            return daPunteggio(punteggio)
        }
        if let massimo = battitoMassimo, massimo >= 160 {
            return "Cuore fino a \(massimo): partita tirata."
        }
        if let medio = battitoMedio {
            return "\(tempo(secondi)) in campo, \(medio) bpm di media."
        }
        return "\(tempo(secondi)) in campo."
    }

    private static func daPunteggio(_ punteggio: Punteggio) -> String {
        guard let vincitore = punteggio.vincitore else { return "Partita rimasta aperta." }
        // Ogni set è [nostri game, loro game]
        let set = punteggio.setChiusi
        let nostri = set.filter { $0[0] > $0[1] }.count
        let loro = set.count - nostri

        if vincitore == 0 {
            if let primo = set.first, primo[0] < primo[1] { return "Sotto di un set, l'hai ribaltata." }
            if set.count > 1, loro == 0 { return "Vinta senza lasciare un set." }
            if loro > 0 { return "Vinta al set decisivo." }
            return "Partita vostra."
        }
        if let ultimo = set.last, abs(ultimo[0] - ultimo[1]) <= 2 { return "Persa di un soffio." }
        if nostri == 0 { return "Giornata loro." }
        return "Persa, ma lottando."
    }

    private static func tempo(_ secondi: Double) -> String {
        let totale = Int(secondi)
        if totale >= 3600 { return "\(totale / 3600)h \(totale % 3600 / 60)m" }
        if totale >= 60 { return "\(totale / 60) min" }
        return "\(totale) secondi"
    }
}
