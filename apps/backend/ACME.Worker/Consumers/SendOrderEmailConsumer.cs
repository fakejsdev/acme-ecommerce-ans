using ACME.Contracts;
using ACME.Worker.Services;
using MassTransit;

namespace ACME.Worker.Consumers;

public class SendOrderEmailConsumer(TraceForwarder trace) : IConsumer<SendOrderEmail>
{
    public async Task Consume(ConsumeContext<SendOrderEmail> context)
    {
        var msg = context.Message;

        await trace.SendAsync(
            "SES",
            $"Wysyłanie e-maila przez AWS SES (eu-central-1) do {msg.Email}...",
            "info",
            $"Temat: \"{msg.Subject}\""
        );

        await Task.Delay(750, context.CancellationToken);

        var messageId = $"ses-{Guid.NewGuid().ToString("N")[..12]}";
        await trace.SendAsync(
            "SES",
            $"E-mail dostarczony → {msg.Email}: \"{msg.Subject}\"",
            "success",
            $"MessageId={messageId} • {msg.Body}"
        );
    }
}
