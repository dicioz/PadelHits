//
//  DettaglioSessioneView.swift
//  PadelHits
//
//  Dettaglio di una sessione: racchetta con i colpi, andamento del battito ed eliminazione.
//

import SwiftUI
import SwiftData
import Charts

// Un film pronto da presentare a tutto schermo
struct FilmDaVedere: Identifiable {
    let id = UUID()
    let film: Film
}

struct DettaglioSessioneView: View {
    let sessione: SessionePadel

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confermaEliminazione = false
    @State private var film: FilmDaVedere?
    @State private var mostraCard = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(sessione.giornoBreve)
                        .font(.largo(.largeTitle))
                        .foregroundStyle(.white)
                    Text("\(sessione.mese), dalle \(sessione.oraInizio) per \(durataLeggibile(sessione.secondiTotali))")
                        .font(.subheadline)
                        .foregroundStyle(Color.testoTenue)
                }
                .padding(.horizontal, 6)

                Racchetta(percentualeDritto: sessione.percentualeDritto)
                    .frame(maxWidth: 200)
                    .frame(maxWidth: .infinity)

                HStack {
                    Dato(etichetta: "rovesci, \(sessione.percentualeRovescio)%", valore: "\(sessione.rovescio)", pallino: .white, vuoto: true)
                    Spacer()
                    Dato(etichetta: "dritti, \(sessione.percentualeDritto)%", valore: "\(sessione.dritto)", pallino: .pallina)
                }
                .blocco()

                if let punteggio = sessione.punteggio {
                    risultato(punteggio)
                }

                if sessione.haFilm {
                    Button {
                        film = FilmDaVedere(film: sessione.preparaFilm())
                    } label: {
                        Label("Rivivi la partita", systemImage: "play.fill")
                            .font(.headline)
                            .foregroundStyle(Color.blocco)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Color.pallina, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                if sessione.haFilm {
                    Button {
                        mostraCard = true
                    } label: {
                        Label("Crea la card", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Color.blocco, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                battito
            }
            .padding(20)
        }
        .background { SfondoCampo() }
        .fullScreenCover(item: $film) { FilmView(film: $0.film) }
        .sheet(isPresented: $mostraCard) { CondividiCardView(sessione: sessione) }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        // I pulsanti della barra di sistema sono in Liquid Glass
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Elimina sessione", systemImage: "trash") {
                    confermaEliminazione = true
                }
                .confirmationDialog("Eliminare questa sessione?", isPresented: $confermaEliminazione, titleVisibility: .visible) {
                    Button("Elimina", role: .destructive, action: elimina)
                    Button("Annulla", role: .cancel) {}
                }
            }
        }
    }

    // Il CSV dei sensori resta in Documents: serve ancora per addestrare il modello
    private func elimina() {
        dismiss()
        context.delete(sessione)
        try? context.save()
        ConnectivityManager.shared.aggiornaWatch()
    }

    private func risultato(_ punteggio: Punteggio) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(punteggio.vincitore.map { $0 == 0 ? "Partita vinta" : "Partita persa" } ?? "Risultato")
                .font(.largo(.subheadline))
                .foregroundStyle(.white)
            // Prima i nostri game, poi i loro
            Text(punteggio.risultato.isEmpty ? "Nessun game concluso" : punteggio.risultato)
                .font(.largo(.title))
                .monospacedDigit()
                .foregroundStyle(punteggio.vincitore == 0 ? Color.pallina : .white)
                .minimumScaleFactor(0.5)
            Text(punteggio.regole.riassunto)
                .font(.footnote)
                .foregroundStyle(Color.testoTenue)
        }
        .blocco()
    }

    @ViewBuilder
    private var battito: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Il tuo cuore")
                .font(.largo(.subheadline))
                .foregroundStyle(.white)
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
        .blocco()
    }

    private func grafico(_ campioni: [CampioneBattito], massimo: Int) -> some View {
        let minimo = campioni.map(\.bpm).min() ?? massimo
        let fondo = minimo - 10
        let picco = campioni.first { $0.bpm == massimo }

        return Chart {
            ForEach(campioni.indices, id: \.self) { i in
                AreaMark(
                    x: .value("Minuti", campioni[i].secondi / 60),
                    yStart: .value("Base", fondo),
                    yEnd: .value("bpm", campioni[i].bpm)
                )
                .foregroundStyle(Color.cuore.opacity(0.16))
                LineMark(
                    x: .value("Minuti", campioni[i].secondi / 60),
                    y: .value("bpm", campioni[i].bpm)
                )
                .foregroundStyle(Color.cuore)
            }
            if let picco {
                PointMark(
                    x: .value("Minuti", picco.secondi / 60),
                    y: .value("bpm", picco.bpm)
                )
                .foregroundStyle(Color.pallina)
            }
        }
        .chartYScale(domain: fondo...(massimo + 10))
        .chartXAxisLabel("minuti")
        .frame(height: 160)
    }
}
