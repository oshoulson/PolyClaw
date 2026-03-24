---
description: REQUIRED for all PRs and commits. PR title format, Jira ticket requirements, and workflow.
globs: ["**"]
alwaysApply: true
tags: [workflow, pr, jira, ci]
---

# PR and Jira Workflow

**This rule MUST be followed for ALL pull requests and commits in this repository.**

> **Scope and Jira ticket** are only enforced by CI when the PR modifies files under `agents/<pod>/<account>/<project_id>/` paths. PRs that only touch repo-level or pod-level files (e.g. `.cursor/`, `.github/`, `agents/plg/.cursor/`) do not require a scope or ticket.

## PR Title Format (Required)

PR titles must follow conventional commits format:

```
<type>[(<scope>)]: <description>
```

- **Valid types:** `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `chore`, `ci`, `build`, `revert`
- **Scope:** Required only when `agents/<pod>/<account>/<project_id>/` paths are modified. Must match the changed project_id(s).
- **Multiple projects:** `feat(PROJECT-ABC,PROJECT-XYZ): description`

**Examples (project changes — scope required):**
- `feat(PROJECT-76E1N43H): add new booking flow`
- `fix(PROJECT-EOO29MVM): resolve date parsing issue`
- `chore(PROJECT-76E1N43H,PROJECT-EOO29MVM): update dependencies`

**Examples (repo/pod-level changes — no scope needed):**
- `docs: update cursor rules index`
- `chore: remove deprecated .cursorrules`

## PR Description Template (Required)

Every PR MUST use this format:

```markdown
## Summary

<Brief description of changes>

## Test Strategy

- [ ] Unit tests
- [ ] QA
- [ ] Other (add description below)

## Ticket

https://poly-ai.atlassian.net/browse/<PROJECT_KEY>-<NUMBER>
```

**The `## Ticket` section with the full Jira URL is REQUIRED for validation to pass when modifying agent project directories.**

## Jira Ticket Workflow

1. **Ask the user if they have an existing ticket** before creating a new one
2. **If no ticket provided, create one** before making the PR:
   - Look for a project-specific Jira key in `.cursor/rules/` (e.g., `jira-git-workflow.mdc`)
   - Create as a **Task** issue type
   - Link the PR in the ticket description
3. **Always include the full Jira URL** in the PR body's `## Ticket` section

## Common Jira Projects

| Project Path | Jira Project Key |
|-------------|------------------|
| `agents/plg/SAMPLE_PROJECT_ACCOUNT/PROJECT-76E1N43H/` | `AKT20` |
| `agents/plg/SAMPLE_PROJECT_ACCOUNT/PROJECT-EOO29MVM/` | `AKT20` |

For other projects, check for a `jira-git-workflow.mdc` rule in the project's `.cursor/rules/` directory.

## Validation

The repository has automated PR validation (`.github/workflows/validate-pr.yml`) that will fail if:
- PR title doesn't follow conventional commit format
- Scope doesn't match changed project directories (only checked when `agents/<pod>/<account>/<project_id>/` paths are modified)
- Ticket section is missing or invalid (only checked when project directories are modified)
