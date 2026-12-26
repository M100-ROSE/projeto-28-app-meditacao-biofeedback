import Foundation

/// Envelope que informa se a resposta veio da API ou do fallback local.
struct RespostaAPI<T> {
    let dados: T
    let usandoMock: Bool
}

enum APIError: LocalizedError {
    case urlInvalida
    case statusHTTP(Int)
    case corpoInvalido

    var errorDescription: String? {
        switch self {
        case .urlInvalida: return "Endereço da API inválido."
        case .statusHTTP(let codigo): return "A API respondeu com erro (\(codigo))."
        case .corpoInvalido: return "Não foi possível interpretar a resposta da API."
        }
    }
}

private struct CorpoVazio: Encodable {}

final class APIService {
    static let shared = APIService()

    let baseURL: String
    private let session: URLSession
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    /// A URL base vem do Info.plist (chave API_BASE_URL), com fallback para http://localhost:8080
    init(baseURL: String? = nil, session: URLSession = .shared) {
        let configurada = baseURL
            ?? (Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String)
            ?? "http://localhost:8080"
        self.baseURL = configurada.hasSuffix("/") ? String(configurada.dropLast()) : configurada
        self.session = session
    }

    // MARK: - Requisições

    private func requisicao(_ metodo: String, _ caminho: String, corpo: Data? = nil) async throws -> Data {
        guard let url = URL(string: baseURL + caminho) else { throw APIError.urlInvalida }
        var request = URLRequest(url: url)
        request.httpMethod = metodo
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let corpo {
            request.httpBody = corpo
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, resposta) = try await session.data(for: request)
        guard let http = resposta as? HTTPURLResponse else { throw APIError.corpoInvalido }
        guard (200..<300).contains(http.statusCode) else { throw APIError.statusHTTP(http.statusCode) }
        return data
    }

    private func get<T: Decodable>(_ caminho: String) async throws -> T {
        let data = try await requisicao("GET", caminho)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.corpoInvalido
        }
    }

    private func post<T: Decodable, C: Encodable>(_ caminho: String, corpo: C) async throws -> T {
        let dados = try encoder.encode(corpo)
        let resposta = try await requisicao("POST", caminho, corpo: dados)
        do {
            return try decoder.decode(T.self, from: resposta)
        } catch {
            throw APIError.corpoInvalido
        }
    }

    // MARK: - Endpoints do app

    /// GET /api/sessoes
    func listarSessoes() async -> RespostaAPI<[Sessao]> {
        do {
            let lista: [Sessao] = try await get("/api/sessoes")
            return RespostaAPI(dados: lista, usandoMock: false)
        } catch {
            return RespostaAPI(dados: MockData.sessoes, usandoMock: true)
        }
    }

    /// POST /api/sessoes  { duracaoMinutos, frequenciaRespiratoria, bpm }
    func criarSessao(_ nova: NovaSessao) async -> RespostaAPI<Sessao> {
        do {
            let criada: Sessao = try await post("/api/sessoes", corpo: nova)
            return RespostaAPI(dados: criada, usandoMock: false)
        } catch {
            return RespostaAPI(dados: MockData.sessaoLocal(nova), usandoMock: true)
        }
    }

    /// GET /api/metricas/resumo
    func obterResumo() async -> RespostaAPI<MetricasResumo> {
        do {
            let resumo: MetricasResumo = try await get("/api/metricas/resumo")
            return RespostaAPI(dados: resumo, usandoMock: false)
        } catch {
            return RespostaAPI(dados: MockData.metricas, usandoMock: true)
        }
    }

    /// POST /api/healthkit/sincronizar
    func sincronizarHealthKit() async -> RespostaAPI<SincronizacaoResposta> {
        do {
            let dados = try encoder.encode(CorpoVazio())
            let resposta = try await requisicao("POST", "/api/healthkit/sincronizar", corpo: dados)
            if resposta.isEmpty {
                return RespostaAPI(dados: SincronizacaoResposta(sincronizadas: 0, mensagem: "Sincronização concluída."), usandoMock: false)
            }
            if let decodificada = try? decoder.decode(SincronizacaoResposta.self, from: resposta) {
                return RespostaAPI(dados: decodificada, usandoMock: false)
            }
            return RespostaAPI(dados: SincronizacaoResposta(sincronizadas: 0, mensagem: "Sincronização concluída."), usandoMock: false)
        } catch {
            return RespostaAPI(dados: SincronizacaoResposta(sincronizadas: 0, mensagem: "API indisponível."), usandoMock: true)
        }
    }
}
