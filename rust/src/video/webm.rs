//! Parsing WebM just enough for video stickers: one VP9 track and opacity as a second VP9 stream in
//! `BlockAdditional`.

/// A frame: colour, opacity (if any) and time, ms.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Packet {
    pub data: Vec<u8>,
    pub alpha: Option<Vec<u8>>,
    pub ts: i64,
}

const SEGMENT: u32 = 0x1853_8067;
const CLUSTER: u32 = 0x1F43_B675;
const TIMESTAMP: u32 = 0xE7;
const SIMPLE_BLOCK: u32 = 0xA3;
const BLOCK_GROUP: u32 = 0xA0;
const BLOCK: u32 = 0xA1;
const ADDITIONS: u32 = 0x75A1;
const MORE: u32 = 0xA6;
const ADDITIONAL: u32 = 0xA5;

/// A variable-length number; `keep`: together with the length marker (for ids).
fn vint(b: &[u8], keep: bool) -> Option<(u64, usize)> {
    let first = *b.first()?;
    let len = first.leading_zeros() as usize + 1;
    if len > 8 || b.len() < len {
        return None;
    }
    let mut v = u64::from(if keep {
        first
    } else {
        first & (0xFFu16 >> len) as u8
    });
    for x in &b[1..len] {
        v = v << 8 | u64::from(*x);
    }
    Some((v, len))
}

/// Elements of one level: (id, content). A damaged tail is skipped.
fn elements(mut b: &[u8]) -> impl Iterator<Item = (u32, &[u8])> {
    std::iter::from_fn(move || {
        let (id, a) = vint(b, true)?;
        let (size, c) = vint(b.get(a..)?, false)?;
        let rest = &b[a + c..];
        // All ones: unknown length (streamed recording), up to the end.
        let unknown = size == (1u64 << (7 * c)) - 1;
        let n = if unknown {
            rest.len()
        } else {
            usize::try_from(size).ok()?.min(rest.len())
        };
        b = &rest[n..];
        Some((u32::try_from(id).ok()?, &rest[..n]))
    })
}

fn uint(b: &[u8]) -> i64 {
    b.iter().take(8).fold(0, |v, x| v << 8 | i64::from(*x))
}

/// A block: track number, time from the start of the cluster, flags, data.
fn block(b: &[u8]) -> Option<(i64, &[u8])> {
    let (_, n) = vint(b, false)?;
    let ts = i16::from_be_bytes([*b.get(n)?, *b.get(n + 1)?]);
    Some((i64::from(ts), b.get(n + 3..)?))
}

/// All frames of the file in order.
pub fn packets(file: &[u8]) -> Vec<Packet> {
    let mut out = Vec::new();
    for (_, segment) in elements(file).filter(|(id, _)| *id == SEGMENT) {
        for (_, cluster) in elements(segment).filter(|(id, _)| *id == CLUSTER) {
            let mut base = 0;
            for (id, body) in elements(cluster) {
                match id {
                    TIMESTAMP => base = uint(body),
                    SIMPLE_BLOCK => {
                        if let Some((ts, data)) = block(body) {
                            out.push(Packet {
                                data: data.to_vec(),
                                alpha: None,
                                ts: base + ts,
                            });
                        }
                    }
                    BLOCK_GROUP => {
                        let mut packet = None;
                        let mut alpha = None;
                        for (id, body) in elements(body) {
                            match id {
                                BLOCK => packet = block(body),
                                ADDITIONS => {
                                    alpha = elements(body)
                                        .filter(|(id, _)| *id == MORE)
                                        .flat_map(|(_, more)| elements(more))
                                        .find(|(id, _)| *id == ADDITIONAL)
                                        .map(|(_, a)| a.to_vec());
                                }
                                _ => {}
                            }
                        }
                        if let Some((ts, data)) = packet {
                            out.push(Packet {
                                data: data.to_vec(),
                                alpha,
                                ts: base + ts,
                            });
                        }
                    }
                    _ => {}
                }
            }
        }
    }
    out
}

#[cfg(test)]
pub(super) mod tests {
    use super::*;

    pub fn element(id: u32, body: &[u8]) -> Vec<u8> {
        let id: Vec<u8> = id
            .to_be_bytes()
            .into_iter()
            .skip_while(|b| *b == 0)
            .collect();
        let mut out = id;
        out.push(0x01);
        out.extend_from_slice(&(body.len() as u64).to_be_bytes()[1..]);
        out.extend_from_slice(body);
        out
    }

    /// A file made of frames, like Telegram stickers.
    pub fn file(list: &[Packet]) -> Vec<u8> {
        let mut cluster = element(TIMESTAMP, &[0]);
        for p in list {
            let mut b = vec![0x81];
            b.extend_from_slice(&(p.ts as i16).to_be_bytes());
            b.push(0);
            b.extend_from_slice(&p.data);
            let mut group = element(BLOCK, &b);
            if let Some(a) = &p.alpha {
                group.extend(element(ADDITIONS, &element(MORE, &element(ADDITIONAL, a))));
            }
            cluster.extend(element(BLOCK_GROUP, &group));
        }
        let mut out = element(0x1A45_DFA3, &[]);
        out.extend(element(SEGMENT, &element(CLUSTER, &cluster)));
        out
    }

    #[test]
    fn frames_with_alpha_and_garbage() {
        let list = vec![
            Packet {
                data: vec![1, 2, 3],
                alpha: Some(vec![9]),
                ts: 0,
            },
            Packet {
                data: vec![4],
                alpha: None,
                ts: 33,
            },
        ];
        let f = file(&list);
        assert_eq!(packets(&f), list);
        assert!(packets(b"not a webm").is_empty());
        for cut in 0..f.len() {
            let _ = packets(&f[..cut]);
        }
    }
}
