# Markdown reading and preview

Two preview plugins are enabled without adding Markdown linters, language
servers, or format-on-save changes. Existing Python, Git review, Lean, and
agent integrations are preserved. Restart Neovim after updating the config.

## Everyday use

Open a `.md` file. Headings, tables, lists, and code blocks render inside
Neovim automatically, using the existing OMH/TokyoNight highlight palette.
The cursor line reveals its source syntax for editing; rendering also backs
off in Insert mode. This changes presentation, not the Markdown text.

| Shortcut / command | Action |
| --- | --- |
| `Space u m` (Normal mode) | Toggle inline Markdown rendering globally in this Neovim session |
| `:RenderMarkdown buf_toggle` | Toggle inline rendering only for the current buffer |
| `Space c p` (Normal mode, Markdown buffer) | Open/stop the live preview in your default browser |
| `:MarkdownPreview` | Start the browser preview explicitly |
| `:MarkdownPreviewStop` | Stop the preview server |

Browser preview is opt-in: it never opens just because you enter a Markdown
file. It uses a dark page, supports tables, highlighted code, KaTeX math and
Mermaid, and updates from the buffer, including unsaved edits. Browser rendering
is useful when a terminal cannot faithfully show the final layout or formulas;
it is not a guarantee of an identical GitHub/Obsidian/site theme.

The HTTP server binds only to `127.0.0.1`, not the LAN. Stop it with the toggle,
`:MarkdownPreviewStop`, or by exiting Neovim. Preview trusted files: raw HTML or
external images/links in Markdown can still reference outside resources.

## Installation and maintenance

- `lua/plugins/markdown.lua` owns both preview integrations and their mappings.
- `render-markdown.nvim` uses the existing Markdown/inline Tree-sitter parsers
  and icon provider; no separate renderer executable is needed.
- `markdown-preview.nvim` uses its upstream standalone Linux binary, installed
  by its build hook. Its runtime does not depend on Hermes' bundled Node or on
  Yarn. For a fresh install, allow that build download to finish.
- To rebuild the browser component: `:Lazy build markdown-preview.nvim`.
- Both plugin revisions are pinned in `lazy-lock.json`; existing pins are kept.

The broader LazyVim Markdown language extra is deliberately not enabled merely
to get previews: it would also add linting/LSP/formatter behavior. You can add
those separately if wanted.

## Verification

Run from the config checkout after syncing the live config:

```sh
nvim -n --headless -i NONE '+luafile tests/markdown.lua'
nvim -n --headless -i NONE '+luafile tests/markdown_preview.lua'
```

The first test checks real heading/table/code decorations, toggling, and source
preservation. The second starts the actual preview server on loopback, checks
its HTML and shortcut, and stops it. It captures the browser-opener callback
rather than opening a desktop tab during automated smoke checks.

For an external browser check, the second test also accepts
`NVIM_MARKDOWN_PREVIEW_RECEIPT` pointing to a scratch JSON file and leaves its
server running with the test URL/buffer information there. Stop that disposable
Neovim after checking the page. A real browser check during setup verified
heading/table/code/math rendering and an unsaved edit arriving via live updates.
HTTP smoke tests keep Neovim's event loop responsive because the server reads
buffer/options through Neovim RPC.
