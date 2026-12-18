using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class ZdjecieProduktu
{
    public int Id { get; set; }

    public int ProduktId { get; set; }

    public string UrlPlik { get; set; } = null!;

    public virtual Produkt Produkt { get; set; } = null!;
}
