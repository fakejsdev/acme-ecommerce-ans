using ACME.Contracts;
using ACME.Core.Data;
using ACME.Core.Services;
using MassTransit;
using Microsoft.EntityFrameworkCore;

namespace ACME.Core.Consumers;

public class MarkOrderPaidConsumer(AcmeDbContext db, TraceBus trace) : IConsumer<MarkOrderPaid>
{
    public async Task Consume(ConsumeContext<MarkOrderPaid> context)
    {
        var msg = context.Message;
        trace.Publish("SAGA", $"Odebrano MarkOrderPaid z RabbitMQ (Order #{msg.OrderId})", "info", $"ExternalId={msg.ExternalPaymentId}");

        var order = await db.Zamowienie
            .Include(z => z.Platnosc)
            .Include(z => z.Uzytkownik)
            .FirstOrDefaultAsync(z => z.Id == msg.OrderId, context.CancellationToken);

        if (order is null) return;

        order.Status = "Oplacone";
        foreach (var p in order.Platnosc)
            p.StatusPlatnosci = "Zatwierdzona";

        await db.SaveChangesAsync(context.CancellationToken);

        trace.Publish("SQL", $"UPDATE Zamowienie SET status='Oplacone' (id={order.Id})", "success", "Trigger tr_Zamowienie_AudytStatusu zapisał audyt");

        var orderNumber = $"ACME-{order.DataZlozenia.Year}-{order.Id:D6}";
        await context.Publish(
            new SendOrderEmail(
                msg.CorrelationId,
                order.Uzytkownik.Email,
                orderNumber,
                $"Zamówienie {orderNumber} zostało opłacone!",
                $"Płatność {msg.ExternalPaymentId} zatwierdzona ({order.SumaCalkowita:F2} zł). Przekazano do pakowania."
            ),
            context.CancellationToken
        );
    }
}
