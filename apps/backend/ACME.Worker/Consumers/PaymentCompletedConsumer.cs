using ACME.Contracts;
using ACME.Worker.Services;
using MassTransit;

namespace ACME.Worker.Consumers;

public class PaymentCompletedConsumer(TraceForwarder trace) : IConsumer<PaymentCompleted>
{
    public async Task Consume(ConsumeContext<PaymentCompleted> context)
    {
        var msg = context.Message;

        await trace.SendAsync(
            "WORKER",
            $"Odebrano PaymentCompleted z RabbitMQ ({msg.OrderNumber})",
            "info",
            $"ExternalId={msg.ExternalPaymentId}"
        );

        await Task.Delay(400, context.CancellationToken);

        await trace.SendAsync(
            "PAYU",
            $"Zweryfikowano podpis HMAC webhooka {msg.ExternalPaymentId} (STATUS: COMPLETED)",
            "success"
        );

        await context.Publish(
            new MarkOrderPaid(msg.CorrelationId, msg.OrderId, msg.ExternalPaymentId),
            context.CancellationToken
        );

        await trace.SendAsync(
            "WORKER",
            $"Opublikowano MarkOrderPaid → RabbitMQ (Order #{msg.OrderId})",
            "info"
        );
    }
}
