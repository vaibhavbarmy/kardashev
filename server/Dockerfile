# syntax=docker/dockerfile:1
FROM rust:bookworm AS build
WORKDIR /src
COPY server/Cargo.toml server/Cargo.lock* ./server/
COPY server/kardashev-config ./server/kardashev-config
COPY server/kardashev-server ./server/kardashev-server
COPY config ./config
WORKDIR /src/server
RUN cargo build --release -p kardashev-server

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /src/server/target/release/kardashev-server /app/kardashev-server
COPY --from=build /src/config /app/config
COPY server/static /app/static
ENV KARDASHEV_CONFIG=/app/config
ENV KARDASHEV_STATIC=/app/static
ENV PORT=8080
EXPOSE 8080
CMD ["/app/kardashev-server"]
