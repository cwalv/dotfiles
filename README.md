# dotfiles

Shell (zsh + [prezto](https://github.com/sorin-ionescu/prezto)) and git config
shared across my Linux and macOS machines. Mac-only setup (apps, macOS
settings) lives in the `macosprofile` repoweave project, not here.

## Install

This repo is a repoweave member, so it's normally cloned by `rwv clone` to
`<weave>/github/cwalv/dotfiles`. A plain `git clone --recurse-submodules` works too.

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
| `zsh/prezto` (submodule) | `~/.config/zsh/.zprezto` |
| `git/config` | `~/.config/git/config` |
| `profiles/<p>/gitconfig` | `~/.config/git/profile.gitconfig` |
| `profiles/<p>/zshrc` | `~/.config/zsh/profile.zsh` |

## How the zsh files work

Each file sources prezto's stock version from `prezto/runcoms/` first, then
adds my changes. Prezto itself is unmodified, so updating it is just moving the
submodule:

```sh
git -C zsh/prezto pull origin master && git submodule update --init --recursive
git commit -am "Update prezto"
```

Load order: `zshenv` (every shell) -> `zprofile` (login) -> `zshrc`
(interactive) -> `zlogin`. History stays in `~/.config/zsh/.zsh_history`
(not in the repo).

## Profiles

A machine picks one profile (`personal` or `work`) for everything that differs
by *role* rather than by OS. OS differences are handled inside the files
(e.g. Homebrew is set up only where it's installed).

- `profiles/personal/gitconfig`: personal git identity.
- `profiles/work/gitconfig`: work-specific settings that are fine to publish.

To add a profile, create `profiles/<name>/` with a `gitconfig` and/or `zshrc`.

**Untracked, per-machine extras:** `~/.config/git/local.gitconfig` and
`~/.config/zsh/local.zsh` are loaded last if they exist. This repo is public,
so work-internal details (work identity, proxy, certificate paths) go there on
the work machine, not in `profiles/work/`.

## Moving a machine from the old layout

The old layout was a bare repo (`~/.dotfiles.git`, `dfgit` alias) with a fork
of prezto. Don't `dfgit pull` on an old machine: the new layout would delete
its config files. Instead, on each machine:

1. **Rescue local edits.** `dfgit status` and
   `git -C ~/.config/zsh/.zprezto status`. Fold anything worth keeping into
   this repo first.
2. **Note machine-specific git settings.** `dfgit diff` / `cat ~/.gitconfig`.
   Anything that isn't in `git/config` or the profile goes into
   `~/.config/git/local.gitconfig` (after step 3).
3. **Get this repo** (`rwv clone` the project, or `git clone --recurse-submodules`)
   and run `./link.sh --profile <personal|work>`. The old files are moved
   to `~/.dotfiles-backup/`.
4. **Check** in a new terminal: prompt theme, `git config user.email`,
   `echo $ZDOTDIR`. Keep the old terminal open until it works.
5. **Remove the old repo:** `rm -rf ~/.dotfiles.git`. The old prezto
   checkout is in the backup folder; delete that once you're happy.

The last commit of the old layout is tagged `legacy-bare-repo`.
