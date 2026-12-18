using StackExchange.Redis;

namespace ACME.Core.Services;

public class SessionService(IConnectionMultiplexer redis, TraceBus trace)
{
    public const string AuthCookieName = "acme_ssid";
    public const string CartCookieName = "cart_session_id";
    public static readonly TimeSpan SessionTtl = TimeSpan.FromHours(24);
    public static readonly TimeSpan CartTtl = TimeSpan.FromDays(7);

    private IDatabase RedisDb => redis.GetDatabase();

    public async Task<int?> GetLoggedInUserIdAsync(HttpRequest request)
    {
        if (!request.Cookies.TryGetValue(AuthCookieName, out var ssid) || string.IsNullOrWhiteSpace(ssid))
            return null;

        var val = await RedisDb.StringGetAsync($"session:{ssid}");
        if (!val.HasValue || !int.TryParse(val.ToString(), out var userId))
            return null;

        return userId;
    }

    public async Task<string> CreateSessionAsync(HttpResponse response, int userId)
    {
        var ssid = Guid.NewGuid().ToString("N");
        await RedisDb.StringSetAsync($"session:{ssid}", userId.ToString(), SessionTtl);

        response.Cookies.Append(AuthCookieName, ssid, new CookieOptions
        {
            HttpOnly = true,
            SameSite = SameSiteMode.Lax,
            Expires = DateTimeOffset.UtcNow.Add(SessionTtl),
            Path = "/"
        });

        trace.Publish("REDIS", $"SET session:{ssid[..8]}… → user:{userId}", "success", "HttpOnly cookie acme_ssid • TTL 24h");
        return ssid;
    }

    public async Task DestroySessionAsync(HttpRequest request, HttpResponse response)
    {
        if (request.Cookies.TryGetValue(AuthCookieName, out var ssid) && !string.IsNullOrWhiteSpace(ssid))
        {
            await RedisDb.KeyDeleteAsync($"session:{ssid}");
            trace.Publish("REDIS", $"DEL session:{ssid[..8]}…", "warn");
        }

        response.Cookies.Delete(AuthCookieName, new CookieOptions { Path = "/" });
    }

    public async Task<string> GetCartKeyAsync(HttpRequest request, HttpResponse response)
    {
        var userId = await GetLoggedInUserIdAsync(request);
        if (userId.HasValue)
            return $"cart:user:{userId.Value}";

        if (request.Cookies.TryGetValue(CartCookieName, out var guestId) && !string.IsNullOrWhiteSpace(guestId))
            return $"cart:guest:{guestId}";

        var newGuestId = Guid.NewGuid().ToString("N");
        response.Cookies.Append(CartCookieName, newGuestId, new CookieOptions
        {
            HttpOnly = true,
            SameSite = SameSiteMode.Lax,
            Expires = DateTimeOffset.UtcNow.Add(CartTtl),
            Path = "/"
        });

        return $"cart:guest:{newGuestId}";
    }

    public async Task MergeGuestCartIntoUserCartAsync(HttpRequest request, HttpResponse response, int userId)
    {
        if (!request.Cookies.TryGetValue(CartCookieName, out var guestId) || string.IsNullOrWhiteSpace(guestId))
            return;

        var guestKey = $"cart:guest:{guestId}";
        var userKey = $"cart:user:{userId}";
        var guestItems = await RedisDb.HashGetAllAsync(guestKey);

        if (guestItems.Length > 0)
        {
            foreach (var entry in guestItems)
            {
                await RedisDb.HashIncrementAsync(userKey, entry.Name, (long)entry.Value);
            }
            await RedisDb.KeyExpireAsync(userKey, CartTtl);
            await RedisDb.KeyDeleteAsync(guestKey);

            trace.Publish(
                "REDIS",
                $"MERGE {guestKey[..18]}… → {userKey}",
                "success",
                $"Przeniesiono {guestItems.Length} poz. z koszyka gościa na konto user:{userId}");
        }

        response.Cookies.Delete(CartCookieName, new CookieOptions { Path = "/" });
    }
}
