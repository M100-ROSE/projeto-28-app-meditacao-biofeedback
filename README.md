# Meditação com Biofeedback — Respira

Aplicativo de meditação guiada com biofeedback: o usuário acompanha a respiração (inspire/segure/expire), registra sessões com frequência respiratória e batimentos cardíacos (BPM) e visualiza métricas agregadas. O backend simula a sincronização com o Apple HealthKit.

- **Frontend:** Swift + SwiftUI (iOS 17+, nativo, projeto XcodeGen)
- **Backend:** Go + Gin, persistência em JSON local (`data/sessoes.json`)
- **Porta padrão do backend:** `8080`

## Estrutura de pastas

```
projeto-28-app-meditacao-biofeedback/
├── backend/                  # API Go + Gin
│   ├── main.go               # bootstrap, CORS, PORT/DATA_FILE
│   ├── models/               # Sessao, requests e ResumoMetricas
│   ├── store/                # persistência JSON atômica, seed e mock HealthKit
│   ├── handlers/             # rotas e handlers Gin
│   ├── Dockerfile
│   └── README.md
├── frontend/                 # app iOS (SwiftUI)
│   ├── App/                  # @main, tema, Info.plist, entitlements
│   ├── Models/               # Sessao, MetricasResumo, MockData
│   ├── Services/             # APIService (URLSession + fallback), HealthKitManager
│   ├── Views/                # telas Sessões, Meditar, Métricas e componentes
│   ├── project.yml           # projeto XcodeGen
│   └── README.md
├── docker-compose.yml
├── .gitignore
└── README.md
```

## Como rodar localmente

### Backend (Go 1.22+)

```bash
cd backend
go mod tidy
go run .                 # http://localhost:8080
curl http://localhost:8080/api/health
```

> O `go.sum` não é versionado; ele é gerado por `go mod tidy` (localmente ou no build Docker).

### Frontend (Swift/SwiftUI, requer macOS + Xcode 15+)

```bash
cd frontend
xcodegen generate        # gera MeditacaoBiofeedback.xcodeproj (requer XcodeGen)
open MeditacaoBiofeedback.xcodeproj
# rode em um simulador de iPhone (iOS 17+)
```

Sem XcodeGen, crie um projeto App (SwiftUI) no Xcode e arraste `App/`, `Models/`, `Services/` e `Views/` — o passo a passo está em [frontend/README.md](frontend/README.md).

A URL da API é `http://localhost:8080` (chave `API_BASE_URL` em `frontend/App/Info.plist`). Sem o backend no ar, o app exibe um aviso e usa dados de exemplo.

## Docker Compose

```bash
docker compose up --build
```

- `backend`: build de `./backend`, expõe `http://localhost:8080` e persiste os dados no volume `meditacao-data`.
- `frontend`: **não há serviço Docker** — app iOS nativo exige Xcode/macOS. O bloco está comentado no `docker-compose.yml`.

## Variáveis de ambiente

| Variável | Camada | Padrão | Descrição |
| --- | --- | --- | --- |
| `PORT` | backend | `8080` | Porta HTTP |
| `DATA_FILE` | backend | `data/sessoes.json` (`/app/data/sessoes.json` no Docker) | Arquivo de persistência JSON |
| `GIN_MODE` | backend | `release` | Modo do Gin |
| `API_BASE_URL` | frontend (`Info.plist`) | `http://localhost:8080` | URL base da API |

## O que foi testado

- **Backend Go:** **não foi compilado nem executado** — o Go não está instalado no ambiente de fechamento e não há testes automatizados no repositório. O `Dockerfile` roda `go mod tidy` durante o build.
- **Frontend Swift/iOS:** **não foi compilado nem executado** — requer macOS + Xcode, indisponíveis no ambiente (Windows).
- **Docker:** `docker compose up --build` não foi executado; o `docker-compose.yml` foi apenas validado sintaticamente.
- **Limitação conhecida (contrato front/back):** o app decodifica `duracaoMinutos` e espera `minutosMeditados`, `frequenciaRespiratoriaMedia` e `sequenciaDias`; o backend expõe `duracaoMin`, `duracaoTotalMin`, `mediaFrequenciaRespiratoria` e `mediaBpm` (sem `sequenciaDias`). O `POST` do app envia `duracaoMinutos`, enquanto o backend valida `duracaoMin`. Na prática, o app deve cair no fallback de dados de exemplo até que os contratos sejam alinhados.

## Documentação interna

- [Backend — README](backend/README.md)
- [Frontend — README](frontend/README.md)
