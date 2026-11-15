param([ValidateSet('tb_rtype', 'tb_branch', 'tb_jal', 'tb_jalr', 'tb_load', 'tb_store')][string]$Testbench = 'tb_rtype')
$ErrorActionPreference = 'Stop'
# Run in a temporary ASCII directory: some Questa versions reject Chinese library paths.
$project = Split-Path -Parent $PSScriptRoot
$testRun = Join-Path ([IO.Path]::GetTempPath()) ('cpu-rtype-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRun | Out-Null
Get-ChildItem -LiteralPath $project -Filter '*.v' | Copy-Item -Destination $testRun
Copy-Item -LiteralPath (Join-Path $PSScriptRoot ($Testbench + '.sv')) -Destination $testRun
foreach ($image in @('simple_inst.hex', 'simple_data.hex')) {
    Copy-Item -LiteralPath (Join-Path $project "images/$image") -Destination $testRun
}
Push-Location $testRun
try {
    & vlib work
    if ($LASTEXITCODE -ne 0) { throw 'vlib failed' }
    & vlog -sv alu.v controller.v cpu.v dram.v irom.v pc.v rf.v ($Testbench + '.sv')
    if ($LASTEXITCODE -ne 0) { throw 'Compilation failed' }
    $output = & vsim -c ('work.' + $Testbench) -do 'run -all; quit -f' 2>&1 | Out-String
    Write-Output $output
    $passMarker = switch ($Testbench) {
        'tb_branch' { 'ALL BRANCH TESTS PASSED: 19' }
        'tb_jal' { 'ALL JAL TESTS PASSED: 9' }
        'tb_jalr' { 'ALL JALR TESTS PASSED: 9' }
        'tb_load' { 'ALL LOAD TESTS PASSED: 15' }
        'tb_store' { 'ALL STORE TESTS PASSED: 9' }
        default { 'ALL R/I/U TESTS PASSED: 52' }
    }
    if ($LASTEXITCODE -ne 0 -or $output -match '\*\* (Fatal|Error)' -or
        $output -notmatch $passMarker) {
        throw "$Testbench simulation failed; inspect the transcript above"
    }
} finally {
    Pop-Location
    Write-Output "Simulation files retained at: $testRun"
}
