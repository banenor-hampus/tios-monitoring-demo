# TIOS Monitoring Demo Startup Script
param(
    [switch]$SkipBuild,
    [switch]$LoadTest,
    [int]$LoadTestDuration = 300
)

Write-Host "🚀 Starting TIOS Monitoring Demo" -ForegroundColor Green

# Build the solution if not skipping
if (-not $SkipBuild) {
    Write-Host "📦 Building solution..." -ForegroundColor Yellow
    dotnet build
    if ($LASTEXITCODE -ne 0) {
        Write-Host "❌ Build failed!" -ForegroundColor Red
        exit 1
    }
    Write-Host "✅ Build successful!" -ForegroundColor Green
}

# Start Docker Compose services
Write-Host "🐳 Starting monitoring infrastructure..." -ForegroundColor Yellow
docker-compose up -d

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Docker Compose failed to start!" -ForegroundColor Red
    exit 1
}

Write-Host "⏳ Waiting for services to be ready..." -ForegroundColor Yellow
Start-Sleep -Seconds 10

# Check if services are healthy
$services = @(
    @{ Name = "Grafana"; Url = "http://localhost:3000"; Port = 3000 },
    @{ Name = "Prometheus"; Url = "http://localhost:9090"; Port = 9090 },
    @{ Name = "Jaeger"; Url = "http://localhost:16686"; Port = 16686 },
    @{ Name = "Application"; Url = "http://localhost:5000/health"; Port = 5000 }
)

foreach ($service in $services) {
    $retries = 0
    $maxRetries = 30
    $ready = $false
    
    while ($retries -lt $maxRetries -and -not $ready) {
        try {
            $response = Invoke-WebRequest -Uri $service.Url -Method GET -TimeoutSec 2 -UseBasicParsing -ErrorAction Stop
            if ($response.StatusCode -eq 200) {
                $ready = $true
                Write-Host "✅ $($service.Name) is ready" -ForegroundColor Green
            }
        }
        catch {
            $retries++
            if ($retries -eq $maxRetries) {
                Write-Host "❌ $($service.Name) failed to start after $maxRetries attempts" -ForegroundColor Red
            } else {
                Write-Host "⏳ Waiting for $($service.Name)... (attempt $retries/$maxRetries)" -ForegroundColor Yellow
                Start-Sleep -Seconds 2
            }
        }
    }
}

Write-Host "`n🎉 TIOS Monitoring Demo is ready!" -ForegroundColor Green
Write-Host "📊 Access points:" -ForegroundColor Cyan
Write-Host "  • Application:  http://localhost:5000" -ForegroundColor White
Write-Host "  • Grafana:      http://localhost:3000 (admin/admin)" -ForegroundColor White
Write-Host "  • Prometheus:   http://localhost:9090" -ForegroundColor White
Write-Host "  • Jaeger:       http://localhost:16686" -ForegroundColor White

Write-Host "`n🔍 Sample endpoints to test:" -ForegroundColor Cyan
Write-Host "  • GET  http://localhost:5000/api/MonitoringDemo/simple" -ForegroundColor White
Write-Host "  • GET  http://localhost:5000/api/MonitoringDemo/processing" -ForegroundColor White
Write-Host "  • GET  http://localhost:5000/api/UserSimulation/browse/electronics" -ForegroundColor White
Write-Host "  • POST http://localhost:5000/api/UserSimulation/register" -ForegroundColor White

if ($LoadTest) {
    Write-Host "`n🔥 Starting load test for $LoadTestDuration seconds..." -ForegroundColor Yellow
    & "$PSScriptRoot\simple-load-test.ps1" -Duration $LoadTestDuration -BaseUrl "http://localhost:5000"
}

Write-Host "`n💡 Tip: Run '.\scripts\simple-load-test.ps1' to generate traffic for monitoring" -ForegroundColor Yellow
Write-Host "📚 See README.md for more information" -ForegroundColor Yellow