//! Contacts, requests, blocks, finding people.

use koksha_proto::contacts::{
    ContactRequest, ContactRequestOutcome, ContactsResponse, NewContactRequest, NewContactResponse,
    PersonalInvite, UserSearchResponse,
};

use super::{Client, ContactsView, Person, PersonalInviteLink, RequestItem};
use crate::error::CoreResult;
use crate::net::Method;

impl Client {
    fn request_item(&self, r: ContactRequest, other: &str) -> RequestItem {
        RequestItem {
            id: r.id,
            person: self.person(other),
            note: r.note,
            created_at: r.created_at,
        }
    }

    pub async fn contacts(&self) -> CoreResult<ContactsView> {
        let r: ContactsResponse = self.inner.api.get(&["contacts"], &[]).await?;
        let mut everyone: Vec<String> = r.contacts.iter().map(|c| c.user.clone()).collect();
        everyone.extend(r.incoming.iter().map(|x| x.from.clone()));
        everyone.extend(r.outgoing.iter().map(|x| x.to.clone()));
        everyone.extend(r.blocked.iter().cloned());
        self.fetch_missing_profiles(everyone);
        let mut contacts: Vec<Person> = r.contacts.iter().map(|c| self.person(&c.user)).collect();
        contacts.sort_by_key(|p| p.display_name.to_lowercase());
        Ok(ContactsView {
            contacts,
            incoming: r
                .incoming
                .into_iter()
                .map(|x| {
                    let from = x.from.clone();
                    self.request_item(x, &from)
                })
                .collect(),
            outgoing: r
                .outgoing
                .into_iter()
                .map(|x| {
                    let to = x.to.clone();
                    self.request_item(x, &to)
                })
                .collect(),
            blocked: r.blocked.iter().map(|b| self.person(b)).collect(),
        })
    }

    /// A contact request. `true` if accepted at once (a counter request or already contacts).
    /// `code` comes from a personal invite: then no answer is needed.
    pub async fn request_contact(
        &self,
        address: &str,
        note: Option<String>,
        code: Option<String>,
    ) -> CoreResult<bool> {
        let r: NewContactResponse = self
            .inner
            .api
            .send(
                Method::POST,
                &["contacts", "requests"],
                &NewContactRequest {
                    to: address.trim().to_owned(),
                    note: note.filter(|n| !n.trim().is_empty()),
                    code,
                },
            )
            .await?;
        Ok(r.outcome == ContactRequestOutcome::Accepted)
    }

    /// The own personal invite; `renew` makes a new code, the previous one stops working.
    pub async fn personal_invite(&self, renew: bool) -> CoreResult<PersonalInviteLink> {
        let path = ["account", "invite"];
        let r: PersonalInvite = if renew {
            self.inner.api.send(Method::POST, &path, &()).await?
        } else {
            self.inner.api.get(&path, &[]).await?
        };
        let frag: String = url::form_urlencoded::Serializer::new(String::new())
            .append_pair("invite", &r.code)
            .append_pair("from", &self.inner.me)
            .finish();
        let base = self.inner.api.base().as_str().trim_end_matches('/');
        Ok(PersonalInviteLink {
            link: format!("{base}/join#{frag}"),
            code: r.code,
        })
    }

    pub async fn accept_request(&self, id: &str) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::POST,
                &["contacts", "requests", id, "accept"],
                None::<&()>,
            )
            .await
    }

    /// Decline an incoming request or withdraw the own one.
    pub async fn decline_request(&self, id: &str) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::POST,
                &["contacts", "requests", id, "decline"],
                None::<&()>,
            )
            .await
    }

    pub async fn remove_contact(&self, address: &str) -> CoreResult<()> {
        self.inner
            .api
            .call(Method::DELETE, &["contacts", address], None::<&()>)
            .await
    }

    pub async fn set_blocked(&self, address: &str, blocked: bool) -> CoreResult<()> {
        let m = if blocked { Method::PUT } else { Method::DELETE };
        self.inner
            .api
            .call(m, &["blocks", address], None::<&()>)
            .await
    }

    /// Finding people: an exact address or the beginning of a name.
    pub async fn search_people(&self, query: &str) -> CoreResult<Vec<Person>> {
        let q = query.trim();
        if q.is_empty() {
            return Ok(Vec::new());
        }
        let r: UserSearchResponse = self
            .inner
            .api
            .get(&["users", "search"], &[("q", q.to_owned())])
            .await?;
        let mut out = Vec::new();
        for p in r.users {
            self.remember_profile(&p)?;
            if p.user != self.inner.me {
                out.push(self.person(&p.user));
            }
        }
        Ok(out)
    }
}
