//! Pieces of AV1 (OBU), as [`super::stream`] is for H.264.

const SEQUENCE: u8 = 1;
const DELIMITER: u8 = 2;
const FRAME_HEADER: u8 = 3;
const FRAME: u8 = 6;
const PADDING: u8 = 15;

/// A piece as it stands in a frame.
struct Piece<'a> {
    kind: u8,
    whole: &'a [u8],
    body: &'a [u8],
}

/// Pieces of a frame; `None` if these are not pieces of AV1.
fn pieces(mut rest: &[u8]) -> Option<Vec<Piece<'_>>> {
    let mut all = Vec::new();
    while let Some(&head) = rest.first() {
        // The highest bit is always zero.
        if head & 0x80 != 0 {
            return None;
        }
        let mut start = if head & 4 != 0 { 2 } else { 1 };
        let end = if head & 2 != 0 {
            let (size, length) = number(rest.get(start..)?)?;
            start += length;
            start.checked_add(size)?
        } else {
            rest.len()
        };
        all.push(Piece {
            kind: head >> 3 & 15,
            whole: rest.get(..end)?,
            body: rest.get(start..end)?,
        });
        rest = &rest[end..];
    }
    Some(all)
}

/// Seven bits in a byte, the lowest first (`leb128`): the number and how many bytes it takes.
fn number(bytes: &[u8]) -> Option<(usize, usize)> {
    let mut value = 0;
    for (i, b) in bytes.iter().take(8).enumerate() {
        value |= usize::from(b & 0x7f) << (7 * i);
        if b & 0x80 == 0 {
            return Some((value, i + 1));
        }
    }
    None
}

fn begins_key_frame(piece: &Piece) -> bool {
    // A bit "show a frame that came earlier" and two bits of the kind, which is 0 for a key frame.
    matches!(piece.kind, FRAME | FRAME_HEADER) && piece.body.first().is_some_and(|b| b & 0xe0 == 0)
}

/// The frame as the library of calls wants it, in `out`, without padding. Parameters (`header`) are
/// put before a key frame that has none: a viewer who has just come cannot begin without them.
/// Returns whether this is a key frame. Nothing in `out`: this is not AV1.
pub fn clean(frame: &[u8], header: &[u8], out: &mut Vec<u8>) -> bool {
    out.clear();
    let Some(all) = pieces(frame) else {
        return false;
    };
    let key = all.iter().any(begins_key_frame);
    if key && !all.iter().any(|p| p.kind == SEQUENCE) {
        out.extend_from_slice(header);
    }
    for piece in all {
        if !matches!(piece.kind, DELIMITER | PADDING) {
            out.extend_from_slice(piece.whole);
        }
    }
    key
}

/// Keeps the parameters of a frame, if it has them.
pub fn keep_header(frame: &[u8], header: &mut Vec<u8>) {
    let all = pieces(frame).unwrap_or_default();
    // A piece without its size goes on to the end: nothing could follow it.
    if let Some(found) = all
        .iter()
        .find(|p| p.kind == SEQUENCE && p.whole[0] & 2 != 0)
    {
        header.clear();
        header.extend_from_slice(found.whole);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const DELIMITED: [u8; 2] = [0x12, 0];
    const PARAMETERS: [u8; 5] = [0x0a, 3, 7, 8, 9];
    /// A key frame, and one that follows from others.
    const KEY: [u8; 4] = [0x32, 2, 0x10, 5];
    const USUAL: [u8; 4] = [0x32, 2, 0x30, 5];

    fn cleaned(parts: &[&[u8]], header: &[u8]) -> (bool, Vec<u8>) {
        let mut out = vec![9; 3];
        let key = clean(&parts.concat(), header, &mut out);
        (key, out)
    }

    #[test]
    fn a_frame_keeps_only_what_the_viewer_needs() {
        let padding = [0x7a, 1, 0x80];
        assert_eq!(
            cleaned(&[&DELIMITED, &PARAMETERS, &KEY, &padding], &[]),
            (true, [&PARAMETERS[..], &KEY].concat())
        );
        assert_eq!(
            cleaned(&[&DELIMITED, &USUAL], &PARAMETERS),
            (false, USUAL.to_vec())
        );
    }

    #[test]
    fn a_key_frame_without_parameters_gets_them() {
        let mut header = Vec::new();
        keep_header(&[&DELIMITED[..], &PARAMETERS, &KEY].concat(), &mut header);
        assert_eq!(header, PARAMETERS);
        keep_header(&USUAL, &mut header);
        assert_eq!(header, PARAMETERS, "a frame without them changes nothing");
        assert_eq!(
            cleaned(&[&KEY], &header),
            (true, [&PARAMETERS[..], &KEY].concat())
        );
    }

    #[test]
    fn sizes_take_several_bytes_and_may_be_left_out() {
        let mut long = vec![0x32, 0xac, 0x02, 0x10];
        long.resize(3 + 300, 1);
        assert_eq!(
            cleaned(&[&long, &USUAL], &[]),
            (true, [&long[..], &USUAL].concat())
        );
        let open = [0x30, 0x10, 1, 2];
        assert_eq!(cleaned(&[&open], &[]), (true, open.to_vec()));
    }

    #[test]
    fn what_is_not_av1_gives_nothing() {
        // The form of parameters for files, and a size beyond the end.
        for strange in [
            &[0x81, 0, 0x0c, 0][..],
            &[0x32, 9, 0x10],
            &[0x32, 0xff],
            &[0x36],
        ] {
            assert_eq!(cleaned(&[strange], &PARAMETERS), (false, vec![]));
            let mut header = vec![1];
            keep_header(strange, &mut header);
            assert_eq!(header, [1]);
        }
    }
}
