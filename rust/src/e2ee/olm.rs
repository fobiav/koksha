//! Olm: encrypted messages between devices (`to-device`).

use std::collections::BTreeMap;

use koksha_proto::encoding::{b64_decode, b64_encode};
use koksha_proto::keys::{KeysClaimRequest, KeysClaimResponse, ToDeviceRequest};
use serde_json::{Value, json};
use vodozemac::olm::{OlmMessage, Session, SessionConfig, SessionPickle};

use super::{Machine, OLM, crypto_err, curve_from_str};
use crate::crypto::random_id;
use crate::error::CoreResult;
use crate::net::Method;
use crate::store::DeviceRow;

impl Machine {
    fn load_session(&self, pickle: &str) -> CoreResult<Session> {
        Ok(Session::from_pickle(
            SessionPickle::from_encrypted(pickle, self.store.pickle_key()).map_err(crypto_err)?,
        ))
    }

    fn save_session(&self, s: &Session, their_curve: &str) -> CoreResult<()> {
        self.store.save_olm_session(
            &s.session_id(),
            their_curve,
            &s.pickle().encrypt(self.store.pickle_key()),
        )
    }

    /// Opens sessions with devices that do not have them yet (takes their one-time keys).
    async fn ensure_sessions(&self, targets: &[DeviceRow]) -> CoreResult<()> {
        let mut need: BTreeMap<String, Vec<String>> = BTreeMap::new();
        for d in targets {
            if self.store.olm_sessions(&d.curve25519)?.is_empty() {
                need.entry(d.user.clone())
                    .or_default()
                    .push(d.device_id.clone());
            }
        }
        if need.is_empty() {
            return Ok(());
        }
        let claimed: KeysClaimResponse = self
            .api
            .send(
                Method::POST,
                &["keys", "claim"],
                &KeysClaimRequest { devices: need },
            )
            .await?;
        for d in targets {
            let Some(otk) = claimed.keys.get(&d.user).and_then(|m| m.get(&d.device_id)) else {
                continue;
            };
            let session = self.account().create_outbound_session(
                SessionConfig::version_1(),
                curve_from_str(&d.curve25519)?,
                curve_from_str(&otk.key)?,
            );
            match session {
                Ok(s) => self.save_session(&s, &d.curve25519)?,
                Err(_) => continue,
            }
        }
        Ok(())
    }

    /// Encrypts `{type, content}` for each device and sends it. Returns `address|device` of those
    /// it went to.
    pub(super) async fn send_olm(
        &self,
        targets: &[DeviceRow],
        kind: &str,
        payload: &Value,
    ) -> CoreResult<Vec<String>> {
        self.ensure_sessions(targets).await?;
        let (my_curve, my_ed) = (self.curve_key(), self.ed_key());
        let mut messages: BTreeMap<String, BTreeMap<String, Value>> = BTreeMap::new();
        let mut delivered = Vec::new();
        for d in targets {
            let Some((_, pickle)) = self.store.olm_sessions(&d.curve25519)?.into_iter().next()
            else {
                continue;
            };
            let mut s = self.load_session(&pickle)?;
            let plaintext = json!({
                "type": kind,
                "content": payload,
                "sender": self.me.user,
                "sender_device": self.me.device_id,
                "recipient": d.user,
                "recipient_keys": { "ed25519": d.ed25519 },
                "keys": { "ed25519": my_ed },
            });
            let msg = s.encrypt(plaintext.to_string()).map_err(crypto_err)?;
            self.save_session(&s, &d.curve25519)?;
            let (t, body) = msg.to_parts();
            messages.entry(d.user.clone()).or_default().insert(
                d.device_id.clone(),
                json!({
                    "algorithm": OLM,
                    "sender_key": my_curve,
                    "ciphertext": { d.curve25519.clone(): { "type": t, "body": b64_encode(&body) } },
                }),
            );
            delivered.push(format!("{}|{}", d.user, d.device_id));
        }
        if !messages.is_empty() {
            self.api
                .call(
                    Method::PUT,
                    &["to-device", &random_id()],
                    Some(&ToDeviceRequest { messages }),
                )
                .await?;
        }
        Ok(delivered)
    }

    /// Decrypts `to_device`. Returns (type, content).
    pub(super) async fn decrypt_olm(
        &self,
        sender: &str,
        sender_device: &str,
        content: &Value,
    ) -> CoreResult<(String, Value)> {
        if content.get("algorithm").and_then(Value::as_str) != Some(OLM) {
            return Err(crypto_err("to_device: unknown algorithm"));
        }
        let sender_key = content
            .get("sender_key")
            .and_then(Value::as_str)
            .ok_or_else(|| crypto_err("to_device: no sender_key"))?;
        let my_curve = self.curve_key();
        let part = content
            .get("ciphertext")
            .and_then(|c| c.get(&my_curve))
            .ok_or_else(|| crypto_err("to_device: not for this device"))?;
        let t = part.get("type").and_then(Value::as_u64).unwrap_or(u64::MAX);
        let body = b64_decode(part.get("body").and_then(Value::as_str).unwrap_or_default())
            .map_err(crypto_err)?;
        let msg = OlmMessage::from_parts(usize::try_from(t).unwrap_or(usize::MAX), &body)
            .map_err(crypto_err)?;

        // The sender's key must belong to their device from the signed profile.
        let device = match self.store.device_by_curve(sender, sender_key)? {
            Some(d) => d,
            None => {
                let missed = self.refresh_devices(&[sender.to_owned()]).await?;
                self.store
                    .device_by_curve(sender, sender_key)?
                    .ok_or_else(|| {
                        missed.unwrap_or_else(|| crypto_err("to_device: unknown sender device"))
                    })?
            }
        };
        if device.device_id != sender_device {
            return Err(crypto_err("to_device: the device does not match the key"));
        }

        let plain = self.olm_plaintext(sender_key, &msg)?;
        let inner: Value = serde_json::from_slice(&plain).map_err(crypto_err)?;
        let s = |k: &str| inner.get(k).and_then(Value::as_str).unwrap_or_default();
        let nested = |a: &str, b: &str| {
            inner
                .get(a)
                .and_then(|v| v.get(b))
                .and_then(Value::as_str)
                .unwrap_or_default()
        };
        if s("sender") != sender
            || s("sender_device") != sender_device
            || s("recipient") != self.me.user
            || nested("recipient_keys", "ed25519") != self.ed_key()
            || nested("keys", "ed25519") != device.ed25519
        {
            return Err(crypto_err(
                "to_device: the signatures inside the message do not match",
            ));
        }
        Ok((
            s("type").to_owned(),
            inner.get("content").cloned().unwrap_or(Value::Null),
        ))
    }

    fn olm_plaintext(&self, sender_key: &str, msg: &OlmMessage) -> CoreResult<Vec<u8>> {
        for (_, pickle) in self.store.olm_sessions(sender_key)? {
            let mut s = self.load_session(&pickle)?;
            if let Ok(p) = s.decrypt(msg) {
                self.save_session(&s, sender_key)?;
                return Ok(p);
            }
        }
        let OlmMessage::PreKey(pre) = msg else {
            return Err(crypto_err("to_device: no suitable session"));
        };
        let mut a = self.account();
        let r = a
            .create_inbound_session(SessionConfig::version_1(), curve_from_str(sender_key)?, pre)
            .map_err(crypto_err)?;
        self.save_account(&a)?;
        drop(a);
        self.save_session(&r.session, sender_key)?;
        Ok(r.plaintext)
    }
}
