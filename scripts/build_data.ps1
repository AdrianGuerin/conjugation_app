# Builds data/verbs.json from raw_verbs.csv for the curated starter verb list.
# Captures ALL moods/tenses found in the source for each chosen verb (not just
# the 5 simple-indicative tenses the v1 app drills) so future expansion to
# subjunctive/imperative/perfect tenses doesn't require re-processing the CSV.

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$csvPath = Join-Path $root "raw_verbs.csv"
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

$rows = Import-Csv -Path $csvPath -Encoding UTF8
$byVerb = [ordered]@{}

foreach ($v in $all) { $byVerb[$v] = [ordered]@{} }

foreach ($row in $rows) {
  if (-not $byVerb.Contains($row.infinitive)) { continue }

  $moodKey = $row.mood
  if (-not $byVerb[$row.infinitive].Contains($moodKey)) {
    $byVerb[$row.infinitive][$moodKey] = [ordered]@{}
  }

  $byVerb[$row.infinitive][$moodKey][$row.tense] = [ordered]@{
    "1s" = if ($row.form_1s) { $row.form_1s } else { $null }
    "2s" = if ($row.form_2s) { $row.form_2s } else { $null }
    "3s" = if ($row.form_3s) { $row.form_3s } else { $null }
    "1p" = if ($row.form_1p) { $row.form_1p } else { $null }
    "2p" = if ($row.form_2p) { $row.form_2p } else { $null }
    "3p" = if ($row.form_3p) { $row.form_3p } else { $null }
  }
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
  $firstRow = $rows | Where-Object { $_.infinitive -eq $v } | Select-Object -First 1
  if (-not $firstRow) {
    Write-Warning "No rows found for verb: $v"
    continue
  }
  $allForms = (Get-AllStrings $byVerb[$v])
  $allForms.Add($v)
  $allForms.Add($firstRow.gerund)
  $allForms.Add($firstRow.pastparticiple)
  $unranked.Add([pscustomobject]@{
    infinitive = $v
    english = $firstRow.infinitive_english
    freq = Get-FrequencySum $allForms
    gerund = $firstRow.gerund
    participle = $firstRow.pastparticiple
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
  generatedFrom = "fred-jehle-spanish-verbs (jehle_verb_database.csv); ranked by summed inflected-form frequency from hermitdave/FrequencyWords (OpenSubtitles-derived, CC BY-SA 4.0)"
  verbs = $verbList
}

$json = $result | ConvertTo-Json -Depth 10 -Compress
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($outPath, $json, $utf8NoBom)

Write-Host "Wrote $($verbList.Count) verbs to $outPath"
