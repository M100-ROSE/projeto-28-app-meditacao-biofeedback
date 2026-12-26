import Foundation
import Combine

@MainActor
final class SessoesViewModel: ObservableObject {
    @Published var sessoes: [Sessao] = []
    @Published var carregando = false
    @Published var usandoMock = false
    @Published var erro: String?

    private let api: APIService

    init(api: APIService = .shared) {
        self.api = api
    }

    func carregar() async {
        carregando = true
        erro = nil
        let resposta = await api.listarSessoes()
        sessoes = resposta.dados.sorted { ($0.criadaEm ?? "") > ($1.criadaEm ?? "") }
        usandoMock = resposta.usandoMock
        carregando = false
    }
}

@MainActor
final class NovaSessaoViewModel: ObservableObject {
    @Published var duracaoMinutos: Double = 15
    @Published var frequenciaRespiratoria: Double = 6
    @Published var bpm: Double = 64
    @Published var salvando = false
    @Published var mensagem: String?
    @Published var mensagemErro = false

    private let api: APIService

    init(api: APIService = .shared) {
        self.api = api
    }

    func salvar() async {
        guard !salvando else { return }
        salvando = true
        mensagem = nil
        mensagemErro = false

        let nova = NovaSessao(
            duracaoMinutos: Int(duracaoMinutos),
            frequenciaRespiratoria: (frequenciaRespiratoria * 10).rounded() / 10,
            bpm: Int(bpm)
        )
        let resposta = await api.criarSessao(nova)
        salvando = false

        if resposta.usandoMock {
            mensagem = "API indisponível: a sessão foi registrada apenas neste dispositivo (modo demonstração)."
            mensagemErro = true
        } else {
            mensagem = "Sessão de \(nova.duracaoMinutos) min registrada com sucesso."
            mensagemErro = false
        }
    }
}

@MainActor
final class MetricasViewModel: ObservableObject {
    @Published var resumo: MetricasResumo?
    @Published var carregando = false
    @Published var usandoMock = false
    @Published var sincronizando = false
    @Published var mensagem: String?
    @Published var mensagemErro = false

    private let api: APIService

    init(api: APIService = .shared) {
        self.api = api
    }

    func carregar() async {
        carregando = true
        let resposta = await api.obterResumo()
        resumo = resposta.dados
        usandoMock = resposta.usandoMock
        carregando = false
    }

    func sincronizarHealthKit() async {
        guard !sincronizando else { return }
        sincronizando = true
        mensagem = nil
        mensagemErro = false

        let autorizado = await HealthKitManager.shared.solicitarAutorizacao()
        let resposta = await api.sincronizarHealthKit()
        sincronizando = false

        if resposta.usandoMock {
            mensagem = "Não foi possível falar com a API para sincronizar. Tente novamente em instantes."
            mensagemErro = true
        } else {
            let total = resposta.dados.sincronizadas
            var texto = total == 1 ? "1 leitura sincronizada com o servidor." : "\(total) leituras sincronizadas com o servidor."
            if !autorizado {
                texto += " O acesso ao HealthKit não foi autorizado neste dispositivo."
            }
            mensagem = texto
            mensagemErro = false
        }
    }
}
