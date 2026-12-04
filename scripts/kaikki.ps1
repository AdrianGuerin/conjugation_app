# Shared helpers for reading English Wiktionary conjugation tables as extracted
# by kaikki.org (Wiktextract; Wiktionary data is CC BY-SA 4.0). Dot-source it:
#   . (Join-Path $PSScriptRoot "kaikki.ps1")
#
# Each verb is one file, raw_verbs_<lang>_kaikki/<verb>.jsonl (git-ignored),
# downloaded on first use from
#   https://kaikki.org/dictionary/<Language>/meaning/<c>/<cc>/<verb>.jsonl
# One JSON entry per line; the verb entry's "forms" hold the conjugation table
# as {form, tags[], source: "conjugation"}. Delete a file to download it again.

$script:KaikkiLanguages = @{ "es" = "Spanish"; "fr" = "French" }
# Tags never wanted: table bookkeeping, forms with pronouns attached, and
# periphrases like "avoir + past participle" (compound tenses are built in the
# build scripts instead).
# Spelled forms: a-z, Latin-1 letters (minus the multiplication and division
# signs) and the oe/ae ligatures, apostrophe, space, hyphen. IPA rows fail it.
$script:KaikkiSpelled = "^[a-z" + [char]0xC0 + "-" + [char]0xD6 + [char]0xD8 + "-" + [char]0xF6 + [char]0xF8 + "-" + [char]0xFF + [char]0x153 + [char]0xE6 + "' -]+$"
$script:KaikkiSkipTags = @("table-tags", "inflection-template", "combined-form", "multiword-construction")

function Get-KaikkiTable([string]$lang, [string]$verb) {
  $root = Split-Path -Parent $PSScriptRoot
  $dir = Join-Path $root "raw_verbs_$($lang)_kaikki"
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
  $path = Join-Path $dir "$verb.jsonl"
  if (-not (Test-Path -LiteralPath $path)) {
    # EscapeDataString gives the uppercase percent-encoding kaikki expects.
    $e = { param($s) [Uri]::EscapeDataString($s) }
    $url = "https://kaikki.org/dictionary/$($script:KaikkiLanguages[$lang])/meaning/" +
      (& $e $verb.Substring(0, 1)) + "/" + (& $e $verb.Substring(0, [Math]::Min(2, $verb.Length))) + "/" + (& $e $verb) + ".jsonl"
    Write-Host "Downloading $url"
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $path
  }
  foreach ($l in [System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8)) {
    $entry = $l | ConvertFrom-Json
    if ($entry.pos -ne "verb") { continue }
    $f = @($entry.forms | Where-Object { $_.source -eq "conjugation" })
    if ($f.Count) { return , $f }
  }
  throw "No conjugation table for '$verb' in $path"
}

# Spelled forms (not IPA) whose tags include all of $need and none of $not or
# the skip tags, in table order, without repeats. Some cells hold two
# spellings (payer: paye, paie).
function Find-KaikkiForms($table, [string[]]$need, [string[]]$not = @()) {
  $found = New-Object System.Collections.Generic.List[string]
  foreach ($f in $table) {
    $t = @($f.tags)
    $ok = $true
    foreach ($n in $need) { if ($t -notcontains $n) { $ok = $false; break } }
    if (-not $ok) { continue }
    foreach ($n in ($not + $script:KaikkiSkipTags)) { if ($t -contains $n) { $ok = $false; break } }
    # Spelled forms use Latin-1 letters (plus oe/ae ligatures); IPA rows don't.
    if ($ok -and $f.form -match $script:KaikkiSpelled -and -not $found.Contains([string]$f.form)) { $found.Add([string]$f.form) }
  }
  return , $found
}

# The first of those (or $null).
function Find-KaikkiForm($table, [string[]]$need, [string[]]$not = @()) {
  $all = Find-KaikkiForms $table $need $not
  if ($all.Count) { return $all[0] } else { return $null }
}

# The periphrasis row ("avoir + past participle"), for the auxiliary.
function Find-KaikkiPeriphrasis($table) {
  foreach ($f in $table) { if (@($f.tags) -contains "infinitive" -and @($f.tags) -contains "multiword-construction") { return [string]$f.form } }
  return $null
}
