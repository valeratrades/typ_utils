// HTML export can't lay out drawings (cetz, plots); render them to inline SVG there.
#let framed(body) = context if target() == "html" { html.frame(body) } else { body }

// Paper templates float their title block and style headings as run-ins; HTML export drops both, so the HTML target gets its own.
#let html-paper(template, style: auto, ..args, body) = {
  let named = args.named()
  // typst suffixes every level with the pattern's last suffix ("I.A.a)" gives "I)"); cut the pattern after this level's own one instead. A numbering function has no suffix of its own, so it gets ".".
  let heading-number(numbering-of, level, ..nums) = if type(numbering-of) == str {
    let syms = numbering-of.matches(regex("[1aAiIαΑ*一壹あいアイ가ㄱ①⓵]"))
    numbering(numbering-of.slice(0, if level < syms.len() { syms.at(level).start } else { numbering-of.len() }), ..nums)
  } else { numbering(numbering-of, ..nums) + "." }
  context if target() == "html" {
    if style != none { html.elem("style", if style == auto { read("paper.css") } else { style }) }
    if "title" in named { html.elem("h1", named.title) }
    if "authors" in named {
      html.elem("p", attrs: (class: "authors"), named.authors.map(a => a.name).join(", "))
      let affiliations = named.authors.map(a => ("department", "organization").filter(k => k in a).map(k => a.at(k)).join(", ")).filter(x => x != none).dedup()
      if affiliations != () { html.elem("p", attrs: (class: "affiliations"), affiliations.join("; ")) }
    }
    let sections = query(heading.where(level: 1, outlined: true))
    if sections != () {
      html.elem("nav", attrs: (class: "toc", aria-label: "Contents"), html.elem("details", {
        html.elem("summary", [Contents])
        html.elem("ol", sections.map(h => html.elem("li", link(h.location(), {
          if h.numbering != none { html.elem("span", heading-number(h.numbering, 1, ..counter(heading).at(h.location()))) }
          h.body
        }))).join())
      }))
      // the outline is a sidebar where there is room for one, and folded above the text where there isn't; the link of the section being read is marked
      html.elem("script", "{const nav = document.currentScript.previousElementSibling, wide = matchMedia('(min-width: 62rem)'), links = [...nav.querySelectorAll('a')]; const fold = () => nav.firstChild.open = wide.matches; fold(); wide.addEventListener('change', fold); const spy = () => { const i = links.findLastIndex(a => document.getElementById(decodeURIComponent(a.hash.slice(1))).getBoundingClientRect().top < innerHeight / 3); links.forEach((a, k) => a.classList.toggle('active', k === i)); }; addEventListener('scroll', spy, {passive: true}); addEventListener('DOMContentLoaded', spy);}")
    }
  }
  // `index-terms` index a printed paper; a web page has no use for them
  show: b => context template(..args.pos(), ..if target() == "html" { named.keys().filter(k => k != "index-terms").map(k => (k, named.at(k))).to-dict() } else { named }, b)
  show heading: it => context if target() == "html" {
    let n = if it.numbering != none { heading-number(it.numbering, it.level, ..counter(heading).get()) + " " }
    html.elem("h" + str(calc.min(it.level + 1, 6)), [#n#it.body])
  } else { it }
  // the template's caption is a block in a smallcaps span, which HTML can't nest in a paragraph
  show figure: it => context if target() == "html" and it.caption != none and it.kind != "heading" { // "heading": `prelude`'s label anchors
    let caption = html.elem("figcaption", [#it.supplement #numbering(it.numbering, ..it.counter.at(it.location())). #it.caption.body])
    html.elem("figure", if figure.caption.position == top { caption + it.body } else { it.body + caption })
  } else { it }
  // Chromium stretches every fence to its line box, which widens a bracket around a single symbol: keep the glyph's own size unless something tall is inside. A prime is a raised glyph already, which a superscript raises and shrinks again. A footnote shows where it's referenced on hover, as on a printed page
  context if target() == "html" { html.elem("script", "addEventListener('DOMContentLoaded', () => { const tip = document.createElement('aside'); tip.className = 'note-preview'; tip.hidden = true; document.body.append(tip); for (const a of document.querySelectorAll('a[role=doc-noteref]')) { a.addEventListener('mouseenter', () => { const note = document.getElementById(decodeURIComponent(a.hash.slice(1))).cloneNode(true); note.querySelector('[role=doc-backlink]').remove(); note.querySelectorAll('[id]').forEach(e => e.removeAttribute('id')); tip.replaceChildren(...note.childNodes); tip.hidden = false; const r = a.getBoundingClientRect(), page = document.body.getBoundingClientRect(); tip.style.left = scrollX + Math.max(page.left, Math.min(r.left - tip.offsetWidth / 2, page.right - tip.offsetWidth)) + 'px'; tip.style.top = scrollY + r.bottom + 8 + 'px'; }); a.addEventListener('mouseleave', () => tip.hidden = true); } for (const mo of document.querySelectorAll('math mo')) if (/^[()[\\]{}|‖⟨⟩⌊⌋⌈⌉]$/.test(mo.textContent) && !mo.parentElement.querySelector('mfrac, msubsup, munder, munderover, msqrt, mroot, mtable')) mo.setAttribute('stretchy', 'false'); for (const s of document.querySelectorAll('msup')) if (/^[′″‴]$/.test(s.lastElementChild.textContent)) { const r = document.createElementNS(s.namespaceURI, 'mrow'); r.append(...s.children); s.replaceWith(r); } });") }
  // HTML math has no equation numbers of its own
  show math.equation.where(block: true): it => context if target() == "html" and it.numbering != none {
    html.elem("div", attrs: (class: "equation"), it + html.elem("span", attrs: (class: "equation-number"), numbering(it.numbering, ..counter(math.equation).at(it.location()))))
  } else { it }
  body
}
