//
//  RaccoltaView.swift
//  PadelHits Watch App
//
//  Schermata guidata per registrare i colpi.
//

import SwiftUI

struct RaccoltaView: View {
    @ObservedObject private var raccolta = RaccoltaRecorder.shared
    @AppStorage("personaRaccolta") private var persona = 1

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                switch raccolta.fase {
                case .scelta: scelta
                case .registra(let tipo): registra(tipo)
                case .conferma(let tipo): conferma(tipo)
                }

                if let errore = raccolta.errore {
                    Text(errore)
                        .font(.caption2)
                        .foregroundStyle(Color.cuore)
                }
            }
            .padding(.horizontal, 8)
        }
        .navigationBarBackButtonHidden(raccolta.fase != .scelta)
        .containerBackground(for: .navigation) {
            LinearGradient(colors: [Color(esadecimale: 0x1668E3), Color(esadecimale: 0x08245C)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .onAppear {
            WorkoutSessionManager.shared.requestAuthorization()
        }
    }

    @ViewBuilder
    private var scelta: some View {
        Text("Watch al polso della mano con cui giochi.")
            .font(.footnote)
            .multilineTextAlignment(.center)

        ForEach(TipoColpo.allCases) { tipo in
            Button {
                raccolta.inizia(tipo, persona: persona)
            } label: {
                VStack(spacing: 1) {
                    Text(tipo.nome)
                        .fontWeight(.heavy)
                    Text(tipo.avanzamento(raccolta.fatti(tipo, persona: persona)))
                        .font(.caption2)
                        .foregroundStyle(Color.testoTenue)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .accessibilityHint(tipo.consegna)
        }

        // Ogni persona che presta i suoi colpi ha un numero diverso
        Picker("Chi gioca", selection: $persona) {
            ForEach(1...20, id: \.self) { Text("Persona \($0)").tag($0) }
        }
        .pickerStyle(.navigationLink)
    }

    @ViewBuilder
    private func registra(_ tipo: TipoColpo) -> some View {
        Text(tipo.nome)
            .font(.headline)
            .foregroundStyle(Color.pallina)
        Text(tipo.avanzamento(raccolta.valore))
            .font(.system(size: 34, weight: .heavy).width(.expanded).monospacedDigit())
            .lineLimit(1)
            .minimumScaleFactor(0.5)

        Button {
            raccolta.ferma()
        } label: {
            Text("Fatto")
                .fontWeight(.heavy)
                .foregroundStyle(Color(esadecimale: 0x08245C))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .tint(.pallina)

        Text(tipo.consegna)
            .font(.caption2)
            .foregroundStyle(Color.testoTenue)
            .multilineTextAlignment(.center)
    }

    @ViewBuilder
    private func conferma(_ tipo: TipoColpo) -> some View {
        Text(tipo.nome)
            .font(.headline)
            .foregroundStyle(Color.pallina)
        Text(tipo == .nocolpo ? "Registrati \(raccolta.valore) secondi" : "Contati \(raccolta.valore) colpi")
            .font(.footnote)

        Button {
            raccolta.salva()
        } label: {
            Text("Salva")
                .fontWeight(.heavy)
                .foregroundStyle(Color(esadecimale: 0x08245C))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .tint(.pallina)

        Button(role: .destructive) {
            raccolta.scarta()
        } label: {
            Text("Scarta")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
    }
}
