//
//  ProfiloView.swift
//  PadelHits
//
//  La tessera del giocatore, i record e le impostazioni.
//

import SwiftUI
import SwiftData

struct ProfiloView: View {
    @Query private var sessioni: [SessionePadel]

    @AppStorage("nome") private var nome = ""
    @AppStorage("mano") private var mano = "" // "Destro" o "Mancino", vuoto se non scelto
    @AppStorage("lato") private var lato = "" // "destra" o "sinistra"

    @State private var mostraTessera = false
    @State private var mostraRegole = false
    @State private var mostraRaccolta = false
    @State private var regole = RegolePartita.salvate
    @State private var fileColpi = 0

    var body: some View {
        PaginaTab(titolo: "Profilo") {
            TitoloTab(testo: "Profilo")
            tessera
            if nome.isEmpty || mano.isEmpty || lato.isEmpty {
                Button {
                    mostraTessera = true
                } label: {
                    Text("Completa la tessera")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(Color.blocco)
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.glassProminent)
                .tint(.pallina)
            }
            if !sessioni.isEmpty {
                record
            }
            impostazioni
        }
        .sheet(isPresented: $mostraTessera) { ModificaTesseraView() }
        .sheet(isPresented: $mostraRegole, onDismiss: aggiorna) { RegoleView() }
        .sheet(isPresented: $mostraRaccolta, onDismiss: aggiorna) { RaccoltaColpiView() }
        .onAppear(perform: aggiorna)
    }

    private var gioco: String {
        switch (mano.isEmpty, lato.isEmpty) {
        case (false, false): "\(mano), gioca a \(lato)"
        case (false, true): mano
        case (true, false): "Gioca a \(lato)"
        case (true, true): "Mano e lato da scegliere"
        }
    }

    private var tessera: some View {
        let colpi = sessioni.reduce(0) { $0 + $1.colpiTotali }
        let dritti = sessioni.reduce(0) { $0 + $1.dritto }
        let secondi = sessioni.reduce(0.0) { $0 + $1.secondiTotali }
        let vinte = sessioni.filter { $0.vinta == true }.count
        let percentuale = colpi > 0 ? Int((Double(dritti) / Double(colpi) * 100).rounded()) : 0

        return Button {
            mostraTessera = true
        } label: {
            VStack(spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tessera giocatore")
                            .font(.largo(.footnote))
                            .foregroundStyle(Color.pallina)
                        Text(nome.isEmpty ? "Il tuo nome" : nome)
                            .font(.largo(.title))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        Text(gioco)
                            .font(.footnote)
                            .foregroundStyle(Color.testoTenue)
                    }
                    Spacer()
                    Racchetta(percentualeDritto: percentuale)
                        .frame(width: 90)
                }
                Line()
                    .stroke(.white.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                    .frame(height: 1)
                HStack {
                    Dato(etichetta: sessioni.count == 1 ? "partita" : "partite", valore: "\(sessioni.count)", grande: false)
                    Spacer()
                    Dato(etichetta: vinte == 1 ? "vinta" : "vinte", valore: "\(vinte)", grande: false)
                    Spacer()
                    Dato(etichetta: "in campo", valore: durataLeggibile(secondi), grande: false)
                }
            }
            .padding(18)
            .background(LinearGradient(colors: [Color.blocco, Color(esadecimale: 0x1A4FB0)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 26))
            .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(0.3)))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Modifica nome, mano e lato")
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var linea = Path()
            linea.move(to: CGPoint(x: rect.minX, y: rect.midY))
            linea.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            return linea
        }
    }

    private var record: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(sessioni.count == 1 ? "Primo record da battere" : "I tuoi record")
                .font(.largo(.subheadline))
                .foregroundStyle(.white)
                .padding(.bottom, 6)

            if let s = sessioni.max(by: { $0.colpiTotali < $1.colpiTotali }) {
                primato("Più colpi in una partita", "\(s.colpiTotali)", s)
            }
            if let s = sessioni.max(by: { $0.secondiTotali < $1.secondiTotali }) {
                Divider().overlay(Color.white.opacity(0.15))
                primato("Partita più lunga", durataLeggibile(s.secondiTotali), s)
            }
            if let s = sessioni.max(by: { ($0.battitoMassimo ?? 0) < ($1.battitoMassimo ?? 0) }),
               let massimo = s.battitoMassimo {
                Divider().overlay(Color.white.opacity(0.15))
                primato("Battito più alto", "\(massimo)", s)
            }
        }
        .blocco()
    }

    // Un record apre la partita in cui è stato fatto
    private func primato(_ nome: String, _ valore: String, _ sessione: SessionePadel) -> some View {
        NavigationLink {
            DettaglioSessioneView(sessione: sessione)
        } label: {
            voce(nome, valore)
        }
        .buttonStyle(.plain)
    }

    private var impostazioni: some View {
        VStack(spacing: 0) {
            Button { mostraRegole = true } label: {
                voce("Regole di gioco", regole.riassunto)
            }
            Divider().overlay(Color.white.opacity(0.15))
            Button { mostraTessera = true } label: {
                voce("Il tuo gioco", mano.isEmpty ? "Da scegliere" : gioco)
            }
            Divider().overlay(Color.white.opacity(0.15))
            Button { mostraRaccolta = true } label: {
                voce("Registrazione colpi", fileColpi == 0 ? "Nessun file" : "\(fileColpi) file")
            }
        }
        .buttonStyle(.plain)
        .blocco()
    }

    private func voce(_ nome: String, _ valore: String) -> some View {
        HStack(spacing: 8) {
            Text(nome)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white)
            Spacer()
            Text(valore)
                .font(.footnote)
                .foregroundStyle(Color.testoTenue)
                .multilineTextAlignment(.trailing)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.testoTenue)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private func aggiorna() {
        regole = RegolePartita.salvate
        let file = (try? FileManager.default.contentsOfDirectory(at: CartelleSessioni.raccolta, includingPropertiesForKeys: nil)) ?? []
        fileColpi = file.filter { $0.pathExtension == "csv" }.count
    }
}

private struct ModificaTesseraView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nome") private var nome = ""
    @AppStorage("mano") private var mano = ""
    @AppStorage("lato") private var lato = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Nome") {
                    TextField("Il tuo nome", text: $nome)
                        .textContentType(.givenName)
                }
                .listRowBackground(Color.blocco)

                Section("Il tuo gioco") {
                    Picker("Mano", selection: $mano) {
                        Text("Da scegliere").tag("")
                        Text("Destro").tag("Destro")
                        Text("Mancino").tag("Mancino")
                    }
                    Picker("Lato del campo", selection: $lato) {
                        Text("Da scegliere").tag("")
                        Text("Destra").tag("destra")
                        Text("Sinistra").tag("sinistra")
                    }
                }
                .listRowBackground(Color.blocco)
            }
            .scrollContentBackground(.hidden)
            .background { SfondoCampo() }
            .navigationTitle("La tua tessera")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fatto") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
