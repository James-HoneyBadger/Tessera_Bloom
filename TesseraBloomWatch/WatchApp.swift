import SwiftUI
import Combine

@main struct TesseraBloomWatchApp: App {
    var body: some Scene { WindowGroup { WatchGardenView() } }
}

struct WatchGardenView: View {
    @State private var garden = GardenStorage.load(columns: 24, rows: 14)
    @AppStorage("bloom.running") private var running = true
    @State private var saveTicks = 0
    @State private var showNew = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let timer = Timer.publish(every: 0.35, on: .main, in: .common).autoconnect()
    private let colors: [Color] = [.yellow, .pink, .mint, .green]
    var body: some View {
        VStack(spacing: 6) {
            Text(running ? "Tap to plant" : "Paused · tap to plant").font(.caption2).foregroundStyle(.secondary)
            GeometryReader { proxy in
                Canvas { context, size in
                    let w = size.width / CGFloat(garden.columns), h = size.height / CGFloat(garden.rows)
                    for y in 0..<garden.rows {
                        for x in 0..<garden.columns {
                            let i = garden.index(x,y)
                            if garden.cells[i] {
                                let d = max(1, min(w,h) - 0.8)
                                let rect = CGRect(x: (CGFloat(x)+0.5)*w-d/2, y: (CGFloat(y)+0.5)*h-d/2, width: d, height: d)
                                context.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(colors[min(Int(garden.age[i])/3,3)]))
                            }
                        }
                    }
                }
                .background(Color(red: 0.10, green: 0.23, blue: 0.18))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onEnded { value in
                    guard proxy.size.width > 0, proxy.size.height > 0,
                          value.location.x >= 0, value.location.y >= 0,
                          value.location.x < proxy.size.width, value.location.y < proxy.size.height else { return }
                    let x = Int(value.location.x / proxy.size.width * CGFloat(garden.columns))
                    let y = Int(value.location.y / proxy.size.height * CGFloat(garden.rows))
                    guard x >= 0, y >= 0, x < garden.columns, y < garden.rows else { return }
                    plant(x,y)
                })
                .accessibilityLabel("Tessera Bloom garden")
                .accessibilityValue(running ? "Growing" : "Paused, \(garden.population) living cells")
                .accessibilityHint("Double tap to plant a seed")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { plant(Int.random(in: 0..<garden.columns), Int.random(in: 0..<garden.rows)) }
            }
            HStack {
                Button { running.toggle(); GardenStorage.save(garden) } label: {
                    Image(systemName: running ? "pause.fill" : "play.fill")
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Color.green.opacity(0.24), in: Capsule())
                }.buttonStyle(.plain).accessibilityLabel(running ? "Pause" : "Grow")
                Button { showNew = true } label: {
                    Image(systemName: "arrow.counterclockwise").frame(maxWidth: .infinity, minHeight: 40)
                        .background(Color.green.opacity(0.24), in: Capsule())
                }.buttonStyle(.plain).accessibilityLabel("New garden")
            }
        }
        .padding(.horizontal, 3)
        .onReceive(timer) { _ in
            if running && phase == .active {
                garden.step()
                saveTicks += 1
                if saveTicks >= 15 { saveTicks = 0; GardenStorage.save(garden) }
            }
        }
        .onAppear { if reduceMotion { running = false } }
        .onChange(of: reduceMotion) { _, value in if value { running = false } }
        .onChange(of: phase) { _, value in if value != .active { GardenStorage.save(garden) } }
        .confirmationDialog("Start a fresh garden?", isPresented: $showNew) {
            Button("New garden") { garden = Garden.starter(columns: 24, rows: 14); GardenStorage.save(garden) }
            Button("Cancel", role: .cancel) {}
        }
    }
    private func plant(_ x: Int, _ y: Int) {
        garden.plant(.bloom, x: x, y: y)
        saveTicks = 0
        GardenStorage.save(garden)
    }
}
