using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Produkt
{
    public int Id { get; set; }

    public int KategoriaId { get; set; }

    public string Nazwa { get; set; } = null!;

    public string? Opis { get; set; }

    public virtual Kategoria Kategoria { get; set; } = null!;

    public virtual ICollection<Opinia> Opinia { get; set; } = new List<Opinia>();

    public virtual ICollection<WariantProduktu> WariantProduktu { get; set; } = new List<WariantProduktu>();

    public virtual ICollection<ZdjecieProduktu> ZdjecieProduktu { get; set; } = new List<ZdjecieProduktu>();
}
