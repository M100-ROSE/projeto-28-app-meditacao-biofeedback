import SwiftUI

struct MetricasView: View {
    @StateObject private var vm = MetricasViewModel()

    private let colunas = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                conteudo
            }
            .navigationTitle("Métricas")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .task { await vm.carregar() }
        }
    }

    @ViewBuilder
    private var conteudo: some View {
        if vm.carregando && vm.resumo == nil {
            VStack(spacing: 12) {
                ProgressView()
                    .tint(Theme.accent)
                Text("Carregando métricas...")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let resumo = vm.resumo {
            ScrollView {
                VStack(spacing: 16) {
                    if vm.usandoMock { AvisoMockView() }

                    LazyVGrid(columns: colunas, spacing: 12) {
                        MetricaCardView(
                            titulo: "Sessões realizadas",
                            valor: "\(resumo.totalSessoes)",
                            unidade: "no total",
                            icone: "wind",
                            cor: Theme.accent
                        )
                        MetricaCardView(
                            titulo: "Tempo meditado",
                            valor: "\(resumo.minutosMeditados)",
                            unidade: "minutos",
                            icone: "clock.fill",
                            cor: Theme.sucesso
                        )
                        MetricaCardView(
                            titulo: "BPM médio",
                            valor: Formato.numero(resumo.bpmMedio, casas: 0),
                            unidade: "batimentos por minuto",
                            icone: "heart.fill",
                            cor: Color(red: 0.98, green: 0.62, blue: 0.68)
                        )
                        MetricaCardView(
                            titulo: "Respiração média",
                            valor: Formato.numero(resumo.frequenciaRespiratoriaMedia),
                            unidade: "respirações por minuto",
                            icone: "lungs.fill",
                            cor: Color(red: 0.72, green: 0.82, blue: 0.99)
                        )
                    }

                    HStack(spacing: 12) {
                        Image(systemName: "flame.fill")
                            .font(.title2)
                            .foregroundStyle(Theme.aviso)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Sequência atual")
                                .font(.caption)
                                .foregroundStyle(Theme.muted)
                            Text(resumo.sequenciaDias == 1 ? "1 dia consecutivo" : "\(resumo.sequenciaDias) dias consecutivos")
                                .font(.headline)
                                .foregroundStyle(Theme.text)
                        }
                        Spacer()
                    }
                    .padding(16)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.borda, lineWidth: 1))
                    .accessibilityElement(children: .combine)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            Image(systemName: "heart.text.square.fill")
                                .foregroundStyle(Theme.accent)
                                .accessibilityHidden(true)
                            Text("Apple HealthKit")
                                .font(.headline)
                                .foregroundStyle(Theme.text)
                        }
                        Text("Envie as leituras de frequência cardíaca e respiratória coletadas no HealthKit para o servidor calcular suas métricas.")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)

                        Button {
                            Task { await vm.sincronizarHealthKit() }
                        } label: {
                            HStack(spacing: 8) {
                                if vm.sincronizando {
                                    ProgressView()
                                        .tint(Color(red: 0.05, green: 0.07, blue: 0.13))
                                }
                                Text(vm.sincronizando ? "Sincronizando..." : "Sincronizar HealthKit")
                            }
                        }
                        .buttonStyle(BotaoPrimarioStyle())
                        .disabled(vm.sincronizando)
                        .accessibilityLabel("Sincronizar dados do HealthKit com o servidor")

                        if let mensagem = vm.mensagem {
                            FeedbackView(texto: mensagem, erro: vm.mensagemErro)
                        }
                    }
                    .padding(16)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.borda, lineWidth: 1))
                }
                .padding(20)
            }
            .refreshable { await vm.carregar() }
        } else {
            VStack(spacing: 16) {
                EstadoVazioView(
                    icone: "chart.bar",
                    titulo: "Sem métricas ainda",
                    mensagem: "Registre algumas sessões para ver seu resumo de biofeedback aqui."
                )
                Button("Tentar novamente") {
                    Task { await vm.carregar() }
                }
                .buttonStyle(BotaoPrimarioStyle())
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }
}

#Preview {
    MetricasView()
}
