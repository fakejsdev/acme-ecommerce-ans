using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class ArchiwumKoszyka
{
    public int Id { get; set; }

    public int UzytkownikId { get; set; }

    public string RedisPayload { get; set; } = null!;

    public DateTime DataZapisu { get; set; }

    public virtual Uzytkownik Uzytkownik { get; set; } = null!;
}
