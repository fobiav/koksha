//! Names of people: signed profiles are cached in the database, missing ones are loaded in the
//! background.

use koksha_proto::user::SignedProfile;

use super::{Client, ClientUpdate, Person, UpdateKind};
use crate::error::{CoreError, CoreResult, ErrorCode};

fn key(address: &str) -> String {
    format!("profile.{address}")
}

/// A name without a profile: for a person from the own server the part of the address before `@`,
/// from another server the whole address (so `anna@a.org` and `anna@b.org` are not confused).
pub(crate) fn fallback_name(address: &str, me: &str) -> String {
    match (address.split_once('@'), me.split_once('@')) {
        (Some((name, domain)), Some((_, home))) if domain.eq_ignore_ascii_case(home) => {
            name.to_owned()
        }
        _ => address.to_owned(),
    }
}

fn deleted_key(address: &str) -> String {
    format!("deleted.{address}")
}

/// The server says that there is no such account any more.
fn says_deleted(e: &CoreError) -> bool {
    e.api_code == Some(ErrorCode::Gone) && e.moved_to.is_none()
}

impl Client {
    /// The account of this person is deleted.
    pub(super) fn is_deleted(&self, address: &str) -> bool {
        matches!(self.inner.store.kv_get(&deleted_key(address)), Ok(Some(_)))
    }

    /// Remembers that the account is deleted: its name and picture are not shown any more.
    pub(super) fn mark_deleted(&self, address: &str) -> CoreResult<()> {
        if self.is_deleted(address) {
            return Ok(());
        }
        self.inner.store.kv_set(&deleted_key(address), b"1")?;
        self.inner.store.kv_delete(&key(address))?;
        self.emit(ClientUpdate {
            users: vec![address.to_owned()],
            ..ClientUpdate::of(UpdateKind::Profile)
        });
        self.emit(ClientUpdate::of(UpdateKind::Rooms));
        self.emit(ClientUpdate::of(UpdateKind::Contacts));
        Ok(())
    }

    /// What to call people whose accounts are deleted, in the language of the interface.
    pub fn set_deleted_name(&self, name: String) {
        *self
            .inner
            .deleted_name
            .lock()
            .unwrap_or_else(|e| e.into_inner()) = name;
        self.emit(ClientUpdate::of(UpdateKind::Rooms));
    }

    /// Display name: of a deleted account the common one, the own nickname, else the name from the cached profile, else
    /// [`fallback_name`].
    pub(super) fn display_name(&self, address: &str) -> String {
        if self.is_deleted(address) {
            return self
                .inner
                .deleted_name
                .lock()
                .unwrap_or_else(|e| e.into_inner())
                .clone();
        }
        if let Some(alias) = self.alias_of(address) {
            return alias;
        }
        self.cached_profile(address)
            .map(|p| p.display_name)
            .unwrap_or_else(|| fallback_name(address, &self.inner.me))
    }

    pub(super) fn cached_profile(&self, address: &str) -> Option<SignedProfile> {
        self.inner
            .store
            .kv_get(&key(address))
            .ok()
            .flatten()
            .and_then(|v| serde_json::from_slice(&v).ok())
    }

    /// Colour of a person's name (`#rrggbb`) from the profile cache.
    pub fn color_of(&self, address: &str) -> Option<String> {
        self.cached_profile(address).and_then(|p| p.color)
    }

    pub(super) fn person(&self, address: &str) -> Person {
        let profile = self.cached_profile(address);
        Person {
            address: address.to_owned(),
            display_name: self.display_name(address),
            birthday: profile.as_ref().and_then(|p| p.birthday.clone()),
            hide_common: profile.as_ref().is_some_and(|p| p.hide_common),
            color: profile.and_then(|p| p.color),
        }
    }

    pub(super) fn remember_profile(&self, p: &SignedProfile) -> CoreResult<()> {
        if p.verify().is_err() {
            return Ok(());
        }
        // Answers come in any order: an older profile does not overwrite a newer one.
        if self
            .cached_profile(&p.user)
            .is_some_and(|old| old.updated_at > p.updated_at)
        {
            return Ok(());
        }
        let json = serde_json::to_vec(p).unwrap_or_default();
        self.inner.store.kv_set(&key(&p.user), &json)
    }

    /// A person with a fresh profile from the server (person card: name and birthday could have
    /// changed). From the cache if the server is unavailable.
    pub async fn refresh_person(&self, address: &str) -> CoreResult<Person> {
        match self
            .inner
            .api
            .get::<SignedProfile>(&["users", address], &[])
            .await
        {
            Ok(p) if p.user == address => self.remember_profile(&p)?,
            Err(e) if says_deleted(&e) => self.mark_deleted(address)?,
            _ => {}
        }
        Ok(self.person(address))
    }

    /// A person's profile has changed (event `profile` or comparison at startup): read it again and
    /// tell the interface if it really changed.
    pub(super) async fn update_profile_of(&self, address: &str) -> CoreResult<()> {
        let before = self.cached_profile(address);
        self.refresh_person(address).await?;
        if self.cached_profile(address) != before {
            self.emit(ClientUpdate {
                users: vec![address.to_owned()],
                ..ClientUpdate::of(UpdateKind::Profile)
            });
            self.emit(ClientUpdate::of(UpdateKind::Rooms));
            self.emit(ClientUpdate::of(UpdateKind::Contacts));
        }
        Ok(())
    }

    /// Once per run reads profiles again (own, contacts and chat partners): a `profile` event from
    /// other servers may have been lost.
    pub(super) async fn refresh_profiles(&self) -> CoreResult<()> {
        {
            let mut done = self
                .inner
                .profiles_checked
                .lock()
                .unwrap_or_else(|e| e.into_inner());
            if std::mem::replace(&mut *done, true) {
                return Ok(());
            }
        }
        let mut people = vec![self.inner.me.clone()];
        people.extend(self.inner.store.rooms()?.into_iter().filter_map(|r| r.peer));
        let known = self.contacts().await?;
        people.extend(known.contacts.into_iter().map(|c| c.address));
        people.sort();
        people.dedup();
        for a in people {
            // One unavailable server does not stop the rest.
            self.update_profile_of(&a).await.ok();
        }
        Ok(())
    }

    /// Loads profiles missing from the cache and tells the interface.
    pub(super) fn fetch_missing_profiles(&self, addresses: Vec<String>) {
        let missing: Vec<String> = addresses
            .into_iter()
            .filter(|a| self.cached_profile(a).is_none() && !self.is_deleted(a))
            .collect();
        if missing.is_empty() {
            return;
        }
        let me = self.clone();
        super::runtime().spawn(async move {
            let mut any = false;
            for a in missing {
                match me.inner.api.get::<SignedProfile>(&["users", &a], &[]).await {
                    Ok(p) if p.user == a => any |= me.remember_profile(&p).is_ok(),
                    Err(e) if says_deleted(&e) => {
                        me.mark_deleted(&a).ok();
                    }
                    _ => {}
                }
            }
            if any {
                me.emit(ClientUpdate::of(UpdateKind::Rooms));
                me.emit(ClientUpdate::of(UpdateKind::Contacts));
            }
        });
    }
}

#[cfg(test)]
mod tests {
    use super::fallback_name;

    #[test]
    fn names_of_other_servers_keep_domain() {
        assert_eq!(fallback_name("anna@a.ru", "me@a.ru"), "anna");
        assert_eq!(fallback_name("anna@A.ru", "me@a.ru"), "anna");
        assert_eq!(fallback_name("anna@b.org", "me@a.ru"), "anna@b.org");
    }
}
