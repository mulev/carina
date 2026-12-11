import 'dart:io';

/// Renders `docs/02-architecture/overview.md` as a single browsable HTML file.
///
/// The markdown stays the source. This embeds it verbatim and lets the page
/// render itself, so the two cannot say different things — the only way they
/// drift is forgetting to run this, which
/// `test/docs/architecture_html_test.dart` fails on.
///
/// Usage: `dart run tool/build_architecture_html.dart`
void main() {
  final source = File(markdownPath);
  if (!source.existsSync()) {
    stderr.writeln('missing $markdownPath');
    exitCode = 1;
    return;
  }
  File(htmlPath).writeAsStringSync(architectureHtml(source.readAsStringSync()));
  stdout.writeln('wrote $htmlPath');
}

/// The page this tool generates from.
const markdownPath = 'docs/02-architecture/overview.md';

/// Where it writes.
const htmlPath = 'docs/02-architecture/overview.html';

/// [markdown] wrapped in the viewer, byte for byte what the tool writes.
///
/// Pure, so the freshness test can compare without running a process.
String architectureHtml(String markdown) {
  // The only sequence that could close the host element early. Markdown has no
  // other meaning for a backslash before a slash, so the page un-escapes it.
  final embedded = markdown.replaceAll('</', r'<\/');
  return '''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Carina architecture</title>
<style>
:root {
  color-scheme: light dark;
  --bg: #fff;
  --fg: #1b1b1f;
  --muted: #5c5f6b;
  --border: #e3e4e8;
  --surface: #f7f7f9;
  --accent: #2f6fd0;
  --code: #f2f2f5;
}
@media (prefers-color-scheme: dark) {
  :root {
    --bg: #15161a;
    --fg: #e6e6ea;
    --muted: #a0a3ad;
    --border: #2b2d34;
    --surface: #1d1f25;
    --accent: #7fb0ff;
    --code: #1d1f25;
  }
}
* { box-sizing: border-box; }
body {
  margin: 0;
  background: var(--bg);
  color: var(--fg);
  font: 16px/1.65 -apple-system, BlinkMacSystemFont, "Segoe UI", system-ui, sans-serif;
}
#shell { display: flex; align-items: flex-start; }
#toc {
  position: sticky;
  top: 0;
  flex: 0 0 300px;
  max-height: 100vh;
  overflow-y: auto;
  padding: 28px 18px 48px 28px;
  border-right: 1px solid var(--border);
  font-size: 14px;
}
#toc h2 {
  margin: 0 0 14px;
  font-size: 12px;
  letter-spacing: .09em;
  text-transform: uppercase;
  color: var(--muted);
}
#toc a {
  display: block;
  padding: 3px 0;
  color: var(--muted);
  text-decoration: none;
  border-left: 2px solid transparent;
  padding-left: 10px;
}
#toc a:hover { color: var(--fg); }
#toc a.h3 { padding-left: 24px; font-size: 13px; }
#toc a.on { color: var(--accent); border-left-color: var(--accent); }
main {
  flex: 1 1 auto;
  min-width: 0;
  max-width: 1120px;
  padding: 28px 40px 160px;
}
h1 { font-size: 34px; margin: 8px 0 24px; letter-spacing: -.02em; }
h2 {
  font-size: 24px;
  margin: 52px 0 14px;
  padding-top: 18px;
  border-top: 1px solid var(--border);
  letter-spacing: -.01em;
}
h3 { font-size: 18px; margin: 32px 0 10px; }
p, li { color: var(--fg); }
blockquote {
  margin: 20px 0;
  padding: 2px 18px;
  border-left: 3px solid var(--accent);
  color: var(--muted);
}
code {
  font: 13.5px/1.5 ui-monospace, SFMono-Regular, Menlo, monospace;
  background: var(--code);
  padding: 1.5px 5px;
  border-radius: 4px;
}
pre { background: var(--code); padding: 14px 16px; border-radius: 8px; overflow-x: auto; }
pre code { background: none; padding: 0; }
table { border-collapse: collapse; width: 100%; margin: 18px 0; font-size: 14.5px; }
th, td { border: 1px solid var(--border); padding: 7px 11px; text-align: left; vertical-align: top; }
th { background: var(--surface); font-weight: 600; }
tbody tr:nth-child(even) { background: color-mix(in srgb, var(--surface) 55%, transparent); }
.mermaid {
  margin: 22px 0;
  padding: 18px;
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 10px;
  overflow-x: auto;
  text-align: center;
}
/* Mermaid sets an inline max-width equal to the diagram's natural width,
   which makes a wide diagram shrink until its labels are unreadable. Render
   at full size and let the box scroll sideways instead. */
.mermaid svg { max-width: none !important; height: auto; }
.mermaid::after {
  content: "scroll sideways to see the rest";
  display: none;
  padding-top: 10px;
  font-size: 12.5px;
  color: var(--muted);
}
.mermaid.wide::after { display: block; }
#doc img {
  display: block;
  width: 100%;
  max-width: 100%;
  margin: 22px 0;
  padding: 18px;
  background: #ffffff;
  border: 1px solid var(--border);
  border-radius: 10px;
}
.anchor { color: var(--border); text-decoration: none; margin-left: 8px; font-weight: 400; }
h2:hover .anchor, h3:hover .anchor { color: var(--accent); }
#offline {
  display: none;
  margin: 0 0 22px;
  padding: 10px 14px;
  border: 1px solid var(--border);
  border-radius: 8px;
  background: var(--surface);
  color: var(--muted);
  font-size: 14px;
}
@media (max-width: 900px) {
  #shell { display: block; }
  #toc { position: static; max-height: none; width: auto; border-right: 0; border-bottom: 1px solid var(--border); }
  main { padding: 20px 18px 90px; }
}
</style>
</head>
<body>
<div id="shell">
  <nav id="toc"><h2>Contents</h2></nav>
  <main>
    <div id="offline">Rendered from
      <code>docs/02-architecture/overview.md</code>. The diagrams need network
      access for the Mermaid bundle; the prose and tables do not.</div>
    <article id="doc"></article>
  </main>
</div>

<script id="markdown" type="text/plain">$embedded</script>
<script type="module">
const raw = document.getElementById('markdown').textContent.replaceAll('<\\\\/', '</');

// Markdown is converted here rather than at build time so the .md stays the
// one source. Everything this page uses is in the subset below.
const blocks = [];
let text = raw.replace(/```mermaid\\n([\\s\\S]*?)```/g, (_, body) => {
  blocks.push(body);
  return `\\u0000MERMAID\${blocks.length - 1}\\u0000`;
});
text = text.replace(/```(\\w*)\\n([\\s\\S]*?)```/g, (_, lang, body) => {
  blocks.push(`<pre><code>\${esc(body)}</code></pre>`);
  return `\\u0000HTML\${blocks.length - 1}\\u0000`;
});

function esc(s) {
  return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

function inline(s) {
  return esc(s)
    .replace(/`([^`]+)`/g, (_, c) => `<code>\${c}</code>`)
    .replace(/!\\[([^\\]]*)\\]\\(([^)]+)\\)/g, '<img src="\$2" alt="\$1">')
    .replace(/\\[([^\\]]+)\\]\\(([^)]+)\\)/g, '<a href="\$2">\$1</a>')
    .replace(/\\*\\*([^*]+)\\*\\*/g, '<strong>\$1</strong>')
    .replace(/(^|[^*])\\*([^*]+)\\*/g, '\$1<em>\$2</em>');
}

const lines = text.split('\\n');
const out = [];
const toc = [];
let i = 0;
const slug = (s) =>
  s.toLowerCase().replace(/[^a-z0-9 ]/g, '').trim().replace(/\\s+/g, '-');

while (i < lines.length) {
  const line = lines[i];

  const ph = line.match(/^\\u0000(MERMAID|HTML)(\\d+)\\u0000\$/);
  if (ph) {
    out.push(ph[1] === 'MERMAID'
      ? `<div class="mermaid">\${esc(blocks[+ph[2]])}</div>`
      : blocks[+ph[2]]);
    i++;
    continue;
  }

  const h = line.match(/^(#{1,4}) (.*)\$/);
  if (h) {
    const level = h[1].length;
    const id = slug(h[2]);
    if (level === 2 || level === 3) toc.push({ level, id, label: h[2] });
    const anchor = level > 1 ? `<a class="anchor" href="#\${id}">#</a>` : '';
    out.push(`<h\${level} id="\${id}">\${inline(h[2])}\${anchor}</h\${level}>`);
    i++;
    continue;
  }

  if (/^\\|/.test(line)) {
    const rows = [];
    while (i < lines.length && /^\\|/.test(lines[i])) rows.push(lines[i++]);
    const cells = (r) => r.split('|').slice(1, -1).map((c) => c.trim());
    const head = cells(rows[0]);
    const body = rows.slice(2).map(cells);
    out.push(
      `<table><thead><tr>\${head.map((c) => `<th>\${inline(c)}</th>`).join('')}` +
      `</tr></thead><tbody>\${body
        .map((r) => `<tr>\${r.map((c) => `<td>\${inline(c)}</td>`).join('')}</tr>`)
        .join('')}</tbody></table>`
    );
    continue;
  }

  if (/^[-*] |^\\d+\\. /.test(line)) {
    const ordered = /^\\d+\\. /.test(line);
    const items = [];
    while (i < lines.length && (/^[-*] |^\\d+\\. /.test(lines[i]) || /^\\s+\\S/.test(lines[i]))) {
      if (/^[-*] |^\\d+\\. /.test(lines[i])) {
        items.push(lines[i].replace(/^([-*]|\\d+\\.) /, ''));
      } else {
        items[items.length - 1] += ' ' + lines[i].trim();
      }
      i++;
    }
    const tag = ordered ? 'ol' : 'ul';
    out.push(`<\${tag}>\${items.map((t) => `<li>\${inline(t)}</li>`).join('')}</\${tag}>`);
    continue;
  }

  if (/^> /.test(line)) {
    const quote = [];
    while (i < lines.length && /^> /.test(lines[i])) quote.push(lines[i++].slice(2));
    out.push(`<blockquote><p>\${inline(quote.join(' '))}</p></blockquote>`);
    continue;
  }

  if (line.trim() === '' || line.trim() === '---') {
    i++;
    continue;
  }

  const para = [];
  while (i < lines.length && lines[i].trim() !== '' && !/^(\\||#{1,4} |[-*] |\\d+\\. |> |\\u0000)/.test(lines[i])) {
    para.push(lines[i++]);
  }
  out.push(`<p>\${inline(para.join(' '))}</p>`);
}

document.getElementById('doc').innerHTML = out.join('\\n');
document.getElementById('toc').insertAdjacentHTML(
  'beforeend',
  toc.map((t) => `<a class="\${t.level === 3 ? 'h3' : ''}" href="#\${t.id}">\${t.label}</a>`).join('')
);

// Highlight the section in view.
const links = new Map([...document.querySelectorAll('#toc a')].map((a) => [a.hash.slice(1), a]));
new IntersectionObserver((entries) => {
  for (const e of entries) {
    if (!e.isIntersecting) continue;
    links.forEach((a) => a.classList.remove('on'));
    links.get(e.target.id)?.classList.add('on');
  }
}, { rootMargin: '0px 0px -75% 0px' }).observe
  ? document.querySelectorAll('h2[id], h3[id]').forEach((h) =>
      new IntersectionObserver((entries) => {
        for (const e of entries) {
          if (!e.isIntersecting) continue;
          links.forEach((a) => a.classList.remove('on'));
          links.get(e.target.id)?.classList.add('on');
        }
      }, { rootMargin: '0px 0px -75% 0px' }).observe(h))
  : null;

try {
  const { default: mermaid } = await import(
    'https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs'
  );
  const dark = matchMedia('(prefers-color-scheme: dark)').matches;
  mermaid.initialize({ startOnLoad: false, theme: dark ? 'dark' : 'default' });
  await mermaid.run({ querySelector: '.mermaid' });
  // Mark the ones a reader has to scroll, so the cut-off edge is not a
  // surprise.
  for (const host of document.querySelectorAll('.mermaid')) {
    const svg = host.querySelector('svg');
    if (!svg) continue;
    const box = svg.viewBox?.baseVal;
    if (!box || !box.width) continue;
    // Mermaid serves `width="100%"` plus an inline max-width, so a diagram
    // wider than the column is scaled down until its labels are unreadable.
    // Pin it to its own width and let the box scroll sideways.
    if (box.width > host.clientWidth) {
      svg.style.width = box.width + 'px';
      host.classList.add('wide');
    }
  }
} catch (_) {
  document.getElementById('offline').style.display = 'block';
}
</script>
</body>
</html>
''';
}
