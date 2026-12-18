using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class HistoriaCen
{
    public int Id { get; set; }

    public int WariantId { get; set; }

    public decimal CenaStara { get; set; }

    public decimal CenaNowa { get; set; }

    public DateTime DataZmiany { get; set; }

    public virtual WariantProduktu Wariant { get; set; } = null!;
}
