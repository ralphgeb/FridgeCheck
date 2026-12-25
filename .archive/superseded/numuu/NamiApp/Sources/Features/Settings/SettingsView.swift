import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false
    @State private var editProfile = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button { editProfile = true } label: {
                        HStack(spacing: 14) {
                            Avatar(emoji: model.state.profile.emoji, color: ProfileColors.color(model.state.profile.color), size: 52)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(model.state.profile.name.isEmpty ? tr("Add your name", "أضف اسمك") : model.state.profile.name)
                                    .font(.h3).foregroundStyle(Theme.ink)
                                Text(tr("Name and avatar", "الاسم والصورة")).font(.small).foregroundStyle(Theme.ink2)
                            }
                            Spacer()
                            Image(systemName: "chevron.forward").font(.caption.bold()).foregroundStyle(Theme.ink3)
                        }
                    }
                }

                Section(tr("Language", "اللغة")) {
                    Picker(selection: Binding(get: { model.state.settings.lang }, set: { model.setLanguage($0) })) {
                        ForEach(Lang.allCases) { l in Text(l.nativeName).tag(l) }
                    } label: {
                        Label(tr("App language", "لغة التطبيق"), systemImage: "globe")
                    }
                    .pickerStyle(.segmented)
                }

                Section(tr("Look", "المظهر")) {
                    Picker(selection: $model.state.settings.appearance) {
                        Text(tr("Auto", "تلقائي")).tag(Appearance.system)
                        Text(tr("Light", "فاتح")).tag(Appearance.light)
                        Text(tr("Dark", "داكن")).tag(Appearance.dark)
                    } label: {
                        Label(tr("Theme", "السمة"), systemImage: "circle.lefthalf.filled")
                    }
                    Toggle(isOn: Binding(get: { model.state.settings.haptics }, set: { model.state.settings.haptics = $0; Haptics.enabled = $0 })) {
                        Label(tr("Vibrations", "الاهتزاز"), systemImage: "iphone.radiowaves.left.and.right")
                    }
                }

                Section {
                    Picker(selection: $model.state.settings.dailyGoal) {
                        Text(tr("Casual · 10 XP", "خفيف · ١٠ نقاط")).tag(10)
                        Text(tr("Regular · 20 XP", "منتظم · ٢٠ نقطة")).tag(20)
                        Text(tr("Serious · 35 XP", "جاد · ٣٥ نقطة")).tag(35)
                        Text(tr("Intense · 50 XP", "مكثف · ٥٠ نقطة")).tag(50)
                    } label: {
                        Label(tr("Daily goal", "هدف اليوم"), systemImage: "target")
                    }
                } header: {
                    Text(tr("Learning", "التعلّم"))
                } footer: {
                    Text(tr("A lesson is about 15–20 XP and takes 3 minutes.", "الدرس حوالي ١٥–٢٠ نقطة ويستغرق ٣ دقائق."))
                }

                Section {
                    Toggle(isOn: Binding(get: { model.state.settings.notify }, set: { v in
                        model.state.settings.notify = v
                        if v { Notifier.requestAndSchedule(model) } else { Notifier.reschedule(model) }
                    })) {
                        Label(tr("Morning market note", "تنبيه السوق الصباحي"), systemImage: "bell.badge.fill")
                    }
                    if model.state.settings.notify {
                        DatePicker(selection: notifyTime, displayedComponents: .hourAndMinute) {
                            Label(tr("Time", "الوقت"), systemImage: "clock")
                        }
                    }
                } header: {
                    Text(tr("Notifications", "الإشعارات"))
                } footer: {
                    Text(tr("Each morning Numuu tells you the biggest move and why. Plus a nudge in the evening if your streak needs it.",
                            "كل صباح يخبرك «نُمُوّ» بأكبر تحرك وسببه، مع تذكير مسائي إذا احتاجت سلسلتك ذلك."))
                }

                Section(tr("Parents and teachers", "للأهل والمعلمين")) {
                    InfoRow(symbol: "dollarsign.circle", color: Theme.up,
                            text: tr("No real money, ever. Numuu money can't be bought, spent or cashed out.", "لا مال حقيقي أبدًا. مال «نُمُوّ» لا يُشترى ولا يُنفق ولا يُسحب."))
                    InfoRow(symbol: "hand.raised.fill", color: Theme.sky,
                            text: tr("No ads, no chat, no accounts. Progress stays on this device.", "لا إعلانات ولا دردشة ولا حسابات. التقدم يبقى على هذا الجهاز."))
                    InfoRow(symbol: "building.2", color: Theme.violet,
                            text: tr("All companies are made up. Lessons follow school money-skills topics: markets, risk, diversification, compounding.",
                                     "كل الشركات خيالية. الدروس تتبع مواضيع المهارات المالية المدرسية: الأسواق والمخاطرة والتنويع والنمو المركّب."))
                    InfoRow(symbol: "person.3.fill", color: Theme.indigo,
                            text: tr("Numuu for schools (classes, set homework, an iPad teacher view) is coming.", "«نُمُوّ للمدارس» (صفوف وواجبات ولوحة للمعلم على الآيباد) قادم قريبًا."))
                }

                Section {
                    Button(role: .destructive) { confirmReset = true } label: {
                        Label(tr("Start over", "البدء من جديد"), systemImage: "arrow.counterclockwise")
                    }
                } footer: {
                    Text(tr("Clears lessons, trades, badges and streak. Your name and settings stay.", "يمسح الدروس والصفقات والشارات والسلسلة. يبقى اسمك وإعداداتك."))
                }

                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 4) {
                            Text("Numuu").font(.rounded(15, .bold)).foregroundStyle(Theme.ink2)
                            Text(tr("Version 1.0 · Made for curious minds", "الإصدار ١٫٠ · لعقول فضولية")).font(.tiny).foregroundStyle(Theme.ink3)
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(tr("Settings", "الإعدادات"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(tr("Done", "تم")) { dismiss() }.bold() }
            }
            .sheet(isPresented: $editProfile) { ProfileEditor() }
            .confirmationDialog(tr("Start over?", "البدء من جديد؟"), isPresented: $confirmReset, titleVisibility: .visible) {
                Button(tr("Clear my progress", "امسح تقدّمي"), role: .destructive) { model.resetEverything(); dismiss() }
            } message: {
                Text(tr("This can't be undone.", "لا يمكن التراجع عن هذا."))
            }
            .onDisappear { Notifier.reschedule(model) }
        }
    }

    private var notifyTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: model.state.settings.notifyHour, minute: model.state.settings.notifyMinute, second: 0, of: Date()) ?? Date()
        } set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            model.state.settings.notifyHour = c.hour ?? 7
            model.state.settings.notifyMinute = c.minute ?? 30
        }
    }
}

private struct InfoRow: View {
    let symbol: String
    let color: Color
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).foregroundStyle(color).frame(width: 22)
            Text(text).font(.rounded(14)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
    }
}

struct ProfileEditor: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                AvatarPicker(name: $model.state.profile.name, emoji: $model.state.profile.emoji, color: $model.state.profile.color)
                    .padding(20)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(tr("Your profile", "ملفك"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(tr("Done", "تم")) { dismiss() }.bold() } }
        }
    }
}

struct AvatarPicker: View {
    @Binding var name: String
    @Binding var emoji: String
    @Binding var color: Int
    static let emojis = ["🦊", "🐯", "🐼", "🦄", "🐸", "🐙", "🦁", "🐨", "🚀", "⚡️", "🎧", "⚽️", "🎮", "🌸", "🔥", "💎"]

    var body: some View {
        VStack(spacing: 20) {
            Avatar(emoji: emoji, color: ProfileColors.color(color), size: 110)
            TextField(tr("Your first name", "اسمك الأول"), text: $name)
                .font(.rounded(22, .bold))
                .multilineTextAlignment(.center)
                .padding(14)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .textContentType(.givenName)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 8), spacing: 10) {
                ForEach(Self.emojis, id: \.self) { e in
                    Button { Haptics.tap(); emoji = e } label: {
                        Text(e).font(.system(size: 26))
                            .frame(width: 40, height: 40)
                            .background(emoji == e ? Theme.violet.opacity(0.2) : Theme.card, in: Circle())
                            .overlay(Circle().strokeBorder(emoji == e ? Theme.violet : .clear, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack(spacing: 10) {
                ForEach(ProfileColors.all.indices, id: \.self) { i in
                    Button { Haptics.tap(); color = i } label: {
                        Circle().fill(ProfileColors.all[i]).frame(width: 32, height: 32)
                            .overlay(Circle().strokeBorder(.white, lineWidth: color == i ? 3 : 0))
                            .shadow(color: ProfileColors.all[i].opacity(color == i ? 0.6 : 0), radius: 5)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
