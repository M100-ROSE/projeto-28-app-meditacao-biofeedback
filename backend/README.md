# Backend — App de Meditação com Biofeedback (Go + Gin)

Monitoramento de respiração e frequência cardíaca com persistência em JSON local e sincronização **mock** do Apple HealthKit.

> **Aviso de verificação:** o Go **não está instalado** neste ambiente. O código foi escrito de forma completa, mas **não foi compilado nem executado** aqui. Rode `go mod tidy && go test ./... && go run .` em uma máquina com Go ≥ 1.22 (ou use o Docker, que roda `go mod tidy` no build).

## Estrutura

```
backend/
├── go.mod                  module projeto-28-app-meditacao-biofeedback (gin v1.10.0)
├── main.go                 bootstrap, CORS, NoRoute, leitura de PORT/DATA_FILE
├── models/sessao.go        Sessao, requests e ResumoMetricas
├── store/store.go          MemóriaStore: JSON atômico, seed, métricas, mock HealthKit
├── handlers/handlers.go    rotas e handlers Gin
└── Dockerfile
```

O `go.sum` não está incluído (seria gerado pelo Go). O Dockerfile executa `go mod tidy` antes do build.

## Rodar

```bash
go mod tidy
go run .            # porta 8080 (ou PORT)
# ou
docker build -t meditacao-api . && docker run --rm -p 8080:8080 meditacao-api
```

| Variável | Padrão | Descrição |
| --- | --- | --- |
| `PORT` | `8080` | Porta HTTP |
| `DATA_FILE` | `data/sessoes.json` | Persistência JSON (criada com seed de 6 sessões) |
| `GIN_MODE` | `release` | Modo do Gin |

## Rotas

| Método | Rota | Descrição |
| --- | --- | --- |
| GET | `/api/health` | `{status, servico, versao, timestamp, persistencia, uptimeSegundos}` |
| GET | `/api/sessoes` | `{total, sessoes[]}` — mais recentes primeiro |
| POST | `/api/sessoes` | `{duracaoMin, frequenciaRespiratoria, bpm}` → `201 {sessao}` |
| GET | `/api/sessoes/{id}` | `{sessao}` ou `404` |
| GET | `/api/metricas/resumo` | Métricas agregadas (objeto direto) |
| POST | `/api/healthkit/sincronizar` | Mock Apple HealthKit; corpo opcional `{dias?: 1..30}` (padrão 7) |

Validação de `POST /api/sessoes`: `duracaoMin` inteiro 1–240; `frequenciaRespiratoria` 4–40; `bpm` inteiro 30–220. Erros de validação/JSON retornam `400 {"erro": "Dados inválidos.", "detalhes": ["..."]}`. Não encontrado: `404 {"erro": "..."}`.

### Objetos

```json
// sessao
{"id":"ses_a1b2c3d4e5f6","duracaoMin":15,"frequenciaRespiratoria":7.5,"bpm":72,
 "origem":"app|healthkit_mock|seed","criadaEm":"2026-12-26T12:00:00Z"}

// GET /api/metricas/resumo
{"totalSessoes":6,"duracaoTotalMin":100,"duracaoMediaMin":16.67,"mediaFrequenciaRespiratoria":7,
 "mediaBpm":67.5,"bpmMin":64,"bpmMax":72,"frequenciaRespiratoriaMin":6,"frequenciaRespiratoriaMax":8,
 "ultimaSessao":{"id":"ses_seed_06","duracaoMin":25,"frequenciaRespiratoria":6,"bpm":64,"origem":"seed","criadaEm":"..."}}

// POST /api/healthkit/sincronizar (resposta)
{"fonte":"Apple HealthKit (mock)","dias":7,"importadas":10,"totalSessoes":16,"sessoes":[...]}
```

- Seed: 6 sessões (`ses_seed_01`..`ses_seed_06`) com total de 100 min, média de 7,0 rpm e 67,5 bpm.
- O mock HealthKit gera de 1 a 2 sessões por dia, com `origem: "healthkit_mock"`, e persiste o lote no JSON.
- Escrita atômica (arquivo temporário + rename) e `sync.RWMutex` protegem o acesso concorrente.

## Testes

Não há testes automatizados em Go neste backend porque o compilador não está disponível neste ambiente. Verificação possível após instalar o Go: `go vet ./...` e `go test ./...`.
