# TIOS Monitoring Demo

A comprehensive .NET 8 application demonstrating advanced logging and monitoring capabilities using Serilog, Prometheus, OpenTelemetry, and Grafana.

## Features

### 🔍 Monitoring Stack

- **Serilog**: Structured logging with multiple sinks (Console, File)
- **Prometheus**: Metrics collection and storage
- **OpenTelemetry**: Distributed tracing and telemetry
- **Grafana**: Visualization and dashboards
- **Jaeger**: Distributed tracing UI

### 📊 Sample Endpoints

- **MonitoringDemo Controller**: Basic monitoring scenarios
- **UserSimulation Controller**: User behavior simulation with business metrics
- **Health Checks**: Application health monitoring
- **Metrics Endpoints**: Prometheus metrics exposure

### 🎯 Key Metrics

- HTTP request rates and durations
- User registrations and logins
- Order placement and values
- System resource usage
- Custom business metrics

## Quick Start

### Prerequisites

- .NET 8 SDK
- Docker and Docker Compose
- PowerShell (for load testing)

### 1. Clone and Build

```bash
git clone <repository-url>
cd tios-monitoring-demo
dotnet build
```

### 2. Start Infrastructure

```bash
docker-compose up -d
```

This will start:

- **Grafana**: http://localhost:3000 (admin/admin)
- **Prometheus**: http://localhost:9090
- **Jaeger**: http://localhost:16686
- **Application**: http://localhost:5000

### 3. Run the Application Locally (Alternative)

```bash
dotnet run --project src/TiosMonitoringDemo.Api
```

### 4. Generate Load (Optional)

```powershell
# Simple load test (recommended)
.\scripts\simple-load-test.ps1 -Duration 300 -RequestsPerSecond 5

# Advanced load test with concurrency (may have compatibility issues)
.\scripts\load-test.ps1 -Duration 300 -MaxConcurrent 10
```

## Monitoring Endpoints

### Application Endpoints

- `GET /weatherforecast` - Weather data (original template)
- `GET /api/MonitoringDemo/simple` - Simple monitoring demo
- `GET /api/MonitoringDemo/processing` - Processing with tracing
- `GET /api/MonitoringDemo/error` - Error simulation
- `POST /api/MonitoringDemo/custom` - Custom metrics demo
- `POST /api/UserSimulation/register` - User registration
- `POST /api/UserSimulation/login` - User authentication
- `GET /api/UserSimulation/browse/{category}` - Product browsing
- `POST /api/UserSimulation/order` - Order placement

### Monitoring Endpoints

- `/health` - Application health check
- `/metrics` - Prometheus metrics
- `/metrics` - OpenTelemetry metrics

## Dashboard Access

### Grafana Dashboards

1. Navigate to http://localhost:3000
2. Login with admin/admin
3. Import the pre-configured dashboard or create custom ones

### Key Metrics to Monitor

- **Request Rate**: `rate(monitoring_demo_requests_total[5m])`
- **Response Time**: `histogram_quantile(0.95, rate(monitoring_demo_request_duration_seconds_bucket[5m]))`
- **Error Rate**: `rate(monitoring_demo_requests_total{status="error"}[5m])`
- **User Registrations**: `increase(user_registrations_total[1h])`
- **Login Success Rate**: `rate(user_logins_total{status="success"}[5m]) / rate(user_logins_total[5m])`

### Jaeger Tracing

1. Navigate to http://localhost:16686
2. Select "TiosMonitoringDemo.Api" service
3. View distributed traces and spans

## Configuration

### Serilog Configuration

The application uses Serilog with:

- Console output with structured formatting
- File logging with daily rolling
- Context enrichment (machine name, process ID, etc.)

### OpenTelemetry Configuration

- ASP.NET Core instrumentation
- HTTP client instrumentation
- Jaeger exporter for tracing
- Prometheus exporter for metrics

### Prometheus Configuration

- Application metrics scraping
- System metrics via Node Exporter
- Container metrics via cAdvisor

## Sample Requests

### Test Basic Monitoring

```bash
curl http://localhost:5000/api/MonitoringDemo/simple
```

### Test Processing with Tracing

```bash
curl http://localhost:5000/api/MonitoringDemo/processing
```

### Test Custom Metrics

```bash
curl -X POST http://localhost:5000/api/MonitoringDemo/custom \
  -H "Content-Type: application/json" \
  -d '{"UserId": "user123", "OperationType": "fast"}'
```

### Test User Registration

```bash
curl -X POST http://localhost:5000/api/UserSimulation/register \
  -H "Content-Type: application/json" \
  -d '{"Email": "test@example.com", "Source": "api"}'
```

## Architecture

### Logging Flow

1. Application generates structured logs via Serilog
2. Logs are enriched with context information
3. Console and file sinks capture all log levels
4. Request logging captures HTTP request details

### Metrics Flow

1. Application exposes custom Prometheus metrics
2. OpenTelemetry captures runtime and framework metrics
3. Prometheus scrapes metrics from application endpoints
4. Grafana visualizes metrics from Prometheus

### Tracing Flow

1. OpenTelemetry automatically instruments HTTP requests
2. Custom activities provide business logic tracing
3. Traces are exported to Jaeger via UDP
4. Jaeger UI provides trace visualization

## Development

### Adding New Metrics

```csharp
private static readonly Counter MyCounter = Metrics
    .CreateCounter("my_metric_total", "Description", new[] { "label" });

MyCounter.WithLabels("value").Inc();
```

### Adding Custom Tracing

```csharp
using var activity = Activity.Current?.Source.StartActivity("Operation.Name");
activity?.SetTag("custom.tag", "value");
// ... business logic
activity?.SetStatus(ActivityStatusCode.Ok);
```

### Structured Logging

```csharp
_logger.LogInformation("User {UserId} performed {Action} at {Timestamp}",
    userId, action, DateTime.UtcNow);
```

## Troubleshooting

### Common Issues

1. **Jaeger not receiving traces**: Check UDP port 6831 is open
2. **Metrics not appearing**: Verify `/metrics` endpoint is accessible
3. **Grafana dashboards empty**: Ensure Prometheus is scraping the application
4. **Docker connectivity**: Check if all services are in the same network

### Logs Location

- **Container logs**: `docker-compose logs tios-monitoring-api`
- **Application logs**: `logs/app.log` (when running locally)

## Resources

- [Serilog Documentation](https://serilog.net/)
- [Prometheus .NET Client](https://github.com/prometheus-net/prometheus-net)
- [OpenTelemetry .NET](https://github.com/open-telemetry/opentelemetry-dotnet)
- [Grafana Documentation](https://grafana.com/docs/)
- [Jaeger Documentation](https://www.jaegertracing.io/docs/)
