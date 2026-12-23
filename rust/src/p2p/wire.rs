//! Exchange format (spec 03 §3.11): signals between devices (`to_device` of type `p2p`), requests
//! and binary frames of the data channel.

use serde::{Deserialize, Serialize};

/// `(address, device)`.
pub type Device = (String, String);

/// A signal: the content of an Olm message of type `p2p`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "t", rename_all = "lowercase")]
pub enum Signal {
    /// I want to download.
    Want { file: String, sess: String },
    /// Ready to give; `peers`: who else shares.
    Offer {
        file: String,
        sess: String,
        sdp: String,
        #[serde(default)]
        peers: Vec<Device>,
    },
    /// I do not have the file, ask them.
    Peers { file: String, peers: Vec<Device> },
    Answer {
        file: String,
        sess: String,
        sdp: String,
    },
    /// I have downloaded it and share it.
    Have { file: String },
    /// I no longer share it.
    Gone { file: String },
    /// The connection is not needed.
    Bye { file: String, sess: String },
}

/// A request in the channel (JSON text).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "t", rename_all = "lowercase")]
pub enum Request {
    Hashes,
    Get {
        i: u32,
    },
    /// The sharer's answer: no such piece.
    No {
        #[serde(default)]
        i: u32,
    },
}

/// Data in one frame.
pub const FRAME_DATA: usize = 16 * 1024;
const HEADER: usize = 9;

/// Kind of frame.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FrameKind {
    Hashes,
    Piece,
}

#[derive(Debug, PartialEq, Eq)]
pub struct Frame<'a> {
    pub kind: FrameKind,
    pub index: u32,
    pub offset: u32,
    pub data: &'a [u8],
}

impl<'a> Frame<'a> {
    pub fn parse(m: &'a [u8]) -> Option<Self> {
        let (head, data) = m.split_at_checked(HEADER)?;
        if data.is_empty() || data.len() > FRAME_DATA {
            return None;
        }
        Some(Self {
            kind: match head[0] {
                0 => FrameKind::Hashes,
                1 => FrameKind::Piece,
                _ => return None,
            },
            index: u32::from_be_bytes(head[1..5].try_into().ok()?),
            offset: u32::from_be_bytes(head[5..9].try_into().ok()?),
            data,
        })
    }
}

/// Cuts data into frames in order.
pub fn frames(kind: FrameKind, index: u32, data: &[u8]) -> impl Iterator<Item = Vec<u8>> {
    data.chunks(FRAME_DATA).enumerate().map(move |(n, part)| {
        let offset = u32::try_from(n * FRAME_DATA).unwrap_or(u32::MAX);
        let mut m = Vec::with_capacity(HEADER + part.len());
        m.push(match kind {
            FrameKind::Hashes => 0,
            FrameKind::Piece => 1,
        });
        m.extend(index.to_be_bytes());
        m.extend(offset.to_be_bytes());
        m.extend(part);
        m
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn frames_round_trip() {
        let data: Vec<u8> = (0..40_000u32).map(|i| i.to_le_bytes()[0]).collect();
        let list: Vec<Vec<u8>> = frames(FrameKind::Piece, 7, &data).collect();
        assert_eq!(list.len(), 3);
        let mut out: Vec<u8> = Vec::new();
        for m in &list {
            let f = Frame::parse(m).expect("frame");
            assert_eq!((f.kind, f.index), (FrameKind::Piece, 7));
            assert_eq!(f.offset as usize, out.len());
            out.extend(f.data);
        }
        assert_eq!(out, data);
        assert_eq!(Frame::parse(&[1, 0, 0]), None);
        assert_eq!(Frame::parse(&[9, 0, 0, 0, 0, 0, 0, 0, 0, 1]), None);
    }

    #[test]
    fn json_matches_spec() {
        let want = Signal::Want {
            file: "f".into(),
            sess: "s".into(),
        };
        assert_eq!(
            serde_json::to_string(&want).expect("json"),
            r#"{"t":"want","file":"f","sess":"s"}"#
        );
        assert_eq!(
            serde_json::to_string(&Request::Hashes).expect("json"),
            r#"{"t":"hashes"}"#
        );
        assert_eq!(
            serde_json::from_str::<Request>(r#"{"t":"get","i":3}"#).expect("json"),
            Request::Get { i: 3 }
        );
    }
}
