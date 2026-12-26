// Package store implementa a persistência em JSON local das sessões de meditação.
package store

import (
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"math"
	crand "crypto/rand"
	mrand "math/rand"
	"os"
	"path/filepath"
	"sort"
	"sync"
	"time"

	"projeto-28-app-meditacao-biofeedback/models"
)

type arquivoDados struct {
	Sessoes []models.Sessao `json:"sessoes"`
}

// MemoriaStore mantém as sessões em memória e persiste cada alteração em JSON.
type MemoriaStore struct {
	mu      sync.RWMutex
	arquivo string
	sessoes []models.Sessao
}

// NovoStore carrega o arquivo JSON ou cria um seed inicial quando o arquivo não existe.
func NovoStore(arquivo string) (*MemoriaStore, error) {
	if arquivo == "" {
		return nil, errors.New("caminho do arquivo de dados não pode ser vazio")
	}
	s := &MemoriaStore{arquivo: arquivo, sessoes: make([]models.Sessao, 0)}
	if err := s.carregar(); err != nil {
		return nil, err
	}
	return s, nil
}

func (s *MemoriaStore) carregar() error {
	conteudo, err := os.ReadFile(s.arquivo)
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			s.sessoes = sessoesSeed(time.Now().UTC())
			return s.salvarLocked()
		}
		return fmt.Errorf("ler arquivo de dados: %w", err)
	}
	var arquivo arquivoDados
	if err := json.Unmarshal(conteudo, &arquivo); err != nil {
		return fmt.Errorf("interpretar arquivo de dados %q: %w", s.arquivo, err)
	}
	if arquivo.Sessoes == nil {
		s.sessoes = make([]models.Sessao, 0)
	} else {
		s.sessoes = arquivo.Sessoes
	}
	return nil
}

// salvarLocked grava o arquivo de forma atômica. O chamador deve manter s.mu.
func (s *MemoriaStore) salvarLocked() error {
	dir := filepath.Dir(s.arquivo)
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return fmt.Errorf("criar diretório de dados: %w", err)
	}
	dados, err := json.MarshalIndent(arquivoDados{Sessoes: s.sessoes}, "", "  ")
	if err != nil {
		return fmt.Errorf("serializar dados: %w", err)
	}
	tmp := s.arquivo + ".tmp"
	if err := os.WriteFile(tmp, dados, 0o600); err != nil {
		return fmt.Errorf("gravar arquivo temporário: %w", err)
	}
	if err := os.Rename(tmp, s.arquivo); err != nil {
		_ = os.Remove(tmp)
		return fmt.Errorf("substituir arquivo de dados: %w", err)
	}
	return nil
}

// Listar retorna as sessões da mais recente para a mais antiga.
func (s *MemoriaStore) Listar() []models.Sessao {
	s.mu.RLock()
	defer s.mu.RUnlock()

	itens := make([]models.Sessao, len(s.sessoes))
	copy(itens, s.sessoes)
	sort.SliceStable(itens, func(i, j int) bool {
		if itens[i].CriadaEm.Equal(itens[j].CriadaEm) {
			return itens[i].ID > itens[j].ID
		}
		return itens[i].CriadaEm.After(itens[j].CriadaEm)
	})
	return itens
}

// BuscarPorID localiza uma sessão pelo identificador.
func (s *MemoriaStore) BuscarPorID(id string) (models.Sessao, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()

	for _, sessao := range s.sessoes {
		if sessao.ID == id {
			return sessao, true
		}
	}
	return models.Sessao{}, false
}

// CriarSessao adiciona uma nova sessão e persiste em disco.
func (s *MemoriaStore) CriarSessao(duracaoMin int, frequenciaRespiratoria float64, bpm int, origem string, criadaEm time.Time) (models.Sessao, error) {
	sessao := models.Sessao{
		ID:                     novoID("ses_"),
		DuracaoMin:             duracaoMin,
		FrequenciaRespiratoria: arredondar(frequenciaRespiratoria),
		BPM:                    bpm,
		Origem:                 origem,
		CriadaEm:               criadaEm.UTC(),
	}

	s.mu.Lock()
	defer s.mu.Unlock()

	s.sessoes = append(s.sessoes, sessao)
	if err := s.salvarLocked(); err != nil {
		// Desfaz a inserção para manter memória e disco consistentes.
		s.sessoes = s.sessoes[:len(s.sessoes)-1]
		return models.Sessao{}, err
	}
	return sessao, nil
}

// SincronizarHealthKit simula a importação de dados do Apple HealthKit.
// Gera de 1 a 2 sessões por dia nos últimos "dias" dias e persiste o lote.
func (s *MemoriaStore) SincronizarHealthKit(dias int) ([]models.Sessao, error) {
	if dias < 1 {
		dias = 7
	}
	if dias > 30 {
		dias = 30
	}

	rng := mrand.New(mrand.NewSource(time.Now().UnixNano()))
	agora := time.Now().UTC()
	novas := make([]models.Sessao, 0, dias*2)

	for d := dias - 1; d >= 0; d-- {
		quantidade := 1 + rng.Intn(2)
		for j := 0; j < quantidade; j++ {
			novas = append(novas, models.Sessao{
				ID:                     novoID("ses_hk_"),
				DuracaoMin:             5 + rng.Intn(21),                       // 5 a 25 min
				FrequenciaRespiratoria: arredondar(5.5 + rng.Float64()*4.0),    // 5,5 a 9,5 rpm
				BPM:                    58 + rng.Intn(24),                      // 58 a 81 bpm
				Origem:                 "healthkit_mock",
				CriadaEm:               agora.AddDate(0, 0, -d).Add(-time.Duration(60+rng.Intn(600)) * time.Minute),
			})
		}
	}

	s.mu.Lock()
	defer s.mu.Unlock()

	anterior := len(s.sessoes)
	s.sessoes = append(s.sessoes, novas...)
	if err := s.salvarLocked(); err != nil {
		s.sessoes = s.sessoes[:anterior]
		return nil, err
	}
	return novas, nil
}

// Resumo calcula as métricas agregadas de todas as sessões.
func (s *MemoriaStore) Resumo() models.ResumoMetricas {
	s.mu.RLock()
	defer s.mu.RUnlock()

	resumo := models.ResumoMetricas{TotalSessoes: len(s.sessoes)}
	if len(s.sessoes) == 0 {
		return resumo
	}

	var somaDuracao, somaFR, somaBpm float64
	var ultima *models.Sessao
	primeiro := true

	for i := range s.sessoes {
		sessao := s.sessoes[i]
		somaDuracao += float64(sessao.DuracaoMin)
		somaFR += sessao.FrequenciaRespiratoria
		somaBpm += float64(sessao.BPM)

		if primeiro {
			resumo.BpmMin, resumo.BpmMax = sessao.BPM, sessao.BPM
			resumo.FrequenciaRespiratoriaMin, resumo.FrequenciaRespiratoriaMax = sessao.FrequenciaRespiratoria, sessao.FrequenciaRespiratoria
			primeiro = false
		} else {
			if sessao.BPM < resumo.BpmMin {
				resumo.BpmMin = sessao.BPM
			}
			if sessao.BPM > resumo.BpmMax {
				resumo.BpmMax = sessao.BPM
			}
			if sessao.FrequenciaRespiratoria < resumo.FrequenciaRespiratoriaMin {
				resumo.FrequenciaRespiratoriaMin = sessao.FrequenciaRespiratoria
			}
			if sessao.FrequenciaRespiratoria > resumo.FrequenciaRespiratoriaMax {
				resumo.FrequenciaRespiratoriaMax = sessao.FrequenciaRespiratoria
			}
		}

		if ultima == nil || sessao.CriadaEm.After(ultima.CriadaEm) {
			copia := sessao
			ultima = &copia
		}
	}

	total := float64(len(s.sessoes))
	resumo.DuracaoTotalMin = int(somaDuracao)
	resumo.DuracaoMediaMin = arredondar(somaDuracao / total)
	resumo.MediaFrequenciaRespiratoria = arredondar(somaFR / total)
	resumo.MediaBpm = arredondar(somaBpm / total)
	resumo.UltimaSessao = ultima
	return resumo
}

func sessoesSeed(agora time.Time) []models.Sessao {
	base := []struct {
		duracao int
		fr      float64
		bpm     int
	}{
		{15, 7.5, 72},
		{10, 8.0, 70},
		{20, 6.5, 66},
		{12, 7.2, 68},
		{18, 6.8, 65},
		{25, 6.0, 64},
	}

	sessoes := make([]models.Sessao, 0, len(base))
	for i, item := range base {
		diasAtras := len(base) - i
		sessoes = append(sessoes, models.Sessao{
			ID:                     fmt.Sprintf("ses_seed_%02d", i+1),
			DuracaoMin:             item.duracao,
			FrequenciaRespiratoria: item.fr,
			BPM:                    item.bpm,
			Origem:                 "seed",
			CriadaEm:               agora.AddDate(0, 0, -diasAtras).Add(-2 * time.Hour).Truncate(time.Second),
		})
	}
	return sessoes
}

func novoID(prefixo string) string {
	buf := make([]byte, 6)
	if _, err := crand.Read(buf); err != nil {
		return fmt.Sprintf("%s%d", prefixo, time.Now().UnixNano())
	}
	return prefixo + hex.EncodeToString(buf)
}

func arredondar(valor float64) float64 {
	return math.Round(valor*100) / 100
}
