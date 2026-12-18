namespace ACME.Core.Dtos;

public record ProductVariantDto(string Sku, string Size, string Color, decimal Price, int Stock);

public record ProductDto(
    int Id,
    string Sku,
    string Name,
    string? Description,
    string Category,
    decimal Price,
    string Color,
    string Size,
    int Stock,
    string ImageUrl,
    List<ProductVariantDto>? Variants = null
);