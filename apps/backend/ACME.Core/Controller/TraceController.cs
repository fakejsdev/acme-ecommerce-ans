using System.Text.Json;
using ACME.Core.Services;
using Microsoft.AspNetCore.Mvc;

namespace ACME.Core.Controller;

[ApiController]
[Route("api/trace")]
public class TraceController(TraceBus traceBus) : ControllerBase
{
    private static readonly JsonSerializerOptions JsonOpts = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase
    };

    [HttpPost("ingest")]
    public IActionResult Ingest([FromBody] TraceEvent ev)
    {
        traceBus.Publish(ev.Source, ev.Message, ev.Level, ev.Detail);
        return Ok();
    }

    [HttpGet("stream")]
    public async Task Stream(CancellationToken ct)
    {
        Response.Headers.ContentType = "text/event-stream";
        Response.Headers.CacheControl = "no-cache";
        Response.Headers.Connection = "keep-alive";

        var (id, reader) = traceBus.Subscribe();
        try
        {
            await Response.WriteAsync(
                $"data: {JsonSerializer.Serialize(new TraceEvent("CORE", "Połączono ze strumieniem SSE (ACME.Core)", "success"), JsonOpts)}\n\n",
                ct);
            await Response.Body.FlushAsync(ct);

            await foreach (var ev in reader.ReadAllAsync(ct))
            {
                var json = JsonSerializer.Serialize(ev, JsonOpts);
                await Response.WriteAsync($"data: {json}\n\n", ct);
                await Response.Body.FlushAsync(ct);
            }
        }
        catch (OperationCanceledException) { }
        finally
        {
            traceBus.Unsubscribe(id);
        }
    }
}
