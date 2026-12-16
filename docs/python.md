# Python-first Neovim workflow

The configuration enables LazyVim's Python, Neotest, and DAP extras and adds
Python-specific overrides in `lua/plugins/python.lua`. Existing Lean support,
agent panes, and the OMH-matched theme are retained.

## What provides what

- **Pyright:** completion, hover/signatures, definitions/references, renaming,
  and type analysis focused on open files. The default type-checking mode is `basic`, not
  strict; use `pyrightconfig.json` or `[tool.pyright]` for project-specific rules.
- **Native Ruff language server:** lint diagnostics and code actions. Ruff hover
  is disabled in favor of Pyright; Python is removed from nvim-lint to avoid
  running Ruff twice.
- **Conform + Ruff:** import organization followed by formatting, including on
  save while LazyVim autoformat is enabled. This replaces the old Black/isort
  chain. Project `pyproject.toml`, `ruff.toml`, and `.ruff.toml` settings are
  respected. It does not automatically apply all lint fixes or unsafe fixes.
- **venv-selector:** a Snacks picker for project, uv, Poetry, Conda, and other
  Python environments, with project-aware caching. The selected environment
  feeds the LSP, new Neovim terminals, pytest, and the debugger. The statusline
  displays `py:<environment-name>` in Python buffers.
  `lua/config/python_env.lua` also synchronizes cached environments with
  Pyright on attach/buffer entry through `:LspPyrightSetPythonPath`, covering
  cache restoration that happens before language servers attach without
  forcing concurrent language-server restarts.
- **Neotest + neotest-python:** pytest discovery, nearest/file/suite execution,
  result summaries/output, and debugging tests. The interpreter is resolved
  when running a test, rather than permanently cached by our adapter.
- **nvim-dap-python + debugpy + DAP UI:** breakpoints, stepping, variable
  inspection, expression evaluation, and pytest method/class debugging. The
  adapter uses Mason's isolated debugpy installation; the debugged program
  uses your selected project interpreter instead of hardcoded `python3`.
- **Tree-sitter:** Python parsing and text objects, plus Python-related RST and
  Ninja support provided by the official language extra.

## First use in a project

1. Restart Neovim after this configuration change.
2. Create/sync the project's environment using its existing tooling. For a uv
   project, use `uv sync`; for Poetry, use `poetry install`. Do not replace a
   project's dependency manager or Python version just for the editor.
3. Open a Python file and press **Space c v** (`:VenvSelect`). Select the
   environment containing that project's dependencies. Environment activation
   does not change your system Python or an existing external terminal.
4. Install pytest into the **project environment** if the project uses pytest
   and does not already declare it. Use its normal development dependencies,
   for example `uv add --dev pytest` in a uv-managed project. Neovim does not
   install application/test dependencies into your projects automatically.
5. Save a file or use **Space c f** to format and organize its imports. Use
   **Space c a** for Ruff's available lint/import code actions.
6. Run a nearby test before running the whole suite. Test fixtures can connect
   to external services; the editor does not make an arbitrary suite safe.

If a project deliberately requires Black/isort rather than Ruff's formatter,
add an explicit project-local formatter override instead of running conflicting
formatters in sequence. Project Ruff rules determine lint behavior.

## Quieter diagnostics for dynamic libraries

Pyright stays in `basic` mode, but `reportAttributeAccessIssue` is disabled by
default. This removes the often noisy **Cannot access attribute ...** reports
when working with dynamically exposed APIs such as pandas and h3. Assignment
type errors, undefined names, syntax diagnostics, completion/navigation, and
Ruff linting remain enabled. Diagnostics are reported for open Python files
instead of the entire workspace.

The tradeoff is deliberate: this also suppresses genuine attribute typos; it
does not make an invalid library API call valid. To restore attribute checking,
change `diagnosticSeverityOverrides.reportAttributeAccessIssue` in
`lua/plugins/python.lua` to `"warning"` or `"error"`, or remove that override.
Project-specific Pyright configuration can still influence diagnostics.

The focused regression check executes a dynamically supplied method at runtime,
then verifies that Pyright no longer flags its attribute while retaining an
assignment-type error and undefined-name diagnostics from both Pyright and Ruff:

```sh
nvim -n --headless -i NONE '+luafile tests/python_diagnostics.lua'
```

## Shortcuts

Press keys in sequence. Capital letters require Shift.

| Shortcut | Action |
| --- | --- |
| `Space c v` | Select Python environment |
| `Space c f` | Format current buffer / visual selection |
| `Space c a` | LSP code actions, including Ruff actions |
| `Space c r` | Rename symbol |
| `g d` | Go to definition |
| `g r` | References |
| `K` | Hover information |
| `Space u f` | Toggle autoformat globally |
| `Space u F` | Toggle autoformat for the current buffer |
| `Space t r` | Run nearest test |
| `Space t t` | Run tests in this file |
| `Space t T` | Run tests under the current working directory |
| `Space t l` | Repeat last test run |
| `Space t s` | Toggle test summary |
| `Space t o` | Open test output |
| `Space t d` | Debug nearest test |
| `Space d b` | Toggle breakpoint |
| `Space d B` | Conditional breakpoint |
| `Space d c` | Start/continue debugging |
| `Space d O` | Step over |
| `Space d i` | Step into |
| `Space d o` | Step out |
| `Space d u` | Toggle debugger UI |
| `Space d e` | Evaluate expression / visual selection |
| `Space d t` | Terminate debugging |
| `Space d P t` | Debug Python test method with pytest |
| `Space d P c` | Debug Python test class with pytest |

Tests and debug sessions run only when requested. There is no automatic test
watch mode enabled by this configuration.

## Installed editor dependencies

Pyright, Ruff, and debugpy are managed by Mason (`:Mason`). `fd` is needed for
venv-selector's default searches; it was installed as `~/.local/bin/fd` from the
upstream release with its published SHA-256 verified. This directory must be on
Neovim's PATH. No system Python packages or application dependencies were
changed; pytest was installed only in a scratch environment for verification.

The live plugin lockfile's newer revisions were imported into the repository
before the Python additions. New plugin entries are pinned in `lazy-lock.json`;
this work did not run a global plugin update or downgrade existing plugins.

## Troubleshooting

- **Imports unresolved:** check `:VenvSelect` and the statusline, then check
  `:LspInfo`. Confirm the selected interpreter can import the dependency. Select
  the environment again after changing project dependencies.
- **No tests / pytest missing:** confirm this is a pytest project, pytest is
  installed in the selected environment, test filenames match pytest's naming,
  and the current directory/project configuration is correct.
- **Formatter unavailable:** check `:ConformInfo` and `:Mason` for Ruff. If a
  repository disables autoformat locally, use `Space c f` explicitly.
- **Debugger won't start:** check Mason's debugpy adapter, select the project
  environment, and verify any required runtime dependencies are installed.
- **Environment picker empty:** check `fd --version` from Neovim's terminal and
  the plugin's documented search locations. `:VenvSelect` can discover hidden
  `.venv` directories; no global installation of project libraries is needed.

## Verification

Configuration-only check, from the repository after syncing the live config:

```sh
nvim -n --headless -i NONE '+luafile tests/python.lua'
```

`tests/python_integration.lua` uses a disposable project specified through
`NVIM_PYTHON_TEST_ROOT`. It expects a `.venv/bin/python` with pytest and these
fixture files (not a production application): `pyproject.toml`, `app.py` exposing
`add(left, right)`, `test_app.py` with two passing tests, and `debug_target.py`
with `value = 41`, `value += 1`, then `print(value)`. The test writes only a
scratch `format_target.py` and otherwise edits test buffers in memory.

It exercises actual Pyright/Ruff clients, environment activation, completion,
Ruff formatting and format-on-save, pytest through Neotest, and a real debugpy
breakpoint/evaluation. This is not a claim that arbitrary application tests or
external services were checked.

```sh
NVIM_PYTHON_TEST_ROOT=/absolute/path/to/the/scratch/fixture \
  nvim -n --headless -i NONE '+set columns=200 lines=60' \
  '+luafile tests/python_integration.lua'
```

The headless harness explicitly initializes LazyVim's real `VeryLazy` handlers
because a headless editor has no `UIEnter` event. This enables its normal
save-formatting hooks in the test. Repeated launches exercise cached activation.
