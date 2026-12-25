# Vent / Mio Chat fork — customization log

This fork of [FluffyChat](https://github.com/krille-chan/fluffychat) is maintained
for two consumers from a **single** integration branch, `vent`:

1. **Embedded in the Vent app** (`vent-app` submodule). Vent imports only widgets
   (e.g. `ChatList`) and wraps them in its **own** `MaterialApp` + theme. FluffyChat's
   own app name and theme are therefore **never rendered** inside Vent.
2. **Standalone "Mio Chat" app**, built directly from this fork. Uses FluffyChat's own
   `FluffyChatApp` / `FluffyThemes`, so it shows the Mio Chat identity + B&W theme.

## Branch model

| Branch  | Role                                                        | Commit here? |
|---------|-------------------------------------------------------------|--------------|
| `main`  | Pristine mirror of `upstream/main` (krille-chan/fluffychat) | ❌ never      |
| `vent`  | All customizations below; submodule + standalone build from | ✅ yes        |
| topic/* | Generic bug fixes → PR to upstream, then delete             | ✅ then PR    |

Sync upstream often (small conflicts beat rare huge ones): `./scripts/sync-upstream.sh`.
All customization commits are prefixed `[vent]` so they are easy to find and re-apply.

## Customization map (every upstream file we touch — keep this current)

| File | Change | Why |
|------|--------|-----|
| `lib/config/setting_keys.dart` | `applicationName` default `FluffyChat` → `Mio Chat` | Standalone app identity |
| `lib/config/setting_keys.dart` | `colorSchemeSeedInt` default `0xFF5625BA` → `0xFF000000` | Black seed for B&W theme |
| `lib/config/themes.dart` | `DynamicSchemeVariant.rainbow` → `.monochrome` | Black & white "prototype" theme |
| `lib/config/vent_integration.dart` | **New file** — `VentIntegration` host hooks | Single seam for everything below |
| `lib/pages/chat_list/chat_list.dart` | Add `visibleRooms`; `filteredRooms` + `_updateRoomTags` read it | Host can hide server-managed rooms |
| `lib/pages/chat_list/chat_list.dart` | Shared-media listeners moved to `_listenForSharedMedia`, not started when `embedded` | Host takes no shares; the plugin also reports links that open the app, so a Vent link opened the Share dialog over the chat list |
| `lib/pages/chat_list/chat_list_body.dart` | Room counts use `visibleRooms`; empty state defers to `chatListEmptyBuilder`; Groups filter hidden unless `VentIntegration.groupChatsEnabled` | Vent renders its own empty state |
| `lib/pages/chat_list/chat_list_header.dart` | Hide `ClientChooserButton`, pin the search icon when `embedded`; with `VentIntegration.searchHandler` set the search bar is read-only and opens the host's search | Host owns accounts/settings/navigation, and searches chats + its own user directory (Conduit's only finds people you already share a room with) |
| `lib/widgets/matrix.dart` | No `BackgroundPush` at all when `embedded` | Host owns push: it registers its own FCM token as the Matrix pusher (one Firebase plugin, one token for chat and host notifications). Also retires the `onFcmError` dialog, which crashed there ("context that does not include a Navigator") |
| `lib/widgets/matrix.dart` | No unprompted web `Notification.requestPermission()` when `embedded` | Host asks from a button (iOS ignores gesture-less prompts); a blocked unprompted prompt would block the host's web push for good |
| `lib/widgets/local_notifications_extension.dart` | Web in-page notification only when permission is granted, and never throws | The constructor throws on mobile browsers (service-worker only there); tag stays the room id so it replaces the host's push instead of doubling it |
| `lib/widgets/local_notifications_extension.dart`, `lib/widgets/matrix.dart` | With `VentIntegration.chatNotificationHandler` set, in-app chat notifications go to the host on every platform, and FluffyChat never initializes the notifications plugin | One plugin owner and one tap router: FluffyChat routed taps through `FluffyChatApp.router`, which an embedding host never shows, so a tapped chat notification went nowhere. Mobile also had no in-app chat notification at all |
| `lib/widgets/matrix.dart` | `activeRoomId` asks `VentIntegration.activeRoomIdResolver` first | Same router reason: without it the open chat notified about its own messages |
| `lib/pages/chat_list/chat_list_item.dart` | Declining an invite the server 403s on marks it left locally | A stale local invite was undismissable ("no permission") |
| `lib/pages/chat_list/start_chat_fab.dart` | Offers the tap to `VentIntegration.handleStartChat` before `/rooms/newprivatechat` | Host finds people in its own directory; its accounts are not arbitrary Matrix IDs |
| `lib/utils/url_launcher.dart` | `launchUrl()` offers the URL to `VentIntegration.handleUrl` first | A link to a host screen opens in the app, not the browser |
| `lib/pages/chat/events/message_content.dart` | Text branch offers the body to `VentIntegration.messageEmbedBuilder` | Host renders a shared event/moment/profile as its own preview card |
| `lib/pages/chat/chat_view.dart` | App-bar overflow defers to `VentIntegration.chatActionsBuilder` | Host replaces the Matrix menu (encryption / emotes / leave) with its own |
| `lib/pages/chat_details/chat_details_view.dart` | Same deferral for the details screen | A deep link can still land there |
| `lib/pages/chat/chat_app_bar_title.dart` | Title tap offers itself to `VentIntegration.handleChatTitleTap` first | Host opens the person, not the room settings |
| `lib/pages/chat_details/participant_list_item.dart` | Member tap offers itself to `VentIntegration.handleMemberTap` first | Host opens the member profile, not the moderation menu |
| `lib/pages/chat/chat_input_row.dart` | Composer placeholder is neutral when `embedded` | "Unencrypted message" advertises a setting an embedded user cannot change |
| `lib/config/vent_chat_design.dart` | **New file** — `VentChatDesign` ThemeExtension (glass fills, display title style, bubble colours, accent), `VentGlassCircleButton`, `VentGlassBlur`, `ventDaySeparator` | Host hands its design tokens through its chat theme; every restyle below reads `VentChatDesign.of(context)`, which is null unless `VentIntegration.embedded` **and** the host installed the extension |
| `lib/pages/chat_list/vent_chat_list_item.dart` | **New file** — `VentChatListItem` / `VentChatCard`: glass row card (avatar, name, "last · time", accent unread dot) | Vent chat-list design |
| `chat_list.dart`, `chat_view.dart`, `message.dart`, `vent_chat_design.dart`, `chat_search_images_tab.dart` (review fixes) | Embedded forces `ActiveFilter.allChats` after the saved-filter restore; composer pill is `glassFill` blended over `surface` (opaque); app-bar blur kept in selection mode; a reply whose body is a Vent link keeps its bubble (no host embed); day-separator diff uses UTC midnights; image-search months grouped by the displayed label | Saved standalone filters stranded the list; text showed through the composer/selection bar; invisible quote; DST off-by-one; Jalali month headers |
| `lib/pages/chat_list/vent_chat_list_header.dart` | **New file** — display title + glass search and compose buttons | Replaces the search field and the FAB when embedded |
| `lib/pages/chat_list/chat_list_item.dart` | Early return to `VentChatListItem` when `VentChatDesign.of` is set; `_declineInvitation` made public (`declineInvitation`) | Reuse the invite-decline path from the new row |
| `lib/pages/chat_list/chat_list_body.dart` | Header swap and no filter chips when `VentChatDesign.of` is set (stock search mode keeps the stock header) | The design shows neither a search field nor chips |
| `lib/pages/chat_list/chat_list_view.dart` | No FAB and a transparent Material when `VentChatDesign.of` is set | A colourless Material paints `canvasColor`, hiding the host backdrop |
| `lib/pages/chat/chat_view.dart` | Transparent frosted app bar, glass back button, transparent composer gradient, glass composer pill (all gated on `VentChatDesign.of`); drag overlay uses `colorScheme.surface` | Conversation design |
| `lib/pages/chat/chat_app_bar_title.dart` | 40px avatar, muted presence line, "last active" fallback when `VentChatDesign.of` is set | Presence line from `CachedPresence`; omitted when the server sends none |
| `lib/pages/chat/chat_event_list.dart` | Day separator is plain centred text when `VentChatDesign.of` is set | Conversation design |
| `lib/pages/chat/events/message.dart` | Pill bubbles (all corners round), glass incoming / blue outgoing, no gradient, and no bubble at all around a host embed (`messageEmbedBuilder` result) when `VentChatDesign.of` is set | Conversation design; the shared-event card must not sit in a bubble |
| `lib/config/vent_integration.dart` | `VentIntegration.dateFormatter` hook + `formatDate` helper + `VentDateStyle` enum | Host date labels: a host whose users read Jalali dates formats every chat date itself; null hook = stock `intl` formatting, so Mio Chat is unchanged |
| `lib/utils/date_time_extension.dart`, `lib/config/vent_chat_design.dart` (`ventDaySeparator`), `lib/pages/chat_search/chat_search_images_tab.dart` | Every `DateFormat` call for a chat date (row times, day separators, message timestamps, last active, search results) asks `VentIntegration.formatDate` first, with the stock formatting as the fallback | Jalali (or any host calendar) in the whole chat from one seam |
| `lib/pages/chat_list/vent_chat_list_header.dart` | Adds the top safe-area inset; title gets `vazir`/`Roboto` fallback fonts and no letter-spacing in RTL | The list sits under the status bar (its SafeArea does not take the top), so the title and buttons were behind the notch; Boldonse has no Arabic-script glyphs |
| `lib/pages/chat_list/vent_chat_list_item.dart` | Time is a trailing element at the end edge (left in RTL) above the unread dot instead of inline after the message; no time for a room without events | Consistent position on every row; a room with no events reports year 0, which no calendar converter should be asked to format |
| `lib/config/vent_integration.dart` | `chatListItemMenuBuilder`, `contextMenuBuilder`, `pullDownMenuBuilder`, `confirmHandler`, `actionSheetHandler` hooks + the `VentChatMenuAction` row type (with an `id` the host relabels by); `nameFallback` helper | The host draws every chat menu, confirmation and action sheet with its own components, so a long-press in a chat matches a long-press anywhere else in the host |
| `lib/pages/chat_list/vent_chat_list_item.dart` | `VentChatCard.menuWrapper`; with `chatListItemMenuBuilder` set the row's long-press (and avatar tap) is the host's menu instead of `chatContextAction`'s `showMenu` | The stock menu offered tags, spaces, low priority and "Leave" on a one-to-one chat |
| `lib/pages/chat_list/vent_chat_list_item.dart` | The row reads its name inside the `loadHeroUsers` builder | Read outside, a person stayed "User" after their name had loaded, until the next sync redrew the list |
| `lib/pages/chat/chat.dart`, `chat_event_list.dart`, `events/message.dart` | `ChatController.ventMessageActions(event)`; with `contextMenuBuilder` set, a long-press on a bubble opens the host's menu for that message (reply, react, copy, edit, forward, pin, save, select, delete, report — "select" enters the stock selection mode) and a tap no longer selects | Selection mode as the only long-press was a Matrix-client idiom, not the host's |
| `lib/pages/chat/events/message.dart` | Incoming avatar tap offers itself to `VentIntegration.handleMemberTap` first | It opened the stock member menu and `UserDialog`, which prints the raw chat id |
| `lib/pages/chat/chat_input_row.dart` | Composer "+" uses `pullDownMenuBuilder` when set | Stock `PopupMenuButton` with Material list tiles |
| `lib/pages/chat/chat_view.dart` | Selection bar "…" uses `pullDownMenuBuilder` when set, without "Message info" | Stock popup; message info shows the raw event JSON |
| `lib/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart`, `show_modal_action_popup.dart` | `showOkCancelAlertDialog` / `showModalActionPopup` defer to `confirmHandler` / `actionSheetHandler` when set | Every stock confirmation (leave, unpin, discard edit…) and action sheet (pinned messages, avatar actions…) in the host's style from two seams |
| `lib/utils/client_manager.dart` | `mxidLocalPartFallback: !VentIntegration.embedded` | Embedded chat ids are opaque (`@u<hash>`); a user without a display name reads "User", never their id |
| `lib/pages/chat/events/message_content.dart`, `poll.dart`, `input_bar.dart`, `widgets/adaptive_dialogs/user_dialog.dart` | Display-name fallbacks use `VentIntegration.nameFallback` instead of the id's local part | Same: no chat id ever shown when embedded |
| `lib/pages/chat/event_info_dialog.dart` | Embedded: sender shown without `[@id]`, and no raw/encrypted JSON source | Developer tooling, and it printed the chat id |
| `lib/utils/adaptive_bottom_sheet.dart`, `lib/utils/show_scaffold_dialog.dart`, `lib/pages/new_private_chat/new_private_chat_view.dart`, `lib/pages/settings_3pid/settings_3pid_view.dart`, `lib/pages/chat_details/chat_details_view.dart` | `theme.scaffoldBackgroundColor` → `theme.colorScheme.surface` (all unconditional) | These used the scaffold colour as an opaque *fill*. The host makes the scaffold transparent to show its backdrop, so sheets/dialogs/avatars would be see-through. Identical in the stock theme (M3 scaffold colour == `colorScheme.surface`), so Mio Chat is unchanged |
| `lib/config/vent_integration.dart`, `lib/pages/chat/chat.dart`, `chat_view.dart`, `events/message.dart`, `events/message_reactions.dart` | `readOnlyListenable` / `readOnlyFor` / `isReadOnly`, `readOnlyBarBuilder`, `sendFailedHandler` hooks. While the host has a room read-only, the composer is replaced by the host's bar; sending, attachments, voice, location, reply, edit, pin, resend of a failed message, reactions (picker and chips), typing and the call button are off, and read receipts go out private. Embedded, a composer message that is refused (`M_FORBIDDEN`) or fails otherwise goes back into the composer and its draft, and the host is told; it is never resent by itself | A Vent block makes direct chats read-only for both people while keeping their history (vent-backend ADR 0016). Null hooks = stock behaviour |
| `lib/config/vent_integration.dart`, `lib/pages/chat/chat.dart`, `chat_view.dart` | `messageReportHandler` hook in `reportEventAction`; the selection menu no longer offers Report on your own message | Message reports reach the host's moderation instead of the homeserver, where nobody reads them |
| `lib/config/vent_integration.dart`, `lib/utils/matrix_sdk_extensions/filtered_timeline_extension.dart` | `eventVisibilityFilter` / `isEventVisible` hook, checked in `isVisibleInGui` | Vent's "Delete chat" hides a direct chat's history for this account only, without leaving the room (leaving a direct room strands the next message in a fresh room the other person has to accept). Null hook = stock behaviour |

### The `VentIntegration` seam

Host-app behaviour is injected through `VentIntegration` (a handful of static
hooks) rather than by forking widgets. Every hook is null/false by default, so
the standalone Mio Chat build takes exactly the upstream path. Prefer adding a
hook + a one-line call site over rewriting a widget — that is what keeps the
`sync-upstream.sh` conflicts to a `git merge` of adjacent lines.

The Vent app installs its hooks in
`vent-app/lib/modules/chat/presentation/pages/vent_chat_tab.dart`, themes the
embedded screens via `VentChatTheme`, and mounts the FluffyChat routes it
exposes from `vent-app/lib/modules/chat/presentation/chat_routes.dart`.

### Not yet done (planned)
- Standalone platform identity for store publishing: `android/app/src/main/AndroidManifest.xml`
  label, `ios/Runner/Info.plist` `CFBundleDisplayName` → "Mio Chat"; unique appId/bundle id.
  (Vent has its own `android/` + `ios/`, so these only affect the standalone build.)
- Logo / launcher icon / splash asset swaps (replace file contents, keep filenames → no text conflict).

## Why this stays conflict-free
- Branding is driven by runtime settings + a Material 3 scheme variant, not by forking widgets.
- Host-app behaviour goes through `VentIntegration`, so the chat/list widgets —
  the files upstream changes most — carry a handful of guarded lines rather than
  a rewrite. Each is tagged `[vent]` so `sync-upstream.sh` conflicts are obvious.
- Vent's own theme, routes and empty state live in `vent-app`, not in this fork.
