import SwiftUI

/// One lesson, card by card. Wrong answers come back at the end for another go (no lives to
/// lose: mistakes are how you learn), and every answer explains itself.
struct LessonPlayer: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let lesson: Lesson

    @State private var queue: [Int] = []
    @State private var pos = 0
    @State private var picked: Int?
    @State private var checked = false
    @State private var firstTry: [Int: Bool] = [:]
    @State private var outcome: LessonOutcome?
    @State private var confirmQuit = false
    @State private var combo = 0

    private var chapter: Chapter? { Curriculum.chapter(of: lesson.id) }
    private var color: Color { chapter?.color ?? Theme.violet }
    private var index: Int { queue[safe: pos] ?? 0 }
    private var card: Card { lesson.cards[index] }
    private var isRetry: Bool { pos >= lesson.cards.count }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            if let outcome {
                LessonFinish(lesson: lesson, outcome: outcome, color: color) { dismiss() }
            } else if !queue.isEmpty {
                VStack(spacing: 0) {
                    topBar
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            if isRetry {
                                Label(tr("Let's try that one again", "لنجرّب هذا السؤال مرة أخرى"), systemImage: "arrow.counterclockwise")
                                    .font(.rounded(14, .bold)).foregroundStyle(Theme.tangerine)
                            }
                            CardBody(card: card, order: order(index), picked: $picked, checked: checked, color: color)
                                .id(pos)
                                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                        }
                        .padding(20)
                        .readable(620)
                    }
                    bottom
                }
            }
        }
        .onAppear {
            if queue.isEmpty { queue = Array(lesson.cards.indices) }
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-namiCard"), i + 1 < a.count, let n = Int(a[i + 1]) {
                pos = min(n, lesson.cards.count - 1)
                if a.contains("-namiPick") { picked = 0; checked = a.contains("-namiChecked") }
            }
            // screenshots: -namiFinish shows the end-of-lesson celebration (with a chapter finished)
            if a.contains("-namiFinish") {
                outcome = LessonOutcome(xp: 20, correct: 5, total: 5, chapterDone: chapter, bonus: 1000, streak: 13, streakGrew: true)
            }
        }
        .confirmationDialog(tr("Leave the lesson?", "مغادرة الدرس؟"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(tr("Leave", "مغادرة"), role: .destructive) { dismiss() }
            Button(tr("Keep learning", "متابعة التعلّم"), role: .cancel) {}
        } message: {
            Text(tr("Your progress in this lesson won't be saved.", "لن يُحفظ تقدمك في هذا الدرس."))
        }
    }

    private var topBar: some View {
        HStack(spacing: 14) {
            Button { confirmQuit = true } label: {
                Image(systemName: "xmark").font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.ink3)
            }
            ProgressBar(progress: Double(min(pos, queue.count)) / Double(max(1, queue.count)), color: color, height: 10)
            if combo >= 3 {
                Label("\(combo)", systemImage: "bolt.fill").font(.rounded(14, .heavy)).foregroundStyle(Theme.sun)
                    .transition(.scale)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 6)
        .animation(.spring, value: combo)
    }

    @ViewBuilder private var bottom: some View {
        let correct = isCorrect
        VStack(alignment: .leading, spacing: 12) {
            if checked, card.isQuestion {
                HStack(spacing: 10) {
                    Image(systemName: correct ? "checkmark.circle.fill" : "lightbulb.fill").font(.title2)
                    Text(correct ? praise : tr("Not quite. Here's why:", "ليس تمامًا. إليك السبب:"))
                        .font(.rounded(18, .heavy))
                }
                .foregroundStyle(correct ? Theme.up : Theme.tangerine)
                Text(explanation).font(.body2).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            }
            Button(action: advance) {
                Text(buttonTitle)
            }
            .buttonStyle(BigButton(color: checked && card.isQuestion ? (correct ? Theme.up : Theme.tangerine) : color,
                                   disabled: card.isQuestion && !checked && picked == nil))
            .disabled(card.isQuestion && !checked && picked == nil)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background {
            (checked && card.isQuestion ? (correct ? Theme.up : Theme.tangerine).opacity(0.12) : Color.clear)
                .ignoresSafeArea(edges: .bottom)
        }
        .animation(.spring(response: 0.35), value: checked)
    }

    private var praise: String {
        [tr("Nice!", "أحسنت!"), tr("Correct!", "صحيح!"), tr("Spot on!", "بالضبط!"), tr("You got it!", "فهمتها!"), tr("Brilliant!", "رائع!")][(pos + lesson.id.count) % 5]
    }

    private var buttonTitle: String {
        if !card.isQuestion { return tr("Continue", "متابعة") }
        return checked ? tr("Continue", "متابعة") : tr("Check", "تحقّق")
    }

    /// Options are shuffled the same way every time, so the right answer isn't always first.
    private func order(_ i: Int) -> [Int] {
        let n: Int
        switch lesson.cards[i] {
        case .choice(_, let o, _, _, _): n = o.count
        case .truth: return [0, 1]
        case .info: return []
        }
        let seed = (lesson.id + "#\(i)").unicodeScalars.reduce(UInt64(5381)) { ($0 &* 33) &+ UInt64($1.value) }
        var rng = SeededRandom(seed)
        var a = Array(0..<n)
        for k in stride(from: n - 1, to: 0, by: -1) { a.swapAt(k, rng.pick(k + 1)) }
        return a
    }

    private var isCorrect: Bool {
        guard let picked else { return false }
        switch card {
        case .choice(_, _, let a, _, _): return picked == a
        case .truth(_, let t, _, _): return (picked == 0) == t
        case .info: return true
        }
    }

    private var explanation: String {
        switch card {
        case .choice(_, _, _, let e, _): e.s
        case .truth(_, _, let e, _): e.s
        case .info: ""
        }
    }

    private func advance() {
        if card.isQuestion && !checked {
            checked = true
            if firstTry[index] == nil { firstTry[index] = isCorrect }
            if isCorrect {
                combo += 1
                Haptics.success()
            } else {
                combo = 0
                Haptics.error()
                if !isRetry { queue.append(index) }     // one more go at the end
            }
            return
        }
        Haptics.tap()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            picked = nil
            checked = false
            pos += 1
        }
        if pos >= queue.count { finish() }
    }

    private func finish() {
        let total = lesson.questionCount
        let correct = firstTry.values.filter { $0 }.count
        withAnimation(.spring) { outcome = model.complete(lesson, correct: correct, total: total) }
    }
}

struct CardBody: View {
    let card: Card
    let order: [Int]
    @Binding var picked: Int?
    let checked: Bool
    let color: Color

    var body: some View {
        switch card {
        case .info(let title, let text, let v):
            VStack(alignment: .leading, spacing: 18) {
                if let v { LessonVisual(visual: v) }
                Text(title.s).font(.big).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                Text(text.s).font(.rounded(19)).foregroundStyle(Theme.ink).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
            }
        case .choice(let q, let options, let answer, _, let v):
            question(q.s, visual: v, options: options.map(\.s), answer: answer)
        case .truth(let s, let t, _, let v):
            VStack(alignment: .leading, spacing: 18) {
                Chip(text: tr("True or false?", "صح أم خطأ؟"), symbol: "questionmark", color: color)
                question(s.s, visual: v, options: [tr("True", "صحيح"), tr("False", "خطأ")], answer: t ? 0 : 1, big: true)
            }
        }
    }

    private func question(_ q: String, visual: Visual?, options: [String], answer: Int, big: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            if let visual { LessonVisual(visual: visual) }
            Text(q).font(.rounded(23, .bold)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            let ids = order.isEmpty ? Array(options.indices) : order
            if big {
                HStack(spacing: 12) {
                    ForEach(ids, id: \.self) { i in option(options[i], i, answer, symbol: i == 0 ? "checkmark" : "xmark") }
                }
            } else {
                VStack(spacing: 12) {
                    ForEach(ids, id: \.self) { i in option(options[i], i, answer, symbol: nil) }
                }
            }
        }
    }

    private func option(_ text: String, _ i: Int, _ answer: Int, symbol: String?) -> some View {
        let state: Int = {
            if !checked { return picked == i ? 1 : 0 }
            if i == answer { return 2 }
            return picked == i ? 3 : 0
        }()
        let stroke: Color = [Theme.line, color, Theme.up, Theme.down][state]
        let fill: Color = [Theme.card, color.opacity(0.1), Theme.up.opacity(0.12), Theme.down.opacity(0.1)][state]
        return Button {
            guard !checked else { return }
            Haptics.tap()
            picked = i
        } label: {
            HStack(spacing: 10) {
                if let symbol { Image(systemName: symbol).font(.system(size: 16, weight: .heavy)) }
                Text(text).font(.rounded(17, .semibold)).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if state == 2 { Image(systemName: "checkmark.circle.fill") }
                if state == 3 { Image(systemName: "xmark.circle.fill") }
            }
            .foregroundStyle(state == 0 ? Theme.ink : stroke)
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))   // keeps the tint soft
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(stroke, lineWidth: state == 0 ? 1.5 : 2))
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(stroke.opacity(0.35)).offset(y: 3))
        }
        .buttonStyle(.plain)
        .scaleEffect(state == 1 ? 1.02 : 1)
        .animation(.spring(response: 0.3), value: state)
    }
}

struct LessonFinish: View {
    @EnvironmentObject var model: AppModel
    let lesson: Lesson
    let outcome: LessonOutcome
    let color: Color
    let close: () -> Void
    @State private var shown = false

    var body: some View {
        ZStack {
            Confetti().ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    Spacer(minLength: 30)
                    ZStack {
                        Circle().fill(color.opacity(0.15)).frame(width: 170, height: 170).scaleEffect(shown ? 1 : 0.5)
                        Image(systemName: outcome.correct == outcome.total ? "crown.fill" : "star.fill")
                            .font(.system(size: 76, weight: .bold))
                            .foregroundStyle(LinearGradient(colors: [Theme.sun, Theme.tangerine], startPoint: .top, endPoint: .bottom))
                            .scaleEffect(shown ? 1 : 0.2).rotationEffect(.degrees(shown ? 0 : -30))
                    }
                    Text(outcome.correct == outcome.total ? tr("Perfect lesson!", "درس مثالي!") : tr("Lesson complete!", "أكملت الدرس!"))
                        .font(.big).foregroundStyle(Theme.ink)
                    Text(lesson.title.s).font(.h3).foregroundStyle(Theme.ink2)

                    HStack(spacing: 12) {
                        tile("+\(outcome.xp)", tr("XP", "نقاط"), "bolt.fill", Theme.sun)
                        tile("\(outcome.total == 0 ? 100 : outcome.correct * 100 / outcome.total)%", tr("Right first time", "صحيح من أول مرة"), "scope", Theme.up)
                        tile("\(outcome.streak)", tr("Day streak", "أيام متتالية"), "flame.fill", Theme.tangerine)
                    }

                    if let ch = outcome.chapterDone {
                        VStack(spacing: 10) {
                            Label(tr("Chapter \(ch.id) complete!", "أكملت الفصل \(ch.id)!"), systemImage: "flag.checkered")
                                .font(.h3).foregroundStyle(ch.color)
                            Text(tr("You earned \(Fmt.money(outcome.bonus, decimals: 0)) of practice money to invest.", "ربحت \(Fmt.money(outcome.bonus, decimals: 0)) من مال التدريب لتستثمره."))
                                .font(.body2).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                            if let u = ch.unlocks {
                                Label(u.s, systemImage: "lock.open.fill").font(.small).foregroundStyle(Theme.ink2)
                            }
                            Label(tr("Your homework is ready: \(ch.homework.title.s)", "واجبك جاهز: \(ch.homework.title.s)"), systemImage: "backpack.fill")
                                .font(.small).foregroundStyle(Theme.ink2)
                        }
                        .card()
                    }
                    Button(tr("Continue", "متابعة"), action: close).buttonStyle(BigButton(color: color))
                }
                .padding(24)
                .readable(520)
            }
        }
        .onAppear {
            Haptics.success()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { shown = true }
        }
    }

    func tile(_ v: String, _ l: String, _ s: String, _ c: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: s).foregroundStyle(c)
            Text(v).font(.rounded(22, .heavy)).foregroundStyle(Theme.ink)
            Text(l).font(.tiny).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.tint(c, 0.11), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
