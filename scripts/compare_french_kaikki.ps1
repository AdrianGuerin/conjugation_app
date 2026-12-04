# Compares the French data (data/verbs.french.json; built from Verbiste via
# conjugation-fr when this was written) with English Wiktionary's conjugation
# tables as extracted by kaikki.org (raw_verbs_fr_kaikki/, CC BY-SA 4.0), form
# by form: the 4 simple tenses, passe compose, present and past participles.
# Also compares the auxiliary (avoir/etre) and lists each verb's Wiktionary
# conjugation group next to the app's irregular flag.
#
# Usage: powershell -ExecutionPolicy Bypass -File scripts\compare_french_kaikki.ps1
# Writes compare_french_kaikki.txt (git-ignored).

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "kaikki.ps1")
$root = Split-Path -Parent $PSScriptRoot
$data = [System.IO.File]::ReadAllText((Join-Path $root "data\verbs.french.json"), [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$reportPath = Join-Path $root "compare_french_kaikki.txt"

$etre = [string][char]0x00EA + "tre"
$present = "Pr" + [char]0x00E9 + "sent"
$pc = "Pass" + [char]0x00E9 + " compos" + [char]0x00E9
$persons = [ordered]@{
  "1s" = @("first-person", "singular"); "2s" = @("second-person", "singular"); "3s" = @("third-person", "singular")
  "1p" = @("first-person", "plural"); "2p" = @("second-person", "plural"); "3p" = @("third-person", "plural")
}
$tenses = [ordered]@{
  $present = @("indicative", "present"); "Imparfait" = @("indicative", "imperfect")
  "Futur" = @("indicative", "future"); "Conditionnel" = @("conditional")
}
$aux = @{}
foreach ($a in @("avoir", $etre)) {
  $t = Get-KaikkiTable "fr" $a
  $aux[$a] = @($persons.Keys | ForEach-Object { Find-KaikkiForm $t (@("indicative", "present") + $persons[$_]) })
}

$diffs = New-Object System.Collections.Generic.List[string]
$info = New-Object System.Collections.Generic.List[string]
$checked = 0
function Compare-Cell($verb, $where, $old, $new) {
  $script:checked++
  if ([string]$old -ne [string]$new) { $script:diffs.Add("$verb`t$where`t$old`t$new") }
}

foreach ($v in $data.verbs) {
  $inf = $v.infinitive
  $t = Get-KaikkiTable "fr" $inf
  $part = Find-KaikkiForm $t @("participle", "past")
  Compare-Cell $inf "present participle" $v.gerund (Find-KaikkiForm $t @("participle", "present"))
  Compare-Cell $inf "past participle" $v.participle $part
  foreach ($tn in $tenses.Keys) {
    foreach ($k in $persons.Keys) {
      Compare-Cell $inf "$tn / $k" $v.forms.Indicatif.$tn.$k (Find-KaikkiForm $t ($tenses[$tn] + $persons[$k]) @("subjunctive", "imperative"))
    }
  }
  # Auxiliary: what the app uses (from its passe compose) vs Wiktionary's periphrasis row.
  $appAux = if ($v.forms.Indicatif.$pc."1s" -like "suis *") { $etre } else { "avoir" }
  $peri = Find-KaikkiPeriphrasis $t
  $wikiAux = if ($peri -like "$etre*") { $etre } elseif ($peri -like "avoir*") { "avoir" } else { "?" }
  if ($peri -notmatch "^(avoir|$etre) \+ past participle$") { $info.Add("$inf auxiliary row: '$peri'") }
  if ($appAux -ne $wikiAux) { $diffs.Add("$inf`tauxiliary`t$appAux`t$wikiAux ($peri)") }
  $i = 0
  foreach ($k in $persons.Keys) {
    $p = if ($appAux -eq $etre -and $k -like "*p") { if ($part -match "[sx]$") { $part } else { $part + "s" } } else { $part }
    Compare-Cell $inf "$pc / $k" $v.forms.Indicatif.$pc.$k "$($aux[$appAux][$i]) $p"
    $i++
  }
  $groups = @()
  foreach ($l in [System.IO.File]::ReadAllLines((Join-Path $root "raw_verbs_fr_kaikki\$inf.jsonl"), [System.Text.Encoding]::UTF8)) {
    $e = $l | ConvertFrom-Json
    if ($e.pos -eq "verb") { $groups += @($e.categories | Where-Object { $_ -match "group verbs|irregular" }) }
  }
  $info.Add("$inf`tirregular=$($v.irregular)`t$((@($groups | Select-Object -Unique)) -join '; ')")
}

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("Verbs: $($data.verbs.Count); forms compared: $checked; different: $($diffs.Count)")
$lines.Add("")
$lines.Add("verb`twhere`tVerbiste`tkaikki")
$lines.AddRange($diffs)
$lines.Add("")
$lines.AddRange($info)
[System.IO.File]::WriteAllLines($reportPath, $lines, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Full list: $reportPath"
