//
//  Racchetta.swift
//  PadelHits
//
//  Usato sia dall'iPhone sia dal Watch, insieme ai colori.
//  La racchetta dell'icona: i fori gialli sono la quota di dritti, da destra;
//  quelli vuoti sono i rovesci.
//

import SwiftUI

extension Color {
    init(esadecimale: UInt32) {
        self.init(red: Double(esadecimale >> 16 & 0xFF) / 255,
                  green: Double(esadecimale >> 8 & 0xFF) / 255,
                  blue: Double(esadecimale & 0xFF) / 255)
    }

    static let pallina = Color(esadecimale: 0xD4EC4A)
    static let cuore = Color(esadecimale: 0xFF8E86)
    static let blocco = Color(esadecimale: 0x0B2A66)
    static let testoTenue = Color(esadecimale: 0xC6D6F7)
}

struct Racchetta: View {
    let percentualeDritto: Int
    var manico = true

    // Coordinate del disegno (le stesse dell'icona)
    private static let origine = CGPoint(x: -230, y: -265)
    private static let larghezza: CGFloat = 460

    private var altezza: CGFloat { manico ? 645 : 500 }

    // Fori a nido d'ape dentro il piatto, ordinati da destra a sinistra
    private static let fori: [CGPoint] = {
        var punti: [CGPoint] = []
        for riga in -6..<6 {
            let y = CGFloat(riga * 44 + 10)
            for colonna in -5..<6 {
                let x = CGFloat(colonna * 48 + (riga % 2 == 0 ? 0 : 24))
                let dentro = y < -40
                    ? pow(x / 185, 2) + pow((y + 40) / 180, 2) <= 1
                    : pow(x / 185, 2) + pow((y + 40) / 190, 2) <= 1 && y < 120
                if dentro { punti.append(CGPoint(x: x, y: y)) }
            }
        }
        return punti.sorted { $0.x != $1.x ? $0.x > $1.x : $0.y < $1.y }
    }()

    var body: some View {
        Canvas { contesto, dimensione in
            let scala = dimensione.width / Self.larghezza
            contesto.scaleBy(x: scala, y: scala)
            contesto.translateBy(x: -Self.origine.x, y: -Self.origine.y)

            let piatto = Self.piatto
            contesto.fill(piatto, with: .color(.white.opacity(0.07)))
            contesto.stroke(piatto, with: .color(.white), lineWidth: 7)

            let accesi = Int((Double(Self.fori.count) * Double(percentualeDritto) / 100).rounded())
            for (indice, foro) in Self.fori.enumerated() {
                if indice < accesi {
                    contesto.fill(cerchio(foro, raggio: 15), with: .color(.pallina))
                } else {
                    contesto.stroke(cerchio(foro, raggio: 14), with: .color(.white.opacity(0.85)), lineWidth: 3)
                }
            }

            if manico {
                var collo = Path()
                collo.move(to: CGPoint(x: -40, y: 225))
                collo.addLine(to: CGPoint(x: -30, y: 250))
                collo.addLine(to: CGPoint(x: 30, y: 250))
                collo.addLine(to: CGPoint(x: 40, y: 225))
                contesto.stroke(collo, with: .color(.white), style: StrokeStyle(lineWidth: 7, lineJoin: .round))
                let impugnatura = Path(roundedRect: CGRect(x: -30, y: 250, width: 60, height: 120), cornerRadius: 22)
                contesto.fill(impugnatura, with: .color(.white))
            }
        }
        .aspectRatio(Self.larghezza / altezza, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Racchetta: dritti \(percentualeDritto) per cento")
    }

    private func cerchio(_ centro: CGPoint, raggio: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: centro.x - raggio, y: centro.y - raggio, width: raggio * 2, height: raggio * 2))
    }

    private static var piatto: Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        var forma = Path()
        forma.move(to: p(0, -255))
        forma.addCurve(to: p(220, -40), control1: p(140, -255), control2: p(220, -160))
        forma.addCurve(to: p(70, 185), control1: p(220, 80), control2: p(130, 130))
        forma.addLine(to: p(40, 225))
        forma.addLine(to: p(-40, 225))
        forma.addLine(to: p(-70, 185))
        forma.addCurve(to: p(-220, -40), control1: p(-130, 130), control2: p(-220, 80))
        forma.addCurve(to: p(0, -255), control1: p(-220, -160), control2: p(-140, -255))
        forma.closeSubpath()
        return forma
    }
}
