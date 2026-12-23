# Maintaining the HTML Documentation

## Source of Truth

The [complete HTML documentation](LIGHT_CYCLE_C64.html) pulls the repository's Markdown guides into a single reading
copy. The images, styling, reader controls and Mermaid diagram renderer are all embedded in it, so it opens straight in
a browser with no internet connection.

**Edit the Markdown sources, never the generated HTML.** The generator doesn't keep a second copy of the text anywhere.
Each chapter links to its source file, and links between included documents become internal navigation. Links to
source code and other repository files still need the checkout next to the HTML.

The document has a contents sidebar, chapter search, image enlargement and print support. Search filters the documents
by their full text, highlights every place the words are found and jumps to the first one. Enter goes to the next and
Shift+Enter to the one before.

Across the top of the header the two bike sprites pass each other with their trails behind them, player 1's yellow
and player 2's cyan. That picture takes the bikes from `scripts/make_bikes.py`, so it follows the drawings there.
Above the title in the sidebar the same two bikes are inside the arena wall, each at the end of its trail. The
page's icon, the picture a browser puts on its tab, is too small for a bike: it's the yellow trail on its own,
ending in the white box marker the game used before the bikes. All three are drawn in the arena's own 4×4 blocks, in
the colours VICE gives the game:

```bash
make handbook-art
```

That writes `docs/images/handbook-header.png`, `docs/images/handbook-sidebar.png` and
`docs/images/handbook-icon.png`, and `heroArt`, `mascot` and `icon` in `docs/handbook.json` name them. `heroArt` is
optional, so the builder still works for a handbook without one. It uses Python's standard library only, and it's
not part of the build. Run it again after `make bikes` if the bike drawings change.

Under the title the sidebar shows the version, taken from the newest numbered heading in `CHANGELOG.md`, and the date
and time the docs were last updated. That time only moves when a source changes, so rebuilding the same sources gives
the same file, which is what lets `make docs-check` compare it byte for byte.

---

## Regeneration

The generator needs **Node.js 20 or later**. Its Markdown parser and browser diagram renderer live in `scripts/vendor/`
with their licences. Generating the HTML doesn't use npm, install packages or download anything.

```bash
make docs-html
```

The direct equivalent is:

```bash
node scripts/build_docs.mjs
```

The output is `docs/LIGHT_CYCLE_C64.html`. It goes in with the Markdown and image changes it comes from, so anyone can
open it straight away, and the README links to it. Screenshots are refreshed by their own command
(`make readme-shots`), and the handbook embeds whatever is in `docs/images/` when it's built.

### Watching Edits

```bash
make docs-watch
```

The watcher regenerates the HTML whenever Markdown, images, configuration or presentation templates change. Refresh the
browser to see the result, and press Ctrl+C to stop. It doesn't rebuild the game. Restart it after adding a new source
directory or changing the chapter configuration.

### Checking Freshness

```bash
make docs-check
make test-docs
```

The freshness check regenerates the expected output in memory and fails if the saved HTML is missing or stale. It
compares source text, embedded image bytes, templates, configuration and renderer files, and it never overwrites the
HTML. The documentation tests (`tests/docs/test_docs.mjs`) cover navigation, embedded images, failure handling and
source changes.

If Node isn't on the normal path, pass its location to Make as `NODE`, for example `make docs-html NODE=/path/to/node`.

---

## Chapter Selection and Presentation

`docs/handbook.json` sets the chapter order and groups. It holds source paths and navigation settings, not copies of
the documents. Every chapter is listed explicitly, so a new guide has to be added to the right group before it shows
up.

`scripts/build_docs.mjs` does the conversion. It namespaces headings by document so repeated titles stay distinct,
rewrites links to included Markdown files, embeds local images and reports broken links. A broken link in any chapter
fails the build.

The presentation shell is in `scripts/docs/handbook.html`, `scripts/docs/handbook.css` and `scripts/docs/handbook.js`.
Change those for layout or reader controls, then regenerate. Raw HTML in Markdown is escaped, and remote images are
rejected. The text is readable with JavaScript off, but the interactive controls need it. Mermaid code fences render in
the browser with the embedded library. None of the chapters uses one yet.

Generation is deterministic. The only time in the file is the sidebar's, and it changes only when a source does. The
HTML's source revision is a SHA-256 digest of its input files' hashes, and a machine-readable `source-provenance` JSON
block lists those hashes. That verifies the inputs of the documentation snapshot and nothing more. It says nothing
about the game build or whether anyone has played it.

The generator, templates and tests are the ones from my Tycoon Tex C64-Remix and Light Cycle C16 repositories, so the
handbooks look and work alike. A change to them belongs in all three.

---

## Third-Party Renderers

The generator uses [Marked](https://marked.js.org/) 17.0.5 for Markdown conversion. The HTML embeds
[Mermaid](https://mermaid.js.org/config/usage.html) 10.9.3 for diagrams. Their licence files sit beside the vendored
libraries and are included in the HTML's notices. Both versions are pinned, so changing a renderer means regenerating
the document and checking the result by eye.
