# Builds data/verbs.french.json from the Verbiste-derived conjugation-fr /
# verbs-fr datasets (raw_verbs_fr_*.json, downloaded from
# github.com/gauthier-th/conjugation-fr). That dataset is rule-based: each
# verb points at a "template" of suffixes relative to a radical (infinitive
# minus the template's own ending), so forms are computed rather than looked
# up verbatim -- this is far less error-prone than hand-transcribing ~1500
# conjugated forms.
#
# Passe compose is not itself a template entry (it's a compound tense), so
# it's built here as [auxiliary present tense] + [masculine singular past
# participle]. Third person is drilled as bare "il"/"ils" rather than
# "il / elle" etc., specifically because the stored participle is masculine
# and would be wrong for "elle" in etre-verbs (e.g. "elle est allee", not
# "alle") -- offering the ambiguous label would be actively misleading here.
#
# "falloir" was in this list until a verification pass against Lefff caught
# it: falloir is impersonal (only exists as "il faut", no je/tu/nous/vous/ils
# form at all), but the per-pronoun drill structure was asking for one
# anyway, producing bogus "fa"-fragment answers for every non-3rd-person
# slot. Not a spelling bug -- the verb just doesn't fit this drill's
# structure, on any data source. Replaced with "porter" (fully regular).
# See NOTES.md.

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$outPath = Join-Path $root "data\verbs.french.json"
$freqPath = Join-Path $root "raw_verbs_fr_freq.txt"

$verbsFr = Get-Content -Raw -Path (Join-Path $root "raw_verbs_fr_list.json") -Encoding UTF8 | ConvertFrom-Json
$conjFr = Get-Content -Raw -Path (Join-Path $root "raw_verbs_fr_templates.json") -Encoding UTF8 | ConvertFrom-Json

function CH([int]$code) { return [string][char]$code }

# Verbs with accents, built via char codes to dodge the PowerShell 5.1 /
# non-BOM-UTF8 mis-decoding issue seen earlier in this project with literal
# accented characters inside .ps1 source.
$etre = (CH 0x00EA) + "tre"
$connaitre = "conna" + (CH 0x00EE) + "tre"
$reussir = "r" + (CH 0x00E9) + "ussir"
$reflechir = "r" + (CH 0x00E9) + "fl" + (CH 0x00E9) + "chir"
$repondre = "r" + (CH 0x00E9) + "pondre"
$naitre = "na" + (CH 0x00EE) + "tre"
$reconnaitre = "reconna" + (CH 0x00EE) + "tre"
$ecrire = (CH 0x00E9) + "crire"
$decrire = "d" + (CH 0x00E9) + "crire"
$ecouter = (CH 0x00E9) + "couter"
$repeter = "r" + (CH 0x00E9) + "p" + (CH 0x00E9) + "ter"
$presenter = "pr" + (CH 0x00E9) + "senter"
$detruire = "d" + (CH 0x00E9) + "truire"

# Ordered most-to-least common (hand-curated, not corpus-derived -- see
# README). Insertion order becomes each verb's "rank" field in the output, so
# the app's verb-list-size selector (top 20/50/100) is just "rank <= N" --
# swapping this for a real frequency corpus later only means replacing this
# list, not touching any selection logic downstream.
$verbList = [ordered]@{
  $etre = "to be"
  "avoir" = "to have"
  "aller" = "to go"
  "faire" = "to do, make"
  "pouvoir" = "to be able to, can"
  "vouloir" = "to want"
  "devoir" = "to have to, must"
  "savoir" = "to know (a fact)"
  "venir" = "to come"
  "voir" = "to see"
  "prendre" = "to take"
  "dire" = "to say, tell"
  "mettre" = "to put, place"
  $connaitre = "to know (a person/place)"
  "croire" = "to believe"
  "tenir" = "to hold"
  "sortir" = "to go out, leave"
  "partir" = "to leave, depart"
  "sentir" = "to feel, smell"
  "boire" = "to drink"
  "finir" = "to finish"
  "choisir" = "to choose"
  $reussir = "to succeed"
  "remplir" = "to fill"
  $reflechir = "to think, reflect"
  "attendre" = "to wait for"
  "entendre" = "to hear"
  $repondre = "to answer"
  "vendre" = "to sell"
  "perdre" = "to lose"
  "parler" = "to speak"
  "aimer" = "to like, love"
  "chercher" = "to look for"
  "penser" = "to think"
  "trouver" = "to find"
  "donner" = "to give"
  "passer" = "to pass, spend (time)"
  "arriver" = "to arrive"
  "rester" = "to stay, remain"
  "demander" = "to ask for"
  "laisser" = "to let, leave"
  "entrer" = "to enter"
  "regarder" = "to watch, look at"
  "aider" = "to help"
  "jouer" = "to play"
  "montrer" = "to show"
  "continuer" = "to continue"
  "changer" = "to change"
  "tomber" = "to fall"
  "commencer" = "to begin"
  "porter" = "to carry, wear"
  "devenir" = "to become"
  "revenir" = "to come back"
  "rentrer" = "to go back in, get home"
  "monter" = "to go up, climb"
  "descendre" = "to go down"
  $naitre = "to be born"
  "mourir" = "to die"
  $reconnaitre = "to recognize"
  "apprendre" = "to learn"
  "comprendre" = "to understand"
  "surprendre" = "to surprise"
  "permettre" = "to allow"
  "promettre" = "to promise"
  "admettre" = "to admit"
  "ouvrir" = "to open"
  "offrir" = "to offer"
  "souffrir" = "to suffer"
  $ecrire = "to write"
  $decrire = "to describe"
  "lire" = "to read"
  "vivre" = "to live"
  "suivre" = "to follow"
  "conduire" = "to drive"
  "produire" = "to produce"
  "construire" = "to build"
  $detruire = "to destroy"
  $ecouter = "to listen"
  "oublier" = "to forget"
  "gagner" = "to win, earn"
  "payer" = "to pay"
  "acheter" = "to buy"
  "travailler" = "to work"
  "manger" = "to eat"
  "habiter" = "to live (in a place)"
  "sembler" = "to seem"
  "obtenir" = "to obtain"
  "appartenir" = "to belong"
  "servir" = "to serve"
  "dormir" = "to sleep"
  "rire" = "to laugh"
  "sourire" = "to smile"
  "courir" = "to run"
  "pleurer" = "to cry"
  "crier" = "to shout"
  "envoyer" = "to send"
  "recevoir" = "to receive"
  $repeter = "to repeat"
  $presenter = "to present, introduce"
  "exister" = "to exist"
}


# "Essentials" verbs (scripts/essentials_fr.tsv: infinitive<TAB>tier 1-3, from
# the flashcard app's Essentials deck, minus phrases and reflexives). Those in
# the list above just get an `essential` tier; the others are appended after
# the 100 and ranked 101+, so Top 20/50/100 are unchanged. Glosses below.
$etudier = (CH 0x00E9) + "tudier"
$extraEnglish = @{
  "appeler" = "to call"
  "apporter" = "to bring"
  "fermer" = "to close"
  "marcher" = "to walk"
  "commander" = "to order"
  "utiliser" = "to use"
  "laver" = "to wash"
  "cuisiner" = "to cook"
  "nettoyer" = "to clean"
  "voyager" = "to travel"
  $etudier = "to study"
}
$essentials = [ordered]@{}
Get-Content -Encoding UTF8 -Path (Join-Path $PSScriptRoot "essentials_fr.tsv") | ForEach-Object {
  $p = $_ -split "`t"
  if ($p.Count -ge 2) { $essentials[$p[0]] = [int]$p[1] }
}
$extra = @($essentials.Keys | Where-Object { -not $verbList.Contains($_) })
foreach ($x in $extra) {
  if (-not $extraEnglish.ContainsKey($x)) { throw "Essentials verb '$x' needs an English gloss in `$extraEnglish" }
  $verbList[$x] = $extraEnglish[$x]
}

# A verb is regular if its conjugation template is plain -er, plain -ir
# (finir type), or an -er template that only changes spelling to keep the sound
# (manger, commencer, payer, acheter, appeler, repeter, nettoyer), or the plain -re
# type (vendre, attendre). Everything
# else (third-group -ir/-re/-oir verbs, aller, envoyer, avoir, etre...) is
# irregular. This is read off the source's template names, not computed.
$regularTemplates = @(
  "aim:er", "fin:ir", "ten:dre", "man:ger", "pla:cer", "pa:yer", "ach:eter", "app:eler",
  "netto:yer", ("d" + (CH 0x00E9) + "cr:" + (CH 0x00E9) + "ter")
)
function Test-IrregularFr($infinitive) {
  return -not ($regularTemplates -contains $verbsFr.$infinitive.t)
}

$etreVerbs = @(
  "aller", "venir", "entrer", "sortir", "partir", "arriver", "rester", "tomber",
  "devenir", "revenir", "rentrer", "monter", "descendre", $naitre, "mourir"
)

function Get-Radical($infinitive, $template) {
  $ending = $template.infinitive.'infinitive-present'.i
  if ($infinitive.Length -lt $ending.Length) { return $infinitive }
  return $infinitive.Substring(0, $infinitive.Length - $ending.Length)
}

# A few forms (e.g. pouvoir's "je peux"/"je puis") store two valid
# alternatives as an array rather than a single string. Pick the first
# (the more common/standard one) rather than let PowerShell silently
# string-join the array into garbage on concatenation.
function Get-SuffixText($suffixObj) {
  if ($suffixObj.i -is [array]) { return $suffixObj.i[0] }
  return $suffixObj.i
}

function Get-Participle($infinitive) {
  $entry = $verbsFr.$infinitive
  $tmpl = $conjFr.($entry.t)
  $radical = Get-Radical $infinitive $tmpl
  $participleField = $tmpl.participle.'past-participle'
  $participleSuffix = if ($participleField -is [array]) { Get-SuffixText $participleField[0] } else { Get-SuffixText $participleField }
  return $radical + $participleSuffix
}

# Masculine plural variant (index 1 of the 4-way [masc-sing, masc-plur,
# fem-sing, fem-plur] array) -- needed for etre-verbs' nous/vous/ils passe
# compose, since the participle agrees in number with the subject there
# ("nous sommes alles", not "alle"). Avoir-verbs never agree, so this is
# only ever called for etre-verbs.
function Get-ParticiplePlural($infinitive) {
  $entry = $verbsFr.$infinitive
  $tmpl = $conjFr.($entry.t)
  $radical = Get-Radical $infinitive $tmpl
  $participleField = $tmpl.participle.'past-participle'
  $variant = if ($participleField -is [array]) { $participleField[1] } else { $participleField }
  return $radical + (Get-SuffixText $variant)
}

function Get-PresentParticiple($infinitive) {
  $entry = $verbsFr.$infinitive
  $tmpl = $conjFr.($entry.t)
  $radical = Get-Radical $infinitive $tmpl
  return $radical + (Get-SuffixText $tmpl.participle.'present-participle')
}

function Get-FormsFor($infinitive) {
  $entry = $verbsFr.$infinitive
  if (-not $entry) { throw "Not found in verbs-fr.json: $infinitive" }
  $tmpl = $conjFr.($entry.t)
  if (-not $tmpl) { throw "Template not found for $infinitive : $($entry.t)" }
  $radical = Get-Radical $infinitive $tmpl

  $result = [ordered]@{}

  $tenseMap = [ordered]@{
    ((CH 0x0050) + "r" + (CH 0x00E9) + "sent") = $tmpl.indicative.present
    "Imparfait" = $tmpl.indicative.imperfect
    "Futur" = $tmpl.indicative.future
    "Conditionnel" = $tmpl.conditional.present
  }
  foreach ($tenseName in $tenseMap.Keys) {
    $suffixes = $tenseMap[$tenseName]
    $result[$tenseName] = [ordered]@{
      "1s" = $radical + (Get-SuffixText $suffixes[0])
      "2s" = $radical + (Get-SuffixText $suffixes[1])
      "3s" = $radical + (Get-SuffixText $suffixes[2])
      "1p" = $radical + (Get-SuffixText $suffixes[3])
      "2p" = $radical + (Get-SuffixText $suffixes[4])
      "3p" = $radical + (Get-SuffixText $suffixes[5])
    }
  }

  # Passe compose: auxiliary present + past participle. Singular persons use
  # the masculine singular participle; for etre-verbs the plural persons need
  # the masculine plural variant instead, since the participle agrees in
  # number with the subject there (avoir-verbs never agree, so this is a
  # no-op for them -- both variants are the same participle).
  $isEtreVerb = $etreVerbs -contains $infinitive
  $participleSing = Get-Participle $infinitive
  $participlePlur = if ($isEtreVerb) { Get-ParticiplePlural $infinitive } else { $participleSing }

  $auxName = if ($isEtreVerb) { "etre" } else { "avoir" }
  $auxForms = $script:AUX_PRESENT[$auxName]
  $passeComposeKey = "Pass" + (CH 0x00E9) + " compos" + (CH 0x00E9)
  $result[$passeComposeKey] = [ordered]@{
    "1s" = "$($auxForms[0]) $participleSing"
    "2s" = "$($auxForms[1]) $participleSing"
    "3s" = "$($auxForms[2]) $participleSing"
    "1p" = "$($auxForms[3]) $participlePlur"
    "2p" = "$($auxForms[4]) $participlePlur"
    "3p" = "$($auxForms[5]) $participlePlur"
  }

  return $result
}

# Computed the same radical+suffix way as everything else, not hardcoded,
# so avoir/etre's own irregular present tense stays sourced from the dataset.
function Get-PresentTense($infinitive) {
  $entry = $verbsFr.$infinitive
  $tmpl = $conjFr.($entry.t)
  $radical = Get-Radical $infinitive $tmpl
  return $tmpl.indicative.present | ForEach-Object { $radical + (Get-SuffixText $_) }
}

$script:AUX_PRESENT = @{
  "avoir" = Get-PresentTense "avoir"
  "etre" = Get-PresentTense $etre
}

# Verb *selection* (which 100 verbs) is still hand-curated -- see README.
# Rank is not: it comes from summing each verb's actual inflected forms'
# frequencies in hermitdave/FrequencyWords (OpenSubtitles-derived,
# CC BY-SA 4.0). That list is raw wordform frequency, not lemma frequency,
# so every stored form is summed rather than looking up only the bare
# infinitive (which would understate verbs whose conjugated forms dominate
# usage far more than the infinitive itself does). See NOTES.md.
function Get-AllStrings($obj) {
  $result = New-Object System.Collections.Generic.List[string]
  if ($obj -is [string]) {
    if ($obj) { $result.Add($obj) }
  } elseif ($obj -is [System.Collections.IDictionary]) {
    # ",$result" prevents PowerShell from unwrapping a single-element list
    # return value back into a bare string (a well-known footgun here).
    foreach ($v in $obj.Values) { $result.AddRange((Get-AllStrings $v)) }
  }
  return ,$result
}

$freqTable = @{}
Get-Content -Encoding UTF8 -Path $freqPath | ForEach-Object {
  $parts = $_ -split ' '
  if ($parts.Count -eq 2) { $freqTable[$parts[0]] = [long]$parts[1] }
}

# Raw wordform frequency (unlike a proper lemma lexicon) can't distinguish
# homographs shared between different verbs -- summing every form silently
# credits a verb with another verb's occurrences when they share a spelling.
# Confirmed case: "suis" is both etre's 1s present ("je suis" = I am, by far
# the dominant real usage) and suivre's 1s present ("je suis" = I follow),
# and inflated suivre's rank to #6 -- implausible on its face, which is how
# this was caught; verified via raw_verbs_fr_freq.txt directly ("suis":
# 1,303,070 vs ~19,663 for all of suivre's other genuine forms combined).
# Not a general audit of all 100 verbs for this failure mode -- just this
# one confirmed instance. See NOTES.md.
$excludedFormsPerVerb = @{
  "suivre" = @("suis")
}

function Get-FrequencySum($infinitive, $forms) {
  $excluded = $excludedFormsPerVerb[$infinitive]
  $total = 0L
  foreach ($f in $forms) {
    if ($excluded -and ($excluded -contains $f.ToLower())) { continue }
    if ($freqTable.ContainsKey($f.ToLower())) { $total += $freqTable[$f.ToLower()] }
  }
  return $total
}

$unranked = New-Object System.Collections.Generic.List[object]
foreach ($infinitive in $verbList.Keys) {
  $forms = Get-FormsFor $infinitive
  $gerund = Get-PresentParticiple $infinitive
  $participle = Get-Participle $infinitive
  $allForms = (Get-AllStrings $forms)
  $allForms.Add($infinitive)
  $allForms.Add($gerund)
  $allForms.Add($participle)
  $unranked.Add([pscustomobject]@{
    infinitive = $infinitive
    english = $verbList[$infinitive]
    freq = Get-FrequencySum $infinitive $allForms
    gerund = $gerund
    participle = $participle
    forms = [ordered]@{ Indicatif = $forms }
  })
}
if (($unranked | Where-Object { $_.freq -eq 0 }).Count -gt 0) {
  Write-Warning "Zero frequency (no forms found in OpenSubtitles list), ranked last: $(($unranked | Where-Object { $_.freq -eq 0 } | ForEach-Object { $_.infinitive }) -join ', ')"
}

$verbsOut = New-Object System.Collections.Generic.List[object]
$rank = 0
# The curated 100 keep their frequency order (ranks 1-100); Essentials-only
# verbs follow, also by frequency, so they never enter Top 20/50/100.
$ordered = @($unranked | Where-Object { $extra -notcontains $_.infinitive } | Sort-Object -Property freq -Descending) +
           @($unranked | Where-Object { $extra -contains $_.infinitive } | Sort-Object -Property freq -Descending)
foreach ($v in $ordered) {
  $rank++
  $entry = [ordered]@{
    infinitive = $v.infinitive
    english = $v.english
    rank = $rank
  }
  if ($essentials.Contains($v.infinitive)) { $entry["essential"] = $essentials[$v.infinitive] }
  $entry["irregular"] = [bool](Test-IrregularFr $v.infinitive)
  $entry["gerund"] = $v.gerund
  $entry["participle"] = $v.participle
  $entry["forms"] = $v.forms
  $verbsOut.Add($entry)
}

$result = [ordered]@{
  generatedFrom = "conjugation-fr (Verbiste-derived, GPL-2.0) - forms computed from radical+template rules; ranked by summed inflected-form frequency from hermitdave/FrequencyWords (OpenSubtitles-derived, CC BY-SA 4.0)"
  verbs = $verbsOut
}

$json = $result | ConvertTo-Json -Depth 10 -Compress
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($outPath, $json, $utf8NoBom)

Write-Host "Wrote $($verbsOut.Count) verbs to $outPath"
