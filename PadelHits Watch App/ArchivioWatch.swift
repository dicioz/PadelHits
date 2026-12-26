//
//  ArchivioWatch.swift
//  PadelHits Watch App
//
//  File delle sessioni sul Watch. Una sessione in corso ha estensione ".partial",
//  una sessione finita ".csv" e resta qui finché l'iPhone non conferma di averla salvata.
//

import Foundation

nonisolated enum ArchivioWatch {
    static var cartella: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static func file(conEstensione estensione: String) -> [URL] {
        let tutti = (try? FileManager.default.contentsOfDirectory(at: cartella, includingPropertiesForKeys: nil)) ?? []
        return tutti
            .filter { $0.pathExtension == estensione }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    // Trasforma un file in corso in una sessione finita, pronta da inviare.
    static func chiudi(_ parziale: URL) throws {
        let finale = parziale.deletingPathExtension().appendingPathExtension("csv")
        try FileManager.default.moveItem(at: parziale, to: finale)
    }

    static func elimina(nome: String) {
        try? FileManager.default.removeItem(at: cartella.appendingPathComponent(nome))
    }
}
