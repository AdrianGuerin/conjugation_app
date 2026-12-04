# Builds data/verbs.json from English Wiktionary's conjugation tables, as
# extracted by kaikki.org (raw_verbs_es_kaikki/, downloaded on first use by
# scripts/kaikki.ps1; CC BY-SA 4.0), for the curated verb list.
# Stores every mood/tense (not just the 5 indicative tenses the app drills) so
# adding subjunctive/imperative/perfect drills needs no new data.
# (Until 2026-12-04 this read Fred Jehle's database, raw_verbs.csv, which is
# CC BY-NC-SA: non-commercial.)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$outPath = Join-Path $root "data\verbs.json"
$freqPath = Join-Path $root "raw_verbs_es_freq.txt"

# Verb *selection* (which 100 verbs) is still hand-curated from general
# knowledge -- see README. Rank is not: it comes from summing each verb's
# actual inflected forms' frequencies in hermitdave/FrequencyWords
# (OpenSubtitles-derived, CC BY-SA 4.0). That list is raw wordform frequency,
# not lemma frequency (unlike Italian's LeFFI/COLFIS source, which is a
# proper lemma lexicon) -- looking up only the bare infinitive would
# understate verbs whose conjugated forms dominate usage far more than the
# infinitive itself does, so every stored form (all moods/tenses this script
# captures, not just the 5 the app drills, plus gerund/participle) is summed
# instead. See NOTES.md.
$curated = @(
  "ser","estar","tener","hacer","ir","poder","decir","querer","poner","saber",
  "ver","dar","venir","salir","llegar","pasar","deber","parecer","quedar","creer",
  "hablar","llevar","dejar","seguir","encontrar","llamar","pensar","volver","tomar","conocer",
  "vivir","sentir","mirar","contar","empezar","esperar","buscar","entrar","trabajar","escribir",
  "perder","entender","pedir","recordar","comer","leer","traer",("o" + [char]0x00ED + "r"),"jugar","abrir",
  "necesitar","gustar","acabar","morir","nacer","cerrar","mostrar","aparecer","terminar","comenzar",
  "servir","sacar","dormir","olvidar","aprender","subir","bajar","romper","correr","andar",
  "cortar","tirar","enviar","tocar","ganar","cumplir","ofrecer","suponer","faltar","importar",
  "resultar","presentar","crear","establecer","incluir","continuar","permitir","lograr","explicar","conseguir",
  "formar","tratar","producir","ocurrir","significar","convertir","mantener","desarrollar","utilizar",("a" + [char]0x00F1 + "adir")
)

# "Essentials" verbs (scripts/essentials_es.tsv: infinitive<TAB>tier 1-3, taken
# from the flashcard app's Essentials deck, minus phrases and reflexives).
# Those already in the curated 100 just get an `essential` tier on their
# entry. The rest are appended AFTER the 100, ranked 101+, so Top 20/50/100
# are unchanged and the "Essentials" set is simply `essential` is set.
$essentials = [ordered]@{}
Get-Content -Encoding UTF8 -Path (Join-Path $PSScriptRoot "essentials_es.tsv") | ForEach-Object {
  $p = $_ -split "`t"
  if ($p.Count -ge 2) { $essentials[$p[0]] = [int]$p[1] }
}
$extra = @($essentials.Keys | Where-Object { $curated -notcontains $_ })
$all = @($curated) + $extra

# English glosses: our own, one per verb (scripts/english_es.tsv).
$english = @{}
Get-Content -Encoding UTF8 -Path (Join-Path $PSScriptRoot "english_es.tsv") | ForEach-Object {
  $p = $_ -split "`t"
  if ($p.Count -ge 2) { $english[$p[0]] = $p[1] }
}
foreach ($v in $all) { if (-not $english.ContainsKey($v)) { throw "Verb '$v' needs an English gloss in scripts/english_es.tsv" } }

# --- Conjugations from kaikki.org -----------------------------------------
# raw_verbs_es_kaikki/<verb>.jsonl (downloaded on first use by scripts/kaikki.ps1): one JSON
# entry per line; the verb entry's "forms" hold Wiktionary's es-conj table as
# {form, tags[]} with source "conjugation". Skipped: vos forms ("vos-form"),
# the -se imperfect subjunctive ("imperfect-se"; the app stores the -ra one)
# and forms with pronouns attached ("combined-form"). Compound tenses are
# haber + the masculine singular past participle. Checked form by form
# against the previous source (Jehle) with scripts/compare_spanish_kaikki.ps1.
. (Join-Path $PSScriptRoot "kaikki.ps1")
# Spanish-only skips, on top of the helper's: voseo and the -se imperfect subjunctive.
$esSkip = @("vos-form", "imperfect-se")
function Read-KaikkiTable([string]$inf) { return , (Get-KaikkiTable "es" $inf) }
function Find-Form($table, [string[]]$need, [string[]]$not = @()) { return Find-KaikkiForm $table $need ($not + $esSkip) }

$pretK = "Pret" + [string][char]0x00E9 + "rito"
$personTags = [ordered]@{
  "1s" = @("first-person", "singular"); "2s" = @("second-person", "singular"); "3s" = @("third-person", "singular")
  "1p" = @("first-person", "plural"); "2p" = @("second-person", "plural"); "3p" = @("third-person", "plural")
}
# Imperative: 2s tu, 3s usted, 1p nosotros, 2p vosotros, 3p ustedes (no 1s).
$impTags = [ordered]@{
  "1s" = $null; "2s" = @("second-person", "singular"); "3s" = @("formal", "singular")
  "1p" = @("first-person", "plural"); "2p" = @("second-person", "plural"); "3p" = @("formal", "plural")
}
# mood, tense, tags (same order as the app's data has always had)
$simpleTenses = @(
  @("Indicativo", "Presente", @("indicative", "present")),
  @("Indicativo", "Futuro", @("indicative", "future")),
  @("Indicativo", "Imperfecto", @("indicative", "imperfect")),
  @("Indicativo", $pretK, @("indicative", "preterite")),
  @("Indicativo", "Condicional", @("conditional"))
)
$compoundInd = @(
  @(($pretK + " perfecto"), @("indicative", "present")),
  @("Futuro perfecto", @("indicative", "future")),
  @("Pluscuamperfecto", @("indicative", "imperfect")),
  @(($pretK + " anterior"), @("indicative", "preterite")),
  @("Condicional perfecto", @("conditional"))
)
$subjSimple = @(
  @("Presente", @("subjunctive", "present")),
  @("Imperfecto", @("subjunctive", "imperfect")),
  @("Futuro", @("subjunctive", "future"))
)
$compoundSubj = @(
  @(($pretK + " perfecto"), @("subjunctive", "present")),
  @("Futuro perfecto", @("subjunctive", "future")),
  @("Pluscuamperfecto", @("subjunctive", "imperfect"))
)
# Verbs used in the third person only: the other persons are left empty, as
# the app has always had them (Wiktionary lists every person).
$thirdPersonOnly = @("ocurrir")

$haberTable = Read-KaikkiTable "haber"
$notInd = @("subjunctive", "imperative"); $notSubj = @("imperative")

function Get-Cell($table, $need, $not, $only3) {
  $cell = [ordered]@{}
  foreach ($k in $personTags.Keys) {
    $cell[$k] = if ($only3 -and $k -notlike "3*") { $null } else { Find-Form $table ($need + $personTags[$k]) $not }
  }
  return $cell
}
function Get-CompoundCell($need, $not, $participle, $only3) {
  $cell = [ordered]@{}
  foreach ($k in $personTags.Keys) {
    $aux = Find-Form $haberTable ($need + $personTags[$k]) $not
    $cell[$k] = if ($only3 -and $k -notlike "3*") { $null } elseif ($aux) { "$aux $participle" } else { $null }
  }
  return $cell
}

$byVerb = [ordered]@{}
$extraInfo = @{}
foreach ($v in $all) {
  $table = Read-KaikkiTable $v
  $only3 = $thirdPersonOnly -contains $v
  $participle = Find-Form $table @("participle", "masculine", "singular")
  $gerund = Find-Form $table @("gerund")
  if (-not $participle -or -not $gerund) { throw "No gerund/participle for '$v'" }
  $ind = [ordered]@{}
  foreach ($t in $simpleTenses) { $ind[$t[1]] = Get-Cell $table $t[2] $notInd $only3 }
  foreach ($t in $compoundInd) { $ind[$t[0]] = Get-CompoundCell $t[1] $notInd $participle $only3 }
  $subj = [ordered]@{}
  foreach ($t in $subjSimple) { $subj[$t[0]] = Get-Cell $table $t[1] $notSubj $only3 }
  foreach ($t in $compoundSubj) { $subj[$t[0]] = Get-CompoundCell $t[1] $notSubj $participle $only3 }
  $impPos = [ordered]@{}; $impNeg = [ordered]@{}
  foreach ($k in $impTags.Keys) {
    if (-not $impTags[$k] -or ($only3 -and $k -notlike "3*")) { $impPos[$k] = $null; $impNeg[$k] = $null; continue }
    $impPos[$k] = Find-Form $table (@("imperative") + $impTags[$k]) @("negative")
    $neg = Find-Form $table (@("imperative", "negative") + $impTags[$k])
    $impNeg[$k] = if ($neg) { "no $neg" } else { $null }
  }
  $byVerb[$v] = [ordered]@{
    "Indicativo" = $ind
    "Subjuntivo" = $subj
    "Imperativo Afirmativo" = [ordered]@{ "Presente" = $impPos }
    "Imperativo Negativo" = [ordered]@{ "Presente" = $impNeg }
  }
  $extraInfo[$v] = @{ gerund = $gerund; participle = $participle }
}

# Recursively collects every leaf string value out of the nested
# mood -> tense -> person structure, so every inflected form gets counted
# (not just the 5 tenses the app actively drills).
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

function Get-FrequencySum($forms) {
  $total = 0L
  foreach ($f in $forms) {
    $key = $f.ToLower()
    if ($freqTable.ContainsKey($key)) { $total += $freqTable[$key] }
  }
  return $total
}

# --- Irregular flag -------------------------------------------------------
# A verb is irregular if any drilled form (the five indicative tenses, gerund
# or participle) differs from what the regular -ar/-er/-ir pattern would give,
# ignoring accent marks and ignoring pure spelling adjustments that keep the
# sound (-car/-gar/-zar before e, -ger/-gir/-guir/-cer/-cir before o, i->y
# between vowels as in leer/creer). So pagar, buscar, leer, escoger stay
# regular, while stem-changers (pensar), -zco verbs (conocer), -uir verbs and
# everything with an irregular stem (tener) are irregular.
$script:pretKey = "Pret" + [string][char]0x00E9 + "rito"
function Remove-Accents([string]$s) {
  $n = $s.Normalize([System.Text.NormalizationForm]::FormD)
  $sb = New-Object System.Text.StringBuilder
  foreach ($c in $n.ToCharArray()) {
    if ([System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) { [void]$sb.Append($c) }
  }
  return $sb.ToString()
}

function Get-RegularEs([string]$inf) {
  $f = Remove-Accents $inf
  $kind = $f.Substring($f.Length - 2)
  $stem = $f.Substring(0, $f.Length - 2)
  $last = if ($stem.Length -gt 0) { $stem.Substring($stem.Length - 1) } else { "" }
  $vowelStem = ($last -ne "") -and "aeiou".Contains($last)
  $reg = @{}
  if ($kind -eq "ar") {
    $reg["Presente"] = @("o","as","a","amos","ais","an") | ForEach-Object { $stem + $_ }
    $reg["Imperfecto"] = @("aba","abas","aba","abamos","abais","aban") | ForEach-Object { $stem + $_ }
    $pret = @("e","aste","o","amos","asteis","aron") | ForEach-Object { $stem + $_ }
    if ($stem.EndsWith("c")) { $pret[0] = $stem.Substring(0, $stem.Length - 1) + "que" }
    elseif ($stem.EndsWith("g")) { $pret[0] = $stem + "ue" }
    elseif ($stem.EndsWith("z")) { $pret[0] = $stem.Substring(0, $stem.Length - 1) + "ce" }
    $reg[$script:pretKey] = $pret
    $reg["_gerund"] = $stem + "ando"
    $reg["_participle"] = $stem + "ado"
  } else {
    $pres1 = if ($kind -eq "er") { @("o","es","e","emos","eis","en") } else { @("o","es","e","imos","is","en") }
    $pres = $pres1 | ForEach-Object { $stem + $_ }
    if ($stem.EndsWith("g")) { $pres[0] = $stem.Substring(0, $stem.Length - 1) + "jo" }
    elseif ($stem.EndsWith("gu")) { $pres[0] = $stem.Substring(0, $stem.Length - 1) + "o" }
    elseif ($stem.Length -ge 2 -and $stem.EndsWith("c") -and -not ("aeiou".Contains($stem.Substring($stem.Length - 2, 1)))) { $pres[0] = $stem.Substring(0, $stem.Length - 1) + "zo" }
    $reg["Presente"] = $pres
    $reg["Imperfecto"] = @("ia","ias","ia","iamos","iais","ian") | ForEach-Object { $stem + $_ }
    $pret = @("i","iste","io","imos","isteis","ieron") | ForEach-Object { $stem + $_ }
    $ger = $stem + "iendo"
    if ($vowelStem) { $pret[2] = $stem + "yo"; $pret[5] = $stem + "yeron"; $ger = $stem + "yendo" }
    $reg[$script:pretKey] = $pret
    $reg["_gerund"] = $ger
    $reg["_participle"] = $stem + "ido"
  }
  $reg["Futuro"] = @("e","as","a","emos","eis","an") | ForEach-Object { $f + $_ }
  $reg["Condicional"] = @("ia","ias","ia","iamos","iais","ian") | ForEach-Object { $f + $_ }
  return $reg
}

function Test-IrregularEs([string]$inf, $moodForms, [string]$gerund, [string]$participle) {
  $reg = Get-RegularEs $inf
  $keys = @("1s","2s","3s","1p","2p","3p")
  foreach ($tense in @("Presente",$script:pretKey,"Imperfecto","Futuro","Condicional")) {
    $cell = $moodForms[$tense]
    for ($i = 0; $i -lt 6; $i++) {
      $actual = [string]$cell[$keys[$i]]
      if ($actual -eq "") { continue } # impersonal verbs have no form here
      if ((Remove-Accents $actual) -ne $reg[$tense][$i]) { return $true }
    }
  }
  if ((Remove-Accents $gerund) -ne $reg["_gerund"]) { return $true }
  if ((Remove-Accents $participle) -ne $reg["_participle"]) { return $true }
  return $false
}

$unranked = New-Object System.Collections.Generic.List[object]

foreach ($v in $all) {
  $info = $extraInfo[$v]
  $allForms = (Get-AllStrings $byVerb[$v])
  $allForms.Add($v)
  $allForms.Add($info.gerund)
  $allForms.Add($info.participle)
  $unranked.Add([pscustomobject]@{
    infinitive = $v
    english = $english[$v]
    freq = Get-FrequencySum $allForms
    gerund = $info.gerund
    participle = $info.participle
    forms = $byVerb[$v]
    isExtra = ($extra -contains $v)
  })
}
if (($unranked | Where-Object { $_.freq -eq 0 }).Count -gt 0) {
  Write-Warning "Zero frequency (no forms found in OpenSubtitles list), ranked last: $(($unranked | Where-Object { $_.freq -eq 0 } | ForEach-Object { $_.infinitive }) -join ', ')"
}

$verbList = New-Object System.Collections.Generic.List[object]
$rank = 0
# The curated 100 keep their frequency order (ranks 1-100). Essentials-only
# verbs follow, also by frequency, so they never enter Top 20/50/100.
$ordered = @($unranked | Where-Object { -not $_.isExtra } | Sort-Object -Property freq -Descending) +
           @($unranked | Where-Object { $_.isExtra } | Sort-Object -Property freq -Descending)
foreach ($v in $ordered) {
  $rank++
  $entry = [ordered]@{
    infinitive = $v.infinitive
    english = $v.english
    rank = $rank
  }
  if ($essentials.Contains($v.infinitive)) { $entry["essential"] = $essentials[$v.infinitive] }
  $entry["irregular"] = [bool](Test-IrregularEs $v.infinitive $v.forms["Indicativo"] $v.gerund $v.participle)
  $entry["gerund"] = $v.gerund
  $entry["participle"] = $v.participle
  $entry["forms"] = $v.forms
  $verbList.Add($entry)
}

$result = [ordered]@{
  generatedFrom = "English Wiktionary conjugation tables via kaikki.org (Wiktextract), CC BY-SA 4.0; English glosses our own; ranked by summed inflected-form frequency from hermitdave/FrequencyWords (OpenSubtitles-derived, CC BY-SA 4.0)"
  verbs = $verbList
}

$json = $result | ConvertTo-Json -Depth 10 -Compress
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($outPath, $json, $utf8NoBom)

Write-Host "Wrote $($verbList.Count) verbs to $outPath"
