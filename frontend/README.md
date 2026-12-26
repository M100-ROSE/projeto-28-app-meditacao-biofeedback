# Respira — App de Meditação com Biofeedback (iOS / SwiftUI)

Front-end nativo em **Swift + SwiftUI** para o app de meditação com biofeedback.
Consome a API do backend em `http://localhost:8080` (configurável em `App/Info.plist`, chave `API_BASE_URL`) e usa **dados de exemplo** automaticamente quando a API não responde, para que nenhuma tela fique em branco.

## Funcionalidades

| Tela | Descrição | Endpoint |
| --- | --- | --- |
| Sessões (`SessoesView`) | Lista de sessões registradas, com duração, frequência respiratória, BPM e data. Pull-to-refresh, estado vazio, carregando e aviso de dados de exemplo. | `GET /api/sessoes` |
| Meditar (`NovaSessaoView`) | Guia de respiração animado (inspire/segure/expire), gráfico de onda senoidal da respiração, ajuste de duração, frequência respiratória e BPM, e registro da sessão. | `POST /api/sessoes` |
| Métricas (`MetricasView`) | Cards com total de sessões, minutos meditados, BPM médio, respiração média e sequência de dias. Botão para sincronizar o HealthKit. | `GET /api/metricas/resumo`, `POST /api/healthkit/sincronizar` |

## Estrutura

```
frontend/
├── App/
│   ├── MeditacaoBiofeedbackApp.swift   # @main
│   ├── Theme.swift                     # cores do tema escuro
│   ├── Info.plist                      # permissões HealthKit + API_BASE_URL
│   └── MeditacaoBiofeedback.entitlements
├── Models/MeditacaoModels.swift        # Sessao, NovaSessao, MetricasResumo, MockData
├── Services/
│   ├── APIService.swift                # URLSession (async/await) com fallback mock
│   └── HealthKitManager.swift          # autorização de leitura no HealthKit
├── Views/
│   ├── ContentView.swift               # TabView principal
│   ├── ViewModels.swift                # ViewModels (@MainActor, ObservableObject)
│   ├── SessoesView.swift
│   ├── NovaSessaoView.swift
│   ├── MetricasView.swift
│   └── Componentes.swift               # gráfico, guia de respiração, cards, badges
└── project.yml                         # projeto XcodeGen
```

## Como abrir no Xcode

Requisitos: macOS, Xcode 15+ (iOS 17+) e, opcionalmente, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

### Opção A — gerar o `.xcodeproj` com XcodeGen

```bash
cd frontend
brew install xcodegen        # se ainda não tiver
xcodegen generate
open MeditacaoBiofeedback.xcodeproj
```

### Opção B — projeto manual no Xcode

1. Abra o Xcode → **File → New → Project → App** (Interface: SwiftUI, Language: Swift, nome `MeditacaoBiofeedback`).
2. Apague o template gerado e arraste as pastas `App` (exceto `Info.plist` e `.entitlements` como referência de build), `Models`, `Services` e `Views` para o target.
3. Em **Build Settings → Info.plist File**, aponte para `App/Info.plist` e desative *Generate Info.plist File*.
4. Em **Signing & Capabilities**, adicione a capability **HealthKit** (e defina seu Team).
5. Rode em um simulador de iPhone (iOS 17+).

## Configuração da API

- URL padrão: `http://localhost:8080` (chave `API_BASE_URL` em `App/Info.plist`).
- O `Info.plist` já libera HTTP para `localhost` (`NSAppTransportSecurity`). Para usar um IP da rede local (ex.: `http://192.168.0.10:8080`), rode o backend em `0.0.0.0` e libere o domínio/IP no ATS.
- No simulador, `localhost` é a própria máquina — o backend pode rodar direto no Mac.

### Contrato assumido com o backend

- `GET /api/sessoes` → `[ { "id": 1|"abc", "duracaoMinutos": 15, "frequenciaRespiratoria": 6.0, "bpm": 62, "criadaEm": "2026-12-26T10:00:00Z" } ]`
- `POST /api/sessoes` corpo `{ "duracaoMinutos": 15, "frequenciaRespiratoria": 6, "bpm": 64 }` → sessão criada (qualquer JSON 2xx; se a resposta não for decodificável, a sessão é registrada localmente como demonstração).
- `GET /api/metricas/resumo` → `{ "totalSessoes": 12, "minutosMeditados": 180, "bpmMedio": 64.5, "frequenciaRespiratoriaMedia": 6.2, "sequenciaDias": 5 }`
- `POST /api/healthkit/sincronizar` corpo `{}` → `{ "sincronizadas": 20, "mensagem": "..." }` (corpo vazio/204 também é aceito).

Se qualquer chamada falhar (rede, timeout de 10s, erro HTTP ou JSON inesperado), o app exibe um aviso âmbar e continua com os dados de exemplo (`Models/MeditacaoModels.swift → MockData`).

## HealthKit

- `Services/HealthKitManager.swift` solicita permissão de **leitura** para frequência cardíaca e frequência respiratória.
- As descrições de uso estão em `Info.plist` (`NSHealthShareUsageDescription` e `NSHealthUpdateUsageDescription`).
- Sem o entitlement/capability do HealthKit (ex.: assinatura não configurada), a autorização falha e o app segue apenas chamando `POST /api/healthkit/sincronizar`, informando na tela que o acesso não foi autorizado.
- Para testar no simulador, conceda a permissão em **Ajustes → Saúde → Acesso a Dados e Dispositivos**.

## Docker

Não há `Dockerfile`: apps iOS/SwiftUI exigem Xcode em macOS para compilar, e o Docker não oferece toolchain iOS. O backend correspondente pode rodar em Docker normalmente — o app apenas consome a API via HTTP.

## O que não foi executado neste ambiente

Este front-end foi gerado em uma máquina Windows sem Xcode/Swift, portanto **não foi compilado nem executado**. Os arquivos foram revisados manualmente (sintaxe SwiftUI, imports, modelos `Codable`, `Info.plist` como XML válido).
