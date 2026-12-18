using ACME.Core.Data;
using ACME.Core.Dtos;
using ACME.Core.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StackExchange.Redis;

namespace ACME.Core.Controller;

[ApiController]
[Route("/api/cart")]
public class CartController(
    IConnectionMultiplexer redis,
    AcmeDbContext db,
    SessionService sessions,
    TraceBus trace) : ControllerBase
{
    private IDatabase RedisDb => redis.GetDatabase();

    [HttpGet]
    public async Task<IActionResult> GetCart()
    {
        var key = await sessions.GetCartKeyAsync(Request, Response);
        var entries = await RedisDb.HashGetAllAsync(key);

        if (entries.Length == 0)
            return Ok(Array.Empty<object>());

        var qtyBySku = entries.ToDictionary(e => e.Name.ToString(), e => (int)e.Value);
        var skus = qtyBySku.Keys.ToList();

        var products = await db.WariantProduktu
            .AsNoTracking()
            .Where(r => skus.Contains(r.Sku))
            .Select(r => new ProductDto(
                r.Id,
                r.Sku,
                r.Produkt.Nazwa,
                r.Produkt.Opis,
                r.Produkt.Kategoria.Nazwa.ToLower(),
                r.CenaAktualna,
                r.Kolor,
                r.Rozmiar,
                r.StanMagazynowy,
                r.Produkt.ZdjecieProduktu.Select(img => img.UrlPlik).FirstOrDefault() ?? ""
            ))
            .ToListAsync();

        var result = products.Select(p => new
        {
            product = p,
            size = p.Size,
            quantity = qtyBySku[p.Sku]
        });

        trace.Publish("REDIS", $"HGETALL {key}", "info", $"Pozycji w koszyku: {products.Count}");
        return Ok(result);
    }
    [HttpPost("items")]
    public async Task<IActionResult> AddItem([FromBody] AddCartItemRequest body)
    {
        if (body.Quantity <= 0) return BadRequest("Ilość musi być > 0.");

        var key = await sessions.GetCartKeyAsync(Request, Response);
        var newQty = await RedisDb.HashIncrementAsync(key, body.Sku, body.Quantity);
        await RedisDb.KeyExpireAsync(key, SessionService.CartTtl);

        trace.Publish("REDIS", $"HINCRBY {key} {body.Sku} +{body.Quantity}", "success", $"Nowa ilość: {newQty} • TTL 7d");
        return Ok(new { sku = body.Sku, quantity = (int)newQty });
    }

    [HttpPut("items/{sku}")]
    public async Task<IActionResult> UpdateItem(string sku, [FromBody] UpdateCartItemRequest body)
    {
        var key = await sessions.GetCartKeyAsync(Request, Response);

        if (body.Quantity <= 0)
        {
            await RedisDb.HashDeleteAsync(key, sku);
            trace.Publish("REDIS", $"HDEL {key} {sku}", "warn");
            return NoContent();
        }

        await RedisDb.HashSetAsync(key, sku, body.Quantity);
        await RedisDb.KeyExpireAsync(key, SessionService.CartTtl);

        trace.Publish("REDIS", $"HSET {key} {sku} = {body.Quantity}", "info");
        return Ok(new { sku, quantity = body.Quantity });
    }

    [HttpDelete("items/{sku}")]
    public async Task<IActionResult> RemoveItem(string sku)
    {
        var key = await sessions.GetCartKeyAsync(Request, Response);
        await RedisDb.HashDeleteAsync(key, sku);

        trace.Publish("REDIS", $"HDEL {key} {sku}", "warn");
        return NoContent();
    }

    [HttpDelete]
    public async Task<IActionResult> ClearCart()
    {
        var key = await sessions.GetCartKeyAsync(Request, Response);
        await RedisDb.KeyDeleteAsync(key);

        trace.Publish("REDIS", $"DEL {key}", "warn");
        return NoContent();
    }
}