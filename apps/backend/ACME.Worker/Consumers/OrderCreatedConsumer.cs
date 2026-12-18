using ACME.Contracts;
using ACME.Worker.Services;
using MassTransit;

namespace ACME.Worker.Consumers;

public class OrderCreatedConsumer(TraceForwarder trace) : IConsumer<OrderCreated>
{
    public async Task Consume(ConsumeContext<OrderCreated> context)
    {
        var msg = context.Message;

        await trace.SendAsync(
            "WORKER",
            $"Odebrano OrderCreated z RabbitMQ ({msg.OrderNumber})",
            "info",
            $"CorrelationId={msg.CorrelationId}"
        );

        await Task.Delay(350, context.CancellationToken);

        await trace.SendAsync(
            "PAYU",
            $"POST /api/v2_1/orders → utworzono płatność PAYU-{msg.OrderId} ({msg.TotalAmount:F2} zł, {msg.PaymentMethod})",
            "info"
        );

        await context.Publish(
            new SendOrderEmail(
                msg.CorrelationId,
                msg.CustomerEmail,
                msg.OrderNumber,
                $"Potwierdzenie złożenia zamówienia {msg.OrderNumber}",
                $"Kwota do zapłaty: {msg.TotalAmount:F2} zł • Metoda: {msg.PaymentMethod}"
            ),
            context.CancellationToken
        );
    }
}
