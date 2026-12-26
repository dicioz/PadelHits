import SwiftUI

struct ContentView: View {
    @ObservedObject private var recorder = SessionRecorder.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var confermaEliminazione = false
    @AppStorage("percentualeDritto") private var percentualeDritto = 0 // ultima partita, arriva dall'iPhone

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    if recorder.isRecording {
                        inPartita
                    } else {
                        pronto
                    }

                    // Sessioni non ancora arrivate sull'iPhone
                    if !recorder.fileInAttesa.isEmpty {
                        daInviare
                    }
                }
                .padding(.horizontal, 8)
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
            recorder.start()
        } label: {
            Text("Inizia partita")
                .fontWeight(.heavy)
                .foregroundStyle(Color(esadecimale: 0x08245C))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .tint(.pallina)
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
                ShareLink(item: url, preview: SharePreview("Sessione \(i + 1)")) {
                    Text("Sessione \(i + 1)")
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
