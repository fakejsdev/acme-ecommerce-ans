using System.Text.Json;
using ACME.Contracts;
using ACME.Core.Data;
using ACME.Core.Data.Entities;
using ACME.Core.Dtos;
using ACME.Core.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StackExchange.Redis;

namespace ACME.Core.Controller;

[ApiController]
[Route("/api/orders")]
public class OrderController(
    AcmeDbContext db,
    IConnectionMultiplexer redis,
    SessionService sessions,
    TraceBus trace) : ControllerBase
{
    private IDatabase RedisDb => redis.GetDatabase();

    private static string NormalizeCourier(string method) => method.ToLower() switch
    {
        "inpost" => "InPost",
        "dpd" => "DPD",
        "dhl" => "DHL",
        _ => "Odbior_Osobisty"
    };

    private static string FormatOrderNumber(int id, DateTime createdAt) =>
        $"ACME-{createdAt.Year}-{id:D6}";

    [HttpGet]
    public async Task<IActionResult> GetMyOrders()
    {
        var userId = await sessions.GetLoggedInUserIdAsync(Request);
        if (!userId.HasValue) return Unauthorized();

        var orders = await db.Zamowienie
            .AsNoTracking()
            .Where(z => z.UzytkownikId == userId.Value)
            .OrderByDescending(z => z.Id)
            .Select(z => new OrderDto(
                z.Id,
                $"ACME-{z.DataZlozenia.Year}-{z.Id:D6}",
                z.DataZlozenia,
                z.Status,
                z.SumaCalkowita,
                z.Przesylka.Select(p => p.Kurier).FirstOrDefault() ?? "InPost",
                z.Przesylka.Select(p => p.NrListu).FirstOrDefault(),
                z.Adres.Ulica,
                z.Adres.KodPocztowy,
                z.Adres.Miasto,
                z.PozycjaZamowienia.Select(pz => new OrderItemDto(
                    pz.Wariant.Sku,
                    pz.Wariant.Produkt.Nazwa,
                    pz.Wariant.Rozmiar,
                    pz.Ilosc,
                    pz.CenaZakupu,
                    pz.Wariant.Produkt.ZdjecieProduktu.Select(img => img.UrlPlik).FirstOrDefault() ?? ""
                )).ToList(),
                z.Zwrot
                    .OrderByDescending(zw => zw.Id)
                    .Select(zw => new OrderRmaDto(zw.Status, zw.Powod))
                    .FirstOrDefault()
            ))
            .ToListAsync();

        trace.Publish("SQL", $"SELECT Zamowienie WHERE Uzytkownik_id = {userId.Value}", "info", $"Znaleziono {orders.Count} zamówień");
        return Ok(orders);
    }

    [HttpPost]
    public async Task<IActionResult> CreateOrder([FromBody] CreateOrderRequest body)
    {
        var cartKey = await sessions.GetCartKeyAsync(Request, Response);
        var entries = await RedisDb.HashGetAllAsync(cartKey);

        if (entries.Length == 0)
            return BadRequest(new { message = "Koszyk jest pusty." });

        var qtyBySku = entries.ToDictionary(e => e.Name.ToString(), e => (int)e.Value);
        var skus = qtyBySku.Keys.ToList();

        var variants = await db.WariantProduktu
            .Include(w => w.Produkt)
                .ThenInclude(p => p.ZdjecieProduktu)
            .Where(w => skus.Contains(w.Sku))
            .ToListAsync();

        if (variants.Count == 0)
            return BadRequest(new { message = "Nie znaleziono produktów z koszyka." });

        foreach (var v in variants)
        {
            if (v.StanMagazynowy < qtyBySku[v.Sku])
                return BadRequest(new { message = $"Brak wystarczającego stanu dla SKU {v.Sku}." });
        }

        var userId = await sessions.GetLoggedInUserIdAsync(Request);
        if (userId.HasValue && !await db.Uzytkownik.AnyAsync(u => u.Id == userId.Value))
            userId = null;

        var customerEmail = body.Email.Trim().ToLower();

        await using var tx = await db.Database.BeginTransactionAsync();
        try
        {
            if (!userId.HasValue)
            {
                var existingUser = await db.Uzytkownik.FirstOrDefaultAsync(u => u.Email.ToLower() == customerEmail);
                if (existingUser is not null)
                {
                    userId = existingUser.Id;
                }
                else
                {
                    var guestUser = new Uzytkownik
                    {
                        RolaId = 1,
                        Email = customerEmail,
                        HasloHash = $"GUEST${Guid.NewGuid():N}",
                        Utworzono = DateTime.Now
                    };
                    db.Uzytkownik.Add(guestUser);
                    await db.SaveChangesAsync();
                    userId = guestUser.Id;
                }
            }

            var adres = new Adres
            {
                UzytkownikId = userId.Value,
                Miasto = body.City.Trim(),
                Ulica = body.Street.Trim(),
                KodPocztowy = body.PostalCode.Trim()
            };
            db.Adres.Add(adres);
            await db.SaveChangesAsync();

            var zamowienie = new Zamowienie
            {
                UzytkownikId = userId.Value,
                AdresId = adres.Id,
                DataZlozenia = DateTime.Now,
                Status = "Oczekuje_na_platnosc",
                SumaCalkowita = 0m
            };
            db.Zamowienie.Add(zamowienie);
            await db.SaveChangesAsync();

            decimal total = 0m;
            foreach (var v in variants)
            {
                var qty = qtyBySku[v.Sku];
                total += v.CenaAktualna * qty;
                db.PozycjaZamowienia.Add(new PozycjaZamowienia
                {
                    ZamowienieId = zamowienie.Id,
                    WariantId = v.Id,
                    Ilosc = qty,
                    CenaZakupu = v.CenaAktualna
                });
            }

            var courier = NormalizeCourier(body.ShippingMethod);
            var orderNumber = FormatOrderNumber(zamowienie.Id, zamowienie.DataZlozenia);
            var trackingNumber = $"PL-{zamowienie.DataZlozenia.Year}-{zamowienie.Id:D6}";

            db.Platnosc.Add(new Platnosc
            {
                ZamowienieId = zamowienie.Id,
                StatusPlatnosci = "Oczekujaca",
                Kwota = total
            });

            db.Przesylka.Add(new Przesylka
            {
                ZamowienieId = zamowienie.Id,
                NrListu = trackingNumber,
                Kurier = courier
            });

            var correlationId = Guid.NewGuid();
            var evt = new OrderCreated(
                correlationId,
                zamowienie.Id,
                orderNumber,
                total,
                customerEmail,
                body.PaymentMethod
            );

            db.OutboxMessages.Add(new OutboxMessage
            {
                Id = Guid.NewGuid(),
                Type = nameof(OrderCreated),
                Payload = JsonSerializer.Serialize(evt),
                OccurredAt = DateTime.UtcNow
            });

            await db.SaveChangesAsync();
            await tx.CommitAsync();

            await RedisDb.KeyDeleteAsync(cartKey);

            trace.Publish("SQL", $"TX COMMIT: Zamowienie ({orderNumber}) + Pozycje + OutboxMessages", "success", $"Trigger zdjął stan • kwota: {total:F2} zł");
            trace.Publish("REDIS", $"DEL {cartKey}", "info", "Wyczyszczono koszyk po złożeniu zamówienia");

            var dto = new OrderDto(
                zamowienie.Id,
                orderNumber,
                zamowienie.DataZlozenia,
                zamowienie.Status,
                total,
                courier,
                trackingNumber,
                adres.Ulica,
                adres.KodPocztowy,
                adres.Miasto,
                variants.Select(v => new OrderItemDto(
                    v.Sku,
                    v.Produkt.Nazwa,
                    v.Rozmiar,
                    qtyBySku[v.Sku],
                    v.CenaAktualna,
                    v.Produkt.ZdjecieProduktu.Select(img => img.UrlPlik).FirstOrDefault() ?? ""
                )).ToList(),
                null
            );

            return Created($"/api/orders/{zamowienie.Id}", dto);
        }
        catch (Exception ex)
        {
            await tx.RollbackAsync();
            trace.Publish("SQL", $"TX ROLLBACK przy tworzeniu zamówienia: {ex.Message}", "error");
            return BadRequest(new { message = "Nie udało się utworzyć zamówienia.", detail = ex.Message });
        }
    }

    [HttpPost("{id:int}/pay")]
    public async Task<IActionResult> SimulatePayment(int id)
    {
        var order = await db.Zamowienie
            .Include(z => z.Uzytkownik)
            .FirstOrDefaultAsync(z => z.Id == id);

        if (order is null) return NotFound();

        var orderNumber = FormatOrderNumber(order.Id, order.DataZlozenia);
        var evt = new PaymentCompleted(
            Guid.NewGuid(),
            order.Id,
            orderNumber,
            order.Uzytkownik.Email,
            $"PAYU-{order.Id}"
        );

        db.OutboxMessages.Add(new OutboxMessage
        {
            Id = Guid.NewGuid(),
            Type = nameof(PaymentCompleted),
            Payload = JsonSerializer.Serialize(evt),
            OccurredAt = DateTime.UtcNow
        });

        await db.SaveChangesAsync();

        trace.Publish("CORE", $"Zapisano PaymentCompleted w Outbox (Order #{id})", "info", "OutboxRelay → RabbitMQ → ACME.Worker → MarkOrderPaid → ACME.Core");

        return Accepted(new { order.Id, status = "Oplacone" });
    }

    [HttpPost("{id:int}/cancel")]
    public async Task<IActionResult> CancelOrder(int id)
    {
        var exists = await db.Zamowienie.AnyAsync(z => z.Id == id);
        if (!exists) return NotFound();

        db.OutboxMessages.Add(new OutboxMessage
        {
            Id = Guid.NewGuid(),
            Type = nameof(CancelOrder),
            Payload = JsonSerializer.Serialize(new CancelOrder(Guid.NewGuid(), id, "Anulowane przez klienta")),
            OccurredAt = DateTime.UtcNow
        });

        await db.SaveChangesAsync();

        trace.Publish("CORE", $"Zapisano CancelOrder w Outbox (Order #{id})", "warn", "OutboxRelay → RabbitMQ → ACME.Worker & ACME.Core");
        return Accepted(new { id, status = "Anulowane" });
    }

    [HttpPost("{id:int}/timeout")]
    public async Task<IActionResult> SimulatePaymentTimeout(int id)
    {
        var exists = await db.Zamowienie.AnyAsync(z => z.Id == id);
        if (!exists) return NotFound();

        db.OutboxMessages.Add(new OutboxMessage
        {
            Id = Guid.NewGuid(),
            Type = nameof(CancelOrder),
            Payload = JsonSerializer.Serialize(new CancelOrder(Guid.NewGuid(), id, "Przekroczono czas płatności PayU (15 min)")),
            OccurredAt = DateTime.UtcNow
        });

        await db.SaveChangesAsync();

        trace.Publish("SAGA", $"PaymentTimeout (15 min) dla zamówienia #{id} → Outbox", "error", "OutboxRelay → RabbitMQ → kompensacja w ACME.Worker & ACME.Core");
        return Accepted(new { id, status = "Anulowane" });
    }

    [HttpPost("{id:int}/rma")]
    public async Task<IActionResult> RequestRma(int id, [FromBody] CreateRmaRequest body)
    {
        if (string.IsNullOrWhiteSpace(body.Reason) || body.Reason.Trim().Length < 3)
            return BadRequest(new { message = "Podaj powód zwrotu." });

        var exists = await db.Zamowienie.AnyAsync(z => z.Id == id);
        if (!exists) return NotFound();

        var zwrot = new Zwrot
        {
            ZamowienieId = id,
            Status = "Zgloszony",
            Powod = body.Reason.Trim()
        };

        db.Zwrot.Add(zwrot);
        await db.SaveChangesAsync();

        trace.Publish("SQL", $"INSERT INTO Zwrot (Zamowienie_id={id}, status='Zgloszony')", "warn", body.Reason.Trim());
        return Created($"/api/orders/{id}/rma", new OrderRmaDto(zwrot.Status, zwrot.Powod));
    }

    [HttpPost("{id:int}/rma/approve")]
    public async Task<IActionResult> ApproveRma(int id)
    {
        var zwrot = await db.Zwrot
            .OrderByDescending(z => z.Id)
            .FirstOrDefaultAsync(z => z.ZamowienieId == id);

        if (zwrot is null) return NotFound();

        zwrot.Status = "Zaakceptowany";
        await db.SaveChangesAsync();

        trace.Publish("SQL", $"UPDATE Zwrot SET status='Zaakceptowany' (Zamowienie_id={id})", "success", "Trigger tr_Zwrot_PrzywrocMagazyn przywrócił stan magazynowy!");
        return Ok(new OrderRmaDto(zwrot.Status, zwrot.Powod));
    }
}
