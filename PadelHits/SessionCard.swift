import SwiftUI

struct SessionCard: View {
    var titolo: String
    var dataOra: String
    var durata: String
    var colpiTotali: Int
    var colpiDritto: Int
    var colpiRovescio: Int
    var battitoMedio: Int? = nil
    var battitoMassimo: Int? = nil
    // var colpiVibora: Int
    
    // calcola il colpo con il valore massimo per proporzionare le barre
    //private var maxColpi: Int {
      //  max(colpiDritto, colpiRovescio)
    //}
    
    var body: some View {
        VStack (spacing: 24) {
            HStack (alignment: .top) {
                VStack (alignment: .leading) {
                    Text(titolo)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                    Text(dataOra)
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                }
                Spacer()

                VStack (alignment: .trailing, spacing: 6) {
                    Text(durata)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.3))
                        .clipShape(Capsule())

                    // Numero totale di colpi della singola sessione
                    Text("\(colpiTotali) colpi")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.3))
                        .clipShape(Capsule())
                }
            }
            VStack (spacing: 16){
                StatRow(etichetta: "Dritto", valore: colpiDritto, massimo: 100, colore: .blue)
                StatRow(etichetta: "Rovescio", valore: colpiRovescio, massimo: 100, colore: .green)
                //StatRow(etichetta: "Vibora", valore: colpiVibora, massimo: maxColpi, colore: .orange)
            }
            if let battitoMedio, let battitoMassimo {
                Label("Media \(battitoMedio) · Max \(battitoMassimo) bpm", systemImage: "heart.fill")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(20)
        .background(Color(UIColor.darkGray).opacity(0.8))
        .cornerRadius(20)
    }
}
