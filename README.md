# skillphony

Three Claude Code skills that work one GitHub epic as a team, inside Herdr.

| Skill | Role |
| --- | --- |
| `/orchestrator <epic>` | Plans the epic, starts one worker for each sub-issue, verifies the work, and prints the commit and PR commands for you to run. |
| `/worker <issue>` | Implements one sub-issue test-first and ends with a `STATUS` line. |
| `/hacker <epic>` | Security pass on the finished epic: static tools, then attacks on the hosts you allow. |

You start only the orchestrator. It starts the other two.

Agents never commit, push, or open a PR. You do.

## Requirements

- Claude Code, run inside Herdr
- `gh`, `jq`, `uuidgen`
- The skills `/caveman`, `/herdr`, `/tdd`, `/code-review`, and `/security-review`
- Optional static tools: `gitleaks`, `semgrep`, `bun audit`

## Install

```bash
git clone https://github.com/vidojesevic/skillphony.git
cd skillphony
ln -s "$PWD/orchestrator" "$PWD/worker" "$PWD/hacker" ~/.claude/skills/
```

## Set up a repository

1. Copy the guard hook into the repository:

   ```bash
   mkdir -p .claude/hooks
   cp ~/.claude/skills/orchestrator/scripts/guard.sh .claude/hooks/
   ```

2. Add the hook to `.claude/settings.json`:

   ```json
   {
     "hooks": {
       "PreToolUse": [
         {
           "matcher": "Bash|Read|Edit|Write|Grep",
           "hooks": [
             { "type": "command", "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/guard.sh" }
           ]
         }
       ]
     }
   }
   ```

3. Create `.claude/skillphony.json`:

   ```json
   {
     "checks": ["pnpm lint", "pnpm exec tsc --noEmit", "pnpm test", "pnpm build"],
     "blocked": ["pnpm db:migrate", "pnpm db:push"],
     "protected_files": [".env", ".env.*"],
     "allowed_files": [".env.example"],
     "hacker_targets": ["http://localhost:3000"]
   }
   ```

   | Key | Meaning |
   | --- | --- |
   | `checks` | Commands the orchestrator runs to verify each issue. |
   | `blocked` | Commands no agent can run. The guard always blocks `git commit`, `git push`, `gh pr create`, `gh pr merge`, `git reset --hard`, `git clean -f`, and `git branch -D`. |
   | `protected_files` | Globs no agent can read or edit. |
   | `allowed_files` | Globs that are exempt from `protected_files`. |
   | `hacker_targets` | The only hosts the hacker can attack. Empty list: static phase only. |

## Use

Create an epic issue with sub-issues on GitHub. Then, in a Herdr pane in the repository:

```
/orchestrator <epic-number>
```

The flow for each sub-issue: worker builds, orchestrator verifies, you test, you commit and merge. After the last sub-issue, the hacker runs and you open the epic PR.
