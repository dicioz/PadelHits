//
//  WatchConnectivityManager.swift
//  PadelHits
//
//  Created by Di Cillo, Cristian on 11/07/2026.
//

import Foundation
import WatchConnectivity

nonisolated final class WatchConnectivityManager: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = WatchConnectivityManager()

    override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    var trasferimentiInCorso: [WCSessionFileTransfer] {
        WCSession.default.outstandingFileTransfers
    }

    // Mette in coda tutte le sessioni non ancora confermate dall'iPhone.
    func inviaInSospeso() {
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        let giaInCoda = Set(session.outstandingFileTransfers.map { $0.file.fileURL.lastPathComponent })
        for url in ArchivioWatch.file(conEstensione: "csv") where !giaInCoda.contains(url.lastPathComponent) {
            session.transferFile(url, metadata: nil)
        }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        inviaInSospeso()
    }

    // L'iPhone manda le regole del punteggio e la quota di dritti dell'ultima partita
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        if let percentuale = applicationContext["percentualeDritto"] as? Int {
            UserDefaults.standard.set(percentuale, forKey: "percentualeDritto")
        }
        if let regole = applicationContext[RegolePartita.chiave] as? Data {
            UserDefaults.standard.set(regole, forKey: RegolePartita.chiave)
        }
    }

    // L'iPhone conferma di aver salvato il file: solo ora lo cancello dal Watch.
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let nome = userInfo["fileRicevuto"] as? String else { return }
        ArchivioWatch.elimina(nome: nome)
        Task { @MainActor in
            SessionRecorder.shared.aggiornaFile()
        }
    }

    func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: Error?) {
        if let error = error {
            // Il file resta sul Watch e viene rimesso in coda al prossimo avvio dell'app
            print("Invio fallito: \(error.localizedDescription)")
        }
    }
}
