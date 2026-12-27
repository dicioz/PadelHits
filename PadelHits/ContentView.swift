//
//  ContentView.swift
//  PadelHits
//
//  Created by Cristian Di Cillo on 26/03/26.

import SwiftUI
import SwiftData

// I tre tab; la barra di sistema è già in Liquid Glass
struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView()
            }
            Tab("Partite", systemImage: "list.bullet") {
                PartiteView()
            }
            Tab("Profilo", systemImage: "person") {
                ProfiloView()
            }
        }
        .tint(.pallina)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: SessionePadel.self, inMemory: true)
}
