# Compares the Spanish data (data/verbs.json; built from Fred Jehle's database when
# this was written, from kaikki.org since 2026-12-04)
# with UniMorph's Spanish paradigms (raw_verbs_es_unimorph.tsv, from
# github.com/unimorph/spa, English-Wiktionary-derived, CC BY-SA 3.0), form by
# form, for every verb, mood, tense and person the app stores.
#
# UniMorph line format: lemma <TAB> form <TAB> features, e.g.
#   hablar  hablo  V;IND;PRS;1;SG
# Notes on the mapping:
#   - tu: UniMorph lists the tu form first and the voseo form after it under the
#     same tags (hablas, then hablas-with-accent), so the FIRST 2;SG;INFM form is tu.
#   - vosotros = 2;PL (indicative, subjunctive) or 2;PL;INFM (imperative);
#     ustedes = 3;PL, or 2;PL;FORM in the imperative.
#   - Compound tenses are not in UniMorph: they are built from haber's UniMorph
#     forms + the masculine singular past participle, the same as the app shows.
#
# Usage: powershell -ExecutionPolicy Bypass -File scripts\compare_spanish_unimorph.ps1
# Writes the full list of differences to compare_spanish_unimorph.txt (git-ignored).

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$umPath = Join-Path $root "raw_verbs_es_unimorph.tsv"
$jsonPath = Join-Path $root "data\verbs.json"
$reportPath = Join-Path $root "compare_spanish_unimorph.txt"

$pret = "Pret" + [char]0x00E9 + "rito"
$data = [System.IO.File]::ReadAllText($jsonPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$verbs = @($data.verbs | ForEach-Object { $_.infinitive })
$want = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($v in $verbs) { [void]$want.Add($v) }
[void]$want.Add("haber")

# lemma -> features -> list of forms (in file order)
$um = @{}
$reader = New-Object System.IO.StreamReader($umPath, [System.Text.Encoding]::UTF8)
while ($null -ne ($line = $reader.ReadLine())) {
  $tab = $line.IndexOf("`t")
  if ($tab -lt 0) { continue }
  $lemma = $line.Substring(0, $tab)
  if (-not $want.Contains($lemma)) { continue }
  $p = $line.Split("`t")
  if (-not $um.ContainsKey($lemma)) { $um[$lemma] = @{} }
  if (-not $um[$lemma].ContainsKey($p[2])) { $um[$lemma][$p[2]] = New-Object System.Collections.Generic.List[string] }
  $um[$lemma][$p[2]].Add($p[1])
}
$reader.Close()

function First($lemma, $feat) {
  if (-not $um.ContainsKey($lemma)) { return $null }
  $l = $um[$lemma][$feat]
  if ($l) { return $l[0] } else { return $null }
}

# person key -> UniMorph person/number suffix, for indicative/subjunctive tenses
$persons = [ordered]@{ "1s" = "1;SG"; "2s" = "2;SG;INFM"; "3s" = "3;SG"; "1p" = "1;PL"; "2p" = "2;PL"; "3p" = "3;PL" }
# imperative: tu, usted, nosotros, vosotros, ustedes
$impPersons = [ordered]@{ "2s" = "2;SG;INFM"; "3s" = "2;SG;FORM"; "1p" = "1;PL"; "2p" = "2;PL;INFM"; "3p" = "2;PL;FORM" }

$simple = @(
  @("Indicativo", "Presente", "V;IND;PRS;"),
  @("Indicativo", "Imperfecto", "V;IND;PST;IPFV;"),
  @("Indicativo", $pret, "V;IND;PST;PFV;"),
  @("Indicativo", "Futuro", "V;IND;FUT;"),
  @("Indicativo", "Condicional", "V;COND;"),
  @("Subjuntivo", "Presente", "V;SBJV;PRS;"),
  @("Subjuntivo", "Imperfecto", "V;SBJV;PST;LGSPEC1;"),
  @("Subjuntivo", "Futuro", "V;SBJV;FUT;")
)
# compound tense -> haber's simple tense
$compound = @(
  @("Indicativo", ($pret + " perfecto"), "V;IND;PRS;"),
  @("Indicativo", "Pluscuamperfecto", "V;IND;PST;IPFV;"),
  @("Indicativo", ($pret + " anterior"), "V;IND;PST;PFV;"),
  @("Indicativo", "Futuro perfecto", "V;IND;FUT;"),
  @("Indicativo", "Condicional perfecto", "V;COND;"),
  @("Subjuntivo", ($pret + " perfecto"), "V;SBJV;PRS;"),
  @("Subjuntivo", "Pluscuamperfecto", "V;SBJV;PST;LGSPEC1;"),
  @("Subjuntivo", "Futuro perfecto", "V;SBJV;FUT;")
)

$drilled = @("Indicativo|Presente", "Indicativo|$pret", "Indicativo|Imperfecto", "Indicativo|Futuro", "Indicativo|Condicional")
$diffs = New-Object System.Collections.Generic.List[object]
$checked = 0; $drilledChecked = 0
$missingVerbs = New-Object System.Collections.Generic.List[string]

function Compare-Cell($verb, $mood, $tense, $person, $jehle, $unimorph) {
  $script:checked++
  $isDrilled = $drilled -contains "$mood|$tense"
  if ($isDrilled) { $script:drilledChecked++ }
  $a = if ($jehle) { [string]$jehle } else { "" }
  $b = if ($unimorph) { [string]$unimorph } else { "" }
  if ($a -ne $b) {
    $script:diffs.Add([pscustomobject]@{ verb = $verb; where = "$mood / $tense / $person"; jehle = $a; unimorph = $b; drilled = $isDrilled })
  }
}

foreach ($v in $data.verbs) {
  $inf = $v.infinitive
  if (-not $um.ContainsKey($inf)) { $missingVerbs.Add($inf); continue }
  $part = First $inf "V;V.PTCP;PST;MASC;SG"
  Compare-Cell $inf "-" "-" "gerund" $v.gerund (First $inf "V;V.CVB;PRS")
  Compare-Cell $inf "-" "-" "participle" $v.participle $part
  foreach ($t in $simple) {
    $cell = $v.forms.($t[0]).($t[1])
    foreach ($k in $persons.Keys) { Compare-Cell $inf $t[0] $t[1] $k $cell.$k (First $inf ($t[2] + $persons[$k])) }
  }
  foreach ($t in $compound) {
    $cell = $v.forms.($t[0]).($t[1])
    foreach ($k in $persons.Keys) {
      $aux = First "haber" ($t[2] + $persons[$k])
      $built = if ($aux -and $part) { "$aux $part" } else { $null }
      Compare-Cell $inf $t[0] $t[1] $k $cell.$k $built
    }
  }
  foreach ($mood in @(@("Imperativo Afirmativo", "V;POS;IMP;"), @("Imperativo Negativo", "V;NEG;IMP;"))) {
    $cell = $v.forms.($mood[0]).Presente
    foreach ($k in $impPersons.Keys) { Compare-Cell $inf $mood[0] "Presente" $k $cell.$k (First $inf ($mood[1] + $impPersons[$k])) }
  }
}

$drilledDiffs = @($diffs | Where-Object { $_.drilled -or $_.where -like "- / - /*" })
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("Verbs: $($data.verbs.Count); not in UniMorph: $($missingVerbs.Count) $($missingVerbs -join ', ')")
$lines.Add("Forms compared: $checked (drilled: $drilledChecked); different: $($diffs.Count) (drilled tenses, gerund or participle: $($drilledDiffs.Count))")
$lines.Add("")
$lines.Add("verb`twhere`tJehle`tUniMorph")
foreach ($d in ($diffs | Sort-Object -Property @{ Expression = { -not ($_.drilled -or $_.where -like '- / - /*') } }, verb)) {
  $lines.Add("$($d.verb)`t$($d.where)`t$($d.jehle)`t$($d.unimorph)")
}
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines($reportPath, $lines, $utf8NoBom)
$lines | Select-Object -First 3 | ForEach-Object { Write-Host $_ }
Write-Host "Full list: $reportPath"
