import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 42, weight: .bold))
                .foregroundStyle(.indigo)
            Text("WidgetKit Demo")
                .font(.title2.bold())
            Text("Add the Focus Pulse widget from the Home Screen widget gallery to see a rotating timeline of focus prompts.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    ContentView()
}
