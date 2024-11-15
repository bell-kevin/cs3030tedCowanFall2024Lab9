#!/usr/bin/env pwsh
# Kevin Bell
# Lab 9 - PowerShell Filemaker
# CS 3030 - Scripting Languages

# Check command line arguments
if ($args.length -ne 3) {
    Write-Output "Usage: ./filemaker.ps1 INPUTCOMMANDFILE OUTPUTFILE RECORDCOUNT"
    exit 1
}

$inputCommandFile = $args[0]
$outputFile = $args[1]
$recordCount = $args[2]

# Validate RECORDCOUNT
try {
    $recordCount = [int]$recordCount
    if ($recordCount -le 0) {
        throw "RECORDCOUNT must be a positive integer"
    }
}
catch {
    Write-Output "Error: RECORDCOUNT must be a positive integer"
    exit 1
}

# Read input command file
try {
    $inputCommands = Get-Content -Path $inputCommandFile -ErrorAction Stop
}
catch {
    Write-Output "Error opening or reading command file: $($_.Exception.Message)"
    exit 1
}

# Create or overwrite output file
try {
    Set-Content -Path $outputFile -Value "" -ErrorAction Stop
}
catch {
    Write-Error "Error opening output file: $($_.Exception.Message)"
    exit 1
}

# Function to write to file with \t and \n replacements
function writeToFile ($outputFile, $outputString) {
    $outputString = $outputString -replace "\\t", "`t"
    $outputString = $outputString -replace "\\n", "`n"
    try {
        Add-Content -Path $outputFile -Value $outputString -NoNewline -ErrorAction Stop
    }
    catch {
        Write-Error "Write failed to file $($outputFile): $($_.Exception.Message)"
        exit 1
    }
}

# Initialize dictionaries
$randomFiles = @{}
$wordLabels = @{}
$integerLabels = @{}
$processedCommands = @()
$headerWritten = $false

# Process commands for HEADER and preload WORD files
foreach ($command in $inputCommands) {
    $command = $command.Trim()
    if ($command -match '^HEADER\s+"(.*)"$') {
        if (-not $headerWritten) {
            $headerString = $matches[1]
            writeToFile $outputFile $headerString
            $headerWritten = $true
        }
    }
    elseif ($command -match '^WORD\s+(\w+)\s+"(.*)"$') {
        $wordLabel = $matches[1]
        $wordFilename = $matches[2]
        $wordLabels[$wordLabel] = $wordFilename
        if (-not $randomFiles.ContainsKey($wordFilename)) {
            try {
                $fileContent = Get-Content -Path $wordFilename -ErrorAction Stop
                $randomFiles[$wordFilename] = $fileContent
            }
            catch {
                Write-Error "Error: Could not read file $wordFilename"
                exit 1
            }
        }
        $processedCommands += $command
    }
    elseif ($command -match '^INTEGER\s+(\w+)\s+(\d+)\s+(\d+)$') {
        $integerLabel = $matches[1]
        $integerMin = [int]$matches[2]
        $integerMax = [int]$matches[3]
        $integerLabels[$integerLabel] = @($integerMin, $integerMax)
        $processedCommands += $command
    }
    else {
        $processedCommands += $command
    }
}

# Process remaining commands (excluding HEADER)
$inputCommands = $processedCommands

# Generate records
for ($i = 0; $i -lt $recordCount; $i++) {
    $randomData = @{}
    foreach ($command in $inputCommands) {
        $command = $command.Trim()
        if ($command -match '^STRING\s+"(.*)"$') {
            $stringValue = $matches[1]
            writeToFile $outputFile $stringValue
        }
        elseif ($command -match "^STRING\s+'(.*)'$") {
            $stringValue = $matches[1]
            writeToFile $outputFile $stringValue
        }
        elseif ($command -match '^WORD\s+(\w+)\s+"(.*)"$') {
            $wordLabel = $matches[1]
            $wordFilename = $wordLabels[$wordLabel]
            $wordList = $randomFiles[$wordFilename]
            $randomWord = Get-Random -InputObject $wordList
            $randomWord = $randomWord.Trim()
            $randomData[$wordLabel] = $randomWord
            writeToFile $outputFile $randomWord
        }
        elseif ($command -match '^INTEGER\s+(\w+)\s+(\d+)\s+(\d+)$') {
            $integerLabel = $matches[1]
            $integerMin = $integerLabels[$integerLabel][0]
            $integerMax = $integerLabels[$integerLabel][1]
            $randomInteger = Get-Random -Minimum $integerMin -Maximum ($integerMax + 1)
            $randomData[$integerLabel] = $randomInteger
            writeToFile $outputFile $randomInteger
        }
        elseif ($command -match '^REFER\s+(\w+)$') {
            $referLabel = $matches[1]
            if ($randomData.ContainsKey($referLabel)) {
                writeToFile $outputFile $randomData[$referLabel]
            }
            else {
                Write-Error "Error: Label $referLabel not found"
                exit 1
            }
        }
    }
    # Do not add extra newlines after records
}

# Exit with code 0 on success
exit 0
