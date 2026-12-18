using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Kategoria
{
    public int Id { get; set; }

    public string Nazwa { get; set; } = null!;

    public virtual ICollection<Produkt> Produkt { get; set; } = new List<Produkt>();
}
