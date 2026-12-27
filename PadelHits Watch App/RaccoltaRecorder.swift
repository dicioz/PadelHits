//
//  RaccoltaRecorder.swift
//  PadelHits Watch App
//
//  Registrazione guidata: un tipo di colpo alla volta, così ogni file ha già
//  l'etichetta giusta per addestrare il modello. I file si chiamano
//  "colpi_<persona>_<tipo>_<ora>.csv" e arrivano sull'iPhone come le partite.
//

import Foundation
import Combine
import CoreMotion
import WatchKit

nonisolated enum TipoColpo: String, CaseIterable, Identifiable, Sendable {
    case dritto, rovescio, sopratesta, nocolpo

    var id: String { rawValue }

    var nome: String {
        switch self {
        case .dritto: "Dritto"
        case .rovescio: "Rovescio"
        case .sopratesta: "Sopra la testa"
        case .nocolpo: "Nessun colpo"
        }
    }

    // Colpi da fare, oppure secondi per "nessun colpo"
    var obiettivo: Int { self == .nocolpo ? 180 : 20 }

    var consegna: String {
        switch self {
        case .dritto: "Fai 20 dritti, uno ogni 2 o 3 secondi."
        case .rovescio: "Fai 20 rovesci, uno ogni 2 o 3 secondi."
        case .sopratesta: "Fai 20 colpi sopra la testa: smash, bandeja, víbora."
        case .nocolpo: "Per 3 minuti non colpire: cammina, aspetta, raccogli le palline."
        }
    }

    func avanzamento(_ valore: Int) -> String {
        self == .nocolpo
            ? "\(valore / 60):\(String(format: "%02d", valore % 60)) di 3:00"
            : "\(valore) di \(obiettivo)"
    }
}

// Conta a occhio gli impatti (o i secondi) mentre si registra. Serve solo a dare
// un riscontro a chi gioca: il file contiene tutti i campioni. Usato solo dalla coda dei sensori.
nonisolated private final class Contatore: @unchecked Sendable {
    private let aSecondi: Bool
    private var inizio: Double?
    private var ultimoImpatto = 0.0
    private(set) var valore = 0

    init(aSecondi: Bool) {
        self.aSecondi = aSecondi
    }

    // true se il valore è cambiato
    func aggiungi(timestamp: Double, forza: Double) -> Bool {
        if aSecondi {
            let inizio = self.inizio ?? timestamp
            self.inizio = inizio
            let secondi = Int(timestamp - inizio)
            guard secondi != valore else { return false }
            valore = secondi
        } else {
            guard forza > 2.5, timestamp - ultimoImpatto > 1 else { return false }
            ultimoImpatto = timestamp
            valore += 1
        }
        return true
    }
}

final class RaccoltaRecorder: ObservableObject {
    static let shared = RaccoltaRecorder()

    enum Fase: Equatable {
        case scelta
        case registra(TipoColpo)
        case conferma(TipoColpo)
    }

    @Published private(set) var fase = Fase.scelta
    @Published private(set) var valore = 0 // colpi contati, o secondi per "nessun colpo"
    @Published private(set) var errore: String?

    // 100 campioni al secondo: più dettaglio sull'impatto, e si può sempre scendere dopo
    private let frequenza = 100.0
    private let motion = CMMotionManager()
    private let coda: OperationQueue = {
        let coda = OperationQueue()
        coda.maxConcurrentOperationCount = 1
        coda.qualityOfService = .userInitiated
        return coda
    }()
    private var writer: CSVWriter?
    private var persona = 1

    private init() {}

    // Quanto è già stato salvato, per persona e tipo di colpo
    func fatti(_ tipo: TipoColpo, persona: Int) -> Int {
        UserDefaults.standard.integer(forKey: "raccolta.\(persona).\(tipo.rawValue)")
    }

    func inizia(_ tipo: TipoColpo, persona: Int) {
        guard fase == .scelta else { return }
        guard motion.isDeviceMotionAvailable else {
            errore = "Sensori non disponibili"
            return
        }

        let nome = "colpi_\(persona)_\(tipo.rawValue)_\(Int(Date().timeIntervalSince1970)).partial"
        let writer: CSVWriter
        do {
            writer = try CSVWriter(url: ArchivioWatch.cartella.appendingPathComponent(nome),
                                   intestazione: "timestamp,ax,ay,az,gx,gy,gz,grx,gry,grz")
        } catch {
            errore = "Errore: \(error.localizedDescription)"
            return
        }

        // Il verso degli assi dipende da polso e corona: serve saperlo in addestramento
        let orologio = WKInterfaceDevice.current()
        let polso = orologio.wristLocation == .left ? "sinistro" : "destro"
        let corona = orologio.crownOrientation == .left ? "sinistra" : "destra"
        let meta = "meta,persona,\(persona),tipo,\(tipo.rawValue),polso,\(polso),corona,\(corona),hz,\(Int(frequenza))"
        coda.addOperation { @Sendable in writer.aggiungiRiga(meta) }

        self.writer = writer
        self.persona = persona
        valore = 0
        errore = nil
        fase = .registra(tipo)

        // Come in partita: i sensori continuano anche a schermo spento
        WorkoutSessionManager.shared.start()

        let contatore = Contatore(aSecondi: tipo == .nocolpo)
        motion.deviceMotionUpdateInterval = 1 / frequenza
        motion.startDeviceMotionUpdates(to: coda) { @Sendable data, _ in
            guard let data = data else { return }

            let ts = Date().timeIntervalSince1970
            let a = data.userAcceleration
            let g = data.rotationRate
            let gr = data.gravity
            _ = writer.aggiungi("\(ts),\(a.x),\(a.y),\(a.z),\(g.x),\(g.y),\(g.z),\(gr.x),\(gr.y),\(gr.z)")

            let forza = (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot()
            guard contatore.aggiungi(timestamp: ts, forza: forza) else { return }
            let valore = contatore.valore
            Task { @MainActor in
                RaccoltaRecorder.shared.avanza(valore)
            }
        }
    }

    func ferma() {
        guard case .registra(let tipo) = fase, let writer = writer else { return }
        motion.stopDeviceMotionUpdates()
        let riga = "contati,\(valore)"
        coda.addOperations([BlockOperation { @Sendable in
            writer.aggiungiRiga(riga)
            writer.chiudi()
        }], waitUntilFinished: true)
        WorkoutSessionManager.shared.stop()
        fase = .conferma(tipo)
    }

    func salva() {
        guard case .conferma(let tipo) = fase, let writer = writer else { return }
        do {
            try ArchivioWatch.chiudi(writer.url)
            UserDefaults.standard.set(fatti(tipo, persona: persona) + valore,
                                      forKey: "raccolta.\(persona).\(tipo.rawValue)")
        } catch {
            errore = "Errore: \(error.localizedDescription)"
        }
        self.writer = nil
        fase = .scelta
        SessionRecorder.shared.aggiornaFile()
        WatchConnectivityManager.shared.inviaInSospeso()
    }

    func scarta() {
        guard case .conferma = fase, let writer = writer else { return }
        try? FileManager.default.removeItem(at: writer.url)
        self.writer = nil
        fase = .scelta
    }

    private func avanza(_ nuovo: Int) {
        guard case .registra(let tipo) = fase else { return }
        // Vibrazione quando si arriva all'obiettivo: si può premere "Fatto"
        if valore < tipo.obiettivo && nuovo >= tipo.obiettivo {
            WKInterfaceDevice.current().play(.success)
        }
        valore = nuovo
    }
}
