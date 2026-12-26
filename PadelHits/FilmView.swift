//
//  FilmView.swift
//  PadelHits
//
//  Il film a tutto schermo: punteggio, frase del momento, battito e la linea del cuore
//  su cui si scorre col dito.
//

import SwiftUI

struct FilmView: View {
    let film: Film

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var menoMovimento

    @State private var ora = 0.0 // secondi della partita
    @State private var inRiproduzione = false
    @State private var sosta = 0.0 // secondi veri di pausa sul momento chiave
    @State private var finale = false

    private static let durataFilm = 26.0 // senza contare le soste
    private static let durataSosta = 2.2

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("minuto \(minuto(ora)) di \(minuto(film.durata))")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(Color.testoTenue)
                Spacer()
                Button("Chiudi il film", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
            }

            if let punteggio = film.punteggio(a: ora) {
                tabellone(punteggio)
            }

            Spacer(minLength: 0)

            Text(momento.frase)
                .font(.largo(.title))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 120, alignment: .bottomLeading)
                .contentTransition(.opacity)
                .animation(.easeOut(duration: 0.4), value: momento.frase)

            if let bpm = film.bpm(a: ora) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(bpm)")
                        .font(.system(size: 80, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(Color.cuore)
                    Text("bpm")
                        .foregroundStyle(Color.testoTenue)
                }
                .accessibilityElement(children: .combine)
            }

            Spacer(minLength: 0)

            traccia
                .frame(height: 180)

            if !film.game.isEmpty {
                legenda
            }
            comandi
        }
        .padding(20)
        .background { SfondoCampo() }
        .overlay { if finale { riepilogo } }
        .preferredColorScheme(.dark)
        .onAppear {
            sosta = Self.durataSosta
            inRiproduzione = !menoMovimento
        }
        .task(id: inRiproduzione) { await riproduci() }
    }

    private var momento: Film.Momento {
        film.momenti.last { $0.secondi <= ora + 0.5 } ?? Film.Momento(secondi: 0, frase: "Si comincia.", priorita: 0)
    }

    private func minuto(_ secondi: Double) -> Int { Int((secondi / 60).rounded()) }

    // MARK: - Riproduzione

    private func riproduci() async {
        guard inRiproduzione else { return }
        let orologio = ContinuousClock()
        var precedente = orologio.now
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(16))
            if Task.isCancelled { return }
            let adesso = orologio.now
            let passato = min(0.05, (adesso - precedente) / .seconds(1))
            precedente = adesso

            if sosta > 0 {
                sosta -= passato
                continue
            }
            if ora >= film.durata {
                inRiproduzione = false
                finale = true
                return
            }
            var prossimo = ora + passato * film.durata / Self.durataFilm
            // Ci si ferma sul momento chiave, se lo si sta per superare
            if let chiave = film.momenti.first(where: { $0.secondi > ora + 0.5 && $0.secondi <= prossimo }) {
                prossimo = chiave.secondi
                sosta = Self.durataSosta
            }
            ora = min(film.durata, prossimo)
        }
    }

    private func avviaOFerma() {
        if !inRiproduzione, ora >= film.durata { ricomincia() } else { inRiproduzione.toggle() }
    }

    private func ricomincia() {
        finale = false
        ora = 0
        sosta = Self.durataSosta
        inRiproduzione = true
    }

    private func vai(_ secondi: Double) {
        inRiproduzione = false
        finale = false
        sosta = 0
        ora = min(film.durata, max(0, secondi))
    }

    // MARK: - Pezzi

    private func tabellone(_ punteggio: Punteggio) -> some View {
        // Con i set liberi possono essere tanti: si vedono gli ultimi
        let previsti = film.regole?.numeroSet ?? 0
        let totale = max(previsti, punteggio.setChiusi.count + (punteggio.finita ? 0 : 1))
        let colonne = Array(max(0, totale - 5)..<totale)

        return Grid(horizontalSpacing: 16, verticalSpacing: 4) {
            GridRow {
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                ForEach(colonne, id: \.self) { Text("\($0 + 1)°") }
                Text("punti")
            }
            .font(.caption)
            .foregroundStyle(Color.testoTenue)

            ForEach(0..<2, id: \.self) { squadra in
                GridRow {
                    Text(squadra == 0 ? "Noi" : "Loro")
                        .font(.largo(.headline))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(colonne, id: \.self) { set in
                        casella(punteggio, set: set, squadra: squadra)
                    }
                    Text(punteggio.etichetta(squadra))
                        .font(.largo(.title))
                        .foregroundStyle(.white)
                        .frame(minWidth: 62)
                        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .blocco()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func casella(_ punteggio: Punteggio, set: Int, squadra: Int) -> some View {
        if set < punteggio.setChiusi.count {
            let chiuso = punteggio.setChiusi[set]
            Text("\(chiuso[squadra])")
                .font(.largo(.title))
                .foregroundStyle(chiuso[squadra] > chiuso[1 - squadra] ? Color.pallina : Color.testoTenue.opacity(0.7))
        } else {
            Text(set == punteggio.setChiusi.count && !punteggio.finita ? "\(punteggio.game[squadra])" : " ")
                .font(.largo(.title))
                .foregroundStyle(.white)
        }
    }

    private var traccia: some View {
        GeometryReader { spazio in
            Canvas { contesto, dimensione in
                disegna(contesto, dimensione)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { tocco in
                vai((tocco.location.x - 8) / max(1, spazio.size.width - 16) * film.durata)
            })
        }
        .accessibilityElement()
        .accessibilityLabel("Momento della partita")
        .accessibilityValue("minuto \(minuto(ora))")
        .accessibilityAdjustableAction { verso in
            vai(ora + (verso == .increment ? 60 : -60))
        }
    }

    private func disegna(_ contesto: GraphicsContext, _ dimensione: CGSize) {
        let minimo = film.battito.map(\.bpm).min() ?? 0
        let massimo = film.massimo ?? 0
        let ampiezza = Double(massimo - minimo + 8)

        func x(_ secondi: Double) -> CGFloat { 8 + secondi / film.durata * (dimensione.width - 16) }
        // Senza battito i game stanno su una linea a metà
        func y(_ secondi: Double) -> CGFloat {
            guard let bpm = film.bpm(a: secondi) else { return dimensione.height / 2 }
            return dimensione.height - 14 - Double(bpm - minimo + 4) / ampiezza * (dimensione.height - 30)
        }

        var tutta = Path()
        var percorsa = Path()
        if film.battito.isEmpty {
            tutta.move(to: CGPoint(x: x(0), y: dimensione.height / 2))
            tutta.addLine(to: CGPoint(x: x(film.durata), y: dimensione.height / 2))
            percorsa.move(to: CGPoint(x: x(0), y: dimensione.height / 2))
            percorsa.addLine(to: CGPoint(x: x(ora), y: dimensione.height / 2))
        } else {
            for (indice, campione) in film.battito.enumerated() {
                let punto = CGPoint(x: x(campione.secondi), y: y(campione.secondi))
                if indice == 0 { tutta.move(to: punto) } else { tutta.addLine(to: punto) }
                if campione.secondi <= ora {
                    if percorsa.isEmpty { percorsa.move(to: punto) } else { percorsa.addLine(to: punto) }
                }
            }
        }
        contesto.stroke(tutta, with: .color(.white.opacity(0.14)), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
        contesto.stroke(percorsa, with: .color(.cuore), style: StrokeStyle(lineWidth: 3, lineJoin: .round))

        // Un tratto per ogni set, sotto la linea
        var inizio = 0.0
        for (indice, fine) in film.setFiniti.enumerated() {
            let tratto = CGRect(x: x(inizio) + 2, y: dimensione.height - 2, width: max(0, x(fine) - x(inizio) - 4), height: 2)
            contesto.fill(Path(tratto), with: .color(.white.opacity(0.18)))
            contesto.draw(Text("\(indice + 1)° set").font(.caption2).foregroundStyle(Color.testoTenue),
                          at: CGPoint(x: tratto.midX, y: dimensione.height - 4), anchor: .bottom)
            inizio = fine
        }

        for game in film.game {
            let cerchio = Path(ellipseIn: CGRect(x: x(game.secondi) - 4.5, y: y(game.secondi) - 4.5, width: 9, height: 9))
            var strato = contesto
            strato.opacity = game.secondi <= ora ? 1 : 0.3
            if game.vincitore == 0 {
                strato.fill(cerchio, with: .color(.pallina))
            } else {
                strato.fill(cerchio, with: .color(.blocco))
                strato.stroke(cerchio, with: .color(.white), lineWidth: 2)
            }
        }

        contesto.fill(Path(CGRect(x: x(ora) - 1, y: 4, width: 2, height: dimensione.height - 24)), with: .color(.white))
        contesto.fill(Path(ellipseIn: CGRect(x: x(ora) - 7, y: y(ora) - 7, width: 14, height: 14)), with: .color(.white))
    }

    private var legenda: some View {
        HStack(spacing: 14) {
            HStack(spacing: 6) {
                Circle().fill(Color.pallina).frame(width: 9, height: 9)
                Text("game nostro")
            }
            HStack(spacing: 6) {
                Circle().strokeBorder(.white, lineWidth: 2).frame(width: 9, height: 9)
                Text("game loro")
            }
        }
        .font(.caption)
        .foregroundStyle(Color.testoTenue)
    }

    private var comandi: some View {
        HStack {
            Button("Momento precedente", systemImage: "backward.end.fill") {
                vai(film.momenti.last { $0.secondi < ora - 1 }?.secondi ?? 0)
            }
            .labelStyle(.iconOnly)
            Spacer()
            Button(inRiproduzione ? "Pausa" : "Riproduci", action: avviaOFerma)
                .frame(minWidth: 140)
            Spacer()
            Button("Momento successivo", systemImage: "forward.end.fill") {
                vai(film.momenti.first { $0.secondi > ora + 1 }?.secondi ?? film.durata)
            }
            .labelStyle(.iconOnly)
        }
        .buttonStyle(.glass)
        .controlSize(.large)
    }

    private var riepilogo: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(titoloFinale)
                .foregroundStyle(Color.testoTenue)
            if let risultato = film.risultato, !risultato.isEmpty {
                Text(risultato)
                    .font(.largo(.largeTitle))
                    .monospacedDigit()
                    .foregroundStyle(Color.pallina)
                    .minimumScaleFactor(0.5)
            }
            VStack(alignment: .leading, spacing: 4) {
                if film.puntiDeOro.giocati > 0 {
                    Text("Punti de oro vinti: \(film.puntiDeOro.vinti) su \(film.puntiDeOro.giocati).")
                }
                if let massimo = film.massimo {
                    Text("Il cuore è arrivato a \(massimo) bpm.")
                }
            }
            .font(.largo(.title3))
            .foregroundStyle(.white)

            Button(action: ricomincia) {
                Text("Rivedi dall'inizio").frame(maxWidth: .infinity)
            }
            Button {
                dismiss()
            } label: {
                Text("Torna alla partita").frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.glass)
        .controlSize(.large)
        .padding(26)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background { SfondoCampo() }
    }

    private var titoloFinale: String {
        let durata = durataLeggibile(film.durata)
        switch film.vincitore {
        case 0: return "Partita vinta in \(durata)"
        case 1: return "Partita persa in \(durata)"
        default: return "In campo per \(durata)"
        }
    }
}
