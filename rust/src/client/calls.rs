//! Calls (spec 07): requests to the server, call state and handing out the call key over Olm. Sound
//! and video go through LiveKit in the interface; the core gives the token, knows who is in the
//! call and delivers the keys.

use koksha_proto::ErrorCode;
use koksha_proto::call::{
    CallKeyContent, CallResponse, CallState, DeclineCallRequest, JoinCallResponse, MuteCallRequest,
    StreamLoad,
};
use koksha_proto::encoding::{b64_decode, b64_encode};

use super::{CallInfo, CallKey, CallMemberInfo, Client, ClientUpdate, JoinedCall, UpdateKind};
use crate::error::CoreResult;
use crate::net::Method;

const NO_BODY: Option<&()> = None;

impl Client {
    fn call_info(&self, c: &CallState) -> CallInfo {
        let my_device = self.inner.crypto.device_id().to_owned();
        CallInfo {
            call_id: c.call_id.clone(),
            room_id: c.room_id.clone(),
            started_by: c.started_by.clone(),
            started_at: c.started_at,
            members: c
                .members
                .iter()
                .map(|m| CallMemberInfo {
                    name: self.display_name(&m.user),
                    me: m.user == self.inner.me && m.device_id == my_device,
                    user: m.user.clone(),
                    device_id: m.device_id.clone(),
                    joined_at: m.joined_at,
                    muted: m.muted,
                })
                .collect(),
        }
    }

    /// Remember the call state and tell the interface.
    pub(super) fn set_call(&self, room_id: &str, call: Option<CallState>) {
        let info = call.as_ref().map(|c| self.call_info(c));
        {
            let mut calls = self.inner.calls.lock().unwrap_or_else(|e| e.into_inner());
            match call {
                Some(c) => {
                    calls.insert(room_id.to_owned(), c);
                }
                None => {
                    calls.remove(room_id);
                }
            }
        }
        self.emit(ClientUpdate {
            room_id: Some(room_id.to_owned()),
            call: info,
            ..ClientUpdate::of(UpdateKind::Call)
        });
    }

    fn cached_call(&self, room_id: &str) -> Option<CallState> {
        self.inner
            .calls
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .get(room_id)
            .cloned()
    }

    /// The current call in a room (asks the server).
    pub async fn call(&self, room_id: &str) -> CoreResult<Option<CallInfo>> {
        let r: CallResponse = self.inner.api.get(&["rooms", room_id, "call"], &[]).await?;
        Ok(r.call.as_ref().map(|c| self.call_info(c)))
    }

    /// All calls the client knows about (for incoming calls at startup).
    pub fn known_calls(&self) -> Vec<CallInfo> {
        let calls: Vec<CallState> = self
            .inner
            .calls
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .values()
            .cloned()
            .collect();
        calls.iter().map(|c| self.call_info(c)).collect()
    }

    /// Compare known calls with the server: after a server restart the stream may have "call
    /// started" without "ended".
    pub(super) async fn refresh_calls(&self) -> CoreResult<()> {
        let rooms: Vec<String> = self
            .inner
            .calls
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .keys()
            .cloned()
            .collect();
        for room_id in rooms {
            let r: CallResponse = self
                .inner
                .api
                .get(&["rooms", &room_id, "call"], &[])
                .await?;
            if r.call.as_ref() != self.cached_call(&room_id).as_ref() {
                self.set_call(&room_id, r.call);
            }
        }
        Ok(())
    }

    /// Join a call (or start it).
    pub async fn join_call(&self, room_id: &str) -> CoreResult<JoinedCall> {
        let r: JoinCallResponse = self
            .inner
            .api
            .send(
                Method::POST,
                &["rooms", room_id, "call", "join"],
                &serde_json::json!({}),
            )
            .await?;
        self.set_call(room_id, Some(r.call.clone()));
        Ok(JoinedCall {
            call: self.call_info(&r.call),
            url: r.livekit.url,
            livekit_room: r.livekit.room,
            token: r.livekit.token,
            identity: format!("{}|{}", self.inner.me, self.inner.crypto.device_id()),
        })
    }

    /// Leave the call.
    pub async fn leave_call(&self, room_id: &str) -> CoreResult<()> {
        let r: CallResponse = self
            .inner
            .api
            .send(
                Method::POST,
                &["rooms", room_id, "call", "leave"],
                &serde_json::json!({}),
            )
            .await?;
        self.set_call(room_id, r.call);
        Ok(())
    }

    /// Do not answer.
    pub async fn decline_call(&self, room_id: &str, call_id: &str) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::POST,
                &["rooms", room_id, "call", "decline"],
                Some(&DeclineCallRequest {
                    call_id: call_id.to_owned(),
                }),
            )
            .await
    }

    /// Turn a participant's microphone off for everyone or back on (admin).
    pub async fn mute_in_call(&self, room_id: &str, user: &str, on: bool) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::POST,
                &["rooms", room_id, "call", "mute"],
                Some(&MuteCallRequest {
                    user: user.to_owned(),
                    on,
                }),
            )
            .await
    }

    /// How much (kbit/s) the own stream may take of the channel of the call server when it wants
    /// `kbps`; `None`: as much as it wants. A server that does not know the question sets no limit.
    pub async fn call_stream(&self, room_id: &str, kbps: u32) -> CoreResult<Option<u32>> {
        let r: CoreResult<StreamLoad> = self
            .inner
            .api
            .send(
                Method::POST,
                &["rooms", room_id, "call", "stream"],
                &StreamLoad { kbps: Some(kbps) },
            )
            .await;
        match r {
            Ok(load) => Ok(load.kbps),
            Err(e) if e.api_code == Some(ErrorCode::NotFound) => Ok(None),
            Err(e) => Err(e),
        }
    }

    /// "Still in the call", every 30 s while the device is in it.
    pub async fn ping_call(&self, room_id: &str) -> CoreResult<()> {
        self.inner
            .api
            .call(Method::POST, &["rooms", room_id, "call", "ping"], NO_BODY)
            .await
            .ok();
        self.compare_call(room_id).await
    }

    /// If news of the call was lost, this device does not know who is in it and gives them no key.
    /// The answer may be older than news that has just come, so it is asked twice.
    async fn compare_call(&self, room_id: &str) -> CoreResult<()> {
        let known = self.cached_call(room_id);
        let ask = || async {
            let r: CoreResult<CallResponse> =
                self.inner.api.get(&["rooms", room_id, "call"], &[]).await;
            r.map(|r| r.call)
        };
        let now = ask().await?;
        if now == known {
            return Ok(());
        }
        tokio::time::sleep(std::time::Duration::from_secs(1)).await;
        if self.cached_call(room_id) == known && ask().await? == now {
            self.set_call(room_id, now);
        }
        Ok(())
    }

    /// Send the call key to devices in the call (except the own one). `to`: only these devices
    /// (`address|device`); empty means all.
    pub async fn send_call_key(
        &self,
        room_id: &str,
        call_id: &str,
        key: Vec<u8>,
        index: u8,
        to: Vec<String>,
    ) -> CoreResult<()> {
        // LiveKit tells about a participant before the event stream does: then ask the server.
        let covers = |c: &CallState| {
            to.iter().all(|t| {
                c.members
                    .iter()
                    .any(|m| *t == format!("{}|{}", m.user, m.device_id))
            })
        };
        let call = match self.cached_call(room_id) {
            Some(c) if c.call_id == call_id && covers(&c) => c,
            _ => {
                let r: CallResponse = self.inner.api.get(&["rooms", room_id, "call"], &[]).await?;
                // The call has ended: nobody to send the key to.
                let Some(c) = r.call.filter(|c| c.call_id == call_id) else {
                    return Ok(());
                };
                c
            }
        };
        let my_device = self.inner.crypto.device_id();
        let targets: Vec<(String, String)> = call
            .members
            .iter()
            .filter(|m| !(m.user == self.inner.me && m.device_id == my_device))
            .filter(|m| to.is_empty() || to.contains(&format!("{}|{}", m.user, m.device_id)))
            .map(|m| (m.user.clone(), m.device_id.clone()))
            .collect();
        if targets.is_empty() {
            return Ok(());
        }
        let content = CallKeyContent {
            room_id: room_id.to_owned(),
            call_id: call_id.to_owned(),
            key: b64_encode(&key),
            index,
        };
        self.inner.crypto.send_call_key(&targets, &content).await
    }

    /// A call key arrived: accepted only from a device that is in this call.
    pub(super) async fn accept_call_key(
        &self,
        sender: String,
        sender_device: String,
        key: CallKeyContent,
    ) -> CoreResult<()> {
        let in_call = |c: &CallState| {
            c.call_id == key.call_id
                && c.members
                    .iter()
                    .any(|m| m.user == sender && m.device_id == sender_device)
        };
        let known = match self.cached_call(&key.room_id) {
            Some(c) if in_call(&c) => true,
            _ => {
                let r: CallResponse = self
                    .inner
                    .api
                    .get(&["rooms", &key.room_id, "call"], &[])
                    .await?;
                r.call.as_ref().is_some_and(in_call)
            }
        };
        let Ok(bytes) = b64_decode(&key.key) else {
            return Ok(());
        };
        if !known || bytes.len() != 32 || key.index > 15 {
            return Ok(());
        }
        self.emit(ClientUpdate {
            room_id: Some(key.room_id.clone()),
            call_key: Some(CallKey {
                room_id: key.room_id,
                call_id: key.call_id,
                key: bytes,
                index: key.index,
                sender,
                sender_device,
            }),
            ..ClientUpdate::of(UpdateKind::CallKey)
        });
        Ok(())
    }
}
