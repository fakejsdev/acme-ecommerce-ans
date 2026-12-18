namespace ACME.Core.Dtos;

public record LoginRequest(string Email, string Password);

public record RegisterRequest(string FirstName, string LastName, string Email, string Password);

public record AuthUserDto(int Id, string Email, string FirstName, string LastName, string Role);
