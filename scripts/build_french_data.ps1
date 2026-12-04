# Builds data/verbs.french.json from English Wiktionary's French conjugation
# tables, as extracted by kaikki.org (Wiktextract; CC BY-SA 4.0). Each verb's
# entry is downloaded on first use into raw_verbs_fr_kaikki/ (git-ignored) by
# scripts/kaikki.ps1. Forms are looked up verbatim from the tagged table.
# (Until 2026-12-04 this computed forms from Verbiste's templates, via
# gauthier-th/conjugation-fr, GPL-2.0; scripts/compare_french_kaikki.ps1
# compared the two before the switch. See NOTES.md.)
#
# Passe compose is built here as [auxiliary present tense] + [past
# participle]. Third person is drilled as bare "il"/"ils" rather than
# "il / elle" etc., specifically because the stored participle is masculine
# and would be wrong for "elle" in etre-verbs (e.g. "elle est allee", not
# "alle") -- offering the ambiguous label would be actively misleading here.
#
# "falloir" was in this list until a verification pass against Lefff caught
# it: falloir is impersonal (only exists as "il faut", no je/tu/nous/vous/ils
# form at all), but the per-pronoun drill structure was asking for one
# anyway. Replaced with "porter" (fully regular). See NOTES.md.

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "kaikki.ps1")

$root = Split-Path -Parent $PSScriptRoot
$outPath = Join-Path $root "data\verbs.french.json"
$freqPath = Join-Path $root "raw_verbs_fr_freq.txt"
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

# Regular = first group (-er, except aller and envoyer; spelling changes that
# keep the sound, as in manger, commencer, payer, acheter, appeler, repeter,
# nettoyer, still count as regular), second group (-ir with -issons, like
# finir), or the vendre type (-dre with -dons and a -du participle: attendre,
# perdre, repondre...). Everything else (third-group -ir/-re/-oir verbs,
# prendre, aller, envoyer, avoir, etre...) is irregular.
function Test-IrregularFr($infinitive, $forms, $participle) {
  $p1 = $forms[$script:presentKey]["1p"]
  if ($infinitive -like "*er" -and @("aller", "envoyer") -notcontains $infinitive) { return $false }
  if ($infinitive -like "*ir" -and $p1 -like "*issons") { return $false }
  if ($infinitive -like "*dre") {
    $stem = $infinitive.Substring(0, $infinitive.Length - 2)
    if ($p1 -eq ($stem + "ons") -and $participle -eq ($stem + "u")) { return $false }
  }
  return $true
}

$etreVerbs = @(
  "aller", "venir", "entrer", "sortir", "partir", "arriver", "rester", "tomber",
  "devenir", "revenir", "rentrer", "monter", "descendre", $naitre, "mourir"
)

# Where Wiktionary gives two spellings in one cell, which to keep (index into
# the cell's variants, in table order). payer: "paye" then "paie"; repeter
# future/conditional: the 1990 spelling "repeterai" (grave accent) then the
# traditional one (acute). The app keeps paie and the traditional spelling.
$variantChoice = @{ "payer" = 1; $repeter = 1 }

$script:presentKey = (CH 0x0050) + "r" + (CH 0x00E9) + "sent"
$personTags = [ordered]@{
  "1s" = @("first-person", "singular"); "2s" = @("second-person", "singular"); "3s" = @("third-person", "singular")
  "1p" = @("first-person", "plural"); "2p" = @("second-person", "plural"); "3p" = @("third-person", "plural")
}
$tenseTags = [ordered]@{
  $script:presentKey = @("indicative", "present")
  "Imparfait" = @("indicative", "imperfect")
  "Futur" = @("indicative", "future")
  "Conditionnel" = @("conditional")
}

function Get-Form($table, $infinitive, [string[]]$need, [string[]]$not = @()) {
  $all = Find-KaikkiForms $table $need $not
  if ($all.Count -eq 0) { throw "No form for $infinitive : $($need -join ',')" }
  $i = if ($variantChoice.ContainsKey($infinitive)) { [Math]::Min($variantChoice[$infinitive], $all.Count - 1) } else { 0 }
  return $all[$i]
}

function Get-PresentTense($infinitive) {
  $t = Get-KaikkiTable "fr" $infinitive
  return @($personTags.Keys | ForEach-Object { Get-Form $t $infinitive ($tenseTags[$script:presentKey] + $personTags[$_]) @("subjunctive", "imperative") })
}
$script:AUX_PRESENT = @{
  "avoir" = Get-PresentTense "avoir"
  "etre" = Get-PresentTense $etre
}

function Get-VerbData($infinitive) {
  $table = Get-KaikkiTable "fr" $infinitive
  $result = [ordered]@{}
  foreach ($tn in $tenseTags.Keys) {
    $cell = [ordered]@{}
    foreach ($k in $personTags.Keys) { $cell[$k] = Get-Form $table $infinitive ($tenseTags[$tn] + $personTags[$k]) @("subjunctive", "imperative") }
    $result[$tn] = $cell
  }
  $participle = Get-Form $table $infinitive @("participle", "past")
  $gerund = Get-Form $table $infinitive @("participle", "present")

  # Passe compose: auxiliary present + past participle. For etre-verbs the
  # plural persons take the masculine plural participle, since it agrees in
  # number with the subject ("nous sommes alles"); avoir-verbs never agree.
  # Which verbs take etre is our own list above: Wiktionary marks several of
  # them (partir, sortir, tomber, monter...) as taking either auxiliary.
  $isEtreVerb = $etreVerbs -contains $infinitive
  $participlePlur = if ($isEtreVerb -and $participle -notmatch "[sx]$") { $participle + "s" } else { $participle }
  $auxForms = $script:AUX_PRESENT[$(if ($isEtreVerb) { "etre" } else { "avoir" })]
  $cell = [ordered]@{}
  $i = 0
  foreach ($k in $personTags.Keys) {
    $cell[$k] = "$($auxForms[$i]) $(if ($k -like '*p') { $participlePlur } else { $participle })"
    $i++
  }
  $result["Pass" + (CH 0x00E9) + " compos" + (CH 0x00E9)] = $cell
  return @{ forms = $result; participle = $participle; gerund = $gerund }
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
  $vd = Get-VerbData $infinitive
  $forms = $vd.forms
  $gerund = $vd.gerund
  $participle = $vd.participle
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
  $entry["irregular"] = [bool](Test-IrregularFr $v.infinitive $v.forms.Indicatif $v.participle)
  $entry["gerund"] = $v.gerund
  $entry["participle"] = $v.participle
  $entry["forms"] = $v.forms
  $verbsOut.Add($entry)
}

$result = [ordered]@{
  generatedFrom = "English Wiktionary conjugation tables via kaikki.org (Wiktextract), CC BY-SA 4.0; English glosses our own; ranked by summed inflected-form frequency from hermitdave/FrequencyWords (OpenSubtitles-derived, CC BY-SA 4.0)"
  verbs = $verbsOut
}

$json = $result | ConvertTo-Json -Depth 10 -Compress
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($outPath, $json, $utf8NoBom)

Write-Host "Wrote $($verbsOut.Count) verbs to $outPath"
