import SwiftUI

struct IllustratedScene: View {
    enum Subject {
        case timer(Pomodoro)
        case home(Island)
        case lake(biting: Bool, catchOfDay: PondFish?)
        case road(Route, rider: Bool)
    }

    let subject: Subject
    let sky: IslandSky
    var animated = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var night: Bool { sky.light == .night }

    @ViewBuilder private var painting: some View {
        switch subject {
        case .timer(let session):
            Image.art(session.illustration(in: sky)).resizable()
        case .home(let island):
            let name = "Island" + sky.illustration
            Image.art(name).resizable()
            if island.trip?.running != true {
                Image.art(name + "Host").resizable()
                if island.placed.contains(.cat) { Image.art(name + "Cat").resizable() }
            }
        case .lake:
            Image.art(night ? "LakeNight" : "LakeDay").resizable()
        case .road(let route, let rider):
            let routeName = route == .forest ? "Forest" : "Coast"
            Image.art(routeName + (night ? "Night" : "Day") + (rider ? "" : "Card")).resizable()
        }
    }

    var body: some View {
        let still = reduceMotion || !animated
        ZStack {
            painting
            switch subject {
            case .lake, .road:
                if sky.light == .dawn { Color.pink.opacity(0.1) }
                if sky.light == .dusk { Color.orange.opacity(0.24) }
                if sky.condition == .fog { Color.white.opacity(0.36) }
                if [.rain, .snow, .storm].contains(sky.condition) { Color.indigo.opacity(0.21) }
            default: EmptyView()
            }
            if sky.condition == .overcast { Color.gray.opacity(0.18) }
        }
        .overlay {
            TimelineView(.animation(minimumInterval: 1 / 12, paused: still)) { context in
                let time = still ? 0 : context.date.timeIntervalSinceReferenceDate
                Canvas { canvas, size in
                    var atmosphere = canvas
                    switch subject {
                    case .home(let island):
                        canvas.scaleBy(x: size.width / 416, y: size.height / 224)
                        drawIsland(island, in: &canvas, time: time)
                    case .lake(let biting, let fish):
                        canvas.scaleBy(x: size.width / 256, y: size.height / 144)
                        drawLake(in: &canvas, time: time, biting: biting, fish: fish)
                    case .road, .timer: break
                    }
                    drawAtmosphere(in: &atmosphere, size: size, time: time)
                }
            }
        }
        .clipped().accessibilityHidden(true)
    }

    private func drawIsland(_ island: Island, in canvas: inout GraphicsContext, time: Double) {
        // The pond and garden move slightly between the hand-painted scenes (416 × 224 points).
        let pond: CGPoint
        switch sky.illustration {
        case "Storm": pond = CGPoint(x: 308, y: 131)
        case "Dawn": pond = CGPoint(x: 317, y: 124)
        case "Dusk": pond = CGPoint(x: 304, y: 113)
        default: pond = CGPoint(x: 317, y: 113)
        }
        if island.placed.contains(.flowers) {
            let y: CGFloat = sky.condition == .storm || sky.illustration == "Dawn" ? 100 : 87
            canvas.draw(Image.art(IslandItem.flowers.image), in: CGRect(x: 101, y: y, width: 40, height: 27))
        }
        if island.placed.contains(.wheel) {
            var wheel = canvas
            wheel.translateBy(x: pond.x + 28, y: pond.y - 30)
            wheel.fill(Path(CGRect(x: -0.8, y: 0, width: 1.6, height: 23)), with: .color(.brown))
            wheel.rotate(by: .radians(time * (sky.windy ? 4 : 1)))
            wheel.draw(Image.art(IslandItem.wheel.image), in: CGRect(x: -12, y: -12, width: 24, height: 24))
        }
        if island.trip?.running == true && island.placed.contains(.cat) {
            canvas.draw(Image.art(IslandItem.cat.image), in: CGRect(x: 160, y: 104, width: 40, height: 33))
        }
        if !island.postcards.isEmpty {
            var envelope = canvas.resolve(Image(systemName: "envelope.fill"))
            envelope.shading = .color(.white)
            let storm = sky.condition == .storm
            canvas.draw(envelope, in: CGRect(x: storm ? 77 : 88, y: storm ? 99 : 87, width: 10, height: 7))
        }
        let residents = PondFish.allCases.filter { island.fish[$0] != nil }.prefix(3)
        for (index, fish) in residents.enumerated() {
            let angle = time * 0.64 + Double(index) * 2.1
            var swimmer = canvas
            swimmer.translateBy(x: pond.x + 15 * cos(angle), y: pond.y + 6 * sin(angle))
            if sin(angle) > 0 && fish != .jellyfish { swimmer.scaleBy(x: -1, y: 1) }
            swimmer.draw(Image.art(fish.image), in: CGRect(x: -8, y: -5, width: 16, height: 10))
        }
    }

    private func drawLake(in canvas: inout GraphicsContext, time: Double, biting: Bool, fish: PondFish?) {
        canvas.translateBy(x: night ? 74 : 70, y: night ? 104 : 117)
        if let fish {
            canvas.fill(Path(ellipseIn: CGRect(x: -27, y: -67, width: 54, height: 54)), with: .color(.black.opacity(0.55)))
            let height: CGFloat = fish == .jellyfish ? 41 : 25
            canvas.draw(Image.art(fish.image), in: CGRect(x: -21, y: -40 - height / 2, width: 42, height: height))
        } else {
            let phase = (time * (biting ? 1.8 : 0.55)).truncatingRemainder(dividingBy: 1)
            let radius = 9 + phase * 22
            canvas.stroke(Path(ellipseIn: CGRect(x: -radius, y: -radius / 5, width: 2 * radius, height: 0.4 * radius)),
                          with: .color(.white.opacity(1 - phase)), lineWidth: biting ? 1.5 : 0.7)
            if biting {
                canvas.draw(Text(verbatim: "!").font(.system(size: 24, weight: .black)).foregroundColor(.yellow),
                            at: CGPoint(x: 3, y: -24 + 2 * sin(time * 10)))
            }
        }
    }

    private func drawAtmosphere(in canvas: inout GraphicsContext, size: CGSize, time: Double) {
        var speed: Double = sky.windy ? 35 : 7
        var reverse = false
        switch subject {
        case .timer:
            guard animated else { return }
            canvas.translateBy(x: size.width / 2, y: 0)
            canvas.scaleBy(x: 0.5, y: 1)
        case .road(let route, true):
            speed = 85
            // Only the coastal night rider faces right.
            reverse = night && route == .coast
        default: break
        }
        let snow = sky.condition == .snow
        let rain = sky.condition == .rain || sky.condition == .storm
        let count = rain ? 56 : snow ? 36 : 12
        for i in 0..<count {
            let drift = (Double(i * 73) + time * speed).truncatingRemainder(dividingBy: size.width)
            let x = reverse ? size.width - drift : drift
            let y = (Double(i * i * 29 + i * 13) + time * (snow ? 19 : rain ? 132 : 3)).truncatingRemainder(dividingBy: size.height)
            if rain || sky.condition == .windy {
                var streak = Path()
                streak.move(to: CGPoint(x: x, y: y))
                streak.addLine(to: CGPoint(x: x + (rain ? 2 : 10), y: y - (rain ? 5 : 1)))
                canvas.stroke(streak, with: .color(.white.opacity(0.35)), lineWidth: 0.7)
            } else {
                let color = snow ? Color.white : Color.yellow.opacity(0.38 + 0.35 * sin(time * 2 + Double(i)))
                canvas.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.8, height: 1.8)), with: .color(color))
            }
        }
    }
}
