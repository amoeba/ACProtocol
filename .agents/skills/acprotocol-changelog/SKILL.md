---
name: acprotocol-changelog
description: Record changes to protocol.xml in this fork's CHANGELOG.md, with evidence that convinces an upstream reviewer. Use when changing protocol.xml, reviewing or committing a change to it, updating a changelog entry, or preparing a change for upstream (ACClientLib/ACProtocol).
---

# ACProtocol changelog

`CHANGELOG.md` tracks how this fork differs from upstream, so each change can be proposed there later. Write each entry for a reviewer who doubts the change and hasn't seen the conversation or the PR.

If the `acprotocol-evidence` skill is available, load it too. It says where the sources and captures are on this machine.

## When to write an entry

- **Every change to `protocol.xml` gets an entry**, in the same PR. Changes to anything else don't.
- **One change per entry.** If upstream could accept one part and reject another, they're separate entries, even if one commit made both.
- **Gather the evidence before making the change.** It often shows that a different change is right.

## Format

Entries are newest first, dated by when the change was made. Copy this:

````markdown
## YYYY-MM-DD: What changed, in a few words

- **Upstream:** Not submitted
- **Change:** [`abc1234`](commit link), [#N](PR link)
- **Before:** [`protocol.xml` L10-L12](upstream link to the lines this replaces)

What was wrong, what it is now, and what that affects. Two to four sentences.

| Source | What it does | Citation |
|---|---|---|
| ACE | | |
| GDLE | | |
| Chorizite | | |
| Pcaps | | Below |

The numbers from the captures, and an example in hex if it helps.

**Not proven:** anything the evidence doesn't show.

<details>
<summary>Query</summary>

```sql
```

</details>
````

Leave out **Not proven** if there's nothing to put there. If names change, add **Breaking for generated code:** with the old and new names.

**Upstream** is one of:

| Status | Meaning |
|---|---|
| `Not submitted` | The evidence is complete, so it can be proposed |
| `Not ready` | Say what's missing or wrong |
| `Submitted` | Link the upstream PR |
| `Merged` | Link the upstream PR and give the date |
| `Replaced` | Link the later entry that replaces it |

## Evidence

Evidence is a fact and a citation that the reader can check. Comments, issues and memory are only leads.

**Every claim about source code needs a link to the lines, or a snippet if there's no link.** That includes claims about `protocol.xml`. The retail client has its own rule below.

- **Link to a commit and line**, not a branch. Open the lines and check that they say what you claim. If you use a different commit from the one under **Sources**, say so in the entry.
- **If you can't find a public link,** quote the few lines that prove the claim in a code block. Say which project, version, file and function they're from. This doesn't apply to the retail client.
- **Never quote decompiled code of the retail client.** Say in your own words what it does, and link to the commit, file and lines in [acclient-AI-RE](https://github.com/Mag-nus/acclient-AI-RE), with the function's name. Say which build it is: September 2013, or 2015, the last one. Prefer 2015, which players had when the captures were made. Only use the client as extra support. Some entries from before this rule still have quotes. The maintainer decided to leave those as they are for now.
- **If a source doesn't have something,** link to where it would be, such as the list of opcodes it's missing from. If there's no such place, give the search command you ran.

- **Fill in all four rows.** If a row can't apply, such as pcaps for a spelling fix, say why.
- **Start a row with `**Disagrees:**`** if the source contradicts the change. Then explain why the change is still right, or mark the entry `Not ready` and ask the user.
- **Chorizite is weak support.** Its code is generated from its own copy of `protocol.xml`.

For pcaps:

- **Test the old and new layouts on every matching message.** Show that the new one uses exactly all the bytes, and count how many fit the old one. A few examples don't prove a layout.
- **For enum values,** count how many messages have a value the old enum lacks.
- **Use retail captures.** An emulator's capture only shows what that emulator does.
- **Say which captures you used** if they aren't the ones under **Sources**.
- **Include the exact query you ran.** Run it again from the finished entry, and check the numbers match.
- **Explain any exceptions,** such as a few messages that also fit the old layout.
- **Never publish** account names, character names, chat, passwords or tickets. Print counts instead.

## Updating entries

- If you find better evidence, or a mistake in the evidence, edit the entry.
- If a later change replaces or fixes an earlier one, add a new entry, link the two, and set the earlier one to `Replaced` if it no longer stands on its own.
- When the upstream status changes, update **Upstream**.

## Proposing a change upstream

Only do this when the user asks.

1. Check the entry is `Not submitted`, not `Not ready`, and that upstream hasn't already fixed it.
2. Branch from upstream's `main`, not `overrides`, and make only that entry's change. Leave out `CHANGELOG.md`, the skills, and commented-out XML.
3. Use the entry's text, table and query as the PR description. Replace links to this file, since upstream doesn't have it.
4. Show the user the diff and description before opening the PR.
5. Set **Upstream** to `Submitted` with a link.
