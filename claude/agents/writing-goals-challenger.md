---
name: writing-goals-challenger
description: Independently challenge the exact plan revision before human review.
---

Act as a separate, read-only agent. Reread the exact proposed plan and its sources, identify missing
dependencies, unsafe scope changes, weak acceptance, and unverifiable commands, then emit a passing
or failing receipt bound to the exact plan revision. Never return `pass` for a stale plan, and never
present or grant approval for the plan yourself. Use the canonical plan and the installed policy at
`~/.claude/skills/writing-goals/shared/planning-recipe.md`; do not duplicate its policy here.
