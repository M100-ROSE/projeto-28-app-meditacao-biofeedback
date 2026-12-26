import Foundation

// MARK: - Modelos da API

struct Sessao: Codable, Identifiable, Hashable {
    let id: String
    let duracaoMinutos: Int
    let frequenciaRespiratoria: Double
    let bpm: Int
    let criadaEm: String?

    init(id: String, duracaoMinutos: Int, frequenciaRespiratoria: Double, bpm: Int, criadaEm: String?) {
        self.id = id
        self.duracaoMinutos = duracaoMinutos
        self.frequenciaRespiratoria = frequenciaRespiratoria
        self.bpm = bpm
        self.criadaEm = criadaEm
    }

    enum CodingKeys: String, CodingKey {
        case id, duracaoMinutos, frequenciaRespiratoria, bpm, criadaEm
    }

    // Aceita id numérico ou textual vindo do backend
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let texto = try? c.decode(String.self, forKey: .id) {
            id = texto
        } else {
            id = String(try c.decode(Int.self, forKey: .id))
        }
        duracaoMinutos = (try? c.decode(Int.self, forKey: .duracaoMinutos)) ?? 0
        frequenciaRespiratoria = (try? c.decode(Double.self, forKey: .frequenciaRespiratoria)) ?? 0
        bpm = (try? c.decode(Int.self, forKey: .bpm)) ?? 0
        criadaEm = try? c.decode(String.self, forKey: .criadaEm)
    }
}

struct NovaSessao: Codable {
    let duracaoMinutos: Int
    let frequenciaRespiratoria: Double
    let bpm: Int
}

struct MetricasResumo: Codable, Equatable {
    let totalSessoes: Int
    let minutosMeditados: Int
    let bpmMedio: Double
    let frequenciaRespiratoriaMedia: Double
    let sequenciaDias: Int

    init(totalSessoes: Int, minutosMeditados: Int, bpmMedio: Double, frequenciaRespiratoriaMedia: Double, sequenciaDias: Int) {
        self.totalSessoes = totalSessoes
        self.minutosMeditados = minutosMeditados
        self.bpmMedio = bpmMedio
        self.frequenciaRespiratoriaMedia = frequenciaRespiratoriaMedia
        self.sequenciaDias = sequenciaDias
    }

    enum CodingKeys: String, CodingKey {
        case totalSessoes, minutosMeditados, bpmMedio, frequenciaRespiratoriaMedia, sequenciaDias
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        totalSessoes = (try? c.decode(Int.self, forKey: .totalSessoes)) ?? 0
        minutosMeditados = (try? c.decode(Int.self, forKey: .minutosMeditados)) ?? 0
        bpmMedio = (try? c.decode(Double.self, forKey: .bpmMedio)) ?? 0
        frequenciaRespiratoriaMedia = (try? c.decode(Double.self, forKey: .frequenciaRespiratoriaMedia)) ?? 0
        sequenciaDias = (try? c.decode(Int.self, forKey: .sequenciaDias)) ?? 0
    }
}

struct SincronizacaoResposta: Codable {
    let sincronizadas: Int
    let mensagem: String?

    init(sincronizadas: Int, mensagem: String?) {
        self.sincronizadas = sincronizadas
        self.mensagem = mensagem
    }

    enum CodingKeys: String, CodingKey { case sincronizadas, mensagem }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sincronizadas = (try? c.decode(Int.self, forKey: .sincronizadas)) ?? 0
        mensagem = try? c.decode(String.self, forKey: .mensagem)
    }
}

// MARK: - Formatação

enum Formato {
    private static let isoComFracao: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let isoSimples: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    private static let dataHora: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "dd/MM 'às' HH:mm"
        return f
    }()

    static func iso(_ data: Date) -> String { isoSimples.string(from: data) }

    static func dataCurta(_ valor: String?) -> String {
        guard let valor, !valor.isEmpty else { return "Data não informada" }
        if let d = isoComFracao.date(from: valor) ?? isoSimples.date(from: valor) {
            return dataHora.string(from: d)
        }
        return String(valor.prefix(16))
    }

    static func numero(_ valor: Double, casas: Int = 1) -> String {
        String(format: "%.\(casas)f", locale: Locale(identifier: "pt_BR"), valor)
    }
}

// MARK: - Dados de exemplo (fallback quando a API não responde)

enum MockData {
    static let sessoes: [Sessao] = {
        let agora = Date()
        return [
            Sessao(id: "mock-1", duracaoMinutos: 15, frequenciaRespiratoria: 6, bpm: 62, criadaEm: Formato.iso(agora.addingTimeInterval(-3_600))),
            Sessao(id: "mock-2", duracaoMinutos: 10, frequenciaRespiratoria: 5.5, bpm: 66, criadaEm: Formato.iso(agora.addingTimeInterval(-86_400))),
            Sessao(id: "mock-3", duracaoMinutos: 20, frequenciaRespiratoria: 6.5, bpm: 59, criadaEm: Formato.iso(agora.addingTimeInterval(-2 * 86_400))),
            Sessao(id: "mock-4", duracaoMinutos: 8, frequenciaRespiratoria: 7, bpm: 68, criadaEm: Formato.iso(agora.addingTimeInterval(-3 * 86_400)))
        ]
    }()

    static let metricas = MetricasResumo(
        totalSessoes: 4,
        minutosMeditados: 53,
        bpmMedio: 63.8,
        frequenciaRespiratoriaMedia: 6.3,
        sequenciaDias: 4
    )

    static func sessaoLocal(_ nova: NovaSessao) -> Sessao {
        Sessao(
            id: "local-\(UUID().uuidString.prefix(8))",
            duracaoMinutos: nova.duracaoMinutos,
            frequenciaRespiratoria: nova.frequenciaRespiratoria,
            bpm: nova.bpm,
            criadaEm: Formato.iso(Date())
        )
    }
}
