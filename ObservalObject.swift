//
//  ObservalObject.swift
//  PadelHits
//
//  Created by Di Cillo, Cristian on 11/07/2026.
//

// Serve solo all'iPhone (il file è incluso anche nel target del Watch)
#if os(iOS)

import Foundation
import WatchConnectivity
import CoreML
import SwiftData

// Database condiviso tra la UI e la ricezione in background
enum Archivio {
    static let container: ModelContainer = {
        do {
            return try ModelContainer(for: SessionePadel.self)
        } catch {
            fatalError("Impossibile aprire il database: \(error)")
        }
    }()
}

// Cartelle dei CSV: quelli appena arrivati stanno in "DaElaborare" finché la sessione
// non è nel database, poi passano in Documents e lì restano.
nonisolated enum CartelleSessioni {
    static var documenti: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var daElaborare: URL {
        let url = documenti.appendingPathComponent("DaElaborare", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static var raccolta: URL {
        let url = documenti.appendingPathComponent("Raccolta", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static var inAttesa: [URL] {
        let file = (try? FileManager.default.contentsOfDirectory(at: daElaborare, includingPropertiesForKeys: nil)) ?? []
        return file
            .filter { $0.pathExtension == "csv" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    // Sposta il file appena ricevuto al sicuro. Se è già arrivato in passato non fa nulla.
    static func conserva(_ temporaneo: URL) throws {
        let nome = temporaneo.lastPathComponent
        // Le registrazioni guidate dei colpi non sono partite: vanno da parte, senza analisi
        if nome.hasPrefix("colpi_") {
            let destinazione = raccolta.appendingPathComponent(nome)
            if !FileManager.default.fileExists(atPath: destinazione.path) {
                try FileManager.default.moveItem(at: temporaneo, to: destinazione)
            }
            return
        }
        let inCoda = daElaborare.appendingPathComponent(nome)
        let elaborato = documenti.appendingPathComponent(nome)
        if FileManager.default.fileExists(atPath: inCoda.path) || FileManager.default.fileExists(atPath: elaborato.path) {
            return
        }
        try FileManager.default.moveItem(at: temporaneo, to: inCoda)
    }

    static func segnaElaborato(_ url: URL) throws {
        try FileManager.default.moveItem(at: url, to: documenti.appendingPathComponent(url.lastPathComponent))
    }
}

// Un valore di battito, con i secondi trascorsi dall'inizio della sessione
nonisolated struct CampioneBattito: Codable, Sendable {
    var secondi: Double
    var bpm: Int
}

nonisolated struct RisultatoAnalisi: Sendable {
    var fine: Double
    var secondi: Double
    var dritto: Int
    var rovescio: Int
    var battito: [CampioneBattito] = []
    var partita: PartitaSegnata? // nil se non è stato segnato nessun punto
}

// Legge il CSV e conta i colpi con il modello
nonisolated enum AnalisiSessione {
    private static let dimensioneFinestra = 100
    private static let step = 50 // overlap del 50%

    // Trasforma i normali array in quelli richiesti dal modello
    private static func creaMultiArray(da array: ArraySlice<Double>) throws -> MLMultiArray {
        let multiArray = try MLMultiArray(shape: [100], dataType: .double)
        for (indice, valore) in array.enumerated() {
            multiArray[indice] = NSNumber(value: valore)
        }
        return multiArray
    }

    // nil se il file non contiene neanche un campione
    static func analizza(_ url: URL) throws -> RisultatoAnalisi? {
        let contenuto = try String(contentsOf: url, encoding: .utf8)

        var assi = [[Double]](repeating: [], count: 6) // ax, ay, az, gx, gy, gz
        var primo: Double?
        var ultimo = 0.0
        var battiti: [(timestamp: Double, bpm: Int)] = []
        var regole = RegolePartita()
        var punti: [Bool] = []
        for riga in contenuto.split(separator: "\n").dropFirst() {
            let colonne = riga.split(separator: ",")
            if let lette = RegolePartita(colonne: colonne) {
                regole = lette
                continue
            }
            if colonne.first == "punto" {
                if colonne.count == 3 { punti.append(colonne[2] == "0") }
                continue
            }
            if colonne.first == "annulla" {
                _ = punti.popLast()
                continue
            }
            if colonne.count == 3, colonne[0] == "bpm" {
                if let ts = Double(colonne[1]), let bpm = Int(colonne[2]) {
                    battiti.append((ts, bpm))
                }
                continue
            }
            guard colonne.count >= 7, let ts = Double(colonne[0]) else { continue }
            if primo == nil { primo = ts }
            ultimo = ts
            for asse in 0..<6 {
                assi[asse].append(Double(colonne[asse + 1]) ?? 0.0)
            }
        }
        guard let inizioSessione = primo else { return nil }

        let modello = try PadelhitsModel(configuration: MLModelConfiguration())
        // Lo stato iniziale dell'LSTM deve essere a zero: MLMultiArray non lo azzera da solo
        var stato = try MLMultiArray(shape: [400], dataType: .double)
        for i in 0..<stato.count { stato[i] = 0 }

        var risultato = RisultatoAnalisi(fine: ultimo, secondi: ultimo - inizioSessione, dritto: 0, rovescio: 0)
        if !punti.isEmpty {
            risultato.partita = PartitaSegnata(regole: regole, punti: punti,
                                               secondi: Film.orariPunti(csv: contenuto))
        }
        risultato.battito = battiti.map {
            CampioneBattito(secondi: max(0, $0.timestamp - inizioSessione), bpm: $0.bpm)
        }

        // ignoro una predizione se è uguale alla precedente ed è arrivata troppo "vicina" nel tempo:
        // tra due colpi identici deve passare almeno una finestra intera.
        let cooldownCampioni = 100
        var ultimoColpo = ""
        var indiceUltimoColpo = -cooldownCampioni // così il primissimo colpo viene sempre contato

        var inizio = 0
        while inizio + dimensioneFinestra <= assi[0].count {
            try autoreleasepool {
                let fine = inizio + dimensioneFinestra
                let finestre = try assi.map { try creaMultiArray(da: $0[inizio..<fine]) }
                let predizione = try modello.prediction(ax: finestre[0], ay: finestre[1], az: finestre[2],
                                                        gx: finestre[3], gy: finestre[4], gz: finestre[5],
                                                        stateIn: stato)
                stato = predizione.stateOut
                let colpo = predizione.label

                // Le finestre "nocolpo" non sono colpi: conto solo dritto e rovescio.
                let eUnColpo = colpo == "dritto" || colpo == "rovescio"
                if eUnColpo && (colpo != ultimoColpo || inizio - indiceUltimoColpo >= cooldownCampioni) {
                    if colpo == "dritto" { risultato.dritto += 1 } else { risultato.rovescio += 1 }
                    ultimoColpo = colpo
                    indiceUltimoColpo = inizio
                }
            }
            inizio += step
        }
        return risultato
    }
}

// Riceve i file dal Watch, anche con l'app in background, e salva le sessioni nel database
nonisolated final class ConnectivityManager: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = ConnectivityManager() // una sola istanza condivisa in tutta l'app

    // performExpiringActivity lavora fuori dal thread principale e può partire più volte insieme:
    // il lock fa elaborare una sessione alla volta
    private let lock = NSLock()

    override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    // Elabora i CSV arrivati e non ancora salvati (anche quelli lasciati a metà in precedenza)
    func elaboraInSospeso() {
        // Chiede a iOS tempo in più per finire se l'app è in background
        ProcessInfo.processInfo.performExpiringActivity(withReason: "Analisi sessione padel") { scaduto in
            guard !scaduto else { return }
            for url in CartelleSessioni.inAttesa {
                self.elabora(url)
            }
        }
    }

    private func elabora(_ url: URL) {
        lock.lock()
        defer { lock.unlock() }
        guard FileManager.default.fileExists(atPath: url.path) else { return }

        do {
            if let risultato = try AnalisiSessione.analizza(url) {
                let nome = url.lastPathComponent
                try DispatchQueue.main.sync {
                    try MainActor.assumeIsolated {
                        try Self.salva(risultato, nomeFile: nome)
                    }
                }
            }
            try CartelleSessioni.segnaElaborato(url)
        } catch {
            // Il file resta in "DaElaborare" e viene riprovato al prossimo avvio
            print("Errore durante l'elaborazione di \(url.lastPathComponent): \(error.localizedDescription)")
        }
    }

    @MainActor
    private static func salva(_ risultato: RisultatoAnalisi, nomeFile: String) throws {
        let context = Archivio.container.mainContext
        let esistenti = try context.fetch(FetchDescriptor<SessionePadel>())
        guard !esistenti.contains(where: { $0.nomeFile == nomeFile }) else { return }

        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yy HH:mm"
        let secondi = risultato.secondi

        let sessione = SessionePadel(
            orario: formatter.string(from: Date(timeIntervalSince1970: risultato.fine)),
            colpiTotali: risultato.dritto + risultato.rovescio,
            dritto: risultato.dritto,
            rovescio: risultato.rovescio,
            durata: secondi < 60 ? "\(Int(secondi)) sec" : "\(Int(secondi / 60)) min",
            secondiTotali: secondi,
            nomeFile: nomeFile
        )
        sessione.impostaBattito(risultato.battito)
        sessione.datiPunteggio = risultato.partita.flatMap { try? JSONEncoder().encode($0) }
        context.insert(sessione)
        try context.save()
        shared.aggiornaWatch()
    }

    // Al Watch vanno le regole del punteggio e i dritti dell'ultima partita (per la racchetta).
    // Conta solo l'ultimo invio, quindi vanno sempre insieme; arrivano anche se il Watch ora è spento.
    @MainActor
    func aggiornaWatch() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated,
              let sessioni = try? Archivio.container.mainContext.fetch(FetchDescriptor<SessionePadel>())
        else { return }
        let ultima = sessioni.max { ($0.data ?? .distantPast) < ($1.data ?? .distantPast) }
        try? WCSession.default.updateApplicationContext([
            "percentualeDritto": ultima?.percentualeDritto ?? 0,
            RegolePartita.chiave: RegolePartita.salvate.dati,
        ])
    }

    // avviata quando l'iPhone ha scaricato il file dal Watch
    func session(_ session: WCSession, didReceive file: WCSessionFile) {
        do {
            // Va fatto subito: iOS cancella il file temporaneo quando questa funzione termina
            try CartelleSessioni.conserva(file.fileURL)
        } catch {
            print("Impossibile salvare il file ricevuto: \(error.localizedDescription)")
            return // niente conferma: il Watch tiene il file e lo rimanda
        }
        session.transferUserInfo(["fileRicevuto": file.fileURL.lastPathComponent])
        elaboraInSospeso()
    }

    // MARK: - Delegati Obbligatori
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in self.aggiornaWatch() }
    }
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
}

@Model
class SessionePadel {
    // l'id lo genera automaticamente swiftdata
    var orario: String
    var colpiTotali: Int
    var dritto: Int
    var rovescio: Int
    var durata: String
    var secondiTotali: Double
    var nomeFile: String? // CSV di origine; nil per le sessioni salvate prima di questo campo
    // Battito: nil per le sessioni senza misure, comprese quelle salvate prima di questi campi
    var battitoMedio: Int?
    var battitoMassimo: Int?
    var datiBattito: Data? // [CampioneBattito] in JSON
    var datiPunteggio: Data? // PartitaSegnata in JSON, nil se non è stato segnato il punteggio

    var partita: PartitaSegnata? {
        datiPunteggio.flatMap { try? JSONDecoder().decode(PartitaSegnata.self, from: $0) }
    }

    var punteggio: Punteggio? { partita?.punteggio }

    // Il film ha qualcosa da raccontare solo con il punteggio o con il battito
    var haFilm: Bool { datiPunteggio != nil || datiBattito != nil }

    // Le partite salvate prima del film non hanno l'orario dei punti: lo rileggo dal CSV
    @MainActor
    func preparaFilm() -> Film {
        var partita = partita
        if let salvata = partita, salvata.secondi == nil, let nomeFile,
           let csv = try? String(contentsOf: CartelleSessioni.documenti.appendingPathComponent(nomeFile), encoding: .utf8) {
            let orari = Film.orariPunti(csv: csv)
            if orari.count == salvata.punti.count {
                partita?.secondi = orari
                datiPunteggio = partita.flatMap { try? JSONEncoder().encode($0) }
                try? modelContext?.save()
            }
        }
        return Film(durata: secondiTotali,
                    battito: andamentoBattito.map { Film.Battito(secondi: $0.secondi, bpm: $0.bpm) },
                    partita: partita.map { ($0.regole, $0.punti) },
                    secondi: partita?.secondi ?? [])
    }

    var andamentoBattito: [CampioneBattito] {
        guard let datiBattito else { return [] }
        return (try? JSONDecoder().decode([CampioneBattito].self, from: datiBattito)) ?? []
    }

    func impostaBattito(_ campioni: [CampioneBattito]) {
        guard !campioni.isEmpty else { return }
        let valori = campioni.map(\.bpm)
        battitoMedio = Int((Double(valori.reduce(0, +)) / Double(valori.count)).rounded())
        battitoMassimo = valori.max()
        datiBattito = try? JSONEncoder().encode(campioni)
    }

    init(orario: String, colpiTotali: Int, dritto: Int, rovescio: Int, durata: String, secondiTotali: Double, nomeFile: String? = nil) {
        self.orario = orario
        self.colpiTotali = colpiTotali
        self.dritto = dritto
        self.rovescio = rovescio
        self.durata = durata
        self.secondiTotali = secondiTotali
        self.nomeFile = nomeFile
    }
}

#endif
