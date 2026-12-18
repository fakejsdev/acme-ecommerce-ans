using System.Net.Http.Json;

namespace ACME.Worker.Services;

public record TraceEventDto(string Source, string Message, string Level = "info", string? Detail = null);

public class TraceForwarder(IHttpClientFactory httpClientFactory, IConfiguration config, ILogger<TraceForwarder> logger)
{
    private readonly string _endpoint = config["TraceEndpoint"] ?? "http://localhost:5000/api/trace/ingest";

    public async Task SendAsync(string source, string message, string level = "info", string? detail = null)
    {
        logger.LogInformation("[{Source}] {Message} {Detail}", source, message, detail ?? "");
        try
        {
            var client = httpClientFactory.CreateClient("trace");
            await client.PostAsJsonAsync(_endpoint, new TraceEventDto(source, message, level, detail));
        }
        catch
        {
        }
    }
}
