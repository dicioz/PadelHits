//
//  RaccoltaColpiView.swift
//  PadelHits
//
//  Le registrazioni guidate arrivate dal Watch: si possono condividere o eliminare.
//

import SwiftUI

struct RaccoltaColpiView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var registrazioni: [Registrazione] = []
    @State private var confermaEliminazione = false

    // Il nome del file è "colpi_<persona>_<tipo>_<ora>.csv"
    private struct Registrazione: Identifiable {
        let url: URL
        let persona: String
        let tipo: String
        let data: Date
        let contati: Int? // nil se la registrazione si è interrotta

        var id: URL { url }

        init?(_ url: URL) {
            let parti = url.deletingPathExtension().lastPathComponent.split(separator: "_").map(String.init)
            guard parti.count == 4, parti[0] == "colpi", let secondi = Double(parti[3]) else { return nil }
            self.url = url
            persona = parti[1]
            tipo = parti[2]
            data = Date(timeIntervalSince1970: secondi)
            let ultima = (try? String(contentsOf: url, encoding: .utf8))?.split(separator: "\n").last
            contati = ultima.flatMap { $0.hasPrefix("contati,") ? Int($0.dropFirst(8)) : nil }
        }

        var nome: String {
            switch tipo {
            case "dritto": "Dritto"
            case "rovescio": "Rovescio"
            case "sopratesta": "Sopra la testa"
            default: "Nessun colpo"
            }
        }

        var quantita: String {
            guard let contati else { return "interrotta" }
            return tipo == "nocolpo" ? "\(contati) sec" : "\(contati) colpi"
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if registrazioni.isEmpty {
                    Text("Sul Watch tocca \u{201C}Registra colpi\u{201D}: le registrazioni arrivano qui.")
                        .listRowBackground(Color.blocco)
                } else {
                    Section {
                        ForEach(registrazioni) { registrazione in
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(registrazione.nome).font(.headline)
                                    Spacer()
                                    Text(registrazione.quantita).monospacedDigit()
                                }
                                Text("Persona \(registrazione.persona), \(registrazione.data.formatted(.dateTime.day().month().hour().minute().locale(Locale(identifier: "it_IT"))))")
                                    .font(.footnote)
                                    .foregroundStyle(Color.testoTenue)
                            }
                        }
                        .onDelete { indici in
                            for i in indici { try? FileManager.default.removeItem(at: registrazioni[i].url) }
                            aggiorna()
                        }
                    }
                    .listRowBackground(Color.blocco)

                    Section {
                        ShareLink("Condividi tutte", items: registrazioni.map(\.url))
                        Button("Elimina tutte", role: .destructive) { confermaEliminazione = true }
                    }
                    .listRowBackground(Color.blocco)
                }
            }
            .scrollContentBackground(.hidden)
            .background { SfondoCampo() }
            .navigationTitle("Colpi registrati")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fatto") { dismiss() }
                }
            }
            .confirmationDialog("Eliminare tutte le registrazioni?", isPresented: $confermaEliminazione) {
                Button("Elimina tutte", role: .destructive) {
                    for registrazione in registrazioni { try? FileManager.default.removeItem(at: registrazione.url) }
                    aggiorna()
                }
            }
            .refreshable { aggiorna() }
            .onAppear { aggiorna() }
        }
        .preferredColorScheme(.dark)
    }

    private func aggiorna() {
        let file = (try? FileManager.default.contentsOfDirectory(at: CartelleSessioni.raccolta, includingPropertiesForKeys: nil)) ?? []
        registrazioni = file.compactMap { Registrazione($0) }.sorted { $0.data > $1.data }
    }
}

#Preview {
    RaccoltaColpiView()
}
