---
okf_version: "0.2"
---

# Role contracts

Host facts were checked on 2026-11-07: Claude role definitions use Markdown files with YAML
frontmatter in project `.claude/agents/` or user `~/.claude/agents/`
([location and scope](https://code.claude.com/docs/en/sub-agents)); the same source documents
`name`, `description`, and tool-pool controls
([fields](https://code.claude.com/docs/en/sub-agents)). Codex agent configuration uses declared
agent entries and config-file paths ([schema](https://github.com/openai/codex/blob/main/codex-rs/config/src/config_toml.rs)).

These host definitions route work; path and prompt restrictions are advisory rather than enforced
unless an OS sandbox enforces them. They are static definitions and therefore proxy evidence, not
proof of host prose compliance. same-model review is correlated evidence, so important conclusions
need independent verification and deterministic checks.

The bundle installer copies the Claude role definitions to `~/.claude/agents/`, making them
available across that user's projects. It refuses occupied non-identical targets and preserves
unrelated definitions.

The planner and challenger jointly perform one preapproval DAG review before approval. The
challenger is a separate read-only agent for non-trivial plans and emits a pass/fail receipt bound
to the exact plan revision; no review packet is presented while that receipt is missing, stale, or
red. Discovery considers and records credible alternatives with rejected reasons; it never invents
a fixed number of options. The oracle-author owns and freezes protected tests before activation.
The maker owns only `maker_write_paths` in a bounded worktree; the verifier and reviewer are fresh
and read-only; the publisher has no maker authority.

Before activation, record exactly one classification: `standalone_slice` or `parent_objective`.
`parent_objective` requires the approved objective, selected frozen plan, complete approved DAG, and
protected run authority. A requested scope narrowing returns to the user for approval.
