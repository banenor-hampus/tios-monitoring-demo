using Microsoft.AspNetCore.Mvc;
using Prometheus;
using Serilog;
using System.Diagnostics;

namespace TiosMonitoringDemo.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class MonitoringDemoController : ControllerBase
{
    private static readonly Counter RequestsTotal = Metrics
        .CreateCounter("monitoring_demo_requests_total", "Total number of requests", new[] { "endpoint", "method" });

    private static readonly Histogram RequestDuration = Metrics
        .CreateHistogram("monitoring_demo_request_duration_seconds", "Duration of requests in seconds");

    private static readonly Gauge ActiveConnections = Metrics
        .CreateGauge("monitoring_demo_active_connections", "Number of active connections");

    private readonly ILogger<MonitoringDemoController> _logger;

    public MonitoringDemoController(ILogger<MonitoringDemoController> logger)
    {
        _logger = logger;
    }

    /// <summary>
    /// Simple endpoint that logs different levels and creates metrics
    /// </summary>
    [HttpGet("simple")]
    public IActionResult GetSimple()
    {
        using var activity = Activity.Current?.Source.StartActivity("MonitoringDemo.Simple");
        activity?.SetTag("operation", "simple-demo");
        
        using (RequestDuration.NewTimer())
        {
            RequestsTotal.WithLabels("simple", "GET").Inc();
            
            _logger.LogInformation("Simple endpoint called at {Timestamp}", DateTime.UtcNow);
            
            return Ok(new { Message = "Simple monitoring demo", Timestamp = DateTime.UtcNow });
        }
    }

    /// <summary>
    /// Endpoint that simulates processing time and creates spans
    /// </summary>
    [HttpGet("processing")]
    public async Task<IActionResult> GetProcessing()
    {
        using var activity = Activity.Current?.Source.StartActivity("MonitoringDemo.Processing");
        activity?.SetTag("operation", "processing-demo");
        
        using (RequestDuration.NewTimer())
        {
            RequestsTotal.WithLabels("processing", "GET").Inc();
            ActiveConnections.Inc();
            
            try
            {
                _logger.LogInformation("Starting processing operation");
                
                // Simulate some processing work with child spans
                await SimulateDataProcessing();
                await SimulateExternalApiCall();
                
                _logger.LogInformation("Processing operation completed successfully");
                
                return Ok(new { 
                    Message = "Processing completed", 
                    ProcessedAt = DateTime.UtcNow,
                    Duration = "Simulated processing time"
                });
            }
            finally
            {
                ActiveConnections.Dec();
            }
        }
    }

    /// <summary>
    /// Endpoint that simulates errors for error tracking
    /// </summary>
    [HttpGet("error")]
    public IActionResult GetError()
    {
        using var activity = Activity.Current?.Source.StartActivity("MonitoringDemo.Error");
        activity?.SetTag("operation", "error-demo");
        
        RequestsTotal.WithLabels("error", "GET").Inc();
        
        var shouldFail = Random.Shared.Next(1, 3) == 1; // 50% chance of failure
        
        if (shouldFail)
        {
            _logger.LogError("Simulated error occurred in error endpoint");
            activity?.SetStatus(ActivityStatusCode.Error, "Simulated error");
            
            return StatusCode(500, new { Error = "This is a simulated error for monitoring demo" });
        }

        _logger.LogInformation("Error endpoint called but no error occurred");
        return Ok(new { Message = "No error this time!" });
    }

    /// <summary>
    /// Endpoint with custom metrics and structured logging
    /// </summary>
    [HttpPost("custom")]
    public IActionResult PostCustom([FromBody] CustomRequest request)
    {
        using var activity = Activity.Current?.Source.StartActivity("MonitoringDemo.Custom");
        activity?.SetTag("operation", "custom-demo");
        activity?.SetTag("user_id", request.UserId);
        activity?.SetTag("operation_type", request.OperationType);
        
        using (RequestDuration.NewTimer())
        {
            RequestsTotal.WithLabels("custom", "POST").Inc();
            
            _logger.LogInformation("Custom operation requested by {UserId} with type {OperationType}", 
                request.UserId, request.OperationType);

            // Create custom metrics based on operation type
            var operationTypeCounter = Metrics
                .CreateCounter("monitoring_demo_operations_total", "Total operations by type", new[] { "type" });
            operationTypeCounter.WithLabels(request.OperationType).Inc();

            // Simulate some processing based on operation type
            var processingTime = request.OperationType switch
            {
                "fast" => Random.Shared.Next(10, 100),
                "medium" => Random.Shared.Next(100, 500),
                "slow" => Random.Shared.Next(500, 2000),
                _ => Random.Shared.Next(50, 200)
            };

            Thread.Sleep(processingTime);

            _logger.LogInformation("Custom operation completed for {UserId} in {ProcessingTime}ms", 
                request.UserId, processingTime);

            return Ok(new { 
                Message = "Custom operation completed",
                UserId = request.UserId,
                OperationType = request.OperationType,
                ProcessingTime = processingTime
            });
        }
    }

    private async Task SimulateDataProcessing()
    {
        using var activity = Activity.Current?.Source.StartActivity("MonitoringDemo.DataProcessing");
        activity?.SetTag("operation", "data-processing");
        
        _logger.LogDebug("Starting data processing simulation");
        
        // Simulate some work
        await Task.Delay(Random.Shared.Next(50, 200));
        
        _logger.LogDebug("Data processing simulation completed");
    }

    private async Task SimulateExternalApiCall()
    {
        using var activity = Activity.Current?.Source.StartActivity("MonitoringDemo.ExternalApiCall");
        activity?.SetTag("operation", "external-api-call");
        activity?.SetTag("external.service", "fake-api");
        
        _logger.LogDebug("Starting external API call simulation");
        
        // Simulate external API call
        await Task.Delay(Random.Shared.Next(100, 300));
        
        _logger.LogDebug("External API call simulation completed");
    }
}

public class CustomRequest
{
    public string UserId { get; set; } = string.Empty;
    public string OperationType { get; set; } = string.Empty;
}