---
name: skills-suits-maintainer
description: Create, compose, and maintain base agent skill suits and symlinks in `agents-dev`.
---

# Maintaining Base Skill Suits (`agents-dev`)

You are adding or modifying base skill suits under `skills/` and `.agents-bases.yaml` in `agents-dev`.

## Rules for Skill Suits

- Each base suit lives in `skills/<suit-name>/` (must not be named `external` or `skills-docs`, which are forbidden base suit names).
- every suit skill dir **should** have `SKILL_NAME-` prefix, like: `lib-bash-consumer` for `lib-bash` suit.
- Add a `README` inside `skills/<suit-name>/` describing the purpose of the suit — `make ai/ls/suits` prints this file to users.
  Describe (in short) every skill in `README`, like:
  ```
  Skills for develop in repositories organization https://github.com/makefile-inc:
  - makefile-inc-pr-writer - write pull request descriptions for repositories
  - makefile-inc-readme-docs - validate makefile defines functions to run with bash
  ```
- Place individual skills inside `skills/<suit-name>/<skill-name>/SKILL.md`.

## Reusing External Skills via Symlinks

- Do NOT duplicate files from `skills/external/` into a suit directory.
- Create relative symbolic links inside `skills/<suit-name>/` pointing to the target skill directory inside `skills/external/<repo>/...` (e.g., `ln -s ../external/anthropic/skills/pdf pdf`).
- `ai_sync_skills` resolves symlinks safely within `skills/` and dereferences them (`cp -rL`) when copying into a consumer project's `.agents/skills/`.

## Registering & Composing Suits in `.agents-bases.yaml`

- Every public suit MUST be registered in `.agents-bases.yaml`:
  ```yaml
  go-dev:
    dev_container: go-dev
    skills:
      - common-suit
      - go-suit
  ```
- A suit can be composite by listing multiple directories from `skills/` under `skills:`.
- Set `dev_container` to a directory name from `dev-containers/final/` (or leave empty/null if the suit does not require a dev container).

## Verification

- Run `make ai/ls/suits` to verify the suit name and `README.md` description render cleanly.
- Run `make ai/sync/skills` in a test project (or locally with `.ai-agents.yaml`) to verify all skills and symlinks resolve without errors.
