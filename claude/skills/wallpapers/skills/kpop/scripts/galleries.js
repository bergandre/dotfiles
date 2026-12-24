// Run on any open kpopping.com page via the Claude in Chrome javascript tool, after filling G.
// Reads many galleries at once with fetch() (no page visits) and saves ONE ~/Downloads/kp-galleries.tsv with rows
// "<group>-<album> TAB <file prefix> TAB <original url>", in gallery order. One file, because Chrome may block
// a second automatic download. In the result "n" must equal the site's own count after the slash.
const G = [ /* ['<group>-<album>', '<file prefix>', '<gallery slug>'], */
  ['ive-revive', 'revive', 'ive-the-2nd-album-revive-concept-photos'],
  ['ive-revive', 'revive-bangbang', 'ive-bang-bang-teaser-photos'] ];
const rows = [], rep = [];
for (const [d, p, slug] of G) {
  const r = await fetch('/kpics/' + slug), h = await r.text(), seen = new Set();
  for (const m of h.matchAll(/(?:legacy|cdn)\.kpopping\.com(?:\/|%2F)[^"'\\&?\s<>]+?\.(?:jpe?g|png|webp)/gi)) {
    let u = m[0]; try { u = decodeURIComponent(u); } catch (e) {}
    if (!/\/(groups|idols|users)\//.test(u)) seen.add(u); } // those are avatars
  for (const u of seen) rows.push([d, p, 'https://' + u].join('\t'));
  rep.push(p + ' ' + r.status + ' n=' + seen.size + '/' + (h.match(/(\d+)\s*(?:<!-- -->)?\s*(?:\w+ )?photos featuring/) || [])[1]);
}
const a = document.createElement('a');
a.href = URL.createObjectURL(new Blob([rows.join('\n') + '\n'], { type: 'text/plain' }));
a.download = 'kp-galleries.tsv'; document.body.appendChild(a); a.click(); a.remove();
rep.join(' ; ')
