using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Opinia
{
    public int Id { get; set; }

    public int ProduktId { get; set; }

    public int UzytkownikId { get; set; }

    public int Ocena { get; set; }

    public string? Tresc { get; set; }

    public virtual Produkt Produkt { get; set; } = null!;

    public virtual Uzytkownik Uzytkownik { get; set; } = null!;
}
