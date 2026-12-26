FROM golang:1.23-alpine AS build

WORKDIR /src

# O go.sum não é versionado neste ambiente (Go não instalado localmente):
# "go mod tidy" o gera a partir do go.mod durante o build da imagem.
COPY go.mod ./
COPY . .
RUN go mod tidy && CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/servidor .

FROM alpine:3.20

RUN apk add --no-cache ca-certificates wget \
    && adduser -D -H -u 10001 appuser

WORKDIR /app

COPY --from=build /out/servidor /app/servidor
RUN mkdir -p /app/data && chown -R appuser:appuser /app

USER appuser

ENV PORT=8080 \
    GIN_MODE=release \
    DATA_FILE=/app/data/sessoes.json

EXPOSE 8080
VOLUME ["/app/data"]

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -qO- http://127.0.0.1:8080/api/health > /dev/null || exit 1

ENTRYPOINT ["/app/servidor"]
