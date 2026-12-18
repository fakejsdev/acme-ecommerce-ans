using System.Collections.Concurrent;
using System.Threading.Channels;

namespace ACME.Core.Services;

public record TraceEvent(string Source, string Message, string Level = "info", string? Detail = null);

public class TraceBus
{
    private readonly ConcurrentDictionary<Guid, Channel<TraceEvent>> _clients = new();

    public (Guid Id, ChannelReader<TraceEvent> Reader) Subscribe()
    {
        var id = Guid.NewGuid();
        var channel = Channel.CreateUnbounded<TraceEvent>();
        _clients[id] = channel;
        return (id, channel.Reader);
    }

    public void Unsubscribe(Guid id)
    {
        if (_clients.TryRemove(id, out var channel))
            channel.Writer.TryComplete();
    }

    public void Publish(string source, string message, string level = "info", string? detail = null)
    {
        var ev = new TraceEvent(source, message, level, detail);
        foreach (var channel in _clients.Values)
            channel.Writer.TryWrite(ev);
    }
}
