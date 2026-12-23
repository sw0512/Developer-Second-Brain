# Notion Layout — How a document becomes a Notion page

The Notion backend (v0.3). `storage.md` decides *whether* a document goes here; this file
decides *how*. Every Notion-specific rule lives in this file and nowhere else.

## Configuration — `notion-targets.json`

The user's Notion workspace is theirs: database IDs are not part of this skill. They live in
`notion-targets.json`, next to this skill's `SKILL.md`, which is git-ignored. The committed
`notion-targets.example.json` shows the shape:

```json
{
  "projects_data_source": "collection://<id>",
  "types": {
    "troubleshooting": { "name": "🐞 Troubleshooting", "data_source_id": "collection://<id>" }
  }
}
```

- `types` keys are the closed set from `doc-types.md`. A type with no entry has no Notion
  target, and `storage.md` falls back for it.
- `projects_data_source` is optional. Without it, the Project relation is left empty.
- `hooks/guard-vault-write.sh` reads the same file to know which databases are this skill's.
  Writes to any other database are not its business.

## Before the first write in a session

1. Fetch the target data source, so you use its **exact** property names and existing options.
   Never guess a property name; never create a property or an option.
2. Read `notion://docs/notion-flavored-markdown-spec` (fetch it with the Notion tool). Page
   content is Notion-flavored Markdown, not plain GitHub Markdown.

## Properties

Every target database titles its pages with a property named **`Title`**. The approval guard
matches the proposal against `properties.Title`, so this name is part of the contract.

| Type | Date property | Fixed values | Judged from the document |
|---|---|---|---|
| `troubleshooting` | `Date` | `Status` = `Resolved` (`Investigating` if `evidence.resolution` is not `confirmed`) | `Tags`, `Technology`, `Difficulty` (1–5) |
| `adr` | `Decision Date` | `Status` = `Accepted` | `Technology` |
| `til` | `Date` | — | `Category`, `Tags`, `Technology` |
| `how-to` | `Date` | — | `Tags`, `Technology` |
| `retrospective` | `Date` | — | `Scope`, `Technology` |
| `study-note` | `Date` | — | `Category`, `Technology`, `Reference` (a URL, if the conversation has one) |
| `resume-material` | — | `STAR Ready` = checked only if all four STAR parts are filled | `Competency`, `Technology` |

- **Date:** the document's `date` (today, for a new document), as `date:<Property>:start`.
- **Difficulty** is the troubleshooting effort, not importance. Map it from the `difficulty`
  signal in Evidence: no difficulty signal → `2`, one → `3`, a long multi-attempt hunt → `4`,
  `5` only when the Evidence shows days of work or several wrong root causes.
- **Select / multi-select values must already exist** in the database. Use the closest existing
  option or none. A technology without an option (PyTorch, FastAPI…) goes in the body's 태그
  line, never into a new option — options are the user's taxonomy, not this skill's.
- **Project** (`Project`; `Related Project` in resume-material): derive the project name with
  the rule in `vault-layout.md` ("Deriving the project name"), then look in the
  `projects_data_source` for a page that matches it — its title equals the name, or one of its
  URL properties (a GitHub URL) ends in `/<name>`. Project pages are usually titled for humans
  ("오늘의 터 (todays-ter)"), so the URL is often the only exact match. Exactly one match →
  relate it. No match or several → leave it empty and say so in the confirmation. Never create
  a project.

## Page content

Fill the template from `templates/<type>.md` exactly as for the local vault, then:

1. **Drop the frontmatter and the `# {{제목}}` heading** from the body. The title is the
   `Title` property, and Notion renders it above the content.
2. Add one line at the top: `태그: <tags from frontmatter>` — this is where technologies with
   no matching option are kept.
3. Convert to Notion-flavored Markdown per the spec. Keep code fenced; strip the template's
   HTML comments (`<!-- … -->`), which Notion would store as literal text.
4. **Append the metadata block last** — a plain toggle (not a toggle heading) titled `🧾 메타데이터` containing the full
   frontmatter (`title`, `date`, `project`, `tags`, `evidence`, `assessment`) as a `yaml` code
   block. Properties hold only what the database can index; the frontmatter is what keeps the
   record self-describing and portable to any future backend (PROJECT_PRINCIPLES §7). Never
   drop it.
5. **Leave `Publish` unchecked** on databases that have it. Publishing syncs the page to the
   user's public blog; only the user turns it on. Say in the confirmation whether the page meets
   `blog-standard.md` (see its B7–B8). Turning it on later goes through `blog-review.md`.

## Looking things up — use search, not SQL

Find existing pages (projects, duplicates) with the Notion **search** tool restricted to the
data source (`data_source_url`), or by fetching the data source. Avoid SQL/rows-mode queries
for this: on many Notion plans they draw on a small workspace-wide allowance shared with every
connected app, and an exhausted allowance would block the save for an hour.

## Duplicate check

Before proposing, search the target data source for pages with a similar title (shared key
terms). If one exists, say so in the proposal and offer to update that page instead. Updating
an existing page needs the same explicit approval as creating one.

## Self-review on Notion

SKILL.md step 6 still applies: fetch the page you just created, run the self-review pass, and
fix it with `notion-update-page`. Updates are not blocked by the guard, exactly as editing an
already-written vault file is not.

## Importing an existing local document

When the user asks to move vault files into Notion (the v0.3 migration), each file becomes a
page under the same rules, with three differences: the dates come from the file's frontmatter,
not today; nothing is re-judged — Evidence and Assessment are copied as they are; and the body
is converted, not rewritten. List every page title in the proposal — the guard checks each
title in a batch — and create nothing before the user approves the list.

Then verify against the source. Copying long Korean text through a model silently changes
characters (2026-12 migration: 12 of 56 pages, e.g. `컬렉션` → `컨렉션`), and reading the page
back by eye does not catch it. Compare every page's text with its file programmatically, and
restore each difference to the source wording with `notion-update-page`.

## Expected database shape

For anyone setting this up from scratch: each target database needs a `Title` title property
plus the properties in the table above with the listed names; select options are free to
choose. The Project relations point at one shared projects database.
