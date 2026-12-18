namespace ACME.Core.Dtos;

public record ReviewDto(int Id, int ProductId, string AuthorEmail, int Rating, string? Content);
public record CreateReviewRequest(int Rating, string Content, int UserId = 1);