//! The catalogue of extensions on the server (spec 03 §3.13). The server is not trusted: who has
//! published a file and whether they may is checked here by signatures before the file is shown to
//! the person at all.

use koksha_proto::extension::{
    Catalogue, CatalogueEntry, ExtensionFile, ExtensionHelper, ExtensionRecord, ExtensionTeam,
    NewVersion, PublishExtension, SetExtensionTeam, extension_card, extension_version,
    is_extension_name,
};
use koksha_proto::user::SignedProfile;
use serde::Deserialize;

use super::Client;
use super::files::hex_sha256;
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::ext::manifest::{Manifest, Text};
use crate::ext::{Extensions, Known, Publisher};
use crate::net::Method;
use crate::store::now_ms;

/// A line of the catalogue. It comes from the server as it is: rights are read again from the file.
#[derive(Debug, Clone)]
pub struct Listed {
    pub owner: String,
    pub name: String,
    pub title: Text,
    pub description: Text,
    pub icon: String,
    pub version: String,
    pub at: i64,
    /// Addresses of those who may publish new versions besides the owner.
    pub helpers: Vec<String>,
}

/// A checked file, not installed yet.
#[derive(Debug, Clone)]
pub struct Offer {
    pub source: String,
    pub publisher: Publisher,
}

#[derive(Deserialize)]
struct Card {
    name: Text,
    description: Text,
    #[serde(default)]
    icon: String,
}

fn untrusted(why: impl std::fmt::Display) -> CoreError {
    CoreError::new(CoreErrorKind::Extension, format!("{why}"))
}

fn listed(e: CatalogueEntry) -> Option<Listed> {
    let card: Card = serde_json::from_value(e.card).ok()?;
    let fits = is_extension_name(&e.record.name)
        && extension_version(&e.record.version).is_some()
        && card.icon.chars().count() <= 8
        && card.name.check("the name", 40).is_ok()
        && card.description.check("the description", 300).is_ok();
    fits.then(|| Listed {
        owner: e.record.owner,
        name: e.record.name,
        title: card.name,
        description: card.description,
        icon: card.icon,
        version: e.record.version,
        at: e.record.at,
        helpers: e
            .team
            .map(|t| t.helpers.into_iter().map(|h| h.user).collect())
            .unwrap_or_default(),
    })
}

/// Whether `file` really is a newer version of `owner`/`name` published by someone who may.
fn checked(
    file: ExtensionFile,
    owner: &str,
    name: &str,
    owner_key: &str,
    known: &Known,
) -> CoreResult<Offer> {
    let ExtensionFile { entry, source } = file;
    let CatalogueEntry {
        record: r,
        team,
        withdrawn,
        ..
    } = entry;
    if withdrawn {
        return Err(untrusted("it was withdrawn by the server administrator"));
    }
    if r.owner != owner || r.name != name {
        return Err(untrusted("the server has sent another extension"));
    }
    r.verify(owner_key, team.as_ref()).map_err(untrusted)?;
    // A helper from a list the owner has replaced since is not a helper any more.
    let team_at = team
        .filter(|t| t.owner == owner && t.name == name && t.verify(owner_key).is_ok())
        .map_or(0, |t| t.at);
    if r.signer != owner && team_at < known.team_at {
        return Err(untrusted("the list of helpers is out of date"));
    }
    r.verify_file(&hex_sha256(source.as_bytes()), source.len())
        .map_err(untrusted)?;
    extension_card(&source, &r).map_err(untrusted)?;
    let have = known.version.as_deref().and_then(extension_version);
    if have.is_some() && extension_version(&r.version) <= have {
        return Err(untrusted("this or a newer version is installed already"));
    }
    Manifest::parse(&source).map_err(untrusted)?;
    Ok(Offer {
        source,
        publisher: Publisher {
            address: owner.to_owned(),
            key: owner_key.to_owned(),
            team_at: team_at.max(known.team_at),
        },
    })
}

impl Client {
    /// Extensions published on this server and the ones it knows; `None`: it has no catalogue.
    pub async fn extension_catalogue(&self) -> CoreResult<Option<Vec<Listed>>> {
        let info: koksha_proto::ServerInfo = self.inner.api.get_root("api/info").await?;
        if !info.extensions {
            return Ok(None);
        }
        let c: Catalogue = self.inner.api.get(&["extensions"], &[]).await?;
        Ok(Some(c.extensions.into_iter().filter_map(listed).collect()))
    }

    /// The identity key from the signed profile, fresh.
    pub(super) async fn identity_key_of(&self, address: &str) -> CoreResult<String> {
        let p: SignedProfile = self.inner.api.get(&["users", address], &[]).await?;
        if p.user != address || p.verify().is_err() {
            return Err(untrusted("the profile of the publisher is damaged"));
        }
        self.remember_profile(&p)?;
        Ok(p.identity_key)
    }

    /// Downloads and checks a file. Nothing is installed yet.
    pub async fn extension_offer(
        &self,
        owner: &str,
        name: &str,
        known: &Known,
    ) -> CoreResult<Offer> {
        let key = match &known.key {
            Some(k) => k.clone(),
            None => self.identity_key_of(owner).await?,
        };
        let path = ["extensions", owner, name, "source"];
        let file: ExtensionFile = self.inner.api.get(&path, &[]).await?;
        checked(file, owner, name, &key, known)
    }

    /// Looks for newer versions of installed ones and turns off the withdrawn ones.
    pub async fn check_extensions(&self, ext: &Extensions) -> CoreResult<()> {
        for (owner, name) in ext.published() {
            let path = ["extensions", owner.as_str(), name.as_str()];
            // Deleted by the owner or unknown to this server: the installed one goes on working.
            let Ok(e) = self.inner.api.get::<CatalogueEntry>(&path, &[]).await else {
                continue;
            };
            if e.record.owner != owner || e.record.name != name {
                continue;
            }
            if e.withdrawn {
                ext.withdraw(&owner, &name)?;
            } else {
                ext.seen(&owner, &name, &e.record.version);
            }
        }
        Ok(())
    }

    /// Publishes a file for everyone: a new extension of one's own, or a new version of one's own or
    /// of someone who has made this person a helper.
    pub async fn publish_extension(&self, source: &str, owner: &str) -> CoreResult<()> {
        let m = Manifest::parse(source).map_err(untrusted)?;
        let record = ExtensionRecord::signed(
            &NewVersion {
                owner,
                name: &m.id,
                version: &m.version,
                sha256: &hex_sha256(source.as_bytes()),
                size: source.len() as u64,
                at: now_ms(),
            },
            &self.inner.me,
            self.inner.identity_key.signing(),
        )
        .map_err(untrusted)?;
        let body = PublishExtension {
            record,
            source: source.to_owned(),
        };
        self.inner
            .api
            .send::<_, CatalogueEntry>(Method::PUT, &["extensions", owner, &m.id], &body)
            .await
            .map(|_| ())
    }

    /// Who may publish new versions of an own extension; the list replaces the previous one.
    pub async fn set_extension_helpers(&self, name: &str, helpers: &[String]) -> CoreResult<()> {
        let me = self.inner.me.as_str();
        let entry: CatalogueEntry = self.inner.api.get(&["extensions", me, name], &[]).await?;
        let before = entry.team.map_or(0, |t| t.at);
        let mut signed = Vec::with_capacity(helpers.len());
        for user in helpers {
            signed.push(ExtensionHelper {
                identity_key: self.identity_key_of(user).await?,
                user: user.clone(),
            });
        }
        let at = now_ms().max(before + 1);
        let key = self.inner.identity_key.signing();
        let team = ExtensionTeam::signed(me, name, signed, at, key).map_err(untrusted)?;
        let body = SetExtensionTeam { team };
        self.inner
            .api
            .send::<_, CatalogueEntry>(Method::PUT, &["extensions", me, name, "team"], &body)
            .await
            .map(|_| ())
    }

    /// Takes an own extension out of the catalogue. It stays where it is installed.
    pub async fn unpublish_extension(&self, name: &str) -> CoreResult<()> {
        let path = ["extensions", self.inner.me.as_str(), name];
        self.inner
            .api
            .call(Method::DELETE, &path, None::<&()>)
            .await
    }

    /// For the administrator of the server: a harmful extension is turned off for everyone here.
    pub async fn withdraw_extension(&self, owner: &str, name: &str) -> CoreResult<()> {
        let path = ["extensions", owner, name, "withdraw"];
        self.inner.api.call(Method::POST, &path, None::<&()>).await
    }
}

#[cfg(test)]
mod tests {
    use serde_json::Value;

    use super::*;
    use crate::crypto::SecretKey;

    const ANNA: &str = "anna@example.org";
    const BORIS: &str = "boris@example.org";

    fn source(version: &str) -> String {
        format!(
            r#"/* koksha-extension
{{"api": 1, "id": "clown", "name": "Clown", "version": "{version}", "description": "Laughs"}}
*/"#
        )
    }

    fn file(
        version: &str,
        signer: &str,
        key: &SecretKey,
        team: Option<ExtensionTeam>,
    ) -> ExtensionFile {
        let source = source(version);
        let v = NewVersion {
            owner: ANNA,
            name: "clown",
            version,
            sha256: &hex_sha256(source.as_bytes()),
            size: source.len() as u64,
            at: 1,
        };
        ExtensionFile {
            entry: CatalogueEntry {
                record: ExtensionRecord::signed(&v, signer, key.signing()).expect("signs"),
                team,
                card: Value::Null,
                withdrawn: false,
            },
            source,
        }
    }

    fn team(anna: &SecretKey, at: i64, helpers: &[&SecretKey]) -> ExtensionTeam {
        let helpers = helpers
            .iter()
            .map(|k| ExtensionHelper {
                user: BORIS.into(),
                identity_key: k.public(),
            })
            .collect();
        ExtensionTeam::signed(ANNA, "clown", helpers, at, anna.signing()).expect("signs")
    }

    #[test]
    fn a_file_is_taken_only_from_those_who_may_publish_it() {
        let (anna, boris) = (SecretKey::generate(), SecretKey::generate());
        let key = anna.public();
        let check = |f: ExtensionFile, known: &Known| checked(f, ANNA, "clown", &key, known);
        let first = Known::default();
        let offer = check(file("1.0.0", ANNA, &anna, None), &first).expect("the owner");
        assert_eq!(offer.publisher.key, key);

        assert!(
            check(file("1.0.0", ANNA, &boris, None), &first).is_err(),
            "another key"
        );
        assert!(
            check(file("1.0.0", BORIS, &boris, None), &first).is_err(),
            "a stranger"
        );
        let mut changed = file("1.0.0", ANNA, &anna, None);
        changed.source.push_str("evil()");
        assert!(check(changed, &first).is_err(), "another file");

        let helped = file("1.1.0", BORIS, &boris, Some(team(&anna, 5, &[&boris])));
        let offer = check(helped.clone(), &first).expect("a helper");
        assert_eq!(offer.publisher.team_at, 5);
        let forged = file("1.1.0", BORIS, &boris, Some(team(&boris, 5, &[&boris])));
        assert!(
            check(forged, &first).is_err(),
            "a list the owner has not signed"
        );

        // The server shows an old list, but this device has seen the newer one without Boris.
        let later = Known {
            key: Some(key.clone()),
            team_at: 9,
            version: Some("1.0.0".into()),
        };
        assert!(check(helped, &later).is_err(), "a dismissed helper");
        assert!(
            check(file("1.0.0", ANNA, &anna, None), &later).is_err(),
            "not newer"
        );
        let next = check(file("1.0.1", ANNA, &anna, None), &later).expect("the owner");
        assert_eq!(next.publisher.team_at, 9, "the newest list is remembered");
    }
}
