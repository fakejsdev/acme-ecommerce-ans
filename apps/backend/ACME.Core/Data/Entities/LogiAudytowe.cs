using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class LogiAudytowe
{
    public int Id { get; set; }

    public int? UzytkownikId { get; set; }

    public string Akcja { get; set; } = null!;

    public string TabelaDocelowa { get; set; } = null!;

    public string? StaryStan { get; set; }

    public string? NowyStan { get; set; }

    public DateTime DataAkcji { get; set; }

    public virtual Uzytkownik? Uzytkownik { get; set; }
}
