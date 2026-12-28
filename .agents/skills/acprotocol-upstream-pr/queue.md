# Queue

The difference between `overrides` and upstream's `main` (`3b3b70e`), split into 50 changes, in the order of our commits. On 2026-12-27, 48 of them were submitted in 43 pull requests, and 2 were held back. Each patch is against upstream.

**Check that they fit together:** merging all 43 branches (`fix/<name>`) into upstream's `main` gives our `protocol.xml`, apart from the two held-back changes, comments, some descriptions, and the different fix in vendor-amount-sign. The only conflict is between contract-times-double and contract-stage-uint, which change neighboring lines.

When one is merged or closed, update its row here and **Upstream** in `CHANGELOG.md`.

| # | Change | Commits | Status | Pull request | Notes |
|---|---|---|---|---|---|
| 1 | [observer-value](patches/observer-value.patch) | f02f873, 61568ac | Submitted | [#5](https://github.com/ACClientLib/ACProtocol/pull/5), [text](prs/observer-value.md) |  |
| 2 | [emote-duplicate](patches/emote-duplicate.patch) | f02f873 | Submitted | [#7](https://github.com/ACClientLib/ACProtocol/pull/7), [text](prs/emote-duplicate.md) |  |
| 3 | [portal-duplicate](patches/portal-duplicate.patch) | f02f873, 10162cb | Submitted | [#6](https://github.com/ACClientLib/ACProtocol/pull/6), [text](prs/portal-duplicate.md) |  |
| 4 | [enchantmentmask-remove](patches/enchantmentmask-remove.patch) | f02f873 | Submitted | [#8](https://github.com/ACClientLib/ACProtocol/pull/8), [text](prs/enchantmentmask-remove.md) |  |
| 5 | [interpreted-spelling](patches/interpreted-spelling.patch) | e5b0cef | Submitted | [#9](https://github.com/ACClientLib/ACProtocol/pull/9), [text](prs/interpreted-spelling.md) |  |
| 6 | [interpreted-command-type](patches/interpreted-command-type.patch) | f890264 | Submitted | [#12](https://github.com/ACClientLib/ACProtocol/pull/12), [text](prs/interpreted-command-type.md) |  |
| 7 | [stance-invalid](patches/stance-invalid.patch) | e8a7d4a | Submitted | [#13](https://github.com/ACClientLib/ACProtocol/pull/13), [text](prs/stance-invalid.md) |  |
| 8 | [fragment-group](patches/fragment-group.patch) | 948ea62 | Submitted | [#10](https://github.com/ACClientLib/ACProtocol/pull/10), [text](prs/fragment-group.md) |  |
| 9 | control-text | 20a26f3 | Submitted | [#15](https://github.com/ACClientLib/ACProtocol/pull/15), in admin-f7c2 | |
| 10 | [admin-f7c2](patches/admin-f7c2.patch) | 20a26f3 | Submitted | [#15](https://github.com/ACClientLib/ACProtocol/pull/15), [text](prs/admin-f7c2.md) | Includes control-text |
| 11 | string32l-password | 9cca1ee, ae01d97 | Submitted | [#11](https://github.com/ACClientLib/ACProtocol/pull/11), in string32l-login | |
| | [string32l-login](patches/string32l-login.patch) | 9cca1ee, ae01d97, 7cf214c | Submitted | [#11](https://github.com/ACClientLib/ACProtocol/pull/11), [text](prs/string32l-login.md) | Combines string32l-password, string32l-ticket and wstring-text |
| 12 | string32l-ticket | 7cf214c | Submitted | [#11](https://github.com/ACClientLib/ACProtocol/pull/11), in string32l-login | |
| 13 | [title-table-version](patches/title-table-version.patch) | a729da9 | Submitted | [#16](https://github.com/ACClientLib/ACProtocol/pull/16), [text](prs/title-table-version.md) |  |
| 14 | [rawmotion-4byte-ids](patches/rawmotion-4byte-ids.patch) | cb76555 | Submitted | [#17](https://github.com/ACClientLib/ACProtocol/pull/17), [text](prs/rawmotion-4byte-ids.md) |  |
| 15 | [rawmotion-command-count](patches/rawmotion-command-count.patch) | 7a37db7 | Submitted | [#18](https://github.com/ACClientLib/ACProtocol/pull/18), [text](prs/rawmotion-command-count.md) |  |
| 16 | [vendor-item-no-desc](patches/vendor-item-no-desc.patch) | 070f219 | **Held back** | | Upstream already reads nothing for a value without a case, as `LoginRequestHeader` does for auth type 1, so nothing is wrong. Ask the maintainer whether they want empty cases |
| 17 | [vendor-amount-sign](patches/vendor-amount-sign.patch) | 070f219 | Submitted | [#14](https://github.com/ACClientLib/ACProtocol/pull/14), [text](prs/vendor-amount-sign.md) | Upstream gets a better fix than ours: `PackedAmount` is an `int`, as an unsigned shift can't give -1 in C# |
| 18 | [skill-shield](patches/skill-shield.patch) | 6fe1e00 | Submitted | [#33](https://github.com/ACClientLib/ACProtocol/pull/33), [text](prs/skill-shield.md) |  |
| 19 | [fellowship-quit-id](patches/fellowship-quit-id.patch) | 27618d8 | Submitted | [#34](https://github.com/ACClientLib/ACProtocol/pull/34), [text](prs/fellowship-quit-id.md) |  |
| 20 | [fellowship-update-id](patches/fellowship-update-id.patch) | 5a29ed5 | Submitted | [#35](https://github.com/ACClientLib/ACProtocol/pull/35), [text](prs/fellowship-update-id.md) |  |
| 21 | [trade-close-tradeclosed](patches/trade-close-tradeclosed.patch) | df5732a, 6ef6058 | Submitted | [#46](https://github.com/ACClientLib/ACProtocol/pull/46), [text](prs/trade-close-tradeclosed.md) |  |
| 22 | [trade-close-unknown1](patches/trade-close-unknown1.patch) | c76609e, 6ef6058 | **Held back** | | No capture has it, ACE and GDLE disagree about what it means, and the client never tests the reason. A retail capture with it, or a server's source, would settle it |
| 23 | [channel-sender-name](patches/channel-sender-name.patch) | a98535c | Submitted | [#47](https://github.com/ACClientLib/ACProtocol/pull/47), [text](prs/channel-sender-name.md) |  |
| 24 | wstring-text | ae01d97 | Submitted | [#11](https://github.com/ACClientLib/ACProtocol/pull/11), in string32l-login | |
| 25 | [command-values](patches/command-values.patch) | 5bc803c | Submitted | [#39](https://github.com/ACClientLib/ACProtocol/pull/39), [text](prs/command-values.md) | Includes command-names-10f-117, command-magic-name and command-telegraph |
| 26 | [stance-graze-magic](patches/stance-graze-magic.patch) | 4eca1bf | Submitted | [#40](https://github.com/ACClientLib/ACProtocol/pull/40), [text](prs/stance-graze-magic.md) |  |
| 27 | [stance-thrown-values](patches/stance-thrown-values.patch) | 4eca1bf | Submitted | [#41](https://github.com/ACClientLib/ACProtocol/pull/41), [text](prs/stance-thrown-values.md) |  |
| 28 | [combat-use-type](patches/combat-use-type.patch) | e3a9dcd | Submitted | [#42](https://github.com/ACClientLib/ACProtocol/pull/42), [text](prs/combat-use-type.md) |  |
| 29 | [book-modify-response](patches/book-modify-response.patch) | ff4d2b1 | Submitted | [#43](https://github.com/ACClientLib/ACProtocol/pull/43), [text](prs/book-modify-response.md) |  |
| 30 | [trade-add-slot](patches/trade-add-slot.patch) | b66aea3 | Submitted | [#44](https://github.com/ACClientLib/ACProtocol/pull/44), [text](prs/trade-add-slot.md) |  |
| 31 | [trade-item-lists](patches/trade-item-lists.patch) | d6b2923 | Submitted | [#45](https://github.com/ACClientLib/ACProtocol/pull/45), [text](prs/trade-item-lists.md) |  |
| 32 | [trade-stamp-double](patches/trade-stamp-double.patch) | f9132d7 | Submitted | [#38](https://github.com/ACClientLib/ACProtocol/pull/38), [text](prs/trade-stamp-double.md) |  |
| 33 | [book-action-names](patches/book-action-names.patch) | 38692f5 | Submitted | [#37](https://github.com/ACClientLib/ACProtocol/pull/37), [text](prs/book-action-names.md) |  |
| 34 | [packed-icon-types](patches/packed-icon-types.patch) | 0476eab | Submitted | [#36](https://github.com/ACClientLib/ACProtocol/pull/36), [text](prs/packed-icon-types.md) |  |
| 35 | [combat-notification-sizes](patches/combat-notification-sizes.patch) | 8a4e820 | Submitted | [#31](https://github.com/ACClientLib/ACProtocol/pull/31), [text](prs/combat-notification-sizes.md) |  |
| 36 | [attack-overpower](patches/attack-overpower.patch) | 8519dcb | Submitted | [#32](https://github.com/ACClientLib/ACProtocol/pull/32), [text](prs/attack-overpower.md) |  |
| 37 | [hook-item-types](patches/hook-item-types.patch) | 04d0e8f | Submitted | [#29](https://github.com/ACClientLib/ACProtocol/pull/29), [text](prs/hook-item-types.md) |  |
| 38 | command-names-10f-117 | 422020d | Submitted | [#39](https://github.com/ACClientLib/ACProtocol/pull/39), in command-values | |
| 39 | command-magic-name | 5f6b29e | Submitted | [#39](https://github.com/ACClientLib/ACProtocol/pull/39), in command-values | |
| 40 | command-telegraph | 3bb0a03 | Submitted | [#39](https://github.com/ACClientLib/ACProtocol/pull/39), in command-values | |
| 41 | [attempt-failed-event](patches/attempt-failed-event.patch) | 6042899 | Submitted | [#25](https://github.com/ACClientLib/ACProtocol/pull/25), [text](prs/attempt-failed-event.md) |  |
| 42 | [weenie-errors](patches/weenie-errors.patch) | 096a6e0 | Submitted | [#24](https://github.com/ACClientLib/ACProtocol/pull/24), [text](prs/weenie-errors.md) |  |
| 43 | [enchantment-order](patches/enchantment-order.patch) | 2951b83 | Submitted | [#19](https://github.com/ACClientLib/ACProtocol/pull/19), [text](prs/enchantment-order.md) |  |
| 44 | [spell-categories](patches/spell-categories.patch) | ce0c3cf | Submitted | [#23](https://github.com/ACClientLib/ACProtocol/pull/23), [text](prs/spell-categories.md) | The four names are ours. The values are from the client |
| | [spell-category-cooldown](patches/spell-category-cooldown.patch) | ce0c3cf | Submitted | [#22](https://github.com/ACClientLib/ACProtocol/pull/22), [text](prs/spell-category-cooldown.md) | Split from spell-categories, so that the names there can't hold it up |
| 45 | [house-restrictions-message](patches/house-restrictions-message.patch) | 9de429e | Submitted | [#26](https://github.com/ACClientLib/ACProtocol/pull/26), [text](prs/house-restrictions-message.md) | ACE sends it as an event. Says so, and offers to keep both |
| 46 | [contract-times-double](patches/contract-times-double.patch) | cd9bfc2 | Submitted | [#20](https://github.com/ACClientLib/ACProtocol/pull/20), [text](prs/contract-times-double.md) |  |
| 47 | [contract-stage-uint](patches/contract-stage-uint.patch) | be87730 | Submitted | [#21](https://github.com/ACClientLib/ACProtocol/pull/21), [text](prs/contract-stage-uint.md) | Conflicts with contract-times-double (same lines). Rebase whichever is merged second |
| 48 | [update-string-order](patches/update-string-order.patch) | 83420a0 | Submitted | [#27](https://github.com/ACClientLib/ACProtocol/pull/27), [text](prs/update-string-order.md) | The client reads the other order, so it ignored what retail servers sent. Explained there |
| 49 | [float-updates-double](patches/float-updates-double.patch) | 5b0c09c | Submitted | [#30](https://github.com/ACClientLib/ACProtocol/pull/30), [text](prs/float-updates-double.md) |  |
| 50 | [remove-permission-opcode](patches/remove-permission-opcode.patch) | 3dae7cd | Submitted | [#28](https://github.com/ACClientLib/ACProtocol/pull/28), [text](prs/remove-permission-opcode.md) |  |
| 51 | [hashtable-bucket-index](patches/hashtable-bucket-index.patch) | 14a1712 | Submitted | [#48](https://github.com/ACClientLib/ACProtocol/pull/48), [text](prs/hashtable-bucket-index.md) | Added after the split into 50 |
