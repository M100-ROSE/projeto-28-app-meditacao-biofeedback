import SwiftUI

struct NovaSessaoView: View {
    @StateObject private var vm = NovaSessaoViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 18) {
                        GuiaRespiracaoView(frequencia: vm.frequenciaRespiratoria)

                        GraficoRespiracaoView(
                            frequencia: vm.frequenciaRespiratoria,
                            bpm: Int(vm.bpm)
                        )

                        VStack(spacing: 18) {
                            SliderRow(
                                titulo: "Duração",
                                valorTexto: "\(Int(vm.duracaoMinutos)) min",
                                icone: "timer",
                                range: 5...60,
                                passo: 5,
                                valor: $vm.duracaoMinutos
                            )
                            SliderRow(
                                titulo: "Frequência respiratória",
                                valorTexto: "\(Formato.numero(vm.frequenciaRespiratoria)) rpm",
                                icone: "lungs.fill",
                                range: 4...16,
                                passo: 0.5,
                                valor: $vm.frequenciaRespiratoria
                            )
                            SliderRow(
                                titulo: "Batimentos cardíacos",
                                valorTexto: "\(Int(vm.bpm)) bpm",
                                icone: "heart.fill",
                                range: 45...120,
                                passo: 1,
                                valor: $vm.bpm
                            )
                        }
                        .padding(16)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.borda, lineWidth: 1))

                        Button {
                            Task { await vm.salvar() }
                        } label: {
                            HStack(spacing: 8) {
                                if vm.salvando {
                                    ProgressView()
                                        .tint(Color(red: 0.05, green: 0.07, blue: 0.13))
                                }
                                Text(vm.salvando ? "Salvando..." : "Registrar sessão")
                            }
                        }
                        .buttonStyle(BotaoPrimarioStyle())
                        .disabled(vm.salvando)
                        .accessibilityLabel("Registrar sessão de meditação")

                        if let mensagem = vm.mensagem {
                            FeedbackView(texto: mensagem, erro: vm.mensagemErro)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Meditar")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .onChange(of: vm.frequenciaRespiratoria) { _, _ in
                vm.mensagem = nil
            }
            .onChange(of: vm.duracaoMinutos) { _, _ in
                vm.mensagem = nil
            }
            .onChange(of: vm.bpm) { _, _ in
                vm.mensagem = nil
            }
        }
    }
}

private struct SliderRow: View {
    let titulo: String
    let valorTexto: String
    let icone: String
    let range: ClosedRange<Double>
    let passo: Double
    @Binding var valor: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(titulo, systemImage: icone)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text(valorTexto)
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            Slider(value: $valor, in: range, step: passo)
                .tint(Theme.accent)
                .accessibilityLabel(titulo)
                .accessibilityValue(valorTexto)
        }
    }
}

#Preview {
    NovaSessaoView()
}
