# Data notes

What each language's verb data actually is, relative to its source, and where it was
hand-modified. Written as a reference for future changes, not user-facing.

## Spanish (`data/verbs.json`, `data/verbs.sample.json`)

- Source (since 2026-12-04): English Wiktionary's conjugation tables (`es-conj`), as
  extracted by kaikki.org (Wiktextract), CC BY-SA 4.0. `scripts/kaikki.ps1`
  downloads one `.jsonl` per verb (plus haber) into `raw_verbs_es_kaikki/` (git-ignored)
  on first use; `scripts/build_data.ps1` reads them. Before that: Fred Jehle's Spanish Verb Database,
  CC BY-NC-SA 3.0 (non-commercial), which is why it was replaced.
- Simple-tense forms, gerund and participle are **looked up verbatim** from the table's
  tagged forms; compound tenses are haber + masculine singular participle. Skipped tags:
  `vos-form` (voseo), `imperfect-se` (the app stores the -ra imperfect subjunctive),
  `combined-form` (pronouns attached). Imperative usted/ustedes = the `formal` forms;
  negative imperative = "no " + the `negative` form.
- English glosses are our own (`scripts/english_es.tsv`), like French and Italian.
- ocurrir is kept third-person only (`$thirdPersonOnly` in the build), as Jehle had it;
  Wiktionary lists every person.
- 100 verbs are hand-curated (not a frequency corpus — see the "verb selection" note
  below), plus the Essentials extras. `rank` comes from summed inflected-form frequency
  (see "Ranking: Spanish and French" below).
- Every mood/tense is stored (subjunctive, imperative, perfect tenses), even though
  `app.js` only drills 5 tenses + gerund + participle, so widening `ACTIVE_TENSES` later
  doesn't require touching the data pipeline.

### Switch to kaikki (2026-12-04)

`scripts/compare_spanish_kaikki.ps1` compared kaikki with the Jehle-built data form by
form: all 115 verbs present, 12,420 forms compared, 68 different, all expected:
ocurrir's non-3rd-person forms (Jehle had none), ir's nosotros imperative (*vamos*
rather than Jehle's *vayamos*; both exist, *vamos* is the usual one) and ser's negative
vosotros imperative (*no seáis*; Jehle's *no seais* lacked the accent). After the
switch, the only data changes were those two imperatives, ocurrir losing its
tú/vosotros imperatives (third person only now), and ocurrir's rank moving 66 → 75
(fewer forms to sum). Drilled forms, irregular flags and all other ranks unchanged.
The comparison scripts now compare against the kaikki-built data, so re-running them
checks kaikki against UniMorph (or against itself).

### Replacing Jehle: UniMorph checked first (2026-12-04)

Jehle's database is CC BY-NC-SA 3.0 (non-commercial), the only NC source in the
app. Candidate replacement: UniMorph Spanish (`unimorph/spa`, English-Wiktionary
derived, CC BY-SA 3.0), downloaded as `raw_verbs_es_unimorph.tsv` (git-ignored).
`scripts/compare_spanish_unimorph.ps1` compares it with `data/verbs.json` form by
form (every mood, tense and person, compound tenses built from haber + participle).

- **Missing from UniMorph: 8 of the 115 verbs**, all common: tener, venir, poner,
  recordar, terminar, escribir, vender (no entry at all) and querer (only as a noun).
  UniMorph alone can't replace Jehle; these need another licensed source.
- **For the other 107 verbs, every form matches** (11,664 compared) except:
  - ocurrir: Jehle has only the 3rd-person forms (it treats it as impersonal);
    UniMorph has the full table.
  - ir, affirmative imperative nosotros: Jehle *vayamos*, UniMorph *vamos* (both
    exist; *vamos* is the usual one). Not drilled.
  - ser, negative imperative vosotros: Jehle *no seais* (missing accent, a Jehle
    error), UniMorph *no seáis*. Not drilled.
- UniMorph lists tu before the voseo form under the same tags (`2;SG;INFM`); taking
  the first gives tu for every verb checked.

## French (`data/verbs.french.json`)

- Source (since 2026-12-04): English Wiktionary's French conjugation tables
  (`fr-conj-auto`), as extracted by kaikki.org (Wiktextract), CC BY-SA 4.0. Downloaded
  per verb on first use into `raw_verbs_fr_kaikki/` (git-ignored) by
  `scripts/kaikki.ps1`, the helper both the Spanish and French builds use. Forms are
  **looked up verbatim**. Before that: Verbiste's templates via
  `gauthier-th/conjugation-fr` (GPL-2.0), with forms computed as radical + suffix;
  replaced so that no data source is GPL (see "Switch to kaikki" below).
- Where a Wiktionary cell has two spellings, `$variantChoice` in the build picks one:
  payer keeps *paie* (Wiktionary lists *paye* first), répéter's future/conditional
  keeps the traditional *répéterai* (Wiktionary lists the 1990 *répèterai* first).
  Both choices match what the app had from Verbiste.
- Passé composé is built as `[auxiliary's present tense] + [past participle]`
  (masculine plural = participle + s for être-verbs' plural persons).
  - **Bug, now fixed**: originally used the masculine *singular* participle for every
    person. Être-verbs need the masculine *plural* variant for nous/vous/ils ("sommes
    allés", not "allé"). Avoir-verbs never agree, so they were never affected.
  - The être-verb list (which verbs take être vs. avoir) is hand-maintained, not
    derived from the source data.
  - Third person is drilled as bare "il"/"ils", not "il / elle" — the stored
    participle is masculine, which would be wrong for "elle" on être-verbs.
  - "Être" itself takes **avoir** as its own auxiliary ("j'ai été") — this is
    correct French grammar, not a gap.
- The source conflates gerund and present participle under one `<participle>`
  element — French doesn't have a distinct machine-readable "gérondif" field. The
  drilled form is labeled "Participe présent" (not "Gérondif") because the stored
  string is the bare participle (parlant), not the "en + participle" adverbial form.
- 100 verbs, hand-curated. `rank` comes from summed inflected-form frequency (see
  "Ranking: Spanish and French" below) — no longer just curated-list position.

### Switch to kaikki (2026-12-04)

`scripts/compare_french_kaikki.ps1` compared kaikki with the Verbiste-built data:
all 111 verbs present, 3,552 forms compared (4 simple tenses, passé composé, both
participles), 34 different, all spelling variants (payer *paye*/*paie*, répéter
*répèterai*/*répéterai*; the build keeps the old ones) plus the auxiliary row:
Wiktionary marks partir, sortir, tomber, monter, descendre and rentrer as taking
avoir or être, so the être list stays hand-maintained. After the switch the rebuilt
`verbs.french.json` has the same forms, ranks and irregular flags as before; only
`generatedFrom` changed. The irregular flag is now computed from the forms (see
"Irregular means different things per source"), with the same result for all 111.

### Verified against Lefff — clean result, unlike Italian

A verification pass against Lefff (Lexique des Formes Fléchies du Français,
Benoît Sagot / INRIA, via `french-verbs-lefff`'s `conjugations.json`, LGPL-LR —
see "French: a lookup option" below) found **no spelling bugs** in the current
Verbiste-computed French data (the source until 2026-12-04). This is a meaningfully different result than
Italian's same kind of check, which found real template-assignment bugs — French
did not turn up the same "verb listed twice with conflicting templates" problem,
so there's no equivalent evidence-based case for switching French off Verbiste
the way there was for Italian. Two categories of apparent mismatch, both
harmless:
- **Two genuinely-valid alternate forms**, not bugs: "peux" vs. Lefff's "puis"
  for pouvoir 1s (both correct; "peux" is the more commonly taught form), and
  "paie"-style vs. Lefff's "paye"-style for payer (French orthography allows
  either spelling for -ayer verbs; our forms are the more common modern choice).
  Kept as-is.
- **One real, different kind of problem, now fixed**: "falloir" (to be
  necessary) is impersonal — it only exists as "il faut", with no
  je/tu/nous/vous/ils form at all. The old data had "fa" (a bare, meaningless
  template-radical fragment) populated for every non-3rd-person slot, since the
  per-pronoun drill structure asked for a form that doesn't grammatically exist.
  Not a spelling error to fix with better data — falloir just doesn't fit this
  drill's structure on *any* source. Replaced with "porter" (fully regular) in
  the curated list rather than special-casing impersonal verbs for one entry.

## Italian (`data/verbs.italian.json`)

- **Source (current): Morph-it!** (Baroni & Zanchetta, dual CC BY-SA 2.0 / LGPL),
  `data/morphit/morph-it_048.txt` — a tagged wordform lexicon, ~505k entries. Forms
  are **looked up verbatim**, the same architecture as Spanish, not computed.
- **Previously**: Verbiste's own Italian data (`RemiCardona/verbiste`, GPL-2.0), same
  radical+template computation as French. Switched away from this — see "Why Italian
  moved off Verbiste" below for what went wrong with it.
- Morph-it! ships as ISO-8859-1, not UTF-8; `build_italian_data.ps1` decodes it
  directly rather than trusting `Get-Content -Encoding` (Windows PowerShell 5.1's
  `-Encoding` only accepts a fixed named-encoding enum, not an arbitrary
  `[System.Text.Encoding]`).
- Some Morph-it! cells list more than one spelling (e.g. an apocopated variant
  alongside the standard one, like "dan" beside "danno"); the build drops
  shortened ones and stops if more than one full spelling is left, so a person picks
  it in `$overrides` (picking the longest once shipped *debbono*, *perduto* and *é*).
  `standardForm` in `app.italian.js` still accepts *perduto*, *veduto* and *debbo(no)*.
- **Morph-it! itself has a confirmed bug**: it duplicates "prenderà" under both 1s
  and 3s future tags, missing "prenderò" entirely. Same pattern hit rispondere,
  temere, and accendere. `build_italian_data.ps1` hand-overrides these 4 specific
  cells and sanity-checks that 1st/3rd person singular are never identical for any
  verb/tense (linguistically impossible in Italian) so a future re-run would catch
  new instances of this same failure mode rather than silently trusting them.
- Passato prossimo still built manually (it's periphrastic, not a single lexicon
  entry in Morph-it! either): `[auxiliary present tense] + [past participle]`, both
  now looked up verbatim. Includes the same plural-participle agreement fix as
  French (see below) for essere-verbs' noi/voi/loro.
  - **Language difference, not a bug**: unlike French's "être" (which takes avoir),
    Italian's "essere" takes **itself** as auxiliary ("sono stato", not "ho stato").
  - Third person drilled as bare "lui", same reasoning as French's "il".
  - The essere-verb list (which verbs take essere vs. avere) is hand-maintained —
    Morph-it! doesn't tag which auxiliary a verb takes, only which verbs (essere,
    avere, venire) function as auxiliaries themselves.
- Like the old Verbiste source (and unlike French's), Morph-it! keeps gerundio
  (`ger+pres` tag, e.g. "parlando") and present participle (`part+pres`, e.g.
  "parlante") as genuinely separate entries. "Gerundio" is looked up from the
  `ger+pres` tag specifically — both the correct term and the correct source, no
  hedge needed (contrast French's "Participe présent" compromise above).
- 100 verbs, hand-curated (selection only — see "Verb selection" below). `rank`
  comes from LeFFI frequency data, unaffected by the Morph-it! switch (see below).

### Why Italian moved off Verbiste

A verification pass against Morph-it! (see below) found real bugs in the old
Verbiste-computed forms, and traced the cause: **chiedere, chiudere, coprire,
produrre, and tradurre each appear twice in Verbiste's source XML with two
different, conflicting templates**, and the old script's naive lookup
(`$verbsByInfinitive[$v.i] = $v.t`) silently kept whichever came last in the file
— with no way to know it picked wrong without an external check. This is a
different, worse problem than the already-known missing-verb gap (below): it's
not just incomplete, it was producing confidently-wrong output for verbs it did
claim to cover. That, combined with Verbiste's already-known gap (following),
motivated the switch to verbatim lookup — the same reasoning Spanish's
architecture already reflected.

**Verbiste's known gap** (relevant only to the old source, kept for history):
its source file has a block of verbs the maintainers themselves marked "en
attente" (pending) and commented out of the active data — including some very
common ones (nascere, morire, rimanere, salire, scendere, decidere, offrire,
ricevere, esistere, considerare, indicare, vincere, crescere, muovere,
promettere, rompere, costruire, distruggere, piangere, gridare, perdere,
ridere). The current 100-verb list still substitutes other common verbs for
these (accendere, apparire, coprire, fermare, lavare, preferire, preparare,
provare, riposare, sognare, sperare, sposare, telefonare, temere, togliere,
tradurre, usare, vestire, visitare, ottenere, contenere, mantenere) — that
selection wasn't revisited when the forms source changed, to keep the change
scoped to lookup-vs-computed. Morph-it! *does* have all of the gap verbs
available now, so revisiting the selection to add them back is a real,
separate option.

## Verb selection (all three languages)

Which 100 verbs are *included* is still hand-curated from general knowledge for all
three languages — nobody's run a proper frequency-based selection pass yet. The
`rank` field (what order they're presented in / which ones "Top 20/50/100" includes)
is a separate concern from selection, and is designed so its source can be swapped
without touching any app logic: whichever `scripts/build_*.ps1` sets `rank`, the
verb-list-size selector just filters `rank <= N` regardless of how rank was derived.

**All three languages now use this seam for real.** Italian: LeFFI
(`matteo-pellegrini/LeFFI`, CC BY-SA 4.0) frequency data (COLFIS corpus).
Spanish and French: summed inflected-form frequency from
`hermitdave/FrequencyWords` (OpenSubtitles-derived, CC BY-SA 4.0) — see
"Ranking: Spanish and French" below for why that one works differently.

### LeFFI: usable for ranking, not for verifying written forms

LeFFI was evaluated as a way to cross-check Italian's computed forms, since it's an
independent academic source unrelated to Verbiste. That didn't work out: LeFFI's
`forms.csv` only stores **phonetic** transcriptions (e.g. "ho" → "o", silent h
correctly dropped in speech; "faccio" → "fattʃo", IPA affricate; "può" → "pwo",
semivowel, no written accent) — there is no orthographic-spelling column anywhere in
the dataset (confirmed against the full file listing, not just the files pulled
locally). Comparing our spelled forms against LeFFI's phonetic ones directly produces
mostly false positives (1289 of 2600 comparisons "differed," nearly all just
spelling-vs-phonetics, not real errors) and was abandoned rather than pursued further
(e.g. building an IPA-to-spelling converter) — that's a real, error-prone project of
its own, not a quick verification step, and wrong output dressed up as "verified"
would be worse than the status quo.

**Still valid and in use**: LeFFI's `lexemes.csv` (verb + frequency, no phonetics
involved) is exactly what powers the Italian ranking above.

**Known opportunity, not yet acted on**: all 22 of Italian's Verbiste-gap verbs
(nascere, morire, rimanere, etc. — see above) exist in LeFFI with real frequency
data, several fairly common (rimanere: 1607, perdere: 1386, decidere: 1331). LeFFI
can't supply their *written* forms (see above), but it does confirm they're
legitimate, sometimes-more-common-than-current-substitutes verbs worth adding back
in if someone authors their conjugations by hand the way the current 100 were.

**Correction on LeFFI's frequency methodology**: earlier reasoning here wrongly
implied LeFFI's frequency was comparable to a naive "count the bare infinitive
string" approach. Checked directly: LeFFI's source, COLFIS, explicitly provides
both a lemma-frequency table ("lemmario") and a separate surface-form table
("formario"), and LeFFI's lexeme-to-frequency mapping draws from the lemma table
— so it was already properly aggregated across all inflected forms, not a literal
infinitive count. This matters for the section below: it's why Italian's ranking
never had the problem Spanish/French's does.

### Ranking: Spanish and French

No lemma-level frequency lexicon (COLFIS's counterpart) was found for Spanish or
French with a confirmed, usable license:
- **Lexique383** (New, Pallier, Ferrand & Matos — `lexique.org`) does have proper
  lemma-frequency columns (`freqlemfilms2`/`freqlemlivres`, separate from
  per-wordform `freqfilms2`/`freqlivres`) — methodologically exactly what was
  wanted. Freely downloadable, but no explicit machine-readable license was found
  on the site despite a real search (its actual page content didn't render
  through available tooling; what did load had no license section). Not used,
  given this project's consistent practice of not shipping data without a
  confirmed license, even authoritative/well-established data.
- The Académie française and Dubois/LVF data evaluated earlier for French have
  the same no-stated-license problem (see above) and don't have Spanish
  equivalents evaluated at all.

**Used instead**: `hermitdave/FrequencyWords` (OpenSubtitles-derived, CC BY-SA
4.0) — `raw_verbs_es_freq.txt` / `raw_verbs_fr_freq.txt`, the `_50k` files
covering the top 50,000 words per language. Confirmed CC BY-SA 4.0, unlike
Lexique383.

**This is raw wordform frequency, not lemma frequency** — a real, different
methodology than Italian's LeFFI/COLFIS source, and it matters: "ser" the bare
infinitive appears far less often in text than "es"/"fue"/"son" do, so looking up
only the infinitive would understate genuinely common verbs. `build_data.ps1` and
`build_french_data.ps1` instead recursively collect *every* string value already
stored for a verb (all moods/tenses the script captures, not just the 5 the app
drills, plus gerund/participle) and sum each one's frequency from the wordlist.

**Confirmed real problem with this approach, one instance found and fixed**: raw
wordform summing can't distinguish homographs between different verbs. "suivre"
(to follow) initially ranked #6 in French — implausible on its face, which is how
it was caught. Verified directly: "suis" is 1s present for *both* être ("je suis"
= I am, overwhelmingly the dominant real usage) and suivre ("je suis" = I follow),
and contributed 1,303,070 to suivre's sum vs. ~19,663 for all its other genuine
forms combined. `build_french_data.ps1` now excludes "suis" specifically from
suivre's sum (`$excludedFormsPerVerb`); suivre reranked to a more plausible #70.
This was **not** a systematic audit of all 100 verbs × however-many forms for this
failure mode — just this one confirmed instance, caught because it was extreme
enough to be visible in a top-20 spot check. Spanish was spot-checked for the same
pattern on several short high-risk forms (a, es, va, fait-equivalents) without
finding another case this dramatic, but the same caveat applies: not exhaustive.
One inherent (not fixable) ambiguity noted in passing: Spanish "fue" is genuinely
shared between ser and ir (they share preterite conjugation), so both verbs
legitimately draw from the same occurrences in the source text — this reflects a
real fact about Spanish, not a data error, and wasn't touched.

### French: a lookup option exists, evaluated, not switched to

Unlike LeFFI, the `french-verbs-lefff` npm package (Ludan Stoecklé, MIT-licensed
wrapper) bundles Lefff's (Lexique des Formes Fléchies du Français, Benoît Sagot /
INRIA) `conjugations.json` — a genuinely verbatim, per-verb lookup table with real
written forms for every tense we need, including the same 4-way past-participle
split (masc-sg/masc-pl/fem-sg/fem-pl) our passé composé agreement logic already
expects. The data itself is under **LGPL-LR** (Lesser GPL for Linguistic
Resources) — a real, established license for exactly this kind of resource,
same spirit (attribution + share-alike) as the GPL-2.0 Verbiste data already in
use.

Used it to run the same kind of verification pass that caught Italian's bugs
(see "Verified against Lefff" above) — **result was clean**: no evidence of the
"verb listed twice with conflicting templates" failure mode that motivated
Italian's switch. The only fix that came out of it (falloir) was a modeling
problem, not a forms-lookup problem, and would recur identically on Lefff data
too, since falloir is genuinely impersonal regardless of source. Given that,
there's no correctness-based case for switching French off Verbiste right now,
unlike Italian where the switch fixed confirmed, demonstrated bugs. Left as
computed rather than switched, on the theory that a working thing with clean
verification results doesn't need touching without a specific reason.
`raw_verbs_fr_lefff.json` and `scripts/verify_french_against_lefff.ps1` are
kept so this check can be re-run if the French verb list changes.

Also evaluated for French, both authoritative but with no stated license (manual
reference only, not bulk-usable): the Académie française data
(`ShingZhanho/verbe-conjugaison-academie-francaise`) and RALI's Dubois "Les
Verbes Français" (LVF) lexicon — the latter classifies verbs by conjugation group
and auxiliary (avoir/être) but doesn't store actual conjugated forms, so it could
only ever cross-check the être-verb list, not spelling.

## Parked UI ideas

### Smoother tense-to-tense transitions (not built; decide later)

Today each tense takes two actions: Check, then Next. Options discussed:

1. **Auto-advance after a correct answer** (~0.8s, wrong answers still wait).
2. **Check as you type**: exact match (including accents) counts as correct
   immediately. Riskiest for feel; accent-lenient answers still need Enter.
3. **Keep the keyboard open between tenses**: stop the Check button taking focus
   from the input (Android closes the keyboard on the tap and reopens it for
   the next tense). Small, safe, helps with everything else.
4. **Wrong answers move on by themselves** (~2.5s or any key). Hands-free, but
   the correction can be missed.
5. **Options setting** "Auto-advance: Off / Correct only / Always" in the ⚙
   popup, so manual pacing stays available. Optional thin timer bar on the card
   during the delay.

Recommendation when revisited: 3 + 1, "Correct only" on by default, with the
Options toggle. Leave 2 for later.

Also parked: re-adding Italian gap verbs via Morph-it; deeper homograph audit for
Spanish/French ranking; Lexique383 license; subjunctive (the Spanish data already
has it) as extra tense chips; a small "irregular" tag above the card; Spanish
"cambiar" (missing from the Jehle CSV, so left out of Essentials; kaikki has it, so
it could be added now: add it to `essentials_es.tsv` and `english_es.tsv`, then fetch
and rebuild).

## First-run tutorial

`tour.js` + `tour.css` are a self-contained guided-tour engine (no dependencies,
nothing app-specific; reads the host app's CSS variables with fallbacks).
`tour-steps.js` holds the Conjuga/Conjugue/Coniuga steps (wording adapts to
language and phone vs desktop) and triggers: it auto-runs once per browser
(`localStorage` key `conjuga_tour_v1`, shared by the three pages) and can be
replayed from ⚙ → "Show tutorial". If storage is unavailable it doesn't auto-run.
To reuse in another app: copy `tour.js`/`tour.css`, write a steps file
(`{target, title, text}`; no target = centered card), call
`Tour.autoStart('<unique key>', steps)`, and add a replay button that calls
`Tour.start(steps)`. While the tour is open it captures Enter/Esc/arrow keys so
the app's own key handlers don't fire.

## Verb sets, irregular filter, tense chooser

The Options popup (`drillsettings.js`) has **Verbs** (Top 20 / 50 / 100 / Essentials,
then All / Regular / Irregular) and **Tenses** (one chip per drilled tense plus one
"gerund & participle" chip; at least one stays on). All choices are shared across the
three language pages in localStorage (`verb_tier_v1`, `drill_verbtype_v1`,
`drill_tenses_v1`). A tense change applies from the next verb; a verb-set change
re-picks the verb only if the current one dropped out.

**Data fields** (added by the three `scripts/build_*.ps1`, which still reproduce the
original 100 verbs byte-for-byte): `essential` (tier 1-3, from
`scripts/essentials_<lang>.tsv`) and `irregular` (bool). Essentials verbs missing
from the original 100 are appended after them with rank 101+, so Top 20/50/100 are
unchanged and never include them (ES +14, FR +11, IT +8). The lists were taken from the
flashcard app's Essentials deck minus phrases and reflexives (hay, il y a, c'è,
se lever, sedersi...); the reflexive ones are not drilled.

**Irregular means different things per source**, on purpose:
- Spanish (Wiktionary forms) and Italian (Morph-it forms): compared with the regular
  -ar/-er/-ir (-are/-ere/-ire) pattern over the five drilled tenses, gerund and
  participle, ignoring accents and pure spelling adjustments (ES pagué/busqué/escojo/
  leyó; IT cerchi/mangerò). Stem-changers (pensar), -zco verbs, -uir verbs and
  irregular stems/participles count as irregular. Italian `perdere` counts
  through its participle `perso`.
- French: regular = -er verbs except aller and envoyer (so spelling-change -er verbs like
  manger, commencer, payer, acheter, appeler, répéter, nettoyer count as regular),
  -ir verbs with -issons (finir type), and -dre verbs with -dons and a -du participle
  (vendre type). Everything else is irregular. (Until 2026-12-04 this was read off
  Verbiste's template names; the computed rule gives the same flags.)
- Impersonal Spanish `ocurrir` has no yo/tú/nosotros forms; the drill now only offers
  pronouns the verb has (before, asking for e.g. its yo form had no answer to check against).

## Review, stats and settings

- `progress.js` keeps per-language progress in localStorage (`<prefix>_progress_v1`): days practiced, per-step and per-verb right/wrong counts, the to-review list (verb -> missed tenses) and a reviewed counter. The in-session repeat queue (after 4, then 12 other verbs) is memory only.
- Top bar: language, 📖 (what to practice this session: verbs, tenses, pronouns, strict accents), streak, light/dark, ☕ tip link (Stripe), ⚙ Settings. The tip link is also in the footer, Settings → Support and the tutorial. It was taken out on 2026-12-04 while the data licences were checked, because Jehle's Spanish data was CC BY-NC-SA (non-commercial), and put back the same day once Spanish and French moved to Wiktionary (CC BY-SA): no data source restricts commercial use now.
- Data & credits: `credits.js` holds the list; `settings.js` shows it as a sheet from Settings → About and from the footer link (`#creditsLink`). When a source changes, update `credits.js`, the build script's `generatedFrom` line and `README.md` together.
- ⚙ Settings (`settings.js`) copies Repaso's layout: Progress (Stats), Appearance, Your data (backup file of the `conjuga*`, `conjugue*`, `coniuga*`, `verb_tier`, `drill_*` keys), Support (tip link), About <app> (Install app, tutorial, What's new, Data & credits, version).
- `stats.js`: tiles, coverage, accuracy by tense and verb type (regular/irregular, then the language's endings), hardest verbs (4+ answers; tap to practice), reset.
- Release routine: add a dated entry at the top of `whatsnew.js` and bump its `version`.

### Parked: review options (assess later)

Review currently asks a missed verb and tense with a random pronoun (Retry missed keeps the same one). Ideas: keep the pronoun you missed, or review every pronoun for a missed tense (up to six answers per tense, so much longer).
