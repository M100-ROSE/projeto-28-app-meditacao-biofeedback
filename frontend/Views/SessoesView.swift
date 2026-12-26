import SwiftUI

struct SessoesView: View {
    @StateObject private var vm = SessoesViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                conteudo
            }
            .navigationTitle("Sessões")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .task { await vm.carregar() }
        }
    }

    @ViewBuilder
    private var conteudo: some View {
        if vm.carregando && vm.sessoes.isEmpty {
            VStack(spacing: 12) {
                ProgressView()
                    .tint(Theme.accent)
                Text("Carregando sessões...")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let erro = vm.erro {
            VStack(spacing: 16) {
                EstadoVazioView(icone: "exclamationmark.triangle", titulo: "Algo deu errado", mensagem: erro)
                Button("Tentar novamente") {
                    Task { await vm.carregar() }
                }
                .buttonStyle(BotaoPrimarioStyle())
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        } else if vm.sessoes.isEmpty {
            ScrollView {
                VStack(spacing: 16) {
                    if vm.usandoMock { AvisoMockView() }
                    EstadoVazioView(
                        icone: "wind",
                        titulo: "Nenhuma sessão ainda",
                        mensagem: "Abra a aba Meditar para registrar sua primeira sessão de respiração com biofeedback."
                    )
                }
                .padding(20)
            }
            .refreshable { await vm.carregar() }
        } else {
            ScrollView {
                LazyVStack(spacing: 12) {
                    if vm.usandoMock { AvisoMockView() }
                    ForEach(vm.sessoes) { sessao in
                        CartaoSessaoView(sessao: sessao)
                    }
                    Text("\(vm.sessoes.count) \(vm.sessoes.count == 1 ? "sessão registrada" : "sessões registradas")")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                        .padding(.top, 4)
                }
                .padding(20)
            }
            .refreshable { await vm.carregar() }
        }
    }
}

#Preview {
    SessoesView()
}
