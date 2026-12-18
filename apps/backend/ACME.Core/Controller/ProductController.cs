
using ACME.Core.Data;
using ACME.Core.Dtos;
using ACME.Core.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace ACME.Core.Controller;

[ApiController]
[Route("/api/products")]
public class ProductContoller(AcmeDbContext db, TraceBus trace) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetAll(
        [FromQuery] string? category,
        [FromQuery] decimal? minPrice,
        [FromQuery] decimal? maxPrice,
        [FromQuery] string? sort
    )
    {

        var query = db.WariantProduktu.AsNoTracking();

        var filters = new List<string>();

        if (!string.IsNullOrWhiteSpace(category))
        {
            query = query.Where(r => r.Produkt.Kategoria.Nazwa.ToLower() == category.ToLower());
            filters.Add($"kategoria='{category}'");
        }

        if (minPrice.HasValue)
        {
            query = query.Where(r => r.CenaAktualna >= minPrice);
            filters.Add($"cena>={minPrice}");
        }

        if (maxPrice.HasValue)
        {
            query = query.Where(r => r.CenaAktualna <= maxPrice);
            filters.Add($"cena<={maxPrice}");
        }

        query = sort switch
        {
            "price-asc" => query.OrderBy(r => r.CenaAktualna),
            "price-desc" => query.OrderByDescending(r => r.CenaAktualna),
            _ => query.OrderBy(r => r.Id)
        };

        var products = await query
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
        )).ToListAsync();

        var whereInfo = filters.Count > 0 ? $"WHERE {string.Join(" AND ", filters)}" : "ALL";
        trace.Publish("SQL", $"SELECT Wariant_Produktu {whereInfo}", "info", $"Zwrócono {products.Count} wariantów • sort={sort ?? "default"}");

        return Ok(products);
    }

    [HttpGet("{sku}")]
    public async Task<IActionResult> GetBySku(string sku)
    {
        var product = await db.WariantProduktu
        .AsNoTracking()
        .Where(r => r.Sku == sku)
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
            r.Produkt.ZdjecieProduktu.Select(img => img.UrlPlik).FirstOrDefault() ?? "",
            r.Produkt.WariantProduktu
            .OrderBy(v => v.Id)
            .Select(v => new ProductVariantDto(v.Sku, v.Rozmiar, v.Kolor, v.CenaAktualna, v.StanMagazynowy))
            .ToList()
        )).FirstOrDefaultAsync();

        if (product is null)
        {
            trace.Publish("SQL", $"SELECT Wariant_Produktu WHERE sku = '{sku}' → 404 Not Found", "warn");
            return NotFound();
        }

        trace.Publish("SQL", $"SELECT Wariant_Produktu WHERE sku = '{sku}'", "info", $"Produkt: {product.Name} • wariantów: {product.Variants?.Count ?? 1}");

        return Ok(product);
    }

    [HttpGet("featured")]
    public async Task<IActionResult> GetFeatured()
    {
        var products = await db.Kategoria
            .AsNoTracking()
            .SelectMany(k => k.Produkt
                .SelectMany(p => p.WariantProduktu)
                .OrderBy(w => w.Id)
                .Take(1))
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

        trace.Publish("SQL", "SELECT TOP(1) Wariant_Produktu PER Kategoria (featured)", "info", $"Zwrócono {products.Count} wyróżnionych produktów");

        return Ok(products);
    }

    [HttpGet("{sku}/reviews")]
    public async Task<IActionResult> GetReviews(string sku)
    {
        var productId = await db.WariantProduktu.Where(v => v.Sku == sku).Select(r => (int?)r.ProduktId).FirstOrDefaultAsync();

        if(productId is null) return NotFound();

        var reviews = await db.Opinia
            .AsNoTracking()
            .Where((v) => v.ProduktId == productId)
            .OrderByDescending(o => o.Id)
            .Select(o => new ReviewDto(o.Id, o.ProduktId, o.Uzytkownik.Email, o.Ocena, o.Tresc))
            .ToListAsync();

        trace.Publish("SQL", $"SELECT Opinia JOIN Uzytkownik WHERE Produkt_id = {productId}", "info", $"Znaleziono {reviews.Count} opinii dla {sku}");

        return Ok(reviews);
    }

    [HttpPost("{sku}/reviews")]
    public async Task<IActionResult> AddReview(string sku, [FromBody] CreateReviewRequest body)
    {
        if(body.Rating < 1 || body.Rating > 5)
        {
            return BadRequest("Ocena musi być z zakresu [1 - 5]");
        }

        var productId = await db.WariantProduktu
            .Where(r => r.Sku == sku)
            .Select(r => (int?)r.ProduktId)
            .FirstOrDefaultAsync();
        
        if(productId is null)
        {
            return NotFound();
        }

        var opinia = new Data.Entities.Opinia
        {
            ProduktId = productId.Value,
            UzytkownikId = body.UserId,
            Ocena = body.Rating,
            Tresc = body.Content
        };

        db.Opinia.Add(opinia);
        await db.SaveChangesAsync();

        trace.Publish("SQL", $"INSERT INTO Opinia (Produkt_id={productId}, ocena={body.Rating})", "success", $"Nowy wiersz id={opinia.Id} • SKU={sku}");

        return Created($"/api/products/{sku}/reviews", new {opinia.Id});
    }
}