// Passa uno o più CSV al modello come fa l'app (finestre di 100, passo 50, stato che
// continua) e stampa conteggi, sicurezza e momenti del film. Solo su Mac:
//   xcrun coremlcompiler compile PadelhitsModel.mlmodel /tmp/modello
//   swiftc Punteggio.swift PadelHits/Film.swift Test/prova/main.swift -o /tmp/prova_modello
//   /tmp/prova_modello /tmp/modello/PadelhitsModel.mlmodelc padel_prova.csv

import CoreML
import Foundation

let argomenti = CommandLine.arguments
let modello = try MLModel(contentsOf: URL(fileURLWithPath: argomenti[1]))

for percorso in argomenti.dropFirst(2) {
    let csv = try String(contentsOfFile: percorso, encoding: .utf8)
    var assi = [[Double]](repeating: [], count: 6)
    var primo: Double?
    var ultimo = 0.0
    var regole = RegolePartita()
    var punti: [Bool] = []
    var battiti: [(Double, Int)] = []
    for riga in csv.split(separator: "\n").dropFirst() {
        let c = riga.split(separator: ",")
        if let lette = RegolePartita(colonne: c) { regole = lette; continue }
        if c.first == "punto" { punti.append(c[2] == "0"); continue }
        if c.first == "annulla" { _ = punti.popLast(); continue }
        if c.first == "bpm" { battiti.append((Double(c[1])!, Int(c[2])!)); continue }
        guard c.count >= 7, let ts = Double(c[0]) else { continue }
        if primo == nil { primo = ts }
        ultimo = ts
        for i in 0..<6 { assi[i].append(Double(c[i + 1]) ?? 0) }
    }

    var stato = try MLMultiArray(shape: [400], dataType: .double)
    for i in 0..<400 { stato[i] = 0 }
    var finestre: [String: Int] = [:]
    var colpi = ["dritto": 0, "rovescio": 0]
    var sicurezze: [Double] = []
    var ultimoColpo = ""
    var indiceUltimo = -100
    var inizio = 0
    while inizio + 100 <= assi[0].count {
        try autoreleasepool {
            var ingressi: [String: Any] = ["stateIn": stato]
            for (i, nome) in ["ax", "ay", "az", "gx", "gy", "gz"].enumerated() {
                let a = try MLMultiArray(shape: [100], dataType: .double)
                for k in 0..<100 { a[k] = NSNumber(value: assi[i][inizio + k]) }
                ingressi[nome] = a
            }
            let esito = try modello.prediction(from: MLDictionaryFeatureProvider(dictionary: ingressi))
            stato = esito.featureValue(for: "stateOut")!.multiArrayValue!
            let classe = esito.featureValue(for: "label")!.stringValue
            let probabilita = esito.featureValue(for: "labelProbability")!.dictionaryValue
            sicurezze.append(probabilita.values.map(\.doubleValue).max()!)
            finestre[classe, default: 0] += 1
            if colpi[classe] != nil, classe != ultimoColpo || inizio - indiceUltimo >= 100 {
                colpi[classe]! += 1
                ultimoColpo = classe
                indiceUltimo = inizio
            }
        }
        inizio += 50
    }

    sicurezze.sort()
    print("\n\(URL(fileURLWithPath: percorso).lastPathComponent)")
    print("  finestre \(finestre)")
    print("  colpi contati \(colpi)")
    if !sicurezze.isEmpty {
        print(String(format: "  sicurezza mediana %.3f, 95%% %.3f", sicurezze[sicurezze.count / 2], sicurezze[sicurezze.count * 95 / 100]))
    }

    guard let primo, !punti.isEmpty else { continue }
    let film = Film(durata: ultimo - primo,
                    battito: battiti.map { Film.Battito(secondi: max(0, $0.0 - primo), bpm: $0.1) },
                    partita: (regole, punti),
                    secondi: Film.orariPunti(csv: csv))
    print("  film: \(film.risultato ?? "-"), \(film.game.count) game")
    for m in film.momenti { print(String(format: "    %3d' ", Int(m.secondi / 60)) + m.frase) }
}
