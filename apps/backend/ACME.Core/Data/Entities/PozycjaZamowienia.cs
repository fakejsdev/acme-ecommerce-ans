using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class PozycjaZamowienia
{
    public int Id { get; set; }

    public int ZamowienieId { get; set; }

    public int WariantId { get; set; }

    public int Ilosc { get; set; }

    public decimal CenaZakupu { get; set; }

    public virtual WariantProduktu Wariant { get; set; } = null!;

    public virtual Zamowienie Zamowienie { get; set; } = null!;
}
