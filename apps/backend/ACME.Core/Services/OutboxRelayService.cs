using System.Text.Json;
using ACME.Contracts;
using ACME.Core.Data;
using MassTransit;
using Microsoft.EntityFrameworkCore;

namespace ACME.Core.Services;

public class OutboxRelayService(IServiceScopeFactory scopeFactory, TraceBus trace) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await ProcessBatchAsync(stoppingToken);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                trace.Publish("OUTBOX", $"Outbox relay error: {ex.Message}", "error");
            }

            await Task.Delay(1000, stoppingToken);
        }
    }

    private async Task ProcessBatchAsync(CancellationToken ct)
    {
        using var scope = scopeFactory.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AcmeDbContext>();
        var publishEndpoint = scope.ServiceProvider.GetRequiredService<IPublishEndpoint>();

        var pending = await db.OutboxMessages
            .Where(m => m.ProcessedAt == null)
            .OrderBy(m => m.OccurredAt)
            .Take(20)
            .ToListAsync(ct);

        if (pending.Count == 0) return;

        foreach (var msg in pending)
        {
            try
            {
                object? evt = msg.Type switch
                {
                    nameof(OrderCreated) => JsonSerializer.Deserialize<OrderCreated>(msg.Payload),
                    nameof(PaymentCompleted) => JsonSerializer.Deserialize<PaymentCompleted>(msg.Payload),
                    nameof(CancelOrder) => JsonSerializer.Deserialize<CancelOrder>(msg.Payload),
                    _ => null
                };

                if (evt is not null)
                {
                    await publishEndpoint.Publish(evt, evt.GetType(), ct);
                    trace.Publish("OUTBOX", $"Published {msg.Type} → RabbitMQ", "info", $"OutboxId={msg.Id}");
                }
                else
                {
                    trace.Publish("OUTBOX", $"Nieznany typ wiadomości: {msg.Type}", "warn", $"OutboxId={msg.Id}");
                }

                msg.ProcessedAt = DateTime.UtcNow;
                msg.Error = null;
            }
            catch (Exception ex)
            {
                msg.Error = ex.Message;
                trace.Publish("OUTBOX", $"Błąd publikacji {msg.Type}: {ex.Message}", "error", $"OutboxId={msg.Id}");
            }
        }

        await db.SaveChangesAsync(ct);
    }
}
