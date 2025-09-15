FROM golang:1.24-alpine AS build
WORKDIR /app

# Copy go mod files
COPY go.mod ./
COPY go.su[m] ./

# Download dependencies (skip if no network)
RUN go mod download || true

# Copy goose binary
COPY goose /usr/local/bin/goose

# Copy source code
COPY . ./

# Build the application
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o binary .

FROM alpine:3.18
WORKDIR /app

# Set timezone
ENV TZ=America/Santiago

# Copy binary and goose from build stage
COPY --from=build /app/binary .
COPY --from=build /usr/local/bin/goose /usr/local/bin/goose

# Copy migrations
COPY pkg/db/migrations ./pkg/db/migrations

# Copy entrypoint script
COPY docker-entrypoint.sh .
RUN chmod +x docker-entrypoint.sh

EXPOSE 8080

CMD [ "./docker-entrypoint.sh" ]
