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
    @State private var showAR = false

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("ECHO LAB // 0.0.3")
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
            Button {
                showAR = true
            } label: {
                Text("ENTER AR")
                    .font(.system(.headline, design: .monospaced))
                    .frame(maxWidth: .infinity)
                    .padding(18)
                    .foregroundColor(.black)
                    .background(Color.cyan)
                    .cornerRadius(8)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("enterAR")
            Spacer()
        }
        .fullScreenCover(isPresented: $showAR) { SpatialTerminalView() }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.black.ignoresSafeArea())
    }
}
