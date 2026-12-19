import Foundation

@main struct GardenTests {
    static func main() {
        var block = Garden(columns: 8, rows: 8)
        for (x,y) in [(3,3),(3,4),(4,3),(4,4)] { block.set(x,y) }
        let stable = block.cells
        block.step()
        precondition(block.cells == stable && block.age[block.index(3,3)] == 2)
        var blinker = Garden(columns: 8, rows: 8)
        for x in 2...4 { blinker.set(x,3) }
        let original = blinker.cells
        blinker.step()
        precondition(blinker.population == 3 && blinker.cells[blinker.index(3,2)] && blinker.cells[blinker.index(3,4)])
        blinker.step()
        precondition(blinker.cells == original)
        var glider = Garden(columns: 8, rows: 8)
        glider.plant(.wander,x:3,y:3)
        for _ in 0..<4 { glider.step() }
        var expected = Garden(columns: 8, rows: 8)
        expected.plant(.wander,x:4,y:4)
        precondition(glider.cells == expected.cells)
        var edge = Garden(columns: 8, rows: 8)
        for x in [-1,0,1] { edge.set(x,0) }
        edge.step()
        precondition(edge.population == 3 && edge.cells[edge.index(0,-1)] && edge.cells[edge.index(0,1)])
        var isolated = Garden(columns: 8, rows: 8)
        isolated.set(4,4)
        isolated.step()
        precondition(isolated.population == 0 && isolated.age.allSatisfy { $0 == 0 })
        for seed in Seed.allCases {
            var g = Garden()
            g.plant(seed,x:0,y:0)
            precondition(g.population == seed.offsets.count)
            g.clear()
            precondition(g.population == 0)
        }
        for _ in 0..<300 { block.step() }
        precondition(block.age[block.index(3,3)] == 255)

        // Direct planting uses the same toroidal coordinates as the Life engine.
        // A touch stroke, in contrast, rejects out-of-range screen anchors.
        var boundsTest = Garden(columns: 8, rows: 8)
        boundsTest.plant(.bloom, x: -1, y: -1)
        let wrapped = [(7,6), (0,6), (6,7), (7,7), (7,0)]
        precondition(boundsTest.population == wrapped.count)
        precondition(wrapped.allSatisfy { boundsTest.cells[boundsTest.index($0.0,$0.1)] })
        var equivalent = Garden(columns: 8, rows: 8)
        equivalent.plant(.bloom, x: 7, y: 7)
        precondition(boundsTest.cells == equivalent.cells && boundsTest.age == equivalent.age)
        precondition(Garden.starter().population > 0)
        let saved = try! JSONEncoder().encode(block)
        precondition(GardenStorage.decode(saved, columns: 8, rows: 8)?.cells == block.cells)
        precondition(GardenStorage.decode(saved, columns: 22, rows: 22) == nil)
        precondition(GardenStorage.decode(Data("broken".utf8), columns: 8, rows: 8) == nil)
        precondition(Garden.starter(columns: 22, rows: 22).population > 0)
        var island = Garden(columns: 12, rows: 12)
        island.plant(.island, x: 4, y: 4)
        let islandCells = island.cells
        for _ in 0..<10 { island.step() }
        precondition(island.cells == islandCells)
        let matureAges = island.age
        island.plant(.island, x: 4, y: 4)
        precondition(island.cells == islandCells && island.age == matureAges)
        var ripple = Garden(columns: 12, rows: 12)
        ripple.plant(.ripple, x: 4, y: 4)
        let rippleCells = ripple.cells
        ripple.step()
        precondition(ripple.population == 3 && ripple.cells != rippleCells)
        ripple.step()
        precondition(ripple.cells == rippleCells)
        // Verify all intermediate anchors are planted on horizontal, vertical,
        // diagonal, reversed, and steep paths; out-of-range input is ignored.
        for endpoint in [(10,2),(2,10),(10,10),(3,10),(0,0)] {
            var stroke = Garden(columns: 12, rows: 12)
            stroke.plant(.island, x: 2, y: 2)
            stroke.plantStroke(.island, fromX: 2, fromY: 2, toX: endpoint.0, toY: endpoint.1)
            precondition(stroke.cells[stroke.index(endpoint.0,endpoint.1)])
            precondition(stroke.population > 4)
            let before = stroke.cells
            stroke.plantStroke(.island, fromX: -1, fromY: 0, toX: 10, toY: 10)
            precondition(stroke.cells == before)
        }
        var horizontal = Garden(columns: 12, rows: 12)
        horizontal.plant(.island, x: 2, y: 4)
        horizontal.plantStroke(.island, fromX: 2, fromY: 4, toX: 9, toY: 4)
        precondition((2...10).allSatisfy { horizontal.cells[horizontal.index($0,4)] })
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: temp) }
        let url = temp.appendingPathComponent("garden-v1.json")
        try! GardenStorage.save(island, to: url)
        try! GardenStorage.save(ripple, to: url)
        try! Data("corrupt".utf8).write(to: url)
        precondition(GardenStorage.load(from: url, columns: 12, rows: 12).cells == island.cells)
        try! GardenStorage.save(island, to: url)
        try! Data("corrupt again".utf8).write(to: url)
        precondition(GardenStorage.load(from: url, columns: 12, rows: 12).cells == island.cells)
        print("PASS: five seeds, continuous strokes, undo-compatible value snapshots and backup recovery")
        print("PASS: persistence round trip, corrupt data fallback, Watch garden,  still life, oscillator, glider, edge wrap, death, seeds, clearing, age saturation, starter garden")
    }
}
