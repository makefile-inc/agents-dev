---
name: external-skills-maintainer
description: Register, synchronize, and verify external skill repositories in `skills/external/` in `agents-dev`.
---

# Maintaining External Skill Repositories (`agents-dev`)

You are adding, updating, or removing external AI skill repositories under `skills/external/` in `agents-dev`.

## Architecture Rules

- External repositories are NOT stored as git submodules to avoid heavy `.git` metadata and nested submodule friction for end users.
- Repository metadata is declared in `skills/external/repos.yaml`.
- Sync state (`commit`, `commit_date`, `sync_date` in UTC) is auto-generated in `skills/external/.repos.stat.yaml`. Never edit `.repos.stat.yaml` manually.

## Adding or Removing an External Repository

- Edit `skills/external/repos.yaml` and add an entry under a directory-safe key (no `/` or `..`):
  ```yaml
  repo_key:
    kind: skills
    url: https://github.com
    descriptions: |
      Short description of skills provided by this repository.
  ```
- Use `url: internal` for internal non-cloned entries (such as `skills_docs`) so sync skips cloning them.
- To remove an external repository, delete its key from `skills/external/repos.yaml` — the next sync automatically deletes its directory under `skills/external/` and removes its key from `.repos.stat.yaml`.

## Sync & Verification

- Run `make agent-dev/external-skills/sync` to check remote `HEAD` hashes (`git ls-remote`), clone changed repositories (`--depth 1`), strip `.git`, update `skills/external/.repos.stat.yaml` in UTC, and clean up `.tmp-ai-sync`.
- Run `make ai/ls/external` to verify that repository metadata, `custom_skills` path hints, commit hashes, and UTC timestamps display properly.

# `.agents-bases.yaml` Composition Rules

- **Flat skill directory list (no nested suit references):** Entries inside `skills:` of a suit in `.agents-bases.yaml` must reference actual directory names under `skills/` (for example, `makefile`, `makefile.inc`, `go`, `security`).
- `ai/sync/skills` does **not** recursively expand other suit keys from `.agents-bases.yaml`. When creating a composite suit, explicitly list every required `skills/<dir>` entry in its `skills:` array.
