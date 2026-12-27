//
//  HomeView.swift
//  PadelHits
//
//  L'ultima partita raccontata, e come stai giocando.
//

import SwiftUI
import SwiftData

struct HomeView: View {
    @Query private var sessioni: [SessionePadel] // se il database cambia, la UI si aggiorna

    @State private var film: FilmDaVedere?
    @State private var card: SessionePadel?

    var body: some View {
        let ordinate = sessioni.dallaPiuRecente

        PaginaTab(titolo: "Home") {
            if let ultima = ordinate.first {
                racconto(ultima, prima: ordinate.count == 1)
                if ordinate.count == 1 {
                    base
                } else {
                    andamento(ordinate)
                }
            } else {
                vuoto
            }
        }
        .fullScreenCover(item: $film) { FilmView(film: $0.film) }
        .sheet(item: $card) { CondividiCardView(sessione: $0) }
    }

    @ViewBuilder
    private func racconto(_ sessione: SessionePadel, prima: Bool) -> some View {
        NavigationLink {
            DettaglioSessioneView(sessione: sessione)
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    occhiello(prima ? "La tua prima partita"
                              : "\(sessione.giornoBreve) \(sessione.mese), \(durataLeggibile(sessione.secondiTotali))")
                    titolo(prima && sessione.punteggio == nil ? "Si comincia da qui." : sessione.frase)
                    Esito(sessione: sessione)
                }

                HStack(spacing: 22) {
                    Racchetta(percentualeDritto: sessione.percentualeDritto)
                        .frame(maxWidth: 170)

                    VStack(alignment: .leading, spacing: 12) {
                        Dato(etichetta: "dritti", valore: "\(sessione.dritto)", pallino: .pallina)
                        Dato(etichetta: "rovesci", valore: "\(sessione.rovescio)", pallino: .white, vuoto: true)
                        if let massimo = sessione.battitoMassimo {
                            Dato(etichetta: "battito massimo", valore: "\(massimo)", pallino: .cuore)
                        }
                        Label("Dettagli", systemImage: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.testoTenue)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)

        if sessione.haFilm {
            HStack(spacing: 10) {
                Button {
                    film = FilmDaVedere(film: sessione.preparaFilm())
                } label: {
                    Text("Rivivi la partita")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(Color.blocco)
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.glassProminent)
                .tint(.pallina)

                Button {
                    card = sessione
                } label: {
                    Text("Condividi la card")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.glass)
            }
        }
    }

    // Con almeno due partite: l'ultima contro le precedenti, e le medie di tutte
    private func andamento(_ ordinate: [SessionePadel]) -> some View {
        let ultima = ordinate[0]
        let precedenti = ordinate.dropFirst()
        let media = precedenti.reduce(0) { $0 + $1.colpiTotali } / precedenti.count
        let scarto = ultima.colpiTotali - media
        let confronto = scarto == 0 ? "come la tua media"
            : "\(abs(scarto)) \(scarto > 0 ? "sopra" : "sotto") la tua media"
        let recenti = ordinate.prefix(6).reversed().map { Double($0.colpiTotali) }

        let tutti = ordinate.reduce(0) { $0 + $1.colpiTotali }
        let dritti = ordinate.reduce(0) { $0 + $1.dritto }
        let secondi = ordinate.reduce(0.0) { $0 + $1.secondiTotali } / Double(ordinate.count)
        let battiti = ordinate.compactMap(\.battitoMedio)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Come stai giocando")
                    .font(.largo(.subheadline))
                    .foregroundStyle(.white)
                Spacer()
                Text("ultime \(recenti.count)")
                    .font(.footnote)
                    .foregroundStyle(Color.testoTenue)
            }
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(ultima.colpiTotali)")
                        .font(.largo(.title))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text("colpi, \(confronto)")
                        .font(.footnote)
                        .foregroundStyle(Color.testoTenue)
                }
                .accessibilityElement(children: .combine)
                Spacer()
                Linea(valori: recenti, colore: .pallina)
                    .frame(width: 120, height: 44)
            }
            Divider().overlay(Color.white.opacity(0.15))
            HStack {
                Dato(etichetta: "dritti", valore: tutti > 0 ? "\(Int((Double(dritti) / Double(tutti) * 100).rounded()))%" : "-", grande: false)
                Spacer()
                Dato(etichetta: "durata media", valore: durataLeggibile(secondi), grande: false)
                Spacer()
                Dato(etichetta: "bpm medi", valore: battiti.isEmpty ? "-" : "\(battiti.reduce(0, +) / battiti.count)", grande: false)
            }
        }
        .blocco()
    }

    // Con una partita sola non c'è ancora un andamento: si vede dove comparirà
    private var base: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("La tua base")
                .font(.largo(.subheadline))
                .foregroundStyle(.white)
            Text("Dalla prossima partita vedrai come cambia il tuo gioco.")
                .font(.subheadline)
                .foregroundStyle(Color.testoTenue)
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 8).fill(Color.pallina)
                ForEach(0..<5, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(.white.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                }
            }
            .frame(height: 52)
            .padding(.top, 6)
            .accessibilityHidden(true)
        }
        .blocco()
    }

    @ViewBuilder
    private var vuoto: some View {
        VStack(alignment: .leading, spacing: 6) {
            occhiello("PadelHits")
            titolo("La tua racchetta è ancora vuota.")
        }
        .padding(.horizontal, 6)

        Racchetta(percentualeDritto: 0)
            .frame(maxWidth: 200)
            .frame(maxWidth: .infinity)

        VStack(alignment: .leading, spacing: 12) {
            Text("Riempila così")
                .font(.largo(.subheadline))
                .foregroundStyle(.white)
            passo(1, "Sul Watch tocca Inizia partita")
            passo(2, "Gioca: conto io dritti, rovesci e battito")
            passo(3, "Tocca Termina e torna qui")
        }
        .blocco()
    }

    private func passo(_ numero: Int, _ testo: String) -> some View {
        HStack(spacing: 12) {
            Text("\(numero)")
                .font(.footnote.weight(.heavy))
                .foregroundStyle(Color.blocco)
                .frame(width: 30, height: 30)
                .background(Color.pallina, in: Circle())
            Text(testo)
                .font(.subheadline)
                .foregroundStyle(.white)
        }
        .accessibilityElement(children: .combine)
    }

    private func occhiello(_ testo: String) -> some View {
        Text(testo)
            .font(.largo(.footnote))
            .foregroundStyle(Color.pallina)
    }

    private func titolo(_ testo: String) -> some View {
        Text(testo)
            .font(.largo(.title))
            .foregroundStyle(.white)
    }
}
