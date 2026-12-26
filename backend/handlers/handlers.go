// Package handlers expõe as rotas HTTP da API de meditação e biofeedback.
package handlers

import (
	"net/http"
	"time"

	"github.com/gin-gonic/gin"

	"projeto-28-app-meditacao-biofeedback/models"
	"projeto-28-app-meditacao-biofeedback/store"
)

const (
	// Servico é o nome lógico da API.
	Servico = "meditacao-biofeedback-api"
	// Versao é a versão atual da API.
	Versao = "1.0.0"
)

// Handler agrupa as dependências dos endpoints.
type Handler struct {
	store  *store.MemoriaStore
	inicio time.Time
}

// NovoHandler cria o handler com o store informado.
func NovoHandler(s *store.MemoriaStore) *Handler {
	return &Handler{store: s, inicio: time.Now().UTC()}
}

// RegistrarRotas monta as rotas /api no roteador Gin.
func (h *Handler) RegistrarRotas(r *gin.Engine) {
	api := r.Group("/api")
	{
		api.GET("/health", h.Health)
		api.GET("/sessoes", h.ListarSessoes)
		api.POST("/sessoes", h.CriarSessao)
		api.GET("/sessoes/:id", h.ObterSessao)
		api.GET("/metricas/resumo", h.ResumoMetricas)
		api.POST("/healthkit/sincronizar", h.SincronizarHealthKit)
	}
}

// Health responde GET /api/health.
func (h *Handler) Health(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"status":         "ok",
		"servico":        Servico,
		"versao":         Versao,
		"timestamp":      time.Now().UTC().Format(time.RFC3339),
		"persistencia":   "json",
		"uptimeSegundos": int(time.Since(h.inicio).Seconds()),
	})
}

// ListarSessoes responde GET /api/sessoes (mais recentes primeiro).
func (h *Handler) ListarSessoes(c *gin.Context) {
	sessoes := h.store.Listar()
	c.JSON(http.StatusOK, gin.H{
		"total":   len(sessoes),
		"sessoes": sessoes,
	})
}

// CriarSessao responde POST /api/sessoes.
func (h *Handler) CriarSessao(c *gin.Context) {
	var req models.CriarSessaoRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"erro":     "Dados inválidos.",
			"detalhes": []string{err.Error()},
		})
		return
	}

	sessao, err := h.store.CriarSessao(req.DuracaoMin, req.FrequenciaRespiratoria, req.BPM, "app", time.Now().UTC())
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "Não foi possível salvar a sessão."})
		return
	}
	c.JSON(http.StatusCreated, gin.H{"sessao": sessao})
}

// ObterSessao responde GET /api/sessoes/:id.
func (h *Handler) ObterSessao(c *gin.Context) {
	sessao, ok := h.store.BuscarPorID(c.Param("id"))
	if !ok {
		c.JSON(http.StatusNotFound, gin.H{"erro": "Sessão não encontrada."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"sessao": sessao})
}

// ResumoMetricas responde GET /api/metricas/resumo.
func (h *Handler) ResumoMetricas(c *gin.Context) {
	c.JSON(http.StatusOK, h.store.Resumo())
}

// SincronizarHealthKit responde POST /api/healthkit/sincronizar (mock do Apple HealthKit).
func (h *Handler) SincronizarHealthKit(c *gin.Context) {
	var req models.SincronizarHealthKitRequest
	// Corpo é opcional; se enviado, precisa ser JSON válido.
	if c.Request.Body != nil && c.Request.ContentLength != 0 {
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{
				"erro":     "Dados inválidos.",
				"detalhes": []string{err.Error()},
			})
			return
		}
	}

	dias := req.Dias
	if dias == 0 {
		dias = 7
	}

	sessoes, err := h.store.SincronizarHealthKit(dias)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "Não foi possível salvar as sessões sincronizadas."})
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"fonte":        "Apple HealthKit (mock)",
		"dias":         dias,
		"importadas":   len(sessoes),
		"totalSessoes": len(h.store.Listar()),
		"sessoes":      sessoes,
	})
}
