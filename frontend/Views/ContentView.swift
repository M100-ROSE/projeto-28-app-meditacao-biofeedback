import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            SessoesView()
                .tabItem { Label("Sessões", systemImage: "list.bullet.rectangle") }
            NovaSessaoView()
                .tabItem { Label("Meditar", systemImage: "lungs.fill") }
            MetricasView()
                .tabItem { Label("Métricas", systemImage: "chart.bar.fill") }
        }
        .tint(Theme.accent)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
}
