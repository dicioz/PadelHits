//
//  SessionRecorder.swift
//  PadelHits Watch App
//
//  Gestisce la registrazione di una partita. Vive quanto l'app, non quanto la schermata.
//

import Foundation
import WatchConnectivity
import Combine
import CoreMotion
import WatchKit

final class SessionRecorder: ObservableObject {
    static let shared = SessionRecorder()

    @Published private(set) var isRecording = false
    @Published private(set) var sampleCount = 0
    @Published private(set) var battito: Int? // ultimo valore letto, nil finché non arriva
    @Published private(set) var inizio = Date()
    @Published private(set) var statusMessage = "Pronto"
    @Published private(set) var fileInAttesa: [URL] = []
    @Published private(set) var punteggio = Punteggio(regole: RegolePartita())

    private var punti: [Bool] = [] // true = punto nostro

    private let motion = CMMotionManager() // per accedere ai sensori
    private let updateInterval = 1.0 / 50.0 // ottengo 50 campioni al secondo
    private let coda: OperationQueue = {
        let coda = OperationQueue()
        coda.maxConcurrentOperationCount = 1
        coda.qualityOfService = .userInitiated
        return coda
    }()
    private var writer: CSVWriter?
    private var ultimoBattito = 0.0 // timestamp dell'ultimo battito scritto

    private init() {
        // Se l'app si è chiusa durante una partita, recupero quello che era già su file.
        for parziale in ArchivioWatch.file(conEstensione: "partial") {
            try? ArchivioWatch.chiudi(parziale)
        }
        aggiornaFile()
    }

    func start() {
        guard !isRecording else { return }
        guard motion.isDeviceMotionAvailable else {
            statusMessage = "Sensori non disponibili"
            return
        }

        let nome = "padel_\(Int(Date().timeIntervalSince1970)).partial"
        let writer: CSVWriter
        do {
            writer = try CSVWriter(url: ArchivioWatch.cartella.appendingPathComponent(nome))
        } catch {
            statusMessage = "Errore: \(error.localizedDescription)"
            return
        }
        self.writer = writer
        sampleCount = 0
        battito = nil
        inizio = Date()
        ultimoBattito = inizio.timeIntervalSince1970
        isRecording = true
        statusMessage = "Registrazione..."

        // Le regole restano queste fino alla fine, anche se sull'iPhone cambiano
        let regole = RegolePartita.salvate
        punti = []
        punteggio = Punteggio(regole: regole)
        coda.addOperation { @Sendable in writer.aggiungiRiga(regole.rigaCSV) }

        // Avvia la workout session così i sensori continuano anche a schermo spento/AOD
        WorkoutSessionManager.shared.start()

        motion.deviceMotionUpdateInterval = updateInterval
        motion.startDeviceMotionUpdates(to: coda) { @Sendable data, _ in
            guard let data = data else { return }

            let ts = Date().timeIntervalSince1970
            let a = data.userAcceleration
            let g = data.rotationRate
            guard writer.aggiungi("\(ts),\(a.x),\(a.y),\(a.z),\(g.x),\(g.y),\(g.z)") else { return }

            let campioni = writer.campioni
            let errore = writer.erroreScrittura
            Task { @MainActor in
                SessionRecorder.shared.avanzamento(campioni: campioni, errore: errore)
            }
        }
    }

    func stop() {
        guard isRecording, let writer = writer else { return }
        motion.stopDeviceMotionUpdates()
        // Aspetto che la coda finisca gli ultimi campioni e chiudo il file
        coda.addOperations([BlockOperation { @Sendable in writer.chiudi() }], waitUntilFinished: true)
        WorkoutSessionManager.shared.stop()
        self.writer = nil
        isRecording = false
        sampleCount = 0

        do {
            try ArchivioWatch.chiudi(writer.url)
            statusMessage = "Salvato ✓"
        } catch {
            statusMessage = "Errore: \(error.localizedDescription)"
        }
        aggiornaFile()
        WatchConnectivityManager.shared.inviaInSospeso()
    }

    func nuovoBattito(_ bpm: Int, timestamp: Double) {
        guard isRecording, let writer = writer, timestamp > ultimoBattito else { return }
        ultimoBattito = timestamp
        battito = bpm
        coda.addOperation { @Sendable in writer.aggiungiBattito(bpm, timestamp: timestamp) }
    }

    func segnaPunto(nostro: Bool) {
        guard isRecording, !punteggio.finita else { return }
        let prima = punteggio
        punti.append(nostro)
        punteggio.segna(nostro: nostro)
        scriviRiga("punto,\(Date().timeIntervalSince1970),\(nostro ? 0 : 1)")

        // Vibrazione diversa per noi, per loro e quando si chiude un game
        let gameChiuso = punteggio.game != prima.game || punteggio.setChiusi != prima.setChiusi
        WKInterfaceDevice.current().play(gameChiuso ? .success : (nostro ? .directionUp : .directionDown))
    }

    func annullaPunto() {
        guard isRecording, !punti.isEmpty else { return }
        punti.removeLast()
        let continuava = punteggio.continua
        punteggio = Punteggio(regole: punteggio.regole, punti: punti)
        // La scelta resta, a meno che annullando la partita torni aperta
        if continuava { punteggio.continuaAContare() }
        scriviRiga("annulla,\(Date().timeIntervalSince1970)")
        WKInterfaceDevice.current().play(.retry)
    }

    func continuaAContare() {
        guard isRecording else { return }
        punteggio.continuaAContare()
    }

    var puoAnnullare: Bool { !punti.isEmpty }

    private func scriviRiga(_ riga: String) {
        guard let writer = writer else { return }
        coda.addOperation { @Sendable in writer.aggiungiRiga(riga) }
    }

    func aggiornaFile() {
        fileInAttesa = ArchivioWatch.file(conEstensione: "csv")
    }

    func eliminaTutti() {
        for trasferimento in WatchConnectivityManager.shared.trasferimentiInCorso {
            trasferimento.cancel()
        }
        for url in fileInAttesa {
            try? FileManager.default.removeItem(at: url)
        }
        aggiornaFile()
        statusMessage = "File eliminati"
    }

    private func avanzamento(campioni: Int, errore: Bool) {
        guard isRecording else { return }
        sampleCount = campioni
        statusMessage = errore ? "Errore di scrittura" : "Registrazione..."
    }
}
