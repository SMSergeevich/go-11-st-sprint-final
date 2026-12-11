# ---------- Этап сборки ----------
FROM golang:1.26-alpine AS builder

WORKDIR /app

# Сначала копируем только файлы зависимостей — это кэширует слой с go mod download
COPY go.mod go.sum ./
RUN go mod download

# Копируем весь исходный код
COPY . .

# Собираем статический бинарник
# CGO_ENABLED=0 — чтобы бинарник не зависел от glibc и работал в scratch/alpine
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build \
    -ldflags="-s -w" \
    -o /app/server ./...

# ---------- Финальный этап ----------
FROM alpine:3.20

# Для HTTPS-запросов и работы с временными зонами
RUN apk add --no-cache ca-certificates tzdata

WORKDIR /app

COPY --from=builder /app/server /app/server

COPY --from=builder /app/tracker.db /app/tracker.db

# Порт, который слушает приложение (замените, если у вас другой)
EXPOSE 8080

# Запуск
CMD ["/app/server"]