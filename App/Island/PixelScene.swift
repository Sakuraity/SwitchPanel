import SwiftUI

struct PixelScene: View {
    enum Subject {
        case home(Island)
        case lake(biting: Bool, catchOfDay: PondFish?)
        case road(Route, rider: Bool)
    }

    let subject: Subject
    let sky: IslandSky
    var animated = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let still = reduceMotion || !animated
        TimelineView(.animation(minimumInterval: 0.125, paused: still)) { context in
            let tick = still ? 0 : Int(context.date.timeIntervalSinceReferenceDate * 8)
            Canvas { graphics, size in
                render(in: &graphics, size: size, tick: tick)
            }
        }
        .clipped().accessibilityHidden(true)
    }

    private func render(in graphics: inout GraphicsContext, size: CGSize, tick: Int) {
        let width: Int, height: Int
        if case .home = subject { width = 208; height = 112 } else { width = 160; height = 90 }
        graphics.scaleBy(x: size.width / CGFloat(width), y: size.height / CGFloat(height))
        var canvas = graphics
        func sprite(_ name: String, _ x: Int = 0, _ y: Int = 0, scale: CGFloat = 1) {
            guard let image = NSImage(named: name)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return }
            canvas.withCGContext { context in
                context.interpolationQuality = .none
                context.translateBy(x: CGFloat(x), y: CGFloat(y) + CGFloat(image.height) * scale)
                context.scaleBy(x: scale, y: -scale)
                context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            }
        }
        func block(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Color) {
            canvas.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(color))
        }
        func gradient(_ top: Color, _ bottom: Color, opacity: Double = 1) {
            canvas.opacity = opacity
            canvas.fill(Path(CGRect(x: 0, y: 0, width: width, height: height)), with:
                .linearGradient(Gradient(colors: [top, bottom]), startPoint: .zero, endPoint: CGPoint(x: 0, y: 44)))
            canvas.opacity = 1
        }

        let night = 1 - sky.daylight
        let overcast = sky.condition.map { ![.clear, .cloudy, .windy].contains($0) } ?? false
        gradient(Color(red: 0.12, green: 0.14, blue: 0.32), Color(red: 0.49, green: 0.38, blue: 0.66))
        gradient(Color(red: 0.42, green: 0.79, blue: 0.96), Color(red: 1, green: 0.98, blue: 0.81), opacity: sky.daylight)
        gradient(Color(red: 0.96, green: 0.48, blue: 0.44), Color(red: 1, green: 0.86, blue: 0.54), opacity: sky.twilight)
        if overcast {
            gradient(.gray, .white, opacity: 0.32 + sky.daylight * 0.34)
        } else {
            for i in 0..<28 {
                block(i * 61 % width, 2 + i * 13 % 32, 1, 1, .white.opacity(night))
            }
            sprite(night > 0.5 ? "NightStar" : "DayStar", width - 47, 5 + Int(sky.twilight * 14))
        }
        canvas.opacity = (overcast ? 0.45 : 0.85) - night * 0.24
        let drift = tick / (sky.windy ? 1 : 7)
        for i in 0..<(overcast ? 10 : sky.condition == .cloudy ? 6 : 4) {
            sprite("Puff", (drift + i * 59) % (width + 36) - 36, 3 + i * 11 % 21)
        }
        canvas.opacity = 1
        let lamp = 160 - (tick * 4 + 30) % 185
        switch subject {
        case .home(let island):
            sprite("IslandBase")
            if island.placed.contains(.flowers) { sprite("Sunflowers", 38, 61) }
            if island.placed.contains(.wheel) { sprite("Pinwheel\((tick / (sky.windy ? 1 : 3)) % 4)", 128, 29) }
            if island.placed.contains(.cat) { sprite("OrangeCat", 65, 66) }
            if island.trip?.running != true { sprite("Tomato", 91, tick % 16 == 1 ? 65 : 66) }
            if !island.postcards.isEmpty { block(115, 62, 4, 3, .red) }
            for (index, fish) in PondFish.allCases.filter({ island.fish[$0] != nil }).prefix(3).enumerated() {
                let angle = Double(tick) * 0.08 + Double(index) * 2.1
                sprite("PondFish\(fish.rawValue)", 134 + Int(15 * cos(angle)), 64 + Int(5 * sin(angle)))
            }
        case .lake(let biting, let catchOfDay):
            let bob = Int(round(sin(Double(tick) * (biting ? 1.7 : 0.4)) * (biting ? 3 : 1)))
            if let catchOfDay {
                sprite("Reel")
                sprite("PondFish\(catchOfDay.rawValue)", 94, 39 + bob, scale: 2)
            } else {
                sprite("Lake")
                block(109, 65 + bob, 3, 7, .black)
                block(110, 65 + bob, 1, 3, .white)
                block(108, 68 + bob, 5, 3, .red)
                block(105, 72 + bob, 11, 1, .white)
                if biting {
                    block(116, 53, 3, 8, .yellow)
                    block(116, 63, 3, 3, .yellow)
                }
            }
        case .road(let route, let rider):
            sprite(route == .coast ? "Coast" : "Forest")
            if route == .forest {
                for i in 0..<3 { sprite("Pines", i * 100 - tick * 2 % 100) }
            }
            sprite("Lamp", lamp)
            for i in 0..<5 { sprite("Rail", i * 40 - tick * 4 % 40) }
            if rider { sprite("Rider", 0, tick % 5 == 1 ? -1 : 0) }
        }

        let shade = Color(red: 0.06, green: 0.09, blue: 0.26)
        block(0, 0, width, height, shade.opacity(night * 0.38 + (overcast ? 0.1 : 0)))
        if night > 0 {
            let light = Color(red: 1, green: 0.83, blue: 0.39).opacity(0.94 * night)
            switch subject {
            case .home:
                for x in [70, 89, 101] {
                    block(x - 2, 45, 8, 10, light.opacity(0.15))
                    for y in [47, 51] {
                        block(x, y, 2, 2, light)
                        block(x + 3, y, 1, 2, light)
                    }
                }
                block(79, 48, 5, 5, light)
            case .road: block(lamp + 3, 32, 7, 2, light)
            case .lake: break
            }
        }
        switch sky.condition {
        case .fog: block(0, 0, width, height, .white.opacity(0.32))
        case .rain, .storm, .snow:
            let snow = sky.condition == .snow
            for i in 0..<(sky.condition == .storm ? 100 : 54) {
                let x = (i * 73 + tick * (sky.windy ? 3 : 1)) % width
                let y = (i * i * 29 + i * 13 + tick * (snow ? 1 : 5)) % height
                block(x, y, snow ? 2 : 1, snow ? 2 : 4, .white.opacity(snow ? 0.9 : 0.53))
            }
        case .windy:
            for i in 0..<10 { block((i * 57 + tick * 5) % width, 7 + i * 17 % 66, 9, 1, .white.opacity(0.5)) }
        default: break
        }
    }
}
