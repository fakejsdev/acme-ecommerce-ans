using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class VwKlienciVip
{
    public int UzytkownikId { get; set; }

    public string Email { get; set; } = null!;

    public string Rola { get; set; } = null!;

    public int? LiczbaZamowien { get; set; }

    public decimal? LaczneWydatki { get; set; }

    public decimal? SredniaWartoscZamowienia { get; set; }

    public int? LiczbaZwrotow { get; set; }
}
