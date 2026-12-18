using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Zwrot
{
    public int Id { get; set; }

    public int ZamowienieId { get; set; }

    public string Status { get; set; } = null!;

    public string Powod { get; set; } = null!;

    public virtual Zamowienie Zamowienie { get; set; } = null!;
}
