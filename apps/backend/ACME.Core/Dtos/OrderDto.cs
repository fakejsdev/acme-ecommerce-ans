namespace ACME.Core.Dtos;

public record CreateOrderRequest(
    string Email,
    string Street,
    string PostalCode,
    string City,
    string ShippingMethod,
    string PaymentMethod
);

public record CreateRmaRequest(string Reason);

public record OrderItemDto(
    string Sku,
    string Name,
    string Size,
    int Quantity,
    decimal UnitPrice,
    string ImageUrl
);

public record OrderRmaDto(string Status, string Reason);

public record OrderDto(
    int Id,
    string OrderNumber,
    DateTime CreatedAt,
    string Status,
    decimal Total,
    string Courier,
    string? TrackingNumber,
    string Street,
    string PostalCode,
    string City,
    List<OrderItemDto> Items,
    OrderRmaDto? Rma
);