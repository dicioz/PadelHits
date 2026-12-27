//
//  CSVWriter.swift
//  PadelHits Watch App
//
//  Scrive i campioni su file durante la partita, un blocco al secondo, così se l'app
//  si chiude a metà si perde al massimo l'ultimo secondo. Dopo l'init viene usato
//  solo dalla coda seriale dei sensori.
//

import Foundation

nonisolated final class CSVWriter: @unchecked Sendable {
    let url: URL
    private let handle: FileHandle
    private var buffer = ""
    private var righeNelBuffer = 0
    private let righePerBlocco = 50 // un secondo a 50 Hz
    private(set) var campioni = 0
    private(set) var erroreScrittura = false

    init(url: URL, intestazione: String = "timestamp,ax,ay,az,gx,gy,gz") throws {
        self.url = url
        try Data((intestazione + "\n").utf8).write(to: url)
        handle = try FileHandle(forWritingTo: url)
        try handle.seekToEnd()
    }

    // Restituisce true quando un blocco è stato scritto su file.
    func aggiungi(_ riga: String) -> Bool {
        buffer += riga + "\n"
        righeNelBuffer += 1
        campioni += 1
        guard righeNelBuffer >= righePerBlocco else { return false }
        scarica()
        return true
    }

    func chiudi() {
        scarica()
        try? handle.close()
    }

    // Il battito sta nello stesso file, su righe "bpm,timestamp,valore": così arriva
    // sull'iPhone insieme ai sensori. Va su file con il blocco successivo.
    func aggiungiBattito(_ bpm: Int, timestamp: Double) {
        buffer += "bpm,\(timestamp),\(bpm)\n"
    }

    // Regole, punti e annullamenti: righe di testo che l'iPhone rilegge in ordine
    func aggiungiRiga(_ riga: String) {
        buffer += riga + "\n"
        scarica()
    }

    private func scarica() {
        guard !buffer.isEmpty else { return }
        do {
            try handle.write(contentsOf: Data(buffer.utf8))
            buffer = ""
            erroreScrittura = false
        } catch {
            erroreScrittura = true // il blocco resta in memoria e viene riprovato al prossimo giro
        }
        righeNelBuffer = 0
    }
}
