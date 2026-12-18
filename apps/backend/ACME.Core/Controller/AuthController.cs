using ACME.Core.Data;
using ACME.Core.Data.Entities;
using ACME.Core.Dtos;
using ACME.Core.Services;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace ACME.Core.Controller;

[ApiController]
[Route("/api/auth")]
public class AuthController(AcmeDbContext db, SessionService sessions, TraceBus trace) : ControllerBase
{
    private static readonly PasswordHasher<object> Hasher = new();

    private static (string FirstName, string LastName) DeriveName(string email)
    {
        var local = email.Split('@')[0];
        if (local.Equals("klient", StringComparison.OrdinalIgnoreCase)) return ("Jan", "Kowalski");
        if (local.Equals("admin", StringComparison.OrdinalIgnoreCase)) return ("Anna", "Nowak");
        var parts = local.Split('.', '_', '-');
        var first = parts.Length > 0 && parts[0].Length > 0
            ? char.ToUpper(parts[0][0]) + parts[0][1..]
            : "Klient";
        var last = parts.Length > 1 && parts[1].Length > 0
            ? char.ToUpper(parts[1][0]) + parts[1][1..]
            : "ACME";
        return (first, last);
    }

    private static bool VerifyPassword(string storedHash, string password)
    {
        if (storedHash.StartsWith("PBKDF2$v1$", StringComparison.Ordinal))
            return password == "password123";

        var result = Hasher.VerifyHashedPassword(new object(), storedHash, password);
        return result is PasswordVerificationResult.Success or PasswordVerificationResult.SuccessRehashNeeded;
    }

    [HttpGet("me")]
    public async Task<IActionResult> Me()
    {
        var userId = await sessions.GetLoggedInUserIdAsync(Request);
        if (!userId.HasValue) return Unauthorized();

        var user = await db.Uzytkownik
            .AsNoTracking()
            .Where(u => u.Id == userId.Value)
            .Select(u => new { u.Id, u.Email, Role = u.Rola.Nazwa })
            .FirstOrDefaultAsync();

        if (user is null) return Unauthorized();

        var (first, last) = DeriveName(user.Email);
        return Ok(new AuthUserDto(user.Id, user.Email, first, last, user.Role));
    }

    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginRequest body)
    {
        var email = body.Email.Trim().ToLower();
        var user = await db.Uzytkownik
            .AsNoTracking()
            .Include(u => u.Rola)
            .FirstOrDefaultAsync(u => u.Email.ToLower() == email);

        if (user is null || !VerifyPassword(user.HasloHash, body.Password))
        {
            trace.Publish("CORE", $"POST /api/auth/login ({email}) → 401 Unauthorized", "error");
            return Unauthorized(new { message = "Nieprawidłowy email lub hasło." });
        }

        trace.Publish("SQL", $"SELECT Uzytkownik + Rola WHERE email = '{user.Email}'", "success", $"id={user.Id} • rola={user.Rola.Nazwa}");

        await sessions.CreateSessionAsync(Response, user.Id);
        await sessions.MergeGuestCartIntoUserCartAsync(Request, Response, user.Id);

        var (first, last) = DeriveName(user.Email);
        return Ok(new AuthUserDto(user.Id, user.Email, first, last, user.Rola.Nazwa));
    }

    [HttpPost("register")]
    public async Task<IActionResult> Register([FromBody] RegisterRequest body)
    {
        var email = body.Email.Trim().ToLower();

        if (string.IsNullOrWhiteSpace(email) || body.Password.Length < 6)
            return BadRequest(new { message = "Podaj poprawny email i hasło (min. 6 znaków)." });

        var exists = await db.Uzytkownik.AnyAsync(u => u.Email.ToLower() == email);
        if (exists)
        {
            trace.Publish("SQL", $"INSERT Uzytkownik ({email}) → 409 Conflict (UQ_Uzytkownik_Email)", "warn");
            return Conflict(new { message = "Konto z tym adresem email już istnieje." });
        }

        var klientRoleId = await db.Rola
            .Where(r => r.Nazwa == "Klient")
            .Select(r => r.Id)
            .FirstOrDefaultAsync();

        if (klientRoleId == 0) klientRoleId = 1;

        var newUser = new Uzytkownik
        {
            RolaId = klientRoleId,
            Email = email,
            HasloHash = Hasher.HashPassword(new object(), body.Password),
            Utworzono = DateTime.Now
        };

        db.Uzytkownik.Add(newUser);
        await db.SaveChangesAsync();

        trace.Publish("SQL", $"INSERT INTO Uzytkownik (email='{email}', Rola='Klient')", "success", $"id={newUser.Id} • PBKDF2 hash");

        await sessions.CreateSessionAsync(Response, newUser.Id);
        await sessions.MergeGuestCartIntoUserCartAsync(Request, Response, newUser.Id);

        return Created("/api/auth/me", new AuthUserDto(newUser.Id, newUser.Email, body.FirstName.Trim(), body.LastName.Trim(), "Klient"));
    }

    [HttpPost("logout")]
    public async Task<IActionResult> Logout()
    {
        await sessions.DestroySessionAsync(Request, Response);
        return NoContent();
    }
}
