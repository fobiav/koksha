import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'l10n_de.dart';
import 'l10n_en.dart';
import 'l10n_es.dart';
import 'l10n_fr.dart';
import 'l10n_ja.dart';
import 'l10n_pt.dart';
import 'l10n_ru.dart';
import 'l10n_tr.dart';
import 'l10n_uk.dart';
import 'l10n_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L10n.localizationsDelegates,
///   supportedLocales: L10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L10n.supportedLocales
/// property.
abstract class L10n {
  L10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n)!;
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('pt'),
    Locale('ru'),
    Locale('tr'),
    Locale('uk'),
    Locale('zh'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Koksha'**
  String get appName;

  /// No description provided for @navChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get navChats;

  /// No description provided for @navContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get navContacts;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navShowcase.
  ///
  /// In en, this message translates to:
  /// **'Component showcase'**
  String get navShowcase;

  /// No description provided for @fieldShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show or hide password'**
  String get fieldShowPassword;

  /// No description provided for @fieldClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get fieldClear;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @chatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatsTitle;

  /// No description provided for @chatsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No chats yet. Find someone in Contacts and write to them, or create a group.'**
  String get chatsEmpty;

  /// No description provided for @chatPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a chat on the left'**
  String get chatPick;

  /// No description provided for @chatSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved messages'**
  String get chatSaved;

  /// No description provided for @chatSavedHint.
  ///
  /// In en, this message translates to:
  /// **'Notes and files for yourself'**
  String get chatSavedHint;

  /// No description provided for @chatUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get chatUntitled;

  /// No description provided for @chatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages'**
  String get chatEmpty;

  /// No description provided for @linkOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server. Messages will be sent once it is back'**
  String get linkOffline;

  /// No description provided for @linkConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get linkConnecting;

  /// No description provided for @timelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Everything you write is encrypted on this device.'**
  String get timelineEmpty;

  /// No description provided for @timelineError.
  ///
  /// In en, this message translates to:
  /// **'Could not load messages'**
  String get timelineError;

  /// No description provided for @membersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} member} other{{count} members}}'**
  String membersCount(int count);

  /// No description provided for @typingDm.
  ///
  /// In en, this message translates to:
  /// **'typing…'**
  String get typingDm;

  /// No description provided for @typingOne.
  ///
  /// In en, this message translates to:
  /// **'{name} is typing…'**
  String typingOne(String name);

  /// No description provided for @typingMany.
  ///
  /// In en, this message translates to:
  /// **'{count} people are typing…'**
  String typingMany(int count);

  /// No description provided for @msgWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the decryption key…'**
  String get msgWaiting;

  /// No description provided for @msgUndecryptable.
  ///
  /// In en, this message translates to:
  /// **'Could not decrypt the message'**
  String get msgUndecryptable;

  /// No description provided for @msgRedacted.
  ///
  /// In en, this message translates to:
  /// **'Message deleted'**
  String get msgRedacted;

  /// No description provided for @msgMemberChange.
  ///
  /// In en, this message translates to:
  /// **'Members changed'**
  String get msgMemberChange;

  /// No description provided for @msgRoomRenamed.
  ///
  /// In en, this message translates to:
  /// **'Group renamed'**
  String get msgRoomRenamed;

  /// No description provided for @msgUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported event'**
  String get msgUnsupported;

  /// No description provided for @msgFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get msgFile;

  /// No description provided for @msgEdited.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get msgEdited;

  /// No description provided for @msgFailed.
  ///
  /// In en, this message translates to:
  /// **'not sent'**
  String get msgFailed;

  /// No description provided for @roomPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get roomPin;

  /// No description provided for @roomUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get roomUnpin;

  /// No description provided for @roomMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get roomMute;

  /// No description provided for @roomMuteHour.
  ///
  /// In en, this message translates to:
  /// **'For an hour'**
  String get roomMuteHour;

  /// No description provided for @roomMute8h.
  ///
  /// In en, this message translates to:
  /// **'For 8 hours'**
  String get roomMute8h;

  /// No description provided for @roomMuteDay.
  ///
  /// In en, this message translates to:
  /// **'For a day'**
  String get roomMuteDay;

  /// No description provided for @roomMuteForever.
  ///
  /// In en, this message translates to:
  /// **'Forever'**
  String get roomMuteForever;

  /// No description provided for @roomUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get roomUnmute;

  /// No description provided for @roomMarkUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get roomMarkUnread;

  /// No description provided for @roomMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get roomMarkRead;

  /// No description provided for @personAliasNote.
  ///
  /// In en, this message translates to:
  /// **'Nickname and note'**
  String get personAliasNote;

  /// No description provided for @personAlias.
  ///
  /// In en, this message translates to:
  /// **'Nickname (only you see it)'**
  String get personAlias;

  /// No description provided for @personNote.
  ///
  /// In en, this message translates to:
  /// **'Note (only you see it)'**
  String get personNote;

  /// No description provided for @msgReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get msgReply;

  /// No description provided for @msgReplyQuote.
  ///
  /// In en, this message translates to:
  /// **'Reply with quote'**
  String get msgReplyQuote;

  /// No description provided for @msgForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get msgForward;

  /// No description provided for @msgSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get msgSelect;

  /// No description provided for @msgForwardedFrom.
  ///
  /// In en, this message translates to:
  /// **'Forwarded from {name}'**
  String msgForwardedFrom(String name);

  /// No description provided for @msgForwardTitle.
  ///
  /// In en, this message translates to:
  /// **'Forward to…'**
  String get msgForwardTitle;

  /// No description provided for @msgForwarded.
  ///
  /// In en, this message translates to:
  /// **'Forwarded'**
  String get msgForwarded;

  /// No description provided for @msgSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'Selected: {count}'**
  String msgSelectedCount(int count);

  /// No description provided for @msgDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete the selected messages?'**
  String get msgDeleteSelected;

  /// No description provided for @msgCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get msgCopied;

  /// No description provided for @fmtBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get fmtBold;

  /// No description provided for @fmtItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get fmtItalic;

  /// No description provided for @fmtUnderline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get fmtUnderline;

  /// No description provided for @fmtStrike.
  ///
  /// In en, this message translates to:
  /// **'Strikethrough'**
  String get fmtStrike;

  /// No description provided for @fmtCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get fmtCode;

  /// No description provided for @fmtSpoiler.
  ///
  /// In en, this message translates to:
  /// **'Spoiler'**
  String get fmtSpoiler;

  /// No description provided for @msgEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get msgEdit;

  /// No description provided for @msgCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get msgCopy;

  /// No description provided for @msgCopySelected.
  ///
  /// In en, this message translates to:
  /// **'Copy selected text'**
  String get msgCopySelected;

  /// No description provided for @msgDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get msgDelete;

  /// No description provided for @msgDeleteForMe.
  ///
  /// In en, this message translates to:
  /// **'Delete for me'**
  String get msgDeleteForMe;

  /// No description provided for @msgDeleteForAll.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone'**
  String get msgDeleteForAll;

  /// No description provided for @msgRetry.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get msgRetry;

  /// No description provided for @msgDiscard.
  ///
  /// In en, this message translates to:
  /// **'Delete draft'**
  String get msgDiscard;

  /// No description provided for @memberJoined.
  ///
  /// In en, this message translates to:
  /// **'{name} joined the group'**
  String memberJoined(String name);

  /// No description provided for @memberInvited.
  ///
  /// In en, this message translates to:
  /// **'{name} was invited'**
  String memberInvited(String name);

  /// No description provided for @memberLeft.
  ///
  /// In en, this message translates to:
  /// **'{name} left the group'**
  String memberLeft(String name);

  /// No description provided for @memberKicked.
  ///
  /// In en, this message translates to:
  /// **'{name} was removed from the group'**
  String memberKicked(String name);

  /// No description provided for @roomRenamedTo.
  ///
  /// In en, this message translates to:
  /// **'{who} renamed the group to “{name}”'**
  String roomRenamedTo(String who, String name);

  /// No description provided for @composerHint.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get composerHint;

  /// No description provided for @composerSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get composerSend;

  /// No description provided for @composerAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach a file'**
  String get composerAttach;

  /// No description provided for @composerEditing.
  ///
  /// In en, this message translates to:
  /// **'Editing message'**
  String get composerEditing;

  /// No description provided for @composerReplyTo.
  ///
  /// In en, this message translates to:
  /// **'Reply to {name}: {text}'**
  String composerReplyTo(String name, String text);

  /// No description provided for @fileSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get fileSave;

  /// No description provided for @fileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved: {path}'**
  String fileSaved(String path);

  /// No description provided for @fileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'File unavailable'**
  String get fileUnavailable;

  /// No description provided for @sizeBytes.
  ///
  /// In en, this message translates to:
  /// **'{n} B'**
  String sizeBytes(int n);

  /// No description provided for @sizeKb.
  ///
  /// In en, this message translates to:
  /// **'{n} KB'**
  String sizeKb(String n);

  /// No description provided for @sizeMb.
  ///
  /// In en, this message translates to:
  /// **'{n} MB'**
  String sizeMb(String n);

  /// No description provided for @sizeGb.
  ///
  /// In en, this message translates to:
  /// **'{n} GB'**
  String sizeGb(String n);

  /// No description provided for @groupNew.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupNew;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get groupName;

  /// No description provided for @groupPick.
  ///
  /// In en, this message translates to:
  /// **'Who to add:'**
  String get groupPick;

  /// No description provided for @groupNoContacts.
  ///
  /// In en, this message translates to:
  /// **'No contacts yet. You can add members later.'**
  String get groupNoContacts;

  /// No description provided for @groupCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get groupCreate;

  /// No description provided for @groupCantAdd.
  ///
  /// In en, this message translates to:
  /// **'You can only add people from your contacts'**
  String get groupCantAdd;

  /// No description provided for @groupLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get groupLeave;

  /// No description provided for @membersTitle.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get membersTitle;

  /// No description provided for @membersAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get membersAdd;

  /// No description provided for @membersYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String membersYou(String name);

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'owner'**
  String get roleOwner;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'admin'**
  String get roleAdmin;

  /// No description provided for @contactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get contactsTitle;

  /// No description provided for @contactsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name or name@server'**
  String get contactsSearchHint;

  /// No description provided for @contactsNotFound.
  ///
  /// In en, this message translates to:
  /// **'Nobody found'**
  String get contactsNotFound;

  /// No description provided for @contactsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get contactsAdd;

  /// No description provided for @contactsWrite.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get contactsWrite;

  /// No description provided for @contactsRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get contactsRequestSent;

  /// No description provided for @contactsIncoming.
  ///
  /// In en, this message translates to:
  /// **'Want to add you'**
  String get contactsIncoming;

  /// No description provided for @contactsAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get contactsAccept;

  /// No description provided for @contactsDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get contactsDecline;

  /// No description provided for @contactsList.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get contactsList;

  /// No description provided for @contactsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody here yet. Find someone by name or address and send a request.'**
  String get contactsEmpty;

  /// No description provided for @contactsOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Your requests'**
  String get contactsOutgoing;

  /// No description provided for @contactsCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get contactsCancelRequest;

  /// No description provided for @contactsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get contactsBlocked;

  /// No description provided for @contactsUnblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get contactsUnblock;

  /// No description provided for @contactsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from contacts'**
  String get contactsRemove;

  /// No description provided for @contactsBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get contactsBlock;

  /// No description provided for @contactsMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get contactsMore;

  /// No description provided for @contactsForbidden.
  ///
  /// In en, this message translates to:
  /// **'This action is not available'**
  String get contactsForbidden;

  /// No description provided for @contactsNeedAccept.
  ///
  /// In en, this message translates to:
  /// **'You can write after they accept your request'**
  String get contactsNeedAccept;

  /// No description provided for @authRegister.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get authRegister;

  /// No description provided for @authLogin.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get authLogin;

  /// No description provided for @authCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get authCancel;

  /// No description provided for @authServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get authServer;

  /// No description provided for @authServerHint.
  ///
  /// In en, this message translates to:
  /// **'example.org'**
  String get authServerHint;

  /// No description provided for @authServerOrLinkHint.
  ///
  /// In en, this message translates to:
  /// **'example.org or an invite link'**
  String get authServerOrLinkHint;

  /// No description provided for @authServerApply.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get authServerApply;

  /// No description provided for @authServerSearching.
  ///
  /// In en, this message translates to:
  /// **'Looking for a server…'**
  String get authServerSearching;

  /// No description provided for @authServerLine.
  ///
  /// In en, this message translates to:
  /// **'Server: {domain}'**
  String authServerLine(String domain);

  /// No description provided for @authServerChange.
  ///
  /// In en, this message translates to:
  /// **'Another server'**
  String get authServerChange;

  /// No description provided for @authUsername.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get authUsername;

  /// No description provided for @authUsernameHint.
  ///
  /// In en, this message translates to:
  /// **'Latin letters, digits, dot, _ and -'**
  String get authUsernameHint;

  /// No description provided for @authAddressPreview.
  ///
  /// In en, this message translates to:
  /// **'Your address: {address}'**
  String authAddressPreview(String address);

  /// No description provided for @authInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get authInvite;

  /// No description provided for @authInviteHint.
  ///
  /// In en, this message translates to:
  /// **'The server owner gives it to you'**
  String get authInviteHint;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authPasswordWarning.
  ///
  /// In en, this message translates to:
  /// **'The password encrypts your key and never leaves this device. It cannot be recovered, so remember it.'**
  String get authPasswordWarning;

  /// No description provided for @authCreate.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreate;

  /// No description provided for @authNameTaken.
  ///
  /// In en, this message translates to:
  /// **'This name is taken'**
  String get authNameTaken;

  /// No description provided for @authInviteWrong.
  ///
  /// In en, this message translates to:
  /// **'The invite code is wrong or already used'**
  String get authInviteWrong;

  /// No description provided for @authBadInput.
  ///
  /// In en, this message translates to:
  /// **'Check the name and password'**
  String get authBadInput;

  /// No description provided for @authLoginField.
  ///
  /// In en, this message translates to:
  /// **'Name or address'**
  String get authLoginField;

  /// No description provided for @authLoginHint.
  ///
  /// In en, this message translates to:
  /// **'name or name@{server}'**
  String authLoginHint(String server);

  /// No description provided for @authWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong name or password'**
  String get authWrongPassword;

  /// No description provided for @accountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accountsTitle;

  /// No description provided for @accountsCurrent.
  ///
  /// In en, this message translates to:
  /// **'{address} · current'**
  String accountsCurrent(String address);

  /// No description provided for @accountsSwitch.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get accountsSwitch;

  /// No description provided for @accountsLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get accountsLogout;

  /// No description provided for @accountsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get accountsAdd;

  /// No description provided for @errorInvalidUrl.
  ///
  /// In en, this message translates to:
  /// **'This does not look like a server address'**
  String get errorInvalidUrl;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'The server is not responding. Check the address and your internet connection'**
  String get errorNetwork;

  /// No description provided for @errorNotKoksha.
  ///
  /// In en, this message translates to:
  /// **'There is no Koksha server at this address'**
  String get errorNotKoksha;

  /// No description provided for @errorApi.
  ///
  /// In en, this message translates to:
  /// **'The server returned an error: {code}'**
  String errorApi(String code);

  /// No description provided for @errorInvalidAddress.
  ///
  /// In en, this message translates to:
  /// **'Invalid name. Use Latin letters, digits, dot, _ and -'**
  String get errorInvalidAddress;

  /// No description provided for @errorCrypto.
  ///
  /// In en, this message translates to:
  /// **'Could not decrypt the account key'**
  String get errorCrypto;

  /// No description provided for @errorRegistrationClosed.
  ///
  /// In en, this message translates to:
  /// **'Sign-up is closed on this server'**
  String get errorRegistrationClosed;

  /// No description provided for @errorNoServer.
  ///
  /// In en, this message translates to:
  /// **'No server is responding. Check your internet connection'**
  String get errorNoServer;

  /// No description provided for @errorIncompatible.
  ///
  /// In en, this message translates to:
  /// **'The server version does not match this version of the app'**
  String get errorIncompatible;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a little'**
  String get errorRateLimited;

  /// No description provided for @errorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The other server is not responding right now. Try again later'**
  String get errorUnavailable;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'The session is no longer valid, log in again'**
  String get errorUnauthorized;

  /// No description provided for @errorGone.
  ///
  /// In en, this message translates to:
  /// **'This account has moved to another server'**
  String get errorGone;

  /// No description provided for @errorMovedTo.
  ///
  /// In en, this message translates to:
  /// **'This account has moved. New address: {address}'**
  String errorMovedTo(String address);

  /// No description provided for @errorStorage.
  ///
  /// In en, this message translates to:
  /// **'Could not open the data on this device'**
  String get errorStorage;

  /// No description provided for @errorIo.
  ///
  /// In en, this message translates to:
  /// **'Could not read or write the file'**
  String get errorIo;

  /// No description provided for @errorSshAuth.
  ///
  /// In en, this message translates to:
  /// **'The VPS rejected the login, password or key. It must be root or a user with sudo'**
  String get errorSshAuth;

  /// No description provided for @errorHostKeyChanged.
  ///
  /// In en, this message translates to:
  /// **'The VPS key has changed since the last login. If you did not reinstall the system, stop here: someone may be impersonating it'**
  String get errorHostKeyChanged;

  /// No description provided for @errorInstall.
  ///
  /// In en, this message translates to:
  /// **'Installation stopped: {details}'**
  String errorInstall(String details);

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get errorUnknown;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// No description provided for @settingTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingTheme;

  /// No description provided for @settingThemeDescription.
  ///
  /// In en, this message translates to:
  /// **'Colours of the whole app'**
  String get settingThemeDescription;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeGray.
  ///
  /// In en, this message translates to:
  /// **'Gray'**
  String get themeGray;

  /// No description provided for @themeNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get themeNight;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @showcaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Component showcase'**
  String get showcaseTitle;

  /// No description provided for @showcaseIntro.
  ///
  /// In en, this message translates to:
  /// **'Every interface component in every theme. A new component appears here first.'**
  String get showcaseIntro;

  /// No description provided for @showcaseSample.
  ///
  /// In en, this message translates to:
  /// **'Sample text'**
  String get showcaseSample;

  /// No description provided for @showcasePrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get showcasePrimary;

  /// No description provided for @showcaseSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get showcaseSecondary;

  /// No description provided for @showcaseDanger.
  ///
  /// In en, this message translates to:
  /// **'Danger'**
  String get showcaseDanger;

  /// No description provided for @showcaseGhost.
  ///
  /// In en, this message translates to:
  /// **'Ghost'**
  String get showcaseGhost;

  /// No description provided for @showcaseBusy.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get showcaseBusy;

  /// No description provided for @showcaseDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get showcaseDisabled;

  /// No description provided for @showcaseFieldError.
  ///
  /// In en, this message translates to:
  /// **'Error text'**
  String get showcaseFieldError;

  /// No description provided for @settingsSectionNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsSectionNotifications;

  /// No description provided for @settingsSectionDesktop.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get settingsSectionDesktop;

  /// No description provided for @settingNotifyHide.
  ///
  /// In en, this message translates to:
  /// **'Hide in notifications'**
  String get settingNotifyHide;

  /// No description provided for @settingNotifyHideDescription.
  ///
  /// In en, this message translates to:
  /// **'Hidden things become dots. Put the mouse on a notification to read it.'**
  String get settingNotifyHideDescription;

  /// No description provided for @settingNotifyHideSystem.
  ///
  /// In en, this message translates to:
  /// **'The system shows notifications without the hidden things: “New message” instead of the text, Koksha instead of the name.'**
  String get settingNotifyHideSystem;

  /// No description provided for @notifyHideNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get notifyHideNothing;

  /// No description provided for @notifyHideText.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get notifyHideText;

  /// No description provided for @notifyHideAll.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get notifyHideAll;

  /// No description provided for @settingNotifyHideFromViewers.
  ///
  /// In en, this message translates to:
  /// **'Hide from stream viewers'**
  String get settingNotifyHideFromViewers;

  /// No description provided for @settingNotifyHideFromViewersDescription.
  ///
  /// In en, this message translates to:
  /// **'You read notifications as usual, and viewers see only dots.'**
  String get settingNotifyHideFromViewersDescription;

  /// No description provided for @settingNotifyHideFromViewersSystem.
  ///
  /// In en, this message translates to:
  /// **'While you share the screen, notifications say only “New message”.'**
  String get settingNotifyHideFromViewersSystem;

  /// No description provided for @notificationPicture.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get notificationPicture;

  /// No description provided for @settingCloseToTray.
  ///
  /// In en, this message translates to:
  /// **'Close to tray'**
  String get settingCloseToTray;

  /// No description provided for @settingCloseToTrayDescription.
  ///
  /// In en, this message translates to:
  /// **'The close button hides the window, the app stays in the tray'**
  String get settingCloseToTrayDescription;

  /// No description provided for @settingAutostart.
  ///
  /// In en, this message translates to:
  /// **'Start with the system'**
  String get settingAutostart;

  /// No description provided for @settingAutostartDescription.
  ///
  /// In en, this message translates to:
  /// **'The app starts hidden in the tray'**
  String get settingAutostartDescription;

  /// No description provided for @settingScreenAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on during a call'**
  String get settingScreenAwake;

  /// No description provided for @settingScreenAwakeDescription.
  ///
  /// In en, this message translates to:
  /// **'The computer or the phone does not fall asleep while you are in a call.'**
  String get settingScreenAwakeDescription;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get profileSave;

  /// No description provided for @profileDiscoverable.
  ///
  /// In en, this message translates to:
  /// **'Let people find me by name'**
  String get profileDiscoverable;

  /// No description provided for @profileDiscoverableDescription.
  ///
  /// In en, this message translates to:
  /// **'People on this and other servers will find you in search. Your full address always works'**
  String get profileDiscoverableDescription;

  /// No description provided for @notificationNewMessage.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get notificationNewMessage;

  /// No description provided for @trayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get trayOpen;

  /// No description provided for @trayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayQuit;

  /// No description provided for @notificationChannel.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get notificationChannel;

  /// No description provided for @callStart.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callStart;

  /// No description provided for @callJoin.
  ///
  /// In en, this message translates to:
  /// **'Join call'**
  String get callJoin;

  /// No description provided for @callIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming call'**
  String get callIncoming;

  /// No description provided for @callIncomingGroup.
  ///
  /// In en, this message translates to:
  /// **'{name} is calling'**
  String callIncomingGroup(String name);

  /// No description provided for @callAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get callAccept;

  /// No description provided for @callDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get callDecline;

  /// No description provided for @callHangUp.
  ///
  /// In en, this message translates to:
  /// **'Hang up'**
  String get callHangUp;

  /// No description provided for @callMicOn.
  ///
  /// In en, this message translates to:
  /// **'Turn microphone on'**
  String get callMicOn;

  /// No description provided for @callMicOff.
  ///
  /// In en, this message translates to:
  /// **'Turn microphone off'**
  String get callMicOff;

  /// No description provided for @callCameraOn.
  ///
  /// In en, this message translates to:
  /// **'Turn camera on'**
  String get callCameraOn;

  /// No description provided for @callCameraOff.
  ///
  /// In en, this message translates to:
  /// **'Turn camera off'**
  String get callCameraOff;

  /// No description provided for @callConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get callConnecting;

  /// No description provided for @callWaitingKey.
  ///
  /// In en, this message translates to:
  /// **'Getting the encryption key…'**
  String get callWaitingKey;

  /// No description provided for @callWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an answer'**
  String get callWaiting;

  /// No description provided for @callEncrypted.
  ///
  /// In en, this message translates to:
  /// **'The call is encrypted'**
  String get callEncrypted;

  /// No description provided for @callYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get callYou;

  /// No description provided for @callDeclinedBy.
  ///
  /// In en, this message translates to:
  /// **'{name} cannot answer'**
  String callDeclinedBy(String name);

  /// No description provided for @settingsSectionCalls.
  ///
  /// In en, this message translates to:
  /// **'Voice and microphone'**
  String get settingsSectionCalls;

  /// No description provided for @settingsSectionSounds.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get settingsSectionSounds;

  /// No description provided for @soundThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound theme'**
  String get soundThemeTitle;

  /// No description provided for @soundThemeHint.
  ///
  /// In en, this message translates to:
  /// **'A theme changes all sounds except your own files. Below, each one can be chosen separately.'**
  String get soundThemeHint;

  /// No description provided for @soundThemeCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get soundThemeCalm;

  /// No description provided for @soundThemeNewYear.
  ///
  /// In en, this message translates to:
  /// **'New Year'**
  String get soundThemeNewYear;

  /// No description provided for @soundThemeAlien.
  ///
  /// In en, this message translates to:
  /// **'Alien'**
  String get soundThemeAlien;

  /// No description provided for @soundThemeRetro.
  ///
  /// In en, this message translates to:
  /// **'8-bit'**
  String get soundThemeRetro;

  /// No description provided for @soundThemeDrops.
  ///
  /// In en, this message translates to:
  /// **'Drops and birds'**
  String get soundThemeDrops;

  /// No description provided for @soundThemePiano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get soundThemePiano;

  /// No description provided for @soundVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume of the app sounds'**
  String get soundVolume;

  /// No description provided for @soundMessage.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get soundMessage;

  /// No description provided for @soundRing.
  ///
  /// In en, this message translates to:
  /// **'Incoming call'**
  String get soundRing;

  /// No description provided for @soundRingback.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an answer'**
  String get soundRingback;

  /// No description provided for @soundJoin.
  ///
  /// In en, this message translates to:
  /// **'Someone joined a call'**
  String get soundJoin;

  /// No description provided for @soundLeave.
  ///
  /// In en, this message translates to:
  /// **'Someone left a call'**
  String get soundLeave;

  /// No description provided for @soundStreamStart.
  ///
  /// In en, this message translates to:
  /// **'Someone started a stream'**
  String get soundStreamStart;

  /// No description provided for @soundStreamStop.
  ///
  /// In en, this message translates to:
  /// **'A stream ended'**
  String get soundStreamStop;

  /// No description provided for @soundViewerJoin.
  ///
  /// In en, this message translates to:
  /// **'Someone joined a stream'**
  String get soundViewerJoin;

  /// No description provided for @soundViewerLeave.
  ///
  /// In en, this message translates to:
  /// **'Someone left a stream'**
  String get soundViewerLeave;

  /// No description provided for @soundSwitchOn.
  ///
  /// In en, this message translates to:
  /// **'Microphone or sound on'**
  String get soundSwitchOn;

  /// No description provided for @soundSwitchOff.
  ///
  /// In en, this message translates to:
  /// **'Microphone or sound off'**
  String get soundSwitchOff;

  /// No description provided for @soundUpdate.
  ///
  /// In en, this message translates to:
  /// **'An update is ready'**
  String get soundUpdate;

  /// No description provided for @soundAsTheme.
  ///
  /// In en, this message translates to:
  /// **'As in the theme'**
  String get soundAsTheme;

  /// No description provided for @soundNone.
  ///
  /// In en, this message translates to:
  /// **'No sound'**
  String get soundNone;

  /// No description provided for @soundPickFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file…'**
  String get soundPickFile;

  /// No description provided for @soundListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get soundListen;

  /// No description provided for @soundTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is too large, up to 10 MB is possible'**
  String get soundTooLarge;

  /// No description provided for @settingNoiseSuppression.
  ///
  /// In en, this message translates to:
  /// **'Noise suppression'**
  String get settingNoiseSuppression;

  /// No description provided for @settingMicDenoise.
  ///
  /// In en, this message translates to:
  /// **'Remove recorded noise'**
  String get settingMicDenoise;

  /// No description provided for @settingMicDenoiseDescription.
  ///
  /// In en, this message translates to:
  /// **'Record the constant noise of your room (a fan, hum) once, and it is cut out of the voice. Needs no neural network and hardly loads the computer.'**
  String get settingMicDenoiseDescription;

  /// No description provided for @micNoiseRecord.
  ///
  /// In en, this message translates to:
  /// **'Record noise'**
  String get micNoiseRecord;

  /// No description provided for @micNoiseRecordAgain.
  ///
  /// In en, this message translates to:
  /// **'Record noise again'**
  String get micNoiseRecordAgain;

  /// No description provided for @micNoiseRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording, keep quiet for 4 seconds…'**
  String get micNoiseRecording;

  /// No description provided for @micNoiseFailed.
  ///
  /// In en, this message translates to:
  /// **'Nothing was heard. Check that the right microphone is chosen and try again.'**
  String get micNoiseFailed;

  /// No description provided for @micNoiseReady.
  ///
  /// In en, this message translates to:
  /// **'The noise of this microphone is recorded. Record it again if the noise or the microphone volume has changed.'**
  String get micNoiseReady;

  /// No description provided for @micNoiseMissing.
  ///
  /// In en, this message translates to:
  /// **'No noise recorded for this microphone yet. Press the button and keep quiet for 4 seconds.'**
  String get micNoiseMissing;

  /// No description provided for @micCalTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone calibration'**
  String get micCalTitle;

  /// No description provided for @micCalOpen.
  ///
  /// In en, this message translates to:
  /// **'Calibrate microphone'**
  String get micCalOpen;

  /// No description provided for @micCalNote.
  ///
  /// In en, this message translates to:
  /// **'Records the noise of the room and tunes the volume to your usual voice, whisper and shout.'**
  String get micCalNote;

  /// No description provided for @micCalResult.
  ///
  /// In en, this message translates to:
  /// **'{name}: {level}, automatic gain {gain}'**
  String micCalResult(String name, String level, String gain);

  /// No description provided for @micCalResultOff.
  ///
  /// In en, this message translates to:
  /// **'{name}: {level}'**
  String micCalResultOff(String name, String level);

  /// No description provided for @micCalInCall.
  ///
  /// In en, this message translates to:
  /// **'Not available during a call.'**
  String get micCalInCall;

  /// No description provided for @micCalIntro.
  ///
  /// In en, this message translates to:
  /// **'The app will learn how your microphone sounds: it will record the noise of the room, then you will read a short text in your usual voice, whisper and shout. It takes about a minute. You can do it again at any time in “Voice and microphone”.'**
  String get micCalIntro;

  /// No description provided for @micCalStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get micCalStart;

  /// No description provided for @micCalLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get micCalLater;

  /// No description provided for @micCalStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String micCalStep(int step, int total);

  /// No description provided for @micCalQuiet.
  ///
  /// In en, this message translates to:
  /// **'Silence'**
  String get micCalQuiet;

  /// No description provided for @micCalQuietText.
  ///
  /// In en, this message translates to:
  /// **'Keep quiet for 4 seconds: the noise of the room will be recorded. You can remove it from your voice later in the microphone settings.'**
  String get micCalQuietText;

  /// No description provided for @micCalNormal.
  ///
  /// In en, this message translates to:
  /// **'Usual voice'**
  String get micCalNormal;

  /// No description provided for @micCalNormalText.
  ///
  /// In en, this message translates to:
  /// **'Press “Record” and read the text the way you usually talk to friends.'**
  String get micCalNormalText;

  /// No description provided for @micCalReadNormal.
  ///
  /// In en, this message translates to:
  /// **'It was quiet in the city that morning. Shops were just opening, and the smell of fresh bread drifted down the street. I took my coffee, sat by the window and thought that a good day starts with a good talk.'**
  String get micCalReadNormal;

  /// No description provided for @micCalWhisper.
  ///
  /// In en, this message translates to:
  /// **'Whisper'**
  String get micCalWhisper;

  /// No description provided for @micCalWhisperText.
  ///
  /// In en, this message translates to:
  /// **'Now read this in a whisper, as if someone is asleep nearby.'**
  String get micCalWhisperText;

  /// No description provided for @micCalReadWhisper.
  ///
  /// In en, this message translates to:
  /// **'Quiet, please, the children are asleep. Let us talk softly and switch off the light in the hall.'**
  String get micCalReadWhisper;

  /// No description provided for @micCalShout.
  ///
  /// In en, this message translates to:
  /// **'Shout'**
  String get micCalShout;

  /// No description provided for @micCalShoutText.
  ///
  /// In en, this message translates to:
  /// **'Say this loudly, the way you do when a game gets heated.'**
  String get micCalShoutText;

  /// No description provided for @micCalReadShout.
  ///
  /// In en, this message translates to:
  /// **'Come here, quick! We won! I can\'t believe it, we really won!'**
  String get micCalReadShout;

  /// No description provided for @micCalDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get micCalDone;

  /// No description provided for @micCalDoneText.
  ///
  /// In en, this message translates to:
  /// **'The microphone is tuned, automatic gain is on. Listen to yourself, preferably in headphones.'**
  String get micCalDoneText;

  /// No description provided for @micCalFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get micCalFinish;

  /// No description provided for @micCalSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip step'**
  String get micCalSkip;

  /// No description provided for @micCalRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get micCalRecord;

  /// No description provided for @micCalAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get micCalAgain;

  /// No description provided for @micCalListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get micCalListening;

  /// No description provided for @micCalNothing.
  ///
  /// In en, this message translates to:
  /// **'No voice was heard. Speak closer to the microphone or check that the right one is chosen.'**
  String get micCalNothing;

  /// No description provided for @micCalTooLoud.
  ///
  /// In en, this message translates to:
  /// **'That was almost as loud as your usual voice. Try a quieter whisper.'**
  String get micCalTooLoud;

  /// No description provided for @micCalTooQuiet.
  ///
  /// In en, this message translates to:
  /// **'That was almost as quiet as your usual voice. Try louder.'**
  String get micCalTooQuiet;

  /// No description provided for @settingEchoCancellation.
  ///
  /// In en, this message translates to:
  /// **'Echo cancellation'**
  String get settingEchoCancellation;

  /// No description provided for @settingEchoCancellationDescription.
  ///
  /// In en, this message translates to:
  /// **'Needed when others are heard through speakers'**
  String get settingEchoCancellationDescription;

  /// No description provided for @settingEchoCancellationPhone.
  ///
  /// In en, this message translates to:
  /// **'Needed when the others are heard from the loudspeaker'**
  String get settingEchoCancellationPhone;

  /// No description provided for @settingHighPass.
  ///
  /// In en, this message translates to:
  /// **'Low-frequency suppression'**
  String get settingHighPass;

  /// No description provided for @settingHighPassDescription.
  ///
  /// In en, this message translates to:
  /// **'Removes low hum and desk knocks'**
  String get settingHighPassDescription;

  /// No description provided for @callScreenShare.
  ///
  /// In en, this message translates to:
  /// **'Share screen'**
  String get callScreenShare;

  /// No description provided for @callScreenStop.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get callScreenStop;

  /// No description provided for @callScreenPick.
  ///
  /// In en, this message translates to:
  /// **'What to share'**
  String get callScreenPick;

  /// No description provided for @callScreenScreens.
  ///
  /// In en, this message translates to:
  /// **'Screens'**
  String get callScreenScreens;

  /// No description provided for @callScreenWindows.
  ///
  /// In en, this message translates to:
  /// **'Windows'**
  String get callScreenWindows;

  /// No description provided for @callScreenNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing to share'**
  String get callScreenNone;

  /// No description provided for @callScreenMinimized.
  ///
  /// In en, this message translates to:
  /// **'Minimized'**
  String get callScreenMinimized;

  /// No description provided for @callScreenWillOpen.
  ///
  /// In en, this message translates to:
  /// **'The window will open when the stream starts.'**
  String get callScreenWillOpen;

  /// No description provided for @callScreenStart.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get callScreenStart;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @callScreenOf.
  ///
  /// In en, this message translates to:
  /// **'Stream ({name})'**
  String callScreenOf(String name);

  /// No description provided for @callViewers.
  ///
  /// In en, this message translates to:
  /// **'Watching'**
  String get callViewers;

  /// No description provided for @zoomReset.
  ///
  /// In en, this message translates to:
  /// **'{percent}% · Reset'**
  String zoomReset(int percent);

  /// No description provided for @navServers.
  ///
  /// In en, this message translates to:
  /// **'Koksha hosting'**
  String get navServers;

  /// No description provided for @authOwnServer.
  ///
  /// In en, this message translates to:
  /// **'Set up your own server'**
  String get authOwnServer;

  /// No description provided for @serversTitle.
  ///
  /// In en, this message translates to:
  /// **'Own server'**
  String get serversTitle;

  /// No description provided for @serversIntro.
  ///
  /// In en, this message translates to:
  /// **'Your own server can run on any VPS with Debian or Ubuntu. You need its address, login and a password or SSH key. The password and key are never saved, the app asks for them again before an update or a backup.'**
  String get serversIntro;

  /// No description provided for @serversInstall.
  ///
  /// In en, this message translates to:
  /// **'Install on your server'**
  String get serversInstall;

  /// No description provided for @serversRegister.
  ///
  /// In en, this message translates to:
  /// **'Sign up on it'**
  String get serversRegister;

  /// No description provided for @serversUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get serversUpdate;

  /// No description provided for @serversStatus.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get serversStatus;

  /// No description provided for @serversBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up'**
  String get serversBackup;

  /// No description provided for @serversCopyInvite.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get serversCopyInvite;

  /// No description provided for @serversInviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get serversInviteCopied;

  /// No description provided for @serversRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from the list'**
  String get serversRemove;

  /// No description provided for @serversRemoveText.
  ///
  /// In en, this message translates to:
  /// **'The server keeps running on the VPS, the app will simply forget about it.'**
  String get serversRemoveText;

  /// No description provided for @serversMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get serversMore;

  /// No description provided for @serversHost.
  ///
  /// In en, this message translates to:
  /// **'VPS address'**
  String get serversHost;

  /// No description provided for @serversHostHint.
  ///
  /// In en, this message translates to:
  /// **'IP or domain'**
  String get serversHostHint;

  /// No description provided for @serversPort.
  ///
  /// In en, this message translates to:
  /// **'SSH port'**
  String get serversPort;

  /// No description provided for @serversUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get serversUser;

  /// No description provided for @serversAuthPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get serversAuthPassword;

  /// No description provided for @serversAuthKey.
  ///
  /// In en, this message translates to:
  /// **'SSH key'**
  String get serversAuthKey;

  /// No description provided for @serversPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get serversPassword;

  /// No description provided for @serversSecretHelper.
  ///
  /// In en, this message translates to:
  /// **'Not saved, only needed for this task'**
  String get serversSecretHelper;

  /// No description provided for @serversKey.
  ///
  /// In en, this message translates to:
  /// **'Private key'**
  String get serversKey;

  /// No description provided for @serversKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Contents of the key file, for example id_ed25519'**
  String get serversKeyHint;

  /// No description provided for @serversKeyPick.
  ///
  /// In en, this message translates to:
  /// **'Load from file'**
  String get serversKeyPick;

  /// No description provided for @serversKeyPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Key passphrase, if any'**
  String get serversKeyPassphrase;

  /// No description provided for @serversNeedHost.
  ///
  /// In en, this message translates to:
  /// **'Enter the VPS address'**
  String get serversNeedHost;

  /// No description provided for @serversNeedUser.
  ///
  /// In en, this message translates to:
  /// **'Enter the user'**
  String get serversNeedUser;

  /// No description provided for @serversNeedPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter the password'**
  String get serversNeedPassword;

  /// No description provided for @serversNeedKey.
  ///
  /// In en, this message translates to:
  /// **'Paste the key'**
  String get serversNeedKey;

  /// No description provided for @serversNeedDomain.
  ///
  /// In en, this message translates to:
  /// **'Enter the domain'**
  String get serversNeedDomain;

  /// No description provided for @serversBadPort.
  ///
  /// In en, this message translates to:
  /// **'The port is a number from 1 to 65535'**
  String get serversBadPort;

  /// No description provided for @serversContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get serversContinue;

  /// No description provided for @serversNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get serversNext;

  /// No description provided for @serversBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get serversBack;

  /// No description provided for @serversClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get serversClose;

  /// No description provided for @serversHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get serversHide;

  /// No description provided for @serversHideHint.
  ///
  /// In en, this message translates to:
  /// **'The installation continues, you can follow it in “Own server”.'**
  String get serversHideHint;

  /// No description provided for @serversConfirmKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the server key'**
  String get serversConfirmKeyTitle;

  /// No description provided for @serversConfirmKeyText.
  ///
  /// In en, this message translates to:
  /// **'This is the fingerprint of the VPS key. You can compare it in the hosting panel or by running ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub on the VPS. The app will remember it and warn you if it changes.'**
  String get serversConfirmKeyText;

  /// No description provided for @serversConfirmKey.
  ///
  /// In en, this message translates to:
  /// **'The key is right'**
  String get serversConfirmKey;

  /// No description provided for @serversDetailSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get serversDetailSimple;

  /// No description provided for @serversDetailAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get serversDetailAdvanced;

  /// No description provided for @serversDomain.
  ///
  /// In en, this message translates to:
  /// **'Domain'**
  String get serversDomain;

  /// No description provided for @serversDomainHelper.
  ///
  /// In en, this message translates to:
  /// **'For an IP address a free sslip.io domain is filled in. Your own domain must point to this VPS.'**
  String get serversDomainHelper;

  /// No description provided for @serversAutoUpdate.
  ///
  /// In en, this message translates to:
  /// **'Automatic updates'**
  String get serversAutoUpdate;

  /// No description provided for @serversAutoUpdateDescription.
  ///
  /// In en, this message translates to:
  /// **'Checks for a new release every night and returns to the previous one if it does not start'**
  String get serversAutoUpdateDescription;

  /// No description provided for @serversVoice.
  ///
  /// In en, this message translates to:
  /// **'Calls'**
  String get serversVoice;

  /// No description provided for @serversVoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Installs LiveKit for voice and video on the same domain'**
  String get serversVoiceDescription;

  /// No description provided for @serversGeneral.
  ///
  /// In en, this message translates to:
  /// **'Installation'**
  String get serversGeneral;

  /// No description provided for @serversName.
  ///
  /// In en, this message translates to:
  /// **'Server name'**
  String get serversName;

  /// No description provided for @serversRegistration.
  ///
  /// In en, this message translates to:
  /// **'Sign-up'**
  String get serversRegistration;

  /// No description provided for @serversRegInvite.
  ///
  /// In en, this message translates to:
  /// **'By code'**
  String get serversRegInvite;

  /// No description provided for @serversRegOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get serversRegOpen;

  /// No description provided for @serversRegClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get serversRegClosed;

  /// No description provided for @serversRunMode.
  ///
  /// In en, this message translates to:
  /// **'How to run it'**
  String get serversRunMode;

  /// No description provided for @serversRunDocker.
  ///
  /// In en, this message translates to:
  /// **'Docker'**
  String get serversRunDocker;

  /// No description provided for @serversRunSystemd.
  ///
  /// In en, this message translates to:
  /// **'Without Docker'**
  String get serversRunSystemd;

  /// No description provided for @serversCaddy.
  ///
  /// In en, this message translates to:
  /// **'Own web server with HTTPS'**
  String get serversCaddy;

  /// No description provided for @serversCaddyDescription.
  ///
  /// In en, this message translates to:
  /// **'Caddy with a Let\'s Encrypt certificate. Turn it off if the VPS already has a web server: the server will then listen on the port below.'**
  String get serversCaddyDescription;

  /// No description provided for @serversAppPort.
  ///
  /// In en, this message translates to:
  /// **'Server port'**
  String get serversAppPort;

  /// No description provided for @serversMemLimit.
  ///
  /// In en, this message translates to:
  /// **'Memory limit'**
  String get serversMemLimit;

  /// No description provided for @serversImage.
  ///
  /// In en, this message translates to:
  /// **'Own Docker image'**
  String get serversImage;

  /// No description provided for @serversBinaryUrl.
  ///
  /// In en, this message translates to:
  /// **'Link to the server binary'**
  String get serversBinaryUrl;

  /// No description provided for @serversBinaryUrlHelper.
  ///
  /// In en, this message translates to:
  /// **'The koksha-server file for Linux. Leave empty for the latest release'**
  String get serversBinaryUrlHelper;

  /// No description provided for @serversSettings.
  ///
  /// In en, this message translates to:
  /// **'Server settings'**
  String get serversSettings;

  /// No description provided for @serversSettingsHelper.
  ///
  /// In en, this message translates to:
  /// **'An empty field means the default value.'**
  String get serversSettingsHelper;

  /// No description provided for @serversStart.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get serversStart;

  /// No description provided for @serversRunning.
  ///
  /// In en, this message translates to:
  /// **'A task is already running on the server'**
  String get serversRunning;

  /// No description provided for @serversStepCheck.
  ///
  /// In en, this message translates to:
  /// **'Checking the VPS'**
  String get serversStepCheck;

  /// No description provided for @serversStepDeps.
  ///
  /// In en, this message translates to:
  /// **'Installing Docker and dependencies'**
  String get serversStepDeps;

  /// No description provided for @serversStepFiles.
  ///
  /// In en, this message translates to:
  /// **'Settings and files'**
  String get serversStepFiles;

  /// No description provided for @serversStepBinary.
  ///
  /// In en, this message translates to:
  /// **'Downloading the server'**
  String get serversStepBinary;

  /// No description provided for @serversStepStart.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get serversStepStart;

  /// No description provided for @serversStepWait.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the server to respond'**
  String get serversStepWait;

  /// No description provided for @serversStepBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get serversStepBackup;

  /// No description provided for @serversStepDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get serversStepDone;

  /// No description provided for @serversJobInstall.
  ///
  /// In en, this message translates to:
  /// **'Installation'**
  String get serversJobInstall;

  /// No description provided for @serversJobUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get serversJobUpdate;

  /// No description provided for @serversJobStatus.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get serversJobStatus;

  /// No description provided for @serversJobBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get serversJobBackup;

  /// No description provided for @serversJobFailed.
  ///
  /// In en, this message translates to:
  /// **'The task has stopped'**
  String get serversJobFailed;

  /// No description provided for @serversCallsOn.
  ///
  /// In en, this message translates to:
  /// **'Calls are on'**
  String get serversCallsOn;

  /// No description provided for @serversCallsOff.
  ///
  /// In en, this message translates to:
  /// **'Calls are off'**
  String get serversCallsOff;

  /// No description provided for @serversLogShow.
  ///
  /// In en, this message translates to:
  /// **'Show log'**
  String get serversLogShow;

  /// No description provided for @serversLogHide.
  ///
  /// In en, this message translates to:
  /// **'Hide log'**
  String get serversLogHide;

  /// No description provided for @serversLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to {target}'**
  String serversLoginTitle(String target);

  /// No description provided for @serversRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {domain}?'**
  String serversRemoveTitle(String domain);

  /// No description provided for @serversInstalled.
  ///
  /// In en, this message translates to:
  /// **'The server is running: {url}'**
  String serversInstalled(String url);

  /// No description provided for @serversInvite.
  ///
  /// In en, this message translates to:
  /// **'Code for the first account: {code}'**
  String serversInvite(String code);

  /// No description provided for @serversBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved: {path}'**
  String serversBackupSaved(String path);

  /// No description provided for @serversLine.
  ///
  /// In en, this message translates to:
  /// **'{url} · login {login}'**
  String serversLine(String url, String login);

  /// No description provided for @authBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get authBack;

  /// No description provided for @authForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgot;

  /// No description provided for @authRestore.
  ///
  /// In en, this message translates to:
  /// **'Home server gone? Restore on the backup one'**
  String get authRestore;

  /// No description provided for @authNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get authNewPassword;

  /// No description provided for @recoverTitle.
  ///
  /// In en, this message translates to:
  /// **'New password with the phrase'**
  String get recoverTitle;

  /// No description provided for @recoverHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter the account address and the 12-word recovery phrase. Other devices will be logged out.'**
  String get recoverHelp;

  /// No description provided for @recoverSubmit.
  ///
  /// In en, this message translates to:
  /// **'Change password and log in'**
  String get recoverSubmit;

  /// No description provided for @recoverWrongPhrase.
  ///
  /// In en, this message translates to:
  /// **'The phrase does not match this account'**
  String get recoverWrongPhrase;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore on the backup server'**
  String get restoreTitle;

  /// No description provided for @restoreHelp.
  ///
  /// In en, this message translates to:
  /// **'If your server has stopped working, the account can be brought back on the backup server. Your contacts will get the new address.'**
  String get restoreHelp;

  /// No description provided for @restoreServer.
  ///
  /// In en, this message translates to:
  /// **'Backup server'**
  String get restoreServer;

  /// No description provided for @restoreOldAddress.
  ///
  /// In en, this message translates to:
  /// **'Previous address'**
  String get restoreOldAddress;

  /// No description provided for @restoreOldAddressHint.
  ///
  /// In en, this message translates to:
  /// **'name@old.server'**
  String get restoreOldAddressHint;

  /// No description provided for @restoreByPassword.
  ///
  /// In en, this message translates to:
  /// **'Old password'**
  String get restoreByPassword;

  /// No description provided for @restoreByPhrase.
  ///
  /// In en, this message translates to:
  /// **'Phrase'**
  String get restoreByPhrase;

  /// No description provided for @restoreOldPassword.
  ///
  /// In en, this message translates to:
  /// **'Password of the old account'**
  String get restoreOldPassword;

  /// No description provided for @restoreNameHelp.
  ///
  /// In en, this message translates to:
  /// **'Name on the backup server, may stay the same'**
  String get restoreNameHelp;

  /// No description provided for @restoreSubmit.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreSubmit;

  /// No description provided for @restoreWrongSecret.
  ///
  /// In en, this message translates to:
  /// **'The password or phrase does not match'**
  String get restoreWrongSecret;

  /// No description provided for @restoreNoCopy.
  ///
  /// In en, this message translates to:
  /// **'This server has no copy of that account'**
  String get restoreNoCopy;

  /// No description provided for @securityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get securityTitle;

  /// No description provided for @securityContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get securityContinue;

  /// No description provided for @securityWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password'**
  String get securityWrongPassword;

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrase'**
  String get recoveryTitle;

  /// No description provided for @recoveryOn.
  ///
  /// In en, this message translates to:
  /// **'On: you can set a new password with it'**
  String get recoveryOn;

  /// No description provided for @recoveryOff.
  ///
  /// In en, this message translates to:
  /// **'Off: without the password the account is lost'**
  String get recoveryOff;

  /// No description provided for @recoveryEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get recoveryEnable;

  /// No description provided for @recoveryReplace.
  ///
  /// In en, this message translates to:
  /// **'New phrase'**
  String get recoveryReplace;

  /// No description provided for @recoveryDisable.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get recoveryDisable;

  /// No description provided for @recoveryEnableNote.
  ///
  /// In en, this message translates to:
  /// **'A new phrase needs your current password. The previous phrase, if any, will stop working.'**
  String get recoveryEnableNote;

  /// No description provided for @recoveryDisableNote.
  ///
  /// In en, this message translates to:
  /// **'Without the phrase a forgotten password cannot be recovered.'**
  String get recoveryDisableNote;

  /// No description provided for @recoveryDisabled.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrase turned off'**
  String get recoveryDisabled;

  /// No description provided for @recoveryPhrase.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrase'**
  String get recoveryPhrase;

  /// No description provided for @recoveryPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'12 words separated by spaces'**
  String get recoveryPhraseHint;

  /// No description provided for @recoveryPhraseOnce.
  ///
  /// In en, this message translates to:
  /// **'Write these words down and keep them away from the device. They exist nowhere else and cannot be shown again.'**
  String get recoveryPhraseOnce;

  /// No description provided for @recoveryCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get recoveryCopy;

  /// No description provided for @recoveryCopied.
  ///
  /// In en, this message translates to:
  /// **'Phrase copied'**
  String get recoveryCopied;

  /// No description provided for @recoverySaved.
  ///
  /// In en, this message translates to:
  /// **'I wrote it down'**
  String get recoverySaved;

  /// No description provided for @backupServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup server'**
  String get backupServerTitle;

  /// No description provided for @backupServerNone.
  ///
  /// In en, this message translates to:
  /// **'Not chosen, no copy is kept'**
  String get backupServerNone;

  /// No description provided for @backupServerSynced.
  ///
  /// In en, this message translates to:
  /// **'{server}, copy from {time}'**
  String backupServerSynced(String server, String time);

  /// No description provided for @backupServerPending.
  ///
  /// In en, this message translates to:
  /// **'{server}, the copy has not arrived yet'**
  String backupServerPending(String server);

  /// No description provided for @backupServerChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get backupServerChoose;

  /// No description provided for @backupServerChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get backupServerChange;

  /// No description provided for @backupServerHelp.
  ///
  /// In en, this message translates to:
  /// **'The backup server keeps an encrypted copy of your account. If your server disappears, you can restore it with your password or phrase.'**
  String get backupServerHelp;

  /// No description provided for @backupServerRemove.
  ///
  /// In en, this message translates to:
  /// **'Stop using'**
  String get backupServerRemove;

  /// No description provided for @backupServerRemoved.
  ///
  /// In en, this message translates to:
  /// **'Backup server removed'**
  String get backupServerRemoved;

  /// No description provided for @backupServerSet.
  ///
  /// In en, this message translates to:
  /// **'Copy sent to {server}'**
  String backupServerSet(String server);

  /// No description provided for @backupServerRefused.
  ///
  /// In en, this message translates to:
  /// **'This server does not accept copies'**
  String get backupServerRefused;

  /// No description provided for @moveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to another server'**
  String get moveTitle;

  /// No description provided for @moveDescription.
  ///
  /// In en, this message translates to:
  /// **'New address, contacts and groups move with you'**
  String get moveDescription;

  /// No description provided for @moveOpen.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get moveOpen;

  /// No description provided for @moveHelp.
  ///
  /// In en, this message translates to:
  /// **'The account will appear on the new server with the same key. The old server and your contacts get a signed record of the move, group chats continue from the new address.'**
  String get moveHelp;

  /// No description provided for @moveServer.
  ///
  /// In en, this message translates to:
  /// **'New server'**
  String get moveServer;

  /// No description provided for @moveInviteHint.
  ///
  /// In en, this message translates to:
  /// **'If the server asks for it'**
  String get moveInviteHint;

  /// No description provided for @movePasswordHelp.
  ///
  /// In en, this message translates to:
  /// **'Your current password, it stays the same on the new server'**
  String get movePasswordHelp;

  /// No description provided for @moveSubmit.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get moveSubmit;

  /// No description provided for @moveDone.
  ///
  /// In en, this message translates to:
  /// **'Done, your new address: {address}'**
  String moveDone(String address);

  /// No description provided for @moveDoneOldOffline.
  ///
  /// In en, this message translates to:
  /// **'Done, your new address: {address}. The old server did not respond, the new one told your contacts'**
  String moveDoneOldOffline(String address);

  /// No description provided for @errorHost.
  ///
  /// In en, this message translates to:
  /// **'The server did not start: {reason}'**
  String errorHost(String reason);

  /// No description provided for @hostTitle.
  ///
  /// In en, this message translates to:
  /// **'On this computer'**
  String get hostTitle;

  /// No description provided for @hostIntro.
  ///
  /// In en, this message translates to:
  /// **'A server works while the app is open. There can be several.'**
  String get hostIntro;

  /// No description provided for @hostCreate.
  ///
  /// In en, this message translates to:
  /// **'Run locally'**
  String get hostCreate;

  /// No description provided for @hostCreateHelp.
  ///
  /// In en, this message translates to:
  /// **'The server address is chosen once: people\'s addresses depend on it (name@address).'**
  String get hostCreateHelp;

  /// No description provided for @hostName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get hostName;

  /// No description provided for @hostNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example, Home'**
  String get hostNameHint;

  /// No description provided for @hostDomainField.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get hostDomainField;

  /// No description provided for @hostPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get hostPort;

  /// No description provided for @hostCreateSubmit.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get hostCreateSubmit;

  /// No description provided for @hostBadDomain.
  ///
  /// In en, this message translates to:
  /// **'The address is Latin letters and digits with a dot, for example home.lan'**
  String get hostBadDomain;

  /// No description provided for @hostBadPort.
  ///
  /// In en, this message translates to:
  /// **'The port is a number from 1024 to 65535'**
  String get hostBadPort;

  /// No description provided for @hostRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get hostRunning;

  /// No description provided for @hostStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get hostStopped;

  /// No description provided for @hostStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get hostStart;

  /// No description provided for @hostStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get hostStop;

  /// No description provided for @hostAccessRelay.
  ///
  /// In en, this message translates to:
  /// **'Over the internet'**
  String get hostAccessRelay;

  /// No description provided for @hostAccessLocal.
  ///
  /// In en, this message translates to:
  /// **'My network only'**
  String get hostAccessLocal;

  /// No description provided for @hostRelayHelp.
  ///
  /// In en, this message translates to:
  /// **'The server will be reachable from anywhere through a relay, a public Koksha server that passes requests to your computer. No public IP or domain needed. The address looks like pc-….relay-domain and never changes.'**
  String get hostRelayHelp;

  /// No description provided for @hostRelay.
  ///
  /// In en, this message translates to:
  /// **'Relay'**
  String get hostRelay;

  /// No description provided for @hostRelayFieldHelp.
  ///
  /// In en, this message translates to:
  /// **'Address of a public server with the relay turned on'**
  String get hostRelayFieldHelp;

  /// No description provided for @hostDirectOn.
  ///
  /// In en, this message translates to:
  /// **'Direct access through the router: {url}'**
  String hostDirectOn(String url);

  /// No description provided for @hostDirectOff.
  ///
  /// In en, this message translates to:
  /// **'No direct access: the router did not open port 443, everything goes through the relay.'**
  String get hostDirectOff;

  /// No description provided for @errorNotRelay.
  ///
  /// In en, this message translates to:
  /// **'This server does not work as a relay'**
  String get errorNotRelay;

  /// No description provided for @presenceOnline.
  ///
  /// In en, this message translates to:
  /// **'online'**
  String get presenceOnline;

  /// No description provided for @presenceOnlinePhone.
  ///
  /// In en, this message translates to:
  /// **'online from a phone'**
  String get presenceOnlinePhone;

  /// No description provided for @presenceIdle.
  ///
  /// In en, this message translates to:
  /// **'sleeping'**
  String get presenceIdle;

  /// No description provided for @presenceBusy.
  ///
  /// In en, this message translates to:
  /// **'busy'**
  String get presenceBusy;

  /// No description provided for @presenceDnd.
  ///
  /// In en, this message translates to:
  /// **'do not disturb'**
  String get presenceDnd;

  /// No description provided for @presenceLastSeen.
  ///
  /// In en, this message translates to:
  /// **'last seen {when}'**
  String presenceLastSeen(String when);

  /// No description provided for @lastSeenYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday at {time}'**
  String lastSeenYesterday(String time);

  /// No description provided for @lastSeenDate.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String lastSeenDate(String date, String time);

  /// No description provided for @statusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusTitle;

  /// No description provided for @statusOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get statusOnline;

  /// No description provided for @statusBusy.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get statusBusy;

  /// No description provided for @statusDnd.
  ///
  /// In en, this message translates to:
  /// **'Do not disturb'**
  String get statusDnd;

  /// No description provided for @statusInvisible.
  ///
  /// In en, this message translates to:
  /// **'Invisible'**
  String get statusInvisible;

  /// No description provided for @statusBusyNote.
  ///
  /// In en, this message translates to:
  /// **'Others see that you are busy'**
  String get statusBusyNote;

  /// No description provided for @statusDndNote.
  ///
  /// In en, this message translates to:
  /// **'You get no notifications'**
  String get statusDndNote;

  /// No description provided for @statusInvisibleNote.
  ///
  /// In en, this message translates to:
  /// **'Others see you offline'**
  String get statusInvisibleNote;

  /// No description provided for @statusUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String statusUntil(String time);

  /// No description provided for @statusFor15Minutes.
  ///
  /// In en, this message translates to:
  /// **'For 15 minutes'**
  String get statusFor15Minutes;

  /// No description provided for @statusFor1Hour.
  ///
  /// In en, this message translates to:
  /// **'For 1 hour'**
  String get statusFor1Hour;

  /// No description provided for @statusFor8Hours.
  ///
  /// In en, this message translates to:
  /// **'For 8 hours'**
  String get statusFor8Hours;

  /// No description provided for @statusFor24Hours.
  ///
  /// In en, this message translates to:
  /// **'For 24 hours'**
  String get statusFor24Hours;

  /// No description provided for @statusFor3Days.
  ///
  /// In en, this message translates to:
  /// **'For 3 days'**
  String get statusFor3Days;

  /// No description provided for @statusForever.
  ///
  /// In en, this message translates to:
  /// **'Forever'**
  String get statusForever;

  /// No description provided for @statusDescription.
  ///
  /// In en, this message translates to:
  /// **'“Do not disturb” turns notifications off. When invisible, everyone sees you offline and read receipts are hidden.'**
  String get statusDescription;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyTitle;

  /// No description provided for @privacyShowOnline.
  ///
  /// In en, this message translates to:
  /// **'Who can see that I am online'**
  String get privacyShowOnline;

  /// No description provided for @privacyShowOnlineDescription.
  ///
  /// In en, this message translates to:
  /// **'And when you were last here. Exceptions are in the contact menu.'**
  String get privacyShowOnlineDescription;

  /// No description provided for @privacyShowAll.
  ///
  /// In en, this message translates to:
  /// **'Everyone I know'**
  String get privacyShowAll;

  /// No description provided for @privacyShowContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get privacyShowContacts;

  /// No description provided for @privacyShowNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get privacyShowNobody;

  /// No description provided for @privacyReceipts.
  ///
  /// In en, this message translates to:
  /// **'Read receipts'**
  String get privacyReceipts;

  /// No description provided for @privacyReceiptsDescription.
  ///
  /// In en, this message translates to:
  /// **'Others see that you have read their messages'**
  String get privacyReceiptsDescription;

  /// No description provided for @personShowOnline.
  ///
  /// In en, this message translates to:
  /// **'Always show that I am online'**
  String get personShowOnline;

  /// No description provided for @personHideOnline.
  ///
  /// In en, this message translates to:
  /// **'Remove from the “online” exceptions'**
  String get personHideOnline;

  /// No description provided for @msgRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get msgRead;

  /// No description provided for @msgDelivered.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get msgDelivered;

  /// No description provided for @galleryCounter.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total}'**
  String galleryCounter(int n, int total);

  /// No description provided for @fileOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get fileOpen;

  /// No description provided for @audioPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get audioPlay;

  /// No description provided for @audioPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get audioPause;

  /// No description provided for @playbackPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get playbackPrevious;

  /// No description provided for @playbackNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get playbackNext;

  /// No description provided for @playbackSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get playbackSpeed;

  /// No description provided for @playbackVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get playbackVoice;

  /// No description provided for @playbackOpen.
  ///
  /// In en, this message translates to:
  /// **'To the message'**
  String get playbackOpen;

  /// No description provided for @playbackTimes.
  ///
  /// In en, this message translates to:
  /// **'{times}×'**
  String playbackTimes(double times);

  /// No description provided for @attachTitle.
  ///
  /// In en, this message translates to:
  /// **'Send files'**
  String get attachTitle;

  /// No description provided for @attachCaption.
  ///
  /// In en, this message translates to:
  /// **'Caption'**
  String get attachCaption;

  /// No description provided for @attachSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get attachSend;

  /// No description provided for @attachRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get attachRemove;

  /// No description provided for @sendSilent.
  ///
  /// In en, this message translates to:
  /// **'Send without sound'**
  String get sendSilent;

  /// No description provided for @sendSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule…'**
  String get sendSchedule;

  /// No description provided for @sendDisappearing.
  ///
  /// In en, this message translates to:
  /// **'Disappearing message…'**
  String get sendDisappearing;

  /// No description provided for @scheduleInHour.
  ///
  /// In en, this message translates to:
  /// **'In an hour'**
  String get scheduleInHour;

  /// No description provided for @scheduleTonight.
  ///
  /// In en, this message translates to:
  /// **'Today at 20:00'**
  String get scheduleTonight;

  /// No description provided for @scheduleTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow at 9:00'**
  String get scheduleTomorrow;

  /// No description provided for @schedulePick.
  ///
  /// In en, this message translates to:
  /// **'Pick date and time…'**
  String get schedulePick;

  /// No description provided for @scheduleInPast.
  ///
  /// In en, this message translates to:
  /// **'This time has already passed'**
  String get scheduleInPast;

  /// No description provided for @scheduleDone.
  ///
  /// In en, this message translates to:
  /// **'Will be sent {when}'**
  String scheduleDone(String when);

  /// No description provided for @scheduledTitle.
  ///
  /// In en, this message translates to:
  /// **'Scheduled messages'**
  String get scheduledTitle;

  /// No description provided for @scheduledCount.
  ///
  /// In en, this message translates to:
  /// **'Scheduled: {count}'**
  String scheduledCount(int count);

  /// No description provided for @scheduledCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel sending'**
  String get scheduledCancel;

  /// No description provided for @scheduledUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get scheduledUnreadable;

  /// No description provided for @scheduleWhen.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String scheduleWhen(String date, String time);

  /// No description provided for @durSeconds.
  ///
  /// In en, this message translates to:
  /// **'{n} s'**
  String durSeconds(int n);

  /// No description provided for @durMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String durMinutes(int n);

  /// No description provided for @durHours.
  ///
  /// In en, this message translates to:
  /// **'{n} h'**
  String durHours(int n);

  /// No description provided for @msgDisappearing.
  ///
  /// In en, this message translates to:
  /// **'Disappearing message'**
  String get msgDisappearing;

  /// No description provided for @msgDisappearsAfter.
  ///
  /// In en, this message translates to:
  /// **'Disappears {time} after being read'**
  String msgDisappearsAfter(String time);

  /// No description provided for @msgDisappearsIn.
  ///
  /// In en, this message translates to:
  /// **'Disappears in {time}'**
  String msgDisappearsIn(String time);

  /// No description provided for @msgDisappeared.
  ///
  /// In en, this message translates to:
  /// **'The message has disappeared'**
  String get msgDisappeared;

  /// No description provided for @msgSilent.
  ///
  /// In en, this message translates to:
  /// **'Without sound'**
  String get msgSilent;

  /// No description provided for @composerEmoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji and stickers'**
  String get composerEmoji;

  /// No description provided for @emojiSearch.
  ///
  /// In en, this message translates to:
  /// **'Find emoji'**
  String get emojiSearch;

  /// No description provided for @panelEmoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get panelEmoji;

  /// No description provided for @panelStickers.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get panelStickers;

  /// No description provided for @stickerNewPack.
  ///
  /// In en, this message translates to:
  /// **'New pack'**
  String get stickerNewPack;

  /// No description provided for @stickerPackName.
  ///
  /// In en, this message translates to:
  /// **'Pack name'**
  String get stickerPackName;

  /// No description provided for @stickerPickImages.
  ///
  /// In en, this message translates to:
  /// **'Add pictures'**
  String get stickerPickImages;

  /// No description provided for @stickerHint.
  ///
  /// In en, this message translates to:
  /// **'PNG, WebP or GIF up to 512 KB, up to 120 per pack'**
  String get stickerHint;

  /// No description provided for @stickerCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get stickerCreate;

  /// No description provided for @stickerSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get stickerSave;

  /// No description provided for @stickerEditPack.
  ///
  /// In en, this message translates to:
  /// **'Edit pack'**
  String get stickerEditPack;

  /// No description provided for @stickerRemovePack.
  ///
  /// In en, this message translates to:
  /// **'Remove pack'**
  String get stickerRemovePack;

  /// Menu of an own sticker pack: erase it with its files from the server
  ///
  /// In en, this message translates to:
  /// **'Delete completely'**
  String get stickerDeletePack;

  /// No description provided for @stickerDeletePackTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the pack “{name}” completely?'**
  String stickerDeletePackTitle(String name);

  /// No description provided for @stickerDeletePackText.
  ///
  /// In en, this message translates to:
  /// **'The pack and its files are erased from the server. Stickers from it already sent to chats will no longer be shown, also for people who added the pack.'**
  String get stickerDeletePackText;

  /// No description provided for @stickerRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove sticker'**
  String get stickerRemove;

  /// No description provided for @stickerAddPack.
  ///
  /// In en, this message translates to:
  /// **'Add pack “{name}”'**
  String stickerAddPack(String name);

  /// No description provided for @stickerImporting.
  ///
  /// In en, this message translates to:
  /// **'Adding stickers'**
  String get stickerImporting;

  /// No description provided for @stickerImportPaused.
  ///
  /// In en, this message translates to:
  /// **'The server asks for a break. Try again later: the stickers already uploaded are kept'**
  String get stickerImportPaused;

  /// No description provided for @stickerImported.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String stickerImported(int done, int total);

  /// No description provided for @stickerAdded.
  ///
  /// In en, this message translates to:
  /// **'Pack “{name}” added'**
  String stickerAdded(String name);

  /// No description provided for @stickerHave.
  ///
  /// In en, this message translates to:
  /// **'You already have this pack'**
  String get stickerHave;

  /// No description provided for @stickerNoPacks.
  ///
  /// In en, this message translates to:
  /// **'No packs yet. Create your own or add one from a sticker you received.'**
  String get stickerNoPacks;

  /// No description provided for @stickerCount.
  ///
  /// In en, this message translates to:
  /// **'Stickers: {count}'**
  String stickerCount(int count);

  /// No description provided for @msgSticker.
  ///
  /// In en, this message translates to:
  /// **'Sticker'**
  String get msgSticker;

  /// No description provided for @youtubeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open on YouTube'**
  String get youtubeOpen;

  /// No description provided for @navSpaces.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get navSpaces;

  /// No description provided for @spacesTitle.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get spacesTitle;

  /// No description provided for @spacesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No servers yet. Create your own or join with an invite link.'**
  String get spacesEmpty;

  /// No description provided for @spaceNew.
  ///
  /// In en, this message translates to:
  /// **'New server'**
  String get spaceNew;

  /// No description provided for @spaceNewHint.
  ///
  /// In en, this message translates to:
  /// **'It starts with the channels “general” and “Voice”. Invite friends with a link.'**
  String get spaceNewHint;

  /// No description provided for @spaceName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get spaceName;

  /// No description provided for @spaceCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get spaceCreate;

  /// No description provided for @spaceJoin.
  ///
  /// In en, this message translates to:
  /// **'Join by invite'**
  String get spaceJoin;

  /// No description provided for @spaceJoinLink.
  ///
  /// In en, this message translates to:
  /// **'Invite link'**
  String get spaceJoinLink;

  /// No description provided for @spaceJoinAction.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get spaceJoinAction;

  /// No description provided for @spaceJoinAsk.
  ///
  /// In en, this message translates to:
  /// **'You were invited to the server {server}. Join?'**
  String spaceJoinAsk(String server);

  /// No description provided for @spaceJoinBadLink.
  ///
  /// In en, this message translates to:
  /// **'This is not an invite to a server with channels'**
  String get spaceJoinBadLink;

  /// No description provided for @spaceJoinBadCode.
  ///
  /// In en, this message translates to:
  /// **'The invite is outdated or wrong'**
  String get spaceJoinBadCode;

  /// No description provided for @spaceInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get spaceInvite;

  /// No description provided for @spaceInviteText.
  ///
  /// In en, this message translates to:
  /// **'Send the link to friends: it lets them join the server even if you are not contacts.'**
  String get spaceInviteText;

  /// No description provided for @spaceInviteCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get spaceInviteCopy;

  /// No description provided for @spaceInviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get spaceInviteCopied;

  /// No description provided for @spaceInviteRenew.
  ///
  /// In en, this message translates to:
  /// **'New link'**
  String get spaceInviteRenew;

  /// No description provided for @spaceInviteRenewed.
  ///
  /// In en, this message translates to:
  /// **'The previous link no longer works'**
  String get spaceInviteRenewed;

  /// No description provided for @spaceRename.
  ///
  /// In en, this message translates to:
  /// **'Rename server'**
  String get spaceRename;

  /// No description provided for @spaceLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave server'**
  String get spaceLeave;

  /// No description provided for @spaceLeaveAsk.
  ///
  /// In en, this message translates to:
  /// **'Leave the server “{name}”? You can return only with a new invite.'**
  String spaceLeaveAsk(String name);

  /// No description provided for @spaceMembers.
  ///
  /// In en, this message translates to:
  /// **'Server members'**
  String get spaceMembers;

  /// No description provided for @spaceAdminOnly.
  ///
  /// In en, this message translates to:
  /// **'Only a server admin can do this'**
  String get spaceAdminOnly;

  /// No description provided for @spacePickChannel.
  ///
  /// In en, this message translates to:
  /// **'Pick a channel'**
  String get spacePickChannel;

  /// No description provided for @channelNew.
  ///
  /// In en, this message translates to:
  /// **'New channel'**
  String get channelNew;

  /// No description provided for @channelName.
  ///
  /// In en, this message translates to:
  /// **'Channel name'**
  String get channelName;

  /// No description provided for @channelVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice channel'**
  String get channelVoice;

  /// No description provided for @channelPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private: only chosen members and admins'**
  String get channelPrivate;

  /// No description provided for @channelUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get channelUp;

  /// No description provided for @channelDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get channelDown;

  /// No description provided for @channelRename.
  ///
  /// In en, this message translates to:
  /// **'Rename channel'**
  String get channelRename;

  /// No description provided for @channelSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get channelSave;

  /// No description provided for @channelVoiceHint.
  ///
  /// In en, this message translates to:
  /// **'Voice channel: press the call button to join'**
  String get channelVoiceHint;

  /// No description provided for @callWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get callWatch;

  /// No description provided for @callUnwatch.
  ///
  /// In en, this message translates to:
  /// **'Stop watching'**
  String get callUnwatch;

  /// No description provided for @callVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get callVolume;

  /// No description provided for @callVolumePercent.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String callVolumePercent(int value);

  /// No description provided for @callVolumeReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get callVolumeReset;

  /// No description provided for @callBoard.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard'**
  String get callBoard;

  /// No description provided for @callBoardOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the whiteboard'**
  String get callBoardOpen;

  /// No description provided for @callBoardClose.
  ///
  /// In en, this message translates to:
  /// **'Close the whiteboard'**
  String get callBoardClose;

  /// No description provided for @callDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get callDraw;

  /// No description provided for @callDrawStop.
  ///
  /// In en, this message translates to:
  /// **'Stop drawing'**
  String get callDrawStop;

  /// No description provided for @callDrawUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo my last action (Ctrl+Z)'**
  String get callDrawUndo;

  /// No description provided for @callDrawClear.
  ///
  /// In en, this message translates to:
  /// **'Clear everything for everyone'**
  String get callDrawClear;

  /// No description provided for @drawPen.
  ///
  /// In en, this message translates to:
  /// **'Pen: the line stays'**
  String get drawPen;

  /// No description provided for @drawMarker.
  ///
  /// In en, this message translates to:
  /// **'Marker: a wide translucent line'**
  String get drawMarker;

  /// No description provided for @drawLine.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get drawLine;

  /// No description provided for @drawArrow.
  ///
  /// In en, this message translates to:
  /// **'Arrow'**
  String get drawArrow;

  /// No description provided for @drawRect.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get drawRect;

  /// No description provided for @drawEllipse.
  ///
  /// In en, this message translates to:
  /// **'Ellipse'**
  String get drawEllipse;

  /// No description provided for @drawEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser: erases what you drag over (locked items stay)'**
  String get drawEraser;

  /// No description provided for @callRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get callRecord;

  /// No description provided for @callRecordAsking.
  ///
  /// In en, this message translates to:
  /// **'Asking the participants…'**
  String get callRecordAsking;

  /// No description provided for @callRecordForbidden.
  ///
  /// In en, this message translates to:
  /// **'Recording is forbidden by: {names}'**
  String callRecordForbidden(String names);

  /// No description provided for @callRecordUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Call recording works only in the Windows app for now'**
  String get callRecordUnsupported;

  /// No description provided for @callRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get callRecording;

  /// No description provided for @callRecordingBy.
  ///
  /// In en, this message translates to:
  /// **'Recording: {names}'**
  String callRecordingBy(String names);

  /// No description provided for @callRecordAsk.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to record the call'**
  String callRecordAsk(String name);

  /// No description provided for @callRecordAskVoice.
  ///
  /// In en, this message translates to:
  /// **'{name} is recording a stream. May your voice be in it?'**
  String callRecordAskVoice(String name);

  /// No description provided for @callRecordAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get callRecordAllow;

  /// No description provided for @callRecordDeny.
  ///
  /// In en, this message translates to:
  /// **'Forbid'**
  String get callRecordDeny;

  /// No description provided for @callRecordSaved.
  ///
  /// In en, this message translates to:
  /// **'Recording saved: Downloads → KokshaDownloads → Recordings'**
  String get callRecordSaved;

  /// No description provided for @callRecordStoppedBy.
  ///
  /// In en, this message translates to:
  /// **'{name} forbids recording, so it was stopped and saved'**
  String callRecordStoppedBy(String name);

  /// No description provided for @callRecordDeclined.
  ///
  /// In en, this message translates to:
  /// **'Not everyone agreed to the recording'**
  String get callRecordDeclined;

  /// No description provided for @callRecordFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not record the call'**
  String get callRecordFailed;

  /// No description provided for @privacyNoRec.
  ///
  /// In en, this message translates to:
  /// **'Forbid recording calls with me'**
  String get privacyNoRec;

  /// No description provided for @privacyNoRecDescription.
  ///
  /// In en, this message translates to:
  /// **'While you are in a call, others cannot record it'**
  String get privacyNoRecDescription;

  /// No description provided for @errorRecord.
  ///
  /// In en, this message translates to:
  /// **'Call recording failed'**
  String get errorRecord;

  /// No description provided for @callControl.
  ///
  /// In en, this message translates to:
  /// **'Control'**
  String get callControl;

  /// No description provided for @callControlStop.
  ///
  /// In en, this message translates to:
  /// **'Stop controlling'**
  String get callControlStop;

  /// No description provided for @callControlWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for permission…'**
  String get callControlWaiting;

  /// No description provided for @callControlAsk.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to control your screen'**
  String callControlAsk(String name);

  /// No description provided for @callControlAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get callControlAllow;

  /// No description provided for @callControlDeny.
  ///
  /// In en, this message translates to:
  /// **'Forbid'**
  String get callControlDeny;

  /// No description provided for @callControlledBy.
  ///
  /// In en, this message translates to:
  /// **'{name} is controlling your screen'**
  String callControlledBy(String name);

  /// No description provided for @callControllingHint.
  ///
  /// In en, this message translates to:
  /// **'You are controlling the screen: {name}'**
  String callControllingHint(String name);

  /// No description provided for @callControlRevoke.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get callControlRevoke;

  /// No description provided for @callControlDenied.
  ///
  /// In en, this message translates to:
  /// **'{name} did not allow control'**
  String callControlDenied(String name);

  /// No description provided for @callControlUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Control is not available for {name} (only in the Windows app for now)'**
  String callControlUnsupported(String name);

  /// No description provided for @callControlTimeout.
  ///
  /// In en, this message translates to:
  /// **'{name} did not answer'**
  String callControlTimeout(String name);

  /// No description provided for @callControlEnded.
  ///
  /// In en, this message translates to:
  /// **'Control has ended'**
  String get callControlEnded;

  /// No description provided for @callMini.
  ///
  /// In en, this message translates to:
  /// **'Small window on top of everything'**
  String get callMini;

  /// No description provided for @callMiniExit.
  ///
  /// In en, this message translates to:
  /// **'Restore the window'**
  String get callMiniExit;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @themeEditor.
  ///
  /// In en, this message translates to:
  /// **'Theme editor'**
  String get themeEditor;

  /// No description provided for @themeEditorDescription.
  ///
  /// In en, this message translates to:
  /// **'Every colour and corner separately'**
  String get themeEditorDescription;

  /// No description provided for @themeEditorChanged.
  ///
  /// In en, this message translates to:
  /// **'The theme is changed: your edits lie on top of the chosen theme'**
  String get themeEditorChanged;

  /// No description provided for @themeEditorOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get themeEditorOpen;

  /// No description provided for @themeGroupSurfaces.
  ///
  /// In en, this message translates to:
  /// **'Background and panels'**
  String get themeGroupSurfaces;

  /// No description provided for @themeGroupText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get themeGroupText;

  /// No description provided for @themeGroupAccent.
  ///
  /// In en, this message translates to:
  /// **'Buttons, links and selection'**
  String get themeGroupAccent;

  /// No description provided for @themeGroupStates.
  ///
  /// In en, this message translates to:
  /// **'Statuses and signals'**
  String get themeGroupStates;

  /// No description provided for @themeColorBackground.
  ///
  /// In en, this message translates to:
  /// **'Window background'**
  String get themeColorBackground;

  /// No description provided for @themeColorSurface.
  ///
  /// In en, this message translates to:
  /// **'Panels and cards'**
  String get themeColorSurface;

  /// No description provided for @themeColorSurfaceRaised.
  ///
  /// In en, this message translates to:
  /// **'Fields, menus, buttons'**
  String get themeColorSurfaceRaised;

  /// No description provided for @themeColorHover.
  ///
  /// In en, this message translates to:
  /// **'Hover'**
  String get themeColorHover;

  /// No description provided for @themeColorActive.
  ///
  /// In en, this message translates to:
  /// **'Selected row'**
  String get themeColorActive;

  /// No description provided for @themeColorBorder.
  ///
  /// In en, this message translates to:
  /// **'Borders'**
  String get themeColorBorder;

  /// No description provided for @themeColorBorderStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong borders'**
  String get themeColorBorderStrong;

  /// No description provided for @themeColorText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get themeColorText;

  /// No description provided for @themeColorTextStrong.
  ///
  /// In en, this message translates to:
  /// **'Headings'**
  String get themeColorTextStrong;

  /// No description provided for @themeColorTextMuted.
  ///
  /// In en, this message translates to:
  /// **'Captions'**
  String get themeColorTextMuted;

  /// No description provided for @themeColorTextFaint.
  ///
  /// In en, this message translates to:
  /// **'Hints'**
  String get themeColorTextFaint;

  /// No description provided for @themeColorLink.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get themeColorLink;

  /// No description provided for @themeColorAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get themeColorAccent;

  /// No description provided for @themeColorAccentHover.
  ///
  /// In en, this message translates to:
  /// **'Accent on hover'**
  String get themeColorAccentHover;

  /// No description provided for @themeColorOnAccent.
  ///
  /// In en, this message translates to:
  /// **'Text on accent'**
  String get themeColorOnAccent;

  /// No description provided for @themeColorSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get themeColorSuccess;

  /// No description provided for @themeColorDanger.
  ///
  /// In en, this message translates to:
  /// **'Danger'**
  String get themeColorDanger;

  /// No description provided for @themeColorWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get themeColorWarning;

  /// No description provided for @themeColorReset.
  ///
  /// In en, this message translates to:
  /// **'Restore the theme colour'**
  String get themeColorReset;

  /// No description provided for @themeRadius.
  ///
  /// In en, this message translates to:
  /// **'Corner radius'**
  String get themeRadius;

  /// No description provided for @themeTextScale.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get themeTextScale;

  /// No description provided for @themeCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy theme'**
  String get themeCopy;

  /// No description provided for @themeCopied.
  ///
  /// In en, this message translates to:
  /// **'Theme copied. Paste it on another device or send it to a friend'**
  String get themeCopied;

  /// No description provided for @themePaste.
  ///
  /// In en, this message translates to:
  /// **'Paste theme'**
  String get themePaste;

  /// No description provided for @themePasteInvalid.
  ///
  /// In en, this message translates to:
  /// **'There is no theme in the clipboard'**
  String get themePasteInvalid;

  /// No description provided for @themeResetAll.
  ///
  /// In en, this message translates to:
  /// **'Reset everything'**
  String get themeResetAll;

  /// No description provided for @colorHue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get colorHue;

  /// No description provided for @colorSaturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get colorSaturation;

  /// No description provided for @colorBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get colorBrightness;

  /// No description provided for @settingsSectionStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage and cache'**
  String get settingsSectionStorage;

  /// No description provided for @settingCacheLimit.
  ///
  /// In en, this message translates to:
  /// **'File cache on this device'**
  String get settingCacheLimit;

  /// No description provided for @settingCacheLimitDescription.
  ///
  /// In en, this message translates to:
  /// **'Opened pictures, audio and files are kept decrypted so they are not downloaded again. Above the limit, those not opened for the longest time are erased'**
  String get settingCacheLimitDescription;

  /// No description provided for @cacheLimitNone.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get cacheLimitNone;

  /// No description provided for @storageCache.
  ///
  /// In en, this message translates to:
  /// **'Cache on this device'**
  String get storageCache;

  /// No description provided for @storageCacheSize.
  ///
  /// In en, this message translates to:
  /// **'Used: {size}'**
  String storageCacheSize(String size);

  /// No description provided for @storageCounting.
  ///
  /// In en, this message translates to:
  /// **'Counting…'**
  String get storageCounting;

  /// No description provided for @storageCacheClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get storageCacheClear;

  /// No description provided for @storageCacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared'**
  String get storageCacheCleared;

  /// No description provided for @storageServer.
  ///
  /// In en, this message translates to:
  /// **'My files on the server'**
  String get storageServer;

  /// No description provided for @storageServerUsed.
  ///
  /// In en, this message translates to:
  /// **'Uploaded: {used}'**
  String storageServerUsed(String used);

  /// No description provided for @storageServerUsedOf.
  ///
  /// In en, this message translates to:
  /// **'Uploaded: {used} of {quota}'**
  String storageServerUsedOf(String used, String quota);

  /// No description provided for @storageServerFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not ask the server'**
  String get storageServerFailed;

  /// No description provided for @storageServerFiles.
  ///
  /// In en, this message translates to:
  /// **'My files'**
  String get storageServerFiles;

  /// No description provided for @storageServerEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not uploaded anything to this server yet'**
  String get storageServerEmpty;

  /// No description provided for @storageServerHint.
  ///
  /// In en, this message translates to:
  /// **'Everything you uploaded to your server is here. Nobody can open a deleted file any more, but the messages with it stay.'**
  String get storageServerHint;

  /// No description provided for @storageOrderNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get storageOrderNewest;

  /// No description provided for @storageOrderLargest.
  ///
  /// In en, this message translates to:
  /// **'Largest first'**
  String get storageOrderLargest;

  /// No description provided for @storageKindSticker.
  ///
  /// In en, this message translates to:
  /// **'Sticker {emoji}'**
  String storageKindSticker(String emoji);

  /// No description provided for @storageKindPack.
  ///
  /// In en, this message translates to:
  /// **'Sticker pack “{name}”'**
  String storageKindPack(String name);

  /// No description provided for @storageUnknownFile.
  ///
  /// In en, this message translates to:
  /// **'Unnamed file (the message was deleted or sent from another device)'**
  String get storageUnknownFile;

  /// No description provided for @storageFileLine.
  ///
  /// In en, this message translates to:
  /// **'{name} — {size}, {date}'**
  String storageFileLine(String name, String size, String date);

  /// No description provided for @storageDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get storageDeleteSelected;

  /// No description provided for @storageDeleteSelectedSize.
  ///
  /// In en, this message translates to:
  /// **'Delete selected ({count}, {size})'**
  String storageDeleteSelectedSize(int count, String size);

  /// No description provided for @storageDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete files from the server?'**
  String get storageDeleteTitle;

  /// No description provided for @storageDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'Neither you nor anyone else will be able to open them. This cannot be undone.'**
  String get storageDeleteWarning;

  /// No description provided for @monthsGenitive.
  ///
  /// In en, this message translates to:
  /// **'January,February,March,April,May,June,July,August,September,October,November,December'**
  String get monthsGenitive;

  /// No description provided for @birthdayDate.
  ///
  /// In en, this message translates to:
  /// **'{day} {month}'**
  String birthdayDate(int day, String month);

  /// No description provided for @birthdayToday.
  ///
  /// In en, this message translates to:
  /// **'{name} 🎂'**
  String birthdayToday(String name);

  /// No description provided for @profileBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get profileBirthday;

  /// No description provided for @profileBirthdayDescription.
  ///
  /// In en, this message translates to:
  /// **'Without the year. Everyone who can see your profile sees it; on that day a cake appears next to your name.'**
  String get profileBirthdayDescription;

  /// No description provided for @profileBirthdayNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get profileBirthdayNone;

  /// No description provided for @profileBirthdaySet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get profileBirthdaySet;

  /// No description provided for @profileBirthdayChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get profileBirthdayChange;

  /// No description provided for @profileBirthdayRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get profileBirthdayRemove;

  /// No description provided for @profileBirthdayInput.
  ///
  /// In en, this message translates to:
  /// **'Day and month'**
  String get profileBirthdayInput;

  /// No description provided for @profileBirthdayHint.
  ///
  /// In en, this message translates to:
  /// **'17.04'**
  String get profileBirthdayHint;

  /// No description provided for @profileBirthdayInvalid.
  ///
  /// In en, this message translates to:
  /// **'No such date: write the day and month, for example 17.04'**
  String get profileBirthdayInvalid;

  /// No description provided for @personCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get personCardTitle;

  /// No description provided for @personBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get personBirthday;

  /// No description provided for @personNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get personNoteLabel;

  /// No description provided for @personCommonNone.
  ///
  /// In en, this message translates to:
  /// **'No groups or servers in common'**
  String get personCommonNone;

  /// No description provided for @personCommonFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not find out'**
  String get personCommonFailed;

  /// No description provided for @personCommonGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get personCommonGroup;

  /// No description provided for @personCommonSpace.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get personCommonSpace;

  /// No description provided for @secretStart.
  ///
  /// In en, this message translates to:
  /// **'Secret chat'**
  String get secretStart;

  /// No description provided for @secretWith.
  ///
  /// In en, this message translates to:
  /// **'Secret: {name}'**
  String secretWith(String name);

  /// No description provided for @secretWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for consent'**
  String get secretWaiting;

  /// No description provided for @secretWaitingLong.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent. The chat opens when {name} agrees.'**
  String secretWaitingLong(String name);

  /// No description provided for @secretInvites.
  ///
  /// In en, this message translates to:
  /// **'Invites you to a secret chat'**
  String get secretInvites;

  /// No description provided for @secretInvite.
  ///
  /// In en, this message translates to:
  /// **'{name} invites you to a secret chat.'**
  String secretInvite(String name);

  /// No description provided for @secretInviteShort.
  ///
  /// In en, this message translates to:
  /// **'Invites you to a secret chat'**
  String get secretInviteShort;

  /// No description provided for @secretOpen.
  ///
  /// In en, this message translates to:
  /// **'End-to-end encryption, nothing is saved'**
  String get secretOpen;

  /// No description provided for @secretHint.
  ///
  /// In en, this message translates to:
  /// **'Messages go directly between two devices and are not saved anywhere. The chat closes when one of you closes it or goes offline.'**
  String get secretHint;

  /// No description provided for @secretClosed.
  ///
  /// In en, this message translates to:
  /// **'Chat closed'**
  String get secretClosed;

  /// No description provided for @secretClosedLong.
  ///
  /// In en, this message translates to:
  /// **'The secret chat is closed, messages are erased for both of you.'**
  String get secretClosedLong;

  /// No description provided for @secretAccept.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get secretAccept;

  /// No description provided for @secretDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get secretDecline;

  /// No description provided for @secretCloseChat.
  ///
  /// In en, this message translates to:
  /// **'Close chat'**
  String get secretCloseChat;

  /// No description provided for @secretCancel.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get secretCancel;

  /// No description provided for @secretDismiss.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get secretDismiss;

  /// No description provided for @secretComposerHint.
  ///
  /// In en, this message translates to:
  /// **'Secret message'**
  String get secretComposerHint;

  /// No description provided for @secretTtlOff.
  ///
  /// In en, this message translates to:
  /// **'Do not disappear'**
  String get secretTtlOff;

  /// No description provided for @secretTtlAfter.
  ///
  /// In en, this message translates to:
  /// **'Disappears in {time}'**
  String secretTtlAfter(String time);

  /// No description provided for @errorP2p.
  ///
  /// In en, this message translates to:
  /// **'Could not transfer the file directly: {reason}'**
  String errorP2p(String reason);

  /// No description provided for @p2pAttachDirect.
  ///
  /// In en, this message translates to:
  /// **'Send directly, without uploading to the server'**
  String get p2pAttachDirect;

  /// No description provided for @p2pAttachRow.
  ///
  /// In en, this message translates to:
  /// **'{size} · direct'**
  String p2pAttachRow(String size);

  /// No description provided for @p2pAttachHint.
  ///
  /// In en, this message translates to:
  /// **'The file is downloaded right from your device: the app must be running and the file must stay in place. Others will see your IP address.'**
  String get p2pAttachHint;

  /// No description provided for @p2pFile.
  ///
  /// In en, this message translates to:
  /// **'{size} · direct'**
  String p2pFile(String size);

  /// No description provided for @p2pSearching.
  ///
  /// In en, this message translates to:
  /// **'{size} · looking for a source'**
  String p2pSearching(String size);

  /// No description provided for @p2pConnecting.
  ///
  /// In en, this message translates to:
  /// **'{size} · connecting'**
  String p2pConnecting(String size);

  /// No description provided for @p2pUnreachable.
  ///
  /// In en, this message translates to:
  /// **'{size} · no direct connection yet, trying again'**
  String p2pUnreachable(String size);

  /// No description provided for @p2pSpeed.
  ///
  /// In en, this message translates to:
  /// **'{speed}/s'**
  String p2pSpeed(String speed);

  /// No description provided for @p2pProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {size} · sources: {peers}'**
  String p2pProgress(String done, String size, int peers);

  /// No description provided for @p2pSeeding.
  ///
  /// In en, this message translates to:
  /// **'{size} · sharing'**
  String p2pSeeding(String size);

  /// No description provided for @p2pUploading.
  ///
  /// In en, this message translates to:
  /// **'{size} · downloading: {peers}'**
  String p2pUploading(String size, int peers);

  /// No description provided for @p2pFailed.
  ///
  /// In en, this message translates to:
  /// **'{size} · download failed'**
  String p2pFailed(String size);

  /// No description provided for @p2pLost.
  ///
  /// In en, this message translates to:
  /// **'{size} · file moved or deleted'**
  String p2pLost(String size);

  /// No description provided for @p2pDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get p2pDownload;

  /// No description provided for @p2pCancel.
  ///
  /// In en, this message translates to:
  /// **'Stop download'**
  String get p2pCancel;

  /// No description provided for @p2pSeedStop.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get p2pSeedStop;

  /// No description provided for @p2pSeedStart.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get p2pSeedStart;

  /// No description provided for @windowOpenChat.
  ///
  /// In en, this message translates to:
  /// **'Open in a separate window'**
  String get windowOpenChat;

  /// No description provided for @windowOpenStream.
  ///
  /// In en, this message translates to:
  /// **'Separate window'**
  String get windowOpenStream;

  /// No description provided for @windowOnTop.
  ///
  /// In en, this message translates to:
  /// **'Always on top'**
  String get windowOnTop;

  /// No description provided for @windowOnTopOff.
  ///
  /// In en, this message translates to:
  /// **'Stop keeping on top'**
  String get windowOnTopOff;

  /// No description provided for @windowReturn.
  ///
  /// In en, this message translates to:
  /// **'Return to the main window'**
  String get windowReturn;

  /// No description provided for @windowScreenAway.
  ///
  /// In en, this message translates to:
  /// **'The stream is in a separate window'**
  String get windowScreenAway;

  /// No description provided for @windowCameraAway.
  ///
  /// In en, this message translates to:
  /// **'The camera is in a separate window'**
  String get windowCameraAway;

  /// No description provided for @windowBack.
  ///
  /// In en, this message translates to:
  /// **'Bring back here'**
  String get windowBack;

  /// No description provided for @themeColorBubbleMine.
  ///
  /// In en, this message translates to:
  /// **'My messages'**
  String get themeColorBubbleMine;

  /// No description provided for @themeColorBubbleTheirs.
  ///
  /// In en, this message translates to:
  /// **'Other people\'s messages'**
  String get themeColorBubbleTheirs;

  /// No description provided for @themeColorBubbleText.
  ///
  /// In en, this message translates to:
  /// **'Message text'**
  String get themeColorBubbleText;

  /// No description provided for @themeColorBubbleMeta.
  ///
  /// In en, this message translates to:
  /// **'Time in other people\'s messages'**
  String get themeColorBubbleMeta;

  /// No description provided for @themeColorBubbleMetaMine.
  ///
  /// In en, this message translates to:
  /// **'Time in my messages'**
  String get themeColorBubbleMetaMine;

  /// No description provided for @themeColorRead.
  ///
  /// In en, this message translates to:
  /// **'“Read” ticks'**
  String get themeColorRead;

  /// No description provided for @themeColorChatBackground.
  ///
  /// In en, this message translates to:
  /// **'Chat background'**
  String get themeColorChatBackground;

  /// No description provided for @themeColorOnline.
  ///
  /// In en, this message translates to:
  /// **'“Online” label'**
  String get themeColorOnline;

  /// No description provided for @themeColorSleeping.
  ///
  /// In en, this message translates to:
  /// **'“Sleeping” dot'**
  String get themeColorSleeping;

  /// No description provided for @themeColorScroll.
  ///
  /// In en, this message translates to:
  /// **'Scrollbar'**
  String get themeColorScroll;

  /// No description provided for @themeGroupChat.
  ///
  /// In en, this message translates to:
  /// **'Chat window'**
  String get themeGroupChat;

  /// No description provided for @sideMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get sideMenu;

  /// No description provided for @sideMenuClose.
  ///
  /// In en, this message translates to:
  /// **'Close menu'**
  String get sideMenuClose;

  /// No description provided for @sideSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get sideSearch;

  /// No description provided for @sideCompose.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get sideCompose;

  /// No description provided for @sideNewDm.
  ///
  /// In en, this message translates to:
  /// **'New direct chat'**
  String get sideNewDm;

  /// No description provided for @sideNewGroup.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get sideNewGroup;

  /// No description provided for @sideFindPerson.
  ///
  /// In en, this message translates to:
  /// **'Find a person'**
  String get sideFindPerson;

  /// No description provided for @sideCreateGroup.
  ///
  /// In en, this message translates to:
  /// **'Create a group'**
  String get sideCreateGroup;

  /// No description provided for @sideCreateSpace.
  ///
  /// In en, this message translates to:
  /// **'Create a server'**
  String get sideCreateSpace;

  /// No description provided for @sideJoinSpace.
  ///
  /// In en, this message translates to:
  /// **'Join by invite'**
  String get sideJoinSpace;

  /// No description provided for @sideInviteFriend.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend'**
  String get sideInviteFriend;

  /// No description provided for @sideNight.
  ///
  /// In en, this message translates to:
  /// **'Night mode'**
  String get sideNight;

  /// No description provided for @sideSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved messages'**
  String get sideSaved;

  /// No description provided for @sideSearchChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get sideSearchChats;

  /// No description provided for @sideSearchPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get sideSearchPeople;

  /// No description provided for @sideSearchMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get sideSearchMessages;

  /// No description provided for @sideSearchNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get sideSearchNothing;

  /// No description provided for @inviteFriendText.
  ///
  /// In en, this message translates to:
  /// **'Send the link to a friend: they sign up with it and appear in your contacts right away. If they already have an account, the link simply adds you to each other.'**
  String get inviteFriendText;

  /// No description provided for @inviteFriendMessage.
  ///
  /// In en, this message translates to:
  /// **'Write to me in Koksha: {link}'**
  String inviteFriendMessage(String link);

  /// No description provided for @inviteFriendCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy invite'**
  String get inviteFriendCopy;

  /// No description provided for @inviteFriendCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite copied'**
  String get inviteFriendCopied;

  /// No description provided for @previewMine.
  ///
  /// In en, this message translates to:
  /// **'You: {text}'**
  String previewMine(String text);

  /// No description provided for @dayToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dayToday;

  /// No description provided for @dayYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dayYesterday;

  /// No description provided for @dayDate.
  ///
  /// In en, this message translates to:
  /// **'{day} {month}'**
  String dayDate(int day, String month);

  /// No description provided for @dayDateYear.
  ///
  /// In en, this message translates to:
  /// **'{day} {month} {year}'**
  String dayDateYear(int day, String month, int year);

  /// No description provided for @timelineNew.
  ///
  /// In en, this message translates to:
  /// **'New messages'**
  String get timelineNew;

  /// No description provided for @timelineToBottom.
  ///
  /// In en, this message translates to:
  /// **'To the latest message'**
  String get timelineToBottom;

  /// No description provided for @channelWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to #{name}'**
  String channelWelcome(String name);

  /// No description provided for @channelWelcomeText.
  ///
  /// In en, this message translates to:
  /// **'This is the start of the channel.'**
  String get channelWelcomeText;

  /// No description provided for @composerHintTo.
  ///
  /// In en, this message translates to:
  /// **'Write to {name}'**
  String composerHintTo(String name);

  /// No description provided for @composerHintChannel.
  ///
  /// In en, this message translates to:
  /// **'Write to #{name}'**
  String composerHintChannel(String name);

  /// No description provided for @composerStickers.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get composerStickers;

  /// No description provided for @msgReact.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get msgReact;

  /// No description provided for @msgReactMore.
  ///
  /// In en, this message translates to:
  /// **'Other reactions'**
  String get msgReactMore;

  /// No description provided for @chatMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get chatMore;

  /// No description provided for @roomInfo.
  ///
  /// In en, this message translates to:
  /// **'About the group'**
  String get roomInfo;

  /// No description provided for @personInfo.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get personInfo;

  /// No description provided for @channelsText.
  ///
  /// In en, this message translates to:
  /// **'Text channels'**
  String get channelsText;

  /// No description provided for @channelsVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice channels'**
  String get channelsVoice;

  /// No description provided for @spacesBack.
  ///
  /// In en, this message translates to:
  /// **'All servers'**
  String get spacesBack;

  /// No description provided for @userSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get userSettings;

  /// No description provided for @spaceMenu.
  ///
  /// In en, this message translates to:
  /// **'Server menu'**
  String get spaceMenu;

  /// No description provided for @logoutAsk.
  ///
  /// In en, this message translates to:
  /// **'Log out of {address} on this device? Chats on it will be erased and you will need the password next time.'**
  String logoutAsk(String address);

  /// No description provided for @settingsLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get settingsLogout;

  /// No description provided for @accountsLogoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log out of {address} on this device? Chats stay on the server, you will need the password.'**
  String accountsLogoutConfirm(String address);

  /// No description provided for @authTagline.
  ///
  /// In en, this message translates to:
  /// **'A messenger for friends'**
  String get authTagline;

  /// No description provided for @authLoginSubmit.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get authLoginSubmit;

  /// No description provided for @contactsSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Find people'**
  String get contactsSearchLabel;

  /// No description provided for @callSoundOff.
  ///
  /// In en, this message translates to:
  /// **'Mute the stream'**
  String get callSoundOff;

  /// No description provided for @callSoundOn.
  ///
  /// In en, this message translates to:
  /// **'Turn sound on'**
  String get callSoundOn;

  /// No description provided for @callFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get callFullscreen;

  /// No description provided for @callFullscreenExit.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get callFullscreenExit;

  /// No description provided for @callNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody is here right now'**
  String get callNobody;

  /// No description provided for @callJoinAction.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get callJoinAction;

  /// No description provided for @voiceConnected.
  ///
  /// In en, this message translates to:
  /// **'Voice connected'**
  String get voiceConnected;

  /// No description provided for @voiceElsewhere.
  ///
  /// In en, this message translates to:
  /// **'You are in a call on another device'**
  String get voiceElsewhere;

  /// No description provided for @voiceMoveHere.
  ///
  /// In en, this message translates to:
  /// **'Join from this device'**
  String get voiceMoveHere;

  /// No description provided for @voiceIn.
  ///
  /// In en, this message translates to:
  /// **'Call: {name}'**
  String voiceIn(String name);

  /// No description provided for @voiceChatShow.
  ///
  /// In en, this message translates to:
  /// **'Voice channel chat'**
  String get voiceChatShow;

  /// No description provided for @voiceChatHide.
  ///
  /// In en, this message translates to:
  /// **'Hide chat'**
  String get voiceChatHide;

  /// No description provided for @callExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand the call'**
  String get callExpand;

  /// No description provided for @callCollapse.
  ///
  /// In en, this message translates to:
  /// **'Show the messages below'**
  String get callCollapse;

  /// No description provided for @callChatShow.
  ///
  /// In en, this message translates to:
  /// **'Show the chat'**
  String get callChatShow;

  /// No description provided for @membersOnline.
  ///
  /// In en, this message translates to:
  /// **'Online — {count}'**
  String membersOnline(int count);

  /// No description provided for @membersOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline — {count}'**
  String membersOffline(int count);

  /// No description provided for @membersExpand.
  ///
  /// In en, this message translates to:
  /// **'Show the list with names'**
  String get membersExpand;

  /// No description provided for @membersCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse to avatars'**
  String get membersCollapse;

  /// No description provided for @membersCountOnline.
  ///
  /// In en, this message translates to:
  /// **'{members}, {online} online'**
  String membersCountOnline(String members, int online);

  /// No description provided for @callYouNamed.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String callYouNamed(String name);

  /// No description provided for @avatarBadFile.
  ///
  /// In en, this message translates to:
  /// **'Could not open the picture'**
  String get avatarBadFile;

  /// No description provided for @avatarCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get avatarCrop;

  /// No description provided for @avatarPreview.
  ///
  /// In en, this message translates to:
  /// **'How it will look:'**
  String get avatarPreview;

  /// No description provided for @avatarCropHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the picture with the mouse, zoom with the wheel or the slider.'**
  String get avatarCropHint;

  /// No description provided for @avatarDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get avatarDone;

  /// No description provided for @avatarPick.
  ///
  /// In en, this message translates to:
  /// **'Upload a picture'**
  String get avatarPick;

  /// No description provided for @avatarChange.
  ///
  /// In en, this message translates to:
  /// **'Change picture'**
  String get avatarChange;

  /// No description provided for @avatarRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get avatarRemove;

  /// No description provided for @profilePhotoSet.
  ///
  /// In en, this message translates to:
  /// **'Upload photo'**
  String get profilePhotoSet;

  /// No description provided for @profilePhotoChange.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get profilePhotoChange;

  /// No description provided for @msgRoomAvatar.
  ///
  /// In en, this message translates to:
  /// **'New picture'**
  String get msgRoomAvatar;

  /// No description provided for @roomAvatarBy.
  ///
  /// In en, this message translates to:
  /// **'{who} changed the picture'**
  String roomAvatarBy(String who);

  /// No description provided for @groupEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get groupEdit;

  /// No description provided for @roomPeek.
  ///
  /// In en, this message translates to:
  /// **'Read quietly'**
  String get roomPeek;

  /// No description provided for @peekChip.
  ///
  /// In en, this message translates to:
  /// **'Quietly'**
  String get peekChip;

  /// No description provided for @peekHint.
  ///
  /// In en, this message translates to:
  /// **'They will not see that you read it. Press to mark as read'**
  String get peekHint;

  /// No description provided for @msgPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get msgPin;

  /// No description provided for @msgUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get msgUnpin;

  /// No description provided for @msgPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get msgPinned;

  /// No description provided for @pinDone.
  ///
  /// In en, this message translates to:
  /// **'Message pinned'**
  String get pinDone;

  /// No description provided for @pinRemoved.
  ///
  /// In en, this message translates to:
  /// **'Message unpinned'**
  String get pinRemoved;

  /// No description provided for @pinLimit.
  ///
  /// In en, this message translates to:
  /// **'Only an admin can pin here, up to 50 messages'**
  String get pinLimit;

  /// No description provided for @pinTitle.
  ///
  /// In en, this message translates to:
  /// **'Pinned message'**
  String get pinTitle;

  /// No description provided for @pinTitleOf.
  ///
  /// In en, this message translates to:
  /// **'Pinned {n} of {count}'**
  String pinTitleOf(int n, int count);

  /// No description provided for @pinsAll.
  ///
  /// In en, this message translates to:
  /// **'All pinned'**
  String get pinsAll;

  /// No description provided for @pinsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pinned messages'**
  String get pinsTitle;

  /// No description provided for @pinsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pinned messages.'**
  String get pinsEmpty;

  /// No description provided for @jumpNotFound.
  ///
  /// In en, this message translates to:
  /// **'Message not found'**
  String get jumpNotFound;

  /// No description provided for @accentTitle.
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get accentTitle;

  /// No description provided for @accentDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get accentDefault;

  /// No description provided for @accentCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get accentCustom;

  /// No description provided for @backdropTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat background'**
  String get backdropTitle;

  /// No description provided for @callBackdropTitle.
  ///
  /// In en, this message translates to:
  /// **'Call background'**
  String get callBackdropTitle;

  /// No description provided for @backdropGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get backdropGradient;

  /// No description provided for @backdropPlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get backdropPlain;

  /// No description provided for @backdropDots.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get backdropDots;

  /// No description provided for @backdropWaves.
  ///
  /// In en, this message translates to:
  /// **'Stripes'**
  String get backdropWaves;

  /// No description provided for @backdropImage.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get backdropImage;

  /// No description provided for @backdropPickOther.
  ///
  /// In en, this message translates to:
  /// **'Choose another picture'**
  String get backdropPickOther;

  /// No description provided for @backdropColor.
  ///
  /// In en, this message translates to:
  /// **'Background colour'**
  String get backdropColor;

  /// No description provided for @backdropLikeTheme.
  ///
  /// In en, this message translates to:
  /// **'As in the theme'**
  String get backdropLikeTheme;

  /// No description provided for @backdropDotsColor.
  ///
  /// In en, this message translates to:
  /// **'Colour of the dots'**
  String get backdropDotsColor;

  /// No description provided for @backdropWavesColor.
  ///
  /// In en, this message translates to:
  /// **'Colour of the stripes'**
  String get backdropWavesColor;

  /// No description provided for @backdropMarkStrength.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get backdropMarkStrength;

  /// No description provided for @gradAccent.
  ///
  /// In en, this message translates to:
  /// **'Like the accent'**
  String get gradAccent;

  /// No description provided for @gradSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get gradSunset;

  /// No description provided for @gradSea.
  ///
  /// In en, this message translates to:
  /// **'Sea'**
  String get gradSea;

  /// No description provided for @gradFire.
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get gradFire;

  /// No description provided for @gradNeon.
  ///
  /// In en, this message translates to:
  /// **'Neon'**
  String get gradNeon;

  /// No description provided for @gradSummer.
  ///
  /// In en, this message translates to:
  /// **'Summer'**
  String get gradSummer;

  /// No description provided for @gradGraphite.
  ///
  /// In en, this message translates to:
  /// **'Graphite'**
  String get gradGraphite;

  /// No description provided for @gradPeach.
  ///
  /// In en, this message translates to:
  /// **'Peach'**
  String get gradPeach;

  /// No description provided for @gradFirst.
  ///
  /// In en, this message translates to:
  /// **'Colour 1'**
  String get gradFirst;

  /// No description provided for @gradSecond.
  ///
  /// In en, this message translates to:
  /// **'Colour 2'**
  String get gradSecond;

  /// No description provided for @gradStrength.
  ///
  /// In en, this message translates to:
  /// **'Gradient strength'**
  String get gradStrength;

  /// No description provided for @fontTitle.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get fontTitle;

  /// No description provided for @fontSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get fontSystem;

  /// No description provided for @bubbleRadiusTitle.
  ///
  /// In en, this message translates to:
  /// **'Message corner radius'**
  String get bubbleRadiusTitle;

  /// No description provided for @compactTitle.
  ///
  /// In en, this message translates to:
  /// **'Compact chat list'**
  String get compactTitle;

  /// No description provided for @compactHint.
  ///
  /// In en, this message translates to:
  /// **'More chats fit on the screen'**
  String get compactHint;

  /// No description provided for @appearanceHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the edge of the chat list to change its width. Appearance is stored on this device.'**
  String get appearanceHint;

  /// No description provided for @appearanceReset.
  ///
  /// In en, this message translates to:
  /// **'Reset appearance'**
  String get appearanceReset;

  /// No description provided for @pixels.
  ///
  /// In en, this message translates to:
  /// **'{n} px'**
  String pixels(int n);

  /// No description provided for @percent.
  ///
  /// In en, this message translates to:
  /// **'{n}%'**
  String percent(int n);

  /// No description provided for @secretAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach a file'**
  String get secretAttach;

  /// No description provided for @settingMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get settingMicrophone;

  /// No description provided for @settingSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Sound output'**
  String get settingSpeaker;

  /// No description provided for @settingCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get settingCamera;

  /// No description provided for @deviceDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get deviceDefault;

  /// No description provided for @deviceMissing.
  ///
  /// In en, this message translates to:
  /// **'The chosen device is disconnected'**
  String get deviceMissing;

  /// No description provided for @stickersHint.
  ///
  /// In en, this message translates to:
  /// **'PNG, WebP or GIF pictures. You can edit your own packs; add other people\'s by pressing a sticker in a chat.'**
  String get stickersHint;

  /// No description provided for @sharedMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get sharedMedia;

  /// No description provided for @sharedFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get sharedFiles;

  /// No description provided for @sharedAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get sharedAudio;

  /// No description provided for @sharedLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get sharedLinks;

  /// No description provided for @sharedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get sharedEmpty;

  /// No description provided for @sharedMore.
  ///
  /// In en, this message translates to:
  /// **'Look further back'**
  String get sharedMore;

  /// No description provided for @callSoundOnly.
  ///
  /// In en, this message translates to:
  /// **'Sound only'**
  String get callSoundOnly;

  /// No description provided for @spaceInviteWho.
  ///
  /// In en, this message translates to:
  /// **'Who to invite'**
  String get spaceInviteWho;

  /// No description provided for @settingCallVolume.
  ///
  /// In en, this message translates to:
  /// **'Call volume'**
  String get settingCallVolume;

  /// No description provided for @settingMicGain.
  ///
  /// In en, this message translates to:
  /// **'Microphone gain'**
  String get settingMicGain;

  /// No description provided for @decibels.
  ///
  /// In en, this message translates to:
  /// **'{value} dB'**
  String decibels(String value);

  /// No description provided for @micTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone level'**
  String get micTestTitle;

  /// No description provided for @micListen.
  ///
  /// In en, this message translates to:
  /// **'Hear myself'**
  String get micListen;

  /// No description provided for @micListenStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get micListenStop;

  /// No description provided for @screenModeTitle.
  ///
  /// In en, this message translates to:
  /// **'What to share'**
  String get screenModeTitle;

  /// No description provided for @screenModeBoth.
  ///
  /// In en, this message translates to:
  /// **'Video and sound'**
  String get screenModeBoth;

  /// No description provided for @screenModeVideo.
  ///
  /// In en, this message translates to:
  /// **'Video only'**
  String get screenModeVideo;

  /// No description provided for @screenModeSound.
  ///
  /// In en, this message translates to:
  /// **'Sound only'**
  String get screenModeSound;

  /// No description provided for @screenSoundScreen.
  ///
  /// In en, this message translates to:
  /// **'Sound: everything playing on the computer except the call.'**
  String get screenSoundScreen;

  /// No description provided for @screenSoundWindow.
  ///
  /// In en, this message translates to:
  /// **'Sound: only from this program.'**
  String get screenSoundWindow;

  /// No description provided for @screenVideoOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Viewers will not hear the computer.'**
  String get screenVideoOnlyNote;

  /// No description provided for @callScreenChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a screen or a window'**
  String get callScreenChoose;

  /// No description provided for @screenQualityTitle.
  ///
  /// In en, this message translates to:
  /// **'What matters more'**
  String get screenQualityTitle;

  /// No description provided for @screenQualitySharp.
  ///
  /// In en, this message translates to:
  /// **'Sharpness'**
  String get screenQualitySharp;

  /// No description provided for @screenQualitySmooth.
  ///
  /// In en, this message translates to:
  /// **'Smoothness'**
  String get screenQualitySmooth;

  /// No description provided for @screenQualityEconomy.
  ///
  /// In en, this message translates to:
  /// **'Economy'**
  String get screenQualityEconomy;

  /// No description provided for @screenQualitySharpNote.
  ///
  /// In en, this message translates to:
  /// **'Text, code, browser, drawing. Up to 1440p and 30 fps.'**
  String get screenQualitySharpNote;

  /// No description provided for @screenQualitySmoothNote.
  ///
  /// In en, this message translates to:
  /// **'Games and video. 1080p, 60 fps.'**
  String get screenQualitySmoothNote;

  /// No description provided for @screenQualityEconomyNote.
  ///
  /// In en, this message translates to:
  /// **'Slow internet for you or your friends. 720p, 30 fps.'**
  String get screenQualityEconomyNote;

  /// No description provided for @settingOwnPreview.
  ///
  /// In en, this message translates to:
  /// **'Show my own stream to me'**
  String get settingOwnPreview;

  /// No description provided for @settingOwnPreviewDescription.
  ///
  /// In en, this message translates to:
  /// **'Viewers see it anyway. Turned off, the computer works less.'**
  String get settingOwnPreviewDescription;

  /// No description provided for @ownPreviewHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the preview from me'**
  String get ownPreviewHide;

  /// No description provided for @ownPreviewHidden.
  ///
  /// In en, this message translates to:
  /// **'Preview is hidden'**
  String get ownPreviewHidden;

  /// No description provided for @ownPreviewHiddenNote.
  ///
  /// In en, this message translates to:
  /// **'Viewers see the stream as usual'**
  String get ownPreviewHiddenNote;

  /// No description provided for @ownPreviewShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get ownPreviewShow;

  /// No description provided for @settingCardDecoding.
  ///
  /// In en, this message translates to:
  /// **'Decode streams on the video card'**
  String get settingCardDecoding;

  /// No description provided for @settingCardDecodingDescription.
  ///
  /// In en, this message translates to:
  /// **'The processor works less. Turn off if the picture of streams is broken.'**
  String get settingCardDecodingDescription;

  /// No description provided for @screenCodecTitle.
  ///
  /// In en, this message translates to:
  /// **'Codec'**
  String get screenCodecTitle;

  /// No description provided for @screenCodecMissing.
  ///
  /// In en, this message translates to:
  /// **'{name} (not supported)'**
  String screenCodecMissing(String name);

  /// No description provided for @screenCodecAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get screenCodecAuto;

  /// No description provided for @screenCodecAutoNote.
  ///
  /// In en, this message translates to:
  /// **'The video card encodes if it can, otherwise VP9.'**
  String get screenCodecAutoNote;

  /// No description provided for @screenCodecVp9Note.
  ///
  /// In en, this message translates to:
  /// **'Sharp at the same bandwidth, but loads the processor.'**
  String get screenCodecVp9Note;

  /// No description provided for @screenCodecAv1Note.
  ///
  /// In en, this message translates to:
  /// **'Even sharper, but only for those you are connected to directly: the rest get H.264 or VP9. Without AV1 on the video card, heavy on the processor.'**
  String get screenCodecAv1Note;

  /// No description provided for @screenCodecH264Note.
  ///
  /// In en, this message translates to:
  /// **'The video card encodes if it can. Slightly softer picture.'**
  String get screenCodecH264Note;

  /// No description provided for @screenCodecVp8Note.
  ///
  /// In en, this message translates to:
  /// **'Works everywhere, but the least sharp.'**
  String get screenCodecVp8Note;

  /// No description provided for @screenVideoPause.
  ///
  /// In en, this message translates to:
  /// **'Turn picture off'**
  String get screenVideoPause;

  /// No description provided for @screenVideoResume.
  ///
  /// In en, this message translates to:
  /// **'Turn picture on'**
  String get screenVideoResume;

  /// No description provided for @screenSoundPause.
  ///
  /// In en, this message translates to:
  /// **'Turn sound off'**
  String get screenSoundPause;

  /// No description provided for @screenSoundResume.
  ///
  /// In en, this message translates to:
  /// **'Turn sound on'**
  String get screenSoundResume;

  /// No description provided for @screenOptions.
  ///
  /// In en, this message translates to:
  /// **'Sharing controls'**
  String get screenOptions;

  /// No description provided for @screenChange.
  ///
  /// In en, this message translates to:
  /// **'Change window and settings'**
  String get screenChange;

  /// No description provided for @screenChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the stream'**
  String get screenChangeTitle;

  /// No description provided for @screenChangeApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get screenChangeApply;

  /// No description provided for @screenSoundOnlyOf.
  ///
  /// In en, this message translates to:
  /// **'Shares sound only'**
  String get screenSoundOnlyOf;

  /// No description provided for @screenSoundOnlyMine.
  ///
  /// In en, this message translates to:
  /// **'You are sharing sound only'**
  String get screenSoundOnlyMine;

  /// No description provided for @streamSlowMine.
  ///
  /// In en, this message translates to:
  /// **'Your internet is too slow for this stream'**
  String get streamSlowMine;

  /// No description provided for @streamSlowSharer.
  ///
  /// In en, this message translates to:
  /// **'Poor connection to the sharer'**
  String get streamSlowSharer;

  /// No description provided for @streamSlowComputer.
  ///
  /// In en, this message translates to:
  /// **'The sharer\'s computer is not keeping up'**
  String get streamSlowComputer;

  /// No description provided for @streamSlowMyComputer.
  ///
  /// In en, this message translates to:
  /// **'Your computer is not keeping up'**
  String get streamSlowMyComputer;

  /// No description provided for @streamSlowViewer.
  ///
  /// In en, this message translates to:
  /// **'Lower quality: a viewer\'s internet is slow'**
  String get streamSlowViewer;

  /// No description provided for @streamSlowServer.
  ///
  /// In en, this message translates to:
  /// **'The call server is shared with other streams'**
  String get streamSlowServer;

  /// No description provided for @settingDirectStreams.
  ///
  /// In en, this message translates to:
  /// **'Direct streams'**
  String get settingDirectStreams;

  /// No description provided for @settingDirectStreamsDescription.
  ///
  /// In en, this message translates to:
  /// **'In personal calls and groups of up to 5 people, streams go from person to person, past the server. Participants can see each other\'s IP address.'**
  String get settingDirectStreamsDescription;

  /// No description provided for @settingDirectStreamsBig.
  ///
  /// In en, this message translates to:
  /// **'Direct streams in spaces and big groups'**
  String get settingDirectStreamsBig;

  /// No description provided for @settingDirectStreamsBigDescription.
  ///
  /// In en, this message translates to:
  /// **'Others, even strangers, will learn your IP address, and each viewer adds to the sharer\'s upload.'**
  String get settingDirectStreamsBigDescription;

  /// No description provided for @directTitle.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get directTitle;

  /// No description provided for @directWay.
  ///
  /// In en, this message translates to:
  /// **'Directly'**
  String get directWay;

  /// No description provided for @directServer.
  ///
  /// In en, this message translates to:
  /// **'Through the server'**
  String get directServer;

  /// No description provided for @directWayNote.
  ///
  /// In en, this message translates to:
  /// **'Past the server, up to 4 viewers.'**
  String get directWayNote;

  /// No description provided for @directServerNote.
  ///
  /// In en, this message translates to:
  /// **'IP addresses stay hidden.'**
  String get directServerNote;

  /// No description provided for @directShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Stream directly?'**
  String get directShareTitle;

  /// No description provided for @directShareText.
  ///
  /// In en, this message translates to:
  /// **'Viewers will learn your IP address and you theirs. Each viewer takes up to {speed} Mbit/s of your upload.'**
  String directShareText(int speed);

  /// No description provided for @directWatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Watch directly?'**
  String get directWatchTitle;

  /// No description provided for @directWatchText.
  ///
  /// In en, this message translates to:
  /// **'{name} streams directly, past the server. You will learn each other\'s IP address.'**
  String directWatchText(String name);

  /// No description provided for @screenVideoOffByMe.
  ///
  /// In en, this message translates to:
  /// **'You turned the stream picture off'**
  String get screenVideoOffByMe;

  /// No description provided for @screenListen.
  ///
  /// In en, this message translates to:
  /// **'Listen to the stream'**
  String get screenListen;

  /// No description provided for @screenUnlisten.
  ///
  /// In en, this message translates to:
  /// **'Stop listening to the stream'**
  String get screenUnlisten;

  /// No description provided for @screenVolume.
  ///
  /// In en, this message translates to:
  /// **'Stream volume'**
  String get screenVolume;

  /// No description provided for @screenVolumeOf.
  ///
  /// In en, this message translates to:
  /// **'Stream: {name}'**
  String screenVolumeOf(String name);

  /// No description provided for @callConfirm.
  ///
  /// In en, this message translates to:
  /// **'Call?'**
  String get callConfirm;

  /// No description provided for @callConfirmGroup.
  ///
  /// In en, this message translates to:
  /// **'Start a group call?'**
  String get callConfirmGroup;

  /// No description provided for @callConfirmYes.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callConfirmYes;

  /// No description provided for @cameraTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get cameraTitle;

  /// No description provided for @cameraQualityTitle.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get cameraQualityTitle;

  /// No description provided for @cameraQuality480.
  ///
  /// In en, this message translates to:
  /// **'480p: slow internet'**
  String get cameraQuality480;

  /// No description provided for @cameraQuality720.
  ///
  /// In en, this message translates to:
  /// **'720p: normal'**
  String get cameraQuality720;

  /// No description provided for @cameraQuality1080.
  ///
  /// In en, this message translates to:
  /// **'1080p: sharp'**
  String get cameraQuality1080;

  /// No description provided for @cameraMirror.
  ///
  /// In en, this message translates to:
  /// **'Mirror my view'**
  String get cameraMirror;

  /// No description provided for @cameraMirrorNote.
  ///
  /// In en, this message translates to:
  /// **'Others see you as you are.'**
  String get cameraMirrorNote;

  /// No description provided for @cameraTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn camera on'**
  String get cameraTurnOn;

  /// No description provided for @cameraFailed.
  ///
  /// In en, this message translates to:
  /// **'The camera did not open. Another program may be using it.'**
  String get cameraFailed;

  /// No description provided for @cameraOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening the camera…'**
  String get cameraOpening;

  /// No description provided for @cameraOptions.
  ///
  /// In en, this message translates to:
  /// **'Camera settings'**
  String get cameraOptions;

  /// No description provided for @cameraPreviewAndOn.
  ///
  /// In en, this message translates to:
  /// **'Preview and turn on…'**
  String get cameraPreviewAndOn;

  /// No description provided for @micOptions.
  ///
  /// In en, this message translates to:
  /// **'Microphone settings'**
  String get micOptions;

  /// No description provided for @micAllSettings.
  ///
  /// In en, this message translates to:
  /// **'All microphone settings…'**
  String get micAllSettings;

  /// No description provided for @drawMove.
  ///
  /// In en, this message translates to:
  /// **'Select: move, resize, change or delete any drawing'**
  String get drawMove;

  /// No description provided for @drawLaser.
  ///
  /// In en, this message translates to:
  /// **'Pointer: a glowing trail that fades at once'**
  String get drawLaser;

  /// No description provided for @drawCurve.
  ///
  /// In en, this message translates to:
  /// **'Curve: drag a line, then move the mouse to bend it and click'**
  String get drawCurve;

  /// No description provided for @drawPoly.
  ///
  /// In en, this message translates to:
  /// **'Polyline: click point by point; finish with the right button, Esc or a double click'**
  String get drawPoly;

  /// No description provided for @drawText.
  ///
  /// In en, this message translates to:
  /// **'Text: click, type and press Enter'**
  String get drawText;

  /// No description provided for @drawTextHint.
  ///
  /// In en, this message translates to:
  /// **'Text…'**
  String get drawTextHint;

  /// No description provided for @drawCurveHint.
  ///
  /// In en, this message translates to:
  /// **'Move the mouse to bend it and click'**
  String get drawCurveHint;

  /// No description provided for @drawImage.
  ///
  /// In en, this message translates to:
  /// **'Picture from the computer'**
  String get drawImage;

  /// No description provided for @drawImageHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to mark the place for the picture or just click. Esc to cancel'**
  String get drawImageHint;

  /// No description provided for @drawImageFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the picture'**
  String get drawImageFailed;

  /// No description provided for @drawImageNoClipboard.
  ///
  /// In en, this message translates to:
  /// **'There is no picture in the clipboard'**
  String get drawImageNoClipboard;

  /// No description provided for @drawLock.
  ///
  /// In en, this message translates to:
  /// **'Lock: cannot be moved or erased by accident'**
  String get drawLock;

  /// No description provided for @drawUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get drawUnlock;

  /// No description provided for @drawResize.
  ///
  /// In en, this message translates to:
  /// **'Drag to resize'**
  String get drawResize;

  /// No description provided for @drawWidth.
  ///
  /// In en, this message translates to:
  /// **'Thickness'**
  String get drawWidth;

  /// No description provided for @drawAlpha.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get drawAlpha;

  /// No description provided for @drawTail.
  ///
  /// In en, this message translates to:
  /// **'Trail'**
  String get drawTail;

  /// No description provided for @drawTailSeconds.
  ///
  /// In en, this message translates to:
  /// **'{value} s'**
  String drawTailSeconds(String value);

  /// No description provided for @drawColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get drawColor;

  /// No description provided for @drawColorCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get drawColorCustom;

  /// No description provided for @drawTextEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get drawTextEdit;

  /// No description provided for @drawFontSans.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get drawFontSans;

  /// No description provided for @drawFontRound.
  ///
  /// In en, this message translates to:
  /// **'Rounded'**
  String get drawFontRound;

  /// No description provided for @drawFontSerif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get drawFontSerif;

  /// No description provided for @drawFontMono.
  ///
  /// In en, this message translates to:
  /// **'Monospace'**
  String get drawFontMono;

  /// No description provided for @drawFontHand.
  ///
  /// In en, this message translates to:
  /// **'Handwritten'**
  String get drawFontHand;

  /// No description provided for @drawFontPoster.
  ///
  /// In en, this message translates to:
  /// **'Poster'**
  String get drawFontPoster;

  /// No description provided for @drawTextBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get drawTextBold;

  /// No description provided for @drawTextSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get drawTextSize;

  /// No description provided for @drawPlateNone.
  ///
  /// In en, this message translates to:
  /// **'No background'**
  String get drawPlateNone;

  /// No description provided for @drawPlateDark.
  ///
  /// In en, this message translates to:
  /// **'Dark plate'**
  String get drawPlateDark;

  /// No description provided for @drawPlateLight.
  ///
  /// In en, this message translates to:
  /// **'Light plate'**
  String get drawPlateLight;

  /// No description provided for @drawPlateColor.
  ///
  /// In en, this message translates to:
  /// **'Plate in the text colour'**
  String get drawPlateColor;

  /// No description provided for @drawBackground.
  ///
  /// In en, this message translates to:
  /// **'Board colour and pattern'**
  String get drawBackground;

  /// No description provided for @drawPattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get drawPattern;

  /// No description provided for @drawPatternNone.
  ///
  /// In en, this message translates to:
  /// **'No pattern'**
  String get drawPatternNone;

  /// No description provided for @drawPatternDots.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get drawPatternDots;

  /// No description provided for @drawPatternGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get drawPatternGrid;

  /// No description provided for @drawPatternLines.
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get drawPatternLines;

  /// No description provided for @drawLook.
  ///
  /// In en, this message translates to:
  /// **'Colour and thickness'**
  String get drawLook;

  /// No description provided for @drawImagePaste.
  ///
  /// In en, this message translates to:
  /// **'Picture from the clipboard'**
  String get drawImagePaste;

  /// No description provided for @drawSave.
  ///
  /// In en, this message translates to:
  /// **'Save drawing'**
  String get drawSave;

  /// No description provided for @drawFade.
  ///
  /// In en, this message translates to:
  /// **'Disappears by itself'**
  String get drawFade;

  /// No description provided for @drawMoveHandle.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get drawMoveHandle;

  /// No description provided for @drawSaveSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Snapshot with the drawing'**
  String get drawSaveSnapshot;

  /// No description provided for @drawSaveBoard.
  ///
  /// In en, this message translates to:
  /// **'Board with the background'**
  String get drawSaveBoard;

  /// No description provided for @drawSaveOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the drawing'**
  String get drawSaveOnly;

  /// No description provided for @drawSaveToChat.
  ///
  /// In en, this message translates to:
  /// **'{what}: to the call chat'**
  String drawSaveToChat(String what);

  /// No description provided for @drawSaveToFile.
  ///
  /// In en, this message translates to:
  /// **'{what}: to a file'**
  String drawSaveToFile(String what);

  /// No description provided for @drawSaved.
  ///
  /// In en, this message translates to:
  /// **'Drawing saved: {path}'**
  String drawSaved(String path);

  /// No description provided for @drawSentToChat.
  ///
  /// In en, this message translates to:
  /// **'Drawing sent to the chat'**
  String get drawSentToChat;

  /// No description provided for @drawNothingToUndo.
  ///
  /// In en, this message translates to:
  /// **'Nothing more to undo'**
  String get drawNothingToUndo;

  /// No description provided for @drawCleared.
  ///
  /// In en, this message translates to:
  /// **'Clearing undone'**
  String get drawCleared;

  /// No description provided for @drawPerm.
  ///
  /// In en, this message translates to:
  /// **'Who can draw on my screen'**
  String get drawPerm;

  /// No description provided for @drawPermAll.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get drawPermAll;

  /// No description provided for @drawPermNone.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get drawPermNone;

  /// No description provided for @drawPermSome.
  ///
  /// In en, this message translates to:
  /// **'Only chosen people'**
  String get drawPermSome;

  /// No description provided for @drawForbidden.
  ///
  /// In en, this message translates to:
  /// **'The person sharing turned drawing off for you'**
  String get drawForbidden;

  /// No description provided for @callRecordCall.
  ///
  /// In en, this message translates to:
  /// **'Record the call, it will be sent to the chat'**
  String get callRecordCall;

  /// No description provided for @callRecordCallAsk.
  ///
  /// In en, this message translates to:
  /// **'Record the call, everyone will be asked for consent'**
  String get callRecordCallAsk;

  /// No description provided for @callRecordCallStop.
  ///
  /// In en, this message translates to:
  /// **'Stop recording the call'**
  String get callRecordCallStop;

  /// No description provided for @callRecordStream.
  ///
  /// In en, this message translates to:
  /// **'Record the stream: {name}'**
  String callRecordStream(String name);

  /// No description provided for @callRecordMine.
  ///
  /// In en, this message translates to:
  /// **'Record my screen'**
  String get callRecordMine;

  /// No description provided for @callRecordStreamStop.
  ///
  /// In en, this message translates to:
  /// **'Stop recording the stream'**
  String get callRecordStreamStop;

  /// No description provided for @callRecordNoStreams.
  ///
  /// In en, this message translates to:
  /// **'Nobody is sharing a screen right now'**
  String get callRecordNoStreams;

  /// No description provided for @callRecordingStream.
  ///
  /// In en, this message translates to:
  /// **'Recording the stream'**
  String get callRecordingStream;

  /// No description provided for @callRecordingStreamBy.
  ///
  /// In en, this message translates to:
  /// **'Recording the stream: {names}'**
  String callRecordingStreamBy(String names);

  /// No description provided for @callRecordSent.
  ///
  /// In en, this message translates to:
  /// **'The call recording was sent to the chat'**
  String get callRecordSent;

  /// No description provided for @windowMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimise'**
  String get windowMinimize;

  /// No description provided for @windowMaximize.
  ///
  /// In en, this message translates to:
  /// **'Maximise'**
  String get windowMaximize;

  /// No description provided for @settingMicCompress.
  ///
  /// In en, this message translates to:
  /// **'Compressor'**
  String get settingMicCompress;

  /// No description provided for @settingMicCompressDescription.
  ///
  /// In en, this message translates to:
  /// **'Makes quiet louder and loud quieter: the voice sounds even.'**
  String get settingMicCompressDescription;

  /// No description provided for @settingMicLimiter.
  ///
  /// In en, this message translates to:
  /// **'Limiter'**
  String get settingMicLimiter;

  /// No description provided for @settingMicLimiterDescription.
  ///
  /// In en, this message translates to:
  /// **'A shout or a desk hit will not deafen others.'**
  String get settingMicLimiterDescription;

  /// No description provided for @settingCallSounds.
  ///
  /// In en, this message translates to:
  /// **'Call sounds'**
  String get settingCallSounds;

  /// No description provided for @settingCallSoundsDescription.
  ///
  /// In en, this message translates to:
  /// **'Someone joined or left, a click when the microphone is turned on or off.'**
  String get settingCallSoundsDescription;

  /// No description provided for @settingNotifyMode.
  ///
  /// In en, this message translates to:
  /// **'What to notify about'**
  String get settingNotifyMode;

  /// No description provided for @notifyAll.
  ///
  /// In en, this message translates to:
  /// **'All messages'**
  String get notifyAll;

  /// No description provided for @notifyPersonal.
  ///
  /// In en, this message translates to:
  /// **'Direct messages only'**
  String get notifyPersonal;

  /// No description provided for @notifyOff.
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get notifyOff;

  /// No description provided for @settingMessageSound.
  ///
  /// In en, this message translates to:
  /// **'Message sound'**
  String get settingMessageSound;

  /// No description provided for @settingMessageSoundDescription.
  ///
  /// In en, this message translates to:
  /// **'A soft signal when a new message arrives.'**
  String get settingMessageSoundDescription;

  /// No description provided for @settingNoticeCards.
  ///
  /// In en, this message translates to:
  /// **'Message cards in the app'**
  String get settingNoticeCards;

  /// No description provided for @settingNoticeCardsDescription.
  ///
  /// In en, this message translates to:
  /// **'A message from another chat appears as a card in the top right.'**
  String get settingNoticeCardsDescription;

  /// No description provided for @penPanel.
  ///
  /// In en, this message translates to:
  /// **'Drawing on the screen'**
  String get penPanel;

  /// No description provided for @penStart.
  ///
  /// In en, this message translates to:
  /// **'Draw on the screen (Ctrl+Shift+D)'**
  String get penStart;

  /// No description provided for @penStop.
  ///
  /// In en, this message translates to:
  /// **'Stop drawing on the screen'**
  String get penStop;

  /// No description provided for @penDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get penDone;

  /// No description provided for @callControlPanel.
  ///
  /// In en, this message translates to:
  /// **'Screen control'**
  String get callControlPanel;

  /// No description provided for @controlMouse.
  ///
  /// In en, this message translates to:
  /// **'Mouse'**
  String get controlMouse;

  /// No description provided for @controlKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get controlKeyboard;

  /// No description provided for @controlSystem.
  ///
  /// In en, this message translates to:
  /// **'System windows'**
  String get controlSystem;

  /// No description provided for @controlSystemNote.
  ///
  /// In en, this message translates to:
  /// **'The command line, PowerShell, the registry editor, the task manager and shortcuts with the Win key stay closed. They can be opened separately.'**
  String get controlSystemNote;

  /// No description provided for @controlSystemAsk.
  ///
  /// In en, this message translates to:
  /// **'{name} asks to open: {what}'**
  String controlSystemAsk(String name, String what);

  /// No description provided for @controlSystemWarning.
  ///
  /// In en, this message translates to:
  /// **'Anything on your computer can be changed or deleted through system windows. Allow it only if you trust this person and see what is going on.'**
  String get controlSystemWarning;

  /// No description provided for @controlSystemOne.
  ///
  /// In en, this message translates to:
  /// **'Only this window'**
  String get controlSystemOne;

  /// No description provided for @controlSystemAll.
  ///
  /// In en, this message translates to:
  /// **'All until control ends'**
  String get controlSystemAll;

  /// No description provided for @controlSystemIsClosed.
  ///
  /// In en, this message translates to:
  /// **'System windows are closed.'**
  String get controlSystemIsClosed;

  /// No description provided for @controlSystemIsOpen.
  ///
  /// In en, this message translates to:
  /// **'System windows are open until control ends.'**
  String get controlSystemIsOpen;

  /// No description provided for @controlSystemOneOpen.
  ///
  /// In en, this message translates to:
  /// **'One window is open: {what}.'**
  String controlSystemOneOpen(String what);

  /// No description provided for @controlClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed for control: {what}'**
  String controlClosed(String what);

  /// No description provided for @controlClosedAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask for access'**
  String get controlClosedAsk;

  /// No description provided for @controlClosedWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an answer…'**
  String get controlClosedWaiting;

  /// No description provided for @controlClosedRefused.
  ///
  /// In en, this message translates to:
  /// **'Access was not given: {what}'**
  String controlClosedRefused(String what);

  /// No description provided for @systemCommandLine.
  ///
  /// In en, this message translates to:
  /// **'Command line'**
  String get systemCommandLine;

  /// No description provided for @systemPowerShell.
  ///
  /// In en, this message translates to:
  /// **'PowerShell'**
  String get systemPowerShell;

  /// No description provided for @systemTerminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get systemTerminal;

  /// No description provided for @systemRegistry.
  ///
  /// In en, this message translates to:
  /// **'Registry editor'**
  String get systemRegistry;

  /// No description provided for @systemTaskManager.
  ///
  /// In en, this message translates to:
  /// **'Task manager'**
  String get systemTaskManager;

  /// No description provided for @systemManagement.
  ///
  /// In en, this message translates to:
  /// **'Computer management'**
  String get systemManagement;

  /// No description provided for @systemRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get systemRun;

  /// No description provided for @systemWinKey.
  ///
  /// In en, this message translates to:
  /// **'shortcuts with the Win key'**
  String get systemWinKey;

  /// No description provided for @controlEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency stop: Esc twice or Ctrl+Alt+Esc'**
  String get controlEmergency;

  /// No description provided for @settingsSectionConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get settingsSectionConnection;

  /// No description provided for @qualityExcellent.
  ///
  /// In en, this message translates to:
  /// **'excellent'**
  String get qualityExcellent;

  /// No description provided for @qualityGood.
  ///
  /// In en, this message translates to:
  /// **'good'**
  String get qualityGood;

  /// No description provided for @qualityPoor.
  ///
  /// In en, this message translates to:
  /// **'poor'**
  String get qualityPoor;

  /// No description provided for @qualityLost.
  ///
  /// In en, this message translates to:
  /// **'connection lost'**
  String get qualityLost;

  /// No description provided for @qualityUnknown.
  ///
  /// In en, this message translates to:
  /// **'not known yet'**
  String get qualityUnknown;

  /// No description provided for @statVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get statVoice;

  /// No description provided for @statNoCall.
  ///
  /// In en, this message translates to:
  /// **'You are not in a call. Join a voice channel to see ping and losses here.'**
  String get statNoCall;

  /// No description provided for @statPing.
  ///
  /// In en, this message translates to:
  /// **'Ping'**
  String get statPing;

  /// No description provided for @statQuality.
  ///
  /// In en, this message translates to:
  /// **'Connection quality'**
  String get statQuality;

  /// No description provided for @statLoss.
  ///
  /// In en, this message translates to:
  /// **'Loss'**
  String get statLoss;

  /// No description provided for @statJitter.
  ///
  /// In en, this message translates to:
  /// **'Jitter'**
  String get statJitter;

  /// No description provided for @statCodec.
  ///
  /// In en, this message translates to:
  /// **'Codec'**
  String get statCodec;

  /// No description provided for @statTraffic.
  ///
  /// In en, this message translates to:
  /// **'Upload / download'**
  String get statTraffic;

  /// No description provided for @statVideoOut.
  ///
  /// In en, this message translates to:
  /// **'Your video'**
  String get statVideoOut;

  /// No description provided for @statVideoIn.
  ///
  /// In en, this message translates to:
  /// **'Incoming video'**
  String get statVideoIn;

  /// No description provided for @statChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get statChat;

  /// No description provided for @statState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get statState;

  /// No description provided for @statConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get statConnected;

  /// No description provided for @statReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get statReconnecting;

  /// No description provided for @statServer.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get statServer;

  /// No description provided for @statServerSection.
  ///
  /// In en, this message translates to:
  /// **'Server (only admins see this)'**
  String get statServerSection;

  /// No description provided for @statLoading.
  ///
  /// In en, this message translates to:
  /// **'Asking the server…'**
  String get statLoading;

  /// No description provided for @statUptime.
  ///
  /// In en, this message translates to:
  /// **'Uptime'**
  String get statUptime;

  /// No description provided for @statCpu.
  ///
  /// In en, this message translates to:
  /// **'Processor load'**
  String get statCpu;

  /// No description provided for @statMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get statMemory;

  /// No description provided for @statMemoryApp.
  ///
  /// In en, this message translates to:
  /// **'Used by the messenger'**
  String get statMemoryApp;

  /// No description provided for @statDisk.
  ///
  /// In en, this message translates to:
  /// **'Free disk space'**
  String get statDisk;

  /// No description provided for @statFiles.
  ///
  /// In en, this message translates to:
  /// **'Files in chats'**
  String get statFiles;

  /// No description provided for @statOnline.
  ///
  /// In en, this message translates to:
  /// **'Online / in calls'**
  String get statOnline;

  /// No description provided for @statUsers.
  ///
  /// In en, this message translates to:
  /// **'Users / messages'**
  String get statUsers;

  /// No description provided for @statOpen.
  ///
  /// In en, this message translates to:
  /// **'Connection statistics'**
  String get statOpen;

  /// No description provided for @statMs.
  ///
  /// In en, this message translates to:
  /// **'{ms} ms'**
  String statMs(int ms);

  /// No description provided for @statFps.
  ///
  /// In en, this message translates to:
  /// **'{n} fps'**
  String statFps(int n);

  /// No description provided for @statPercent.
  ///
  /// In en, this message translates to:
  /// **'{v}%'**
  String statPercent(String v);

  /// No description provided for @statKbps.
  ///
  /// In en, this message translates to:
  /// **'{up} / {down} kbit/s'**
  String statKbps(int up, int down);

  /// No description provided for @statOf.
  ///
  /// In en, this message translates to:
  /// **'{a} of {b}'**
  String statOf(String a, String b);

  /// No description provided for @statUptimeValue.
  ///
  /// In en, this message translates to:
  /// **'{d} d {h} h {m} min'**
  String statUptimeValue(int d, int h, int m);

  /// No description provided for @codeTitle.
  ///
  /// In en, this message translates to:
  /// **'Encryption code'**
  String get codeTitle;

  /// No description provided for @codeHintCall.
  ///
  /// In en, this message translates to:
  /// **'Compare these emoji with the others by voice. If they match for everyone, only you can hear the conversation.'**
  String get codeHintCall;

  /// No description provided for @codeHintSecret.
  ///
  /// In en, this message translates to:
  /// **'Compare these emoji with the other person in some other way. If they match, only the two of you can read the chat.'**
  String get codeHintSecret;

  /// No description provided for @windowOpenMini.
  ///
  /// In en, this message translates to:
  /// **'Mini window on top of all programs'**
  String get windowOpenMini;

  /// No description provided for @callMutedByAdmin.
  ///
  /// In en, this message translates to:
  /// **'Muted by an admin'**
  String get callMutedByAdmin;

  /// No description provided for @callMuteForAll.
  ///
  /// In en, this message translates to:
  /// **'Mute for everyone'**
  String get callMuteForAll;

  /// No description provided for @callUnmuteForAll.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get callUnmuteForAll;

  /// No description provided for @leaveCallTitle.
  ///
  /// In en, this message translates to:
  /// **'You are in a call'**
  String get leaveCallTitle;

  /// No description provided for @leaveCallText.
  ///
  /// In en, this message translates to:
  /// **'Switching the account will end the call.'**
  String get leaveCallText;

  /// No description provided for @leaveCallStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get leaveCallStay;

  /// No description provided for @leaveCallGo.
  ///
  /// In en, this message translates to:
  /// **'Leave the call and switch'**
  String get leaveCallGo;

  /// No description provided for @floatingSoundOnly.
  ///
  /// In en, this message translates to:
  /// **'{name}: sound only'**
  String floatingSoundOnly(String name);

  /// No description provided for @floatingShow.
  ///
  /// In en, this message translates to:
  /// **'Show the picture'**
  String get floatingShow;

  /// No description provided for @floatingHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the picture, sound only'**
  String get floatingHide;

  /// No description provided for @floatingOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the call'**
  String get floatingOpen;

  /// No description provided for @callLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callLogTitle;

  /// No description provided for @callLogNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get callLogNoAnswer;

  /// No description provided for @callLogMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed call'**
  String get callLogMissed;

  /// No description provided for @callLogOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing call'**
  String get callLogOutgoing;

  /// No description provided for @callLogIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming call'**
  String get callLogIncoming;

  /// No description provided for @callLogWithoutMe.
  ///
  /// In en, this message translates to:
  /// **'A call without you'**
  String get callLogWithoutMe;

  /// No description provided for @callLogAgain.
  ///
  /// In en, this message translates to:
  /// **'Call again'**
  String get callLogAgain;

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String durationHours(int h, int m);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{m} min {s} s'**
  String durationMinutes(int m, int s);

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{s} s'**
  String durationSeconds(int s);

  /// No description provided for @spellNone.
  ///
  /// In en, this message translates to:
  /// **'No suggestions'**
  String get spellNone;

  /// No description provided for @spellLearn.
  ///
  /// In en, this message translates to:
  /// **'Add to dictionary'**
  String get spellLearn;

  /// No description provided for @fieldCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get fieldCut;

  /// No description provided for @fieldPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get fieldPaste;

  /// No description provided for @fieldSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get fieldSelectAll;

  /// No description provided for @sendSpoiler.
  ///
  /// In en, this message translates to:
  /// **'Send as spoiler'**
  String get sendSpoiler;

  /// No description provided for @ttlCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom time…'**
  String get ttlCustom;

  /// No description provided for @ttlTitle.
  ///
  /// In en, this message translates to:
  /// **'Disappearing message'**
  String get ttlTitle;

  /// No description provided for @ttlHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get ttlHours;

  /// No description provided for @ttlMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get ttlMinutes;

  /// No description provided for @ttlSeconds.
  ///
  /// In en, this message translates to:
  /// **'Seconds'**
  String get ttlSeconds;

  /// No description provided for @ttlHint.
  ///
  /// In en, this message translates to:
  /// **'Disappears {ttl} after opening'**
  String ttlHint(String ttl);

  /// No description provided for @ttlRange.
  ///
  /// In en, this message translates to:
  /// **'From 1 second to 23:59:59'**
  String get ttlRange;

  /// No description provided for @ttlDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get ttlDone;

  /// No description provided for @scheduledSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get scheduledSendNow;

  /// No description provided for @scheduledMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String scheduledMore(int count);

  /// No description provided for @dropHint.
  ///
  /// In en, this message translates to:
  /// **'Drop the files to send them'**
  String get dropHint;

  /// No description provided for @attachSpoiler.
  ///
  /// In en, this message translates to:
  /// **'Hide under a spoiler'**
  String get attachSpoiler;

  /// No description provided for @attachSpoilerHint.
  ///
  /// In en, this message translates to:
  /// **'The picture or video stays blurred until pressed'**
  String get attachSpoilerHint;

  /// No description provided for @attachDisappearing.
  ///
  /// In en, this message translates to:
  /// **'Disappearing message'**
  String get attachDisappearing;

  /// No description provided for @attachDisappearingHint.
  ///
  /// In en, this message translates to:
  /// **'The other person opens it with a press, then the countdown starts'**
  String get attachDisappearingHint;

  /// No description provided for @imageCopied.
  ///
  /// In en, this message translates to:
  /// **'Picture copied'**
  String get imageCopied;

  /// No description provided for @imageCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy the picture'**
  String get imageCopyFailed;

  /// No description provided for @imageCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy picture'**
  String get imageCopy;

  /// No description provided for @fileSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save to Downloads'**
  String get fileSaveAs;

  /// No description provided for @spoilerHint.
  ///
  /// In en, this message translates to:
  /// **'Spoiler'**
  String get spoilerHint;

  /// No description provided for @videoSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get videoSound;

  /// No description provided for @videoExpand.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get videoExpand;

  /// No description provided for @stickerMake.
  ///
  /// In en, this message translates to:
  /// **'Make a sticker'**
  String get stickerMake;

  /// No description provided for @stickerCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy sticker to my pack'**
  String get stickerCopy;

  /// No description provided for @msgReaders.
  ///
  /// In en, this message translates to:
  /// **'Read by'**
  String get msgReaders;

  /// No description provided for @msgReadAt.
  ///
  /// In en, this message translates to:
  /// **'Read {when}'**
  String msgReadAt(String when);

  /// No description provided for @msgNotRead.
  ///
  /// In en, this message translates to:
  /// **'Not read yet'**
  String get msgNotRead;

  /// No description provided for @msgReactions.
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get msgReactions;

  /// No description provided for @whenToday.
  ///
  /// In en, this message translates to:
  /// **'today at {time}'**
  String whenToday(String time);

  /// No description provided for @readersNone.
  ///
  /// In en, this message translates to:
  /// **'Nobody has read it yet'**
  String get readersNone;

  /// No description provided for @msgOpenHidden.
  ///
  /// In en, this message translates to:
  /// **'Press to open · disappears in {ttl}'**
  String msgOpenHidden(String ttl);

  /// No description provided for @msgForwardedHidden.
  ///
  /// In en, this message translates to:
  /// **'Forwarded message'**
  String get msgForwardedHidden;

  /// No description provided for @draftLabel.
  ///
  /// In en, this message translates to:
  /// **'Draft:'**
  String get draftLabel;

  /// No description provided for @msgForwardSearch.
  ///
  /// In en, this message translates to:
  /// **'Find a chat'**
  String get msgForwardSearch;

  /// No description provided for @msgForwardHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the author'**
  String get msgForwardHide;

  /// No description provided for @msgForwardSend.
  ///
  /// In en, this message translates to:
  /// **'Forward to {count}'**
  String msgForwardSend(int count);

  /// No description provided for @stickerToPack.
  ///
  /// In en, this message translates to:
  /// **'Pack'**
  String get stickerToPack;

  /// No description provided for @stickerEmoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get stickerEmoji;

  /// No description provided for @stickerMakeTitle.
  ///
  /// In en, this message translates to:
  /// **'New sticker'**
  String get stickerMakeTitle;

  /// No description provided for @stickerPickFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a picture'**
  String get stickerPickFirst;

  /// No description provided for @stickerBadImage.
  ///
  /// In en, this message translates to:
  /// **'The picture cannot be read'**
  String get stickerBadImage;

  /// No description provided for @stickerPickImage.
  ///
  /// In en, this message translates to:
  /// **'Choose a picture'**
  String get stickerPickImage;

  /// No description provided for @stickerOutline.
  ///
  /// In en, this message translates to:
  /// **'White outline'**
  String get stickerOutline;

  /// No description provided for @stickerOutlineHint.
  ///
  /// In en, this message translates to:
  /// **'Best for pictures with a transparent background'**
  String get stickerOutlineHint;

  /// No description provided for @stickerNamePack.
  ///
  /// In en, this message translates to:
  /// **'Name the new pack'**
  String get stickerNamePack;

  /// No description provided for @stickerTelegram.
  ///
  /// In en, this message translates to:
  /// **'Pack from Telegram'**
  String get stickerTelegram;

  /// No description provided for @stickerTelegramTitle.
  ///
  /// In en, this message translates to:
  /// **'Stickers from Telegram'**
  String get stickerTelegramTitle;

  /// No description provided for @stickerTelegramHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a link to a pack. All its stickers, animated ones too, become your pack.'**
  String get stickerTelegramHint;

  /// No description provided for @stickerTelegramLink.
  ///
  /// In en, this message translates to:
  /// **'Pack link'**
  String get stickerTelegramLink;

  /// No description provided for @stickerTelegramImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get stickerTelegramImport;

  /// No description provided for @stickerRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get stickerRecent;

  /// No description provided for @stickerRecentRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from recent'**
  String get stickerRecentRemove;

  /// No description provided for @stickerFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get stickerFavorites;

  /// No description provided for @stickerFavoriteAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get stickerFavoriteAdd;

  /// No description provided for @stickerFavoriteRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get stickerFavoriteRemove;

  /// No description provided for @stickerFavoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add stickers to favorites from their menu, and they appear here.'**
  String get stickerFavoritesEmpty;

  /// No description provided for @stickerFavoritesFull.
  ///
  /// In en, this message translates to:
  /// **'There is room for {max} favorite stickers. Remove some to add new ones.'**
  String stickerFavoritesFull(int max);

  /// No description provided for @stickerTelegramUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update from Telegram'**
  String get stickerTelegramUpdate;

  /// No description provided for @stickerTelegramUpdated.
  ///
  /// In en, this message translates to:
  /// **'The pack is updated'**
  String get stickerTelegramUpdated;

  /// No description provided for @stickerTelegramSame.
  ///
  /// In en, this message translates to:
  /// **'The pack has not changed in Telegram'**
  String get stickerTelegramSame;

  /// No description provided for @stickerAdd.
  ///
  /// In en, this message translates to:
  /// **'Add stickers'**
  String get stickerAdd;

  /// No description provided for @statusBusyFeminine.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get statusBusyFeminine;

  /// No description provided for @contactRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact request: {name}'**
  String contactRequestTitle(String name);

  /// No description provided for @contactRequestNote.
  ///
  /// In en, this message translates to:
  /// **'Message with the request'**
  String get contactRequestNote;

  /// No description provided for @contactRequestNoteHint.
  ///
  /// In en, this message translates to:
  /// **'For example: hi, it\'s Anna from work'**
  String get contactRequestNoteHint;

  /// No description provided for @contactRequestNoteLimit.
  ///
  /// In en, this message translates to:
  /// **'Optional, up to {max} characters'**
  String contactRequestNoteLimit(int max);

  /// No description provided for @contactRequestSend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get contactRequestSend;

  /// No description provided for @contactAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to contacts'**
  String get contactAdded;

  /// No description provided for @contactWants.
  ///
  /// In en, this message translates to:
  /// **'Wants to add you to contacts'**
  String get contactWants;

  /// No description provided for @contactsBlockAsk.
  ///
  /// In en, this message translates to:
  /// **'{name} will not be able to write to you or call you. You can unblock them in contacts.'**
  String contactsBlockAsk(String name);

  /// No description provided for @friendInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact invite'**
  String get friendInviteTitle;

  /// No description provided for @friendInviteAsk.
  ///
  /// In en, this message translates to:
  /// **'Add {address} to contacts?'**
  String friendInviteAsk(String address);

  /// No description provided for @memberMakeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get memberMakeAdmin;

  /// No description provided for @memberRemoveAdmin.
  ///
  /// In en, this message translates to:
  /// **'Remove admin rights'**
  String get memberRemoveAdmin;

  /// No description provided for @memberAllowInvite.
  ///
  /// In en, this message translates to:
  /// **'Allow inviting'**
  String get memberAllowInvite;

  /// No description provided for @memberDenyInvite.
  ///
  /// In en, this message translates to:
  /// **'Forbid inviting'**
  String get memberDenyInvite;

  /// No description provided for @memberAllowChannels.
  ///
  /// In en, this message translates to:
  /// **'Allow creating channels'**
  String get memberAllowChannels;

  /// No description provided for @memberDenyChannels.
  ///
  /// In en, this message translates to:
  /// **'Forbid creating channels'**
  String get memberDenyChannels;

  /// No description provided for @memberKickSpace.
  ///
  /// In en, this message translates to:
  /// **'Remove from the server'**
  String get memberKickSpace;

  /// No description provided for @memberKickGroup.
  ///
  /// In en, this message translates to:
  /// **'Remove from the group'**
  String get memberKickGroup;

  /// No description provided for @memberKickTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove member'**
  String get memberKickTitle;

  /// No description provided for @memberKickAsk.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from “{room}”?'**
  String memberKickAsk(String name, String room);

  /// No description provided for @memberKick.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get memberKick;

  /// No description provided for @roleInviter.
  ///
  /// In en, this message translates to:
  /// **'can invite'**
  String get roleInviter;

  /// No description provided for @roleChannelMaker.
  ///
  /// In en, this message translates to:
  /// **'can create channels'**
  String get roleChannelMaker;

  /// No description provided for @deletePasswordNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter your account password'**
  String get deletePasswordNeeded;

  /// No description provided for @deletePasswordWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong password'**
  String get deletePasswordWrong;

  /// No description provided for @deletePassword.
  ///
  /// In en, this message translates to:
  /// **'Account password'**
  String get deletePassword;

  /// No description provided for @deleteForbidden.
  ///
  /// In en, this message translates to:
  /// **'Only the owner can delete it'**
  String get deleteForbidden;

  /// No description provided for @deleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get deleteGroup;

  /// No description provided for @deleteSpace.
  ///
  /// In en, this message translates to:
  /// **'Delete server'**
  String get deleteSpace;

  /// No description provided for @deleteChannel.
  ///
  /// In en, this message translates to:
  /// **'Delete channel'**
  String get deleteChannel;

  /// No description provided for @deleteChat.
  ///
  /// In en, this message translates to:
  /// **'Delete chat'**
  String get deleteChat;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// No description provided for @deleteGroupAsk.
  ///
  /// In en, this message translates to:
  /// **'The group “{name}” and all its messages will disappear for every member. This cannot be undone.'**
  String deleteGroupAsk(String name);

  /// No description provided for @deleteSpaceAsk.
  ///
  /// In en, this message translates to:
  /// **'The server “{name}”, all its channels and messages will disappear for every member. This cannot be undone.'**
  String deleteSpaceAsk(String name);

  /// No description provided for @deleteChannelAsk.
  ///
  /// In en, this message translates to:
  /// **'The channel “{name}” and its messages will disappear for everyone. This cannot be undone.'**
  String deleteChannelAsk(String name);

  /// No description provided for @deleteChatAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete the chat with {name}? It will disappear from all your devices.'**
  String deleteChatAsk(String name);

  /// No description provided for @deleteForBoth.
  ///
  /// In en, this message translates to:
  /// **'Also delete for {name}'**
  String deleteForBoth(String name);

  /// No description provided for @groupLeaveAsk.
  ///
  /// In en, this message translates to:
  /// **'Leave the group “{name}”? You can return only if you are added again.'**
  String groupLeaveAsk(String name);

  /// No description provided for @roomDeletedBy.
  ///
  /// In en, this message translates to:
  /// **'{who}: chat “{title}” deleted'**
  String roomDeletedBy(String who, String title);

  /// No description provided for @birthdayTodayHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{🎂 It is {names}\'s birthday today!} other{🎂 Birthdays today: {names}!}}'**
  String birthdayTodayHint(int count, String names);

  /// No description provided for @proposeTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggest a member'**
  String get proposeTitle;

  /// No description provided for @proposeText.
  ///
  /// In en, this message translates to:
  /// **'You have no right to invite to this server. Choose who to suggest, and the owner or an admin will decide.'**
  String get proposeText;

  /// No description provided for @proposeNobody.
  ///
  /// In en, this message translates to:
  /// **'All your contacts are already on the server'**
  String get proposeNobody;

  /// No description provided for @proposeAction.
  ///
  /// In en, this message translates to:
  /// **'Suggest'**
  String get proposeAction;

  /// No description provided for @proposeDone.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get proposeDone;

  /// No description provided for @proposalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggested members'**
  String get proposalsTitle;

  /// No description provided for @proposalsCount.
  ///
  /// In en, this message translates to:
  /// **'Suggested members: {count}'**
  String proposalsCount(int count);

  /// No description provided for @proposalsNone.
  ///
  /// In en, this message translates to:
  /// **'No suggestions'**
  String get proposalsNone;

  /// No description provided for @proposalBy.
  ///
  /// In en, this message translates to:
  /// **'Suggested by {name}'**
  String proposalBy(String name);

  /// No description provided for @spaceMenuProposals.
  ///
  /// In en, this message translates to:
  /// **'Server menu · suggestions: {count}'**
  String spaceMenuProposals(int count);

  /// No description provided for @channelAccess.
  ///
  /// In en, this message translates to:
  /// **'Who sees the channel'**
  String get channelAccess;

  /// No description provided for @channelAccessOf.
  ///
  /// In en, this message translates to:
  /// **'Who sees the channel “{name}”'**
  String channelAccessOf(String name);

  /// No description provided for @channelAccessHint.
  ///
  /// In en, this message translates to:
  /// **'Only admins and the people you tick see the channel'**
  String get channelAccessHint;

  /// No description provided for @channelAccessNobody.
  ///
  /// In en, this message translates to:
  /// **'The server has only admins so far, they see everything'**
  String get channelAccessNobody;

  /// No description provided for @personCommonHidden.
  ///
  /// In en, this message translates to:
  /// **'This person hides groups and servers in common'**
  String get personCommonHidden;

  /// No description provided for @privacyHideCommon.
  ///
  /// In en, this message translates to:
  /// **'Hide groups and servers in common'**
  String get privacyHideCommon;

  /// No description provided for @privacyHideCommonDescription.
  ///
  /// In en, this message translates to:
  /// **'Others will not see in your profile which groups you share'**
  String get privacyHideCommonDescription;

  /// No description provided for @profileRealName.
  ///
  /// In en, this message translates to:
  /// **'First and last name'**
  String get profileRealName;

  /// No description provided for @profileRealNameHint.
  ///
  /// In en, this message translates to:
  /// **'People can find you by them in search. In chats they are shown only if you allow it below.'**
  String get profileRealNameHint;

  /// No description provided for @profileFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get profileFirstName;

  /// No description provided for @profileLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get profileLastName;

  /// No description provided for @profileColor.
  ///
  /// In en, this message translates to:
  /// **'Name colour'**
  String get profileColor;

  /// No description provided for @profileColorHint.
  ///
  /// In en, this message translates to:
  /// **'Your name has this colour in groups and on servers'**
  String get profileColorHint;

  /// No description provided for @profileColorPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a colour'**
  String get profileColorPick;

  /// No description provided for @profileColorReset.
  ///
  /// In en, this message translates to:
  /// **'Restore the usual colour'**
  String get profileColorReset;

  /// No description provided for @profileGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get profileGender;

  /// No description provided for @profileGenderHint.
  ///
  /// In en, this message translates to:
  /// **'Only you see it. Some languages use it to choose word endings.'**
  String get profileGenderHint;

  /// No description provided for @profileGenderNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get profileGenderNone;

  /// No description provided for @profileGenderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get profileGenderMale;

  /// No description provided for @profileGenderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get profileGenderFemale;

  /// No description provided for @trayUnread.
  ///
  /// In en, this message translates to:
  /// **'{app} — unread: {count}'**
  String trayUnread(String app, int count);

  /// No description provided for @unreadCount.
  ///
  /// In en, this message translates to:
  /// **'Unread: {count}'**
  String unreadCount(int count);

  /// No description provided for @fileReveal.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get fileReveal;

  /// No description provided for @p2pDone.
  ///
  /// In en, this message translates to:
  /// **'File “{name}” downloaded'**
  String p2pDone(String name);

  /// No description provided for @mutedTitle.
  ///
  /// In en, this message translates to:
  /// **'Muted chats'**
  String get mutedTitle;

  /// No description provided for @mutedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Notifications are on in all chats.'**
  String get mutedEmpty;

  /// No description provided for @mutedEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get mutedEnable;

  /// No description provided for @mutedChannel.
  ///
  /// In en, this message translates to:
  /// **'{space} — {channel}'**
  String mutedChannel(String space, String channel);

  /// No description provided for @storageDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get storageDownloads;

  /// No description provided for @storageDownloadsHint.
  ///
  /// In en, this message translates to:
  /// **'Files and call recordings are saved here'**
  String get storageDownloadsHint;

  /// No description provided for @storageDownloadsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open downloads'**
  String get storageDownloadsOpen;

  /// No description provided for @storageFull.
  ///
  /// In en, this message translates to:
  /// **'You have run out of space on the server: new files will not be sent until you delete old ones.'**
  String get storageFull;

  /// No description provided for @storageAlmostFull.
  ///
  /// In en, this message translates to:
  /// **'Your space on the server is almost full. Delete what you do not need in “My files”.'**
  String get storageAlmostFull;

  /// No description provided for @storagePlaceAll.
  ///
  /// In en, this message translates to:
  /// **'Everywhere'**
  String get storagePlaceAll;

  /// No description provided for @storagePlaceOther.
  ///
  /// In en, this message translates to:
  /// **'Stickers, avatars and other'**
  String get storagePlaceOther;

  /// No description provided for @storagePlaceGone.
  ///
  /// In en, this message translates to:
  /// **'A chat that no longer exists'**
  String get storagePlaceGone;

  /// No description provided for @storagePlaceSize.
  ///
  /// In en, this message translates to:
  /// **'{name} — {size}'**
  String storagePlaceSize(String name, String size);

  /// No description provided for @storageFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get storageFilterAll;

  /// No description provided for @storageFilterMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get storageFilterMedia;

  /// No description provided for @storageFilterFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get storageFilterFiles;

  /// No description provided for @storageOrderOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get storageOrderOldest;

  /// No description provided for @storageNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches this filter.'**
  String get storageNothing;

  /// No description provided for @storageSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all ({count})'**
  String storageSelectAll(int count);

  /// No description provided for @roomStorage.
  ///
  /// In en, this message translates to:
  /// **'My files in this chat'**
  String get roomStorage;

  /// No description provided for @logTitle.
  ///
  /// In en, this message translates to:
  /// **'App log'**
  String get logTitle;

  /// No description provided for @logHint.
  ///
  /// In en, this message translates to:
  /// **'Start, connection, calls, errors. It has no message texts, addresses are hidden. It is sent only with your report.'**
  String get logHint;

  /// No description provided for @logOpen.
  ///
  /// In en, this message translates to:
  /// **'Show log'**
  String get logOpen;

  /// No description provided for @storageAge.
  ///
  /// In en, this message translates to:
  /// **'{age, select, week{Older than a week} month{Older than a month} quarter{Older than three months} year{Older than a year} other{All time}}'**
  String storageAge(String age);

  /// No description provided for @themeGroupSidebar.
  ///
  /// In en, this message translates to:
  /// **'Chat list on the left'**
  String get themeGroupSidebar;

  /// No description provided for @themeGroupPanel.
  ///
  /// In en, this message translates to:
  /// **'Bottom panel: profile and call'**
  String get themeGroupPanel;

  /// No description provided for @themeGroupBubbles.
  ///
  /// In en, this message translates to:
  /// **'Message bubbles'**
  String get themeGroupBubbles;

  /// No description provided for @themeGroupComposer.
  ///
  /// In en, this message translates to:
  /// **'Message field'**
  String get themeGroupComposer;

  /// No description provided for @themeGroupMembers.
  ///
  /// In en, this message translates to:
  /// **'Members on the right'**
  String get themeGroupMembers;

  /// No description provided for @themeGroupMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get themeGroupMenu;

  /// No description provided for @themeGroupWindow.
  ///
  /// In en, this message translates to:
  /// **'Windows and settings'**
  String get themeGroupWindow;

  /// No description provided for @themeGroupPalette.
  ///
  /// In en, this message translates to:
  /// **'Shared palette'**
  String get themeGroupPalette;

  /// No description provided for @themeGroupPaletteHint.
  ///
  /// In en, this message translates to:
  /// **'These colours change many places at once. To change just one thing, look for it in the groups above.'**
  String get themeGroupPaletteHint;

  /// No description provided for @themeElSidebar.
  ///
  /// In en, this message translates to:
  /// **'Chat list background'**
  String get themeElSidebar;

  /// No description provided for @themeElSearch.
  ///
  /// In en, this message translates to:
  /// **'Search field'**
  String get themeElSearch;

  /// No description provided for @themeElPanel.
  ///
  /// In en, this message translates to:
  /// **'Panel background'**
  String get themeElPanel;

  /// No description provided for @themeElComposer.
  ///
  /// In en, this message translates to:
  /// **'Message field background'**
  String get themeElComposer;

  /// No description provided for @themeElMembers.
  ///
  /// In en, this message translates to:
  /// **'Members panel background'**
  String get themeElMembers;

  /// No description provided for @themeElMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu background'**
  String get themeElMenu;

  /// No description provided for @themeElWindow.
  ///
  /// In en, this message translates to:
  /// **'Window background'**
  String get themeElWindow;

  /// No description provided for @themeElRowHover.
  ///
  /// In en, this message translates to:
  /// **'Chat under the cursor'**
  String get themeElRowHover;

  /// No description provided for @themeElRowActive.
  ///
  /// In en, this message translates to:
  /// **'Selected chat'**
  String get themeElRowActive;

  /// No description provided for @themeEditorDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get themeEditorDone;

  /// No description provided for @themeEditorHint.
  ///
  /// In en, this message translates to:
  /// **'You can move and collapse this window. The app next to it changes at once, and the place coloured by a group gets an outline.'**
  String get themeEditorHint;

  /// No description provided for @toolExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get toolExpand;

  /// No description provided for @toolCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get toolCollapse;

  /// No description provided for @toolCancel.
  ///
  /// In en, this message translates to:
  /// **'Close without saving'**
  String get toolCancel;

  /// No description provided for @previewButton.
  ///
  /// In en, this message translates to:
  /// **'Button'**
  String get previewButton;

  /// No description provided for @previewLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get previewLink;

  /// No description provided for @previewChatSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected chat'**
  String get previewChatSelected;

  /// No description provided for @previewChatHover.
  ///
  /// In en, this message translates to:
  /// **'Chat under the cursor'**
  String get previewChatHover;

  /// No description provided for @previewChat.
  ///
  /// In en, this message translates to:
  /// **'Ordinary chat'**
  String get previewChat;

  /// No description provided for @previewHello.
  ///
  /// In en, this message translates to:
  /// **'Hi!'**
  String get previewHello;

  /// No description provided for @previewMyName.
  ///
  /// In en, this message translates to:
  /// **'My name'**
  String get previewMyName;

  /// No description provided for @previewName.
  ///
  /// In en, this message translates to:
  /// **'Anna'**
  String get previewName;

  /// No description provided for @previewMessage.
  ///
  /// In en, this message translates to:
  /// **'Ordinary message'**
  String get previewMessage;

  /// No description provided for @previewTheirs.
  ///
  /// In en, this message translates to:
  /// **'Their message'**
  String get previewTheirs;

  /// No description provided for @previewTyped.
  ///
  /// In en, this message translates to:
  /// **'Typed text'**
  String get previewTyped;

  /// No description provided for @previewHint.
  ///
  /// In en, this message translates to:
  /// **'Hint in an empty field'**
  String get previewHint;

  /// No description provided for @previewSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get previewSend;

  /// No description provided for @previewMenuItem.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get previewMenuItem;

  /// No description provided for @previewMenuHover.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get previewMenuHover;

  /// No description provided for @previewWindowTitle.
  ///
  /// In en, this message translates to:
  /// **'Window title'**
  String get previewWindowTitle;

  /// No description provided for @previewWindowText.
  ///
  /// In en, this message translates to:
  /// **'Text inside a window'**
  String get previewWindowText;

  /// No description provided for @previewField.
  ///
  /// In en, this message translates to:
  /// **'Input field'**
  String get previewField;

  /// No description provided for @previewMineBubble.
  ///
  /// In en, this message translates to:
  /// **'My message'**
  String get previewMineBubble;

  /// No description provided for @msgUnselect.
  ///
  /// In en, this message translates to:
  /// **'Unselect'**
  String get msgUnselect;

  /// No description provided for @msgSelectCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get msgSelectCancel;

  /// No description provided for @penMouse.
  ///
  /// In en, this message translates to:
  /// **'Ordinary mouse, no drawing (Esc)'**
  String get penMouse;

  /// No description provided for @adminTitle.
  ///
  /// In en, this message translates to:
  /// **'Server management'**
  String get adminTitle;

  /// No description provided for @adminOverview.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get adminOverview;

  /// No description provided for @adminSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get adminSettings;

  /// No description provided for @adminUsers.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get adminUsers;

  /// No description provided for @adminServers.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get adminServers;

  /// No description provided for @adminSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'After saving, the server restarts and the connection drops for a few seconds. Domain, HTTPS and calls are changed through the installer.'**
  String get adminSettingsHint;

  /// No description provided for @adminSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get adminSave;

  /// No description provided for @adminSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get adminSaved;

  /// No description provided for @adminRejected.
  ///
  /// In en, this message translates to:
  /// **'The server rejected the setting: {reason}'**
  String adminRejected(String reason);

  /// No description provided for @adminSecretSet.
  ///
  /// In en, this message translates to:
  /// **'Set. Enter a new value to replace it'**
  String get adminSecretSet;

  /// No description provided for @adminUserSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get adminUserSearch;

  /// No description provided for @adminIsAdmin.
  ///
  /// In en, this message translates to:
  /// **'admin'**
  String get adminIsAdmin;

  /// No description provided for @adminBlocked.
  ///
  /// In en, this message translates to:
  /// **'login closed'**
  String get adminBlocked;

  /// No description provided for @adminRegistered.
  ///
  /// In en, this message translates to:
  /// **'since {date}'**
  String adminRegistered(String date);

  /// No description provided for @adminGiveRights.
  ///
  /// In en, this message translates to:
  /// **'Make server admin'**
  String get adminGiveRights;

  /// No description provided for @adminRemoveRights.
  ///
  /// In en, this message translates to:
  /// **'Remove admin rights'**
  String get adminRemoveRights;

  /// No description provided for @adminBlock.
  ///
  /// In en, this message translates to:
  /// **'Close login'**
  String get adminBlock;

  /// No description provided for @adminUnblock.
  ///
  /// In en, this message translates to:
  /// **'Open login'**
  String get adminUnblock;

  /// No description provided for @adminBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Close login for {name}?'**
  String adminBlockTitle(String name);

  /// No description provided for @adminBlockText.
  ///
  /// In en, this message translates to:
  /// **'This person will be logged out on all devices and cannot log in until you open login again. Their chats stay.'**
  String get adminBlockText;

  /// No description provided for @adminServersHint.
  ///
  /// In en, this message translates to:
  /// **'Servers learn about each other on their own. They give encrypted account copies to reliable ones for safekeeping. If you have several servers, mark them as trusted on each of them.'**
  String get adminServersHint;

  /// No description provided for @adminBackedUp.
  ///
  /// In en, this message translates to:
  /// **'People with a backup copy'**
  String get adminBackedUp;

  /// No description provided for @adminMirrorsHere.
  ///
  /// In en, this message translates to:
  /// **'Copies kept here for others'**
  String get adminMirrorsHere;

  /// No description provided for @adminServerDomain.
  ///
  /// In en, this message translates to:
  /// **'Domain of another server'**
  String get adminServerDomain;

  /// No description provided for @adminServerAdd.
  ///
  /// In en, this message translates to:
  /// **'Introduce'**
  String get adminServerAdd;

  /// No description provided for @adminServerAdded.
  ///
  /// In en, this message translates to:
  /// **'Server {domain} added'**
  String adminServerAdded(String domain);

  /// No description provided for @adminServersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No other servers known yet'**
  String get adminServersEmpty;

  /// No description provided for @adminServerUp.
  ///
  /// In en, this message translates to:
  /// **'online'**
  String get adminServerUp;

  /// No description provided for @adminServerDown.
  ///
  /// In en, this message translates to:
  /// **'silent since {time}'**
  String adminServerDown(String time);

  /// No description provided for @adminServerOpen.
  ///
  /// In en, this message translates to:
  /// **'open sign-up'**
  String get adminServerOpen;

  /// No description provided for @adminServerMirrors.
  ///
  /// In en, this message translates to:
  /// **'keeps copies'**
  String get adminServerMirrors;

  /// No description provided for @adminServerTelegram.
  ///
  /// In en, this message translates to:
  /// **'helps with stickers'**
  String get adminServerTelegram;

  /// No description provided for @adminServerTrusted.
  ///
  /// In en, this message translates to:
  /// **'trusted'**
  String get adminServerTrusted;

  /// No description provided for @adminServerTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get adminServerTrust;

  /// No description provided for @adminServerUntrust.
  ///
  /// In en, this message translates to:
  /// **'Stop trusting'**
  String get adminServerUntrust;

  /// No description provided for @adminServerTrustNew.
  ///
  /// In en, this message translates to:
  /// **'This is my server, trust it'**
  String get adminServerTrustNew;

  /// No description provided for @adminServerTrustDone.
  ///
  /// In en, this message translates to:
  /// **'{domain} is now trusted. Mark this server there too, trust works in one direction.'**
  String adminServerTrustDone(String domain);

  /// No description provided for @adminServerUntrustDone.
  ///
  /// In en, this message translates to:
  /// **'{domain} is no longer trusted'**
  String adminServerUntrustDone(String domain);

  /// No description provided for @backupServerSearching.
  ///
  /// In en, this message translates to:
  /// **'No suitable server yet, no copy is kept'**
  String get backupServerSearching;

  /// No description provided for @backupServerAuto.
  ///
  /// In en, this message translates to:
  /// **'Choose automatically'**
  String get backupServerAuto;

  /// No description provided for @backupServerAutoOn.
  ///
  /// In en, this message translates to:
  /// **'The backup server will be chosen automatically'**
  String get backupServerAutoOn;

  /// No description provided for @outageNoBackup.
  ///
  /// In en, this message translates to:
  /// **'The server has been silent since {since}. The account has no backup server. History is available, new messages will be sent when the server is back.'**
  String outageNoBackup(String since);

  /// No description provided for @outageReady.
  ///
  /// In en, this message translates to:
  /// **'The server has been silent since {since}. You can continue on the backup server {server}.'**
  String outageReady(String since, String server);

  /// No description provided for @outageBackupSilent.
  ///
  /// In en, this message translates to:
  /// **'The server has been silent since {since}, and so is the backup {server}. Check your network.'**
  String outageBackupSilent(String since, String server);

  /// No description provided for @outageMove.
  ///
  /// In en, this message translates to:
  /// **'Move to the backup'**
  String get outageMove;

  /// No description provided for @outageMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Moving to the backup server'**
  String get outageMoveTitle;

  /// No description provided for @outageMoveHelp.
  ///
  /// In en, this message translates to:
  /// **'The account will continue on {server}. Your contacts will learn the new address on their own, and the earlier chats stay on this device for reading. Enter your current password.'**
  String outageMoveHelp(String server);

  /// No description provided for @outageNoCopy.
  ///
  /// In en, this message translates to:
  /// **'This server has no copy of the account'**
  String get outageNoCopy;

  /// No description provided for @chatArchived.
  ///
  /// In en, this message translates to:
  /// **'Chats from the previous server. They are read-only.'**
  String get chatArchived;

  /// No description provided for @setName.
  ///
  /// In en, this message translates to:
  /// **'Server name'**
  String get setName;

  /// No description provided for @setNameHelp.
  ///
  /// In en, this message translates to:
  /// **'Users see it.'**
  String get setNameHelp;

  /// No description provided for @setRegistration.
  ///
  /// In en, this message translates to:
  /// **'Sign-up'**
  String get setRegistration;

  /// No description provided for @setRegistrationHelp.
  ///
  /// In en, this message translates to:
  /// **'Who can create an account on the server.'**
  String get setRegistrationHelp;

  /// No description provided for @setInvite.
  ///
  /// In en, this message translates to:
  /// **'Server code'**
  String get setInvite;

  /// No description provided for @setInviteHelp.
  ///
  /// In en, this message translates to:
  /// **'The first account signs up with it. Other people come with one-time invites.'**
  String get setInviteHelp;

  /// No description provided for @setFileMax.
  ///
  /// In en, this message translates to:
  /// **'Largest file, MB'**
  String get setFileMax;

  /// No description provided for @setFileMaxHelp.
  ///
  /// In en, this message translates to:
  /// **'Larger files are sent directly between people.'**
  String get setFileMaxHelp;

  /// No description provided for @setFileQuota.
  ///
  /// In en, this message translates to:
  /// **'Space per person, MB'**
  String get setFileQuota;

  /// No description provided for @setFileQuotaHelp.
  ///
  /// In en, this message translates to:
  /// **'How many files in total one person can upload. 0 means no limit.'**
  String get setFileQuotaHelp;

  /// No description provided for @setDiskReserve.
  ///
  /// In en, this message translates to:
  /// **'Free disk space to keep, MB'**
  String get setDiskReserve;

  /// No description provided for @setDiskReserveHelp.
  ///
  /// In en, this message translates to:
  /// **'When less than this is left, new files are refused, and messages keep working. 0 means no reserve.'**
  String get setDiskReserveHelp;

  /// No description provided for @setStun.
  ///
  /// In en, this message translates to:
  /// **'STUN servers'**
  String get setStun;

  /// No description provided for @setStunHelp.
  ///
  /// In en, this message translates to:
  /// **'Help send files directly, host:port separated by commas. Empty: local network only.'**
  String get setStunHelp;

  /// No description provided for @setAdmins.
  ///
  /// In en, this message translates to:
  /// **'Server admins'**
  String get setAdmins;

  /// No description provided for @setAdminsHelp.
  ///
  /// In en, this message translates to:
  /// **'Names separated by commas. Empty: the first registered user.'**
  String get setAdminsHelp;

  /// No description provided for @setTelegramToken.
  ///
  /// In en, this message translates to:
  /// **'Telegram bot token'**
  String get setTelegramToken;

  /// No description provided for @setTelegramTokenHelp.
  ///
  /// In en, this message translates to:
  /// **'Allows importing sticker packs by link. Get the token from @BotFather.'**
  String get setTelegramTokenHelp;

  /// No description provided for @setTelegramProxy.
  ///
  /// In en, this message translates to:
  /// **'Telegram proxy'**
  String get setTelegramProxy;

  /// No description provided for @setTelegramProxyHelp.
  ///
  /// In en, this message translates to:
  /// **'If Telegram is unreachable from the server: socks5h://host:port or http://host:port.'**
  String get setTelegramProxyHelp;

  /// No description provided for @setTelegramShare.
  ///
  /// In en, this message translates to:
  /// **'Stickers for other servers'**
  String get setTelegramShare;

  /// No description provided for @setTelegramShareHelp.
  ///
  /// In en, this message translates to:
  /// **'Fetch Telegram packs for servers that cannot reach it.'**
  String get setTelegramShareHelp;

  /// No description provided for @setSeeds.
  ///
  /// In en, this message translates to:
  /// **'First known servers'**
  String get setSeeds;

  /// No description provided for @setSeedsHelp.
  ///
  /// In en, this message translates to:
  /// **'The server learns about the others through them. Domains separated by commas.'**
  String get setSeedsHelp;

  /// No description provided for @setFederation.
  ///
  /// In en, this message translates to:
  /// **'Connection with other servers'**
  String get setFederation;

  /// No description provided for @setFederationHelp.
  ///
  /// In en, this message translates to:
  /// **'Without it people can only chat inside this server.'**
  String get setFederationHelp;

  /// No description provided for @setFederationDeny.
  ///
  /// In en, this message translates to:
  /// **'Forbidden servers'**
  String get setFederationDeny;

  /// No description provided for @setFederationDenyHelp.
  ///
  /// In en, this message translates to:
  /// **'Domains separated by commas.'**
  String get setFederationDenyHelp;

  /// No description provided for @setFederationAllow.
  ///
  /// In en, this message translates to:
  /// **'Only these servers'**
  String get setFederationAllow;

  /// No description provided for @setFederationAllowHelp.
  ///
  /// In en, this message translates to:
  /// **'If not empty, only they are connected. Domains separated by commas.'**
  String get setFederationAllowHelp;

  /// No description provided for @setTrusted.
  ///
  /// In en, this message translates to:
  /// **'Trusted servers'**
  String get setTrusted;

  /// No description provided for @setTrustedHelp.
  ///
  /// In en, this message translates to:
  /// **'Your other servers. There are no request limits between trusted servers, they are the first choice for backup copies and share stickers from Telegram. List this server on them too. Domains separated by commas.'**
  String get setTrustedHelp;

  /// No description provided for @setFederationPeers.
  ///
  /// In en, this message translates to:
  /// **'Show known servers'**
  String get setFederationPeers;

  /// No description provided for @setFederationPeersHelp.
  ///
  /// In en, this message translates to:
  /// **'Helps other servers and new people find the network.'**
  String get setFederationPeersHelp;

  /// No description provided for @setMirrors.
  ///
  /// In en, this message translates to:
  /// **'Keep copies of other accounts'**
  String get setMirrors;

  /// No description provided for @setMirrorsHelp.
  ///
  /// In en, this message translates to:
  /// **'The server becomes a backup for people from other servers. Copies are encrypted.'**
  String get setMirrorsHelp;

  /// No description provided for @setRelay.
  ///
  /// In en, this message translates to:
  /// **'Relay for home computers'**
  String get setRelay;

  /// No description provided for @setRelayHelp.
  ///
  /// In en, this message translates to:
  /// **'Opens servers running on home PCs to the internet.'**
  String get setRelayHelp;

  /// No description provided for @setRelayDomain.
  ///
  /// In en, this message translates to:
  /// **'Relay domain'**
  String get setRelayDomain;

  /// No description provided for @setRelayDomainHelp.
  ///
  /// In en, this message translates to:
  /// **'Empty: the server\'s domain.'**
  String get setRelayDomainHelp;

  /// No description provided for @setRelayMax.
  ///
  /// In en, this message translates to:
  /// **'Servers through the relay'**
  String get setRelayMax;

  /// No description provided for @setRelayMaxHelp.
  ///
  /// In en, this message translates to:
  /// **'How many home servers can work at the same time.'**
  String get setRelayMaxHelp;

  /// No description provided for @setDirectory.
  ///
  /// In en, this message translates to:
  /// **'List of open servers'**
  String get setDirectory;

  /// No description provided for @setDirectoryHelp.
  ///
  /// In en, this message translates to:
  /// **'Publish a signed list of servers with open sign-up.'**
  String get setDirectoryHelp;

  /// No description provided for @setReportsTo.
  ///
  /// In en, this message translates to:
  /// **'Who gets reports'**
  String get setReportsTo;

  /// No description provided for @setReportsToHelp.
  ///
  /// In en, this message translates to:
  /// **'A name on this server or an address name@domain. Everyone here may write to this person, and only they can read the reports. Empty: a report can only be saved to a file.'**
  String get setReportsToHelp;

  /// No description provided for @setCallMbit.
  ///
  /// In en, this message translates to:
  /// **'Channel of the calls, Mbit/s'**
  String get setCallMbit;

  /// No description provided for @setCallMbitHelp.
  ///
  /// In en, this message translates to:
  /// **'Streams that go through the server share it and get a lower quality before it is full. 0: no limit.'**
  String get setCallMbitHelp;

  /// No description provided for @setExtensions.
  ///
  /// In en, this message translates to:
  /// **'Catalogue of extensions'**
  String get setExtensions;

  /// No description provided for @setExtensionsHelp.
  ///
  /// In en, this message translates to:
  /// **'People publish their extensions here for everyone.'**
  String get setExtensionsHelp;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'As in the system'**
  String get languageSystem;

  /// No description provided for @languagePick.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languagePick;

  /// No description provided for @serversImageHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to run the released server'**
  String get serversImageHelper;

  /// No description provided for @languageName.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageName;

  /// No description provided for @languageContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get languageContinue;

  /// No description provided for @decimalPoint.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get decimalPoint;

  /// No description provided for @monthsShort.
  ///
  /// In en, this message translates to:
  /// **'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec'**
  String get monthsShort;

  /// No description provided for @dateShort.
  ///
  /// In en, this message translates to:
  /// **'{day} {name}'**
  String dateShort(int day, int month, String dd, String mm, String name);

  /// No description provided for @dateShortYear.
  ///
  /// In en, this message translates to:
  /// **'{day} {name} {year}'**
  String dateShortYear(
    int day,
    int month,
    String dd,
    String mm,
    String name,
    int year,
  );

  /// No description provided for @quoted.
  ///
  /// In en, this message translates to:
  /// **'“{text}”'**
  String quoted(String text);

  /// No description provided for @inviteOnceText.
  ///
  /// In en, this message translates to:
  /// **'Each link works for one person: they sign up with it and appear in your contacts right away. People you invite cannot invite others.'**
  String get inviteOnceText;

  /// No description provided for @inviteOnceAdminText.
  ///
  /// In en, this message translates to:
  /// **'Each link works for one person: they sign up with it and appear in your contacts right away. The people you invite can invite others the same way, but their guests cannot.'**
  String get inviteOnceAdminText;

  /// No description provided for @inviteOnceCreate.
  ///
  /// In en, this message translates to:
  /// **'Create a one-time link'**
  String get inviteOnceCreate;

  /// No description provided for @inviteOnceUnused.
  ///
  /// In en, this message translates to:
  /// **'Not used yet'**
  String get inviteOnceUnused;

  /// No description provided for @inviteOnceDelete.
  ///
  /// In en, this message translates to:
  /// **'Cancel the link'**
  String get inviteOnceDelete;

  /// No description provided for @inviteOnceLimit.
  ///
  /// In en, this message translates to:
  /// **'Too many unused links. Cancel the ones you do not need'**
  String get inviteOnceLimit;

  /// No description provided for @inviteContactText.
  ///
  /// In en, this message translates to:
  /// **'The link adds you to each other if the friend already has an account. Only the administrator and the people they invited can bring new people to this server.'**
  String get inviteContactText;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String updateTitle(String version);

  /// No description provided for @updateText.
  ///
  /// In en, this message translates to:
  /// **'You have {version}. The update takes less than a minute, the app restarts by itself.'**
  String updateText(String version);

  /// No description provided for @updateCall.
  ///
  /// In en, this message translates to:
  /// **'You are in a call: it will be interrupted.'**
  String get updateCall;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Run this version'**
  String get updateLater;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading: {percent} %'**
  String updateDownloading(int percent);

  /// No description provided for @updateBar.
  ///
  /// In en, this message translates to:
  /// **'New version {version} is available'**
  String updateBar(String version);

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheck;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get updateChecking;

  /// No description provided for @updateLatest.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version'**
  String get updateLatest;

  /// No description provided for @updateVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String updateVersion(String version);

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update. Try again or download the new version from the site and unpack it over this one.'**
  String get updateFailed;

  /// No description provided for @updateOpenPage.
  ///
  /// In en, this message translates to:
  /// **'Open the site'**
  String get updateOpenPage;

  /// No description provided for @pickTitle.
  ///
  /// In en, this message translates to:
  /// **'When to send'**
  String get pickTitle;

  /// No description provided for @pickTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get pickTime;

  /// No description provided for @pickTimeWrong.
  ///
  /// In en, this message translates to:
  /// **'For example, 18:30'**
  String get pickTimeWrong;

  /// No description provided for @settingHighPassSlope.
  ///
  /// In en, this message translates to:
  /// **'Steepness of the cut'**
  String get settingHighPassSlope;

  /// No description provided for @hertz.
  ///
  /// In en, this message translates to:
  /// **'{value} Hz'**
  String hertz(String value);

  /// No description provided for @milliseconds.
  ///
  /// In en, this message translates to:
  /// **'{value} ms'**
  String milliseconds(String value);

  /// No description provided for @settingMicEq.
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get settingMicEq;

  /// No description provided for @settingMicEqDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows which frequencies the microphone picks up now, and lets you turn down the unwanted ones.'**
  String get settingMicEqDescription;

  /// No description provided for @micEqSound.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get micEqSound;

  /// No description provided for @micEqResult.
  ///
  /// In en, this message translates to:
  /// **'What others hear'**
  String get micEqResult;

  /// No description provided for @micEqNoise.
  ///
  /// In en, this message translates to:
  /// **'Constant noise'**
  String get micEqNoise;

  /// No description provided for @micEqHint.
  ///
  /// In en, this message translates to:
  /// **'Press the graph to add a point and drag it: down makes the frequency quieter, up makes it louder. The wheel over a point changes its width, a double click removes it.'**
  String get micEqHint;

  /// No description provided for @micEqWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get micEqWidth;

  /// No description provided for @micEqRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the point'**
  String get micEqRemove;

  /// No description provided for @micEqClear.
  ///
  /// In en, this message translates to:
  /// **'Remove all points'**
  String get micEqClear;

  /// No description provided for @addressCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied'**
  String get addressCopied;

  /// No description provided for @profilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhoto;

  /// No description provided for @profileNickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get profileNickname;

  /// No description provided for @profileNicknameEmoji.
  ///
  /// In en, this message translates to:
  /// **'Add an emoji'**
  String get profileNicknameEmoji;

  /// No description provided for @profileShowRealName.
  ///
  /// In en, this message translates to:
  /// **'Show first and last name'**
  String get profileShowRealName;

  /// No description provided for @profileShowRealNameHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone sees them: in chats, in groups and in search.'**
  String get profileShowRealNameHint;

  /// No description provided for @profileNameLook.
  ///
  /// In en, this message translates to:
  /// **'How the name looks'**
  String get profileNameLook;

  /// No description provided for @profileNamePreview.
  ///
  /// In en, this message translates to:
  /// **'Others see'**
  String get profileNamePreview;

  /// No description provided for @settingsSectionHotkeys.
  ///
  /// In en, this message translates to:
  /// **'Hotkeys'**
  String get settingsSectionHotkeys;

  /// No description provided for @hotkeysNote.
  ///
  /// In en, this message translates to:
  /// **'A plain letter or digit does not work while you type.'**
  String get hotkeysNote;

  /// No description provided for @hotkeysShareNote.
  ///
  /// In en, this message translates to:
  /// **'Combinations with Ctrl or Alt and F1–F12 also work above other programs: voice and stream during a call, drawing while you share your screen, the system ones always.'**
  String get hotkeysShareNote;

  /// No description provided for @hotkeyNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get hotkeyNone;

  /// No description provided for @hotkeyPress.
  ///
  /// In en, this message translates to:
  /// **'Press a key…'**
  String get hotkeyPress;

  /// No description provided for @hotkeyRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the key'**
  String get hotkeyRemove;

  /// No description provided for @hotkeyHold.
  ///
  /// In en, this message translates to:
  /// **'While held'**
  String get hotkeyHold;

  /// No description provided for @hotkeyToggle.
  ///
  /// In en, this message translates to:
  /// **'On and off'**
  String get hotkeyToggle;

  /// No description provided for @hotkeysModeNote.
  ///
  /// In en, this message translates to:
  /// **'A key either works while you hold it or switches. While the microphone key is held, the microphone is the other way round: one that is off works until you let go.'**
  String get hotkeysModeNote;

  /// No description provided for @stickerSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get stickerSend;

  /// No description provided for @peopleAdd.
  ///
  /// In en, this message translates to:
  /// **'Add people'**
  String get peopleAdd;

  /// No description provided for @peopleAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get peopleAdded;

  /// No description provided for @peopleAllInside.
  ///
  /// In en, this message translates to:
  /// **'All your contacts are already here'**
  String get peopleAllInside;

  /// No description provided for @peopleNoContacts.
  ///
  /// In en, this message translates to:
  /// **'You have no contacts yet'**
  String get peopleNoContacts;

  /// No description provided for @peopleFromContacts.
  ///
  /// In en, this message translates to:
  /// **'From contacts'**
  String get peopleFromContacts;

  /// No description provided for @peopleByLink.
  ///
  /// In en, this message translates to:
  /// **'By link'**
  String get peopleByLink;

  /// No description provided for @accountDeletedName.
  ///
  /// In en, this message translates to:
  /// **'Deleted account'**
  String get accountDeletedName;

  /// No description provided for @chatPeerDeleted.
  ///
  /// In en, this message translates to:
  /// **'This account is deleted. The chat is read-only.'**
  String get chatPeerDeleted;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// No description provided for @accountDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'For good, on all devices. It cannot be restored.'**
  String get accountDeleteHint;

  /// No description provided for @accountDeleteText.
  ///
  /// In en, this message translates to:
  /// **'Your profile, contacts, settings, keys and Saved messages are erased, and nobody can take the name {address} again.\n\nPeople keep the chats with you but cannot write there. Your groups and servers go to the senior administrator, or else to the longest-standing member; the ones without other people are deleted.'**
  String accountDeleteText(String address);

  /// No description provided for @accountDeleteErase.
  ///
  /// In en, this message translates to:
  /// **'Also erase all my messages and files for everyone'**
  String get accountDeleteErase;

  /// No description provided for @accountDeleteEraseHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise they stay, signed “Deleted account”. Servers that are off now do it when they are back. What people saved to their computers stays.'**
  String get accountDeleteEraseHint;

  /// No description provided for @accountDeleteOld.
  ///
  /// In en, this message translates to:
  /// **'The server is too old for this. Update it first.'**
  String get accountDeleteOld;

  /// Button of the large stream in a call: makes it a tile among people
  ///
  /// In en, this message translates to:
  /// **'Shrink into the grid'**
  String get callToGrid;

  /// No description provided for @callSideBySide.
  ///
  /// In en, this message translates to:
  /// **'Side by side'**
  String get callSideBySide;

  /// No description provided for @callStripHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the others'**
  String get callStripHide;

  /// No description provided for @callStripShow.
  ///
  /// In en, this message translates to:
  /// **'Show the others'**
  String get callStripShow;

  /// No description provided for @spaceInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Server invite'**
  String get spaceInviteTitle;

  /// No description provided for @spaceInviteOpen.
  ///
  /// In en, this message translates to:
  /// **'Open server'**
  String get spaceInviteOpen;

  /// No description provided for @spaceInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invite sent'**
  String get spaceInviteSent;

  /// No description provided for @proposalForward.
  ///
  /// In en, this message translates to:
  /// **'You are not acquainted with this person, so the invite went to {name}: let them forward it'**
  String proposalForward(String name);

  /// No description provided for @msgSelectText.
  ///
  /// In en, this message translates to:
  /// **'Select text'**
  String get msgSelectText;

  /// No description provided for @attachMedia.
  ///
  /// In en, this message translates to:
  /// **'Photo or video'**
  String get attachMedia;

  /// No description provided for @attachFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get attachFile;

  /// No description provided for @callChannel.
  ///
  /// In en, this message translates to:
  /// **'Current call'**
  String get callChannel;

  /// No description provided for @voiceRecord.
  ///
  /// In en, this message translates to:
  /// **'Record a voice message'**
  String get voiceRecord;

  /// No description provided for @voiceNoMicrophone.
  ///
  /// In en, this message translates to:
  /// **'The microphone does not work. Check that it is connected and that apps may use it.'**
  String get voiceNoMicrophone;

  /// No description provided for @voiceTextShow.
  ///
  /// In en, this message translates to:
  /// **'To text'**
  String get voiceTextShow;

  /// No description provided for @voiceTextHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get voiceTextHide;

  /// No description provided for @voiceTextReading.
  ///
  /// In en, this message translates to:
  /// **'Listening to the message…'**
  String get voiceTextReading;

  /// No description provided for @voiceTextNone.
  ///
  /// In en, this message translates to:
  /// **'(No speech was heard)'**
  String get voiceTextNone;

  /// No description provided for @speechDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading speech recognition, {done} of {size}'**
  String speechDownloading(String done, String size);

  /// No description provided for @speechDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition was not downloaded. Check the internet and try again.'**
  String get speechDownloadFailed;

  /// No description provided for @settingsSectionVoiceMessages.
  ///
  /// In en, this message translates to:
  /// **'Voice messages'**
  String get settingsSectionVoiceMessages;

  /// No description provided for @settingShowVoiceText.
  ///
  /// In en, this message translates to:
  /// **'Show the text at once'**
  String get settingShowVoiceText;

  /// No description provided for @settingShowVoiceTextDescription.
  ///
  /// In en, this message translates to:
  /// **'Voice messages become text when you open a chat.'**
  String get settingShowVoiceTextDescription;

  /// No description provided for @speechTitle.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition'**
  String get speechTitle;

  /// No description provided for @speechHere.
  ///
  /// In en, this message translates to:
  /// **'Downloaded, {size}.'**
  String speechHere(String size);

  /// No description provided for @speechLater.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded. It comes by itself with the first text, {size}.'**
  String speechLater(String size);

  /// No description provided for @speechNote.
  ///
  /// In en, this message translates to:
  /// **'The text is made on your device: the recording is not sent anywhere, and the other person does not see it. Languages: Russian, Ukrainian and English.'**
  String get speechNote;

  /// No description provided for @videoNote.
  ///
  /// In en, this message translates to:
  /// **'Video message'**
  String get videoNote;

  /// No description provided for @videoNoteRecord.
  ///
  /// In en, this message translates to:
  /// **'Record a video message'**
  String get videoNoteRecord;

  /// No description provided for @videoNoteStart.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get videoNoteStart;

  /// No description provided for @videoNoteStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get videoNoteStop;

  /// No description provided for @videoNoteAgain.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get videoNoteAgain;

  /// No description provided for @videoNoteUpTo.
  ///
  /// In en, this message translates to:
  /// **'up to {time}'**
  String videoNoteUpTo(String time);

  /// No description provided for @videoNoteIdle.
  ///
  /// In en, this message translates to:
  /// **'Nothing is being recorded yet'**
  String get videoNoteIdle;

  /// No description provided for @videoNoteGoing.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get videoNoteGoing;

  /// No description provided for @videoNoteCheck.
  ///
  /// In en, this message translates to:
  /// **'Watch it before sending'**
  String get videoNoteCheck;

  /// No description provided for @videoNoteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not record the video. Check the camera and the microphone.'**
  String get videoNoteFailed;

  /// No description provided for @sharedVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get sharedVoice;

  /// No description provided for @voiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Voice message'**
  String get voiceMessage;

  /// No description provided for @voiceHold.
  ///
  /// In en, this message translates to:
  /// **'Hold to record, then listen and send'**
  String get voiceHold;

  /// No description provided for @voiceSlide.
  ///
  /// In en, this message translates to:
  /// **'Left: cancel'**
  String get voiceSlide;

  /// No description provided for @voiceDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone in the settings of the phone'**
  String get voiceDenied;

  /// No description provided for @attachCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get attachCamera;

  /// No description provided for @settingStayConnected.
  ///
  /// In en, this message translates to:
  /// **'Stay connected when closed'**
  String get settingStayConnected;

  /// No description provided for @settingStayConnectedDescription.
  ///
  /// In en, this message translates to:
  /// **'Messages and calls come even when Koksha is closed. The system shows a quiet line about it and the battery drains a little faster.'**
  String get settingStayConnectedDescription;

  /// No description provided for @connectionActive.
  ///
  /// In en, this message translates to:
  /// **'Koksha is connected'**
  String get connectionActive;

  /// No description provided for @connectionChannel.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connectionChannel;

  /// No description provided for @ringChannel.
  ///
  /// In en, this message translates to:
  /// **'Incoming calls'**
  String get ringChannel;

  /// No description provided for @micCalWeak.
  ///
  /// In en, this message translates to:
  /// **'The microphone is very quiet. Koksha makes it louder, but the sound will be cleaner if you raise its level in the system settings or on the sound card.'**
  String get micCalWeak;

  /// No description provided for @micCalOverload.
  ///
  /// In en, this message translates to:
  /// **'The microphone is too loud, the sound is overloaded. Lower its level in the system settings or on the sound card and calibrate again.'**
  String get micCalOverload;

  /// No description provided for @chatSearch.
  ///
  /// In en, this message translates to:
  /// **'Search in this chat'**
  String get chatSearch;

  /// No description provided for @chatSearchOlder.
  ///
  /// In en, this message translates to:
  /// **'Older result'**
  String get chatSearchOlder;

  /// No description provided for @chatSearchNewer.
  ///
  /// In en, this message translates to:
  /// **'Newer result'**
  String get chatSearchNewer;

  /// No description provided for @chatSearchList.
  ///
  /// In en, this message translates to:
  /// **'All results'**
  String get chatSearchList;

  /// No description provided for @chatSearchFromAnyone.
  ///
  /// In en, this message translates to:
  /// **'From: anyone'**
  String get chatSearchFromAnyone;

  /// No description provided for @chatSearchFrom.
  ///
  /// In en, this message translates to:
  /// **'From: {name}'**
  String chatSearchFrom(String name);

  /// No description provided for @chatSearchSender.
  ///
  /// In en, this message translates to:
  /// **'Whose messages'**
  String get chatSearchSender;

  /// No description provided for @chatSearchAnyone.
  ///
  /// In en, this message translates to:
  /// **'Anyone'**
  String get chatSearchAnyone;

  /// No description provided for @chatSearchAnyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get chatSearchAnyDate;

  /// No description provided for @chatSearchDates.
  ///
  /// In en, this message translates to:
  /// **'Messages of which days'**
  String get chatSearchDates;

  /// No description provided for @chatSearchDatesHint.
  ///
  /// In en, this message translates to:
  /// **'Press one day, or the first and the last one.'**
  String get chatSearchDatesHint;

  /// No description provided for @chatSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Older messages could not be looked through.'**
  String get chatSearchFailed;

  /// No description provided for @chatSearchCount.
  ///
  /// In en, this message translates to:
  /// **'{index} of {count}'**
  String chatSearchCount(int index, String count);

  /// No description provided for @chatMedia.
  ///
  /// In en, this message translates to:
  /// **'Media and files'**
  String get chatMedia;

  /// No description provided for @chatMediaTitle.
  ///
  /// In en, this message translates to:
  /// **'Media, files and links'**
  String get chatMediaTitle;

  /// No description provided for @updateTextPhone.
  ///
  /// In en, this message translates to:
  /// **'You have {version}. {size} will be downloaded, then Android will ask to install it.'**
  String updateTextPhone(String version, String size);

  /// No description provided for @updateFailedPhone.
  ///
  /// In en, this message translates to:
  /// **'Could not update. Try again or download the new version from the site.'**
  String get updateFailedPhone;

  /// No description provided for @settingsAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings'**
  String get settingsAdvanced;

  /// No description provided for @settingMicDeessDescription.
  ///
  /// In en, this message translates to:
  /// **'Quietens hissing sounds that stick out of the voice, the rest stays as it is.'**
  String get settingMicDeessDescription;

  /// No description provided for @micSampleRecord.
  ///
  /// In en, this message translates to:
  /// **'Record a sample'**
  String get micSampleRecord;

  /// No description provided for @micSampleAgain.
  ///
  /// In en, this message translates to:
  /// **'Record the sample again'**
  String get micSampleAgain;

  /// No description provided for @micSampleRecording.
  ///
  /// In en, this message translates to:
  /// **'Speak for 10 seconds the way you do in calls: first in your usual voice, then a phrase in a whisper and one loudly.'**
  String get micSampleRecording;

  /// No description provided for @micSampleBroken.
  ///
  /// In en, this message translates to:
  /// **'The sample could not be played. Record it again.'**
  String get micSampleBroken;

  /// No description provided for @micPresetStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get micPresetStop;

  /// No description provided for @micPresetNatural.
  ///
  /// In en, this message translates to:
  /// **'Natural'**
  String get micPresetNatural;

  /// No description provided for @micPresetEven.
  ///
  /// In en, this message translates to:
  /// **'Even'**
  String get micPresetEven;

  /// No description provided for @micPresetStudio.
  ///
  /// In en, this message translates to:
  /// **'Radio host'**
  String get micPresetStudio;

  /// No description provided for @micPresetNoisy.
  ///
  /// In en, this message translates to:
  /// **'Noisy room'**
  String get micPresetNoisy;

  /// No description provided for @startFailed.
  ///
  /// In en, this message translates to:
  /// **'Koksha could not start'**
  String get startFailed;

  /// No description provided for @startFailedText.
  ///
  /// In en, this message translates to:
  /// **'Install the latest version over this one: your account and chats stay. If that does not help, the log tells why: {file}'**
  String startFailedText(String file);

  /// No description provided for @rackModuleOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get rackModuleOn;

  /// No description provided for @rackModuleOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get rackModuleOff;

  /// No description provided for @rackPreset.
  ///
  /// In en, this message translates to:
  /// **'Preset'**
  String get rackPreset;

  /// No description provided for @rackPresetChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed by hand'**
  String get rackPresetChanged;

  /// No description provided for @rackPresetClean.
  ///
  /// In en, this message translates to:
  /// **'Clean start'**
  String get rackPresetClean;

  /// No description provided for @rackPresetSave.
  ///
  /// In en, this message translates to:
  /// **'Save as a preset'**
  String get rackPresetSave;

  /// No description provided for @rackPresetName.
  ///
  /// In en, this message translates to:
  /// **'Name of the preset'**
  String get rackPresetName;

  /// No description provided for @rackPresetDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the preset'**
  String get rackPresetDelete;

  /// No description provided for @rackSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get rackSave;

  /// No description provided for @rackCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare two versions'**
  String get rackCompare;

  /// No description provided for @rackSamplePlay.
  ///
  /// In en, this message translates to:
  /// **'Play my sample'**
  String get rackSamplePlay;

  /// No description provided for @rackSampleNote.
  ///
  /// In en, this message translates to:
  /// **'The sample plays with the processing as it is set, so every change is heard at once. It stays on this computer.'**
  String get rackSampleNote;

  /// No description provided for @rackInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get rackInput;

  /// No description provided for @rackOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get rackOutput;

  /// No description provided for @rackDelay.
  ///
  /// In en, this message translates to:
  /// **'The processing adds {value} of delay.'**
  String rackDelay(String value);

  /// No description provided for @rackGate.
  ///
  /// In en, this message translates to:
  /// **'Gate'**
  String get rackGate;

  /// No description provided for @rackGateNote.
  ///
  /// In en, this message translates to:
  /// **'Below the threshold (the mark on the level bar above) the microphone gets quieter.'**
  String get rackGateNote;

  /// No description provided for @rackDeesser.
  ///
  /// In en, this message translates to:
  /// **'De-esser'**
  String get rackDeesser;

  /// No description provided for @rackThreshold.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get rackThreshold;

  /// No description provided for @rackReduce.
  ///
  /// In en, this message translates to:
  /// **'Reduction'**
  String get rackReduce;

  /// No description provided for @rackSilence.
  ///
  /// In en, this message translates to:
  /// **'silence'**
  String get rackSilence;

  /// No description provided for @rackHold.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get rackHold;

  /// No description provided for @rackAttack.
  ///
  /// In en, this message translates to:
  /// **'Attack'**
  String get rackAttack;

  /// No description provided for @rackRelease.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get rackRelease;

  /// No description provided for @rackRatio.
  ///
  /// In en, this message translates to:
  /// **'Ratio'**
  String get rackRatio;

  /// No description provided for @rackKnee.
  ///
  /// In en, this message translates to:
  /// **'Knee'**
  String get rackKnee;

  /// No description provided for @rackMakeup.
  ///
  /// In en, this message translates to:
  /// **'Makeup'**
  String get rackMakeup;

  /// No description provided for @rackCeiling.
  ///
  /// In en, this message translates to:
  /// **'Ceiling'**
  String get rackCeiling;

  /// No description provided for @rackFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get rackFrequency;

  /// No description provided for @extTitle.
  ///
  /// In en, this message translates to:
  /// **'Extensions'**
  String get extTitle;

  /// No description provided for @extHint.
  ///
  /// In en, this message translates to:
  /// **'Small programs that change the look and behaviour of Koksha. Each works apart from the others and can do only what you have allowed.'**
  String get extHint;

  /// No description provided for @extOfficial.
  ///
  /// In en, this message translates to:
  /// **'Official'**
  String get extOfficial;

  /// No description provided for @extOwn.
  ///
  /// In en, this message translates to:
  /// **'Own'**
  String get extOwn;

  /// No description provided for @extPublic.
  ///
  /// In en, this message translates to:
  /// **'From people'**
  String get extPublic;

  /// No description provided for @extOwnEmpty.
  ///
  /// In en, this message translates to:
  /// **'Extensions from your files will be here. Only you see them.'**
  String get extOwnEmpty;

  /// No description provided for @extFromFile.
  ///
  /// In en, this message translates to:
  /// **'Install from a file'**
  String get extFromFile;

  /// No description provided for @extGuide.
  ///
  /// In en, this message translates to:
  /// **'Guide for your own'**
  String get extGuide;

  /// No description provided for @extHeld.
  ///
  /// In en, this message translates to:
  /// **'The previous start of the app failed, so extensions are stopped.'**
  String get extHeld;

  /// No description provided for @extHeldRelease.
  ///
  /// In en, this message translates to:
  /// **'Turn on again'**
  String get extHeldRelease;

  /// No description provided for @extAsk.
  ///
  /// In en, this message translates to:
  /// **'Allow “{name}”?'**
  String extAsk(String name);

  /// No description provided for @extAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get extAllow;

  /// No description provided for @extPermLook.
  ///
  /// In en, this message translates to:
  /// **'Change colours, the font and the background, show effects over the app'**
  String get extPermLook;

  /// No description provided for @extPermVoice.
  ///
  /// In en, this message translates to:
  /// **'Change where your voice is heard from in calls. It does not get the sound itself'**
  String get extPermVoice;

  /// No description provided for @extPermControl.
  ///
  /// In en, this message translates to:
  /// **'Change how remote control looks and is sent, and get its numbers: delay, size, speed. It cannot start control, press anything or see the picture'**
  String get extPermControl;

  /// No description provided for @extPermAction.
  ///
  /// In en, this message translates to:
  /// **'Get a message when you press its item in the menu of that message'**
  String get extPermAction;

  /// No description provided for @extPermRead.
  ///
  /// In en, this message translates to:
  /// **'Read new messages in the chats you choose'**
  String get extPermRead;

  /// No description provided for @extPermReact.
  ///
  /// In en, this message translates to:
  /// **'Put reactions in your name in the chats you choose'**
  String get extPermReact;

  /// No description provided for @extPermSend.
  ///
  /// In en, this message translates to:
  /// **'Send messages in your name in the chats you choose'**
  String get extPermSend;

  /// No description provided for @extPermHosts.
  ///
  /// In en, this message translates to:
  /// **'Reach these sites: {hosts}'**
  String extPermHosts(String hosts);

  /// No description provided for @extPermNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing special: only its own windows and settings'**
  String get extPermNone;

  /// No description provided for @extPermLeak.
  ///
  /// In en, this message translates to:
  /// **'It reads chats and goes to the internet, so the text of the chosen chats may leave for these sites. Choose chats with care.'**
  String get extPermLeak;

  /// No description provided for @extPermNever.
  ///
  /// In en, this message translates to:
  /// **'Extensions never get passwords, keys, files, the list of chats or secret chats.'**
  String get extPermNever;

  /// No description provided for @extProblem.
  ///
  /// In en, this message translates to:
  /// **'Turned off by itself: {text}'**
  String extProblem(String text);

  /// No description provided for @extWantsMore.
  ///
  /// In en, this message translates to:
  /// **'The new version needs other rights. Turn it on to see which.'**
  String get extWantsMore;

  /// No description provided for @extNoChats.
  ///
  /// In en, this message translates to:
  /// **'Choose the chats it works in'**
  String get extNoChats;

  /// No description provided for @extOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get extOptions;

  /// No description provided for @extBack.
  ///
  /// In en, this message translates to:
  /// **'All extensions'**
  String get extBack;

  /// No description provided for @extChats.
  ///
  /// In en, this message translates to:
  /// **'Where it works'**
  String get extChats;

  /// No description provided for @extAllChats.
  ///
  /// In en, this message translates to:
  /// **'In all chats'**
  String get extAllChats;

  /// No description provided for @extChooseChats.
  ///
  /// In en, this message translates to:
  /// **'Choose chats'**
  String get extChooseChats;

  /// No description provided for @extChatsCount.
  ///
  /// In en, this message translates to:
  /// **'Chosen: {count}'**
  String extChatsCount(int count);

  /// No description provided for @extRights.
  ///
  /// In en, this message translates to:
  /// **'Rights'**
  String get extRights;

  /// No description provided for @extJournal.
  ///
  /// In en, this message translates to:
  /// **'What it has been doing'**
  String get extJournal;

  /// No description provided for @extJournalEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get extJournalEmpty;

  /// No description provided for @extJournalFetch.
  ///
  /// In en, this message translates to:
  /// **'Request to {text}'**
  String extJournalFetch(String text);

  /// No description provided for @extJournalSend.
  ///
  /// In en, this message translates to:
  /// **'Message in: {text}'**
  String extJournalSend(String text);

  /// No description provided for @extJournalReact.
  ///
  /// In en, this message translates to:
  /// **'Reaction {text}'**
  String extJournalReact(String text);

  /// No description provided for @extJournalError.
  ///
  /// In en, this message translates to:
  /// **'Error: {text}'**
  String extJournalError(String text);

  /// No description provided for @extRemove.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get extRemove;

  /// No description provided for @extRemoveAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” with everything it has saved?'**
  String extRemoveAsk(String name);

  /// No description provided for @extVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String extVersion(String version);

  /// No description provided for @extWindowOf.
  ///
  /// In en, this message translates to:
  /// **'Window of the extension “{name}”.'**
  String extWindowOf(String name);

  /// No description provided for @extWindowSecrets.
  ///
  /// In en, this message translates to:
  /// **'Do not type passwords here.'**
  String get extWindowSecrets;

  /// No description provided for @extVia.
  ///
  /// In en, this message translates to:
  /// **'via “{name}”'**
  String extVia(String name);

  /// No description provided for @extActionRefused.
  ///
  /// In en, this message translates to:
  /// **'This message is not given to extensions'**
  String get extActionRefused;

  /// No description provided for @extAnyone.
  ///
  /// In en, this message translates to:
  /// **'Anyone'**
  String get extAnyone;

  /// No description provided for @extNoteClose.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get extNoteClose;

  /// No description provided for @errorExtension.
  ///
  /// In en, this message translates to:
  /// **'The extension did not work: {message}'**
  String errorExtension(String message);

  /// No description provided for @extGuideSaved.
  ///
  /// In en, this message translates to:
  /// **'The guide is saved. Give the file to Claude and say what extension you want.'**
  String get extGuideSaved;

  /// No description provided for @extCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Catalogue'**
  String get extCatalogue;

  /// No description provided for @extCatalogueHint.
  ///
  /// In en, this message translates to:
  /// **'Made by other people. Koksha checks that a file was really published by its author, but nobody has read the code: look at the rights it asks for.'**
  String get extCatalogueHint;

  /// No description provided for @extCatalogueNone.
  ///
  /// In en, this message translates to:
  /// **'Your server has no catalogue of extensions.'**
  String get extCatalogueNone;

  /// No description provided for @extCatalogueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Install your own from a file and publish it on its page.'**
  String get extCatalogueEmpty;

  /// No description provided for @extCatalogueSearch.
  ///
  /// In en, this message translates to:
  /// **'Find an extension'**
  String get extCatalogueSearch;

  /// No description provided for @extPublicEmpty.
  ///
  /// In en, this message translates to:
  /// **'Extensions of other people that you install will be here.'**
  String get extPublicEmpty;

  /// No description provided for @extNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get extNothingFound;

  /// No description provided for @extInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get extInstall;

  /// No description provided for @extInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get extInstalled;

  /// No description provided for @extUpdateTo.
  ///
  /// In en, this message translates to:
  /// **'Update to {version}'**
  String extUpdateTo(String version);

  /// No description provided for @extWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'The administrator of the server has withdrawn it as harmful. It does not run any more.'**
  String get extWithdrawn;

  /// No description provided for @extPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish for everyone'**
  String get extPublish;

  /// No description provided for @extPublishText.
  ///
  /// In en, this message translates to:
  /// **'The file will be seen by people on your server and on servers connected with it, together with your address. You and the helpers you choose can publish new versions.'**
  String get extPublishText;

  /// No description provided for @extPublishAs.
  ///
  /// In en, this message translates to:
  /// **'As'**
  String get extPublishAs;

  /// No description provided for @extPublishMine.
  ///
  /// In en, this message translates to:
  /// **'My extension'**
  String get extPublishMine;

  /// No description provided for @extPublishFor.
  ///
  /// In en, this message translates to:
  /// **'A new version for {name}'**
  String extPublishFor(String name);

  /// No description provided for @extPublishDone.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get extPublishDone;

  /// No description provided for @extPublishOld.
  ///
  /// In en, this message translates to:
  /// **'This or a newer version is published already. Raise “version” in the file.'**
  String get extPublishOld;

  /// No description provided for @extPublishRefused.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept it: {text}'**
  String extPublishRefused(String text);

  /// No description provided for @extHelpers.
  ///
  /// In en, this message translates to:
  /// **'Helpers'**
  String get extHelpers;

  /// No description provided for @extHelpersText.
  ///
  /// In en, this message translates to:
  /// **'They can publish new versions of “{name}”. Only you can take it out of the catalogue and change the helpers.'**
  String extHelpersText(String name);

  /// No description provided for @extHelpersSearch.
  ///
  /// In en, this message translates to:
  /// **'Name or address'**
  String get extHelpersSearch;

  /// No description provided for @extUnpublish.
  ///
  /// In en, this message translates to:
  /// **'Take out of the catalogue'**
  String get extUnpublish;

  /// No description provided for @extUnpublishAsk.
  ///
  /// In en, this message translates to:
  /// **'Take “{name}” out of the catalogue? Those who have installed it keep it.'**
  String extUnpublishAsk(String name);

  /// No description provided for @extWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw as harmful'**
  String get extWithdraw;

  /// No description provided for @extWithdrawAsk.
  ///
  /// In en, this message translates to:
  /// **'Withdraw “{name}”? It will be turned off for everyone on this server and cannot be published here again.'**
  String extWithdrawAsk(String name);

  /// No description provided for @cameraFlip.
  ///
  /// In en, this message translates to:
  /// **'Front or back camera'**
  String get cameraFlip;

  /// No description provided for @themeGroupCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get themeGroupCall;

  /// No description provided for @themeElStage.
  ///
  /// In en, this message translates to:
  /// **'Call area'**
  String get themeElStage;

  /// No description provided for @themeElStageTile.
  ///
  /// In en, this message translates to:
  /// **'Participant\'s tile'**
  String get themeElStageTile;

  /// No description provided for @themeElHeader.
  ///
  /// In en, this message translates to:
  /// **'Header of a chat'**
  String get themeElHeader;

  /// No description provided for @themeElTitleBar.
  ///
  /// In en, this message translates to:
  /// **'Title bar of the window'**
  String get themeElTitleBar;

  /// No description provided for @themeElOnTitleBar.
  ///
  /// In en, this message translates to:
  /// **'Text on the title bar'**
  String get themeElOnTitleBar;

  /// No description provided for @themeElBubbleTextMine.
  ///
  /// In en, this message translates to:
  /// **'Text of own messages'**
  String get themeElBubbleTextMine;

  /// No description provided for @micMonitor.
  ///
  /// In en, this message translates to:
  /// **'Monitoring'**
  String get micMonitor;

  /// No description provided for @micListenAlone.
  ///
  /// In en, this message translates to:
  /// **'Others in the call do not hear you now: your microphone is off for them.'**
  String get micListenAlone;

  /// No description provided for @micMonitorOn.
  ///
  /// In en, this message translates to:
  /// **'You hear yourself, and others in the call hear you as usual.'**
  String get micMonitorOn;

  /// No description provided for @rackModuleIsOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get rackModuleIsOff;

  /// No description provided for @lagTitle.
  ///
  /// In en, this message translates to:
  /// **'Delay of the stream'**
  String get lagTitle;

  /// No description provided for @lagMine.
  ///
  /// In en, this message translates to:
  /// **'My stream'**
  String get lagMine;

  /// No description provided for @lagEncoding.
  ///
  /// In en, this message translates to:
  /// **'Compressing'**
  String get lagEncoding;

  /// No description provided for @lagQueue.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be sent'**
  String get lagQueue;

  /// No description provided for @lagWay.
  ///
  /// In en, this message translates to:
  /// **'On the way, by the server'**
  String get lagWay;

  /// No description provided for @lagWayDirect.
  ///
  /// In en, this message translates to:
  /// **'On the way, directly'**
  String get lagWayDirect;

  /// No description provided for @lagBuffer.
  ///
  /// In en, this message translates to:
  /// **'Buffer'**
  String get lagBuffer;

  /// No description provided for @lagDecoding.
  ///
  /// In en, this message translates to:
  /// **'Unpacking'**
  String get lagDecoding;

  /// No description provided for @lagControl.
  ///
  /// In en, this message translates to:
  /// **'Control, from hand to picture'**
  String get lagControl;

  /// No description provided for @lagInput.
  ///
  /// In en, this message translates to:
  /// **'The command: network'**
  String get lagInput;

  /// No description provided for @lagApps.
  ///
  /// In en, this message translates to:
  /// **'The command: both apps'**
  String get lagApps;

  /// No description provided for @lagDoing.
  ///
  /// In en, this message translates to:
  /// **'Done there'**
  String get lagDoing;

  /// No description provided for @lagBack.
  ///
  /// In en, this message translates to:
  /// **'The picture back'**
  String get lagBack;

  /// No description provided for @lagInputLost.
  ///
  /// In en, this message translates to:
  /// **'Movements lost'**
  String get lagInputLost;

  /// No description provided for @lagPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get lagPicture;

  /// No description provided for @lagSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get lagSize;

  /// No description provided for @lagSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get lagSpeed;

  /// No description provided for @lagMbps.
  ///
  /// In en, this message translates to:
  /// **'{speed} Mbit/s'**
  String lagMbps(String speed);

  /// No description provided for @lagFreezes.
  ///
  /// In en, this message translates to:
  /// **'Freezes'**
  String get lagFreezes;

  /// No description provided for @lagUnknown.
  ///
  /// In en, this message translates to:
  /// **'The other side has an older version: its part is not known.'**
  String get lagUnknown;

  /// No description provided for @peopleHistory.
  ///
  /// In en, this message translates to:
  /// **'Show earlier messages to new members'**
  String get peopleHistory;

  /// No description provided for @timelineClosed.
  ///
  /// In en, this message translates to:
  /// **'Earlier messages will open once someone who has them is online.'**
  String get timelineClosed;

  /// No description provided for @msgEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier message'**
  String get msgEarlier;

  /// No description provided for @settingsSectionStream.
  ///
  /// In en, this message translates to:
  /// **'Stream'**
  String get settingsSectionStream;

  /// No description provided for @settingsVideo.
  ///
  /// In en, this message translates to:
  /// **'Camera and stream'**
  String get settingsVideo;

  /// No description provided for @settingsPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personalisation'**
  String get settingsPersonal;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsProtection.
  ///
  /// In en, this message translates to:
  /// **'Security and privacy'**
  String get settingsProtection;

  /// No description provided for @hotkeysVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get hotkeysVoice;

  /// No description provided for @hotkeysDrawing.
  ///
  /// In en, this message translates to:
  /// **'Drawing'**
  String get hotkeysDrawing;

  /// No description provided for @hotkeysSystem.
  ///
  /// In en, this message translates to:
  /// **'System and notifications'**
  String get hotkeysSystem;

  /// No description provided for @hotkeyMic.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get hotkeyMic;

  /// No description provided for @hotkeyDeafen.
  ///
  /// In en, this message translates to:
  /// **'Microphone and headphones'**
  String get hotkeyDeafen;

  /// No description provided for @hotkeyStream.
  ///
  /// In en, this message translates to:
  /// **'Start or stop the stream'**
  String get hotkeyStream;

  /// No description provided for @hotkeyStreamPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture of the stream'**
  String get hotkeyStreamPicture;

  /// No description provided for @hotkeyStreamSound.
  ///
  /// In en, this message translates to:
  /// **'Sound of the stream'**
  String get hotkeyStreamSound;

  /// No description provided for @hotkeyWindow.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the window'**
  String get hotkeyWindow;

  /// No description provided for @fileSavedSize.
  ///
  /// In en, this message translates to:
  /// **'{size} · saved'**
  String fileSavedSize(String size);

  /// No description provided for @fileGone.
  ///
  /// In en, this message translates to:
  /// **'The file is not there any more'**
  String get fileGone;

  /// No description provided for @voiceVersion.
  ///
  /// In en, this message translates to:
  /// **'Version of the processing'**
  String get voiceVersion;

  /// No description provided for @voiceNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get voiceNew;

  /// No description provided for @settingMicClicks.
  ///
  /// In en, this message translates to:
  /// **'Remove mouse and keyboard clicks'**
  String get settingMicClicks;

  /// No description provided for @settingMicClicksDescription.
  ///
  /// In en, this message translates to:
  /// **'Recognizes a voice and mutes everything else. Between words nothing is heard, during speech clicks get quieter. The voice may sound a little less natural.'**
  String get settingMicClicksDescription;

  /// No description provided for @settingAutoGain.
  ///
  /// In en, this message translates to:
  /// **'Automatic gain'**
  String get settingAutoGain;

  /// No description provided for @settingAutoGainMemory.
  ///
  /// In en, this message translates to:
  /// **'Keeps the voice at one volume and remembers the right gain for every microphone'**
  String get settingAutoGainMemory;

  /// No description provided for @settingNoiseSuppressionDescription.
  ///
  /// In en, this message translates to:
  /// **'Removes background noise: fans, keyboard, street'**
  String get settingNoiseSuppressionDescription;

  /// No description provided for @voiceLegacy.
  ///
  /// In en, this message translates to:
  /// **'Legacy'**
  String get voiceLegacy;

  /// No description provided for @voiceLevel.
  ///
  /// In en, this message translates to:
  /// **'Voice processing'**
  String get voiceLevel;

  /// No description provided for @voiceLevelNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get voiceLevelNone;

  /// No description provided for @voiceLevelUsual.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get voiceLevelUsual;

  /// No description provided for @voiceLevelMost.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get voiceLevelMost;

  /// No description provided for @voiceLevelNoneNote.
  ///
  /// In en, this message translates to:
  /// **'The sound goes as it is. For those who already have a good microphone and a quiet room.'**
  String get voiceLevelNoneNote;

  /// No description provided for @voiceLevelUsualNote.
  ///
  /// In en, this message translates to:
  /// **'Removes noise and evens out the volume. The voice sounds natural. Suits most people.'**
  String get voiceLevelUsualNote;

  /// No description provided for @voiceLevelMostNote.
  ///
  /// In en, this message translates to:
  /// **'Removes noise and evens out the volume more strongly. For a noisy room.'**
  String get voiceLevelMostNote;

  /// No description provided for @voiceStrengthOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get voiceStrengthOff;

  /// No description provided for @voiceStrengthOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get voiceStrengthOn;

  /// No description provided for @voiceStrengthMost.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get voiceStrengthMost;

  /// No description provided for @voiceVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume of the voice'**
  String get voiceVolume;

  /// No description provided for @voiceVolumeNote.
  ///
  /// In en, this message translates to:
  /// **'Works together with the automatic volume.'**
  String get voiceVolumeNote;

  /// No description provided for @voiceNoise.
  ///
  /// In en, this message translates to:
  /// **'Noise removal'**
  String get voiceNoise;

  /// No description provided for @voiceNoiseNote.
  ///
  /// In en, this message translates to:
  /// **'Removes the noise of the room, fans and other sounds. Loads the computer the most.'**
  String get voiceNoiseNote;

  /// No description provided for @voiceEven.
  ///
  /// In en, this message translates to:
  /// **'Compression'**
  String get voiceEven;

  /// No description provided for @voiceEvenNote.
  ///
  /// In en, this message translates to:
  /// **'Makes loud words quieter, so that speech sounds more even.'**
  String get voiceEvenNote;

  /// No description provided for @voiceClicks.
  ///
  /// In en, this message translates to:
  /// **'Keyboard and mouse clicks'**
  String get voiceClicks;

  /// No description provided for @voiceClicksNote.
  ///
  /// In en, this message translates to:
  /// **'Removes the sound of keys and clicks.'**
  String get voiceClicksNote;

  /// No description provided for @voiceWithNoise.
  ///
  /// In en, this message translates to:
  /// **'Works together with noise removal.'**
  String get voiceWithNoise;

  /// No description provided for @voiceDeclip.
  ///
  /// In en, this message translates to:
  /// **'Repair of overload'**
  String get voiceDeclip;

  /// No description provided for @voiceDeclipNote.
  ///
  /// In en, this message translates to:
  /// **'Restores the cut tops of the wave when the microphone is too loud.'**
  String get voiceDeclipNote;

  /// No description provided for @voiceGain.
  ///
  /// In en, this message translates to:
  /// **'Automatic volume'**
  String get voiceGain;

  /// No description provided for @voiceGainNote.
  ///
  /// In en, this message translates to:
  /// **'You are heard equally loud with any microphone. The volume in the system settings does not change.'**
  String get voiceGainNote;

  /// No description provided for @voiceSilence.
  ///
  /// In en, this message translates to:
  /// **'Silence between words'**
  String get voiceSilence;

  /// No description provided for @voiceSilenceNote.
  ///
  /// In en, this message translates to:
  /// **'Mutes what is left of the background while you are silent.'**
  String get voiceSilenceNote;

  /// No description provided for @voiceReset.
  ///
  /// In en, this message translates to:
  /// **'Restore as it was'**
  String get voiceReset;

  /// No description provided for @voiceListenNote.
  ///
  /// In en, this message translates to:
  /// **'Better with headphones. “Hear myself” turns your microphone off for others in the call, “Monitoring” leaves it on. You hear yourself already processed, so a little later.'**
  String get voiceListenNote;

  /// No description provided for @voiceFormerOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get voiceFormerOpen;

  /// No description provided for @voiceExtOff.
  ///
  /// In en, this message translates to:
  /// **'Turn the extension on, and its settings will appear here.'**
  String get voiceExtOff;

  /// No description provided for @voiceBroken.
  ///
  /// In en, this message translates to:
  /// **'The neural noise suppression has not started, so the usual one works. Reinstall the app.'**
  String get voiceBroken;

  /// No description provided for @voiceSlow.
  ///
  /// In en, this message translates to:
  /// **'The computer cannot keep up now, so the usual noise suppression works. The neural one comes back by itself.'**
  String get voiceSlow;

  /// No description provided for @voiceSectionVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get voiceSectionVolume;

  /// No description provided for @phoneNoiseUsual.
  ///
  /// In en, this message translates to:
  /// **'Usual'**
  String get phoneNoiseUsual;

  /// No description provided for @phoneNoiseNetwork.
  ///
  /// In en, this message translates to:
  /// **'Neural'**
  String get phoneNoiseNetwork;

  /// No description provided for @phoneNoiseOffNote.
  ///
  /// In en, this message translates to:
  /// **'Everything around you is heard.'**
  String get phoneNoiseOffNote;

  /// No description provided for @phoneNoiseUsualNote.
  ///
  /// In en, this message translates to:
  /// **'As before: removes steady noise, such as a fan.'**
  String get phoneNoiseUsualNote;

  /// No description provided for @phoneNoiseNetworkNote.
  ///
  /// In en, this message translates to:
  /// **'The same as in the app for computers: removes the noise of the room and other sounds. Uses more battery. If the phone cannot keep up, it switches to the usual one by itself.'**
  String get phoneNoiseNetworkNote;

  /// No description provided for @phoneNoiseSlow.
  ///
  /// In en, this message translates to:
  /// **'The phone cannot keep up, so the usual noise suppression works now.'**
  String get phoneNoiseSlow;

  /// No description provided for @phoneNoiseBroken.
  ///
  /// In en, this message translates to:
  /// **'The neural one has not started, so the usual noise suppression works now.'**
  String get phoneNoiseBroken;

  /// No description provided for @devicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devicesTitle;

  /// No description provided for @devicesHint.
  ///
  /// In en, this message translates to:
  /// **'Where {address} is open. If you do not know a device, log out on it and change the password.'**
  String devicesHint(String address);

  /// No description provided for @devicesThis.
  ///
  /// In en, this message translates to:
  /// **'this device'**
  String get devicesThis;

  /// No description provided for @deviceLastSeen.
  ///
  /// In en, this message translates to:
  /// **'last online {when}'**
  String deviceLastSeen(String when);

  /// No description provided for @devicesAlone.
  ///
  /// In en, this message translates to:
  /// **'Not open anywhere else.'**
  String get devicesAlone;

  /// No description provided for @devicesEndAll.
  ///
  /// In en, this message translates to:
  /// **'Log out on all but this one'**
  String get devicesEndAll;

  /// No description provided for @devicesEndTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out on this device?'**
  String get devicesEndTitle;

  /// No description provided for @devicesEndText.
  ///
  /// In en, this message translates to:
  /// **'You will need to log in again on “{name}”. Chats stay on the server.'**
  String devicesEndText(String name);

  /// No description provided for @devicesEndAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out on all the others?'**
  String get devicesEndAllTitle;

  /// No description provided for @devicesEndAllText.
  ///
  /// In en, this message translates to:
  /// **'Only this device stays. You will need to log in again on the others.'**
  String get devicesEndAllText;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign-in'**
  String get signInTitle;

  /// No description provided for @passwordRowHint.
  ///
  /// In en, this message translates to:
  /// **'After a change you will need to log in again on the other devices.'**
  String get passwordRowHint;

  /// No description provided for @passwordChange.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get passwordChange;

  /// No description provided for @passwordSubmit.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get passwordSubmit;

  /// No description provided for @passwordCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get passwordCurrent;

  /// No description provided for @passwordAgain.
  ///
  /// In en, this message translates to:
  /// **'New password again'**
  String get passwordAgain;

  /// No description provided for @passwordDiffers.
  ///
  /// In en, this message translates to:
  /// **'The new passwords do not match.'**
  String get passwordDiffers;

  /// No description provided for @passwordChangeNote.
  ///
  /// In en, this message translates to:
  /// **'The recovery phrase keeps working. You will need to log in again on the other devices.'**
  String get passwordChangeNote;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report an error or an idea'**
  String get reportTitle;

  /// No description provided for @reportRowHint.
  ///
  /// In en, this message translates to:
  /// **'You can attach the journal of the last minutes.'**
  String get reportRowHint;

  /// No description provided for @reportOpen.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportOpen;

  /// No description provided for @reportBug.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get reportBug;

  /// No description provided for @reportIdea.
  ///
  /// In en, this message translates to:
  /// **'Suggestion'**
  String get reportIdea;

  /// No description provided for @reportWhen.
  ///
  /// In en, this message translates to:
  /// **'When it happened'**
  String get reportWhen;

  /// No description provided for @reportFiveMinutes.
  ///
  /// In en, this message translates to:
  /// **'Last 5 minutes'**
  String get reportFiveMinutes;

  /// No description provided for @reportHalfHour.
  ///
  /// In en, this message translates to:
  /// **'Last 30 minutes'**
  String get reportHalfHour;

  /// No description provided for @reportHour.
  ///
  /// In en, this message translates to:
  /// **'Last hour'**
  String get reportHour;

  /// No description provided for @reportWhatBug.
  ///
  /// In en, this message translates to:
  /// **'What happened'**
  String get reportWhatBug;

  /// No description provided for @reportWhatIdea.
  ///
  /// In en, this message translates to:
  /// **'What to improve'**
  String get reportWhatIdea;

  /// No description provided for @reportHintBug.
  ///
  /// In en, this message translates to:
  /// **'What you were doing and what went wrong'**
  String get reportHintBug;

  /// No description provided for @reportHintIdea.
  ///
  /// In en, this message translates to:
  /// **'What is missing or inconvenient'**
  String get reportHintIdea;

  /// No description provided for @reportShow.
  ///
  /// In en, this message translates to:
  /// **'Show what will be sent'**
  String get reportShow;

  /// No description provided for @reportHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the journal'**
  String get reportHide;

  /// No description provided for @reportNoteBug.
  ///
  /// In en, this message translates to:
  /// **'The description, the versions of the app and the system and the journal will be sent. The journal has no message texts or passwords, addresses are replaced with *.'**
  String get reportNoteBug;

  /// No description provided for @reportNoteIdea.
  ///
  /// In en, this message translates to:
  /// **'Only the description and the versions of the app and the system will be sent, without the journal.'**
  String get reportNoteIdea;

  /// No description provided for @reportNobody.
  ///
  /// In en, this message translates to:
  /// **'On this server nobody receives reports. You can save one to a file and hand it over yourself.'**
  String get reportNobody;

  /// No description provided for @reportSave.
  ///
  /// In en, this message translates to:
  /// **'Save to a file'**
  String get reportSave;

  /// No description provided for @reportSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Sent, thank you'**
  String get reportSent;

  /// No description provided for @reportSentHint.
  ///
  /// In en, this message translates to:
  /// **'If details are needed, you will get a direct message.'**
  String get reportSentHint;

  /// No description provided for @reportAgain.
  ///
  /// In en, this message translates to:
  /// **'Another one'**
  String get reportAgain;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @reportsReceived.
  ///
  /// In en, this message translates to:
  /// **'Received reports'**
  String get reportsReceived;

  /// No description provided for @reportsReceivedHint.
  ///
  /// In en, this message translates to:
  /// **'Only you see this line: reports of this server come to you.'**
  String get reportsReceivedHint;

  /// No description provided for @reportsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get reportsOpen;

  /// No description provided for @reportsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get reportsAll;

  /// No description provided for @reportsBugs.
  ///
  /// In en, this message translates to:
  /// **'Errors'**
  String get reportsBugs;

  /// No description provided for @reportsIdeas.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get reportsIdeas;

  /// No description provided for @reportsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get reportsEmpty;

  /// No description provided for @reportsPick.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get reportsPick;

  /// No description provided for @reportsPickAll.
  ///
  /// In en, this message translates to:
  /// **'Select all ({n})'**
  String reportsPickAll(int n);

  /// No description provided for @reportsPicked.
  ///
  /// In en, this message translates to:
  /// **'Selected: {n}'**
  String reportsPicked(int n);

  /// No description provided for @reportsExportAll.
  ///
  /// In en, this message translates to:
  /// **'Export all'**
  String get reportsExportAll;

  /// No description provided for @reportsExportPicked.
  ///
  /// In en, this message translates to:
  /// **'Export selected ({n})'**
  String reportsExportPicked(int n);

  /// No description provided for @reportExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get reportExport;

  /// No description provided for @reportWrite.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get reportWrite;

  /// No description provided for @reportJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get reportJournal;

  /// No description provided for @reportJournalFor.
  ///
  /// In en, this message translates to:
  /// **'Journal of {n} min'**
  String reportJournalFor(int n);

  /// No description provided for @reportDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get reportDelete;

  /// No description provided for @reportDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the report?'**
  String get reportDeleteTitle;

  /// No description provided for @reportDeleteText.
  ///
  /// In en, this message translates to:
  /// **'It will disappear for you, also from the chat with this person.'**
  String get reportDeleteText;

  /// No description provided for @serversOnVps.
  ///
  /// In en, this message translates to:
  /// **'On a VPS'**
  String get serversOnVps;

  /// No description provided for @hostFailed.
  ///
  /// In en, this message translates to:
  /// **'Did not start'**
  String get hostFailed;

  /// No description provided for @hostLineRelay.
  ///
  /// In en, this message translates to:
  /// **'{domain}, over the internet'**
  String hostLineRelay(String domain);

  /// No description provided for @hostLineLocal.
  ///
  /// In en, this message translates to:
  /// **'{domain}, my network only'**
  String hostLineLocal(String domain);

  /// No description provided for @hostPortTaken.
  ///
  /// In en, this message translates to:
  /// **'Port {port} is taken by another program. Koksha can take a free one.'**
  String hostPortTaken(String port);

  /// No description provided for @hostTakeFreePort.
  ///
  /// In en, this message translates to:
  /// **'Take a free port'**
  String get hostTakeFreePort;

  /// No description provided for @hostPortHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a free one'**
  String get hostPortHint;

  /// No description provided for @errorPortTaken.
  ///
  /// In en, this message translates to:
  /// **'Port {port} is taken by another program. Enter another one or leave the field empty.'**
  String errorPortTaken(String port);

  /// No description provided for @hostDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get hostDelete;

  /// No description provided for @hostDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the server?'**
  String get hostDeleteTitle;

  /// No description provided for @hostDeleteText.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and everything on it (accounts, messages and files) will be deleted from this computer. This cannot be undone.'**
  String hostDeleteText(String name);

  /// No description provided for @extSwitchOn.
  ///
  /// In en, this message translates to:
  /// **'{name}: on'**
  String extSwitchOn(String name);

  /// No description provided for @extSwitchPaused.
  ///
  /// In en, this message translates to:
  /// **'{name}: paused'**
  String extSwitchPaused(String name);

  /// No description provided for @extWorks.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get extWorks;

  /// No description provided for @extPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get extPaused;

  /// No description provided for @extSwitchMore.
  ///
  /// In en, this message translates to:
  /// **'More extensions'**
  String get extSwitchMore;

  /// No description provided for @extShowSwitch.
  ///
  /// In en, this message translates to:
  /// **'Show the switch at the top'**
  String get extShowSwitch;

  /// No description provided for @extShowSwitchPhone.
  ///
  /// In en, this message translates to:
  /// **'Show the switch in the side menu'**
  String get extShowSwitchPhone;

  /// No description provided for @extShowSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'It pauses the extension and turns it on again.'**
  String get extShowSwitchHint;

  /// No description provided for @rackOrder.
  ///
  /// In en, this message translates to:
  /// **'Order of the processing'**
  String get rackOrder;

  /// No description provided for @rackOrderReset.
  ///
  /// In en, this message translates to:
  /// **'Restore the order'**
  String get rackOrderReset;

  /// No description provided for @rackOrderNote.
  ///
  /// In en, this message translates to:
  /// **'Modules with dots on the left can be dragged. The repair of overload is always the first, the limiter is always the last.'**
  String get rackOrderNote;

  /// No description provided for @rackMove.
  ///
  /// In en, this message translates to:
  /// **'Drag to change the order'**
  String get rackMove;

  /// No description provided for @rackOwn.
  ///
  /// In en, this message translates to:
  /// **'Only your own tuning works. Turn 🎚️ at the top off, and the usual processing comes back. Your tuning is kept.'**
  String get rackOwn;

  /// No description provided for @rackCleaning.
  ///
  /// In en, this message translates to:
  /// **'Cleaning and volume'**
  String get rackCleaning;

  /// No description provided for @rackCleaningNote.
  ///
  /// In en, this message translates to:
  /// **'Noise, clicks and the volume of the voice.'**
  String get rackCleaningNote;

  /// No description provided for @rackNetwork.
  ///
  /// In en, this message translates to:
  /// **'Neural network'**
  String get rackNetwork;

  /// No description provided for @rackWayFresh.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get rackWayFresh;

  /// No description provided for @rackWayFormer.
  ///
  /// In en, this message translates to:
  /// **'Former'**
  String get rackWayFormer;

  /// No description provided for @rackClean.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get rackClean;

  /// No description provided for @rackEven.
  ///
  /// In en, this message translates to:
  /// **'Evenness'**
  String get rackEven;

  /// No description provided for @rackTwoNoises.
  ///
  /// In en, this message translates to:
  /// **'Two noise removals are on: the neural network and the one by a sample. The voice may sound dull.'**
  String get rackTwoNoises;

  /// No description provided for @rackClicksNeedNetwork.
  ///
  /// In en, this message translates to:
  /// **'The new way needs the neural network. Without it only the former one works.'**
  String get rackClicksNeedNetwork;

  /// No description provided for @rackExport.
  ///
  /// In en, this message translates to:
  /// **'Save to a file'**
  String get rackExport;

  /// No description provided for @rackImport.
  ///
  /// In en, this message translates to:
  /// **'Load from a file'**
  String get rackImport;

  /// No description provided for @rackImported.
  ///
  /// In en, this message translates to:
  /// **'Preset “{name}” loaded'**
  String rackImported(String name);

  /// No description provided for @rackImportBroken.
  ///
  /// In en, this message translates to:
  /// **'This is not a microphone preset of Koksha'**
  String get rackImportBroken;

  /// No description provided for @rackIsThere.
  ///
  /// In en, this message translates to:
  /// **'The settings are in the section “Voice and microphone”.'**
  String get rackIsThere;

  /// No description provided for @reportMenu.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportMenu;

  /// No description provided for @compactMode.
  ///
  /// In en, this message translates to:
  /// **'Compact mode'**
  String get compactMode;

  /// No description provided for @compactExit.
  ///
  /// In en, this message translates to:
  /// **'Expand the app'**
  String get compactExit;

  /// No description provided for @callOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the call'**
  String get callOpen;

  /// No description provided for @clipToCorner.
  ///
  /// In en, this message translates to:
  /// **'To the corner'**
  String get clipToCorner;

  /// No description provided for @clipBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the chat'**
  String get clipBack;

  /// No description provided for @clipInCorner.
  ///
  /// In en, this message translates to:
  /// **'Plays in the corner'**
  String get clipInCorner;

  /// No description provided for @voiceStop.
  ///
  /// In en, this message translates to:
  /// **'Stop and listen'**
  String get voiceStop;

  /// No description provided for @voiceDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the recording'**
  String get voiceDelete;

  /// No description provided for @personTileCommon.
  ///
  /// In en, this message translates to:
  /// **'Groups in common'**
  String get personTileCommon;

  /// No description provided for @personTileCommonShort.
  ///
  /// In en, this message translates to:
  /// **'In common'**
  String get personTileCommonShort;

  /// No description provided for @personTileSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get personTileSound;

  /// No description provided for @personNoteMine.
  ///
  /// In en, this message translates to:
  /// **'My note'**
  String get personNoteMine;

  /// No description provided for @personCommonWith.
  ///
  /// In en, this message translates to:
  /// **'In common with {name}'**
  String personCommonWith(String name);

  /// No description provided for @searchScope.
  ///
  /// In en, this message translates to:
  /// **'Where and whose messages'**
  String get searchScope;

  /// No description provided for @searchWhere.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get searchWhere;

  /// No description provided for @searchWho.
  ///
  /// In en, this message translates to:
  /// **'From whom'**
  String get searchWho;

  /// No description provided for @searchInAll.
  ///
  /// In en, this message translates to:
  /// **'Everywhere'**
  String get searchInAll;

  /// No description provided for @searchInDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct chats'**
  String get searchInDirect;

  /// No description provided for @searchInGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get searchInGroups;

  /// No description provided for @searchInServers.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get searchInServers;

  /// No description provided for @searchInList.
  ///
  /// In en, this message translates to:
  /// **'Chats and servers'**
  String get searchInList;

  /// No description provided for @searchPlaceHint.
  ///
  /// In en, this message translates to:
  /// **'Chat or server'**
  String get searchPlaceHint;

  /// No description provided for @searchFromMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get searchFromMe;

  /// No description provided for @reportsAnyState.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get reportsAnyState;

  /// No description provided for @reportsState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get reportsState;

  /// No description provided for @reportWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get reportWaiting;

  /// No description provided for @reportWorking.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get reportWorking;

  /// No description provided for @reportChecking.
  ///
  /// In en, this message translates to:
  /// **'Being checked'**
  String get reportChecking;

  /// No description provided for @reportPostponed.
  ///
  /// In en, this message translates to:
  /// **'Postponed'**
  String get reportPostponed;

  /// No description provided for @reportSolved.
  ///
  /// In en, this message translates to:
  /// **'Solved'**
  String get reportSolved;

  /// No description provided for @mentionedYou.
  ///
  /// In en, this message translates to:
  /// **'You were mentioned'**
  String get mentionedYou;

  /// No description provided for @mentionOnline.
  ///
  /// In en, this message translates to:
  /// **'everyone who is online now'**
  String get mentionOnline;

  /// No description provided for @mentionHere.
  ///
  /// In en, this message translates to:
  /// **'everyone with access to this channel'**
  String get mentionHere;

  /// No description provided for @mentionEveryone.
  ///
  /// In en, this message translates to:
  /// **'all members'**
  String get mentionEveryone;

  /// No description provided for @settingAway.
  ///
  /// In en, this message translates to:
  /// **'When Koksha is minimized'**
  String get settingAway;

  /// No description provided for @awayPopups.
  ///
  /// In en, this message translates to:
  /// **'Pop-up notifications'**
  String get awayPopups;

  /// No description provided for @awayPopupsNote.
  ///
  /// In en, this message translates to:
  /// **'Koksha itself shows them in the corner of the screen, even if Windows notifications are off'**
  String get awayPopupsNote;

  /// No description provided for @awaySystem.
  ///
  /// In en, this message translates to:
  /// **'Windows notifications'**
  String get awaySystem;

  /// No description provided for @awaySystemNote.
  ///
  /// In en, this message translates to:
  /// **'The system shows them and keeps them in its notification centre'**
  String get awaySystemNote;

  /// No description provided for @awayShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get awayShow;

  /// No description provided for @awayShowNote.
  ///
  /// In en, this message translates to:
  /// **'Notifications of the system'**
  String get awayShowNote;

  /// No description provided for @awayShowPhoneNote.
  ///
  /// In en, this message translates to:
  /// **'Notifications of the phone'**
  String get awayShowPhoneNote;

  /// No description provided for @awayNone.
  ///
  /// In en, this message translates to:
  /// **'Do not show'**
  String get awayNone;

  /// No description provided for @awayNoneNote.
  ///
  /// In en, this message translates to:
  /// **'The sound, the unread count and the flashing taskbar button stay'**
  String get awayNoneNote;

  /// No description provided for @awayNonePhoneNote.
  ///
  /// In en, this message translates to:
  /// **'The sound and the unread count stay'**
  String get awayNonePhoneNote;

  /// No description provided for @settingMentions.
  ///
  /// In en, this message translates to:
  /// **'Mentions'**
  String get settingMentions;

  /// No description provided for @settingMentionsMe.
  ///
  /// In en, this message translates to:
  /// **'I am mentioned'**
  String get settingMentionsMe;

  /// No description provided for @settingMentionsMeDescription.
  ///
  /// In en, this message translates to:
  /// **'Notify even if the chat is muted.'**
  String get settingMentionsMeDescription;

  /// No description provided for @settingMentionsAll.
  ///
  /// In en, this message translates to:
  /// **'To everybody: @online, @here, @everyone'**
  String get settingMentionsAll;

  /// No description provided for @settingMentionsAllDescription.
  ///
  /// In en, this message translates to:
  /// **'When everybody is called at once.'**
  String get settingMentionsAllDescription;

  /// No description provided for @roomMentionsMe.
  ///
  /// In en, this message translates to:
  /// **'Mentions of me'**
  String get roomMentionsMe;

  /// No description provided for @roomMentionsAll.
  ///
  /// In en, this message translates to:
  /// **'Mentions of everybody'**
  String get roomMentionsAll;

  /// No description provided for @settingHideConnection.
  ///
  /// In en, this message translates to:
  /// **'Hide the notification “{title}”'**
  String settingHideConnection(String title);

  /// No description provided for @settingHideConnectionDescription.
  ///
  /// In en, this message translates to:
  /// **'The Android settings will open: turn off “{channel}” there. Messages and calls will keep coming.'**
  String settingHideConnectionDescription(String channel);

  /// No description provided for @settingHideConnectionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get settingHideConnectionOpen;

  /// No description provided for @emojiCredit.
  ///
  /// In en, this message translates to:
  /// **'Emoji: Noto Emoji by Google, licences OFL 1.1 and CC BY 4.0'**
  String get emojiCredit;

  /// No description provided for @extPermDrawings.
  ///
  /// In en, this message translates to:
  /// **'Show the drawings on your stream to other programs on this computer'**
  String get extPermDrawings;

  /// No description provided for @obsOff.
  ///
  /// In en, this message translates to:
  /// **'The extension is off, the link does not work.'**
  String get obsOff;

  /// No description provided for @obsLink.
  ///
  /// In en, this message translates to:
  /// **'Link for OBS'**
  String get obsLink;

  /// No description provided for @obsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get obsCopy;

  /// No description provided for @obsCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get obsCopied;

  /// No description provided for @obsChange.
  ///
  /// In en, this message translates to:
  /// **'Change the link'**
  String get obsChange;

  /// No description provided for @obsLinkHint.
  ///
  /// In en, this message translates to:
  /// **'The link works only on this computer and does not change by itself. Change it if viewers have seen it by accident.'**
  String get obsLinkHint;

  /// No description provided for @obsBusy.
  ///
  /// In en, this message translates to:
  /// **'Another program has taken the address of this link. Change the link and paste the new one into OBS.'**
  String get obsBusy;

  /// No description provided for @obsHow.
  ///
  /// In en, this message translates to:
  /// **'How to connect'**
  String get obsHow;

  /// No description provided for @obsStep1.
  ///
  /// In en, this message translates to:
  /// **'In OBS add a “Browser” source.'**
  String get obsStep1;

  /// No description provided for @obsStep2.
  ///
  /// In en, this message translates to:
  /// **'Paste the link, set the size to that of the stream.'**
  String get obsStep2;

  /// No description provided for @obsStep3.
  ///
  /// In en, this message translates to:
  /// **'Put the source above the screen capture.'**
  String get obsStep3;

  /// No description provided for @obsConnected.
  ///
  /// In en, this message translates to:
  /// **'OBS is connected'**
  String get obsConnected;

  /// No description provided for @obsWaiting.
  ///
  /// In en, this message translates to:
  /// **'OBS is not connected yet'**
  String get obsWaiting;
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  Future<L10n> load(Locale locale) {
    return SynchronousFuture<L10n>(lookupL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'ja',
    'pt',
    'ru',
    'tr',
    'uk',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

L10n lookupL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return L10nDe();
    case 'en':
      return L10nEn();
    case 'es':
      return L10nEs();
    case 'fr':
      return L10nFr();
    case 'ja':
      return L10nJa();
    case 'pt':
      return L10nPt();
    case 'ru':
      return L10nRu();
    case 'tr':
      return L10nTr();
    case 'uk':
      return L10nUk();
    case 'zh':
      return L10nZh();
  }

  throw FlutterError(
    'L10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
