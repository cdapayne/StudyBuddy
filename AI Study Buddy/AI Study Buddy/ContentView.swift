//
//  ContentView.swift
//  AI Study Buddy
//
//  Created by Backup Admin on 9/17/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = QuizViewModel()

    var body: some View {
        ZStack {
            BubbleBackground()

            VStack(spacing: 24) {
                if viewModel.phase == .entry {
                    header
                }

                ScrollView {
                    VStack(spacing: 28) {
                        switch viewModel.phase {
                        case .entry:
                            EntryView(viewModel: viewModel)
                        case .quiz:
                            QuizFlowView(viewModel: viewModel)
                        case .results:
                            if let report = viewModel.latestReport {
                                ResultsView(
                                    report: report,
                                    onTryAgain: viewModel.restart,
                                    onSelectDifferentTest: viewModel.goBackToStart,
                                    onSubmit: viewModel.submitGrade,
                                    isSubmitting: viewModel.isSubmitting
                                )
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 60)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 36)
            .padding(.bottom, 24)
        }
        .animation(.spring(duration: 0.35), value: viewModel.phase)
        .alert(item: $viewModel.alert) { content in
            Alert(
                title: Text(content.title),
                message: Text(content.message),
                dismissButton: .default(Text(content.buttonTitle))
            )
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            Text("Study Buddy")
                .font(.system(size: 44, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.bubbleText)
                .shadow(color: Color.white.opacity(0.25), radius: 10, x: 0, y: 6)
                .shadow(color: Color.black.opacity(0.15), radius: 12, x: 0, y: 8)

            Text(viewModel.headerSubtitle)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.bubbleText.opacity(0.9))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.2))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        )
    }
}

// MARK: - Entry View

private struct EntryView: View {
    @ObservedObject var viewModel: QuizViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 22) {
            Text("Enter your secret test code to get started!")
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.bubbleText)

            TextField("e.g. baseball", text: $viewModel.code)
                .disableAutocorrection(true)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white.opacity(0.35))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(Color.bubbleBlue.opacity(0.6), lineWidth: 2)
                        )
                )
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 6)
                .focused($isFocused)

            VStack(spacing: 8) {
                Button(action: viewModel.loadTest) {
                    Label("Load My Test", systemImage: "sparkles")
                        .font(.title3.weight(.semibold))
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BubblyButtonStyle(gradient: .primary))
                .disabled(viewModel.isLoading)

                if viewModel.isLoading {
                    ProgressView("Gathering questions…")
                        .tint(Color.bubbleBlue)
                        .padding(.top, 4)
                }
            }

            Divider()
                .background(Color.white.opacity(0.5))
                .padding(.vertical, 8)

            VStack(spacing: 8) {
                HStack(spacing: 12) {
                    Image(systemName: "lightbulb.fill")
                        .font(.title2)
                        .foregroundStyle(Color.bubbleYellow)
                    Text("Need a code? Try \"baseball\" for a live practice quiz.")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(Color.bubbleText.opacity(0.85))
                        .multilineTextAlignment(.leading)
                }

                Text("You can replace the JSON file later to plug in real classroom quizzes.")
                    .font(.footnote)
                    .foregroundStyle(Color.bubbleText.opacity(0.75))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(26)
        .frame(maxWidth: .infinity)
        .background(GlassCard())
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { isFocused = true } }
    }
}

// MARK: - Quiz Flow View

private struct QuizFlowView: View {
    @ObservedObject var viewModel: QuizViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            if let question = viewModel.currentQuestion {
                VStack(alignment: .leading, spacing: 12) {
                    Text(question.testName.isEmpty ? "Practice Mode" : question.testName)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color.bubbleText.opacity(0.85))

                    ProgressView(value: viewModel.progressValue, total: viewModel.totalValue)
                        .tint(Color.bubbleBlue)
                        .scaleEffect(x: 1, y: 1.4, anchor: .center)

                    Text("Question \(viewModel.currentIndex + 1) of \(viewModel.questions.count)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.bubbleText.opacity(0.7))
                }

                QuestionCardView(
                    question: question,
                    response: Binding(
                        get: { viewModel.responses[question.id] },
                        set: { viewModel.update(answer: $0, for: question) }
                    ),
                    onAnswered: {
                        // For single-choice, auto-advance unless last question
                        if question.type == .multipleChoice || question.type == .unknown {
                            if !viewModel.isOnLastQuestion {
                                viewModel.advance()
                            }
                        }
                    }
                )

                HStack(spacing: 16) {
                    if viewModel.currentIndex > 0 {
                        Button(action: viewModel.goToPreviousQuestion) {
                            Label("Back", systemImage: "arrow.left")
                                .font(.headline)
                        }
                        .buttonStyle(BubblyButtonStyle(gradient: .secondary))
                    }
                    Spacer()
                    // Only show Next/See My Score for multi-select or write-in
                    if question.type == .selectEach || question.type == .writeIn || viewModel.isOnLastQuestion {
                        Button(action: viewModel.advance) {
                            Label(viewModel.isOnLastQuestion ? "See My Score" : "Next", systemImage: viewModel.isOnLastQuestion ? "checkmark.circle.fill" : "arrow.right")
                                .font(.headline)
                        }
                        .buttonStyle(BubblyButtonStyle(gradient: .primary))
                        .disabled(!viewModel.canAdvance)
                    }
                }
            }
        }
        .padding(26)
        .frame(maxWidth: .infinity)
        .background(GlassCard())
    }
}

// MARK: - Question Card

private struct QuestionCardView: View {
    let question: Question
    @Binding var response: AnswerSubmission?
    var onAnswered: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if let imageURL = question.imageURL {
                AsyncImage(url: imageURL) { phase in
                    switch phase {
                    case .empty:
                        ZStack {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(Color.white.opacity(0.2))
                            ProgressView()
                                .tint(Color.bubbleBlue)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 180)
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .stroke(Color.white.opacity(0.45), lineWidth: 1.5)
                            )
                    case .failure:
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color.white.opacity(0.2))
                            .frame(maxWidth: .infinity)
                            .frame(height: 180)
                            .overlay(
                                VStack(spacing: 8) {
                                    Image(systemName: "photo")
                                        .font(.largeTitle)
                                        .foregroundStyle(Color.bubbleText.opacity(0.6))
                                    Text("Image unavailable")
                                        .font(.caption)
                                        .foregroundStyle(Color.bubbleText.opacity(0.6))
                                }
                            )
                    @unknown default:
                        EmptyView()
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(question.titleLabel)
                    .font(.headline)
                    .foregroundStyle(Color.bubbleText.opacity(0.8))

                Text(question.question)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.bubbleText)

                Text(question.instructions)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(Color.bubbleText.opacity(0.75))
            }

            switch question.type {
            case .multipleChoice, .unknown:
                ForEach(question.options) { option in
                    let isSelected = response?.selectedLetters.contains(option.letter) ?? false
                    ChoiceBubble(
                        text: "\(option.letter). \(option.text)",
                        isSelected: isSelected
                    ) {
                        if isSelected {
                            response = nil
                        } else {
                            response = .single(option.letter)
                            onAnswered?()
                        }
                    }
                }
            case .selectEach:
                ForEach(question.options) { option in
                    ChoiceBubble(
                        text: "\(option.letter). \(option.text)",
                        isSelected: response?.selectedLetters.contains(option.letter) ?? false
                    ) {
                        var selections = response?.selectedLetters ?? []
                        if selections.contains(option.letter) {
                            selections.remove(option.letter)
                        } else {
                            selections.insert(option.letter)
                        }
                        response = selections.isEmpty ? nil : .multiple(selections)
                    }
                }
            case .writeIn:
                let binding = Binding(
                    get: { response?.textValue ?? "" },
                    set: { newValue in
                        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                        response = trimmed.isEmpty ? nil : .text(newValue)
                    }
                )

                VStack(alignment: .leading, spacing: 12) {
                    TextField("Type your answer here", text: binding, axis: .vertical)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(Color.white.opacity(0.3))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .stroke(Color.bubbleBlue.opacity(0.5), lineWidth: 1.5)
                                )
                        )
                        .lineLimit(3, reservesSpace: true)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(Color.bubbleText)
                        .submitLabel(.done)

                    Text("Tip: Spelling doesn't have to be perfect—we'll check the idea!")
                        .font(.footnote)
                        .foregroundStyle(Color.bubbleText.opacity(0.65))
                }
            }
        }
    }
}

// MARK: - Choice Bubble

private struct ChoiceBubble: View {
    let text: String
    let isSelected: Bool
    let action: () -> Void

    init(text: String, isSelected: Bool, action: @escaping () -> Void) {
        self.text = text
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack {
                Text(text)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isSelected ? Color.white : Color.bubbleText)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Color.white)
                        .font(.title3)
                        .transition(.scale)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(bubbleBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.7) : Color.bubbleBlue.opacity(0.45), lineWidth: 2)
            )
            .shadow(color: Color.black.opacity(isSelected ? 0.18 : 0.08), radius: isSelected ? 10 : 6, x: 0, y: 6)
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.18), value: isSelected)
    }

    private var bubbleBackground: AnyShapeStyle {
        if isSelected {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [Color.bubbleBlue, Color.bubblePurple],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        } else {
            return AnyShapeStyle(Color.white.opacity(0.55))
        }
    }
}

// MARK: - Results View

private struct ResultsView: View {
    let report: GradeReport
    let onTryAgain: () -> Void
    let onSelectDifferentTest: () -> Void
    let onSubmit: () -> Void
    let isSubmitting: Bool

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 12) {
                Text(report.cheerMessage)
                    .font(.largeTitle.weight(.heavy))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.bubbleText)

                Text(report.summaryLine)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.bubbleText.opacity(0.85))

                Text("Test name: \(report.testName) • Code: \(report.code)")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color.bubbleText.opacity(0.7))
            }
            .padding(.vertical, 6)

            VStack(spacing: 16) {
                ForEach(report.questionSummaries) { summary in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .center, spacing: 12) {
                            Circle()
                                .fill(summary.isCorrect ? Color.bubbleGreen : Color.bubblePink)
                                .frame(width: 44, height: 44)
                                .overlay(
                                    Image(systemName: summary.isCorrect ? "hand.thumbsup.fill" : "lightbulb")
                                        .font(.title2)
                                        .foregroundStyle(Color.white)
                                )

                            Text(summary.prompt)
                                .font(.headline)
                                .foregroundStyle(Color.bubbleText)
                                .multilineTextAlignment(.leading)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Label {
                                Text(summary.userAnswer)
                            } icon: {
                                Image(systemName: summary.isCorrect ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            }
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(summary.isCorrect ? Color.bubbleGreen : Color.bubblePink)
                            .labelStyle(.titleAndIcon)

                            if !summary.isCorrect {
                                Label {
                                    Text(summary.correctAnswer)
                                } icon: {
                                    Image(systemName: "graduationcap.fill")
                                }
                                .font(.callout)
                                .foregroundStyle(Color.bubbleText.opacity(0.85))
                            }

                            if let explanation = summary.explanation, !explanation.isEmpty {
                                Text(explanation)
                                    .font(.footnote)
                                    .foregroundStyle(Color.bubbleText.opacity(0.7))
                            }
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(GlassCard())
                }
            }

            VStack(spacing: 12) {
                Button(action: onTryAgain) {
                    Label("Try the Test Again", systemImage: "arrow.counterclockwise.circle.fill")
                        .font(.title3.weight(.semibold))
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BubblyButtonStyle(gradient: .primary))

                Button(action: onSelectDifferentTest) {
                    Label("Pick a Different Quiz", systemImage: "list.bullet")
                        .font(.headline)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BubblyButtonStyle(gradient: .secondary))

                Button(action: onSubmit) {
                    if isSubmitting {
                        HStack {
                            ProgressView()
                                .tint(Color.white)
                            Text("Sending Grade…")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    } else {
                        Label("Submit My Grade", systemImage: "paperplane.fill")
                            .font(.headline)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(BubblyButtonStyle(gradient: .accent))
                .disabled(isSubmitting)
            }
        }
        .padding(26)
        .frame(maxWidth: .infinity)
        .background(GlassCard())
    }
}

// MARK: - Shared Views & Styles

private struct GlassCard: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 32, style: .continuous)
            .fill(Color.white.opacity(0.18))
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .stroke(Color.white.opacity(0.35), lineWidth: 1.5)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 14, x: 0, y: 10)
    }
}

private struct BubbleBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark ? darkColors : lightColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color.white.opacity(0.16))
                .frame(width: 240)
                .offset(x: -160, y: -280)

            Circle()
                .fill(Color.white.opacity(0.1))
                .frame(width: 320)
                .offset(x: 180, y: 260)

            Circle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 180)
                .offset(x: 120, y: -260)
        }
    }

    private var lightColors: [Color] {
        [Color(red: 0.96, green: 0.76, blue: 1.0),
         Color(red: 0.77, green: 0.87, blue: 1.0),
         Color(red: 0.74, green: 0.95, blue: 0.93)]
    }

    private var darkColors: [Color] {
        [Color(red: 0.29, green: 0.25, blue: 0.43),
         Color(red: 0.21, green: 0.33, blue: 0.54),
         Color(red: 0.16, green: 0.36, blue: 0.37)]
    }
}

private struct BubblyButtonStyle: ButtonStyle {
    enum GradientStyle {
        case primary
        case secondary
        case accent
    }

    let gradient: GradientStyle

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(background(configuration.isPressed))
            .foregroundStyle(Color.white)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(configuration.isPressed ? 0.3 : 0.6), lineWidth: 1.5)
            )
            .shadow(color: shadowColor(configuration.isPressed), radius: 12, x: 0, y: 8)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }

    private func background(_ isPressed: Bool) -> some View {
        let colors: [Color]
        switch gradient {
        case .primary:
            colors = [Color.bubbleBlue, Color.bubblePurple]
        case .secondary:
            colors = [Color.bubblePink, Color.bubblePurple]
        case .accent:
            colors = [Color.bubbleGreen, Color.bubbleBlue]
        }
        let gradientView = LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
        return isPressed ? AnyView(gradientView.opacity(0.8)) : AnyView(gradientView)
    }

    private func shadowColor(_ isPressed: Bool) -> Color {
        isPressed ? Color.black.opacity(0.12) : Color.black.opacity(0.25)
    }
}

// MARK: - View Model

final class QuizViewModel: ObservableObject {
    enum Phase {
        case entry
        case quiz
        case results
    }

    @Published var code: String = SampleTests.defaultCode
    @Published private(set) var phase: Phase = .entry
    @Published private(set) var questions: [Question] = []
    @Published private(set) var currentIndex: Int = 0
    @Published private(set) var responses: [UUID: AnswerSubmission] = [:]
    @Published private(set) var latestReport: GradeReport?
    @Published var isLoading: Bool = false
    @Published var isSubmitting: Bool = false
    @Published var alert: AlertContent?

    private(set) var loadedCode: String = ""

    var headerSubtitle: String {
        switch phase {
        case .entry:
            return "Your cheerful quiz companion"
        case .quiz:
            return "Let's power through this test together!"
        case .results:
            return "Amazing effort! Here's how you did."
        }
    }

    var progressValue: Double {
        Double(currentIndex + 1)
    }

    var totalValue: Double {
        Double(max(questions.count, 1))
    }

    var currentQuestion: Question? {
        guard questions.indices.contains(currentIndex) else { return nil }
        return questions[currentIndex]
    }

    var isOnLastQuestion: Bool {
        guard !questions.isEmpty else { return false }
        return currentIndex == questions.count - 1
    }

    var canAdvance: Bool {
        guard let question = currentQuestion else { return false }
        return responses[question.id]?.isEmpty == false
    }

    func loadTest() {
        let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCode.isEmpty else {
            alert = AlertContent(title: "Oops!", message: "Please enter a test code before we can fetch your questions.", buttonTitle: "Got it")
            return
        }

        isLoading = true
        let normalizedCode = trimmedCode

        Task {
            do {
                let data = try await QuizLoader.loadTest(named: normalizedCode)
                let decoder = JSONDecoder()
                let decoded = try decoder.decode([Question].self, from: data)

                await MainActor.run {
                    guard !decoded.isEmpty else {
                        isLoading = false
                        alert = AlertContent(title: "No Questions Found", message: "We couldn't find any questions in that test file just yet.", buttonTitle: "Try another code")
                        return
                    }

                    questions = decoded
                    responses = [:]
                    currentIndex = 0
                    loadedCode = normalizedCode
                    code = normalizedCode
                    latestReport = nil
                    phase = .quiz
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    alert = AlertContent(title: "Couldn't Load Test", message: error.localizedDescription, buttonTitle: "OK")
                }
            }
        }
    }

    func update(answer: AnswerSubmission?, for question: Question) {
        if let answer, !answer.isEmpty {
            responses[question.id] = answer
        } else {
            responses.removeValue(forKey: question.id)
        }
    }

    func advance() {
        guard let question = currentQuestion else { return }
        guard responses[question.id]?.isEmpty == false else {
            alert = AlertContent(title: "Almost!", message: "Pick an answer before moving on.", buttonTitle: "Will do")
            return
        }

        if isOnLastQuestion {
            showResults()
        } else {
            currentIndex += 1
        }
    }

    func goToPreviousQuestion() {
        guard currentIndex > 0 else { return }
        currentIndex -= 1
    }

    func restart() {
        responses = [:]
        currentIndex = 0
        phase = .quiz
        latestReport = nil
    }

    func goBackToStart() {
        phase = .entry
        questions = []
        responses = [:]
        currentIndex = 0
        latestReport = nil
    }

    private func showResults() {
        let report = makeGradeReport()
        latestReport = report
        phase = .results
    }

    private func makeGradeReport() -> GradeReport {
        let summaries: [GradeReport.QuestionSummary] = questions.map { question in
            let response = responses[question.id]
            let isCorrect = isAnswerCorrect(for: question)
            return GradeReport.QuestionSummary(
                id: question.id,
                prompt: question.question,
                isCorrect: isCorrect,
                userAnswer: response?.displayString(for: question) ?? "No answer",
                correctAnswer: question.correctAnswerDisplay,
                explanation: question.explanation.cleanDescription
            )
        }

        let score = summaries.filter(\.isCorrect).count
        let total = max(questions.count, 1)
        let percent = Double(score) / Double(total)

        return GradeReport(
            testName: questions.first?.friendlyTestName ?? "Study Buddy Practice",
            code: loadedCode.isEmpty ? code : loadedCode,
            score: score,
            total: total,
            percent: percent,
            questionSummaries: summaries
        )
    }

    private func isAnswerCorrect(for question: Question) -> Bool {
        guard let response = responses[question.id] else { return false }

        switch question.type {
        case .multipleChoice, .unknown:
            if case let .single(letter) = response {
                return question.matches(singleSelection: letter)
            } else if case let .text(text) = response {
                return question.matches(textAnswer: text)
            } else if case let .multiple(set) = response, set.count == 1, let first = set.first {
                return question.matches(singleSelection: first)
            }
        case .selectEach:
            if case let .multiple(set) = response {
                return question.matches(multipleSelection: set)
            } else if case let .single(letter) = response {
                return question.matches(multipleSelection: [letter])
            }
        case .writeIn:
            if case let .text(text) = response {
                return question.matches(textAnswer: text)
            } else if case let .single(letter) = response {
                return question.matches(textAnswer: letter)
            }
        }

        return false
    }

    func submitGrade() {
        guard let report = latestReport else {
            alert = AlertContent(title: "Hold on!", message: "Finish the quiz to unlock your grade report.", buttonTitle: "Okay")
            return
        }

        isSubmitting = true

        Task {
            do {
                try await GradeSubmissionService.submit(report: report)
                await MainActor.run {
                    isSubmitting = false
                    alert = AlertContent(title: "Grade Sent!", message: "Your results are on their way to Study Buddy HQ.", buttonTitle: "Great!")
                }
            } catch {
                await MainActor.run {
                    isSubmitting = false
                    alert = AlertContent(title: "Submission Trouble", message: error.localizedDescription, buttonTitle: "I'll retry")
                }
            }
        }
    }
}

// MARK: - Models & Helpers

struct Question: Codable, Identifiable, Hashable {
    enum CodingKeys: String, CodingKey {
        case question = "Question"
        case answer = "Answer"
        case explanation = "Explanation"
        case pictureURL = "PictureURL"
        case optionA = "OptionA"
        case optionB = "OptionB"
        case optionC = "OptionC"
        case optionD = "OptionD"
        case optionE = "OptionE"
        case optionF = "OptionF"
        case optionG = "OptionG"
        case testName = "TestName"
        case contentType = "Content Type"
        case title = "Title"
        case item = "Item"
        case type = "Type"
        case path = "Path"
    }

    enum QuestionType {
        case multipleChoice
        case selectEach
        case writeIn
        case unknown

        init(rawValue: String) {
            let normalized = rawValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            switch normalized {
            case "multiple choice", "multiple-choice", "single select":
                self = .multipleChoice
            case "select each", "select all that apply", "multiple select":
                self = .selectEach
            case "write in", "short answer", "free response", "fill in":
                self = .writeIn
            default:
                self = .unknown
            }
        }
    }

    struct ChoiceOption: Identifiable, Hashable {
        let letter: String
        let text: String

        var id: String { letter }
    }

    let id = UUID()
    let question: String
    let answer: String
    let explanation: String
    let pictureURL: String?
    let optionA: String?
    let optionB: String?
    let optionC: String?
    let optionD: String?
    let optionE: String?
    let optionF: String?
    let optionG: String?
    let testName: String
    let contentType: String
    let title: String
    let item: String
    let type: QuestionType
    let path: String

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        question = try container.decode(String.self, forKey: .question)
        answer = (try container.decodeIfPresent(String.self, forKey: .answer)) ?? ""
        explanation = (try container.decodeIfPresent(String.self, forKey: .explanation)) ?? ""
        pictureURL = try container.decodeIfPresent(String.self, forKey: .pictureURL)
        optionA = try container.decodeIfPresent(String.self, forKey: .optionA)
        optionB = try container.decodeIfPresent(String.self, forKey: .optionB)
        optionC = try container.decodeIfPresent(String.self, forKey: .optionC)
        optionD = try container.decodeIfPresent(String.self, forKey: .optionD)
        optionE = try container.decodeIfPresent(String.self, forKey: .optionE)
        optionF = try container.decodeIfPresent(String.self, forKey: .optionF)
        optionG = try container.decodeIfPresent(String.self, forKey: .optionG)
        testName = (try container.decodeIfPresent(String.self, forKey: .testName)) ?? ""
        contentType = (try container.decodeIfPresent(String.self, forKey: .contentType)) ?? ""
        title = (try container.decodeIfPresent(String.self, forKey: .title)) ?? ""
        item = (try container.decodeIfPresent(String.self, forKey: .item)) ?? ""
        let rawType = (try container.decodeIfPresent(String.self, forKey: .type)) ?? "multiple choice"
        type = QuestionType(rawValue: rawType)
        path = (try container.decodeIfPresent(String.self, forKey: .path)) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(question, forKey: .question)
        try container.encode(answer, forKey: .answer)
        try container.encode(explanation, forKey: .explanation)
        try container.encodeIfPresent(pictureURL, forKey: .pictureURL)
        try container.encodeIfPresent(optionA, forKey: .optionA)
        try container.encodeIfPresent(optionB, forKey: .optionB)
        try container.encodeIfPresent(optionC, forKey: .optionC)
        try container.encodeIfPresent(optionD, forKey: .optionD)
        try container.encodeIfPresent(optionE, forKey: .optionE)
        try container.encodeIfPresent(optionF, forKey: .optionF)
        try container.encodeIfPresent(optionG, forKey: .optionG)
        try container.encode(testName, forKey: .testName)
        try container.encode(contentType, forKey: .contentType)
        try container.encode(title, forKey: .title)
        try container.encode(item, forKey: .item)
        // Store the raw value for type
        switch type {
        case .multipleChoice:
            try container.encode("multiple choice", forKey: .type)
        case .selectEach:
            try container.encode("select each", forKey: .type)
        case .writeIn:
            try container.encode("write in", forKey: .type)
        case .unknown:
            try container.encode("unknown", forKey: .type)
        }
        try container.encode(path, forKey: .path)
    }

    var options: [ChoiceOption] {
        [
            ChoiceOption(letter: "A", text: optionA?.cleaned ?? ""),
            ChoiceOption(letter: "B", text: optionB?.cleaned ?? ""),
            ChoiceOption(letter: "C", text: optionC?.cleaned ?? ""),
            ChoiceOption(letter: "D", text: optionD?.cleaned ?? ""),
            ChoiceOption(letter: "E", text: optionE?.cleaned ?? ""),
            ChoiceOption(letter: "F", text: optionF?.cleaned ?? ""),
            ChoiceOption(letter: "G", text: optionG?.cleaned ?? "")
        ].filter { !$0.text.isEmpty }
    }

    var titleLabel: String {
        if !title.isEmpty {
            return title
        }
        if !contentType.isEmpty {
            return contentType
        }
        return "Question"
    }

    var instructions: String {
        switch type {
        case .multipleChoice, .unknown:
            return "Tap the best answer."
        case .selectEach:
            return "Tap every answer that fits."
        case .writeIn:
            return "Write what you know in the space below."
        }
    }

    var friendlyTestName: String {
        testName.isEmpty ? "Study Buddy Practice" : testName
    }

    var imageURL: URL? {
        guard let pictureURL, let cleaned = pictureURL.cleaned, let url = URL(string: cleaned) else { return nil }
        return url
    }

    var correctAnswerDisplay: String {
        if !answerLetters.isEmpty {
            let sorted = answerLetters.sorted()
            let descriptions = sorted.compactMap { letter -> String? in
                if let optionText = optionText(for: letter) {
                    return "\(letter). \(optionText)"
                }
                return letter
            }
            return descriptions.joined(separator: "\n")
        }

        let tokens = rawAnswerTokens
        if !tokens.isEmpty {
            return tokens.joined(separator: "\n")
        }

        return "No answer key provided"
    }

    func optionText(for letter: String) -> String? {
        options.first { $0.letter == letter.uppercased() }?.text
    }

    func matches(singleSelection letter: String) -> Bool {
        let normalized = letter.uppercased()
        if !answerLetters.isEmpty {
            return answerLetters == Set([normalized])
        }

        if let optionText = optionText(for: normalized), !answerTexts.isEmpty {
            return answerTexts == Set([optionText.normalizedForComparison])
        }

        return answerTexts.contains(normalized.normalizedForComparison)
    }

    func matches(multipleSelection letters: Set<String>) -> Bool {
        let normalized = Set(letters.map { $0.uppercased() })
        if !answerLetters.isEmpty {
            return normalized == answerLetters
        }

        let selectedTexts = normalized.compactMap { optionText(for: $0)?.normalizedForComparison }
        if !selectedTexts.isEmpty {
            return Set(selectedTexts) == answerTexts
        }

        return false
    }

    func matches(textAnswer text: String) -> Bool {
        let normalized = text.normalizedForComparison
        guard !normalized.isEmpty else { return false }
        if answerTexts.contains(normalized) {
            return true
        }
        if !answerLetters.isEmpty {
            return answerLetters.contains(normalized.uppercased())
        }
        return normalized == answer.normalizedForComparison
    }

    var answerLetters: Set<String> {
        Set(answer.uppercased().split { ",;|/ \n".contains($0) }.map(String.init).filter { $0.count == 1 && $0.first?.isLetter == true })
    }

    var answerTexts: Set<String> {
        let tokens = rawAnswerTokens.map { $0.normalizedForComparison }
        return Set(tokens.filter { !$0.isEmpty })
    }

    private var rawAnswerTokens: [String] {
        let separators = CharacterSet(charactersIn: ",;|/\n")
        var components = answer.components(separatedBy: separators)
        components = components.flatMap { $0.components(separatedBy: " and ") }
        let trimmed = components.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if trimmed.isEmpty {
            let single = answer.trimmingCharacters(in: .whitespacesAndNewlines)
            return single.isEmpty ? [] : [single]
        }
        return trimmed
    }
}

struct GradeReport: Codable {
    struct QuestionSummary: Codable, Identifiable {
        let id: UUID
        let prompt: String
        let isCorrect: Bool
        let userAnswer: String
        let correctAnswer: String
        let explanation: String?
    }

    let testName: String
    let code: String
    let score: Int
    let total: Int
    let percent: Double
    let submittedAt: Date
    let questionSummaries: [QuestionSummary]

    init(testName: String, code: String, score: Int, total: Int, percent: Double, questionSummaries: [QuestionSummary]) {
        self.testName = testName
        self.code = code
        self.score = score
        self.total = total
        self.percent = percent
        self.questionSummaries = questionSummaries
        self.submittedAt = Date()
    }

    var summaryLine: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .percent
        formatter.maximumFractionDigits = 0
        let percentText = formatter.string(from: NSNumber(value: percent)) ?? ""
        return "You answered \(score) out of \(total) correctly (\(percentText))."
    }

    var cheerMessage: String {
        switch percent {
        case 0.9...:
            return "You’re a Shooting Star!"
        case 0.75..<0.9:
            return "Amazing Work!"
        case 0.5..<0.75:
            return "Great Effort! Keep Going!"
        default:
            return "Let’s Practice More Together!"
        }
    }
}

enum AnswerSubmission: Equatable {
    case single(String)
    case multiple(Set<String>)
    case text(String)

    var isEmpty: Bool {
        switch self {
        case .single(let value):
            return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .multiple(let set):
            return set.isEmpty
        case .text(let value):
            return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    var selectedLetters: Set<String> {
        switch self {
        case .single(let letter):
            return [letter.uppercased()]
        case .multiple(let letters):
            return Set(letters.map { $0.uppercased() })
        case .text:
            return []
        }
    }

    var textValue: String {
        switch self {
        case .single(let value):
            return value
        case .multiple(let values):
            return values.sorted().joined(separator: ", ")
        case .text(let value):
            return value
        }
    }

    func displayString(for question: Question) -> String {
        switch self {
        case .single(let letter):
            let upper = letter.uppercased()
            if let option = question.optionText(for: upper) {
                return "\(upper). \(option)"
            }
            return upper
        case .multiple(let letters):
            let sorted = letters.map { $0.uppercased() }.sorted()
            let descriptions = sorted.compactMap { letter -> String? in
                if let option = question.optionText(for: letter) {
                    return "\(letter). \(option)"
                }
                return letter
            }
            return descriptions.isEmpty ? "(no selection)" : descriptions.joined(separator: ", ")
        case .text(let value):
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "(no answer)" : trimmed
        }
    }
}

struct AlertContent: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let buttonTitle: String
}

enum QuizLoader {
    enum LoaderError: LocalizedError {
        case notFound
        case networkError(String)

        var errorDescription: String? {
            switch self {
            case .notFound:
                return "We couldn’t find a JSON file with that code yet."
            case .networkError(let message):
                return "Network error: \(message)"
            }
        }
    }

    static func loadTest(named code: String) async throws -> Data {
        if code.lowercased() == "baseball" {
            guard let url = URL(string: "https://www.paynebrain.com/baseball.json") else {
                throw LoaderError.notFound
            }
            do {
                let (data, response) = try await URLSession.shared.data(from: url)
                guard let httpResponse = response as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
                    throw LoaderError.networkError("Invalid server response.")
                }
                return data
            } catch {
                throw LoaderError.networkError(error.localizedDescription)
            }
        }
        if let bundleURL = Bundle.main.url(forResource: code, withExtension: "json") {
            return try Data(contentsOf: bundleURL)
        }
        if let sample = SampleTests.tests[code.lowercased()] {
            return sample
        }
        throw LoaderError.notFound
    }
}

struct SampleTests {
    static let defaultCode = "space-mission"

    static let tests: [String: Data] = {
        let sampleJSON = """
        [
          {
            "Question": "Which planet is known as the Red Planet?",
            "Answer": "B",
            "Explanation": "Mars appears red because of rusty dust covering its surface.",
            "PictureURL": "https://images.unsplash.com/photo-1580427971703-c32b2151b87f?auto=format&fit=crop&w=800&q=60",
            "OptionA": "Earth",
            "OptionB": "Mars",
            "OptionC": "Jupiter",
            "OptionD": "Neptune",
            "OptionE": "",
            "OptionF": "",
            "OptionG": "",
            "TestName": "Space Mission Practice",
            "Content Type": "Science",
            "Title": "Space Mission Practice Test",
            "Item": "1",
            "Type": "multiple choice",
            "Path": "space/mars"
          },
          {
            "Question": "Select the objects that make their own light.",
            "Answer": "A|C|E",
            "Explanation": "The Sun, flashlights, and fireflies produce light. The Moon and mirrors only reflect light.",
            "PictureURL": "",
            "OptionA": "The Sun",
            "OptionB": "The Moon",
            "OptionC": "A flashlight",
            "OptionD": "A mirror",
            "OptionE": "A firefly",
            "OptionF": "A book",
            "OptionG": "",
            "TestName": "Space Mission Practice",
            "Content Type": "Science",
            "Title": "Space Mission Practice Test",
            "Item": "2",
            "Type": "select each",
            "Path": "space/light-sources"
          },
          {
            "Question": "What do we call a group of stars that forms a pattern in the night sky?",
            "Answer": "constellation",
            "Explanation": "Constellations are star patterns like Orion or the Big Dipper.",
            "PictureURL": "https://images.unsplash.com/photo-1444703686981-a3abbc4d4fe3?auto=format&fit=crop&w=800&q=60",
            "OptionA": "",
            "OptionB": "",
            "OptionC": "",
            "OptionD": "",
            "OptionE": "",
            "OptionF": "",
            "OptionG": "",
            "TestName": "Space Mission Practice",
            "Content Type": "Science",
            "Title": "Space Mission Practice Test",
            "Item": "3",
            "Type": "write in",
            "Path": "space/constellations"
          }
        ]
        """

        var dictionary: [String: Data] = [:]
        dictionary[defaultCode] = Data(sampleJSON.utf8)
        return dictionary
    }()
}

enum GradeSubmissionService {
    enum SubmissionError: LocalizedError {
        case badResponse

        var errorDescription: String? {
            switch self {
            case .badResponse:
                return "The server didn’t accept the grade just yet."
            }
        }
    }

    static func submit(report: GradeReport) async throws {
        guard let url = URL(string: "https://example.com/api/study-buddy/submit") else {
            throw SubmissionError.badResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload = SubmissionPayload(from: report)
        request.httpBody = try JSONEncoder().encode(payload)

        #if DEBUG
        // Demo mode: simulate a round trip to the server.
        try await Task.sleep(nanoseconds: 800_000_000)
        print("Simulated submission payload:\n", String(data: request.httpBody ?? Data(), encoding: .utf8) ?? "")
        #else
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
            throw SubmissionError.badResponse
        }
        #endif
    }

    private struct SubmissionPayload: Codable {
        let code: String
        let score: Int
        let total: Int
        let percent: Double
        let submittedAt: Date
        let testName: String
        let questions: [GradeReport.QuestionSummary]

        init(from report: GradeReport) {
            self.code = report.code
            self.score = report.score
            self.total = report.total
            self.percent = report.percent
            self.submittedAt = report.submittedAt
            self.testName = report.testName
            self.questions = report.questionSummaries
        }
    }
}

// MARK: - Convenience Extensions

private extension AnswerSubmission? {
    var isEmpty: Bool {
        switch self {
        case .none:
            return true
        case .some(let answer):
            return answer.isEmpty
        }
    }
}

private extension String {
    var cleaned: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    var cleanDescription: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    var normalizedForComparison: String {
        let simplified = self.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).lowercased()
        let pieces = simplified.split { !$0.isLetter && !$0.isNumber }
        return pieces.joined(separator: " ")
    }
}

private extension Color {
    static let bubbleBlue = Color(red: 0.31, green: 0.69, blue: 0.99)
    static let bubblePurple = Color(red: 0.64, green: 0.56, blue: 0.98)
    static let bubblePink = Color(red: 0.98, green: 0.63, blue: 0.92)
    static let bubbleGreen = Color(red: 0.39, green: 0.88, blue: 0.66)
    static let bubbleYellow = Color(red: 1.0, green: 0.82, blue: 0.46)
    static let bubbleText = Color.white
}

#Preview {
    ContentView()
}
