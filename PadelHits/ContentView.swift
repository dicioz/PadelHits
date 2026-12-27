//
//  ContentView.swift
//  PadelHits
//
//  Created by Cristian Di Cillo on 26/03/26.

import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var sessioni: [SessionePadel] // se il database cambia, la UI si aggiorna

    @State private var mostraRegole = false
    @State private var mostraRaccolta = false

    // La più recente in cima
    private var ordinate: [SessionePadel] {
        sessioni.sorted { ($0.data ?? .distantPast) > ($1.data ?? .distantPast) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("PadelHits")
                            .font(.largo(.subheadline))
                            .foregroundStyle(Color.pallina)
                        Spacer()
                        Button("Colpi") { mostraRaccolta = true }
                            .buttonStyle(.glass)
                        Button("Regole") { mostraRegole = true }
                            .buttonStyle(.glass)
                    }

                    if let ultima = ordinate.first {
                        Text(frase(ultima))
                            .font(.largo(.title))
                            .foregroundStyle(.white)

                        VStack(alignment: .leading, spacing: 8) {
                            intestazione("Ultima partita", dettaglio: "\(ultima.giornoBreve), \(ultima.oraInizio)")
                            NavigationLink {
                                DettaglioSessioneView(sessione: ultima)
                            } label: {
                                inPrimoPiano(ultima)
                            }
                            .buttonStyle(.plain)
                        }

                        totali
                        tutte
                    } else {
                        vuoto
                    }
                }
                .padding(20)
            }
            .background { SfondoCampo() }
            .navigationTitle("Partite") // usato dal pulsante "indietro" del dettaglio
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $mostraRegole) { RegoleView() }
            .sheet(isPresented: $mostraRaccolta) { RaccoltaColpiView() }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }

    // "Sabato hai colpito 312 palle." (con la data se è passata più di una settimana)
    private func frase(_ sessione: SessionePadel) -> String {
        let quando: String
        if let inizio = sessione.inizio, Date().timeIntervalSince(inizio) < 6 * 24 * 3600 {
            quando = sessione.giornoSettimana
        } else {
            quando = "\(sessione.giornoBreve) \(sessione.mese)"
        }
        switch sessione.colpiTotali {
        case 0: return "\(quando) sei sceso in campo."
        case 1: return "\(quando) hai colpito una palla."
        default: return "\(quando) hai colpito \(sessione.colpiTotali) palle."
        }
    }

    private func intestazione(_ titolo: String, dettaglio: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(titolo)
                .font(.largo(.subheadline))
                .foregroundStyle(.white)
            Spacer()
            Text(dettaglio)
                .font(.footnote)
                .foregroundStyle(Color.testoTenue)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    // La somma di tutte le partite salvate
    private var totali: some View {
        let colpi = sessioni.reduce(0) { $0 + $1.colpiTotali }
        let secondi = sessioni.reduce(0.0) { $0 + $1.secondiTotali }

        return VStack(alignment: .leading, spacing: 10) {
            Text("In totale")
                .font(.largo(.subheadline))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Dato(etichetta: sessioni.count == 1 ? "partita" : "partite", valore: "\(sessioni.count)", grande: false)
                Spacer()
                Dato(etichetta: "colpi", valore: "\(colpi)", grande: false)
                Spacer()
                Dato(etichetta: "in campo", valore: durataLeggibile(secondi), grande: false)
            }
        }
        .blocco()
    }

    // La racchetta dell'ultima partita; toccandola si apre il dettaglio
    private func inPrimoPiano(_ sessione: SessionePadel) -> some View {
        HStack(spacing: 24) {
            Racchetta(percentualeDritto: sessione.percentualeDritto)
                .frame(maxWidth: 210)

            VStack(alignment: .leading, spacing: 18) {
                Dato(etichetta: "dritti", valore: "\(sessione.dritto)", pallino: .pallina)
                Dato(etichetta: "rovesci", valore: "\(sessione.rovescio)", pallino: .white, vuoto: true)
                if let medio = sessione.battitoMedio {
                    Dato(etichetta: "bpm medi", valore: "\(medio)", pallino: .cuore)
                }
                Label("Dettagli", systemImage: "chevron.right")
                    .labelStyle(.titleAndIcon)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.testoTenue)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 6)
        .contentShape(Rectangle())
    }

    // Comprende anche l'ultima, così i conti di "In totale" tornano a colpo d'occhio
    private var tutte: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Tutte le partite")
                .font(.largo(.subheadline))
                .foregroundStyle(.white)
                .padding(.bottom, 8)

            ForEach(ordinate) { sessione in
                Divider().overlay(Color.white.opacity(0.15))
                NavigationLink {
                    DettaglioSessioneView(sessione: sessione)
                } label: {
                    riga(sessione)
                }
                .buttonStyle(.plain)
            }
        }
        .blocco()
    }

    private func riga(_ sessione: SessionePadel) -> some View {
        HStack(spacing: 14) {
            Racchetta(percentualeDritto: sessione.percentualeDritto, manico: false)
                .frame(width: 40)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(sessione.giornoBreve) \(sessione.mese)")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text([sessione.oraInizio, durataLeggibile(sessione.secondiTotali), sessione.battitoMedio.map { "\($0) bpm" }]
                    .compactMap { $0 }
                    .joined(separator: ", "))
                    .font(.footnote)
                    .foregroundStyle(Color.testoTenue)
                if let risultato = sessione.punteggio?.risultato, !risultato.isEmpty {
                    Text(risultato)
                        .font(.footnote.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.white)
                }
            }
            Spacer()
            Text("\(sessione.colpiTotali)")
                .font(.largo(.title3))
                .monospacedDigit()
                .foregroundStyle(.white)
                .accessibilityLabel("\(sessione.colpiTotali) colpi")
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var vuoto: some View {
        VStack(spacing: 24) {
            Racchetta(percentualeDritto: 0)
                .frame(maxWidth: 200)
            Text("Avvia una registrazione dal Watch: a fine partita la trovi qui.")
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 32)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: SessionePadel.self, inMemory: true)
}
