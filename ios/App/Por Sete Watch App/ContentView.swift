import SwiftUI
import WatchKit
import Combine

private enum PorSetePalette {
    static let backgroundTop = Color(red: 0.027, green: 0.067, blue: 0.110)
    static let backgroundMiddle = Color(red: 0.051, green: 0.141, blue: 0.251)
    static let backgroundBottom = Color(red: 0.039, green: 0.090, blue: 0.153)
    static let buttonTop = Color(red: 0.149, green: 0.400, blue: 0.635)
    static let buttonBottom = Color(red: 0.094, green: 0.290, blue: 0.471)
    static let secondaryText = Color(red: 0.616, green: 0.800, blue: 1.000)
}

private struct PrimaryButton: ButtonStyle {
    var minHeight: CGFloat = 42

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .background(
                LinearGradient(
                    colors: [PorSetePalette.buttonTop, PorSetePalette.buttonBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
    }
}

private struct KeyButton: ButtonStyle {
    var height: CGFloat = 33
    var fontSize: CGFloat = 18
    var accent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: fontSize, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
            .background(
                accent
                    ? Color.green.opacity(configuration.isPressed ? 0.65 : 0.85)
                    : Color.white.opacity(configuration.isPressed ? 0.15 : 0.075)
            )
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9)
                    .stroke(.white.opacity(0.10))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
    }
}

struct ContentView: View {
    private enum Screen {
        case home
        case settings
    }

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var settings = WatchSettings()
    @StateObject private var game = WatchGameEngine()
    @State private var shell: Screen = .home
    @State private var showExitConfirmation = false
    @State private var longPressStartedAt: Date?
    @State private var longPressTask: Task<Void, Never>?

    private let ticker = Timer.publish(every: 0.10, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    PorSetePalette.backgroundTop,
                    PorSetePalette.backgroundMiddle,
                    PorSetePalette.backgroundBottom
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            content
        }
        .onReceive(ticker) { now in
            if longPressStartedAt == nil {
                game.tick(now: now)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                cancelLongPressCandidate()
                game.pauseForBackground()
            }
        }
        .alert(settings.text("paused"), isPresented: $game.backgroundPaused) {
            Button(settings.text("resume")) {
                game.resumeFromBackground()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if showExitConfirmation && game.screen == .playing {
            exitConfirmationView
        } else if let mistake = game.mistake {
            mistakeView(mistake)
        } else if game.screen == .playing {
            gameView
        } else if game.screen == .victory || game.screen == .gameOver {
            resultView
        } else {
            switch shell {
            case .home:
                homeView
            case .settings:
                settingsView
            }
        }
    }

    @ViewBuilder
    private var homeView: some View {
        let smallWatch = WKInterfaceDevice.current().screenBounds.width < 195

        if smallWatch {
            VStack(spacing: 6) {
                Text("/7")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: PorSetePalette.secondaryText.opacity(0.25), radius: 8)

                Text("Por Sete")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(PorSetePalette.secondaryText)

                Button(settings.text("start")) {
                    startGame()
                }
                .buttonStyle(PrimaryButton(minHeight: 36))
                .padding(.horizontal, 10)

                Spacer()
                    .frame(height: 2)

                Button {
                    shell = .settings
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 38, height: 38)
                        .background(.white.opacity(0.07))
                        .clipShape(Circle())
                        .accessibilityLabel(settings.text("settings"))
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(.vertical, 2)
            .frame(maxHeight: .infinity, alignment: .center)
        } else {
            VStack(spacing: 10) {
                Spacer(minLength: 4)

                Text("/7")
                    .font(.system(size: 46, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: PorSetePalette.secondaryText.opacity(0.25), radius: 10)

                Text("Por Sete")
                    .font(.headline)
                    .foregroundStyle(PorSetePalette.secondaryText)

                Button(settings.text("start")) {
                    startGame()
                }
                .buttonStyle(PrimaryButton())
                .padding(.horizontal, 8)

                Spacer()

                Button {
                    shell = .settings
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.07))
                        .clipShape(Circle())
                        .accessibilityLabel(settings.text("settings"))
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(.vertical, 4)
        }
    }

    private var settingsView: some View {
        NavigationStack {
            Form {
                Section(settings.text("criterion")) {
                    Picker(
                        settings.text("criterion"),
                        selection: Binding(
                            get: { settings.answerMode },
                            set: { settings.answerMode = $0 }
                        )
                    ) {
                        ForEach(WatchAnswerMode.allCases) { mode in
                            Text(settings.modeName(mode)).tag(mode)
                        }
                    }
                }

                Section(settings.text("minimum")) {
                    Picker(
                        settings.text("minimum"),
                        selection: Binding(
                            get: { settings.minimumDecimals },
                            set: { settings.minimumDecimals = $0 }
                        )
                    ) {
                        Text(settings.text("free")).tag(0)
                        ForEach(1...10, id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                }

                Section(settings.text("difficulty")) {
                    Picker(
                        settings.text("difficulty"),
                        selection: Binding(
                            get: { settings.difficulty },
                            set: { settings.difficulty = $0 }
                        )
                    ) {
                        ForEach(WatchDifficulty.allCases) { difficulty in
                            Text(settings.difficultyName(difficulty)).tag(difficulty)
                        }
                    }
                }

                Section(settings.text("language")) {
                    Picker(
                        settings.text("language"),
                        selection: Binding(
                            get: { settings.languageMode },
                            set: { settings.languageMode = $0 }
                        )
                    ) {
                        ForEach(WatchLanguage.ordered()) { language in
                            Text(language == .auto ? settings.text("automatic") : language.nativeName).tag(language)
                        }
                    }
                }
            }
            .navigationTitle(settings.text("settings"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        shell = .home
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                }
            }
        }
    }

    private var gameView: some View {
        GeometryReader { geometry in
            let rowGap: CGFloat = 2
            let columnGap: CGFloat = 4
            let width = geometry.size.width
            let height = geometry.size.height
            let unit = (width - columnGap * 2) / 3
            let deviceWidth = WKInterfaceDevice.current().screenBounds.width

            let smallWatch = deviceWidth < 195
            let ultraWatch = deviceWidth >= 205
            let anchoredWatch = smallWatch || ultraWatch
            let compactWatch = height < 205

            let headerHeight: CGFloat = smallWatch ? 26 : (ultraWatch ? 32 : (compactWatch ? 30 : 34))
            let sideWidth: CGFloat = smallWatch ? 34 : (compactWatch ? 34 : 38)
            let numberFont: CGFloat = smallWatch ? 42 : (compactWatch ? 42 : (height < 235 ? 46 : 49))
            let divisionFont: CGFloat = smallWatch ? 11 : (compactWatch ? 11 : 13)
            let sideFont: CGFloat = smallWatch ? 8.5 : (compactWatch ? 8.5 : 9.5)
            let answerHeight: CGFloat = smallWatch ? 23 : (ultraWatch ? 32 : (compactWatch ? 20 : 22))
            let answerFont: CGFloat = smallWatch ? 24 : (ultraWatch ? 30 : (compactWatch ? 21 : 23))

            // Series 11 and Ultra use a true bottom-anchored vertical budget.
            // Ultra gets a larger answer strip and a larger bottom inset so the
            // Enter key remains fully inside the curved display.
            let keyboardBottomInset: CGFloat = smallWatch ? 4 : (ultraWatch ? 8 : 0)
            let keyboardTopGap: CGFloat = smallWatch ? 4 : (ultraWatch ? 3 : rowGap)
            let keyboardAvailableHeight = max(
                0,
                height - headerHeight - answerHeight - keyboardTopGap - keyboardBottomInset
            )

            // Series 11 geometry stays as approved.
            let smallEnterKeyHeight = min(36, max(26, keyboardAvailableHeight * 0.20))
            let smallMainKeyHeight = max(
                1,
                (keyboardAvailableHeight - smallEnterKeyHeight - rowGap * 4) / 4
            )

            // Ultra trades a small amount of Enter height for a much more legible
            // answer while keeping the numeric rows large and fitting exactly.
            let ultraEnterKeyHeight = min(32, max(26, keyboardAvailableHeight * 0.17))
            let ultraMainKeyHeight = max(
                1,
                (keyboardAvailableHeight - ultraEnterKeyHeight - rowGap * 4) / 4
            )

            // Intermediate Watches preserve the previous geometry.
            let totalGaps = rowGap * 6
            let regularAvailableKeys = max(
                0,
                height - headerHeight - answerHeight - totalGaps
            )
            let regularRawMainKeyHeight = (regularAvailableKeys - 28) / 4
            let regularMainKeyHeight = max(27, min(35, regularRawMainKeyHeight))
            let regularEnterKeyHeight = max(
                24,
                min(36, regularAvailableKeys - regularMainKeyHeight * 4)
            )

            let mainKeyHeight = smallWatch ? smallMainKeyHeight : (ultraWatch ? ultraMainKeyHeight : regularMainKeyHeight)
            let enterKeyHeight = smallWatch ? smallEnterKeyHeight : (ultraWatch ? ultraEnterKeyHeight : regularEnterKeyHeight)
            let keyFont = max(17, min(21, mainKeyHeight * 0.56))
            let enterKeyFont = max(16, min(20, enterKeyHeight * 0.56))
            let headerLift: CGFloat = smallWatch ? -13 : -9
            let stackLift: CGFloat = anchoredWatch ? 0 : -6

            VStack(spacing: anchoredWatch ? 0 : rowGap) {
                HStack(alignment: .top, spacing: 2) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(settings.text("phase")) \(game.phase)")
                            .lineLimit(1)
                        if let left = game.timeLeft() {
                            Text(String(format: "%.1f s", left))
                                .monospacedDigit()
                                .lineLimit(1)
                        } else {
                            Text(" ")
                                .accessibilityHidden(true)
                        }
                    }
                    .font(.system(size: sideFont, weight: .semibold, design: .rounded))
                    .foregroundStyle(PorSetePalette.secondaryText)
                    .frame(width: sideWidth, height: headerHeight, alignment: .topLeading)
                    .offset(y: headerLift)

                    VStack(spacing: -7) {
                        Text("\(game.number)")
                            .font(.system(size: numberFont, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.70)
                        Text("÷ 7")
                            .font(.system(size: divisionFont, weight: .bold, design: .rounded))
                            .foregroundStyle(PorSetePalette.secondaryText)
                    }
                    .frame(maxWidth: .infinity, maxHeight: headerHeight, alignment: .top)
                    .offset(y: headerLift)

                    VStack(alignment: .trailing, spacing: 1) {
                        Text("✓\(game.correctInPhase)/10")
                        Text("✕\(game.errors)/3")
                    }
                    .font(.system(size: sideFont, weight: .semibold, design: .rounded))
                    .foregroundStyle(PorSetePalette.secondaryText)
                    .monospacedDigit()
                    .frame(width: sideWidth, height: headerHeight, alignment: .topTrailing)
                    .offset(y: headerLift)
                }
                .frame(height: headerHeight, alignment: .top)

                let displayed = game.displayedInput(language: settings.language)
                Text(displayed.isEmpty ? " " : displayed)
                    .font(.system(size: answerFont, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .frame(maxWidth: .infinity, minHeight: answerHeight, maxHeight: answerHeight)
                    .background(.black.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                if anchoredWatch {
                    Spacer(minLength: keyboardTopGap)
                }

                VStack(spacing: rowGap) {
                    ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]], id: \.self) { row in
                        HStack(spacing: columnGap) {
                            ForEach(row, id: \.self) { value in
                                Button(value) {
                                    game.appendDigit(value)
                                }
                                .buttonStyle(KeyButton(height: mainKeyHeight, fontSize: keyFont))
                            }
                        }
                        .frame(height: mainKeyHeight)
                    }

                    HStack(spacing: columnGap) {
                        Button(game.decimalKey(language: settings.language)) {
                            game.appendDigit("decimal")
                        }
                        .buttonStyle(KeyButton(height: mainKeyHeight, fontSize: keyFont))
                        .frame(width: unit)
                        .accessibilityLabel(settings.text("decimalSeparator"))

                        Button("0") {
                            game.appendDigit("0")
                        }
                        .buttonStyle(KeyButton(height: mainKeyHeight, fontSize: keyFont))
                        .frame(width: unit)

                        Button {
                            game.backspace()
                        } label: {
                            Image(systemName: "delete.left")
                        }
                        .buttonStyle(KeyButton(height: mainKeyHeight, fontSize: keyFont))
                        .frame(width: unit)
                        .accessibilityLabel(settings.text("delete"))
                    }
                    .frame(height: mainKeyHeight)

                    HStack(spacing: columnGap) {
                        Spacer(minLength: 0)

                        Button {
                            submitAnswer()
                        } label: {
                            Image(systemName: "return")
                                .font(.system(size: max(16, enterKeyFont), weight: .black))
                        }
                        .buttonStyle(KeyButton(height: enterKeyHeight, fontSize: enterKeyFont, accent: true))
                        .frame(width: unit * 2.05)
                        .accessibilityLabel(settings.text("submit"))

                        Spacer(minLength: 0)
                    }
                    .frame(height: enterKeyHeight)
                }
                .padding(.bottom, keyboardBottomInset)
            }
            .padding(.horizontal, 2)
            .offset(y: stackLift)
            .frame(maxHeight: .infinity, alignment: .top)
        }
        // Series 11 42mm and Ultra can leave visible room below the keyboard
        // because that lower region is outside GeometryReader's safe area.
        // Reclaim only the bottom edge on the two layouts that use bottom
        // anchoring. The top safe-area (system clock) remains protected.
        .ignoresSafeArea(
            .container,
            edges: {
                let width = WKInterfaceDevice.current().screenBounds.width
                return (width < 195 || width >= 205) ? .bottom : []
            }()
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    beginLongPressCandidate()
                }
                .onEnded { _ in
                    cancelLongPressCandidate()
                }
        )
    }

    private func mistakeView(_ mistake: WatchMistake) -> some View {
        let entered = mistake.timeout
            ? settings.text("timeout")
            : localized(mistake.entered)
        let smallWatch = WKInterfaceDevice.current().screenBounds.width < 195

        return ScrollView {
            VStack(spacing: smallWatch ? 6 : 8) {
                Text(mistake.timeout ? settings.text("timeout") : settings.text("incorrect"))
                    .font(.headline)
                    .foregroundStyle(mistake.timeout ? PorSetePalette.secondaryText : .orange)

                Text("\(mistake.number) ÷ 7 = ?")
                    .font(.system(size: smallWatch ? 21 : 24, weight: .black, design: .rounded))
                    .monospacedDigit()

                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("✓")
                            .foregroundStyle(.green)
                        Text("\(settings.text("correctAnswer")): \(localized(mistake.correct))")
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("✕")
                            .foregroundStyle(.red)
                        Text("\(settings.text("yourAnswer")): \(entered)")
                            .lineLimit(1)
                            .minimumScaleFactor(0.50)
                    }
                }
                .font(.system(size: smallWatch ? 13 : 15, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)

                Button(settings.text("continue")) {
                    game.continueAfterMistake()
                }
                .buttonStyle(PrimaryButton(minHeight: smallWatch ? 34 : 38))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, smallWatch ? 4 : 7)
        }
    }

    private var exitConfirmationView: some View {
        let smallWatch = WKInterfaceDevice.current().screenBounds.width < 195

        return VStack(spacing: smallWatch ? 8 : 10) {
            Image(systemName: "questionmark.circle")
                .font(.system(size: smallWatch ? 27 : 31, weight: .semibold))
                .foregroundStyle(PorSetePalette.secondaryText)

            Text(settings.text("endGameQuestion"))
                .font(.system(size: smallWatch ? 18 : 20, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)

            Button(settings.text("returnToGame")) {
                returnToGameFromExitConfirmation()
            }
            .buttonStyle(PrimaryButton(minHeight: smallWatch ? 34 : 38))

            Button(role: .destructive) {
                endGameFromExitConfirmation()
            } label: {
                Text(settings.text("endGame"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var resultView: some View {
        VStack(spacing: 9) {
            Text(game.screen == .victory ? "🎉 \(settings.text("victory"))" : settings.text("gameOver"))
                .font(.title3.bold())

            Text(String(format: "%.2f s", game.finalElapsed))
                .font(.system(.title2, design: .rounded, weight: .bold))
                .monospacedDigit()

            Text("✓ \(game.totalCorrect)   ✕ \(game.errors)")
                .foregroundStyle(PorSetePalette.secondaryText)

            Button(settings.text("again")) {
                startGame()
            }
            .buttonStyle(PrimaryButton())

            Button(settings.text("menu")) {
                game.goHome()
                shell = .home
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 8)
    }

    private func beginLongPressCandidate() {
        guard
            game.screen == .playing,
            game.mistake == nil,
            !game.backgroundPaused,
            !game.exitConfirmationPaused,
            !showExitConfirmation,
            longPressStartedAt == nil
        else { return }

        let startedAt = Date()
        longPressStartedAt = startedAt
        longPressTask?.cancel()
        longPressTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard
                !Task.isCancelled,
                longPressStartedAt == startedAt,
                game.screen == .playing,
                game.mistake == nil,
                !game.backgroundPaused,
                !game.exitConfirmationPaused,
                !showExitConfirmation
            else { return }

            game.pauseForExitConfirmation(at: startedAt)
            guard game.exitConfirmationPaused else { return }
            showExitConfirmation = true
            longPressStartedAt = nil
            longPressTask = nil
            WKInterfaceDevice.current().play(.click)
        }
    }

    private func cancelLongPressCandidate() {
        longPressTask?.cancel()
        longPressTask = nil
        longPressStartedAt = nil
    }

    private func returnToGameFromExitConfirmation() {
        cancelLongPressCandidate()
        game.resumeFromExitConfirmation()
        showExitConfirmation = false
    }

    private func endGameFromExitConfirmation() {
        cancelLongPressCandidate()
        showExitConfirmation = false
        game.goHome()
        shell = .home
    }

    private func localized(_ value: String) -> String {
        value.replacingOccurrences(of: ".", with: settings.language.decimalSeparator)
    }

    private func startGame() {
        cancelLongPressCandidate()
        showExitConfirmation = false
        shell = .home
        game.startGame(settings: settings)
    }

    private func submitAnswer() {
        game.submitAnswer()
    }
}
