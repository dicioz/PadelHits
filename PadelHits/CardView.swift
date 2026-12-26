//
//  CardView.swift
//  PadelHits
//
//  L'immagine per le storie (1080 × 1920) e il foglio da cui si condivide.
//

import SwiftUI
import UniformTypeIdentifiers

// La card è disegnata a 360 × 640 punti e resa a scala 3; il testo ha misure fisse
private struct CardStorie: View {
    let card: Card
    let giorno: String

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                Text(card.titolo)
                    .font(largo(18))
                Text(giorno)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.testoTenue)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 7)

            // La racchetta si prende lo spazio che resta
            Racchetta(percentualeDritto: card.percentualePunti ?? 0)
                .frame(maxWidth: 196, maxHeight: .infinity)
                .padding(.vertical, 16)

            if let percentuale = card.percentualePunti {
                HStack(spacing: 6) {
                    Circle().fill(Color.pallina).frame(width: 8, height: 8)
                    Text("\(percentuale)% dei punti vinti")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.testoTenue)
                }
            }

            Text(card.risultato)
                .font(largo(44))
                .monospacedDigit()
                .foregroundStyle(card.vinta ? Color.pallina : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .padding(.top, 2)

            if let dato = card.datoForte {
                Text(dato)
                    .font(largo(14))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Color.blocco, in: RoundedRectangle(cornerRadius: 17))
                    .padding(.top, 8)
            }

            Text("PadelHits")
                .font(largo(13))
                .padding(.top, 22)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        // Le storie coprono la parte alta e quella bassa: lì niente di importante
        .padding(.top, 76)
        .padding(.bottom, 80)
        .frame(width: 360, height: 640)
        .background { SfondoCampo() }
    }

    private func largo(_ punti: CGFloat) -> Font {
        .system(size: punti, weight: .heavy).width(.expanded)
    }
}

// Il PNG che si consegna al foglio di condivisione
struct ImmagineCard: Transferable {
    let dati: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.dati }
            .suggestedFileName("PadelHits.png")
    }
}

struct CondividiCardView: View {
    let sessione: SessionePadel

    @Environment(\.dismiss) private var dismiss
    @State private var immagine: UIImage?
    @State private var file: ImmagineCard?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let immagine, let file {
                    Image(uiImage: immagine)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .frame(maxHeight: .infinity)
                        .accessibilityLabel("Anteprima della card")

                    ShareLink(item: file, preview: SharePreview("La mia partita", image: Image(uiImage: immagine))) {
                        Label("Condividi", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .foregroundStyle(Color.blocco)
                            .frame(maxWidth: .infinity, minHeight: 36)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.pallina)
                } else {
                    ProgressView()
                        .frame(maxHeight: .infinity)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(Color.blocco)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .task { disegna() }
    }

    private func disegna() {
        let film = sessione.preparaFilm()
        let card = Card(durata: sessione.secondiTotali,
                        battitoMassimo: sessione.battitoMassimo,
                        film: film,
                        punti: sessione.partita?.punti ?? [])
        let giorno = "\(sessione.giornoBreve) \(sessione.mese)"
        let disegnatore = ImageRenderer(content: CardStorie(card: card, giorno: giorno))
        disegnatore.scale = 3
        disegnatore.isOpaque = true
        guard let resa = disegnatore.uiImage, let png = resa.pngData() else { return }
        immagine = resa
        file = ImmagineCard(dati: png)
    }
}
