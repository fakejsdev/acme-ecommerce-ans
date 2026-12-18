using ACME.Contracts;
using ACME.Worker.Services;
using MassTransit;

namespace ACME.Worker.Consumers;

public class WorkerCancelOrderConsumer(TraceForwarder trace) : IConsumer<CancelOrder>
{
    public async Task Consume(ConsumeContext<CancelOrder> context)
    {
        var msg = context.Message;

        await trace.SendAsync(
            "WORKER",
            $"Odebrano CancelOrder z RabbitMQ (Order #{msg.OrderId})",
            "warn",
            msg.Reason
        );

        await Task.Delay(250, context.CancellationToken);

        await trace.SendAsync(
            "PAYU",
            $"DELETE /api/v2_1/orders/PAYU-{msg.OrderId} → płatność anulowana",
            "warn"
        );
    }
}
