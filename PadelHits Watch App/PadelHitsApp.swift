//
//  PadelHitsApp.swift
//  PadelHits Watch App
//
//  Created by Cristian Di Cillo on 26/03/26.
//

import SwiftUI

@main
struct PadelHits_Watch_AppApp: App {
    init() {
        // Attivo subito la connessione, per ricevere le conferme e ritentare gli invii
        _ = WatchConnectivityManager.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
