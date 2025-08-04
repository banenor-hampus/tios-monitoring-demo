# Load Testing Script for TIOS Monitoring Demo
# This script generates realistic traffic to demonstrate monitoring capabilities

param(
    [string]$BaseUrl = "http://localhost:5000",
    [int]$Duration = 300,  # 5 minutes
    [int]$MaxConcurrent = 10
)

Write-Host "Starting load test against $BaseUrl for $Duration seconds with max $MaxConcurrent concurrent requests" -ForegroundColor Green

$endpoints = @(
    @{ Method = "GET"; Path = "/api/MonitoringDemo/simple"; Weight = 30 },
    @{ Method = "GET"; Path = "/api/MonitoringDemo/processing"; Weight = 20 },
    @{ Method = "GET"; Path = "/api/MonitoringDemo/error"; Weight = 10 },
    @{ Method = "GET"; Path = "/api/UserSimulation/browse/electronics"; Weight = 15 },
    @{ Method = "GET"; Path = "/api/UserSimulation/browse/clothing"; Weight = 10 },
    @{ Method = "GET"; Path = "/weatherforecast"; Weight = 15 }
)

$postEndpoints = @(
    @{ 
        Method = "POST"; 
        Path = "/api/MonitoringDemo/custom"; 
        Body = @{ UserId = "user123"; OperationType = "fast" } | ConvertTo-Json;
        Weight = 20
    },
    @{ 
        Method = "POST"; 
        Path = "/api/UserSimulation/register"; 
        Body = @{ Email = "test@example.com"; Source = "web" } | ConvertTo-Json;
        Weight = 10
    },
    @{ 
        Method = "POST"; 
        Path = "/api/UserSimulation/login"; 
        Body = @{ Email = "test@example.com"; Password = "password" } | ConvertTo-Json;
        Weight = 15
    },
    @{ 
        Method = "POST"; 
        Path = "/api/UserSimulation/order"; 
        Body = @{ 
            UserId = "user123"; 
            Items = @(@{ ProductId = "prod1"; Quantity = 2; Price = 29.99 });
            TotalAmount = 59.98 
        } | ConvertTo-Json;
        Weight = 5
    }
)

$startTime = Get-Date
$endTime = $startTime.AddSeconds($Duration)
$jobs = @()
$requestCount = 0

function Invoke-LoadTestRequest {
    param($Endpoint, $BaseUrl)
    
    try {
        $url = "$BaseUrl$($Endpoint.Path)"
        $headers = @{ "Content-Type" = "application/json" }
        
        if ($Endpoint.Method -eq "GET") {
            $response = Invoke-RestMethod -Uri $url -Method GET -Headers $headers -TimeoutSec 30
        } else {
            $response = Invoke-RestMethod -Uri $url -Method POST -Body $Endpoint.Body -Headers $headers -TimeoutSec 30
        }
        
        Write-Host "✓ $($Endpoint.Method) $($Endpoint.Path) - Success" -ForegroundColor Green
        return $true
    }
    catch {
        Write-Host "✗ $($Endpoint.Method) $($Endpoint.Path) - Error: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
}

function Get-WeightedRandomEndpoint {
    param($Endpoints)
    
    $totalWeight = ($Endpoints | Measure-Object -Property Weight -Sum).Sum
    $random = Get-Random -Minimum 0 -Maximum $totalWeight
    $currentWeight = 0
    
    foreach ($endpoint in $Endpoints) {
        $currentWeight += $endpoint.Weight
        if ($random -lt $currentWeight) {
            return $endpoint
        }
    }
    
    return $Endpoints[0]
}

Write-Host "Load test running..." -ForegroundColor Yellow

while ((Get-Date) -lt $endTime) {
    # Clean up completed jobs
    $jobs = $jobs | Where-Object { $_.State -eq "Running" }
    
    # Start new requests if under the concurrent limit
    while ($jobs.Count -lt $MaxConcurrent -and (Get-Date) -lt $endTime) {
        # Randomly choose between GET and POST endpoints (80% GET, 20% POST)
        $usePost = (Get-Random -Minimum 1 -Maximum 101) -le 20
        
        if ($usePost) {
            $endpoint = Get-WeightedRandomEndpoint -Endpoints $postEndpoints
        } else {
            $endpoint = Get-WeightedRandomEndpoint -Endpoints $endpoints
        }
        
        $job = Start-Job -ScriptBlock {
            param($Endpoint, $BaseUrl)
            
            # Import the function into the job scope
            function Invoke-LoadTestRequest {
                param($Endpoint, $BaseUrl)
                
                try {
                    $url = "$BaseUrl$($Endpoint.Path)"
                    $headers = @{ "Content-Type" = "application/json" }
                    
                    if ($Endpoint.Method -eq "GET") {
                        $response = Invoke-RestMethod -Uri $url -Method GET -Headers $headers -TimeoutSec 30
                    } else {
                        $response = Invoke-RestMethod -Uri $url -Method POST -Body $Endpoint.Body -Headers $headers -TimeoutSec 30
                    }
                    
                    return @{ Success = $true; Method = $Endpoint.Method; Path = $Endpoint.Path }
                }
                catch {
                    return @{ Success = $false; Method = $Endpoint.Method; Path = $Endpoint.Path; Error = $_.Exception.Message }
                }
            }
            
            Invoke-LoadTestRequest -Endpoint $Endpoint -BaseUrl $BaseUrl
        } -ArgumentList $endpoint, $BaseUrl
        
        $jobs += $job
        $requestCount++
        
        # Small delay between requests
        Start-Sleep -Milliseconds (Get-Random -Minimum 100 -Maximum 500)
    }
    
    # Check for completed jobs and display results
    $completedJobs = $jobs | Where-Object { $_.State -eq "Completed" }
    foreach ($job in $completedJobs) {
        $result = Receive-Job -Job $job
        if ($result.Success) {
            Write-Host "✓ $($result.Method) $($result.Path) - Success" -ForegroundColor Green
        } else {
            Write-Host "✗ $($result.Method) $($result.Path) - Error: $($result.Error)" -ForegroundColor Red
        }
        Remove-Job -Job $job
    }
    
    $jobs = $jobs | Where-Object { $_.State -eq "Running" }
    
    Start-Sleep -Milliseconds 100
}

# Wait for remaining jobs to complete
Write-Host "Waiting for remaining requests to complete..." -ForegroundColor Yellow
$jobs | Wait-Job | Out-Null

# Process final results
foreach ($job in $jobs) {
    $result = Receive-Job -Job $job
    if ($result.Success) {
        Write-Host "✓ $($result.Method) $($result.Path) - Success" -ForegroundColor Green
    } else {
        Write-Host "✗ $($result.Method) $($result.Path) - Error: $($result.Error)" -ForegroundColor Red
    }
    Remove-Job -Job $job
}

$actualDuration = (Get-Date) - $startTime
Write-Host "Load test completed!" -ForegroundColor Green
Write-Host "Total requests: $requestCount" -ForegroundColor Cyan
Write-Host "Duration: $($actualDuration.TotalSeconds) seconds" -ForegroundColor Cyan
Write-Host "Average RPS: $([math]::Round($requestCount / $actualDuration.TotalSeconds, 2))" -ForegroundColor Cyan