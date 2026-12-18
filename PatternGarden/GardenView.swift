import SwiftUI
import Combine

struct GardenView: View {
    @State private var garden = GardenStorage.load(columns: 40, rows: 48)
    @State private var running = true
    @State private var seed = Seed.bloom
    @State private var lastPlant: Int?
    @State private var showClear = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let timer = Timer.publish(every: 0.23, on: .main, in: .common).autoconnect()
    private let paper = Color(red: 0.96, green: 0.95, blue: 0.91)
    private let ink = Color(red: 0.15, green: 0.26, blue: 0.20)
    private let leafy = Color(red: 0.20, green: 0.40, blue: 0.29)

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    plot
                        .aspectRatio(CGFloat(garden.columns) / CGFloat(garden.rows), contentMode: .fit)
                        .frame(maxWidth: min(geometry.size.width - 36, 430))
                        .frame(maxWidth: .infinity)
                    seedPicker
                    controls
                }
                .frame(maxWidth: 500)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity)
            }
        }
        .background(paper.ignoresSafeArea())
        .foregroundStyle(ink)
        .preferredColorScheme(.light)
        .onReceive(timer) { _ in
            if running && scenePhase == .active { garden.step() }
        }
        .onAppear { if reduceMotion { running = false } }
        .onChange(of: scenePhase) { _, phase in if phase != .active { GardenStorage.save(garden) } }
        .onChange(of: reduceMotion) { _, value in if value { running = false } }
        .confirmationDialog("Start a fresh garden?", isPresented: $showClear, titleVisibility: .visible) {
            Button("Fresh garden") { garden = Garden.starter(); lastPlant = nil; GardenStorage.save(garden) }
            Button("Empty garden") { garden.clear(); lastPlant = nil; GardenStorage.save(garden) }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Pattern Garden")
                .font(.system(.largeTitle, design: .serif).weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("Touch the garden to plant a pattern and watch it grow.")
                .font(.subheadline)
                .foregroundStyle(ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var plot: some View {
        Canvas { context, size in
            let w = size.width / CGFloat(garden.columns)
            let h = size.height / CGFloat(garden.rows)
            let d = min(w, h)
            let colors = [
                Color(red: 0.93, green: 0.72, blue: 0.43),
                Color(red: 0.86, green: 0.53, blue: 0.46),
                Color(red: 0.53, green: 0.78, blue: 0.52),
                Color(red: 0.60, green: 0.83, blue: 0.72)
            ]
            for y in 0..<garden.rows {
                for x in 0..<garden.columns {
                    let i = y * garden.columns + x
                    let center = CGPoint(x: (CGFloat(x) + 0.5) * w, y: (CGFloat(y) + 0.5) * h)
                    if garden.cells[i] {
                        let color = colors[min(Int(garden.age[i]) / 3, colors.count - 1)]
                        let r = CGRect(x: center.x - d * 0.41, y: center.y - d * 0.41, width: d * 0.82, height: d * 0.82)
                        context.fill(Path(roundedRect: r, cornerRadius: d * 0.27), with: .color(color))
                    } else if x % 2 == 0 && y % 2 == 0 {
                        let r = CGRect(x: center.x - 0.6, y: center.y - 0.6, width: 1.2, height: 1.2)
                        context.fill(Path(ellipseIn: r), with: .color(.white.opacity(0.09)))
                    }
                }
            }
        }
        .background(Color(red: 0.12, green: 0.23, blue: 0.20))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.15), lineWidth: 1) }
        .shadow(color: ink.opacity(0.16), radius: 10, y: 5)
        .overlay(alignment: .topLeading) {
            if garden.population == 0 {
                Text("Plant a seed")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(16)
                    .allowsHitTesting(false)
            }
        }
        .overlay {
            GeometryReader { proxy in
                Color.clear.contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard proxy.size.width > 0, proxy.size.height > 0,
                                  value.location.x >= 0, value.location.y >= 0,
                                  value.location.x < proxy.size.width, value.location.y < proxy.size.height else { return }
                            let x = Int(value.location.x / proxy.size.width * CGFloat(garden.columns))
                            let y = Int(value.location.y / proxy.size.height * CGFloat(garden.rows))
                            let i = garden.index(x,y)
                            if i != lastPlant { garden.plant(seed,x:x,y:y); lastPlant = i }
                        }
                        .onEnded { _ in lastPlant = nil; GardenStorage.save(garden) })
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Living pattern garden")
        .accessibilityIdentifier("garden")
        .accessibilityValue(running ? "Growing" : "\(garden.population) living cells")
        .accessibilityHint("Double tap to plant the selected seed.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            garden.plant(seed,x:Int.random(in:0..<garden.columns),y:Int.random(in:0..<garden.rows)); GardenStorage.save(garden)
        }
    }

    private var seedPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Choose a seed").font(.headline)
            HStack(spacing: 8) {
                ForEach(Seed.allCases) { item in
                    Button {
                        seed = item
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: symbol(item)).font(.title2)
                            Text(item.rawValue).font(.subheadline.weight(.semibold))
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(seed == item ? Color.white : ink)
                        .background(seed == item ? leafy : Color.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 15))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(seed == item ? .isSelected : [])
                }
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                running.toggle(); GardenStorage.save(garden)
            } label: {
                Label(running ? "Pause" : "Grow", systemImage: running ? "pause.fill" : "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(.white)
                    .background(ink, in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                showClear = true
            } label: {
                Label("New garden", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(ink)
                    .background(.white.opacity(0.75), in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private func symbol(_ seed: Seed) -> String {
        switch seed {
        case .bloom: return "leaf.fill"
        case .wander: return "sparkle"
        case .sprinkle: return "sparkles"
        }
    }
}
