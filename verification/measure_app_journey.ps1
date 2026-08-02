param(
    [int]$Runs = 10,
    [string]$OutputDirectory = "results\TC-RD-010"
)

New-Item -ItemType Directory -Force $OutputDirectory | Out-Null

$records = @()
$csvPath = Join-Path $OutputDirectory "measurements.csv"
$summaryPath = Join-Path $OutputDirectory "summary.json"

Write-Host ""
Write-Host "========== MOBILE DIAGNOSIS JOURNEY MEASUREMENT =========="
Write-Host "Measurement point: Diagnose tap to complete result screen"
Write-Host "Number of recorded runs: $Runs"
Write-Host ""

for ($run = 1; $run -le $Runs; $run++) {
    Write-Host "----------------------------------------------------------"
    Write-Host "RUN $run OF $Runs"

    $imageLabel = Read-Host "Enter the image name or short label"

    Write-Host ""
    Write-Host "Prepare the selected image in the app."
    Write-Host "Place your finger over the Diagnose button."

    if ($run -eq 1) {
        Write-Host ""
        Write-Host "The first recorded run will begin after a 60-second idle period."
        Write-Host "Keep the app on the image-preview screen."
        Start-Sleep -Seconds 60
    }

    [void](Read-Host "Press Enter when ready for the countdown")

    foreach ($number in 3, 2, 1) {
        Write-Host "$number..."
        try {
            [console]::Beep(900, 150)
        }
        catch {
        }

        Start-Sleep -Seconds 1
    }

    Write-Host "GO - TAP DIAGNOSE NOW"

    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

    [void](Read-Host "Press Enter when the COMPLETE result screen is visible")

    $stopwatch.Stop()

    $seconds = [math]::Round(
        $stopwatch.Elapsed.TotalSeconds,
        3
    )

    $successAnswer = Read-Host "Did the complete result screen appear successfully? (Y/N)"
    $success = $successAnswer.Trim().ToUpper().StartsWith("Y")

    $note = Read-Host "Enter a short note, or press Enter for none"

    $record = [PSCustomObject]@{
        RunNumber = $run
        ImageLabel = $imageLabel
        ResponseTimeSeconds = $seconds
        CompleteResultDisplayed = $success
        Note = $note
        RecordedAt = (Get-Date -Format "o")
    }

    $records += $record
    $records | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8

    Write-Host ""
    Write-Host "Recorded time: $seconds seconds"
    Write-Host "Complete result displayed: $success"
    Write-Host ""
}

$successfulRecords = @(
    $records | Where-Object {
        $_.CompleteResultDisplayed -eq $true
    }
)

$successfulTimes = @(
    $successfulRecords | ForEach-Object {
        [double]$_.ResponseTimeSeconds
    }
)

$failedRuns = $Runs - $successfulRecords.Count

if ($successfulTimes.Count -gt 0) {
    $sortedTimes = @($successfulTimes | Sort-Object)

    $mean = (
        $successfulTimes |
        Measure-Object -Average
    ).Average

    $minimum = (
        $successfulTimes |
        Measure-Object -Minimum
    ).Minimum

    $maximum = (
        $successfulTimes |
        Measure-Object -Maximum
    ).Maximum

    if ($sortedTimes.Count % 2 -eq 1) {
        $middleIndex = [math]::Floor(
            $sortedTimes.Count / 2
        )

        $median = $sortedTimes[$middleIndex]
    }
    else {
        $upperIndex = $sortedTimes.Count / 2
        $lowerIndex = $upperIndex - 1

        $median = (
            $sortedTimes[$lowerIndex] +
            $sortedTimes[$upperIndex]
        ) / 2
    }

    $withinFiveSeconds = @(
        $successfulTimes |
        Where-Object {
            $_ -le 5
        }
    ).Count

    $withinTargetRange = @(
        $successfulTimes |
        Where-Object {
            $_ -ge 3 -and $_ -le 5
        }
    ).Count
}
else {
    $mean = $null
    $median = $null
    $minimum = $null
    $maximum = $null
    $withinFiveSeconds = 0
    $withinTargetRange = 0
}

$summary = [ordered]@{
    MeasurementMethod = "Manual end-to-end stopwatch synchronized with countdown"
    MeasurementStart = "Diagnose button activation"
    MeasurementEnd = "Complete result screen visible"
    TotalRuns = $Runs
    SuccessfulRuns = $successfulRecords.Count
    FailedRuns = $failedRuns
    MeanSeconds = if ($null -ne $mean) {
        [math]::Round($mean, 3)
    } else {
        $null
    }
    MedianSeconds = if ($null -ne $median) {
        [math]::Round($median, 3)
    } else {
        $null
    }
    MinimumSeconds = if ($null -ne $minimum) {
        [math]::Round($minimum, 3)
    } else {
        $null
    }
    MaximumSeconds = if ($null -ne $maximum) {
        [math]::Round($maximum, 3)
    } else {
        $null
    }
    RunsAtOrBelowFiveSeconds = $withinFiveSeconds
    RunsWithinThreeToFiveSeconds = $withinTargetRange
}

$summary |
    ConvertTo-Json -Depth 4 |
    Set-Content -Path $summaryPath -Encoding UTF8

Write-Host ""
Write-Host "========== FINAL MEASUREMENT SUMMARY =========="
Write-Host "Total runs: $Runs"
Write-Host "Successful complete results: $($successfulRecords.Count)/$Runs"
Write-Host "Failed runs: $failedRuns"

if ($successfulTimes.Count -gt 0) {
    Write-Host "Mean time: $([math]::Round($mean, 3)) seconds"
    Write-Host "Median time: $([math]::Round($median, 3)) seconds"
    Write-Host "Minimum time: $([math]::Round($minimum, 3)) seconds"
    Write-Host "Maximum time: $([math]::Round($maximum, 3)) seconds"
    Write-Host "Runs at or below 5 seconds: $withinFiveSeconds/$Runs"
    Write-Host "Runs within 3-5 seconds: $withinTargetRange/$Runs"
}

Write-Host ""
Write-Host "Measurements saved to: $csvPath"
Write-Host "Summary saved to: $summaryPath"
