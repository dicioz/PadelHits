//
//  DettaglioSessioneView.swift
//  PadelHits
//
//  Dettaglio di una sessione: durata, colpi e andamento del battito.
//

import SwiftUI
import Charts

struct DettaglioSessioneView: View {
    let sessione: SessionePadel

    var body: some View {
        let campioni = sessione.andamentoBattito

        List {
            Section("Sessione") {
                LabeledContent("Durata", value: sessione.durata)
                LabeledContent("Colpi", value: "\(sessione.colpiTotali)")
                LabeledContent("Dritti", value: "\(sessione.dritto)")
                LabeledContent("Rovesci", value: "\(sessione.rovescio)")
            }

            Section("Frequenza cardiaca") {
                if let medio = sessione.battitoMedio, let massimo = sessione.battitoMassimo {
                    LabeledContent("Media", value: "\(medio) bpm")
                    LabeledContent("Massima", value: "\(massimo) bpm")
                    grafico(campioni, massimo: massimo)
                } else {
                    Text("Nessun dato sul battito per questa sessione")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(sessione.orario)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func grafico(_ campioni: [CampioneBattito], massimo: Int) -> some View {
        let minimo = campioni.map(\.bpm).min() ?? massimo

        return Chart(campioni.indices, id: \.self) { i in
            LineMark(
                x: .value("Minuti", campioni[i].secondi / 60),
                y: .value("bpm", campioni[i].bpm)
            )
            .foregroundStyle(.red)
        }
        .chartYScale(domain: (minimo - 10)...(massimo + 10))
        .chartXAxisLabel("minuti")
        .frame(height: 220)
        .padding(.vertical, 8)
    }
}
