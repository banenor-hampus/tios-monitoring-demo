using Microsoft.AspNetCore.Mvc;
using Prometheus;
using Serilog;
using System.Diagnostics;

namespace TiosMonitoringDemo.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class UserSimulationController : ControllerBase
{
    private static readonly Counter UserRegistrations = Metrics
        .CreateCounter("user_registrations_total", "Total number of user registrations");

    private static readonly Counter UserLogins = Metrics
        .CreateCounter("user_logins_total", "Total number of user logins", new[] { "status" });

    private static readonly Counter ProductViews = Metrics
        .CreateCounter("product_views_total", "Total number of product views", new[] { "category" });

    private static readonly Counter Orders = Metrics
        .CreateCounter("orders_total", "Total number of orders", new[] { "status" });

    private static readonly Histogram OrderValue = Metrics
        .CreateHistogram("order_value_dollars", "Value of orders in dollars");

    private static readonly Gauge ActiveSessions = Metrics
        .CreateGauge("active_sessions", "Number of active user sessions");

    private readonly ILogger<UserSimulationController> _logger;
    private static readonly List<string> ProductCategories = new() { "electronics", "clothing", "books", "home", "sports" };
    private static readonly List<string> UserAgents = new() { "mobile", "desktop", "tablet" };

    public UserSimulationController(ILogger<UserSimulationController> logger)
    {
        _logger = logger;
    }

    /// <summary>
    /// Simulate user registration
    /// </summary>
    [HttpPost("register")]
    public IActionResult RegisterUser([FromBody] UserRegistrationRequest request)
    {
        using var activity = Activity.Current?.Source.StartActivity("UserSimulation.Register");
        activity?.SetTag("operation", "user-registration");
        activity?.SetTag("user_email", request.Email);
        activity?.SetTag("user_source", request.Source);

        try
        {
            _logger.LogInformation("User registration attempt for {Email} from {Source}", 
                request.Email, request.Source);

            // Simulate validation
            if (string.IsNullOrEmpty(request.Email) || !request.Email.Contains("@"))
            {
                _logger.LogWarning("Invalid email provided for registration: {Email}", request.Email);
                return BadRequest(new { Error = "Invalid email address" });
            }

            // Simulate some processing time
            Thread.Sleep(Random.Shared.Next(100, 500));

            UserRegistrations.Inc();
            
            var userId = Guid.NewGuid().ToString();
            
            _logger.LogInformation("User {UserId} successfully registered with email {Email}", 
                userId, request.Email);

            return Ok(new { 
                UserId = userId, 
                Message = "User registered successfully",
                RegistrationDate = DateTime.UtcNow
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error during user registration for {Email}", request.Email);
            activity?.SetStatus(ActivityStatusCode.Error, ex.Message);
            return StatusCode(500, new { Error = "Registration failed" });
        }
    }

    /// <summary>
    /// Simulate user login
    /// </summary>
    [HttpPost("login")]
    public IActionResult LoginUser([FromBody] UserLoginRequest request)
    {
        using var activity = Activity.Current?.Source.StartActivity("UserSimulation.Login");
        activity?.SetTag("operation", "user-login");
        activity?.SetTag("user_email", request.Email);

        var userAgent = UserAgents[Random.Shared.Next(UserAgents.Count)];
        activity?.SetTag("user_agent_type", userAgent);

        _logger.LogInformation("Login attempt for {Email} from {UserAgent}", request.Email, userAgent);

        // Simulate authentication success/failure (90% success rate)
        var isSuccessful = Random.Shared.Next(1, 11) <= 9;

        if (isSuccessful)
        {
            UserLogins.WithLabels("success").Inc();
            ActiveSessions.Inc();
            
            _logger.LogInformation("Successful login for {Email}", request.Email);
            
            return Ok(new { 
                Message = "Login successful", 
                SessionId = Guid.NewGuid().ToString(),
                LoginTime = DateTime.UtcNow
            });
        }
        else
        {
            UserLogins.WithLabels("failure").Inc();
            
            _logger.LogWarning("Failed login attempt for {Email}", request.Email);
            
            return Unauthorized(new { Error = "Invalid credentials" });
        }
    }

    /// <summary>
    /// Simulate user logout
    /// </summary>
    [HttpPost("logout")]
    public IActionResult LogoutUser([FromBody] UserLogoutRequest request)
    {
        using var activity = Activity.Current?.Source.StartActivity("UserSimulation.Logout");
        activity?.SetTag("operation", "user-logout");
        activity?.SetTag("session_id", request.SessionId);

        _logger.LogInformation("User logout for session {SessionId}", request.SessionId);
        
        ActiveSessions.Dec();
        
        return Ok(new { Message = "Logout successful" });
    }

    /// <summary>
    /// Simulate product browsing
    /// </summary>
    [HttpGet("browse/{category}")]
    public IActionResult BrowseProducts(string category)
    {
        using var activity = Activity.Current?.Source.StartActivity("UserSimulation.Browse");
        activity?.SetTag("operation", "product-browse");
        activity?.SetTag("product_category", category);

        _logger.LogInformation("User browsing products in category {Category}", category);

        ProductViews.WithLabels(category).Inc();

        // Simulate some products
        var products = Enumerable.Range(1, Random.Shared.Next(5, 20))
            .Select(i => new
            {
                Id = i,
                Name = $"Product {i}",
                Category = category,
                Price = Random.Shared.Next(10, 1000)
            })
            .ToList();

        _logger.LogInformation("Returning {ProductCount} products for category {Category}", 
            products.Count, category);

        return Ok(products);
    }

    /// <summary>
    /// Simulate order placement
    /// </summary>
    [HttpPost("order")]
    public async Task<IActionResult> PlaceOrder([FromBody] OrderRequest request)
    {
        using var activity = Activity.Current?.Source.StartActivity("UserSimulation.PlaceOrder");
        activity?.SetTag("operation", "place-order");
        activity?.SetTag("user_id", request.UserId);
        activity?.SetTag("order_value", request.TotalAmount);

        _logger.LogInformation("Order placement started for user {UserId} with amount ${Amount}", 
            request.UserId, request.TotalAmount);

        try
        {
            // Simulate order processing steps
            await SimulateInventoryCheck(request.Items);
            await SimulatePaymentProcessing(request.TotalAmount);
            await SimulateOrderCreation(request);

            Orders.WithLabels("success").Inc();
            OrderValue.Observe((double)request.TotalAmount);

            var orderId = Guid.NewGuid().ToString();

            _logger.LogInformation("Order {OrderId} successfully placed for user {UserId} with amount ${Amount}", 
                orderId, request.UserId, request.TotalAmount);

            return Ok(new { 
                OrderId = orderId, 
                Message = "Order placed successfully",
                TotalAmount = request.TotalAmount,
                OrderDate = DateTime.UtcNow
            });
        }
        catch (Exception ex)
        {
            Orders.WithLabels("failure").Inc();
            
            _logger.LogError(ex, "Order placement failed for user {UserId}", request.UserId);
            activity?.SetStatus(ActivityStatusCode.Error, ex.Message);
            
            return StatusCode(500, new { Error = "Order placement failed" });
        }
    }

    private async Task SimulateInventoryCheck(List<OrderItem> items)
    {
        using var activity = Activity.Current?.Source.StartActivity("UserSimulation.InventoryCheck");
        
        _logger.LogDebug("Checking inventory for {ItemCount} items", items.Count);
        
        // Simulate inventory check
        await Task.Delay(Random.Shared.Next(100, 300));
        
        // 5% chance of inventory failure
        if (Random.Shared.Next(1, 21) == 1)
        {
            throw new InvalidOperationException("Insufficient inventory");
        }
        
        _logger.LogDebug("Inventory check completed successfully");
    }

    private async Task SimulatePaymentProcessing(decimal amount)
    {
        using var activity = Activity.Current?.Source.StartActivity("UserSimulation.PaymentProcessing");
        activity?.SetTag("payment_amount", amount.ToString());
        
        _logger.LogDebug("Processing payment for amount ${Amount}", amount);
        
        // Simulate payment processing
        await Task.Delay(Random.Shared.Next(200, 800));
        
        // 3% chance of payment failure
        if (Random.Shared.Next(1, 34) == 1)
        {
            throw new InvalidOperationException("Payment processing failed");
        }
        
        _logger.LogDebug("Payment processing completed successfully");
    }

    private async Task SimulateOrderCreation(OrderRequest request)
    {
        using var activity = Activity.Current?.Source.StartActivity("UserSimulation.OrderCreation");
        
        _logger.LogDebug("Creating order for user {UserId}", request.UserId);
        
        // Simulate order creation
        await Task.Delay(Random.Shared.Next(50, 200));
        
        _logger.LogDebug("Order creation completed successfully");
    }
}

public class UserRegistrationRequest
{
    public string Email { get; set; } = string.Empty;
    public string Source { get; set; } = string.Empty;
}

public class UserLoginRequest
{
    public string Email { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
}

public class UserLogoutRequest
{
    public string SessionId { get; set; } = string.Empty;
}

public class OrderRequest
{
    public string UserId { get; set; } = string.Empty;
    public List<OrderItem> Items { get; set; } = new();
    public decimal TotalAmount { get; set; }
}

public class OrderItem
{
    public string ProductId { get; set; } = string.Empty;
    public int Quantity { get; set; }
    public decimal Price { get; set; }
}