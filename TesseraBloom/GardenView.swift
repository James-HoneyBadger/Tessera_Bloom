import SwiftUI
import Combine

enum GardenPace: String, CaseIterable, Identifiable {
    case gentle = "Slow", natural = "Natural", lively = "Lively"
    var id: Self { self }
    var ticks: Int { self == .gentle ? 5 : self == .natural ? 2 : 1 }
}

enum GardenPalette: String, CaseIterable, Identifiable {
    case meadow = "Meadow", twilight = "Twilight", sunrise = "Sunrise"
    var id: Self { self }
    var background: Color {
        switch self {
        case .meadow: Color(red: 0.12, green: 0.23, blue: 0.20)
        case .twilight: Color(red: 0.12, green: 0.15, blue: 0.29)
        case .sunrise: Color(red: 0.30, green: 0.16, blue: 0.20)
        }
    }
    var colors: [Color] {
        switch self {
        case .meadow: [Color(red: 0.93, green: 0.72, blue: 0.43), Color(red: 0.86, green: 0.53, blue: 0.46), Color(red: 0.53, green: 0.78, blue: 0.52), Color(red: 0.60, green: 0.83, blue: 0.72)]
        case .twilight: [Color(red: 0.75, green: 0.65, blue: 0.97), Color(red: 0.50, green: 0.69, blue: 0.98), Color(red: 0.56, green: 0.88, blue: 0.92), Color(red: 0.87, green: 0.91, blue: 1)]
        case .sunrise: [Color(red: 0.99, green: 0.69, blue: 0.49), Color(red: 0.99, green: 0.56, blue: 0.62), Color(red: 0.99, green: 0.81, blue: 0.59), Color(red: 1, green: 0.91, blue: 0.77)]
        }
    }
}

struct GardenView: View {
    @State private var garden = GardenStorage.load(columns: 40, rows: 48)
    @AppStorage("bloom.running") private var running = true
    @AppStorage("bloom.seed") private var seed = Seed.bloom
    @AppStorage("bloom.pace") private var pace = GardenPace.natural
    @AppStorage("bloom.palette") private var palette = GardenPalette.meadow
    @State private var undoGarden: Garden?
    @State private var ticks = 0
    @State private var saveTicks = 0
    @State private var showSettings = false
    @State private var lastPlant: Int?
    @GestureState private var planting = false
    @State private var showClear = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    private let timer = Timer.publish(every: 0.12, on: .main, in: .common).autoconnect()
    private let paper = Color(red: 0.96, green: 0.95, blue: 0.91)
    private let ink = Color(red: 0.15, green: 0.26, blue: 0.20)
    private let leafy = Color(red: 0.20, green: 0.40, blue: 0.29)

    var body: some View {
        GeometryReader { geometry in
            let landscape = geometry.size.width > geometry.size.height
            let wide = geometry.size.width >= 550 && landscape && !typeSize.isAccessibilitySize
            let compact = landscape && geometry.size.height < 500
            let aspect = CGFloat(garden.columns) / CGFloat(garden.rows)
            let plotLimit = max(100, geometry.size.height - (compact ? 95 : 140)) * aspect
            let tablet = geometry.size.width >= 700
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header(compact: compact)
                    if wide {
                        HStack(alignment: .top, spacing: compact ? 16 : 28) {
                            gardenPlot(maxWidth: min(geometry.size.width * 0.53, min(650, plotLimit)))
                            VStack(alignment: .leading, spacing: compact ? 10 : 20) {
                                controls
                                seedPicker
                            }
                            .frame(maxWidth: compact ? 390 : 340)
                        }
                    } else {
                        gardenPlot(maxWidth: min(geometry.size.width - 36, min(tablet ? 760 : 450, landscape ? plotLimit : 760)))
                        controls
                        seedPicker
                    }
                }
                .frame(maxWidth: wide ? 1040 : tablet ? 800 : 600)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity)
            }
        }
        .background(paper.ignoresSafeArea())
        .foregroundStyle(ink)
        .preferredColorScheme(.light)
        .onReceive(timer) { _ in
            // Pause the clock while a finger is planting. A long stroke is one
            // coherent edit rather than a race with the simulation timer.
            guard running && scenePhase == .active && lastPlant == nil && !planting else { return }
            ticks += 1
            if ticks >= pace.ticks {
                ticks = 0
                garden.step()
                saveTicks += 1
                if saveTicks >= max(1, 42 / pace.ticks) {
                    saveTicks = 0
                    GardenStorage.save(garden)
                }
            }
        }
        .onAppear { if reduceMotion { running = false } }
        .onChange(of: pace) { _, _ in ticks = 0; saveTicks = 0 }
        .sheet(isPresented: $showSettings) { settings }
        .onChange(of: scenePhase) { _, phase in if phase != .active { lastPlant = nil; GardenStorage.save(garden) } }
        .onChange(of: planting) { _, active in
            if !active && lastPlant != nil { lastPlant = nil; GardenStorage.save(garden) }
        }
        .onChange(of: reduceMotion) { _, value in if value { running = false } }
        .confirmationDialog("Start a fresh garden?", isPresented: $showClear, titleVisibility: .visible) {
            Button("Fresh garden") { rememberEdit(); garden = Garden.starter(); lastPlant = nil; GardenStorage.save(garden) }
            Button("Empty garden") { rememberEdit(); garden.clear(); lastPlant = nil; GardenStorage.save(garden) }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func header(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 12) {
                Text("Tessera Bloom")
                    .font(.system(.largeTitle, design: .serif).weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                settingsButton
            }
            if !compact {
                Text("Touch the garden to plant a pattern and watch it grow.")
                    .font(.subheadline)
                    .foregroundStyle(ink.opacity(0.78))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var plot: some View {
        Canvas { context, size in
            let w = size.width / CGFloat(garden.columns)
            let h = size.height / CGFloat(garden.rows)
            let d = min(w, h)
            let colors = palette.colors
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
        .background(palette.background)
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
                        .updating($planting) { _, active, _ in active = true }
                        .onChanged { value in
                            guard proxy.size.width > 0, proxy.size.height > 0,
                                  value.location.x >= 0, value.location.y >= 0,
                                  value.location.x < proxy.size.width, value.location.y < proxy.size.height else { return }
                            let x = Int(value.location.x / proxy.size.width * CGFloat(garden.columns))
                            let y = Int(value.location.y / proxy.size.height * CGFloat(garden.rows))
                            let i = garden.index(x,y)
                            if let previous = lastPlant {
                                if i != previous {
                                    garden.plantStroke(seed, fromX: previous % garden.columns, fromY: previous / garden.columns, toX: x, toY: y)
                                }
                            } else {
                                rememberEdit()
                                garden.plant(seed, x: x, y: y)
                            }
                            lastPlant = i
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
            rememberEdit()
            let x = Int.random(in:0..<garden.columns)
            let y = Int.random(in:0..<garden.rows)
            garden.plant(seed, x: x, y: y); GardenStorage.save(garden)
        }
    }

    private var seedPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Choose a seed").font(.headline)
            LazyVGrid(columns: typeSize.isAccessibilitySize ? [GridItem(.adaptive(minimum: 145), spacing: 8)] : Array(repeating: GridItem(.flexible(minimum: 44), spacing: 6), count: Seed.allCases.count), spacing: 8) {
                ForEach(Seed.allCases) { item in
                    Button {
                        seed = item
                    } label: {
                        VStack(spacing: 6) {
                            seedPreview(item).frame(width: 27, height: 27).accessibilityHidden(true)
                            Text(item.rawValue).font(.subheadline.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .foregroundStyle(seed == item ? Color.white : ink)
                        .background(seed == item ? leafy : Color.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 15))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(seed == item ? .isSelected : [])
                    .accessibilityHint(seedHint(item))
                }
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 9) {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 9)) : AnyLayout(HStackLayout(spacing: 12))
            layout {
            Button {
                running.toggle(); ticks = 0; GardenStorage.save(garden)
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
            Button {
                if let previous = undoGarden {
                    garden = previous; undoGarden = nil; running = false; lastPlant = nil; GardenStorage.save(garden)
                }
            } label: {
                Label("Undo last change", systemImage: "arrow.uturn.backward")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
            .disabled(undoGarden == nil)
            .opacity(undoGarden == nil ? 0.35 : 1)
        }
    }

    private func gardenPlot(maxWidth: CGFloat) -> some View {
        plot
            .aspectRatio(CGFloat(garden.columns) / CGFloat(garden.rows), contentMode: .fit)
            .frame(maxWidth: max(1, maxWidth))
            .frame(maxWidth: .infinity)
    }

    private func rememberEdit() { undoGarden = garden }

    private var settingsButton: some View {
        Button { showSettings = true } label: {
            Image(systemName: "slider.horizontal.3")
                .font(.title3.weight(.semibold))
                .frame(width: 48, height: 48)
                .background(.white.opacity(0.85), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Garden settings")
    }

    private var settings: some View {
        NavigationStack {
            Form {
                Section("Pace") {
                    Picker("Growth speed", selection: $pace) {
                        ForEach(GardenPace.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.inline)
                }
                Section("Colors") {
                    Picker("Garden palette", selection: $palette) {
                        ForEach(GardenPalette.allCases) { item in
                            HStack {
                                Text(item.rawValue)
                                Spacer()
                                HStack(spacing: 4) {
                                    ForEach(item.colors.indices, id: \.self) { index in
                                        Circle().fill(item.colors[index]).frame(width: 14, height: 14)
                                    }
                                }.accessibilityHidden(true)
                            }.tag(item)
                        }
                    }.pickerStyle(.inline)
                }
            }
            .navigationTitle("Garden settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showSettings = false } } }
        }
    }

    private func seedPreview(_ item: Seed) -> some View {
        Canvas { context, size in
            let d = min(size.width, size.height) / 5.5
            for (x, y) in item.offsets {
                let rect = CGRect(x: size.width / 2 + CGFloat(x) * d - d * 0.42,
                                  y: size.height / 2 + CGFloat(y) * d - d * 0.42,
                                  width: d * 0.84, height: d * 0.84)
                context.fill(Path(roundedRect: rect, cornerRadius: d * 0.22), with: .color(seed == item ? .white : leafy))
            }
        }
    }

    private func seedHint(_ seed: Seed) -> String {
        switch seed {
        case .bloom: return "An unfolding pattern"
        case .wander: return "A traveling pattern"
        case .sprinkle: return "A cluster of scattered seeds"
        case .island: return "A small stable square"
        case .ripple: return "A pattern that alternates its shape"
        }
    }
}
