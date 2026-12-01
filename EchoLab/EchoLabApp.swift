import SwiftUI

@main
struct EchoLabApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @State private var online = false

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("ECHO LAB // 0.0.1")
                .font(.system(.headline, design: .monospaced))
                .foregroundColor(.cyan)
            Spacer()
            Text(online ? "SYSTEM ONLINE" : "SYSTEM STANDBY")
                .font(.system(.title2, design: .monospaced).weight(.bold))
                .foregroundColor(online ? .green : .white)
                .accessibilityIdentifier("systemStatus")
            Text("Native iOS prototype")
                .font(.system(.footnote, design: .monospaced))
                .foregroundColor(.gray)
            Button {
                online = true
            } label: {
                Text("RUN TEST")
                    .font(.system(.headline, design: .monospaced))
                    .frame(maxWidth: .infinity)
                    .padding(18)
                    .background(Color.cyan)
                    .foregroundColor(.black)
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.black.ignoresSafeArea())
    }
}
