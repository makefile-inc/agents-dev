# Base skills and skills suits for ai agents

This folder contains skills suits for varies of types projects.

- [bash](./makefile/) - skills for validating, verifying, and documentation for `bash` scripts.
- [makefile](./makefile/) - skills for validating, verifying, and documentation for `Makefile`
- [makefile.inc](./makefile/) - skills for generating pr message and README documentation 
  for repositories in [makefile.inc organization](https://github.com/makefile-inc)

## External

[External](./external/) dir contains cloned repos (not as submodule) with auto-sync via
target `agent-dev/external-skills/sync` and via CI schedule workflows.

All repos for sync placed in [repos.yaml](./external/repos.yaml).
These skills can be added in target repo via `.ai-agents.yaml["custom_skills"]` setting.

**Warning!** Directories begin with `aggregator_*` contains awesome repos with links
to another repos with skills and not contains skills itself.

### Specifications and tutorials

Placed in [skills_docs](./external/skills_docs/) directory.

#### Skills spec

Copied from [agentskills.io](https://agentskills.io/specification).

Last updated 2026-12-05 19:30 UTC.

Placed [here](./.external/agents-skills-spec.md)

#### Tutorials from Google Gemini

- [overview](./.external/gemini/overview.md)
  
  Copied from [gemini documentation](https://geminicli.com/docs/cli/skills/)

  Last updated 2026-12-05 19:30 UTC.
- [getting started](./.external/gemini/gs.md)
  Copied from [gemini documentation](https://geminicli.com/docs/cli/tutorials/skills-getting-started/)

  Last updated 2026-12-05 19:30 UTC.
- [creating skills](./.external/gemini/creating.md)
  Copied from [gemini documentation](https://geminicli.com/docs/cli/creating-skills/)

  Last updated 2026-12-05 19:30 UTC.
- [using skills](./.external/gemini/using.md)
  Copied from [gemini documentation](https://geminicli.com/docs/cli/using-agent-skills/)

  Last updated 2026-12-05 19:30 UTC.
- [best practices](./.external/gemini/bs.md)
  Copied from [gemini documentation](https://geminicli.com/docs/cli/skills-best-practices/)

  Last updated 2026-12-05 19:30 UTC.
