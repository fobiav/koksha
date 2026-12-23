//! A code of five emoji: if it is the same for both people, nobody is between them (as in Telegram
//! calls).

use sha2::{Digest, Sha256};

const EMOJI: [&str; 64] = [
    "🐶", "🐱", "🦊", "🐻", "🐼", "🐨", "🐯", "🦁", "🐮", "🐷", "🐸", "🐵", "🐔", "🐧", "🐦", "🦉",
    "🐝", "🦋", "🐢", "🐙", "🐳", "🐬", "🦀", "🐌", "🌵", "🌲", "🌻", "🍄", "🍀", "🌙", "⭐", "🔥",
    "🌈", "❄️", "☂️", "🍎", "🍋", "🍉", "🍇", "🍓", "🍒", "🥕", "🌽", "🍕", "🍩", "🍪", "☕", "🎂",
    "⚽", "🏀", "🎲", "🎸", "🎈", "🎁", "📚", "✏️", "🔑", "🔔", "⏰", "🚗", "🚲", "✈️", "🚀", "⚓",
];

/// A code from a shared secret or the public keys of both sides.
pub fn emoji_code(purpose: &str, material: &[u8]) -> Vec<String> {
    let hash = Sha256::new()
        .chain_update(purpose.as_bytes())
        .chain_update([0])
        .chain_update(material)
        .finalize();
    hash.iter()
        .take(5)
        .map(|b| EMOJI[usize::from(b & 63)].to_owned())
        .collect()
}

#[cfg(test)]
mod tests {
    use super::emoji_code;

    #[test]
    fn same_material_same_code() {
        let a = emoji_code("call", b"key");
        assert_eq!(a.len(), 5);
        assert_eq!(a, emoji_code("call", b"key"));
        assert_ne!(a, emoji_code("call", b"other key"));
        assert_ne!(a, emoji_code("secret", b"key"));
    }
}
