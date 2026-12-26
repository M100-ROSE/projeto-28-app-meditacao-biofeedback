package main

import (
	"log"
	"net/http"
	"os"
	"path/filepath"

	"github.com/gin-gonic/gin"

	"projeto-28-app-meditacao-biofeedback/handlers"
	"projeto-28-app-meditacao-biofeedback/store"
)

func main() {
	porta := os.Getenv("PORT")
	if porta == "" {
		porta = "8080"
	}

	arquivoDados := os.Getenv("DATA_FILE")
	if arquivoDados == "" {
		arquivoDados = filepath.Join("data", "sessoes.json")
	}

	st, err := store.NovoStore(arquivoDados)
	if err != nil {
		log.Fatalf("falha ao carregar dados: %v", err)
	}

	if os.Getenv("GIN_MODE") == "" {
		gin.SetMode(gin.ReleaseMode)
	}
	router := gin.Default()
	router.Use(corsMiddleware())

	h := handlers.NovoHandler(st)
	h.RegistrarRotas(router)

	router.GET("/", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{
			"servico": handlers.Servico,
			"versao":  handlers.Versao,
			"docs":    "GET /api/health",
		})
	})
	router.NoRoute(func(c *gin.Context) {
		c.JSON(http.StatusNotFound, gin.H{
			"erro": "Rota não encontrada: " + c.Request.Method + " " + c.Request.URL.Path,
		})
	})

	log.Printf("API de meditação e biofeedback ouvindo em http://localhost:%s", porta)
	if err := router.Run(":" + porta); err != nil {
		log.Fatalf("falha ao iniciar servidor: %v", err)
	}
}

func corsMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Header("Access-Control-Allow-Origin", "*")
		c.Header("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS")
		c.Header("Access-Control-Allow-Headers", "Content-Type, Authorization")
		if c.Request.Method == http.MethodOptions {
			c.AbortWithStatus(http.StatusNoContent)
			return
		}
		c.Next()
	}
}
