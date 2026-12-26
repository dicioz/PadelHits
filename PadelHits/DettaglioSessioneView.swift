//
//  DettaglioSessioneView.swift
//  PadelHits
//
//  Dettaglio di una sessione: campo con i colpi, andamento del battito ed eliminazione.
//

import SwiftUI
import SwiftData
import Charts

struct DettaglioSessioneView: View {
    let sessione: SessionePadel

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confermaEliminazione = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(sessione.titoloGiorno)
                        .font(.title.weight(.heavy))
                        .foregroundStyle(Color.campoScuro)
                    Text("\(sessione.ora), \(durataLeggibile(sessione.secondiTotali)), \(sessione.colpiTotali) colpi")
                        .font(.subheadline)
                        .foregroundStyle(Color.testoTenue)
                }

                CampoColpi(sessione: sessione)

                battito

                Button("Elimina sessione", role: .destructive) {
                    confermaEliminazione = true
                }
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .padding(20)
        }
        .background(Color.sfondo)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Eliminare questa sessione?", isPresented: $confermaEliminazione, titleVisibility: .visible) {
            Button("Elimina", role: .destructive, action: elimina)
            Button("Annulla", role: .cancel) {}
        }
    }

    // Il CSV dei sensori resta in Documents: serve ancora per addestrare il modello
    private func elimina() {
        dismiss()
        context.delete(sessione)
        try? context.save()
    }

    @ViewBuilder
    private var battito: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Battito")
                .font(.headline)
                .foregroundStyle(Color.campoScuro)
            if let medio = sessione.battitoMedio, let massimo = sessione.battitoMassimo {
                Text("media \(medio), massimo \(massimo) bpm")
                    .font(.subheadline)
                    .foregroundStyle(Color.testoTenue)
                grafico(sessione.andamentoBattito, massimo: massimo)
            } else {
                Text("Nessun dato sul battito per questa sessione")
                    .font(.subheadline)
                    .foregroundStyle(Color.testoTenue)
            }
        }
        .riquadro()
    }

    private func grafico(_ campioni: [CampioneBattito], massimo: Int) -> some View {
        let minimo = campioni.map(\.bpm).min() ?? massimo

        return Chart(campioni.indices, id: \.self) { i in
            LineMark(
                x: .value("Minuti", campioni[i].secondi / 60),
                y: .value("bpm", campioni[i].bpm)
            )
            .foregroundStyle(Color.cuore)
        }
        .chartYScale(domain: (minimo - 10)...(massimo + 10))
        .chartXAxisLabel("minuti")
        .frame(height: 200)
    }
}
