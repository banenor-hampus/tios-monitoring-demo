# Simple Load Testing Script for TIOS Monitoring Demo
param(
    [string]$BaseUrl = "http://localhost:5242",
    [int]$Duration = 60,
    [int]$RequestsPerSecond = 5
)

Write-Host "Starting simple load test against $BaseUrl for $Duration seconds at ~$RequestsPerSecond RPS" -ForegroundColor Green

$endpoints = @(
    "/api/MonitoringDemo/simple",
    "/api/MonitoringDemo/processing", 
    "/api/MonitoringDemo/error",
    "/api/UserSimulation/browse/electronics",
    "/weatherforecast"
)

$postData = @{
    "/api/MonitoringDemo/custom" = @{ UserId = "user123"; OperationType = "fast" } | ConvertTo-Json
    "/api/UserSimulation/register" = @{ Email = "test@example.com"; Source = "web" } | ConvertTo-Json
    "/api/UserSimulation/login" = @{ Email = "test@example.com"; Password = "password" } | ConvertTo-Json
}

$startTime = Get-Date
$endTime = $startTime.AddSeconds($Duration)
$requestCount = 0
$successCount = 0
$errorCount = 0

Write-Host "Load test running..." -ForegroundColor Yellow

while ((Get-Date) -lt $endTime) {
    # Choose random endpoint
    $isPost = (Get-Random -Maximum 10) -lt 2  # 20% POST requests
    
    if ($isPost) {
        $endpoint = $postData.Keys | Get-Random
        $body = $postData[$endpoint]
        $url = "$BaseUrl$endpoint"
        
        try {
            $response = Invoke-RestMethod -Uri $url -Method POST -Body $body -ContentType "application/json" -TimeoutSec 10
            Write-Host "✓ POST $endpoint - Success" -ForegroundColor Green
            $successCount++
        }
        catch {
            Write-Host "✗ POST $endpoint - Error: $($_.Exception.Message.Substring(0, [Math]::Min($_.Exception.Message.Length, 50)))" -ForegroundColor Red
            $errorCount++
        }
    }
    else {
        $endpoint = $endpoints | Get-Random
        $url = "$BaseUrl$endpoint"
        
        try {
            $response = Invoke-RestMethod -Uri $url -Method GET -TimeoutSec 10
            Write-Host "✓ GET $endpoint - Success" -ForegroundColor Green
            $successCount++
        }
        catch {
            Write-Host "✗ GET $endpoint - Error: $($_.Exception.Message.Substring(0, [Math]::Min($_.Exception.Message.Length, 50)))" -ForegroundColor Red
            $errorCount++
        }
    }
    
    $requestCount++
    
    # Wait to maintain approximate RPS
    $delayMs = [Math]::Max(100, (1000 / $RequestsPerSecond))
    Start-Sleep -Milliseconds $delayMs
    
    # Progress update every 10 requests
    if ($requestCount % 10 -eq 0) {
        $elapsed = ((Get-Date) - $startTime).TotalSeconds
        $currentRPS = [Math]::Round($requestCount / $elapsed, 1)
        Write-Host "Progress: $requestCount requests, $currentRPS RPS, $successCount successes, $errorCount errors" -ForegroundColor Cyan
    }
}

$actualDuration = (Get-Date) - $startTime
Write-Host "`nLoad test completed!" -ForegroundColor Green
Write-Host "Total requests: $requestCount" -ForegroundColor Cyan
Write-Host "Successful requests: $successCount" -ForegroundColor Green
Write-Host "Failed requests: $errorCount" -ForegroundColor Red
if ($requestCount -gt 0) {
    Write-Host "Success rate: $([Math]::Round(($successCount / $requestCount) * 100, 1))%" -ForegroundColor Cyan
}
Write-Host "Duration: $([Math]::Round($actualDuration.TotalSeconds, 1)) seconds" -ForegroundColor Cyan
Write-Host "Average RPS: $([Math]::Round($requestCount / $actualDuration.TotalSeconds, 1))" -ForegroundColor Cyan