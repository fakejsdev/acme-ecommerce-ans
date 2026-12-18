using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class WariantProduktu
{
    public int Id { get; set; }

    public int ProduktId { get; set; }

    public string Sku { get; set; } = null!;

    public string Rozmiar { get; set; } = null!;

    public string Kolor { get; set; } = null!;

    public decimal CenaAktualna { get; set; }

    public int StanMagazynowy { get; set; }

    public virtual ICollection<HistoriaCen> HistoriaCen { get; set; } = new List<HistoriaCen>();

    public virtual ICollection<PozycjaZamowienia> PozycjaZamowienia { get; set; } = new List<PozycjaZamowienia>();

    public virtual Produkt Produkt { get; set; } = null!;
}
