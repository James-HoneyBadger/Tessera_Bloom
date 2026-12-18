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
        precondition(Garden.starter().population > 0)
        let saved = try! JSONEncoder().encode(block)
        precondition(GardenStorage.decode(saved, columns: 8, rows: 8)?.cells == block.cells)
        precondition(GardenStorage.decode(saved, columns: 22, rows: 22) == nil)
        precondition(GardenStorage.decode(Data("broken".utf8), columns: 8, rows: 8) == nil)
        precondition(Garden.starter(columns: 22, rows: 22).population > 0)
        print("PASS: persistence round trip, corrupt data fallback, Watch garden,  still life, oscillator, glider, edge wrap, death, seeds, clearing, age saturation, starter garden")
    }
}
