use axum::extract::State;
use axum::response::IntoResponse;
use axum::Json;

use crate::types::app_state::AppState;

pub async fn handler(State(app_state): State<AppState>) -> impl IntoResponse {
    let config = app_state
        .use_cases
        .get_config
        .execute(app_state.clock.as_ref(), app_state.business_week);

    Json(config).into_response()
}
