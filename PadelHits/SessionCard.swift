import SwiftUI

// Riga dell'elenco: giorno, colpi, divisione rovescio/dritto e battito medio
struct SessionCard: View {
    let sessione: SessionePadel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(sessione.titoloGiorno)
                        .font(.headline)
                        .foregroundStyle(Color.campoScuro)
                    Text("\(sessione.ora), \(durataLeggibile(sessione.secondiTotali))")
                        .font(.subheadline)
                        .foregroundStyle(Color.testoTenue)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(sessione.colpiTotali)")
                        .font(.title.weight(.heavy))
                        .foregroundStyle(Color.campoScuro)
                    Text("colpi")
                        .font(.caption)
                        .foregroundStyle(Color.testoTenue)
                }
            }

            if sessione.colpiTotali > 0 {
                BarraColpi(percentualeRovescio: sessione.percentualeRovescio)
            }

            HStack {
                Text(sessione.colpiTotali > 0
                     ? "Rovescio \(sessione.percentualeRovescio)% · Dritto \(sessione.percentualeDritto)%"
                     : "Nessun colpo riconosciuto")
                Spacer()
                if let medio = sessione.battitoMedio {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(Color.cuore)
                        .accessibilityLabel("Battito medio")
                    Text("\(medio) bpm")
                        .fontWeight(.semibold)
                }
            }
            .font(.footnote)
            .foregroundStyle(Color.campoScuro)
        }
        .riquadro()
        .accessibilityElement(children: .combine)
    }
}

// Barra sottile: rovescio a sinistra (scuro), dritto a destra
struct BarraColpi: View {
    let percentualeRovescio: Int

    var body: some View {
        GeometryReader { geometria in
            HStack(spacing: 2) {
                Color.campoScuro
                    .frame(width: geometria.size.width * CGFloat(percentualeRovescio) / 100)
                Color.campo
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
