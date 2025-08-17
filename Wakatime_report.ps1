
# Load configuration from .env file
$envPath = Join-Path $PSScriptRoot ".env"
if (Test-Path $envPath) {
    Get-Content $envPath | ForEach-Object {
        if ($_ -match "^([^#=]+)=(.*)$") {
            $key = $matches[1].Trim()
            $value = $matches[2].Trim()
            [System.Environment]::SetEnvironmentVariable($key, $value)
        }
    }
} else {
    Write-Host ".env file not found!" -ForegroundColor Red
    exit 1
}

$apiKey = $env:WAKATIME_API_KEY
$startDate = (Get-Date).AddDays(-7).ToString("yyyy-MM-dd")
$endDate = (Get-Date).ToString("yyyy-MM-dd")

$base64ApiKey = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($apiKey))
$headers = @{Authorization = "Basic $base64ApiKey"}

$url = "https://wakatime.com/api/v1/users/current/summaries?start=$startDate&end=$endDate"


Write-Host "Loading WakaTime data from $startDate to $endDate..."
Write-Host "URL: $url"
Write-Host "Authorization: Basic [API key Base64]"

try {
    $response = Invoke-RestMethod -Uri $url -Headers $headers
    if ($response.data -and $response.data.Count -gt 0) {
        Write-Host "`nWakaTime statistics:" -ForegroundColor Green
        Write-Host "==================" -ForegroundColor Green
        $response.data | ForEach-Object {
            $date = $_.range.date
            $total = if ($_.grand_total.text) { $_.grand_total.text } else { "0 hrs 0 mins" }
            Write-Host "$date : $total"
        }
        $totalSeconds = ($response.data | ForEach-Object { if ($_.grand_total.total_seconds) { $_.grand_total.total_seconds } else { 0 } } | Measure-Object -Sum).Sum
        $totalHours = [Math]::Round($totalSeconds / 3600, 2)
        Write-Host "`nTotal time: $totalHours hours" -ForegroundColor Yellow
    } else {
        Write-Host "No data found for the specified period." -ForegroundColor Red
    }
} catch {
    Write-Host "Error calling WakaTime API:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    if ($_.Exception.Message -like "*Unauthorized*") {
        Write-Host "`nTip: Check if the API key is correct and has the necessary permissions." -ForegroundColor Yellow
    }
}
