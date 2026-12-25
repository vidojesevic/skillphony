<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo/svg/lockup-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="assets/logo/svg/lockup-light.svg">
    <img src="assets/logo/svg/lockup-light.svg" alt="skillphony: Symphony of skills" width="460">
  </picture>
</h1>

Three Claude Code skills that work one GitHub epic as a team, inside Herdr.

| Skill | Role |
| --- | --- |
| `/orchestrator <epic>` | Plans the epic, starts one worker for each sub-issue, verifies the work, and prints the commit and PR commands for you to run. |
| `/worker <issue>` | Implements one sub-issue test-first and ends with a `STATUS` line. |
| `/hacker <epic>` | Security pass on the finished epic: static tools, then attacks on the hosts you allow. |

You start only the orchestrator. It starts the other two.

Agents never commit, push, or open a PR. You do.

## Requirements

- Claude Code
- Herdr, the terminal multiplexer the agents run in
- `gh`, `jq`, `uuidgen`
- The skills `/caveman`, `/herdr`, `/tdd`, `/code-review`, and `/security-review`
- Optional static tools: `gitleaks`, `semgrep`, `bun audit`

### Install the requirements

1. Install Herdr. Follow the instructions in <https://github.com/herdrdev/herdr>. Then check it:

   ```bash
   herdr --version
   ```

2. Install the command-line tools with your package manager. `uuidgen` is part of `util-linux` on Linux and is built in on macOS.

   ```bash
   brew install gh jq              # macOS
   sudo apt install gh jq uuid-runtime   # Debian, Ubuntu
   sudo pacman -S github-cli jq    # Arch
   ```

   Then log in to GitHub:

   ```bash
   gh auth login
   ```

3. Install the skills. The `skills` CLI puts them in `~/.claude/skills`:

   ```bash
   npx skills add herdrdev/herdr --skill herdr --agent claude-code --global
   npx skills add mattpocock/skills --skill tdd --skill code-review --agent claude-code --global
   npx skills add JuliusBrussee/caveman --skill caveman --agent claude-code --global
   ```

   `/security-review` is built into Claude Code. You do not install it.

   Optional: `/react-performance`. The worker loads it when an issue changes React components or hooks, and continues without it when it is missing.

   ```bash
   npx skills add affaan-m/ECC --skill react-performance --agent claude-code --global
   ```

4. Optional: install the static tools. The orchestrator and the hacker skip each tool that is missing.

   ```bash
   brew install gitleaks semgrep   # macOS
   ```

   `bun audit` comes with [Bun](https://bun.sh).

5. Start Claude Code in a Herdr pane and type `/`. The list must show `caveman`, `herdr`, `tdd`, `code-review`, and `security-review`.

## Install skillphony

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
   | `blocked` | Commands the guard refuses. These are always on the list: `git commit`, `git push`, `gh pr create`, `gh pr merge`, `git reset --hard`, `git clean -f`, and `git branch -D`. |
   | `protected_files` | Globs the guard refuses to read or edit. |
   | `allowed_files` | Globs that are exempt from `protected_files`. |
   | `hacker_targets` | The only hosts the hacker can attack. Empty list: static phase only. |

### What the guard does and does not do

The guard is a second line behind the rules in the skills. It is not a sandbox.

It cuts each command at `;`, `&`, `|`, and `(`, and refuses a part that starts with a blocked command. So it stops `git commit -m x` and `cd app && git push`. It does not stop a form that starts with other text, such as `git -C . commit`, `env git push`, or `bash -c "git commit"`.

This catches the usual mistake: an agent that forgets the rule. It does not hold an agent that looks for a way around it. For that, use the sandbox and the permission rules of Claude Code, and do not give the agents a push credential.

## Lessons

After each issue, the orchestrator writes what went wrong and how to see it next time into `.claude/skillphony-lessons.md`. One lesson is one root cause. The worker reads the file before it starts, and the orchestrator puts the lessons that apply into the brief. Commit the file if your team shares the lessons. Add it to `.gitignore` if not.

## Use

Create an epic issue with sub-issues on GitHub. Then, in a Herdr pane in the repository:

```
/orchestrator <epic-number>
```

The orchestrator first writes a plan, has one sub-agent review it, and posts it on the epic. The flow for each sub-issue: worker builds, orchestrator verifies with the checks and two independent reviewers, you test, you commit and merge. After the last sub-issue, the hacker runs and you open the epic PR.

While you test one issue, the orchestrator can start one worker on the next issue in a git worktree, `../<repo>-issue-<n>`. It does this only when the two issues do not depend on each other and do not change the same files. You then test that issue in the worktree: copy your environment files there and start the app from that directory. After the merge, you remove the worktree with the command the orchestrator prints.

## License

[MIT](LICENSE)
