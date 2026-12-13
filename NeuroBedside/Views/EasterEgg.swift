import SwiftUI

/// Hidden late-night extra: tap the version line in About 5 times.
/// Flat EEG → colour burst → one-tap neuron runner → thanks screen. Offline, stores nothing,
/// and is reachable only from About, never from a scoring screen.
struct VersionFooter: View {
    @State private var taps = 0
    @State private var showEgg = false
    private var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "NeuroBedside \(v) (\(b))"
    }
    var body: some View {
        VStack(spacing: 4) {
            Text(verbatim: version)
                .font(.footnote).foregroundStyle(.secondary)
            // Countdown from the 2nd tap, like the iOS developer-mode hint.
            if taps >= 2 {
                let left = 5 - taps
                Group {
                    if left == 1 { Text("Tap 1 more time to unlock something fun") }
                    else { Text("Tap \(left) more times to unlock something fun") }
                }
                .font(.caption.weight(.semibold)).foregroundStyle(.pink)
                .multilineTextAlignment(.center)
                .transition(.opacity)
            }
        }
            .frame(maxWidth: .infinity)
            .animation(.easeInOut(duration: 0.2), value: taps)
            .contentShape(Rectangle())
            .onTapGesture {
                taps += 1
                if taps >= 5 { taps = 0; showEgg = true }
            }
            .fullScreenCover(isPresented: $showEgg) { EasterEggView() }
    }
}

struct EasterEggView: View {
    enum Phase { case eeg, burst, game, thanks }
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: Phase = .eeg
    @State private var start = Date()
    @State private var lastScore = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch phase {
            case .eeg: FlatliningEEG(start: start) { go(reduceMotion ? .game : .burst) }   // no flash with Reduce Motion
            case .burst: ColourBurst(start: start) { go(.game) }
            case .game: NeuronRunner { score in lastScore = score; go(.thanks) }
            case .thanks: ThanksScreen(score: lastScore, again: { go(.game) }, close: { dismiss() })
            }
        }
        .environment(\.colorScheme, .dark)   // not preferredColorScheme: that left About dark after closing
        .statusBarHidden()
        .overlay(alignment: .topTrailing) {
            if phase != .thanks {
                Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title).symbolRenderingMode(.palette).foregroundStyle(.white, .black.opacity(0.55)) }
                    .padding().accessibilityLabel(Text("Close"))
            }
        }
    }
    private func go(_ p: Phase) { start = Date(); withAnimation(.easeInOut(duration: 0.4)) { phase = p } }
}

// MARK: - 1. EEG that slowly goes flat

private struct FlatliningEEG: View {
    let start: Date
    let done: () -> Void
    private let duration = 4.0
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSince(start)
            let amp = max(0, 1 - t / (duration * 0.75))
            Canvas { ctx, size in
                let rows = 6
                for r in 0..<rows {
                    let y0 = size.height * (Double(r) + 0.5) / Double(rows)
                    var p = Path()
                    for xi in stride(from: 0.0, through: size.width, by: 2) {
                        let x = xi / size.width
                        let k = Double(r) * 1.7
                        let wave = sin(x * 40 + t * 9 + k) * 0.5 + sin(x * 97 + t * 15 + k * 2) * 0.3 + sin(x * 13 - t * 4 + k) * 0.4
                        let y = y0 + wave * 18 * amp
                        xi == 0 ? p.move(to: CGPoint(x: xi, y: y)) : p.addLine(to: CGPoint(x: xi, y: y))
                    }
                    ctx.stroke(p, with: .color(.green.opacity(0.85)), lineWidth: 1.5)
                }
            }
            .overlay(alignment: .bottom) {
                Text(verbatim: amp > 0 ? "EEG" : "…").font(.caption.monospaced()).foregroundStyle(.green).padding(.bottom, 40)
            }
            .onChange(of: t >= duration) { _, finished in if finished { done() } }
        }
    }
}

// MARK: - 2. Colour burst

private struct ColourBurst: View {
    let start: Date
    let done: () -> Void
    private let duration = 2.2
    private let colours: [Color] = [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .pink, .red]
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSince(start)
            let f = min(1, t / duration)
            ZStack {
                ForEach(0..<7, id: \.self) { i in
                    Circle()
                        .fill(AngularGradient(colors: colours, center: .center, angle: .degrees(t * 220 + Double(i) * 40)))
                        .scaleEffect(0.05 + f * 3.2 - Double(i) * 0.18)
                        .opacity(max(0, 1 - Double(i) * 0.12))
                        .blendMode(.screen)
                }
                Rectangle().fill(.white).opacity(max(0, 1 - abs(t - 0.15) * 6)).ignoresSafeArea()   // the flash
            }
            .ignoresSafeArea()
            .onChange(of: t >= duration) { _, finished in if finished { done() } }
        }
    }
}

// MARK: - 3. Neuron runner (tap to jump over spikes)

private final class RunnerModel {
    // Snappy "bunny hop" physics: short, quick jumps (airtime ≈ 0.52 s, apex ≈ 89 pt).
    static let jumpSpeed = 680.0, gravity = 2600.0
    static var airtime: Double { 2 * jumpSpeed / gravity }
    var y = 0.0, vy = 0.0              // height above ground (points), vertical speed
    var obstacles: [(x: Double, h: Double)] = []
    var speed = 320.0
    var distance = 0.0
    var nextGap = 1.0
    var last: Date?
    var over = false
    private var jumpWanted = 0.0       // a tap just before landing still counts (jump buffer)
    func jump() { jumpWanted = 0.12 }
    func step(_ now: Date, width: Double) {
        guard !over else { return }
        let dt = min(1.0 / 30, last.map { now.timeIntervalSince($0) } ?? 0)
        last = now
        if y == 0 && jumpWanted > 0 { vy = Self.jumpSpeed; jumpWanted = 0 }
        jumpWanted = max(0, jumpWanted - dt)
        vy -= Self.gravity * dt
        y = max(0, y + vy * dt)
        if y == 0 { vy = max(0, vy) }
        speed = min(760, speed + 12 * dt)
        distance += speed * dt
        for i in obstacles.indices { obstacles[i].x -= speed * dt }
        obstacles.removeAll { $0.x < -40 }
        nextGap -= dt
        if nextGap <= 0 { spawnCluster(width: width) }
        // Player: the soma, x 66–90. Obstacle: only the tall spike (x + 2 … x + 13), not the low wave after it.
        for o in obstacles where o.x + 2 < 90 && o.x + 13 > 66 && y < o.h - 6 { over = true }
    }
    /// A run of 1–4 spikes spaced one hop apart: clear them by jumping again the moment you land.
    /// Longer runs and shorter breaks as the speed rises. Every spacing stays above one airtime, so each run is clearable.
    private func spawnCluster(width: Double) {
        let level = (speed - 320) / 440                       // 0 → 1 as the game speeds up
        let maxRun = 2 + Int((level * 2.5).rounded())         // 2 at the start, up to 4
        let run = Int.random(in: 1...min(4, maxRun))
        var t = 0.0
        for i in 0..<run {
            if i > 0 { t += Self.airtime + Double.random(in: 0.04...0.16) }   // land, hop straight away
            obstacles.append((x: width + 30 + speed * t, h: Double.random(in: 30...56)))
        }
        let rest = Double.random(in: 0.65...max(0.75, 1.35 - level * 0.6))    // breather between runs
        nextGap = t + Self.airtime + rest
    }
    var score: Int { Int(distance / 40) }
}

private struct NeuronRunner: View {
    let died: (Int) -> Void
    @State private var model = RunnerModel()
    @State private var started = false
    @State private var reported = false
    @State private var pressed = false

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(paused: !started)) { tl in
                Canvas { ctx, size in
                    if started { model.step(tl.date, width: size.width) }
                    let ground = size.height * 0.68
                    // Background: slow coloured haze.
                    let hue = (model.distance / 4000).truncatingRemainder(dividingBy: 1)
                    ctx.fill(Path(CGRect(origin: .zero, size: size)),
                             with: .linearGradient(Gradient(colors: [Color(hue: hue, saturation: 0.6, brightness: 0.25), .black]),
                                                   startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
                    // Ground = an EEG baseline that scrolls.
                    var g = Path()
                    for x in stride(from: 0.0, through: size.width, by: 3) {
                        let yy = ground + sin((x + model.distance) / 18) * 2
                        x == 0 ? g.move(to: CGPoint(x: x, y: yy)) : g.addLine(to: CGPoint(x: x, y: yy))
                    }
                    ctx.stroke(g, with: .color(.green), lineWidth: 2)
                    // Obstacles = spike-wave complexes.
                    for o in model.obstacles {
                        var s = Path()
                        s.move(to: CGPoint(x: o.x, y: ground))
                        s.addLine(to: CGPoint(x: o.x + 8, y: ground - o.h))
                        s.addLine(to: CGPoint(x: o.x + 13, y: ground + 6))
                        s.addQuadCurve(to: CGPoint(x: o.x + 22, y: ground), control: CGPoint(x: o.x + 19, y: ground - o.h * 0.4))
                        ctx.stroke(s, with: .color(.pink), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    }
                    // Player = a little neuron: soma, dendrites, axon tail.
                    let cx = 78.0, cy = ground - 18 - model.y
                    let soma = Path(ellipseIn: CGRect(x: cx - 13, y: cy - 13, width: 26, height: 26))
                    for a in stride(from: -2.4, through: 0.6, by: 0.75) {
                        var d = Path()
                        d.move(to: CGPoint(x: cx, y: cy))
                        d.addLine(to: CGPoint(x: cx + cos(a) * 22, y: cy + sin(a) * 22))
                        ctx.stroke(d, with: .color(.yellow), lineWidth: 2.5)
                    }
                    var axon = Path()
                    axon.move(to: CGPoint(x: cx - 10, y: cy + 6))
                    axon.addQuadCurve(to: CGPoint(x: cx - 34, y: cy + 4 + sin(model.distance / 12) * 4), control: CGPoint(x: cx - 22, y: cy + 14))
                    ctx.stroke(axon, with: .color(.yellow), lineWidth: 2.5)
                    ctx.fill(soma, with: .color(.yellow))
                    ctx.fill(Path(ellipseIn: CGRect(x: cx + 2, y: cy - 6, width: 6, height: 6)), with: .color(.black))
                }
                .ignoresSafeArea()   // only the drawing: the score stays clear of the rounded corners
                .onChange(of: model.over ? 1 : 0) { _, over in
                    if over == 1 && !reported { reported = true; died(model.score) }
                }
                .overlay(alignment: .topLeading) {
                    Text(verbatim: "\(model.score)").font(.title.monospacedDigit().bold()).foregroundStyle(.white).padding()
                        .id(tl.date)
                }
            }
            .contentShape(Rectangle())
            // On touch-down, not on release: a jump has to feel immediate.
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !pressed else { return }
                    pressed = true
                    if started { model.jump() } else { started = true; model.last = nil }
                }
                .onEnded { _ in pressed = false })
            .overlay {
                if !started {
                    VStack(spacing: 8) {
                        Text(verbatim: "Tap to start · tap to jump").font(.headline)
                        Text(verbatim: "Dodge the spikes").font(.callout).foregroundStyle(.secondary)
                    }
                    .foregroundStyle(.white).allowsHitTesting(false)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

// MARK: - 4. Thanks

private struct ThanksScreen: View {
    let score: Int
    let again: () -> Void
    let close: () -> Void
    private let lines = [
        "Thanks to FS, my first friend who even thought about developing an app without being a proper developer. Now he spends most of his time playing GTA\u{00A0}6.",
        "Thanks to MV, my zentensivism master, whom I'm now bringing to the dark side of gravel.",
        "Thanks to all the alpha testers, who also happen to be my friends."
    ]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(verbatim: "Flatline · score \(score)").font(.caption.monospaced()).foregroundStyle(.pink)
                Text(verbatim: "Thanks to").font(.largeTitle.bold())
                    .foregroundStyle(LinearGradient(colors: [.pink, .purple, .cyan], startPoint: .leading, endPoint: .trailing))
                ForEach(lines, id: \.self) { Text(verbatim: $0).font(.title3) }
                HStack(spacing: 12) {
                    Button(action: again) { Label { Text(verbatim: "Play again") } icon: { Image(systemName: "arrow.clockwise") }.frame(maxWidth: .infinity, minHeight: 44) }
                        .buttonStyle(.borderedProminent).tint(.pink)
                    Button(action: close) { Text(verbatim: "Close").frame(maxWidth: .infinity, minHeight: 44) }
                        .buttonStyle(.bordered).tint(.white)
                }
                .padding(.top, 8)
            }
            .foregroundStyle(.white)
            .padding(28)
            .padding(.top, 40)
        }
    }
}
