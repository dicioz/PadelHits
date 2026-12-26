//
//  PadelHitsApp.swift
//  PadelHits
//
//  Created by Cristian Di Cillo on 26/03/26.
//

import SwiftUI
import SwiftData

@main
struct PadelHitsApp: App {
    init() {
        // Attivata all'avvio, anche quando iOS apre l'app in background per un file in arrivo
        ConnectivityManager.shared.elaboraInSospeso()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // per preparare il database ad ospitare questi tipi di dati
        .modelContainer(Archivio.container)
    }
}
