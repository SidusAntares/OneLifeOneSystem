param(
    [Parameter(Mandatory=$true)][string]$TestDirectory,
    [string[]]$Tests = @('simple'),
    [int]$MaxCycles = 200000
)
$ErrorActionPreference='Stop'
$project=Split-Path -Parent $PSScriptRoot
$sourceTests=(Resolve-Path -LiteralPath $TestDirectory).Path
$run=Join-Path ([IO.Path]::GetTempPath()) ('cpu-teacher-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
Get-ChildItem -LiteralPath $project -Filter '*.v' | Copy-Item -Destination $run
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'tb_teacher.sv') -Destination $run
$files=if($Tests -contains 'all') {
    Get-ChildItem -LiteralPath $sourceTests -Filter '*-riscv32-nemu.elf' |
        Sort-Object @{Expression={if($_.Name -like 'simple-*'){0}else{1}}},Name
} else {
    foreach($name in $Tests) { Get-Item -LiteralPath (Join-Path $sourceTests ($name+'-riscv32-nemu.elf')) }
}
$results=@()
Push-Location $run
try {
    & vlib work
    if($LASTEXITCODE -ne 0){throw 'vlib failed'}
    & vlog -sv alu.v controller.v cpu.v dram.v irom.v pc.v rf.v tb_teacher.sv
    if($LASTEXITCODE -ne 0){throw 'Compilation failed'}
    foreach($elf in $files) {
        $name=$elf.BaseName
        $caseDir=Join-Path $run $name
        & python (Join-Path $PSScriptRoot 'elf_to_hex.py') $elf.FullName $caseDir
        if($LASTEXITCODE -ne 0){throw "ELF conversion failed: $name"}
        # Each simulator gets its own cwd, transcript, image files, and trace.
        Push-Location $caseDir
        try {
            & vmap -c | Out-Null
            if($LASTEXITCODE -ne 0){throw 'vmap initialization failed'}
            & vmap work (Join-Path $run 'work') | Out-Null
            if($LASTEXITCODE -ne 0){throw 'vmap work failed'}
            $output=& vsim -c work.tb_teacher "+MAX_CYCLES=$MaxCycles" -do 'run -all; quit -f' 2>&1 | Out-String
            $passed=$LASTEXITCODE -eq 0 -and $output -match 'TEACHER TEST PASSED:' -and $output -notmatch '\*\* (Fatal|Error)'
            $status=if($passed){'PASS'}else{'FAIL'}
            Write-Output "$status $name"
            if(-not $passed){ Write-Output $output }
            $results += [pscustomobject]@{Test=$name;Status=$status;Directory=$caseDir}
        } finally { Pop-Location }
    }
    $results | Export-Csv -LiteralPath (Join-Path $run 'results.csv') -NoTypeInformation -Encoding utf8
    $failed=@($results | Where-Object Status -eq 'FAIL').Count
    Write-Output "SUMMARY: $($results.Count-$failed)/$($results.Count) passed"
    if($failed){throw "$failed teacher tests failed; see results.csv and per-test execution.log"}
} finally {
    Pop-Location
    Write-Output "Results retained at: $run"
}
