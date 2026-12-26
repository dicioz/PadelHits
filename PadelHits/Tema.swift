//
//  Tema.swift
//  PadelHits
//
//  Colori e formati dello stile "campo", usati da tutte le schermate dell'iPhone.
//

import SwiftUI

extension Color {
    static let campo = Color(red: 0x14 / 255, green: 0x52 / 255, blue: 0xB8 / 255)
    static let campoScuro = Color(red: 0x0A / 255, green: 0x23 / 255, blue: 0x58 / 255)
    static let pallina = Color(red: 0xD7 / 255, green: 0xF2 / 255, blue: 0x3A / 255)
    static let sfondo = Color(red: 0xEE / 255, green: 0xF2 / 255, blue: 0xF8 / 255)
    static let testoTenue = Color(red: 0x55 / 255, green: 0x62 / 255, blue: 0x7A / 255)
    static let cuore = Color(red: 0xD6 / 255, green: 0x26 / 255, blue: 0x3D / 255)
}

extension SessionePadel {
    private static let lettore: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd/MM/yy HH:mm" // lo stesso formato con cui viene salvato "orario"
        return formatter
    }()

    var data: Date? { Self.lettore.date(from: orario) }

    // es. "Sabato 26 dicembre"
    var titoloGiorno: String {
        guard let data else { return orario }
        let testo = data.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "it_IT")))
        return testo.prefix(1).uppercased() + testo.dropFirst()
    }

    var ora: String {
        data?.formatted(.dateTime.hour().minute().locale(Locale(identifier: "it_IT"))) ?? ""
    }

    // Percentuali intere che sommano a 100 (entrambe 0 se non ci sono colpi)
    var percentualeDritto: Int {
        colpiTotali > 0 ? Int((Double(dritto) / Double(colpiTotali) * 100).rounded()) : 0
    }

    var percentualeRovescio: Int {
        colpiTotali > 0 ? 100 - percentualeDritto : 0
    }
}

func durataLeggibile(_ secondi: Double) -> String {
    let totale = Int(secondi)
    if totale >= 3600 { return "\(totale / 3600)h \(totale % 3600 / 60)m" }
    if totale >= 60 { return "\(totale / 60)m" }
    return "\(totale)s"
}

// Riquadro bianco che contiene una sessione o un gruppo di dati
struct Riquadro: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 14))
    }
}

extension View {
    func riquadro() -> some View { modifier(Riquadro()) }
}
