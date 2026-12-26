//
//  ContentView.swift
//  PadelHits
//
//  Created by Cristian Di Cillo on 26/03/26.

import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var sessioni: [SessionePadel] // se il database cambia, la UI si aggiorna

    // La più recente in cima
    private var ordinate: [SessionePadel] {
        sessioni.sorted { ($0.data ?? .distantPast) > ($1.data ?? .distantPast) }
    }

    private var riepilogo: String {
        guard !sessioni.isEmpty else { return "Le tue sessioni" }
        let colpi = sessioni.reduce(0) { $0 + $1.colpiTotali }
        let secondi = sessioni.reduce(0.0) { $0 + $1.secondiTotali }
        let partite = sessioni.count == 1 ? "1 sessione" : "\(sessioni.count) sessioni"
        return "\(partite), \(colpi) colpi, \(durataLeggibile(secondi)) in campo"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                intestazione

                ScrollView {
                    LazyVStack(spacing: 12) {
                        if sessioni.isEmpty {
                            Text("Avvia una registrazione dal Watch: a fine partita la trovi qui.")
                                .foregroundStyle(Color.testoTenue)
                                .riquadro()
                        }
                        ForEach(ordinate) { sessione in
                            NavigationLink {
                                DettaglioSessioneView(sessione: sessione)
                            } label: {
                                SessionCard(sessione: sessione)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                }
            }
            .background(Color.sfondo)
            .navigationTitle("Sessioni") // usato dal pulsante "indietro" del dettaglio
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(.campo)
        .preferredColorScheme(.light)
    }

    private var intestazione: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("PadelHits")
                .font(.largeTitle.weight(.heavy))
            Text(riepilogo)
                .font(.subheadline)
                .opacity(0.9)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 20)
        .background(Color.campo.ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) {
            Color.pallina.frame(height: 5)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: SessionePadel.self, inMemory: true)
}
