//! Kardashev authority. Fly terminates TLS; rustls is optional for local wss.

mod protocol;
mod rooms;

use std::net::SocketAddr;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::Duration;

use anyhow::{Context, Result};
use axum::extract::ws::{Message, WebSocket, WebSocketUpgrade};
use axum::extract::State;
use axum::response::{Html, IntoResponse};
use axum::routing::get;
use axum::Router;
use kardashev_config::AppConfig;
use tokio::net::TcpListener;
use tower_http::cors::CorsLayer;
use tower_http::services::ServeDir;
use tower_http::trace::TraceLayer;
use tracing::{info, warn};

use crate::protocol::{ClientMsg, ServerMsg};
use crate::rooms::Hub;

#[derive(Clone)]
struct AppState {
    hub: Arc<Hub>,
    config: Arc<AppConfig>,
}

#[tokio::main]
async fn main() -> Result<()> {
    let _ = rustls::crypto::ring::default_provider().install_default();
    tracing_subscriber::fmt()
        .with_env_filter(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| tracing_subscriber::EnvFilter::new("info")),
        )
        .init();

    let config_dir = config_dir_from_env()?;
    let config = Arc::new(AppConfig::load(&config_dir).context("load config")?);
    let hub = Arc::new(Hub::new(Arc::clone(&config)));
    let state = AppState {
        hub: Arc::clone(&hub),
        config: Arc::clone(&config),
    };

    let tick = Duration::from_millis(1000 / u64::from(config.tick_hz().max(1)));
    tokio::spawn(async move {
        let mut interval = tokio::time::interval(tick);
        loop {
            interval.tick().await;
            hub.tick();
        }
    });

    let static_dir = std::env::var("KARDASHEV_STATIC")
        .map(PathBuf::from)
        .unwrap_or_else(|_| {
            let local = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../static");
            if local.is_dir() {
                local
            } else {
                PathBuf::from("static")
            }
        });
    let mut app = Router::new()
        .route("/healthz", get(healthz))
        .route("/ws", get(ws_upgrade))
        .route("/", get(landing))
        .with_state(state)
        .layer(CorsLayer::permissive())
        .layer(TraceLayer::new_for_http());
    if static_dir.is_dir() {
        app = app.fallback_service(ServeDir::new(static_dir));
    }

    let port: u16 = std::env::var("PORT")
        .ok()
        .and_then(|p| p.parse().ok())
        .unwrap_or(8080);
    let addr = SocketAddr::from(([0, 0, 0, 0], port));
    info!(%addr, tick_hz = config.tick_hz(), "kardashev authority listening");
    let listener = TcpListener::bind(addr).await.context("bind")?;
    axum::serve(listener, app)
        .with_graceful_shutdown(shutdown_signal())
        .await
        .context("serve")?;
    Ok(())
}

fn config_dir_from_env() -> Result<PathBuf> {
    if let Ok(path) = std::env::var("KARDASHEV_CONFIG") {
        return Ok(PathBuf::from(path));
    }
    let here = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    let repo = here.join("../../config");
    if repo.is_dir() {
        return Ok(repo);
    }
    let docker = PathBuf::from("/app/config");
    if docker.is_dir() {
        return Ok(docker);
    }
    anyhow::bail!("set KARDASHEV_CONFIG to the config/ directory")
}

async fn healthz(State(state): State<AppState>) -> impl IntoResponse {
    format!(
        "ok tick={} protocol={}",
        state.config.tick_hz(),
        state.config.protocol_version()
    )
}

async fn landing() -> Html<&'static str> {
    Html(include_str!("../../static/index.html"))
}

async fn ws_upgrade(ws: WebSocketUpgrade, State(state): State<AppState>) -> impl IntoResponse {
    ws.on_upgrade(move |socket| client_loop(socket, state))
}

async fn client_loop(mut socket: WebSocket, state: AppState) {
    let max = state.config.max_message_bytes();
    let mut joined: Option<String> = None;
    let welcome = ServerMsg::Welcome {
        protocol: state.config.protocol_version(),
        tick_hz: state.config.tick_hz(),
    };
    if send_msg(&mut socket, &welcome).await.is_err() {
        return;
    }
    while let Some(next) = socket.recv().await {
        let Ok(message) = next else {
            break;
        };
        match message {
            Message::Close(_) => break,
            Message::Ping(data) => {
                let _ = socket.send(Message::Pong(data)).await;
            }
            Message::Text(text) => {
                if text.len() > max {
                    let _ = send_msg(
                        &mut socket,
                        &ServerMsg::Error {
                            kid_safe: state.config.kid_safe_error(),
                        },
                    )
                    .await;
                    continue;
                }
                match serde_json::from_str::<ClientMsg>(&text) {
                    Ok(msg) => {
                        if let Err(err) = handle_client(&state, &mut socket, &mut joined, msg).await
                        {
                            warn!(error = %err, "client message failed");
                        }
                    }
                    Err(_) => {
                        let _ = send_msg(
                            &mut socket,
                            &ServerMsg::Error {
                                kid_safe: "That message could not be used. Try an emote.".into(),
                            },
                        )
                        .await;
                    }
                }
            }
            Message::Binary(_) => {
                let _ = send_msg(
                    &mut socket,
                    &ServerMsg::Error {
                        kid_safe: "Pictures are not used in rooms.".into(),
                    },
                )
                .await;
            }
            Message::Pong(_) => {}
        }
    }
    if let Some(code) = joined {
        state.hub.leave(&code);
    }
}

async fn handle_client(
    state: &AppState,
    socket: &mut WebSocket,
    joined: &mut Option<String>,
    msg: ClientMsg,
) -> Result<()> {
    match msg {
        ClientMsg::Hello { .. } => {
            send_msg(
                socket,
                &ServerMsg::Welcome {
                    protocol: state.config.protocol_version(),
                    tick_hz: state.config.tick_hz(),
                },
            )
            .await?;
        }
        ClientMsg::CreateRoom { kind, scope, k } => {
            let code = state.hub.create_room(&kind, &scope, k)?;
            *joined = Some(code.clone());
            send_msg(socket, &ServerMsg::ShareCode { code }).await?;
            if let Some(snap) = state.hub.snapshot(joined.as_deref().unwrap_or_default()) {
                send_msg(socket, &snap).await?;
            }
        }
        ClientMsg::JoinRoom { code, scope, k } => {
            state.hub.join(&code, &scope, k)?;
            *joined = Some(code.clone());
            send_msg(socket, &ServerMsg::ShareCode { code }).await?;
        }
        ClientMsg::ScoreSubmit { entry, scope } => {
            state.hub.submit_score(&scope, entry);
            send_msg(socket, &state.hub.board(&scope)).await?;
        }
        ClientMsg::ShareCreate { scope, k, code } => {
            let out = state.hub.share(code.as_deref(), &scope, k);
            send_msg(socket, &ServerMsg::ShareCode { code: out }).await?;
        }
        ClientMsg::Emote { id } => {
            if !state.config.allowed_emotes().iter().any(|e| e == &id) {
                send_msg(
                    socket,
                    &ServerMsg::Error {
                        kid_safe: "That signal is not on the list.".into(),
                    },
                )
                .await?;
            }
        }
        ClientMsg::LedgerEvent { event, scope } => {
            if let Some(code) = joined.as_deref() {
                state.hub.apply_ledger(code, &scope, &event);
            }
        }
        ClientMsg::Chat { .. } => {
            send_msg(
                socket,
                &ServerMsg::Error {
                    kid_safe: "Kids do not type to each other here. Use an emote.".into(),
                },
            )
            .await?;
        }
    }
    Ok(())
}

async fn send_msg(socket: &mut WebSocket, msg: &ServerMsg) -> Result<()> {
    let text = serde_json::to_string(msg)?;
    socket.send(Message::Text(text.into())).await?;
    Ok(())
}

async fn shutdown_signal() {
    let _ = tokio::signal::ctrl_c().await;
}

#[cfg(test)]
#[allow(clippy::expect_used, clippy::unwrap_used)]
mod tests {
    use crate::protocol::ClientMsg;
    use kardashev_config::topic_scope;

    #[test]
    fn chat_variant_exists_so_server_can_refuse_it() {
        let msg = serde_json::from_str::<ClientMsg>(r#"{"t":"chat","text":"hi"}"#).unwrap();
        assert!(matches!(msg, ClientMsg::Chat { .. }));
        let scope = topic_scope("goodie", &[]);
        assert!(scope.starts_with("goodie"));
    }
}
