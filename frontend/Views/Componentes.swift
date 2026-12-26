import SwiftUI

// MARK: - Banner de dados de exemplo

struct AvisoMockView: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.exclamationmark")
                .foregroundStyle(Theme.aviso)
                .accessibilityHidden(true)
            Text("Exibindo dados de exemplo — API indisponível no momento.")
                .font(.footnote)
                .foregroundStyle(Theme.aviso)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.aviso.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.aviso.opacity(0.35), lineWidth: 1))
    }
}

// MARK: - Estado vazio

struct EstadoVazioView: View {
    let icone: String
    let titulo: String
    let mensagem: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icone)
                .font(.system(size: 40))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            Text(titulo)
                .font(.headline)
                .foregroundStyle(Theme.text)
            Text(mensagem)
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Mensagem de feedback

struct FeedbackView: View {
    let texto: String
    let erro: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: erro ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .foregroundStyle(erro ? Theme.aviso : Theme.sucesso)
                .accessibilityHidden(true)
            Text(texto)
                .font(.footnote)
                .foregroundStyle(erro ? Theme.aviso : Theme.sucesso)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background((erro ? Theme.aviso : Theme.sucesso).opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke((erro ? Theme.aviso : Theme.sucesso).opacity(0.35), lineWidth: 1))
    }
}

// MARK: - Gráfico de respiração (onda senoidal animada)

struct GraficoRespiracaoView: View {
    /// Respirações por minuto
    let frequencia: Double
    /// BPM exibido apenas como referência textual
    var bpm: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Respiração")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text("\(Formato.numero(frequencia)) rpm" + (bpm.map { " · \($0) bpm" } ?? ""))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.muted)
            }
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { contexto in
                let tempo = contexto.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    desenhar(ctx: &ctx, size: size, tempo: tempo)
                }
            }
            .frame(height: 120)
            .accessibilityLabel("Onda de respiração a \(Formato.numero(frequencia)) respirações por minuto")
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.borda, lineWidth: 1))
    }

    private func desenhar(ctx: inout GraphicsContext, size: CGSize, tempo: TimeInterval) {
        let cicloPorMinuto = max(1.0, min(20.0, frequencia))
        let ciclosVisiveis = max(1.0, min(4.0, cicloPorMinuto / 5.0))
        let amplitude = size.height * 0.32
        let centro = size.height / 2
        let pontos = 120
        let deslocamento = tempo * (cicloPorMinuto / 60.0) * 4.0

        var guia = Path()
        guia.move(to: CGPoint(x: 0, y: centro))
        guia.addLine(to: CGPoint(x: size.width, y: centro))
        ctx.stroke(guia, with: .color(Theme.grid), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

        var caminho = Path()
        for i in 0...pontos {
            let progresso = Double(i) / Double(pontos)
            let x = size.width * CGFloat(progresso)
            let angulo = progresso * ciclosVisiveis * 2 * .pi - deslocamento * 2 * .pi
            let y = centro + CGFloat(sin(angulo)) * amplitude
            if i == 0 {
                caminho.move(to: CGPoint(x: x, y: y))
            } else {
                caminho.addLine(to: CGPoint(x: x, y: y))
            }
        }
        ctx.stroke(
            caminho,
            with: .color(Theme.accent),
            style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
        )
    }
}

// MARK: - Guia de respiração (inspire / segure / expire)

enum FaseRespiracao {
    case inspire, segure, expire

    var titulo: String {
        switch self {
        case .inspire: return "Inspire"
        case .segure: return "Segure"
        case .expire: return "Expire"
        }
    }
}

struct GuiaRespiracaoView: View {
    let frequencia: Double

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { contexto in
            let ciclo = max(4.0, min(20.0, frequencia))
            let bruto = contexto.date.timeIntervalSinceReferenceDate * ciclo / 60.0
            let fracao = ((bruto.truncatingRemainder(dividingBy: 1.0)) + 1.0).truncatingRemainder(dividingBy: 1.0)
            let fase = Self.fase(para: fracao)
            let escala = Self.escala(para: fracao, fase: fase)

            VStack(spacing: 14) {
                Text(fase.titulo)
                    .font(.title2.bold())
                    .foregroundStyle(Theme.accent)
                    .contentTransition(.opacity)
                ZStack {
                    Circle()
                        .fill(Theme.accent.opacity(0.18))
                        .frame(width: 170, height: 170)
                        .scaleEffect(escala)
                    Circle()
                        .stroke(Theme.accent, lineWidth: 2)
                        .frame(width: 170, height: 170)
                        .scaleEffect(escala)
                    Image(systemName: "lungs.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(Theme.text)
                }
                .frame(width: 190, height: 190)
                .accessibilityHidden(true)
                Text("Siga o círculo no ritmo de \(Formato.numero(ciclo)) respirações por minuto")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(Theme.cardElevada, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.borda, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Guia de respiração")
    }

    static func fase(para fracao: Double) -> FaseRespiracao {
        if fracao < 0.4 { return .inspire }
        if fracao < 0.55 { return .segure }
        return .expire
    }

    static func escala(para fracao: Double, fase: FaseRespiracao) -> CGFloat {
        switch fase {
        case .inspire:
            return CGFloat(0.7 + 0.3 * (fracao / 0.4))
        case .segure:
            return 1.0
        case .expire:
            return CGFloat(1.0 - 0.3 * ((fracao - 0.55) / 0.45))
        }
    }
}

// MARK: - Card de sessão

struct CartaoSessaoView: View {
    let sessao: Sessao

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "wind")
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 42, height: 42)
                .background(Theme.accent.opacity(0.14), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text("\(sessao.duracaoMinutos) min de meditação")
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                Text(Formato.dataCurta(sessao.criadaEm))
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                HStack(spacing: 8) {
                    BadgeView(texto: "\(Formato.numero(sessao.frequenciaRespiratoria)) rpm", icone: "lungs.fill")
                    BadgeView(texto: "\(sessao.bpm) bpm", icone: "heart.fill")
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.borda, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

struct BadgeView: View {
    let texto: String
    let icone: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icone)
                .font(.caption2)
                .accessibilityHidden(true)
            Text(texto)
                .font(.caption.monospacedDigit())
        }
        .foregroundStyle(Theme.accent)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Theme.accent.opacity(0.12), in: Capsule())
    }
}

// MARK: - Card de métrica

struct MetricaCardView: View {
    let titulo: String
    let valor: String
    let unidade: String
    let icone: String
    let cor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icone)
                    .font(.subheadline)
                    .foregroundStyle(cor)
                    .accessibilityHidden(true)
                Spacer()
            }
            Text(valor)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.text)
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(unidade)
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Text(titulo)
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.text.opacity(0.85))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.borda, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(titulo): \(valor) \(unidade)")
    }
}

// MARK: - Botão primário

struct BotaoPrimarioStyle: ButtonStyle {
    var cor: Color = Theme.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(red: 0.05, green: 0.07, blue: 0.13))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(cor.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 16))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
