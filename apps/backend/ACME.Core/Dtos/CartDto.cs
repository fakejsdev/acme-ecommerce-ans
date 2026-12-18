namespace ACME.Core.Dtos;

public record AddCartItemRequest(string Sku, int Quantity = 1);
public record UpdateCartItemRequest(int Quantity);