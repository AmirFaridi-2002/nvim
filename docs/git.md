# Git review workflow

Restart Neovim after updating the config. Diffview is installed and pinned in
`lazy-lock.json`; it opens a dedicated tab with a changed-file panel and two
revision-labelled diff panes, using the existing OMH colors.

## Start a review

All shortcuts below are **Normal mode**, with Space as leader. Case matters.

| Shortcut | Action |
| --- | --- |
| `Space g d` | Review working-tree changes, with separate staged/unstaged sections and untracked files |
| `Space g D` | Pick a **base branch** and review what the current branch introduces since their merge-base |
| `Space g C` | Pick a commit and review exactly that commit, without checking it out |
| `Space g H` | Browse repository commit history with side-by-side file diffs |
| `Space g F` | Browse the current source file's history, following renames |
| `Space g Q` | Close the current Diffview tab and return to editing |

For branch review, open a file on the branch you are reviewing, press
`Space g D`, select its target/base (for example `main`, `develop`, or
`remotes/origin/main`), and press Enter. The comparison is **base...HEAD**:
changes that exist only on the base after divergence are not mixed into your
branch's diff. No remote name or default branch is assumed. The picker also
lists remote-tracking branches, but does not fetch them; fetch separately when
you need newer remote refs.

For one commit, press `Space g C`, search its message/hash, and press Enter.
This uses the commit's `^!` range, including support for the initial commit.
For a merge commit, the comparison is against its first parent, not a combined
multi-parent diff. Use history (`Space g H`) to walk through several commits.
The picker confirmations open reviews: **they do not check out branches or
commits**. Branch create/delete picker shortcuts are disabled in this review
picker. Existing Snacks log/branch pickers outside these review shortcuts keep
their normal behavior.

Commit and branch reviews show committed snapshots, excluding uncommitted
edits; use `Space g d` to review those. A clean working tree or a base equal to
HEAD can legitimately show no changes. Save a source buffer before expecting
its latest unsaved text to appear in Git's on-disk diff.

The repository is detected from the source buffer (or the active review), so
Neovim's working directory can be elsewhere. Current-file history requires an
ordinary named source buffer, not a terminal or a Diffview revision buffer.

## Navigate comfortably

| Inside the review | Action |
| --- | --- |
| `j` / `k`, then Enter in the file/history panel | Choose a file or commit entry |
| Tab / Shift-Tab | Next / previous changed file or history entry |
| `]c` / `[c` in a diff pane | Next / previous changed hunk |
| `Ctrl-w h/j/k/l` | Move between panels and diff panes |
| `Space e` | Focus the file/history panel |
| `Space b` | Toggle that panel |
| `gf` | Open the selected file for normal editing in the previous tab |
| `g?` | Show Diffview's context-specific help and mappings |
| `q` | Close the review, from its file/history panel or diff panes |

Opening and navigating a review does not modify HEAD, staged files, or working
tree contents. Diffview is not a blanket read-only lock: working-tree/index
buffers can be edited, and its explicit staging (`s` / `-`) and restore (`X`)
actions can change files. Use these only when you intend to change the index or
working tree. Historical revision buffers themselves are snapshots.

## Existing Git tools remain available

- `Space g g`: LazyGit at the repository root; `Space g G`: LazyGit at cwd.
- `Space g s`: Snacks Git status picker.
- `Space g l` / `Space g f`: existing Snacks log / current-file log pickers.
  These are not the new review pickers; use `Space g C` for review-only commit
  selection rather than their checkout-oriented confirmation.
- `]h` / `[h`, `Space g h p`: Gitsigns next/previous hunk and inline preview.
- `Space g h s`: stage a hunk; `Space g h b`: blame the current line.
- `Space g B`: open the repository/file in the browser, unchanged.

The old `Space g d` was a hunk picker, rather than a multi-file diff workspace.
The old `Space g D` assumed a resolvable `origin` ref; that fails for local-only
repositories or missing remote default refs. Both now have a single mapping
owner, Diffview, instead of competing with the stock Snacks mappings.

## Explicit revision comparisons

Native commands remain available, with Git revision completion:

```vim
:DiffviewOpen --cached
:DiffviewOpen HEAD
:DiffviewOpen main...HEAD
:DiffviewOpen abc1234^!
:DiffviewOpen v1.0..v1.1
:DiffviewFileHistory
:DiffviewFileHistory %
:DiffviewRefresh
:DiffviewClose
```

`--cached` shows only staged changes. `HEAD` shows the net on-disk changes
against HEAD. A lone commit ref without `^!` compares that ref to the working
tree; include `^!` when you mean the change introduced by that one commit.

## Configuration and verification

- `lua/plugins/git.lua`: plugin options, key ownership, review/close mappings.
- `lua/config/git_review.lua`: source-root detection and safe picker confirms.
- `tests/git_review.lua`: real Git/Diffview regression checks.

After syncing the live config, run from the nvim checkout:

```sh
nvim -n --headless -i NONE '+luafile tests/git_review.lua'
```

The test creates disposable repositories under Neovim's temporary directory
(`$TMPDIR` here), including fixture commits. It never commits in, pushes, or
changes branches in an application repository. It checks actual diff buffer
contents, divergent branches, remote-tracking bases, root/normal commits,
history, paths with spaces, staged/untracked files, preserved state, and mappings.
