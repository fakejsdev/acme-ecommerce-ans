using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class VwRaportSprzedazyKategorii
{
    public int KategoriaId { get; set; }

    public string Kategoria { get; set; } = null!;

    public int? LiczbaProduktow { get; set; }

    public int SprzedaneSztuki { get; set; }

    public decimal PrzychodBrutto { get; set; }

    public decimal? UdzialProcentowy { get; set; }

    public decimal? SredniaOcenaKategorii { get; set; }
}
