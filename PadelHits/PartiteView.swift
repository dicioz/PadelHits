//
//  PartiteView.swift
//  PadelHits
//
//  Il diario: una pagina per partita, raggruppate per mese.
//

import SwiftUI
import SwiftData

struct PartiteView: View {
    @Query private var sessioni: [SessionePadel]

    private struct Mese: Identifiable {
        let id: String
        var sessioni: [SessionePadel]
    }

    // es. "Dicembre 2026", dal più recente
    private var mesi: [Mese] {
        var mesi: [Mese] = []
        for sessione in sessioni.dallaPiuRecente {
            let anno = sessione.inizio.map { " \(Calendar.current.component(.year, from: $0))" } ?? ""
            let nome = sessione.mese.prefix(1).uppercased() + sessione.mese.dropFirst() + anno
            if mesi.last?.id == nome {
                mesi[mesi.count - 1].sessioni.append(sessione)
            } else {
                mesi.append(Mese(id: nome, sessioni: [sessione]))
            }
        }
        return mesi
    }

    var body: some View {
        PaginaTab(titolo: "Partite") {
            TitoloTab(testo: "Partite")

            if sessioni.isEmpty {
                vuoto
            } else {
                ForEach(mesi) { mese in
                    Text(riepilogo(mese))
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Color.testoTenue)
                        .padding(.horizontal, 6)
                        .padding(.top, 4)

                    ForEach(mese.sessioni) { sessione in
                        NavigationLink {
                            DettaglioSessioneView(sessione: sessione)
                        } label: {
                            pagina(sessione)
                        }
                        .buttonStyle(.plain)
                    }
                }
                if sessioni.count == 1 {
                    Tratteggio {
                        VStack(spacing: 6) {
                            Text("La prossima pagina")
                                .font(.largo(.subheadline))
                                .foregroundStyle(.white)
                            Text("Tocca Inizia partita sul Watch.")
                                .font(.footnote)
                                .foregroundStyle(Color.testoTenue)
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
        }
    }

    private func riepilogo(_ mese: Mese) -> String {
        let quante = mese.sessioni.count
        var testo = "\(mese.id): \(quante == 1 ? "1 partita" : "\(quante) partite")"
        let esiti = mese.sessioni.compactMap(\.vinta)
        if !esiti.isEmpty {
            let vinte = esiti.filter { $0 }.count
            testo += ", \(vinte == 1 ? "1 vinta" : "\(vinte) vinte")"
        }
        return testo
    }

    private func pagina(_ sessione: SessionePadel) -> some View {
        let battito = sessione.andamentoBattito.map { Double($0.bpm) }

        return HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Text(sessione.inizio.map { "\(Calendar.current.component(.day, from: $0))" } ?? "-")
                    .font(.largo(.title))
                    .foregroundStyle(.white)
                Text(sessione.mese.prefix(3))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.testoTenue)
            }
            .frame(width: 46)
            .lineLimit(1)
            .minimumScaleFactor(0.6)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Esito(sessione: sessione)
                        Text(sessione.frase)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
                        Text("\(sessione.oraInizio), \(sessione.colpiTotali) colpi")
                            .font(.caption)
                            .foregroundStyle(Color.testoTenue)
                    }
                    Spacer(minLength: 8)
                    Racchetta(percentualeDritto: sessione.percentualeDritto, manico: false)
                        .frame(width: 42)
                        .accessibilityHidden(true)
                }
                if battito.count > 1 {
                    Linea(valori: battito)
                        .frame(height: 30)
                }
            }
        }
        .blocco()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    // Il diario ancora bianco, con le righe dove andranno le partite
    @ViewBuilder
    private var vuoto: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Il tuo diario di padel")
                .font(.largo(.headline))
                .foregroundStyle(.white)
            Text("Ogni partita avrà qui risultato, racchetta e battito.")
                .font(.subheadline)
                .foregroundStyle(Color.testoTenue)
        }
        .padding(.horizontal, 6)

        ForEach(0..<3, id: \.self) { _ in
            Tratteggio {
                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.white.opacity(0.12))
                        .frame(width: 42, height: 42)
                    VStack(alignment: .leading, spacing: 10) {
                        Capsule().fill(.white.opacity(0.18)).frame(width: 130, height: 14)
                        Capsule().fill(.white.opacity(0.1)).frame(width: 190, height: 10)
                    }
                    Spacer()
                }
            }
            .accessibilityHidden(true)
        }
    }
}
