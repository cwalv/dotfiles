# dotfiles

Shell (zsh + [prezto](https://github.com/sorin-ionescu/prezto)) and git config
shared across my Linux and macOS machines.

This repo is a member of the private repoweave project
[`cwalv/project-machineprofile`](https://github.com/cwalv/project-machineprofile),
along with upstream prezto (role `dependency`) and the Mac-only setup (apps,
macOS settings). That project's `bootstrap.sh` runs `link.sh` for you.

## Install

Cloned by `rwv clone github/cwalv/project-machineprofile` into
`<weave>/github/cwalv/dotfiles`, next to `<weave>/github/sorin-ionescu/prezto`.
`link.sh` expects prezto there (override with `PREZTO_DIR=...`).

```sh
./link.sh                    # profile: personal (the default)
./link.sh --profile work     # or pick a profile; it's remembered
./link.sh --dry-run          # preview
```

`link.sh` symlinks files from this repo into `$HOME`. Anything already in the
way is moved to `~/.dotfiles-backup/<timestamp>/`, never deleted. Re-running
is safe. The links point at *this checkout*, so edits here are live; run
`link.sh` from the checkout you want to be live (the primary weave, not a workweave).

| Repo file | Linked to |
|---|---|
| `zsh/zshenv-home` | `~/.zshenv` (only sets `ZDOTDIR=~/.config/zsh`) |
| `zsh/{zshenv,zprofile,zshrc,zpreztorc,zlogin,zlogout}` | `~/.config/zsh/.<name>` |
| `<weave>/github/sorin-ionescu/prezto` | `~/.config/zsh/.zprezto` |
| `git/config` | `~/.config/git/config` |
| `profiles/<p>/gitconfig` | `~/.config/git/profile.gitconfig` |
| `profiles/<p>/zshrc` | `~/.config/zsh/profile.zsh` |

## How the zsh files work

Each file sources prezto's stock version from `prezto/runcoms/` first, then
adds my changes. Prezto itself is unmodified, and `rwv.lock` in
project-machineprofile pins its commit. To update it (from the weave):

```sh
rwv update --remote        # advances every member to its branch tip and re-pins
rwv lock --commit          # if needed; then rwv push
```

Load order: `zshenv` (every shell) -> `zprofile` (login) -> `zshrc`
(interactive) -> `zlogin`. History stays in `~/.config/zsh/.zsh_history`
(not in the repo).

## Profiles

A machine picks one profile (`personal` or `work`) for everything that differs
by *role* rather than by OS. OS differences are handled inside the files
(e.g. Homebrew is set up only where it's installed).

- `profiles/personal/gitconfig`: personal git identity.
- `profiles/personal/zshrc`: personal shell aliases (e.g. `claude-yolo`).
- `profiles/work/gitconfig`: work-specific settings that are fine to publish.

To add a profile, create `profiles/<name>/` with a `gitconfig` and/or `zshrc`.

**Untracked, per-machine extras:** `~/.config/git/local.gitconfig` and
`~/.config/zsh/local.zsh` are loaded last if they exist.
`~/.config/zsh/functions/` (if present) goes on `fpath` before prezto loads,
for generated completions, e.g. `rwv completions zsh > ~/.config/zsh/functions/_rwv`. This repo is public,
so work-internal details (work identity, proxy, certificate paths) go there on
the work machine, not in `profiles/work/`.

## Moving a machine from the old layout

The old layout was a bare repo (`~/.dotfiles.git`, `dfgit` alias) with a fork
of prezto. Don't `dfgit pull` on an old machine: the new layout would delete
its config files. Instead, on each machine:

1. **Rescue local edits, including commits that never left the machine.**
   `dfgit status`, `dfgit log origin/main..`, and in `~/.config/zsh/.zprezto`:
   `git status` and `git diff upstream-or-origin..HEAD -- runcoms/`. Each
   machine's prezto fork may carry its own commits (chost's had cargo, Go,
   direnv, bun and `unalias gc`). Compare its `runcoms/*` against stock prezto
   and fold anything missing into `zsh/` (shared, guarded by existence checks)
   or `local.zsh` (interactive-only, per machine). Push or archive the old
   commits somewhere before step 5 if they exist nowhere else.
2. **Note machine-specific git settings.** `dfgit diff` / `cat ~/.gitconfig`.
   Anything that isn't in `git/config` or the profile goes into
   `~/.config/git/local.gitconfig` (after step 3).
3. **Get this repo:** `rwv clone github/cwalv/project-machineprofile` in the
   weave, then run `./link.sh --profile <personal|work>`. The old files are moved
   to `~/.dotfiles-backup/`.
4. **Check** in a new terminal: prompt theme, `git config user.email`,
   `echo $ZDOTDIR`. Keep the old terminal open until it works.
5. **Remove the old repo:** `rm -rf ~/.dotfiles.git`. The old prezto
   checkout is in the backup folder; delete that once you're happy.

The last commit of the old layout is tagged `legacy-bare-repo`.
