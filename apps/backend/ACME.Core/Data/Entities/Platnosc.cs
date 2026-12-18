using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Platnosc
{
    public int Id { get; set; }

    public int ZamowienieId { get; set; }

    public string StatusPlatnosci { get; set; } = null!;

    public decimal Kwota { get; set; }

    public virtual Zamowienie Zamowienie { get; set; } = null!;
}
