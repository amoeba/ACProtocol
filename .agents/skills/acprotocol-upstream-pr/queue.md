# Queue

The difference between `overrides` and upstream's `main` (`3b3b70e`), split into 50 changes, in the order of our commits. Each is a patch against upstream in `patches/`. All 50 together give exactly our `protocol.xml` merged with upstream's.

**After** is what must be merged first. "Same lines" means that the changes are independent, but Git would report a conflict. Every other pair merges cleanly in either order.

| # | Change | Commits | After | Before proposing |
|---|---|---|---|---|
| 1 | [observer-value](patches/observer-value.patch) | f02f873, 61568ac |  | Submitted in [ACClientLib/ACProtocol#5](https://github.com/ACClientLib/ACProtocol/pull/5). [Text](prs/observer-value.md) |
| 2 | [emote-duplicate](patches/emote-duplicate.patch) | f02f873 |  | Delete the line instead of commenting it out |
| 3 | [portal-duplicate](patches/portal-duplicate.patch) | f02f873, 10162cb |  | Remove the text about upstream |
| 4 | [enchantmentmask-remove](patches/enchantmentmask-remove.patch) | f02f873 |  | Delete the enum instead of commenting it out |
| 5 | [interpreted-spelling](patches/interpreted-spelling.patch) | e5b0cef |  |  |
| 6 | [interpreted-command-type](patches/interpreted-command-type.patch) | f890264 |  |  |
| 7 | [stance-invalid](patches/stance-invalid.patch) | e8a7d4a |  | Remove the comment. It claims something about emotes that the changelog says isn't proven |
| 8 | [fragment-group](patches/fragment-group.patch) | 948ea62 |  |  |
| 9 | [control-text](patches/control-text.patch) | 20a26f3 |  | No changelog entry. Needs evidence |
| 10 | [admin-f7c2](patches/admin-f7c2.patch) | 20a26f3 |  |  |
| 11 | [string32l-password](patches/string32l-password.patch) | 9cca1ee, ae01d97 |  | The 6 password logins in the captures aren't from retail servers. Say so |
| 12 | [string32l-ticket](patches/string32l-ticket.patch) | 7cf214c | string32l-password |  |
| 13 | [title-table-version](patches/title-table-version.patch) | a729da9 |  |  |
| 14 | [rawmotion-4byte-ids](patches/rawmotion-4byte-ids.patch) | cb76555 |  |  |
| 15 | [rawmotion-command-count](patches/rawmotion-command-count.patch) | 7a37db7 |  | The changelog says to propose it with rawmotion-4byte-ids. Decide whether to combine them |
| 16 | [vendor-item-no-desc](patches/vendor-item-no-desc.patch) | 070f219 |  |  |
| 17 | [vendor-amount-sign](patches/vendor-amount-sign.patch) | 070f219 | vendor-item-no-desc (same lines) |  |
| 18 | [skill-shield](patches/skill-shield.patch) | 6fe1e00 |  |  |
| 19 | [fellowship-quit-id](patches/fellowship-quit-id.patch) | 27618d8 |  |  |
| 20 | [fellowship-update-id](patches/fellowship-update-id.patch) | 5a29ed5 |  |  |
| 21 | [trade-close-tradeclosed](patches/trade-close-tradeclosed.patch) | df5732a, 6ef6058 |  | Also adds text to `Cancelled` |
| 22 | [trade-close-unknown1](patches/trade-close-unknown1.patch) | c76609e, 6ef6058 |  |  |
| 23 | [channel-sender-name](patches/channel-sender-name.patch) | a98535c |  |  |
| 24 | [wstring-text](patches/wstring-text.patch) | ae01d97 | string32l-password (same lines) | No changelog entry of its own. The evidence is in the one for string32l-password |
| 25 | [command-values](patches/command-values.patch) | 5bc803c |  |  |
| 26 | [stance-graze-magic](patches/stance-graze-magic.patch) | 4eca1bf |  |  |
| 27 | [stance-thrown-values](patches/stance-thrown-values.patch) | 4eca1bf |  |  |
| 28 | [combat-use-type](patches/combat-use-type.patch) | e3a9dcd |  |  |
| 29 | [book-modify-response](patches/book-modify-response.patch) | ff4d2b1 |  |  |
| 30 | [trade-add-slot](patches/trade-add-slot.patch) | b66aea3 |  |  |
| 31 | [trade-item-lists](patches/trade-item-lists.patch) | d6b2923 |  |  |
| 32 | [trade-stamp-double](patches/trade-stamp-double.patch) | f9132d7 |  |  |
| 33 | [book-action-names](patches/book-action-names.patch) | 38692f5 |  |  |
| 34 | [packed-icon-types](patches/packed-icon-types.patch) | 0476eab |  |  |
| 35 | [combat-notification-sizes](patches/combat-notification-sizes.patch) | 8a4e820 |  |  |
| 36 | [attack-overpower](patches/attack-overpower.patch) | 8519dcb |  |  |
| 37 | [hook-item-types](patches/hook-item-types.patch) | 04d0e8f |  |  |
| 38 | [command-names-10f-117](patches/command-names-10f-117.patch) | 422020d | command-values |  |
| 39 | [command-magic-name](patches/command-magic-name.patch) | 5f6b29e |  |  |
| 40 | [command-telegraph](patches/command-telegraph.patch) | 3bb0a03 | command-values (same lines) |  |
| 41 | [attempt-failed-event](patches/attempt-failed-event.patch) | 6042899 |  |  |
| 42 | [weenie-errors](patches/weenie-errors.patch) | 096a6e0 |  |  |
| 43 | [enchantment-order](patches/enchantment-order.patch) | 2951b83 |  |  |
| 44 | [spell-categories](patches/spell-categories.patch) | ce0c3cf |  |  |
| 45 | [house-restrictions-message](patches/house-restrictions-message.patch) | 9de429e |  |  |
| 46 | [contract-times-double](patches/contract-times-double.patch) | cd9bfc2 |  |  |
| 47 | [contract-stage-uint](patches/contract-stage-uint.patch) | be87730 | contract-times-double (same lines) |  |
| 48 | [update-string-order](patches/update-string-order.patch) | 83420a0 |  |  |
| 49 | [float-updates-double](patches/float-updates-double.patch) | 5b0c09c |  |  |
| 50 | [remove-permission-opcode](patches/remove-permission-opcode.patch) | 3dae7cd |  |  |
