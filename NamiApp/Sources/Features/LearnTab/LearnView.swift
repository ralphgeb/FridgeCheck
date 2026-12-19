import SwiftUI

/// The learning path: chapters stacked like levels, lessons as stepping stones that wind down the
/// screen, homework at the end of each chapter.
struct LearnView: View {
    @EnvironmentObject var model: AppModel
    @State private var lesson: Lesson?
    @State private var homework: Chapter?

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 18) {
                        LevelHeader()
                        ForEach(Curriculum.chapters) { ch in
                            ChapterSection(chapter: ch, lesson: $lesson, homework: $homework)
                                .id(ch.id)
                        }
                        ClassroomTeaser()
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 40)
                    .readable(640)
                }
                .onAppear {
                    if let n = model.nextLesson, let ch = Curriculum.chapter(of: n.id), ch.id > 1 {
                        proxy.scrollTo(ch.id, anchor: .top)
                    }
                }
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(tr("Learn", "تعلّم"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { StreakChip() }
            }
            .fullScreenCover(item: $lesson) { LessonPlayer(lesson: $0) }
            .sheet(item: $homework) { ch in
                ScrollView { HomeworkDetail(chapter: ch).padding(16) }
                    .background(Theme.bg.ignoresSafeArea())
                    .presentationDetents([.medium, .large])
            }
        }
    }
}

struct LevelHeader: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let p = Levels.progress(model.state.totalXP)
        HStack(spacing: 14) {
            ZStack {
                ProgressRing(progress: Double(p.into) / Double(max(1, p.needed)), color: Theme.violet, width: 6)
                Text("\(p.level)").font(.rounded(20, .heavy)).foregroundStyle(Theme.violet)
            }
            .frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 4) {
                Text(Levels.title(p.level).s).font(.h3).foregroundStyle(Theme.ink)
                Text(tr("\(p.needed - p.into) XP to level \(p.level + 1)", "\(p.needed - p.into) نقطة للمستوى \(p.level + 1)"))
                    .font(.small).foregroundStyle(Theme.ink2)
                ProgressBar(progress: Double(p.into) / Double(max(1, p.needed)), color: Theme.violet, height: 8)
            }
            VStack(spacing: 2) {
                Text("\(model.chaptersDone)/8").font(.rounded(18, .heavy)).foregroundStyle(Theme.ink)
                Text(tr("chapters", "فصول")).font(.tiny).foregroundStyle(Theme.ink2)
            }
        }
        .card()
    }
}

struct ChapterSection: View {
    @EnvironmentObject var model: AppModel
    let chapter: Chapter
    @Binding var lesson: Lesson?
    @Binding var homework: Chapter?

    private static let wiggle: [CGFloat] = [0, 56, 84, 56, 0, -56, -84, -56]

    var body: some View {
        let open = model.isChapterOpen(chapter)
        let done = chapter.lessons.filter { model.isDone($0.id) }.count
        VStack(spacing: 14) {
            banner(open: open, done: done)
            VStack(spacing: 16) {
                ForEach(Array(chapter.lessons.enumerated()), id: \.element.id) { i, l in
                    LessonNode(lesson: l, color: chapter.color, state: state(l))
                        .offset(x: Self.wiggle[(i + chapter.id) % Self.wiggle.count])
                        .onTapGesture {
                            guard model.isLessonOpen(l) else { Haptics.error(); return }
                            Haptics.tap()
                            lesson = l
                        }
                }
                HomeworkNode(chapter: chapter)
                    .offset(x: Self.wiggle[(chapter.lessons.count + chapter.id) % Self.wiggle.count])
                    .onTapGesture { homework = chapter }
            }
            .padding(.vertical, 6)
            .opacity(open ? 1 : 0.55)
        }
    }

    private func state(_ l: Lesson) -> LessonNode.NodeState {
        if model.isDone(l.id) { return .done(perfect: model.state.lessons[l.id]?.perfect ?? false) }
        if model.isLessonOpen(l) { return .current }
        return .locked
    }

    private func banner(open: Bool, done: Int) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(tr("CHAPTER \(chapter.id)", "الفصل \(chapter.id)")).font(.tiny).foregroundStyle(.white.opacity(0.85))
                Text(chapter.title.s).font(.h2).foregroundStyle(.white)
                Text(chapter.tagline.s).font(.small).foregroundStyle(.white.opacity(0.85))
                HStack(spacing: 8) {
                    ProgressBar(progress: Double(done) / Double(chapter.lessons.count), color: .white, height: 8)
                        .frame(maxWidth: 140)
                    Text("\(done)/\(chapter.lessons.count)").font(.tiny).foregroundStyle(.white)
                }
                .padding(.top, 2)
                if let u = chapter.unlocks {
                    Label(u.s, systemImage: model.chapterLessonsDone(chapter.id) ? "lock.open.fill" : "lock.fill")
                        .font(.tiny).foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.white.opacity(0.2), in: Capsule())
                }
            }
            Spacer()
            Image(systemName: open ? chapter.symbol : "lock.fill")
                .font(.system(size: 34, weight: .bold)).foregroundStyle(.white.opacity(0.9))
        }
        .padding(18)
        .background {
            ZStack(alignment: .topTrailing) {
                Theme.gradient(open ? chapter.color : Theme.ink3)
                Circle().fill(.white.opacity(0.12)).frame(width: 140).offset(x: 40, y: -50)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: (open ? chapter.color : .clear).opacity(0.3), radius: 10, y: 5)
    }
}

struct LessonNode: View {
    enum NodeState { case done(perfect: Bool), current, locked }
    let lesson: Lesson
    let color: Color
    let state: NodeState
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 6) {
            if case .current = state {
                Text(tr("START", "ابدأ")).font(.rounded(13, .heavy)).foregroundStyle(color)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Theme.card, in: Capsule())
                    .overlay(Capsule().strokeBorder(color.opacity(0.4), lineWidth: 1.5))
                    .offset(y: pulse ? -3 : 3)
            }
            ZStack {
                Circle().fill(baseColor.mix(.black, 0.22)).offset(y: 5)
                Circle().fill(baseColor)
                if case .current = state {
                    Circle().strokeBorder(color.opacity(0.35), lineWidth: 6).padding(-10).scaleEffect(pulse ? 1.08 : 0.96)
                }
                Image(systemName: icon).font(.system(size: 28, weight: .bold)).foregroundStyle(iconColor)
            }
            .frame(width: 74, height: 74)
            Text(lesson.title.s).font(.rounded(12, .semibold)).foregroundStyle(Theme.ink2)
                .multilineTextAlignment(.center).frame(width: 130)
        }
        .onAppear {
            if case .current = state {
                withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) { pulse = true }
            }
        }
    }

    private var baseColor: Color {
        switch state {
        case .done(let perfect): perfect ? Theme.sun : color
        case .current: color
        case .locked: Theme.card2
        }
    }
    private var icon: String {
        switch state {
        case .done(let perfect): perfect ? "crown.fill" : "checkmark"
        case .current: lesson.symbol
        case .locked: "lock.fill"
        }
    }
    private var iconColor: Color {
        if case .locked = state { return Theme.ink3 }
        return .white
    }
}

struct HomeworkNode: View {
    @EnvironmentObject var model: AppModel
    let chapter: Chapter
    var body: some View {
        let status = model.homework(chapter)
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous).fill(fill(status).mix(.black, 0.2)).offset(y: 5)
                RoundedRectangle(cornerRadius: 22, style: .continuous).fill(fill(status))
                Image(systemName: symbol(status)).font(.system(size: 28, weight: .bold)).foregroundStyle(isLocked(status) ? Theme.ink3 : .white)
                if case .active(let done) = status {
                    Text("\(done.filter { $0 }.count)/\(done.count)").font(.tiny).foregroundStyle(.white)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(.black.opacity(0.25), in: Capsule())
                        .offset(y: 28)
                }
            }
            .frame(width: 80, height: 74)
            Text(tr("Homework", "الواجب")).font(.rounded(12, .bold)).foregroundStyle(Theme.ink2)
        }
    }
    func isLocked(_ s: HomeworkStatus) -> Bool { if case .locked = s { return true }; return false }
    func fill(_ s: HomeworkStatus) -> Color {
        switch s {
        case .locked: Theme.card2
        case .active: chapter.color
        case .finished: Theme.sun
        }
    }
    func symbol(_ s: HomeworkStatus) -> String {
        switch s {
        case .locked: "backpack"
        case .active: "backpack.fill"
        case .finished: "trophy.fill"
        }
    }
}

struct HomeworkDetail: View {
    @EnvironmentObject var model: AppModel
    let chapter: Chapter
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch model.homework(chapter) {
            case .locked:
                EmptyCard(symbol: "lock.fill", title: chapter.homework.title.s,
                          text: tr("Finish the lessons in Chapter \(chapter.id) to unlock this homework. It happens in the market, over a few mornings.",
                                   "أنهِ دروس الفصل \(chapter.id) لفتح هذا الواجب. يتم في السوق على مدى عدة صباحات."))
                goals(done: nil)
            case .active:
                HomeworkCard(chapter: chapter)
                Text(tr("Homework checks itself: just do it in the Market and come back.", "الواجب يُصحَّح وحده: نفّذه في السوق وعُد."))
                    .font(.small).foregroundStyle(Theme.ink2)
            case .finished:
                EmptyCard(symbol: "trophy.fill", title: tr("Homework done!", "أنجزت الواجب!"),
                          text: tr("You earned \(Fmt.money(chapter.homework.reward, decimals: 0)) of practice money and 30 XP.", "ربحت \(Fmt.money(chapter.homework.reward, decimals: 0)) من مال التدريب و٣٠ نقطة."))
                goals(done: true)
            }
        }
    }

    func goals(done: Bool?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(chapter.homework.goals.enumerated()), id: \.offset) { _, g in
                Label(g.text.s, systemImage: done == true ? "checkmark.circle.fill" : "circle")
                    .font(.rounded(15, .medium)).foregroundStyle(Theme.ink)
            }
        }
        .card()
    }
}

/// A glimpse of where Nami is going: classes, teachers, homework set from an iPad.
struct ClassroomTeaser: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        HStack(spacing: 14) {
            IconTile(symbol: "person.3.fill", color: Theme.indigo, size: 50)
            VStack(alignment: .leading, spacing: 4) {
                Text(tr("Numuu for schools", "نُمُوّ للمدارس")).font(.h3).foregroundStyle(Theme.ink)
                Text(tr("Soon your teacher can set chapters as homework and see the class's progress from an iPad.",
                        "قريبًا يستطيع معلمك تحديد الفصول كواجبات ومتابعة تقدّم الصف من جهاز آيباد."))
                    .font(.small).foregroundStyle(Theme.ink2)
            }
        }
        .card()
        .onTapGesture { model.selectedTab = 4 }
    }
}
