import SwiftUI

/// Classes: the start of Nami for schools. A teacher gives a code; the class shares one market
/// (prices are the same on every phone), so a leaderboard and set chapters make sense. Until the
/// school service exists, codes starting with NAMI open a demo class to show how it will work.
struct ClassCard: View {
    @EnvironmentObject var model: AppModel
    @State private var code = ""
    @State private var wrong = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                IconTile(symbol: "person.3.fill", color: Theme.indigo, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr("My class", "صفّي")).font(.h3).foregroundStyle(Theme.ink)
                    Text(model.state.classInfo?.name ?? tr("Join with your teacher's code", "انضم برمز معلّمك"))
                        .font(.small).foregroundStyle(Theme.ink2)
                }
                Spacer()
            }
            if let c = model.state.classInfo {
                if (c.code.hasPrefix("NUMUU") || c.code.hasPrefix("NAMI")) {
                    DemoClass(info: c)
                } else {
                    Label(tr("You're in! Your teacher's assignments will show up here.", "انضممت! ستظهر واجبات معلّمك هنا."), systemImage: "checkmark.circle.fill")
                        .font(.small).foregroundStyle(Theme.up)
                }
                Button(tr("Leave class", "مغادرة الصف"), role: .destructive) { model.leaveClass() }
                    .font(.small)
            } else {
                HStack(spacing: 10) {
                    TextField(tr("Class code", "رمز الصف"), text: $code)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.rounded(17, .semibold))
                        .padding(12)
                        .background(Theme.card2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    Button(tr("Join", "انضمام")) {
                        if model.joinClass(code) { code = "" } else { wrong = true; Haptics.error() }
                    }
                    .font(.rounded(16, .bold))
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(Theme.indigo, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(.white)
                }
                if wrong { Text(tr("Codes have at least 4 letters.", "الرمز ٤ أحرف على الأقل.")).font(.small).foregroundStyle(Theme.down) }
                Text(tr("Try NUMUU-DEMO to see a sample class.", "جرّب NUMUU-DEMO لرؤية صف تجريبي.")).font(.small).foregroundStyle(Theme.ink3)
            }
        }
        .card()
    }
}

private struct DemoClass: View {
    @EnvironmentObject var model: AppModel
    let info: ClassInfo

    private struct Mate: Identifiable { let id: String; let name: String; let emoji: String; let xp: Int; let me: Bool }

    private var mates: [Mate] {
        let names: [(String, String, String)] = [("Omar", "عمر", "🐯"), ("Maya", "مايا", "🦄"), ("Yousef", "يوسف", "🚀"), ("Layla", "ليلى", "🌸"),
                                                 ("Adam", "آدم", "⚽️"), ("Noor", "نور", "🎧"), ("Zaid", "زيد", "🐼")]
        var list = names.enumerated().map { i, n in
            var rng = SeededRandom(UInt64(model.today / 7 * 31 + i))
            return Mate(id: n.0, name: model.lang == .ar ? n.1 : n.0, emoji: n.2, xp: 40 + Int(rng.unit() * 220), me: false)
        }
        let week = (0..<7).reduce(0) { $0 + (model.state.xpByDay[model.today - $1] ?? 0) }
        list.append(Mate(id: "me", name: model.state.profile.name.isEmpty ? tr("You", "أنت") : model.state.profile.name,
                         emoji: model.state.profile.emoji, xp: week, me: true))
        return list.sorted { $0.xp > $1.xp }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: "person.crop.rectangle.fill").foregroundStyle(Theme.indigo)
                Text(tr("Teacher: \(info.teacher)", "المعلمة: \(info.teacher)")).font(.small).foregroundStyle(Theme.ink2)
                Spacer()
                Chip(text: tr("Demo", "تجريبي"), color: Theme.ink2)
            }
            Text(tr("Assignments", "الواجبات")).font(.rounded(15, .bold)).foregroundStyle(Theme.ink)
            ForEach(Array(assignments.enumerated()), id: \.offset) { _, a in
                HStack(spacing: 10) {
                    Image(systemName: a.2 ? "checkmark.circle.fill" : "circle").foregroundStyle(a.2 ? Theme.up : Theme.ink3)
                    Text(a.0).font(.rounded(14, .medium)).foregroundStyle(Theme.ink)
                    Spacer()
                    Text(a.1).font(.tiny).foregroundStyle(a.2 ? Theme.ink3 : Theme.coral)
                }
            }
            Text(tr("Class league · this week", "دوري الصف · هذا الأسبوع")).font(.rounded(15, .bold)).foregroundStyle(Theme.ink).padding(.top, 4)
            ForEach(Array(mates.enumerated()), id: \.element.id) { i, m in
                HStack(spacing: 10) {
                    Text("\(i + 1)").font(.rounded(14, .heavy)).foregroundStyle(i < 3 ? Theme.sun : Theme.ink3).frame(width: 22)
                    Text(m.emoji)
                    Text(m.name).font(.rounded(14, m.me ? .heavy : .medium)).foregroundStyle(m.me ? Theme.violet : Theme.ink)
                    Spacer()
                    Text("\(m.xp) XP").font(.rounded(13, .bold)).foregroundStyle(Theme.ink2)
                }
                .padding(.vertical, 4).padding(.horizontal, 8)
                .background(m.me ? Theme.violet.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private var assignments: [(String, String, Bool)] {
        let ch3 = Curriculum.chapter3, ch4 = Curriculum.chapter4
        return [
            (tr("Chapter 3: \(ch3.title.s)", "الفصل ٣: \(ch3.title.s)"), tr("Done", "تم"), model.chapterLessonsDone(3)),
            (tr("Homework: \(ch3.homework.title.s)", "واجب: \(ch3.homework.title.s)"), tr("Due Friday", "الجمعة"), model.state.homeworkDone[3] != nil),
            (tr("Chapter 4: \(ch4.title.s)", "الفصل ٤: \(ch4.title.s)"), tr("Due next week", "الأسبوع القادم"), model.chapterLessonsDone(4)),
        ]
    }
}
