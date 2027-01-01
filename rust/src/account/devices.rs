//! Devices where the account is open: the list and logging out on them (spec 03 §3.1).

use koksha_proto::ErrorCode;
use koksha_proto::auth::SessionsResponse;

use super::flows::{endpoint, update_profile};
use super::types::{DeviceSession, Session};
use crate::error::CoreResult;
use crate::net::{Http, Method};

async fn sessions(session: &Session) -> CoreResult<SessionsResponse> {
    Http::shared()
        .get_json(
            endpoint(&session.api_url, "auth/sessions")?,
            Some(&session.token),
        )
        .await
}

/// This device first, the others by when they were last seen.
pub async fn devices(session: &Session) -> CoreResult<Vec<DeviceSession>> {
    let mut list: Vec<DeviceSession> = sessions(session)
        .await?
        .sessions
        .into_iter()
        .map(|s| DeviceSession {
            id: s.id,
            name: s.device_name,
            last_seen: s.last_seen_at,
            current: s.current,
        })
        .collect();
    list.sort_by_key(|d| (!d.current, -d.last_seen));
    Ok(list)
}

/// Ids of the other devices, to take them out of the profile.
pub(crate) async fn other_device_ids(session: &Session) -> CoreResult<Vec<String>> {
    Ok(sessions(session)
        .await?
        .sessions
        .into_iter()
        .filter(|s| !s.current)
        .map(|s| s.device_id)
        .collect())
}

/// Take devices out of the profile: messages are not encrypted for them any more.
pub(crate) async fn forget_devices(session: &Session, device_ids: &[String]) -> CoreResult<()> {
    if device_ids.is_empty() {
        return Ok(());
    }
    update_profile(session, |p| {
        p.devices.retain(|d| !device_ids.contains(&d.device_id));
    })
    .await?;
    Ok(())
}

/// Log out on other devices. They notice it within a minute.
pub async fn end_devices(session: &Session, ids: &[String]) -> CoreResult<()> {
    let gone: Vec<_> = sessions(session)
        .await?
        .sessions
        .into_iter()
        .filter(|s| !s.current && ids.contains(&s.id))
        .collect();
    let device_ids: Vec<String> = gone.iter().map(|s| s.device_id.clone()).collect();
    forget_devices(session, &device_ids).await?;
    for s in gone {
        let url = endpoint(&session.api_url, &format!("auth/sessions/{}", s.id))?;
        let ended = Http::shared()
            .call(Method::DELETE, url, Some(&session.token), None::<&()>)
            .await;
        match ended {
            Err(e) if e.api_code != Some(ErrorCode::NotFound) => return Err(e),
            _ => {}
        }
    }
    Ok(())
}
