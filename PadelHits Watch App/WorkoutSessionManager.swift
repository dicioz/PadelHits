//
//  WorkoutSessionManager.swift
//  PadelHits Watch App
//
//  Gestisce la HKWorkoutSession della partita. Finché è attiva, watchOS tiene l'app
//  in esecuzione anche a schermo spento / Always-On Display, quindi CMMotionManager
//  continua a consegnare i campioni, e il Watch misura di continuo il battito.
//  L'allenamento non viene salvato in Salute.
//

import Foundation
import HealthKit

class WorkoutSessionManager: NSObject, HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    static let shared = WorkoutSessionManager()

    private let healthStore = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    // Chiede il permesso HealthKit una sola volta. Va invocata all'avvio dell'app
    // così che il prompt appaia prima della prima registrazione.
    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        // Scrittura degli allenamenti per avviare la sessione, lettura del battito.
        let typesToShare: Set = [HKObjectType.workoutType()]
        let typesToRead: Set<HKObjectType> = [HKQuantityType(.heartRate)]
        healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead) { success, error in
            if let error = error {
                print("Autorizzazione HealthKit fallita: \(error.localizedDescription)")
            }
        }
    }

    // Avvia la workout session e la lettura del battito.
    func start() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        guard session == nil else { return }

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .tennis // il padel non ha un tipo dedicato: tennis è il più vicino
        configuration.locationType = .outdoor

        do {
            let newSession = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
            newSession.delegate = self
            let newBuilder = newSession.associatedWorkoutBuilder()
            newBuilder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: configuration)
            newBuilder.delegate = self
            session = newSession
            builder = newBuilder

            let inizio = Date()
            newSession.startActivity(with: inizio)
            newBuilder.beginCollection(withStart: inizio) { @Sendable _, error in
                if let error = error {
                    print("Impossibile leggere il battito: \(error.localizedDescription)")
                }
            }
        } catch {
            print("Impossibile avviare la HKWorkoutSession: \(error.localizedDescription)")
        }
    }

    // Termina la workout session quando la registrazione si ferma.
    func stop() {
        guard let session = session else { return }
        session.end()
        builder?.discardWorkout() // l'allenamento non va salvato in Salute
        builder = nil
        self.session = nil
    }

    // MARK: - HKWorkoutSessionDelegate (metodi obbligatori)

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession,
                        didChangeTo toState: HKWorkoutSessionState,
                        from fromState: HKWorkoutSessionState,
                        date: Date) {}

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        print("HKWorkoutSession errore: \(error.localizedDescription)")
    }

    // MARK: - HKLiveWorkoutBuilderDelegate

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let tipo = HKQuantityType(.heartRate)
        guard collectedTypes.contains(tipo),
              let statistiche = workoutBuilder.statistics(for: tipo),
              let ultimo = statistiche.mostRecentQuantity(),
              let intervallo = statistiche.mostRecentQuantityDateInterval() else { return }

        let bpm = Int(ultimo.doubleValue(for: HKUnit.count().unitDivided(by: .minute())).rounded())
        let timestamp = intervallo.end.timeIntervalSince1970
        Task { @MainActor in
            SessionRecorder.shared.nuovoBattito(bpm, timestamp: timestamp)
        }
    }

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
