# 💤 LazyVim

A Python-first Neovim configuration built on [LazyVim](https://github.com/LazyVim/LazyVim),
with Lean, Go, C/C++, assembly, Git review, Markdown previews, and agent terminals.

## Configuration layout

- `init.lua`: bootstrap and clipboard integration.
- `lua/config/`: LazyVim setup, shortcuts, theme, and shared workflow helpers.
- `lua/plugins/`: active plugin and language overrides only.
- `colors/omh.lua` and `DESIGN.md`: colorscheme entrypoint and palette reference.
- `docs/`: detailed [Python](docs/python.md), [Git](docs/git.md), and
  [Markdown](docs/markdown.md) guides.
- `tests/`: executable editor/configuration regressions, not disposable examples.
- `lazyvim.json`: enabled LazyVim extras; `lazy-lock.json`: pinned plugin revisions.

Coq/Rocq integration is intentionally not configured. LazyVim's default options
and autocmds still load without empty user `options.lua` / `autocmds.lua` files;
add those optional files only when custom behavior is needed. Starter example
specs and unused neodev/neoconf configuration are omitted.

Check startup with `nvim -n --headless -i NONE '+luafile tests/startup.lua'`.
Workflow-specific checks and prerequisites are documented in the guides below.

## Theme

The default `omh` colorscheme matches the current OMH **Aurora** launch look
and **Sky** syntax palette: deep teal `#072E2C`, mint accents `#50D7C3`, and
distinct pink keywords, green strings, orange numbers, and readable gray comments.
Editor surfaces, menus, diffs, diagnostics, statusline, and terminal ANSI colors
use the same palette. No OMH settings, terminal fonts, or layouts are changed.

It reuses the already-installed TokyoNight highlight engine, with no new plugin
or runtime OMH dependency. Palette and role mappings live in
`lua/config/omh_theme.lua`; `colors/omh.lua` exposes `:colorscheme omh`, and
`lua/plugins/colorscheme.lua` selects it at startup. `DESIGN.md` records sources
and tokens. This is a snapshot of the current look, not automatic tracking of
future OMH theme changes. A truecolor-capable terminal is required for fidelity.

Restart Neovim to apply it, or run `:colorscheme omh` once the config is reloaded.
Use `:colorscheme tokyonight-moon` for a temporary comparison with the old theme;
the next restart returns to `omh`.

Theme checks: `nvim --headless -i NONE '+luafile tests/theme.lua'`.

## Markdown preview

Open a `.md` file to render headings, tables, lists, and code blocks inside
Neovim automatically. `Space u m` toggles inline rendering; `Space c p` in a
Markdown buffer opens/stops a live browser preview with math support. Browser
preview stays on localhost and starts only when requested. No new Markdown
lint warnings, language servers, or formatter changes are introduced.

Restart Neovim after updating the config. See [the Markdown guide](docs/markdown.md)
for commands, installation/rebuild notes, safety boundaries, and smoke checks.

## Git review

Diffview provides a changed-file panel and labelled side-by-side diffs in a
dedicated tab, with the existing OMH colors. Open a file in the repository:

| Shortcut (Normal mode) | Action |
| --- | --- |
| `Space g d` | Review working-tree changes, including staged/untracked files |
| `Space g D` | Pick a base branch; review its merge-base against current HEAD |
| `Space g C` | Pick and review one commit, without checking it out |
| `Space g H` | Browse repository history with diffs |
| `Space g F` | Browse the current file's history with diffs |
| `Space g Q` or `q` inside Diffview | Close review and return to editing |

Use Tab / Shift-Tab for files, `]c` / `[c` for hunks, `Space e` for the file
panel, and `g?` for review help. LazyGit (`Space g g`), Gitsigns, and existing
status/log shortcuts remain available. No remote named `origin` is required;
opening a review does not check out a revision or stage/discard files.
See [the Git review guide](docs/git.md) for branch semantics, staging cautions,
explicit revision commands, and verification.

## Python

Python uses LazyVim's language, test, and debugger extras, with Pyright for type
analysis/navigation and native Ruff for linting, import sorting, and formatting.
The environment picker, pytest runner, and debugpy integration share the
selected project interpreter; the statusline shows the active environment.

Start with `Space c v` to select an environment, `Space c f` to format,
`Space t r` to run a nearby test, and `Space d b` / `Space d c` for breakpoints
and debugging. See [the Python workflow guide](docs/python.md) for all shortcuts,
project dependency setup, formatter changes, and verification details.

## Lean 4

[lean.nvim](https://github.com/Julian/lean.nvim) loads automatically when opening
or creating a `.lean` file. It provides the Lean language server, completion,
diagnostics, syntax highlighting, an interactive proof-goal infoview, and Unicode
abbreviations. Configuration lives in `lua/plugins/lean.lua`; plugin revisions
are pinned in `lazy-lock.json`.

### Requirements and usage

- Currently tested with Neovim 0.13.0; earlier verified with 0.12.7.
- Install Lean 4 through [elan](https://github.com/leanprover/elan), with `lean`
  and `lake` available on Neovim's `PATH` (normally via `~/.elan/bin`). Both are
  already installed on this machine; tested with Lean 4.35.0.
- Open a `.lean` file in your Lean project. Its `lean-toolchain` selects the Lean
  version; Lake projects use `lake serve` automatically. No separate Mason Lean
  server is needed.
- For projects using Mathlib or other dependencies, follow the project's setup
  instructions and build its dependencies with Lake before editing.

The infoview opens automatically and follows the cursor through your proof.
With the default local leader (`\`), these normal-mode keys are buffer-local:

| Key | Action |
| --- | --- |
| `\i` | Toggle the infoview |
| `\<Tab>` | Jump to the infoview |
| `\x` | Pin the current goal |
| `\c` | Clear pinned goals |
| `\r` | Restart the current Lean file |
| `K` | Interactive hover information |
| `gd` | Go to definition (LazyVim LSP mapping) |

In insert mode, type `\alpha` followed by a space to insert `α`; similarly,
`\forall` inserts `∀` and `\to` inserts `→`. `:LeanGoal` displays the goal at
the cursor, and `:checkhealth lean` checks the Lean editor setup.

## Hermes / OMH

Hermes runs in a toggleable right-hand terminal pane, using the existing
`omh-tui` profile and its OMH tools, skills, memory, and provider configuration.
The integration reuses LazyVim's Snacks terminal; no extra plugin or API key is
needed. The `omh` executable must be on Neovim's `PATH`.

| Shortcut | Action |
| --- | --- |
| `<Space>ah` (Normal mode) | Open/hide Hermes; also available as `:Hermes` |
| `<Space>af` (Normal mode) | Paste the current file's absolute path into Hermes |
| `<Space>as` (Visual mode) | Paste selected buffer text with its file path and line numbers |

Each project gets its own running terminal session, launched with
`omh --profile omh-tui --new` in LazyVim's detected project root. Hiding the pane
keeps that session alive; reopening it does not start another agent. Closing
Neovim ends the terminal process; use OMH's `/resume` to reopen stored sessions.

Context shortcuts open the pane if necessary and wait up to 60 seconds for the
input prompt. They append to your draft using bracketed paste: **nothing is
submitted automatically**. Add your question, review the context, and press
Enter when ready. File context sends only the path and warns about unsaved
changes; selection context uses the actual buffer text, including unsaved edits.
Unnamed buffers must be saved before using these shortcuts.

Inside the pane, type normally to talk to Hermes. Press `Ctrl-\`, then `Ctrl-n`
to return to Neovim's Terminal-Normal mode; use `<Space>ah` to hide the pane or
`Ctrl-w h` to move back to your code. Press `i` to resume terminal input.
Save buffers before asking Hermes to read them; use `:checktime` if you need to
reload files edited externally. This is terminal chat, not inline completion or
automatic access to all unsaved Neovim buffers.

Configuration is in `lua/config/hermes.lua`, with shortcuts in
`lua/config/keymaps.lua`. If you change OMH's prompt symbol, set
`vim.g.hermes_prompt` in `lua/config/options.lua` to the new symbol (default `❯`).

To run the smoke test from this repository after syncing the live config:

```sh
nvim --headless -i NONE '+set columns=200 lines=60' '+luafile tests/hermes.lua'
```

The test starts real OMH terminal processes and checks draft context transport
without submitting a model request.

## Codex CLI

Codex has its own project-local terminal pane, separate from Hermes. It uses
your installed `codex` executable and existing Codex login/configuration, with
no extra Neovim plugin. Launch uses `codex --no-alt-screen` to preserve terminal
scrollback; it does not override the model, sandbox, or approval settings.

| Shortcut | Action |
| --- | --- |
| `<Space>ac` (Normal mode) | Open/hide Codex; also available as `:Codex` |
| `<Space>aF` (Normal mode, capital `F`) | Paste the current file's absolute path into Codex |
| `<Space>aS` (Visual mode, capital `S`) | Paste selected buffer text with its file path and line numbers |

The existing Hermes shortcuts are unchanged. These integrations share terminal
lifecycle and context transport in `lua/config/agent_terminal.lua`; their CLI
configuration is in `lua/config/codex.lua` and `lua/config/hermes.lua`.
Hiding a pane keeps its process alive, and each project/agent pair has its own
session. After restarting Neovim, use `codex resume` from a shell to reopen a
previous Codex session.

As with Hermes, context is appended to the draft using bracketed paste and is
**never submitted automatically**. Review it and press Enter yourself. Use
`Ctrl-\`, then `Ctrl-n` for Neovim navigation, and `i` to resume terminal input.
File paths refer to disk contents; visual selections include unsaved edits.

Complete any Codex login or folder-trust prompt yourself before sending context.
Only this nvim repository was approved during setup, with your permission; other
folders keep their existing trust state. The integration waits for Codex's
initialized composer and does not approve security prompts. If startup takes
longer than 60 seconds, finish the prompt and retry the context shortcut.

If Codex's input prompt symbol changes, set `vim.g.codex_prompt` in
`lua/config/options.lua` to the new symbol (default `›`).

Run the real-terminal smoke test from this repository after syncing the config:

```sh
nvim --headless -i NONE '+set columns=200 lines=60' '+luafile tests/codex.lua'
```

Like the Hermes test, it starts the CLI and checks draft transport without
submitting a model request. It requires the repository to have been trusted in
Codex already.

## Antigravity CLI (agy)

Antigravity uses the same project-local, toggleable terminal and draft-context
workflow. It launches plain `agy` in the project root, using your installed CLI
and existing login, agent, model, and permission settings. No additional Neovim
plugin or permission-bypass flag is used.

| Shortcut | Action |
| --- | --- |
| `<Space>ag` (Normal mode) | Open/hide Antigravity; also available as `:Agy` |
| `<Space>ap` (Normal mode) | Paste the current file's absolute path |
| `<Space>av` (Visual mode) | Paste selected buffer text with its path and line numbers |

All three agents share `lua/config/agent_terminal.lua`, but have separate
terminals and project sessions. Antigravity's adapter is `lua/config/agy.lua`.
Existing Hermes/Codex shortcuts and the OMH-matched editor theme are unchanged.
Hiding the pane preserves the process; restarting Neovim ends it. The CLI's
`agy --continue` or `agy --conversation ID` can reopen saved conversations from
a shell.

Context is appended as bracketed-paste draft text, separated from any existing
draft by a newline. **Nothing is submitted automatically.** Review the text and
press Enter yourself. Use `Ctrl-\`, then `Ctrl-n` for Neovim navigation, and `i`
to resume terminal input. File context refers to the disk copy and warns about
unsaved changes; visual context contains the actual buffer text.

Complete any Antigravity login or project-trust prompt manually. Only this nvim
repository was trusted during setup, with your permission. The adapter waits
for the framed composer and does not approve trust prompts. If your CLI uses a
different input marker, set `vim.g.agy_prompt` in `lua/config/options.lua`
(default `>`). Startup context times out after 60 seconds; finish any pending
prompt and retry the shortcut.

During setup, Antigravity's eligibility check returned HTTP 403. The editor
pane and draft handling were verified, not successful model requests. If that
error remains, the CLI suggested `/logout` followed by `/login`; perform that
in Antigravity yourself. The integration does not change account credentials
or resolve server-side eligibility.

Smoke test (requires an installed CLI and an already-trusted repository):

```sh
nvim --headless -i NONE '+set columns=200 lines=60' '+luafile tests/agy.lua'
```

This opens the real CLI and verifies context pasting, line/character selections,
and session reuse without submitting a model request. Passing it does not
establish backend eligibility.
