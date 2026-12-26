//
//  Tema.swift
//  PadelHits
//
//  Colori, sfondo, blocchi e formati usati da tutte le schermate dell'iPhone.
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

extension Font {
    // Titoli e numeri: carattere di sistema, pesante e largo (segue il testo dinamico)
    static func largo(_ stile: Font.TextStyle) -> Font {
        .system(stile, weight: .heavy).width(.expanded)
    }
}

// Il blu dell'icona, con due righe di campo appena visibili
struct SfondoCampo: View {
    var body: some View {
        LinearGradient(stops: [
            .init(color: Color(esadecimale: 0x1668E3), location: 0),
            .init(color: Color(esadecimale: 0x10479F), location: 0.38),
            .init(color: Color(esadecimale: 0x08245C), location: 1),
        ], startPoint: .topLeading, endPoint: .bottomTrailing)
        .overlay {
            Canvas { contesto, dimensione in
                var righe = Path()
                righe.move(to: CGPoint(x: -20, y: dimensione.height * 0.72))
                righe.addLine(to: CGPoint(x: dimensione.width + 20, y: dimensione.height * 0.64))
                righe.move(to: CGPoint(x: dimensione.width * 0.5, y: dimensione.height * 0.68))
                righe.addLine(to: CGPoint(x: dimensione.width * 0.6, y: dimensione.height + 20))
                contesto.stroke(righe, with: .color(.white.opacity(0.1)), lineWidth: 3)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

extension View {
    // Blocco scuro che contiene un gruppo di dati
    func blocco() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.blocco, in: RoundedRectangle(cornerRadius: 22))
    }
}

// Un numero grande con la sua etichetta; il pallino lo collega ai fori della racchetta
struct Dato: View {
    let etichetta: String
    let valore: String
    var pallino: Color? = nil
    var vuoto = false
    var grande = true

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 7) {
                if let pallino {
                    Circle()
                        .strokeBorder(pallino, lineWidth: vuoto ? 2 : 6)
                        .frame(width: 12, height: 12)
                }
                Text(etichetta)
                    .font(.subheadline)
                    .foregroundStyle(Color.testoTenue)
            }
            Text(valore)
                .font(.largo(grande ? .title : .title3))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .accessibilityElement(children: .combine)
    }
}

extension SessionePadel {
    private static let lettore: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd/MM/yy HH:mm" // lo stesso formato con cui viene salvato "orario"
        return formatter
    }()

    private static let italiano = Locale(identifier: "it_IT")

    // Momento in cui è finita la partita (è quello salvato in "orario")
    var data: Date? { Self.lettore.date(from: orario) }

    var inizio: Date? { data?.addingTimeInterval(-secondiTotali) }

    var giornoSettimana: String {
        guard let inizio else { return orario }
        return maiuscola(inizio.formatted(.dateTime.weekday(.wide).locale(Self.italiano)))
    }

    // es. "Sabato 26"
    var giornoBreve: String {
        guard let inizio else { return orario }
        return "\(giornoSettimana) \(Calendar.current.component(.day, from: inizio))"
    }

    var mese: String {
        inizio?.formatted(.dateTime.month(.wide).locale(Self.italiano)) ?? ""
    }

    var oraInizio: String {
        inizio?.formatted(.dateTime.hour().minute().locale(Self.italiano)) ?? ""
    }

    // Percentuali intere che sommano a 100 (entrambe 0 se non ci sono colpi)
    var percentualeDritto: Int {
        colpiTotali > 0 ? Int((Double(dritto) / Double(colpiTotali) * 100).rounded()) : 0
    }

    var percentualeRovescio: Int {
        colpiTotali > 0 ? 100 - percentualeDritto : 0
    }

    private func maiuscola(_ testo: String) -> String {
        testo.prefix(1).uppercased() + testo.dropFirst()
    }
}

func durataLeggibile(_ secondi: Double) -> String {
    let totale = Int(secondi)
    if totale >= 3600 { return "\(totale / 3600)h \(totale % 3600 / 60)m" }
    if totale >= 60 { return "\(totale / 60)m" }
    return "\(totale)s"
}
