package models

import "time"

// Sessao representa uma sessão de meditação com métricas de biofeedback.
type Sessao struct {
	ID                     string    `json:"id"`
	DuracaoMin             int       `json:"duracaoMin"`
	FrequenciaRespiratoria float64   `json:"frequenciaRespiratoria"` // respirações por minuto
	BPM                    int       `json:"bpm"`                    // batimentos por minuto
	Origem                 string    `json:"origem"`                 // "app", "healthkit_mock" ou "seed"
	CriadaEm               time.Time `json:"criadaEm"`
}

// CriarSessaoRequest é o corpo de POST /api/sessoes.
type CriarSessaoRequest struct {
	DuracaoMin             int     `json:"duracaoMin" binding:"required,min=1,max=240"`
	FrequenciaRespiratoria float64 `json:"frequenciaRespiratoria" binding:"required,min=4,max=40"`
	BPM                    int     `json:"bpm" binding:"required,min=30,max=220"`
}

// SincronizarHealthKitRequest é o corpo opcional de POST /api/healthkit/sincronizar.
type SincronizarHealthKitRequest struct {
	Dias int `json:"dias" binding:"omitempty,min=1,max=30"`
}

// ResumoMetricas é a resposta de GET /api/metricas/resumo.
type ResumoMetricas struct {
	TotalSessoes                int            `json:"totalSessoes"`
	DuracaoTotalMin             int            `json:"duracaoTotalMin"`
	DuracaoMediaMin             float64        `json:"duracaoMediaMin"`
	MediaFrequenciaRespiratoria float64        `json:"mediaFrequenciaRespiratoria"`
	MediaBpm                    float64        `json:"mediaBpm"`
	BpmMin                      int            `json:"bpmMin"`
	BpmMax                      int            `json:"bpmMax"`
	FrequenciaRespiratoriaMin   float64        `json:"frequenciaRespiratoriaMin"`
	FrequenciaRespiratoriaMax   float64        `json:"frequenciaRespiratoriaMax"`
	UltimaSessao                *Sessao        `json:"ultimaSessao"`
}
