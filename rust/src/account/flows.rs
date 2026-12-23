//! Sign-up, login and logout by the scheme of spec 01 §1.4: the password never goes to the server.

use koksha_proto::account::MeResponse;
use koksha_proto::auth::{
    AuthResponse, KdfParams, LoginRequest, LoginResponse, NewDevice, PreloginRequest,
    PreloginResponse, RegisterRequest,
};
use koksha_proto::discovery::RegistrationMode;
use koksha_proto::encoding::{b64_decode, b64_encode};
use koksha_proto::migration::RestoreProof;
use koksha_proto::user::{
    ProfileDevice, SignedProfile, is_birthday, normalize_username, split_address,
};
use url::Url;

use super::discovery::resolve_server;
use super::types::{LoginInput, MyProfile, RegisterInput, Session};
use crate::crypto::{
    SecretKey, derive_password_keys, new_device_id, open_identity, random_bytes, seal_identity,
};
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::{Http, Method};

pub(super) fn endpoint(api: &str, path: &str) -> CoreResult<Url> {
    Url::parse(api)
        .and_then(|u| u.join(&format!("api/v0/{path}")))
        .map_err(|e| CoreError::new(CoreErrorKind::InvalidUrl, e.to_string()))
}

pub(super) fn username(input: &str) -> CoreResult<String> {
    normalize_username(input)
        .ok_or_else(|| CoreError::new(CoreErrorKind::InvalidAddress, input.to_owned()))
}

pub(super) fn now_ms() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| i64::try_from(d.as_millis()).unwrap_or(i64::MAX))
        .unwrap_or(0)
}

pub(super) fn device_name(name: &str) -> String {
    let n: String = name.trim().chars().take(64).collect();
    if n.is_empty() { "Koksha".into() } else { n }
}

pub(super) fn crypto_err(e: impl std::fmt::Display) -> CoreError {
    CoreError::new(CoreErrorKind::Crypto, e.to_string())
}

/// Sign-up: keys are created here, only public keys, `auth_secret` and an encrypted copy of the
/// identity key go to the server. A new account can be found by name at once; this is turned off in
/// the profile. If turning it on fails, sign-up still succeeds.
pub async fn register(input: RegisterInput) -> CoreResult<Session> {
    let session = register_with(input, None, None).await?;
    let _ = set_discoverable(&session, true).await;
    Ok(session)
}

/// Sign-up with an existing identity key (moving) and optionally restoring from a mirror (spec 09
/// §9.3): closed sign-up is no obstacle then.
pub(super) async fn register_with(
    input: RegisterInput,
    identity: Option<SecretKey>,
    restore: Option<RestoreProof>,
) -> CoreResult<Session> {
    let server = input.server;
    if server.registration == RegistrationMode::Closed && restore.is_none() {
        return Err(CoreError::new(
            CoreErrorKind::RegistrationClosed,
            server.domain,
        ));
    }
    let name = username(&input.username)?;
    let address = format!("{name}@{}", server.domain);
    let salt = random_bytes::<16>();
    let kdf = KdfParams::default();
    let keys = derive_password_keys(&input.password, &salt, &kdf)?;
    let identity = identity.unwrap_or_else(SecretKey::generate);
    let device = SecretKey::generate();
    let device_id = new_device_id();
    let device_name = device_name(&input.device_name);

    let profile = SignedProfile {
        user: address.clone(),
        identity_key: identity.public(),
        display_name: name.clone(),
        avatar: None,
        birthday: None,
        color: None,
        hide_common: false,
        devices: vec![ProfileDevice {
            device_id: device_id.clone(),
            signing_key: device.public(),
            name: device_name.clone(),
        }],
        updated_at: now_ms(),
        signature: String::new(),
    }
    .sign(identity.signing())
    .map_err(crypto_err)?;

    let req = RegisterRequest {
        username: name.clone(),
        invite: input
            .invite
            .map(|s| s.trim().to_owned())
            .filter(|s| !s.is_empty()),
        salt: b64_encode(&salt),
        kdf,
        auth_secret: b64_encode(&keys.auth_secret),
        key_backup: seal_identity(&keys.backup_key, &identity.seed())?,
        profile,
        device: NewDevice {
            device_id: device_id.clone(),
            name: device_name,
        },
        restore,
    };
    let res: AuthResponse = Http::shared()
        .json(
            Method::POST,
            endpoint(&server.api_url, "auth/register")?,
            None,
            &req,
        )
        .await?;
    Ok(Session {
        address: res.user,
        display_name: name,
        api_url: server.api_url,
        token: res.token,
        device_id,
        identity_key: identity.to_b64(),
        device_key: device.to_b64(),
        backup_key: b64_encode(&keys.backup_key),
    })
}

/// Login on a new device: check the password, decrypt the identity key, add this device to the
/// profile and sign it again.
pub async fn login(input: LoginInput) -> CoreResult<Session> {
    let (name, domain) = match split_address(input.login.trim()) {
        Some((n, d)) => (n.to_owned(), d.to_owned()),
        None => (
            input.login.trim().to_owned(),
            input
                .server
                .clone()
                .ok_or_else(|| CoreError::new(CoreErrorKind::InvalidAddress, "no server"))?,
        ),
    };
    let name = username(&name)?;
    let server = resolve_server(&domain).await?;
    let http = Http::shared();

    let pre: PreloginResponse = http
        .json(
            Method::POST,
            endpoint(&server.api_url, "auth/prelogin")?,
            None,
            &PreloginRequest {
                username: name.clone(),
            },
        )
        .await?;
    let salt = b64_decode(&pre.salt).map_err(crypto_err)?;
    let keys = derive_password_keys(&input.password, &salt, &pre.kdf)?;
    let device = SecretKey::generate();
    let device_id = new_device_id();
    let device_name = device_name(&input.device_name);

    let res: LoginResponse = http
        .json(
            Method::POST,
            endpoint(&server.api_url, "auth/login")?,
            None,
            &LoginRequest {
                username: name,
                auth_secret: b64_encode(&keys.auth_secret),
                device: NewDevice {
                    device_id: device_id.clone(),
                    name: device_name.clone(),
                },
            },
        )
        .await?;
    let identity = SecretKey::from_seed(&open_identity(&keys.backup_key, &res.key_backup)?);
    finish_login(
        &server.api_url,
        res,
        identity,
        device,
        device_id,
        device_name,
        &keys.backup_key,
    )
    .await
}

/// After login (by password or phrase): check that the key copy matches the profile, add the device
/// to the profile and sign it again.
pub(super) async fn finish_login(
    api_url: &str,
    res: LoginResponse,
    identity: SecretKey,
    device: SecretKey,
    device_id: String,
    device_name: String,
    backup_key: &[u8; 32],
) -> CoreResult<Session> {
    res.profile.verify().map_err(crypto_err)?;
    if identity.public() != res.profile.identity_key {
        return Err(CoreError::new(
            CoreErrorKind::Crypto,
            "the key copy does not match the profile",
        ));
    }

    let mut profile = res.profile;
    profile.devices.retain(|d| d.device_id != device_id);
    profile.devices.push(ProfileDevice {
        device_id: device_id.clone(),
        signing_key: device.public(),
        name: device_name,
    });
    profile.updated_at = now_ms().max(profile.updated_at + 1);
    let profile = profile.sign(identity.signing()).map_err(crypto_err)?;
    Http::shared()
        .call(
            Method::PUT,
            endpoint(api_url, "me/profile")?,
            Some(&res.token),
            Some(&profile),
        )
        .await?;

    Ok(Session {
        address: res.user,
        display_name: profile.display_name,
        api_url: api_url.to_owned(),
        token: res.token,
        device_id,
        identity_key: identity.to_b64(),
        device_key: device.to_b64(),
        backup_key: b64_encode(backup_key),
    })
}

/// Logout: remove the device from the profile and end the session. If the session is already
/// invalid, logout still counts as successful.
pub async fn logout(session: &Session) -> CoreResult<()> {
    let http = Http::shared();
    let token = Some(session.token.as_str());
    let result = async {
        let me: MeResponse = http
            .get_json(endpoint(&session.api_url, "me")?, token)
            .await?;
        let identity = SecretKey::from_b64(&session.identity_key)?;
        let mut profile = me.profile;
        profile.devices.retain(|d| d.device_id != session.device_id);
        profile.updated_at = now_ms().max(profile.updated_at + 1);
        let profile = profile.sign(identity.signing()).map_err(crypto_err)?;
        http.call(
            Method::PUT,
            endpoint(&session.api_url, "me/profile")?,
            token,
            Some(&profile),
        )
        .await?;
        http.call(
            Method::POST,
            endpoint(&session.api_url, "auth/logout")?,
            token,
            None::<&()>,
        )
        .await
    }
    .await;
    match result {
        Err(e) if e.api_code == Some(koksha_proto::ErrorCode::Unauthorized) => Ok(()),
        other => other,
    }
}

/// The own profile from the server, changed by `change` and signed again with the identity key.
async fn update_profile(
    session: &Session,
    change: impl FnOnce(&mut SignedProfile),
) -> CoreResult<SignedProfile> {
    let http = Http::shared();
    let token = Some(session.token.as_str());
    let me: MeResponse = http
        .get_json(endpoint(&session.api_url, "me")?, token)
        .await?;
    let identity = SecretKey::from_b64(&session.identity_key)?;
    let mut profile = me.profile;
    change(&mut profile);
    profile.updated_at = now_ms().max(profile.updated_at + 1);
    let profile = profile.sign(identity.signing()).map_err(crypto_err)?;
    http.call(
        Method::PUT,
        endpoint(&session.api_url, "me/profile")?,
        token,
        Some(&profile),
    )
    .await?;
    Ok(profile)
}

/// New display name: the profile is signed again with the identity key. Returns the session with
/// the new name.
pub async fn set_display_name(session: &Session, name: &str) -> CoreResult<Session> {
    let name = name.trim();
    let len = name.chars().count();
    if !(1..=64).contains(&len) {
        return Err(CoreError::new(
            CoreErrorKind::InvalidAddress,
            "name: from 1 to 64 characters",
        ));
    }
    let profile = update_profile(session, |p| p.display_name = name.to_owned()).await?;
    Ok(Session {
        display_name: profile.display_name,
        ..session.clone()
    })
}

/// The own birthday from the profile (`MM-DD`).
pub async fn birthday(session: &Session) -> CoreResult<Option<String>> {
    let me: MeResponse = Http::shared()
        .get_json(endpoint(&session.api_url, "me")?, Some(&session.token))
        .await?;
    Ok(me.profile.birthday)
}

/// Set (`MM-DD`) or remove the birthday in the profile.
pub async fn set_birthday(session: &Session, birthday: Option<String>) -> CoreResult<()> {
    if birthday.as_deref().is_some_and(|b| !is_birthday(b)) {
        return Err(CoreError::new(
            CoreErrorKind::InvalidAddress,
            "birthday: expected MM-DD",
        ));
    }
    update_profile(session, |p| p.birthday = birthday).await?;
    Ok(())
}

/// Set (`None` removes) the own avatar: the picture is uploaded to the server, the profile with its
/// address is signed again.
pub async fn set_avatar(session: &Session, image: Option<Vec<u8>>) -> CoreResult<()> {
    let avatar = match image {
        Some(data) => {
            crate::client::check_avatar(&data)?;
            let r: koksha_proto::files::UploadResponse = Http::shared()
                .upload(endpoint(&session.api_url, "files")?, &session.token, data)
                .await?;
            Some(r.uri)
        }
        None => None,
    };
    update_profile(session, |p| p.avatar = avatar).await?;
    Ok(())
}

/// Whether a person can be found by name, including from other servers (`prefs.discoverable`, spec
/// 03). The full address always works.
pub async fn discoverable(session: &Session) -> CoreResult<bool> {
    let me: MeResponse = Http::shared()
        .get_json(endpoint(&session.api_url, "me")?, Some(&session.token))
        .await?;
    Ok(me.prefs.get("discoverable").and_then(|v| v.as_bool()) == Some(true))
}

/// The own profile and open settings at once.
pub async fn my_profile(session: &Session) -> CoreResult<MyProfile> {
    let me: MeResponse = Http::shared()
        .get_json(endpoint(&session.api_url, "me")?, Some(&session.token))
        .await?;
    let text = |k: &str| {
        me.prefs
            .get(k)
            .and_then(|v| v.as_str())
            .unwrap_or_default()
            .to_owned()
    };
    Ok(MyProfile {
        color: me.profile.color.clone(),
        hide_common: me.profile.hide_common,
        first_name: text("first_name"),
        last_name: text("last_name"),
        admin: me.admin,
    })
}

/// Name colour (`#rrggbb`, `None` as for everyone).
pub async fn set_name_color(session: &Session, color: Option<String>) -> CoreResult<()> {
    update_profile(session, |p| p.color = color).await?;
    Ok(())
}

/// Whether to ask not to show groups and servers in common to others.
pub async fn set_hide_common(session: &Session, on: bool) -> CoreResult<()> {
    update_profile(session, |p| p.hide_common = on).await?;
    Ok(())
}

/// First and last name: seen only in search, people are found by them.
pub async fn set_real_name(session: &Session, first: &str, last: &str) -> CoreResult<()> {
    let cut = |s: &str| s.trim().chars().take(64).collect::<String>();
    patch_prefs(
        session,
        [("first_name", cut(first)), ("last_name", cut(last))].map(|(k, v)| (k, v.into())),
    )
    .await
}

/// Allow or forbid search by name.
pub async fn set_discoverable(session: &Session, on: bool) -> CoreResult<()> {
    patch_prefs(session, [("discoverable", on.into())]).await
}

/// Change open fields of `prefs`; the rest are not touched.
async fn patch_prefs(
    session: &Session,
    fields: impl IntoIterator<Item = (&'static str, serde_json::Value)>,
) -> CoreResult<()> {
    let http = Http::shared();
    let token = Some(session.token.as_str());
    let me: MeResponse = http
        .get_json(endpoint(&session.api_url, "me")?, token)
        .await?;
    let mut prefs = match me.prefs {
        serde_json::Value::Object(m) => m,
        _ => serde_json::Map::new(),
    };
    for (k, v) in fields {
        prefs.insert(k.into(), v);
    }
    http.call(
        Method::PUT,
        endpoint(&session.api_url, "me/prefs")?,
        token,
        Some(&serde_json::Value::Object(prefs)),
    )
    .await
}
