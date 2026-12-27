# acp.psscriptanalyzer.ps1 - runs PSScriptAnalyzer for acp.review-scan.sh
# Usage: -File acp.psscriptanalyzer.ps1 LISTFILE OUTFILE. Exit 4: the module is not installed.
# Keep this file ASCII, and working in Windows PowerShell 5.1.
param([string]$ListFile, [string]$OutFile)

$ErrorActionPreference = 'Stop'
$module = Get-Module -ListAvailable -Name PSScriptAnalyzer | Sort-Object Version -Descending | Select-Object -First 1
if ($null -eq $module) { exit 4 }
Import-Module $module.Path

# Explicit settings: without them the module loads a settings file from the scanned project,
# and such a file can name rules that are code.
$settings = @{ IncludeRules = @(
    'PSAvoidUsingInvokeExpression', 'PSAvoidUsingEmptyCatchBlock',
    'PSAvoidUsingConvertToSecureStringWithPlainText', 'PSAvoidUsingPlainTextForPassword',
    'PSAvoidUsingUsernameAndPasswordParams', 'PSPossibleIncorrectComparisonWithNull',
    'PSPossibleIncorrectUsageOfAssignmentOperator', 'PSPossibleIncorrectUsageOfRedirectionOperator',
    'PSAvoidAssignmentToAutomaticVariable', 'PSAvoidUsingBrokenHashAlgorithms',
    'PSAvoidUsingAllowUnencryptedAuthentication', 'PSAvoidUsingComputerNameHardcoded',
    'PSUseDeclaredVarsMoreThanAssignments', 'PSReservedParams', 'PSReservedCmdletChar') }
$utf8 = New-Object System.Text.UTF8Encoding $false
$old = $PSVersionTable.PSVersion.Major -lt 6
$lines = New-Object System.Collections.Generic.List[string]
$index = 0
foreach ($path in [System.IO.File]::ReadAllLines($ListFile, $utf8)) {
    $index++
    $text = [System.IO.File]::ReadAllText($path, $utf8)
    # Reading these loads modules or assemblies that the scanned project names.
    # They can follow ";" or a comment, and a backtick or a comment can stand between the words.
    if ($text -match ('(?im)(?:^|[;{}]|#>)GAP*(?:usingGAP+(?:module|assembly)\b|configurationGAP+[\w$"''])' -replace 'GAP', '(?:\s|`|<#[\s\S]*?#>)')) {
        $lines.Add("$index`t0`tSKIPPED`t-`t-")
        continue
    }
    if ([string]::IsNullOrWhiteSpace($text)) { continue }
    foreach ($item in @(Invoke-ScriptAnalyzer -ScriptDefinition $text -Settings $settings)) {
        $severity = [string]$item.Severity
        if ($severity -eq 'ParseError') {
            if ($item.RuleName -match 'NotFound') { continue }
            if ($old) {
                if ($text -match '(?im)^\s*#requires\b.*(-PSEdition\s+Core|-Version\s+[67])') { continue }
                $severity = 'ParseError51'
            }
        }
        $message = ([string]$item.Message) -replace '\s+', ' '
        $lines.Add("$index`t$($item.Line)`t$($item.RuleName)`t$severity`t$message")
    }
}
[System.IO.File]::WriteAllLines($OutFile, $lines, $utf8)
exit 0
