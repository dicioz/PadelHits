import SwiftUI

struct ContentView: View {
    @ObservedObject private var recorder = SessionRecorder.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var confermaEliminazione = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {

                // Status
                Text(recorder.statusMessage)
                    .font(.caption2)
                    .foregroundColor(recorder.isRecording ? .red : .green)

                // Durata e battito dal vivo
                if recorder.isRecording {
                    Text(recorder.inizio, style: .timer)
                        .font(.title2.monospacedDigit())
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 6) {
                        Image(systemName: "heart.fill")
                            .foregroundColor(.red)
                        Text(recorder.battito.map(String.init) ?? "--")
                            .font(.title.monospacedDigit())
                            .fontWeight(.bold)
                        Text("bpm")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }

                // Pulsante REC / STOP
                Button {
                    recorder.isRecording ? recorder.stop() : recorder.start()
                } label: {
                    HStack {
                        Circle()
                            .fill(recorder.isRecording ? Color.red : Color.green)
                            .frame(width: 10, height: 10)
                        Text(recorder.isRecording ? "STOP" : "REC")
                            .fontWeight(.bold)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
                .background(
                    recorder.isRecording ? Color.red.opacity(0.15) : Color.green.opacity(0.15)
                )
                .cornerRadius(20)

                if recorder.isRecording {
                    Text("\(recorder.sampleCount) campioni")
                        .font(.caption2)
                        .foregroundColor(.gray)
                }

                // Sessioni non ancora arrivate sull'iPhone
                if !recorder.fileInAttesa.isEmpty {
                    Divider()

                    Text("Da inviare: \(recorder.fileInAttesa.count)")
                        .font(.caption)
                        .foregroundColor(.gray)

                    // Condividi singolo file
                    ForEach(Array(recorder.fileInAttesa.enumerated()), id: \.element) { i, url in
                        ShareLink(
                            item: url,
                            preview: SharePreview("Sessione \(i + 1)")
                        ) {
                            Text("Sessione \(i + 1)")
                                .font(.caption2)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.15))
                                .cornerRadius(10)
                        }
                    }

                    // Elimina tutti
                    Button("Elimina tutti") {
                        confermaEliminazione = true
                    }
                    .font(.caption2)
                    .foregroundColor(.red)
                }
            }
            .padding()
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
}
