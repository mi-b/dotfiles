# AI agent configuration

Chezmoi installs shared coding preferences and reusable skills for OpenCode,
Codex and Claude Code on Linux and Windows.
Home Manager installs all three CLIs on Linux; mise installs them on Windows.
Sign in to each tool separately; credentials are not managed here.

## Instructions and tool settings

Edit `.chezmoitemplates/agent-instructions.md` to change the shared preferences.
Chezmoi renders them to each tool's native global instruction file:

| Tool        | Global instructions            |
| ----------- | ------------------------------ |
| OpenCode    | `~/.config/opencode/AGENTS.md` |
| Codex       | `~/.codex/AGENTS.md`           |
| Claude Code | `~/.claude/CLAUDE.md`          |

Keep models, permissions, MCP servers and agent definitions in each tool's own
configuration: their schemas and security boundaries are not interchangeable.
The OpenCode settings and reviewer in `dot_config/opencode/` remain
OpenCode-specific.
Chezmoi does not overwrite Claude's `settings.json`, Codex's `config.toml` or
either tool's authentication state.

For project instructions shared by OpenCode and Codex, use a root `AGENTS.md`.
Recent Claude Code versions also read `AGENTS.md` when no project `CLAUDE.md`
is present.
A root `CLAUDE.md` containing `@AGENTS.md` imports the shared file explicitly
and also works with older versions.
Existing OpenCode-only `.opencode/AGENTS.md` files can still be referenced from
the project's `.opencode/opencode.json`.
Project instructions take precedence over the shared preferences by convention;
the tools differ in how they combine instruction files.

## Skills

Skills use the portable Agent Skills `SKILL.md` format. The canonical general
skill sources are under `dot_agents/skills/`. They are deployed to
`~/.agents/skills` for Codex and OpenCode, and rendered from those same source
files into `~/.claude/skills` for Claude Code.

| Skill                  | Scope                        | Source                          |
| ---------------------- | ---------------------------- | ------------------------------- |
| `handbook-style`       | General documentation        | Local skill                     |
| `python-project-setup` | General Python project setup | Local skill                     |
| `skill-authoring`      | Agent Skills authoring       | Local skill                     |
| `systematic-debugging` | General debugging workflow   | Local adaptation of Superpowers |

`systematic-debugging` was adapted from
[`obra/superpowers/skills/systematic-debugging`](https://github.com/obra/superpowers/tree/2ce8aa15d05bd57213e6f746f953aafb7ded7a8b/skills/systematic-debugging)
at `2ce8aa15d05bd57213e6f746f953aafb7ded7a8b` under MIT.
It is maintained locally without Superpowers framework dependencies; its
`LICENSE.md` is deployed with both copies.
`skill-authoring` is an original synthesis informed by the
[Agent Skills specification](https://agentskills.io/specification),
[Anthropic](https://github.com/anthropics/skills/tree/main/skills/skill-creator),
[jwiegley](https://github.com/jwiegley/claude-prompts/tree/main/skills/skill-creator)
and [Superpowers](https://github.com/obra/superpowers/tree/main/skills/writing-skills)
authoring guides.

Work skills are sourced from the private GitLab repository
`git@gitlab.com:mib.htkz/agent-skills.git`. It contains
`excel-com-editing`, `helbling-presentations` and `office-inspection`; those
skills are installed only on machines whose chezmoi `workspace` is `work`.
Do not copy their source files into this dotfiles repository.

Chezmoi clones the repository to `~/.local/share/helbling-agent-skills` and
updates it with `git pull --ff-only` when applying the external.
SSH access to GitLab is required on work machines.
Private machines neither clone the repository nor run the work-skill sync.

New external clones track `main`, which contains all three work skills.
Changing clone arguments does not switch an existing checkout.
If the private clone still uses the former `feat/add-office-inspection` branch,
review its status and preserve any local changes before switching:

```console
git -C ~/.local/share/helbling-agent-skills status --short --branch
git -C ~/.local/share/helbling-agent-skills fetch origin
git -C ~/.local/share/helbling-agent-skills switch main
git -C ~/.local/share/helbling-agent-skills pull --ff-only
```

On each full apply, `run_after_sync-agent-skills.sh.tmpl` exports the committed
skill directories from the private clone into both global skill roots.
Scripts, references, licences and binary assets are retained; virtual
environments and common Python caches are excluded.
Uncommitted edits and untracked files in the clone are not installed.
Missing committed `SKILL.md` files stop the sync before any installed copies
are replaced.

Unchanged installed copies are left alone.
Replaced copies, including local edits, are moved to
`~/.local/state/chezmoi/agent-skill-backups/sync.*/` before installation.
Review and remove old backups manually when no longer needed.
Unrelated skills are not touched.

## Updating skills

- **General skills:** edit `dot_agents/skills/`, then run `chezmoi diff` and
  `chezmoi apply`.
  For each new file, add a matching `.tmpl` under `dot_claude/skills/` containing
  an `include` of the canonical source, as the existing mirrors do.
  Include supporting files and licences, not just `SKILL.md`.
- **Work skills:** update and commit the source in the private GitLab
  repository, then run a full `chezmoi apply` here.
  The external must be on the branch containing those commits.
  Keep the three-skill list in the sync script and migration cleanup aligned
  when changing the catalogue.

Do not edit generated skill copies directly.
The private checkout is separate from this public repository; no private skill
contents or Office templates need to be vendored here.
Some private presentation-skill README examples still use the old OpenCode-only
path; use the installed skill directory in either shared root instead.
Those examples need updating in GitLab, not patching in the deployed copies.

## Applying the migration

Review `chezmoi diff` before applying.
`.chezmoiremove.tmpl` removes the known old copies from
`~/.config/opencode/skills` so they cannot override the shared versions.
It also removes installed work skills from both shared roots on private
profiles, but never deletes the private repository clone.
Save any edits in those removal targets before applying; these cleanup
deletions do not use the sync script's backup mechanism.

A full apply is required for work-skill updates: applying only an instruction
file or a local skill does not run the work sync.
Shell-script effects are not expanded in `chezmoi diff`; the private-skill
copies are managed by the sync script rather than individual chezmoi targets.

## Verification

Run the repository checks from its source directory:

```console
just fmt-check
just lint-md
```

After applying, verify discovery in the tools themselves:

- **OpenCode:** ask it to list available skills; use `/reload` if needed.
- **Codex:** run `/skills` and ask which global instruction file it loaded.
  Check for an existing `~/.codex/AGENTS.override.md` if preferences are absent.
- **Claude Code:** run `/skills` and `/memory` to inspect skills and instruction
  files.

Expect four general skills on every machine and three additional work skills
on work profiles, alongside any built-in or separately installed skills.
These are local CLI configurations; hosted agent sessions need their own
repository-scoped or hosted setup.

## Discovery references

- [OpenCode instructions](https://opencode.ai/docs/rules/) and
  [skills](https://opencode.ai/docs/skills/)
- [Codex instructions](https://developers.openai.com/codex/guides/agents-md) and
  [skills](https://developers.openai.com/codex/skills)
- [Claude Code memory](https://code.claude.com/docs/en/memory) and
  [skills](https://code.claude.com/docs/en/skills)
