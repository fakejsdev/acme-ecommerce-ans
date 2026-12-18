namespace ACME.Contracts;

public record OrderCreated(
    Guid CorrelationId,
    int OrderId,
    string OrderNumber,
    decimal TotalAmount,
    string CustomerEmail,
    string PaymentMethod
);

public record PaymentInitialized(Guid CorrelationId, string ExternalPaymentId, string PaymentUrl);
public record PaymentCompleted(Guid CorrelationId, int OrderId, string OrderNumber, string CustomerEmail, string ExternalPaymentId);
public record PaymentFailed(Guid CorrelationId, string Reason);

public record CreatePayment(Guid CorrelationId, int OrderId, decimal Amount, string PaymentMethod);
public record CancelPayment(Guid CorrelationId, string ExternalPaymentId);
public record MarkOrderPaid(Guid CorrelationId, int OrderId, string ExternalPaymentId);
public record CancelOrder(Guid CorrelationId, int OrderId, string Reason);
public record SendOrderEmail(Guid CorrelationId, string Email, string OrderNumber, string Subject, string Body);