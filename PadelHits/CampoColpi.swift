//
//  CampoColpi.swift
//  PadelHits
//
//  Un campo diviso in due: rovescio a sinistra, dritto a destra, larghi quanto la loro percentuale.
//

import SwiftUI

struct CampoColpi: View {
    let sessione: SessionePadel

    var body: some View {
        GeometryReader { geometria in
            // Nessuna metà scende sotto il 28%, altrimenti la scritta non ci sta
            let quota = min(max(Double(sessione.percentualeRovescio) / 100, 0.28), 0.72)
            let larghezza = sessione.colpiTotali > 0 ? quota : 0.5

            HStack(spacing: 3) {
                meta("Rovescio", sessione.percentualeRovescio, sessione.rovescio, colore: .campoScuro)
                    .frame(width: (geometria.size.width - 3) * larghezza)
                meta("Dritto", sessione.percentualeDritto, sessione.dritto, colore: .campo)
            }
            .background(.white) // la linea del campo tra le due metà
        }
        .frame(height: 190)
        .padding(3)
        .background(.white)
        .overlay(Rectangle().stroke(Color.campo.opacity(0.3), lineWidth: 1))
    }

    private func meta(_ nome: String, _ percentuale: Int, _ colpi: Int, colore: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(percentuale)%")
                .font(.system(size: 40, weight: .heavy))
            Text(nome)
                .font(.subheadline.weight(.semibold))
            Text("\(colpi) colpi")
                .font(.caption)
        }
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(colore)
        .accessibilityElement(children: .combine)
    }
}
