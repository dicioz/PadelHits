//
//  Componenti.swift
//  PadelHits
//
//  Pezzi usati da più tab.
//

import SwiftUI

extension SessionePadel {
    var frase: String {
        Racconto.frase(punteggio: punteggio, secondi: secondiTotali,
                       battitoMedio: battitoMedio, battitoMassimo: battitoMassimo)
    }

    // true vinta, false persa, nil senza un vincitore
    var vinta: Bool? { punteggio?.vincitore.map { $0 == 0 } }
}

extension Array where Element == SessionePadel {
    // La più recente in cima
    var dallaPiuRecente: [SessionePadel] {
        sorted { ($0.data ?? .distantPast) > ($1.data ?? .distantPast) }
    }
}

// Risultato dei set con "Vinta" o "Persa"
struct Esito: View {
    let sessione: SessionePadel
    var stile: Font.TextStyle = .title3

    var body: some View {
        if let risultato = sessione.punteggio?.risultato, !risultato.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(risultato)
                    .font(.largo(stile))
                    .monospacedDigit()
                    .foregroundStyle(sessione.vinta == true ? Color.pallina : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if let vinta = sessione.vinta {
                    Text(vinta ? "Vinta" : "Persa")
                        .font(.footnote.weight(.heavy))
                        .foregroundStyle(Color.testoTenue)
                }
            }
        }
    }
}

// Una linea senza assi; il pallino segna il valore più alto
struct Linea: View {
    let valori: [Double]
    var colore: Color = .cuore

    var body: some View {
        Canvas { contesto, dimensione in
            guard valori.count > 1, let minimo = valori.min(), let massimo = valori.max() else { return }
            let scarto = Swift.max(massimo - minimo, 1)
            let punti = valori.enumerated().map { i, valore in
                CGPoint(x: 4 + CGFloat(i) / CGFloat(valori.count - 1) * (dimensione.width - 8),
                        y: 4 + CGFloat((massimo - valore) / scarto) * (dimensione.height - 8))
            }
            var linea = Path()
            linea.addLines(punti)
            contesto.stroke(linea, with: .color(colore), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            if let i = valori.firstIndex(of: massimo) {
                contesto.fill(Path(ellipseIn: CGRect(x: punti[i].x - 4, y: punti[i].y - 4, width: 8, height: 8)),
                              with: .color(.pallina))
            }
        }
        .accessibilityHidden(true)
    }
}

// Riquadro tratteggiato per quello che ancora non c'è
struct Tratteggio<Contenuto: View>: View {
    @ViewBuilder var contenuto: Contenuto

    var body: some View {
        contenuto
            .padding(18)
            .frame(maxWidth: .infinity)
            .overlay {
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(.white.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            }
    }
}

// Il titolo di un tab, uguale per tutti
struct TitoloTab: View {
    let testo: String

    var body: some View {
        Text(testo)
            .font(.largo(.largeTitle))
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .accessibilityAddTraits(.isHeader)
    }
}

// Scorrimento sul campo blu, senza barra in cima
struct PaginaTab<Contenuto: View>: View {
    let titolo: String
    @ViewBuilder var contenuto: Contenuto

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    contenuto
                }
                .padding(20)
            }
            .background { SfondoCampo() }
            .navigationTitle(titolo) // usato dal pulsante "indietro" del dettaglio
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
