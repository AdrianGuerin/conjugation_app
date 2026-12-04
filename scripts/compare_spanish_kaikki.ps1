# Compares the Spanish data (data/verbs.json; built from Fred Jehle's database when
# this was written, from kaikki.org since 2026-12-04)
# with the conjugation tables of English Wiktionary as extracted by kaikki.org
# (raw_verbs_es_kaikki/<verb>.jsonl, CC BY-SA 4.0), form by form, for every
# verb, mood, tense and person the app stores.
#
# Each .jsonl line is one Wiktionary entry; the verb entry's "forms" list holds
# the es-conj table as {form, tags[], source: "conjugation"}. Notes on the mapping:
#   - vos forms carry the tag "vos-form" and are skipped; tu is the other
#     second-person singular form.
#   - Imperfect subjunctive: the -ra form; -se forms carry "imperfect-se".
#   - Imperative usted/ustedes carry "formal"; forms with pronouns attached
#     carry "combined-form" and are skipped.
#   - Compound tenses are built from haber's forms + the masculine singular past
#     participle, the same as the app shows.
#
# Usage: powershell -ExecutionPolicy Bypass -File scripts\compare_spanish_kaikki.ps1
# Writes the full list of differences to compare_spanish_kaikki.txt (git-ignored).

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$kDir = Join-Path $root "raw_verbs_es_kaikki"
$jsonPath = Join-Path $root "data\verbs.json"
$reportPath = Join-Path $root "compare_spanish_kaikki.txt"

$pret = "Pret" + [char]0x00E9 + "rito"
$data = [System.IO.File]::ReadAllText($jsonPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$skip = @("vos-form", "combined-form", "imperfect-se", "table-tags", "inflection-template")

# verb -> list of conjugation-table forms (first verb entry that has one)
$kk = @{}
$notes = New-Object System.Collections.Generic.List[string]
foreach ($inf in (@($data.verbs | ForEach-Object { $_.infinitive }) + "haber")) {
  $path = Join-Path $kDir "$inf.jsonl"
  if (-not (Test-Path -LiteralPath $path)) { continue }
  $tables = @()
  foreach ($l in [System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8)) {
    $e = $l | ConvertFrom-Json
    if ($e.pos -ne "verb") { continue }
    $f = @($e.forms | Where-Object { $_.source -eq "conjugation" })
    if ($f.Count) { $tables += , $f }
  }
  if ($tables.Count -gt 1) { $notes.Add("$inf has $($tables.Count) verb entries with tables; using the first") }
  if ($tables.Count) { $kk[$inf] = $tables[0] }
}

# First form whose tags include all of $need and none of $not (plus the global skips).
function Find($inf, [string[]]$need, [string[]]$not = @()) {
  if (-not $kk.ContainsKey($inf)) { return $null }
  foreach ($f in $kk[$inf]) {
    $t = @($f.tags)
    $ok = $true
    foreach ($n in $need) { if ($t -notcontains $n) { $ok = $false; break } }
    if (-not $ok) { continue }
    foreach ($n in ($not + $skip)) { if ($t -contains $n) { $ok = $false; break } }
    if ($ok) { return $f.form }
  }
  return $null
}

$persons = [ordered]@{
  "1s" = @("first-person", "singular"); "2s" = @("second-person", "singular"); "3s" = @("third-person", "singular")
  "1p" = @("first-person", "plural"); "2p" = @("second-person", "plural"); "3p" = @("third-person", "plural")
}
# imperative: tu, usted, nosotros, vosotros, ustedes
$impPersons = [ordered]@{
  "2s" = @("second-person", "singular"); "3s" = @("formal", "singular"); "1p" = @("first-person", "plural")
  "2p" = @("second-person", "plural"); "3p" = @("formal", "plural")
}

$simple = @(
  @("Indicativo", "Presente", @("indicative", "present")),
  @("Indicativo", "Imperfecto", @("indicative", "imperfect")),
  @("Indicativo", $pret, @("indicative", "preterite")),
  @("Indicativo", "Futuro", @("indicative", "future")),
  @("Indicativo", "Condicional", @("conditional")),
  @("Subjuntivo", "Presente", @("subjunctive", "present")),
  @("Subjuntivo", "Imperfecto", @("subjunctive", "imperfect")),
  @("Subjuntivo", "Futuro", @("subjunctive", "future"))
)
$compound = @(
  @("Indicativo", ($pret + " perfecto"), @("indicative", "present")),
  @("Indicativo", "Pluscuamperfecto", @("indicative", "imperfect")),
  @("Indicativo", ($pret + " anterior"), @("indicative", "preterite")),
  @("Indicativo", "Futuro perfecto", @("indicative", "future")),
  @("Indicativo", "Condicional perfecto", @("conditional")),
  @("Subjuntivo", ($pret + " perfecto"), @("subjunctive", "present")),
  @("Subjuntivo", "Pluscuamperfecto", @("subjunctive", "imperfect")),
  @("Subjuntivo", "Futuro perfecto", @("subjunctive", "future"))
)

$drilled = @("Indicativo|Presente", "Indicativo|$pret", "Indicativo|Imperfecto", "Indicativo|Futuro", "Indicativo|Condicional")
$diffs = New-Object System.Collections.Generic.List[object]
$checked = 0; $drilledChecked = 0
$missingVerbs = New-Object System.Collections.Generic.List[string]

function Compare-Cell($verb, $mood, $tense, $person, $jehle, $kaikki) {
  $script:checked++
  $isDrilled = ($drilled -contains "$mood|$tense") -or $mood -eq "-"
  if ($isDrilled) { $script:drilledChecked++ }
  $a = if ($jehle) { [string]$jehle } else { "" }
  $b = if ($kaikki) { [string]$kaikki } else { "" }
  if ($a -ne $b) {
    $script:diffs.Add([pscustomobject]@{ verb = $verb; where = "$mood / $tense / $person"; jehle = $a; kaikki = $b; drilled = $isDrilled })
  }
}

foreach ($v in $data.verbs) {
  $inf = $v.infinitive
  if (-not $kk.ContainsKey($inf)) { $missingVerbs.Add($inf); continue }
  $part = Find $inf @("participle", "masculine", "singular")
  Compare-Cell $inf "-" "-" "gerund" $v.gerund (Find $inf @("gerund"))
  Compare-Cell $inf "-" "-" "participle" $v.participle $part
  foreach ($t in $simple) {
    $cell = $v.forms.($t[0]).($t[1])
    $not = if ($t[0] -eq "Indicativo") { @("subjunctive", "imperative") } else { @("imperative") }
    foreach ($k in $persons.Keys) { Compare-Cell $inf $t[0] $t[1] $k $cell.$k (Find $inf ($t[2] + $persons[$k]) $not) }
  }
  foreach ($t in $compound) {
    $cell = $v.forms.($t[0]).($t[1])
    $not = if ($t[0] -eq "Indicativo") { @("subjunctive", "imperative") } else { @("imperative") }
    foreach ($k in $persons.Keys) {
      $aux = Find "haber" ($t[2] + $persons[$k]) $not
      $built = if ($aux -and $part) { "$aux $part" } else { $null }
      Compare-Cell $inf $t[0] $t[1] $k $cell.$k $built
    }
  }
  foreach ($mood in @(@("Imperativo Afirmativo", @("imperative"), @("negative")), @("Imperativo Negativo", @("imperative", "negative"), @()))) {
    $cell = $v.forms.($mood[0]).Presente
    foreach ($k in $impPersons.Keys) {
      $f = Find $inf ($mood[1] + $impPersons[$k]) $mood[2]
      if ($f -and $mood[0] -eq "Imperativo Negativo") { $f = "no $f" }
      Compare-Cell $inf $mood[0] "Presente" $k $cell.$k $f
    }
  }
}

$drilledDiffs = @($diffs | Where-Object { $_.drilled })
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("Verbs: $($data.verbs.Count); not in kaikki: $($missingVerbs.Count) $($missingVerbs -join ', ')")
$lines.Add("Forms compared: $checked (drilled tenses, gerund, participle: $drilledChecked); different: $($diffs.Count) (drilled: $($drilledDiffs.Count))")
foreach ($n in $notes) { $lines.Add("Note: $n") }
$lines.Add("")
$lines.Add("verb`twhere`tJehle`tkaikki")
foreach ($d in ($diffs | Sort-Object -Property @{ Expression = { -not $_.drilled } }, verb)) {
  $lines.Add("$($d.verb)`t$($d.where)`t$($d.jehle)`t$($d.kaikki)")
}
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines($reportPath, $lines, $utf8NoBom)
Write-Host "Full list: $reportPath"
