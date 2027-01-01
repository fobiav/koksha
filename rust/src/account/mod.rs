//! Accounts: server discovery, sign-up, login, logout (spec 01, 02, 03 §3.1).
//!
//! The core does not store account secrets ([`Session`]): the interface saves them in protected
//! system storage and passes them back at startup.

mod devices;
mod discovery;
mod flows;
mod names;
mod recovery;
pub mod types;

pub use devices::{devices, end_devices};
pub(crate) use devices::{forget_devices, other_device_ids};
pub use discovery::{SEED_SERVERS, parse_invite, pick_server, resolve_server};
pub use flows::{
    birthday, discoverable, login, logout, my_profile, register, set_avatar, set_birthday,
    set_discoverable, set_display_name, set_hide_common, set_name_color,
};
pub use names::{compose_name, set_names};
pub use recovery::{
    AccountData, RoomData, account_status, auto_backup_server, backup_account_data,
    collect_account_data, disable_recovery, enable_recovery, move_to, recover_with_phrase,
    restore_on, set_backup_server, upload_account_data,
};
pub use recovery::{current_auth_secret, delete_account};
pub use types::{
    AccountStatus, DeviceSession, InviteLink, LoginInput, MoveOutcome, MyProfile, NameStyle, Names,
    RegisterInput, RestoreSecret, RestoreSecretKind, ServerChoice, Session, SpaceCode,
};
