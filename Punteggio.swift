//
//  Punteggio.swift
//  PadelHits
//
//  Regole e conteggio del punteggio, usati da Watch e iPhone.
//  Il punteggio si ricava sempre dall'elenco dei punti: annullare = togliere l'ultimo.
//

import Foundation

// Si scelgono sull'iPhone; il Watch le riceve e le fissa all'inizio di ogni partita
nonisolated struct RegolePartita: Codable, Equatable, Sendable {
    // Cosa succede sul 40 pari
    enum Parita: String, Codable, CaseIterable, Sendable { case puntoDeOro, vantaggi, starPoint }
    // Come si chiude un set
    enum FineSet: String, Codable, CaseIterable, Sendable { case tieBreak, primoArriva, oltranza }
    // Cosa si gioca quando i set sono pari
    enum SetDecisivo: String, Codable, CaseIterable, Sendable { case normale, tieBreak7, superTieBreak10 }

    var parita = Parita.puntoDeOro
    var gamePerSet = 6
    var fineSet = FineSet.tieBreak
    var numeroSet = 3 // al meglio di; 0 = senza limite
    var setDecisivo = SetDecisivo.normale

    static let chiave = "regole"

    // Le regole salvate, oppure quelle predefinite
    static var salvate: RegolePartita {
        UserDefaults.standard.data(forKey: chiave).flatMap(leggi) ?? RegolePartita()
    }

    static func leggi(_ dati: Data) -> RegolePartita? {
        try? JSONDecoder().decode(RegolePartita.self, from: dati)
    }

    var dati: Data { (try? JSONEncoder().encode(self)) ?? Data() }

    // Riga nel CSV della partita
    var rigaCSV: String {
        "regole,\(parita.rawValue),\(gamePerSet),\(fineSet.rawValue),\(numeroSet),\(setDecisivo.rawValue)"
    }

    init() {}

    init?(colonne: [Substring]) {
        guard colonne.count == 6, colonne[0] == "regole",
              let parita = Parita(rawValue: String(colonne[1])),
              let game = Int(colonne[2]),
              let fine = FineSet(rawValue: String(colonne[3])),
              let set = Int(colonne[4]),
              let decisivo = SetDecisivo(rawValue: String(colonne[5])) else { return nil }
        self.parita = parita
        gamePerSet = game
        fineSet = fine
        numeroSet = set
        setDecisivo = decisivo
    }

    var riassunto: String {
        let pari: String
        switch parita {
        case .puntoDeOro: pari = "Punto de oro"
        case .vantaggi: pari = "Vantaggi"
        case .starPoint: pari = "Star point"
        }
        let set = numeroSet == 0 ? "set liberi" : "\(numeroSet) set"
        return "\(pari), \(gamePerSet) game, \(set)"
    }
}

// Indice 0 = noi, 1 = loro
nonisolated struct Punteggio: Sendable {
    let regole: RegolePartita
    private(set) var punti = [0, 0] // del game o del tie-break in corso
    private(set) var game = [0, 0] // del set in corso
    private(set) var setVinti = [0, 0]
    private(set) var setChiusi: [[Int]] = []
    private(set) var vincitore: Int?
    private(set) var continua = false // si contano anche i set rimasti a partita già decisa
    private var tieBreakA: Int? // punti necessari, nil se si gioca un game normale
    private var tieBreakDecisivo = false // il tie-break vale come ultimo set

    init(regole: RegolePartita, punti: [Bool] = []) {
        self.regole = regole
        for nostro in punti {
            // Un punto dopo la fine vuol dire che si era scelto di continuare
            if proponeDiContinuare { continuaAContare() }
            segna(nostro: nostro)
        }
    }

    // Partita decisa con set ancora da giocare (es. 2-0 al meglio di 3): si chiede cosa fare
    var proponeDiContinuare: Bool {
        vincitore != nil && !continua && setChiusi.count < regole.numeroSet
    }

    // Non si segna più: partita decisa e nessuna scelta di continuare, o set finiti
    var finita: Bool {
        vincitore != nil && (!continua || setChiusi.count >= regole.numeroSet)
    }

    // Chi ha vinto resta lo stesso; i set rimasti si giocano normalmente
    mutating func continuaAContare() {
        if proponeDiContinuare { continua = true }
    }

    var inTieBreak: Bool { tieBreakA != nil }

    mutating func segna(nostro: Bool) {
        guard !finita else { return }
        let w = nostro ? 0 : 1
        let l = 1 - w
        punti[w] += 1
        let scarto = punti[w] - punti[l]

        if let traguardo = tieBreakA {
            guard punti[w] >= traguardo, scarto >= 2 else { return }
            if tieBreakDecisivo {
                game = punti // il risultato del "set" sono i punti del tie-break
            } else {
                game[w] += 1
            }
            chiudiSet(w)
            return
        }

        let vinto: Bool
        switch regole.parita {
        case .puntoDeOro: vinto = punti[w] >= 4
        case .vantaggi: vinto = punti[w] >= 4 && scarto >= 2
        // Due vantaggi possibili; alla terza parità (5-5) decide un punto solo
        case .starPoint: vinto = punti[w] >= 4 && (scarto >= 2 || punti[w] >= 6)
        }
        guard vinto else { return }

        punti = [0, 0]
        game[w] += 1
        let n = regole.gamePerSet
        let avanti = game[w] - game[l]
        switch regole.fineSet {
        case .primoArriva:
            if game[w] >= n { chiudiSet(w) }
        case .oltranza:
            if game[w] >= n, avanti >= 2 { chiudiSet(w) }
        case .tieBreak:
            if game[w] >= n, avanti >= 2 {
                chiudiSet(w)
            } else if game == [n, n] {
                tieBreakA = 7
            }
        }
    }

    private mutating func chiudiSet(_ w: Int) {
        setChiusi.append(game)
        setVinti[w] += 1
        game = [0, 0]
        punti = [0, 0]
        tieBreakA = nil
        tieBreakDecisivo = false

        // A partita già decisa (si sta continuando) il vincitore non cambia
        guard regole.numeroSet > 0, vincitore == nil else { return }
        let metà = regole.numeroSet / 2
        if setVinti[w] > metà {
            vincitore = w
        } else if metà > 0, setVinti == [metà, metà], regole.setDecisivo != .normale {
            tieBreakA = regole.setDecisivo == .superTieBreak10 ? 10 : 7
            tieBreakDecisivo = true
        }
    }

    // Quello che si legge sul tasto: 0, 15, 30, 40, V (vantaggio) o i punti del tie-break
    func etichetta(_ squadra: Int) -> String {
        if inTieBreak { return "\(punti[squadra])" }
        let mio = punti[squadra]
        let altro = punti[1 - squadra]
        if mio >= 3, altro >= 3 { return mio > altro ? "V" : "40" }
        return ["0", "15", "30", "40"][min(mio, 3)]
    }

    // Avviso sui punti che contano
    var avviso: String? {
        if tieBreakDecisivo { return tieBreakA == 10 ? "Super tie-break" : "Tie-break decisivo" }
        if inTieBreak { return "Tie-break" }
        if regole.parita == .puntoDeOro, punti == [3, 3] { return "Punto de oro" }
        if regole.parita == .starPoint, punti == [5, 5] { return "Star point" }
        return nil
    }

    // es. "6-4  3-6  2-1"; il set in corso compare solo se iniziato
    var risultato: String {
        var set = setChiusi
        let inCorso = tieBreakDecisivo ? punti : game
        if inCorso != [0, 0] { set.append(inCorso) }
        return set.map { "\($0[0])-\($0[1])" }.joined(separator: "  ")
    }
}

// Il punteggio di una partita salvata
nonisolated struct PartitaSegnata: Codable, Sendable {
    var regole: RegolePartita
    var punti: [Bool] // true = punto nostro
    // Quando è stato segnato ogni punto, dall'inizio; nil per le partite salvate prima
    var secondi: [Double]? = nil

    var punteggio: Punteggio { Punteggio(regole: regole, punti: punti) }
}
