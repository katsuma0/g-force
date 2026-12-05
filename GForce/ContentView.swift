import SwiftUI

struct ContentView: View {
    let model: MotionModel
    @State private var showBoard = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("G-FORCE")
                    .font(.system(.headline, design: .rounded).weight(.heavy))
                    .tracking(4)
                Spacer()
                Button {
                    showBoard = true
                } label: {
                    Image(systemName: "trophy.fill")
                        .font(.title3)
                }
                .accessibilityLabel("Leaderboard")
            }

            GaugeView(value: model.current, peak: model.sessionPeak)
                .frame(width: 250, height: 250)

            RatingLabel(g: model.sessionPeak)

            GraphView(samples: model.history.values)
                .frame(height: 80)

            HStack(spacing: 12) {
                StatTile(title: "Session peak", value: model.sessionPeak, highlight: false)
                StatTile(title: "All-time record", value: model.store.record, highlight: model.justSetRecord)
            }

            Button("Reset session", systemImage: "arrow.counterclockwise") {
                model.resetSession()
            }
            .font(.subheadline)
            .tint(.gray)

            Spacer(minLength: 0)

            ChallengePanel(model: model)
        }
        .padding()
        .background(Color.black.ignoresSafeArea())
        .onAppear {
            model.start()
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.start()
            } else {
                model.stop()
            }
        }
        .sheet(isPresented: $showBoard) {
            LeaderboardView(store: model.store)
        }
        .overlay {
            if !model.isAvailable {
                ContentUnavailableView(
                    "No motion sensor",
                    systemImage: "iphone.slash",
                    description: Text("You need a real iPhone for this. The simulator can't feel you swing it.")
                )
                .background(Color.black)
            }
        }
    }
}

extension GRating {
    var color: Color {
        switch self {
        case .couch: return .green
        case .rollerCoaster: return .yellow
        case .f1: return .orange
        case .fighterPilot: return .red
        case .blackout: return .purple
        }
    }
}

struct GaugeView: View {
    let value: Double
    let peak: Double

    static let maxG = 8.0
    private let sweep = 0.75

    private func fraction(_ g: Double) -> Double {
        min(max(g / Self.maxG, 0), 1) * sweep
    }

    var body: some View {
        ZStack {
            arc(to: sweep, color: .white.opacity(0.08))
            arc(to: fraction(value), color: GRating(g: value).color)
                .animation(.easeOut(duration: 0.08), value: value)

            Circle()
                .trim(from: max(0, fraction(peak) - 0.004), to: fraction(peak) + 0.004)
                .stroke(Color.white, style: StrokeStyle(lineWidth: 28, lineCap: .butt))
                .rotationEffect(.degrees(135))
                .opacity(peak > 0 ? 1 : 0)

            VStack(spacing: 0) {
                Text(value, format: .number.precision(.fractionLength(2)))
                    .font(.system(size: 66, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("G")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(10)
    }

    private func arc(to end: Double, color: Color) -> some View {
        Circle()
            .trim(from: 0, to: end)
            .stroke(color, style: StrokeStyle(lineWidth: 18, lineCap: .round))
            .rotationEffect(.degrees(135))
    }
}

struct RatingLabel: View {
    let g: Double

    var body: some View {
        let rating = GRating(g: g)
        VStack(spacing: 4) {
            Text(rating.title.uppercased())
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .foregroundStyle(rating.color)
            Text(rating.blurb)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

struct GraphView: View {
    let samples: [Double]

    var body: some View {
        Canvas { ctx, size in
            guard samples.count > 1 else { return }
            let top = max(4, samples.max() ?? 0)
            let step = size.width / CGFloat(samples.count - 1)

            let oneG = size.height * (1 - CGFloat(1 / top))
            var baseline = Path()
            baseline.move(to: CGPoint(x: 0, y: oneG))
            baseline.addLine(to: CGPoint(x: size.width, y: oneG))
            ctx.stroke(baseline, with: .color(.white.opacity(0.2)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

            var line = Path()
            for (i, g) in samples.enumerated() {
                let point = CGPoint(x: CGFloat(i) * step, y: size.height * (1 - CGFloat(g / top)))
                if i == 0 {
                    line.move(to: point)
                } else {
                    line.addLine(to: point)
                }
            }
            ctx.stroke(line, with: .color(.accentColor), lineWidth: 2)
        }
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
    }
}

struct StatTile: View {
    let title: String
    let value: Double
    let highlight: Bool

    var body: some View {
        VStack(spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text("\(value, format: .number.precision(.fractionLength(2))) G")
                .font(.system(.title2, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(highlight ? Color.accentColor : .primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.07)))
    }
}

struct ChallengePanel: View {
    let model: MotionModel

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { context in
            content(now: context.date)
                .frame(maxWidth: .infinity, minHeight: 110)
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        switch model.round.phase {
        case .idle:
            VStack(spacing: 8) {
                Text("Think you can hit 5 G? You get 5 seconds.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                startButton(title: "Start challenge")
            }

        case .countdown(let until):
            VStack(spacing: 4) {
                Text("Grip it tight...")
                    .foregroundStyle(.secondary)
                Text("\(max(1, Int(until.timeIntervalSince(now).rounded(.up))))")
                    .font(.system(size: 54, weight: .heavy, design: .rounded))
            }

        case .live(let until):
            VStack(spacing: 4) {
                Text("SWING!")
                    .font(.system(.title, design: .rounded).weight(.heavy))
                    .foregroundStyle(Color.accentColor)
                Text("\(max(0, until.timeIntervalSince(now)), format: .number.precision(.fractionLength(1)))s left  |  best \(model.round.peak, format: .number.precision(.fractionLength(2))) G")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

        case .done(let peak):
            VStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("You hit")
                        .foregroundStyle(.secondary)
                    Text("\(peak, format: .number.precision(.fractionLength(2))) G")
                        .font(.system(.title, design: .rounded).weight(.heavy))
                        .foregroundStyle(GRating(g: peak).color)
                }
                Text(rankText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                startButton(title: "Go again")
            }
        }
    }

    private var rankText: String {
        guard let rank = model.lastRank else { return "Didn't crack the top 10. Swing harder." }
        return rank == 1 ? "That's your new #1. Nice." : "That's #\(rank) on your board."
    }

    private func startButton(title: String) -> some View {
        Button {
            model.startRound()
        } label: {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
        .disabled(!model.isAvailable)
    }
}

struct LeaderboardView: View {
    let store: ScoreStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmClear = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Text("All-time record")
                        Spacer()
                        Text("\(store.record, format: .number.precision(.fractionLength(2))) G")
                            .monospacedDigit()
                            .bold()
                    }
                }

                Section("Top challenge runs") {
                    if store.entries.isEmpty {
                        Text("Nothing here yet. Run a challenge and put a number on the board.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(Array(store.entries.enumerated()), id: \.element.id) { index, entry in
                        HStack {
                            Text("#\(index + 1)")
                                .foregroundStyle(.secondary)
                                .frame(width: 36, alignment: .leading)
                            VStack(alignment: .leading) {
                                Text(GRating(g: entry.g).title)
                                    .foregroundStyle(GRating(g: entry.g).color)
                                Text(entry.date, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(entry.g, format: .number.precision(.fractionLength(2))) G")
                                .monospacedDigit()
                                .bold()
                        }
                    }
                }
            }
            .navigationTitle("Leaderboard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Clear", role: .destructive) { confirmClear = true }
                        .disabled(store.entries.isEmpty && store.record == 0)
                }
            }
            .confirmationDialog("Wipe every score?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Clear all scores", role: .destructive) { store.clear() }
            }
        }
    }
}

#Preview {
    ContentView(model: MotionModel())
}
