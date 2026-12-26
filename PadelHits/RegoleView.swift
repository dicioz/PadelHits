//
//  RegoleView.swift
//  PadelHits
//
//  Regole del punteggio: si scelgono qui e vengono mandate al Watch.
//

import SwiftUI

struct RegoleView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var regole = RegolePartita.salvate

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Sul 40 pari", selection: $regole.parita) {
                        Text("Punto de oro").tag(RegolePartita.Parita.puntoDeOro)
                        Text("Vantaggi").tag(RegolePartita.Parita.vantaggi)
                        Text("Star point").tag(RegolePartita.Parita.starPoint)
                    }
                } header: {
                    Text("Game")
                } footer: {
                    Text(spiegazioneParita)
                }
                .listRowBackground(Color.blocco)

                Section {
                    Picker("Game per set", selection: $regole.gamePerSet) {
                        ForEach([4, 6, 9], id: \.self) { Text("\($0)").tag($0) }
                    }
                    Picker("Fine del set", selection: $regole.fineSet) {
                        Text("Tie-break").tag(RegolePartita.FineSet.tieBreak)
                        Text("Primo a \(regole.gamePerSet)").tag(RegolePartita.FineSet.primoArriva)
                        Text("Oltranza").tag(RegolePartita.FineSet.oltranza)
                    }
                } header: {
                    Text("Set")
                } footer: {
                    Text(spiegazioneSet)
                }
                .listRowBackground(Color.blocco)

                Section {
                    Picker("Partita", selection: $regole.numeroSet) {
                        Text("1 set").tag(1)
                        Text("Al meglio di 3").tag(3)
                        Text("Al meglio di 5").tag(5)
                        Text("Senza limite").tag(0)
                    }
                    if regole.numeroSet > 1 {
                        Picker("Set decisivo", selection: $regole.setDecisivo) {
                            Text("Set normale").tag(RegolePartita.SetDecisivo.normale)
                            Text("Tie-break a 7").tag(RegolePartita.SetDecisivo.tieBreak7)
                            Text("Super tie-break a 10").tag(RegolePartita.SetDecisivo.superTieBreak10)
                        }
                    }
                } header: {
                    Text("Partita")
                } footer: {
                    Text("Le regole arrivano al Watch da sole e valgono dalla prossima partita che inizi.")
                }
                .listRowBackground(Color.blocco)
            }
            .scrollContentBackground(.hidden)
            .background { SfondoCampo() }
            .navigationTitle("Regole")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fatto") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: regole) { _, nuove in
            UserDefaults.standard.set(nuove.dati, forKey: RegolePartita.chiave)
            ConnectivityManager.shared.aggiornaWatch()
        }
    }

    private var spiegazioneParita: String {
        switch regole.parita {
        case .puntoDeOro: "Un solo punto decide il game."
        case .vantaggi: "Serve vincere due punti di fila."
        case .starPoint: "Due vantaggi possibili, poi un solo punto decide."
        }
    }

    private var spiegazioneSet: String {
        let n = regole.gamePerSet
        return switch regole.fineSet {
        case .tieBreak: "Servono 2 game di scarto. Sul \(n)-\(n) si gioca il tie-break a 7, con 2 punti di scarto."
        case .primoArriva: "Vince chi arriva per primo a \(n) game, anche con un solo game di scarto."
        case .oltranza: "Si va avanti finché una coppia ha 2 game di scarto."
        }
    }
}

#Preview {
    RegoleView()
}
