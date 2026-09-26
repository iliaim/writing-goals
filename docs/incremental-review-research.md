---
okf_version: "0.2"
---

# Incremental code review and change impact

Retrieved 2026-09-26. This note synthesizes current first-party guidance from Google Engineering Practices, Gerrit documentation, and GitHub Docs. The sources describe related practices rather than a single standardized method named “delta review.”

## Synthesis

**Keep each review unit focused and independently understandable.** Google recommends a self-contained change addressing one thing, with related tests and enough description or prior reviewed context for the reviewer to understand it. Small changes are easier to review thoroughly and reason about for impact; line count is only a rough signal, and file spread and conceptual scope matter. Google gives no hard size rule, but says 100 lines is usually reasonable, 1000 lines usually too large, and a 200-line change across 50 files is generally larger in review terms than one file. Google suggests separating substantial refactors from behavior changes, while allowing small local cleanups. For work that cannot land as one unit, split along self-contained file ownership or functional layers, use dependent/stacked changes where needed, and keep the system working after each submitted step. [Google: Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html)

**A delta is the review surface, not the whole impact surface.** Gerrit models one change as a Change-Id with successive patch sets; reviewers can compare a patch with its base or compare the current patch set with an earlier one to focus on what feedback changed. GitHub pull requests similarly collect a branch’s commits, a “Files changed” diff, discussion, and checks, and GitHub documents stacked pull requests as a way to split large work. In both models, an incremental review can target the new delta while retaining the earlier context and decision history. A new patch set or pushed commit changes the review state, so reviewers should reassess the new delta and its consequences. [Gerrit: User Guide](https://gerrit-review.googlesource.com/Documentation/intro-user.html) · [Gerrit: Review UI](https://gerrit-review.googlesource.com/Documentation/user-review-ui.html) · [GitHub: About pull requests](https://docs.github.com/en/pull-requests/get-started/about-pull-requests)

**Change impact analysis must look beyond changed lines.** Google’s reviewer guidance calls for reviewing every assigned human-written line, then inspecting the full file and system context where needed: a few changed lines can affect a larger method or add system-wide complexity. Assess design, intended behavior and edge cases, tests, maintainability, and whether qualified reviewers cover specialized risks such as privacy, security, concurrency, accessibility, and internationalization. A reviewer assigned only files or aspects should say what was reviewed and what remains for others. This makes review scope explicit without treating a diff boundary as an impact boundary. [Google: What to look for in a code review](https://google.github.io/eng-practices/review/reviewer/looking-for.html)

**Route review by ownership, and manage out-of-scope findings deliberately.** GitHub’s `CODEOWNERS` maps changed paths to responsible reviewers; GitHub can request those owners automatically, and branch protection can require an owner approval. The applicable file is the one on the PR’s base branch, and the last matching pattern takes precedence. Ownership routes expertise; it does not itself prove that dependencies or behavioral consequences outside those paths were assessed. For feedback outside the PR’s intended scope, GitHub recommends opening a linked issue instead of expanding the PR. For substantial updates, request review again; if the repository enables stale-review dismissal, a code-modifying push can invalidate prior approval and require approval again. [GitHub: About code owners](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners) · [GitHub: Resolving reviews](https://docs.github.com/en/pull-requests/concepts/resolving-reviews) · [GitHub: About protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches) · [GitHub: Reviewing proposed changes](https://docs.github.com/en/pull-requests/how-tos/review-pull-requests/reviewing-proposed-changes-in-a-pull-request)

**Keep review strict about consequential quality, relaxed about optional polish.** Google’s standard favors approving a change once it improves overall code health, without requiring perfection; low-importance polish or educational comments should be marked non-blocking. The aim is to prevent real regressions and accumulated complexity while allowing focused improvements to progress. [Google: The Standard of Code Review](https://google.github.io/eng-practices/review/reviewer/standard.html)

## Practical review loop derived from the sources

1. State the change’s single intended outcome, boundaries, relevant prior changes, and affected behavior; split independent work and keep dependent steps buildable.
2. Review the complete assigned delta. Compare with the prior reviewed version when iterating, but inspect surrounding code and system relationships to find indirect effects.
3. Trace impact through relevant callers, interfaces, data/configuration, tests, and specialized risk areas; use path ownership to bring in the right expertise and checks to validate behavior.
4. Record which files or aspects each reviewer covered. Separate blocking correctness, safety, and maintainability issues from optional cleanup; track unrelated findings separately.
5. Re-review meaningful new commits/patch sets and rerun applicable checks before approval/merge.

This loop is a synthesis, not a verbatim process mandated by any one source. In particular, the sources do not prescribe a universal algorithm for computing change impact; that remains repository- and system-specific.

## Primary sources

- Google Engineering Practices, [Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html) (retrieved 2026-09-26).
- Google Engineering Practices, [What to look for in a code review](https://google.github.io/eng-practices/review/reviewer/looking-for.html) (retrieved 2026-09-26).
- Google Engineering Practices, [The Standard of Code Review](https://google.github.io/eng-practices/review/reviewer/standard.html) (retrieved 2026-09-26).
- Gerrit Documentation, [User Guide](https://gerrit-review.googlesource.com/Documentation/intro-user.html) (retrieved 2026-09-26).
- Gerrit Documentation, [Review UI Overview](https://gerrit-review.googlesource.com/Documentation/user-review-ui.html) (retrieved 2026-09-26).
- GitHub Docs, [About pull requests](https://docs.github.com/en/pull-requests/get-started/about-pull-requests) (retrieved 2026-09-26).
- GitHub Docs, [About code owners](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners) (retrieved 2026-09-26).
- GitHub Docs, [About protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches) (retrieved 2026-09-26).
- GitHub Docs, [Reviewing proposed changes in a pull request](https://docs.github.com/en/pull-requests/how-tos/review-pull-requests/reviewing-proposed-changes-in-a-pull-request) (retrieved 2026-09-26).
- GitHub Docs, [Resolving reviews](https://docs.github.com/en/pull-requests/concepts/resolving-reviews) (retrieved 2026-09-26).
