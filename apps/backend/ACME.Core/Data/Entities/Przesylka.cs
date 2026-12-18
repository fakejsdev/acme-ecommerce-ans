using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Przesylka
{
    public int Id { get; set; }

    public int ZamowienieId { get; set; }

    public string NrListu { get; set; } = null!;

    public string Kurier { get; set; } = null!;

    public virtual Zamowienie Zamowienie { get; set; } = null!;
}
