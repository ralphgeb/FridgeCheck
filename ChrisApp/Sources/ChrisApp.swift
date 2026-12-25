import SwiftUI

@main
struct ChrisApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// One screen: Chris, and the news underneath.
struct ContentView: View {
    @State private var bounce = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.97, green: 0.96, blue: 1.0), Color(red: 1.0, green: 0.95, blue: 0.97)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 28) {
                Spacer()
                Image("Chris")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 340)
                    .scaleEffect(bounce ? 1.0 : 0.96)
                    .shadow(color: .black.opacity(0.08), radius: 20, y: 10)
                Text("Chris is gay")
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.red, .orange, .yellow, .green, .blue, .purple],
                                                    startPoint: .leading, endPoint: .trailing))
                    .multilineTextAlignment(.center)
                Spacer()
                Spacer()
            }
            .padding(24)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { bounce = true }
        }
    }
}
