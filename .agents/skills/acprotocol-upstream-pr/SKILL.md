---
name: acprotocol-upstream-pr
description: Turn one change from this fork into a small, self-evident pull request for ACClientLib/ACProtocol. Use when preparing, writing or reviewing an upstream PR for protocol.xml.
---

# Upstream pull requests

The reader is the upstream maintainer. They haven't seen this fork, its changelog or our conversations. After two minutes with the PR, they should be convinced the change is right, or know exactly what's uncertain.

`acprotocol-evidence` says where the sources are. `acprotocol-changelog` has the rules for citations. [queue.md](queue.md) lists the changes in order.

[prs/observer-value.md](prs/observer-value.md) is the model. Bryce edited it and approved how it reads, so match its length, tone and layout.

## Steps

1. **Isolate.** Start from the change's file in `patches/`. Apply it to the latest `upstream/main`. Remove anything only this fork needs: commented-out XML, `(amoeba)` notes, and text about upstream or our generators.
2. **Try to disprove it.** Assume the changelog entry is wrong. Open every link, run every query again, and look for a source that disagrees. Search earlier sessions for doubts that didn't reach the changelog.
3. **Check where each source got its answer.** Sources that copy each other count once. See below.
4. **Pick the lead evidence:** the one fact that would convince a doubter by itself. It goes first.
5. **Write** the title and body from the template. Save it as `prs/<name>.md`.
6. **Review the body, then stop and decide.** Reread the finished body as a maintainer who doubts it, next to the diff, and go through the list at the end. If you aren't convinced that the evidence proves the change, don't open the PR. See below.
7. **Open** the PR if it passed and Bryce has asked for PRs to be opened. Otherwise show Bryce the diff, title and body first.
8. **Record.** Add any new evidence to the changelog entry. Once the PR is open, set **Upstream** in the entry, and link the PR in `queue.md`. Then go on to the next change.

## When the evidence isn't good enough

Do this review for every PR, one at a time, just before opening it. Hold the change back if any of these is true:

- The lead evidence wouldn't convince a doubter by itself.
- A link or query doesn't say what the body claims, or a number couldn't be reproduced.
- It rests only on copies of one source, on our server or bindings, or on a name we made up.
- A source disagrees, and the body can't explain why.

Don't make the body sound surer to get it through, and don't move a real gap to **What I'm not sure about** to excuse it. If only part of the change is proven, propose that part. Otherwise write **Held back** and the reason in the change's row in `queue.md`, with what would settle it, and go on to the next change. One weak PR makes the maintainer doubt the good ones.

## What counts as evidence

Strongest first:

| Evidence | What it can prove | What it can't |
|---|---|---|
| Retail client | What the client reads and sends. Its code is what every server had to match | Names, where the build has no symbols. Whether a server ever sent it |
| Retail captures | Layouts and values that were really sent | That something never happened. Captures are incomplete, and all from January 2017 |
| ACE, GDLE | What works with the retail client | What retail servers did. A field the client ignores can be wrong and still work |
| Our server, bindings and generator | Nothing. They're how we found the problem | |

Say in the PR if the captures don't have the message. Don't let a strong table hide that.

**Known copies.** These don't count as separate sources:

- Chorizite is generated from its own copy of `protocol.xml`.
- `protocol_enums.tsv` in acclient-AI-RE is a copy of `protocol.xml`, as its README says. It isn't the client's own list, though it's next to the client's code.
- aclogview's `MessageQueue` has ACE's comment on the same line, and is a year newer.

## Title

`<Element>: <what changes>`, with the old and new values if they fit. No `fix:` prefixes. The title alone should tell the maintainer what the diff does.

- `GameMessageGroup: change Observer from 0x0008 to 0x000B`
- `Fellowship_UpdateFellow: add the missing ObjectId`

## Body

````markdown
🤖 This PR was written by <harness> using `<model ID>`.

<What's wrong now, in a sentence that ends with a colon.>

<Permalink to the upstream lines, alone on its line>

<What this changes, in a sentence.>

## Why this is right

<The lead evidence, in plain words, with its link. Then what supports it.>

| Source | Says | Link |
|---|---|---|
| Retail client | | |
| Retail captures | | |
| ACE | | |
| GDLE | | |
| Chorizite | <Has the same bug, doesn't have it, or has part of it>: <what its `protocol.xml` has> | |

## What I'm not sure about

<What the evidence doesn't show. "Nothing" is a fine answer if it's true.>

## Effect

<Whether bytes on the wire are read differently, and what changes in generated code.>

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

<The query, in an `sql` block>

<The result, as a table, and how many captures it covers. Say which columns aren't from the captures.>

</details>
````

For the first line, use the harness and model that really wrote the PR, such as Claude Code and `claude-opus-5-6`. Give the model's exact ID, not its display name. Take both from your own session, not from an earlier PR. If you can't find the ID, use the display name. Don't guess.

The Chorizite row says whether its `protocol.xml` has this bug. Say it only there. Check the latest commit of [Chorizite.ACProtocol](https://github.com/Chorizite/Chorizite.ACProtocol). It has its own copy of the file, with some differences, so look at the lines instead of assuming that it matches upstream.

To see what a change does to Chorizite's bindings, make the same change in a scratch clone of it and run [scripts/chorizite-check.sh](scripts/chorizite-check.sh). Always do this if the change removes or renames something, or adds a type. If it stops Chorizite compiling, say so under **Effect**.

Show the code right below the claim it proves, in 10 lines or fewer:

- **`protocol.xml` upstream:** put the permalink alone on its own line, with a blank line above and below. GitHub shows it as a highlighted snippet. Link to a commit in `ACClientLib/ACProtocol`, not our fork, as this only works for the repo that the PR is in.
- **ACE and GDLE:** GitHub leaves these as plain links, so copy the lines into a fenced block with its language (`csharp`, `cpp`), and put the link just before it.
- **Retail client:** only link to it. Never copy its code.

To preview: `gh api markdown -f mode=gfm -f context=ACClientLib/ACProtocol -F text=@body.md`. This sends the text to GitHub, but doesn't post it.

For **How to check this yourself**:

- Keep the setup to that one sentence. The extension's README covers installing it, so don't repeat the steps, or `INSTALL` and `LOAD`.
- Link to ACCPP's home page, not to the archive itself.
- Use `**/*.pcap` in the query. Don't use `**/*.pcap*`: it also matches `.pcapng` files, and the query fails. Bryce's own copy is compressed, so run it here with `**/*.pcap.zst`.
- If the evidence isn't from captures, give the search or command that shows it instead.

Add these when they apply:

- **Layouts:** one short message in hex, split by field, read the old way and the new way. Then the counts for every matching message: how many each layout reads to exactly the last byte.
- **Enum values:** how often each value appears, and what the old name would have said.
- **A source disagrees:** say so in the table and explain it right below.
- **An issue exists:** write `Fixes #N` if this PR finishes it. Otherwise leave it out, unless the issue has evidence that the reader needs.

## Checklist

- [ ] The diff has one idea. The maintainer couldn't sensibly accept half of it
- [ ] The branch starts at the latest `upstream/main`, and only `protocol.xml` changes
- [ ] The first line names the harness and the exact model ID that wrote this PR
- [ ] Chorizite's `protocol.xml` was checked at its latest commit
- [ ] The first paragraph makes sense to someone who has only seen upstream
- [ ] Every link goes to a commit and line, and was opened
- [ ] Every number came from a query run for this PR
- [ ] No decompiled client code, account names, character names or chat
- [ ] Nothing cites this fork's changelog, our server or our bindings as proof
- [ ] You reread the finished body, and the evidence convinces you
- [ ] It can be read in two minutes. Longer material is in `<details>`
