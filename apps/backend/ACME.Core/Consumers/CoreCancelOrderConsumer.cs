using ACME.Contracts;
using ACME.Core.Data;
using ACME.Core.Services;
using MassTransit;
using Microsoft.EntityFrameworkCore;

namespace ACME.Core.Consumers;

public class CoreCancelOrderConsumer(AcmeDbContext db, TraceBus trace) : IConsumer<CancelOrder>
{
    public async Task Consume(ConsumeContext<CancelOrder> context)
    {
        var msg = context.Message;
        trace.Publish("SAGA", $"Odebrano CancelOrder z RabbitMQ (Order #{msg.OrderId})", "warn", msg.Reason);

        var order = await db.Zamowienie
            .Include(z => z.Platnosc)
            .Include(z => z.Uzytkownik)
            .FirstOrDefaultAsync(z => z.Id == msg.OrderId, context.CancellationToken);

        if (order is null) return;

        order.Status = "Anulowane";
        foreach (var p in order.Platnosc)
            p.StatusPlatnosci = "Odrzucona";

        await db.SaveChangesAsync(context.CancellationToken);

        trace.Publish("SQL", $"UPDATE Zamowienie SET status='Anulowane' (id={order.Id})", "warn", "Trigger tr_Zamowienie_AudytStatusu zapisał audyt");

        var orderNumber = $"ACME-{order.DataZlozenia.Year}-{order.Id:D6}";
        await context.Publish(
            new SendOrderEmail(
                msg.CorrelationId,
                order.Uzytkownik.Email,
                orderNumber,
                $"Zamówienie {orderNumber} zostało anulowane",
                $"Powód: {msg.Reason}"
            ),
            context.CancellationToken
        );
    }
}
