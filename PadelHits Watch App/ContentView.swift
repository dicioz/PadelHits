import SwiftUI

struct ContentView: View {
    @ObservedObject private var recorder = SessionRecorder.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var confermaEliminazione = false
    @State private var pagina = 0 // 0 = battito e tempo, 1 = punteggio
    @AppStorage(RegolePartita.chiave) private var datiRegole = Data()
    @AppStorage("percentualeDritto") private var percentualeDritto = 0 // ultima partita, arriva dall'iPhone

    var body: some View {
        NavigationStack {
            Group {
                if recorder.isRecording {
                    // Come in Allenamento: scorrendo a sinistra si trova il punteggio
                    TabView(selection: $pagina) {
                        scorrevole { inPartita }
                            .tag(0)
                        paginaPunteggio
                            .tag(1)
                    }
                    .tabViewStyle(.page)
                } else {
                    scorrevole { pronto }
                }
            }
            // Sfondo fino ai bordi dello schermo, anche dietro l'ora
            .containerBackground(for: .navigation) {
                LinearGradient(colors: [Color(esadecimale: 0x1668E3), Color(esadecimale: 0x08245C)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .confirmationDialog("Eliminare le sessioni non ancora inviate?", isPresented: $confermaEliminazione) {
            Button("Elimina", role: .destructive) {
                recorder.eliminaTutti()
            }
        }
        .onAppear {
            // Chiede il permesso HealthKit in anticipo, così la prima registrazione
            // può avviare subito la workout session per l'extended runtime.
            WorkoutSessionManager.shared.requestAuthorization()
        }
        .onChange(of: scenePhase) { _, fase in
            if fase == .active {
                recorder.aggiornaFile()
                WatchConnectivityManager.shared.inviaInSospeso()
            }
        }
    }

    private func scorrevole(@ViewBuilder _ contenuto: () -> some View) -> some View {
        ScrollView {
            VStack(spacing: 10) {
                contenuto()

                // Sessioni non ancora arrivate sull'iPhone
                if !recorder.fileInAttesa.isEmpty {
                    daInviare
                }
            }
            .padding(.horizontal, 8)
        }
    }

    private var paginaPunteggio: some View {
        let punteggio = recorder.punteggio
        return VStack(spacing: 6) {
            Text(intestazione(punteggio))
                .font(.footnote.weight(.bold))
                .foregroundStyle(punteggio.avviso == nil ? Color.testoTenue : Color.pallina)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            if punteggio.proponeDiContinuare {
                sceltaFinePartita(punteggio)
            } else if punteggio.finita, let vincitore = punteggio.vincitore {
                VStack(spacing: 4) {
                    Text(vincitore == 0 ? "Vinta" : "Persa")
                        .font(.system(.title2, weight: .heavy).width(.expanded))
                        .foregroundStyle(vincitore == 0 ? Color.pallina : .white)
                    Text(punteggio.risultato)
                        .font(.headline.monospacedDigit())
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.blocco, in: RoundedRectangle(cornerRadius: 24))
            } else {
                HStack(spacing: 6) {
                    tasto("Noi", punteggio, squadra: 0)
                    tasto("Loro", punteggio, squadra: 1)
                }
            }

            Button("Annulla punto", systemImage: "arrow.uturn.backward") {
                recorder.annullaPunto()
            }
            .buttonStyle(.plain)
            .font(.footnote)
            .foregroundStyle(Color.testoTenue)
            .frame(minHeight: 30)
            .disabled(!recorder.puoAnnullare)
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 14) // i pallini delle pagine
    }

    private func sceltaFinePartita(_ punteggio: Punteggio) -> some View {
        VStack(spacing: 6) {
            Text(punteggio.risultato)
                .font(.headline.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Button {
                recorder.continuaAContare()
            } label: {
                Text("Continua a contare")
                    .fontWeight(.heavy)
                    .foregroundStyle(Color(esadecimale: 0x08245C))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(.pallina)

            // Come "Termina": chiude la registrazione e salva la sessione
            Button {
                recorder.stop()
            } label: {
                Text("Finisci partita")
                    .fontWeight(.heavy)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
        }
        .frame(maxHeight: .infinity)
    }

    // es. "Set 2: 4-3" con i set già vinti, oppure l'avviso del punto decisivo
    private func intestazione(_ punteggio: Punteggio) -> String {
        if punteggio.proponeDiContinuare { return punteggio.vincitore == 0 ? "Partita vinta" : "Partita persa" }
        if punteggio.finita { return "Partita finita" }
        if let avviso = punteggio.avviso {
            return punteggio.inTieBreak ? avviso : "\(avviso), game \(punteggio.game[0])-\(punteggio.game[1])"
        }
        return "Set \(punteggio.setChiusi.count + 1), game \(punteggio.game[0])-\(punteggio.game[1])"
    }

    private func tasto(_ nome: String, _ punteggio: Punteggio, squadra: Int) -> some View {
        Button {
            recorder.segnaPunto(nostro: squadra == 0)
        } label: {
            VStack(spacing: 0) {
                Text(nome)
                    .font(.headline)
                Text(punteggio.etichetta(squadra))
                    .font(.system(size: 46, weight: .heavy).width(.expanded).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("\(punteggio.setVinti[squadra]) set")
                    .font(.caption2)
                    .opacity(0.75)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(squadra == 0 ? Color(esadecimale: 0x08245C) : .white)
            .background(squadra == 0 ? Color.pallina : Color.blocco, in: RoundedRectangle(cornerRadius: 24))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Punto a \(nome), ora \(punteggio.etichetta(squadra))")
    }

    @ViewBuilder
    private var pronto: some View {
        Racchetta(percentualeDritto: percentualeDritto)
            .frame(height: 96)

        // "Salvato" o un errore; "Pronto" non serve scriverlo
        if recorder.statusMessage != "Pronto" {
            Text(recorder.statusMessage)
                .font(.caption2)
                .multilineTextAlignment(.center)
        }

        Button {
            pagina = 0
            recorder.start()
        } label: {
            Text("Inizia partita")
                .fontWeight(.heavy)
                .foregroundStyle(Color(esadecimale: 0x08245C))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .tint(.pallina)

        // Registrazione guidata, per insegnare i colpi al modello
        NavigationLink {
            RaccoltaView()
        } label: {
            Text("Registra colpi")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)

        // Le regole ricevute dall'iPhone, per controllarle prima di iniziare
        Text((RegolePartita.leggi(datiRegole) ?? RegolePartita()).riassunto)
            .font(.caption2)
            .foregroundStyle(Color.testoTenue)
            .multilineTextAlignment(.center)
    }

    @ViewBuilder
    private var inPartita: some View {
        Text(recorder.inizio, style: .timer)
            .font(.system(.title3, weight: .heavy).width(.expanded).monospacedDigit())
            .foregroundStyle(Color.pallina)
            .frame(maxWidth: .infinity)
            .multilineTextAlignment(.center)

        VStack(spacing: 0) {
            Text(recorder.battito.map(String.init) ?? "--")
                .font(.system(size: 54, weight: .heavy).width(.expanded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text("battiti al minuto")
                .font(.caption2)
                .foregroundStyle(Color.testoTenue)
        }
        .accessibilityElement(children: .combine)

        Button {
            recorder.stop()
        } label: {
            Text("Termina")
                .fontWeight(.heavy)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)

        // Conferma che i sensori stanno scrivendo, o segnala l'errore
        Text(recorder.statusMessage == "Registrazione..." ? "\(recorder.sampleCount) campioni" : recorder.statusMessage)
            .font(.caption2)
            .foregroundStyle(Color.testoTenue)
    }

    private var daInviare: some View {
        VStack(spacing: 8) {
            Text("Da inviare: \(recorder.fileInAttesa.count)")
                .font(.caption)

            // Condividi singolo file
            ForEach(Array(recorder.fileInAttesa.enumerated()), id: \.element) { i, url in
                let nome = url.lastPathComponent.hasPrefix("colpi_") ? "Colpi \(i + 1)" : "Sessione \(i + 1)"
                ShareLink(item: url, preview: SharePreview(nome)) {
                    Text(nome)
                        .font(.caption2)
                }
            }

            Button("Elimina tutti") {
                confermaEliminazione = true
            }
            .font(.caption2)
            .foregroundStyle(Color.cuore)
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(Color.blocco, in: RoundedRectangle(cornerRadius: 18))
    }
}
