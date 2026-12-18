using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Adres
{
    public int Id { get; set; }

    public int UzytkownikId { get; set; }

    public string Miasto { get; set; } = null!;

    public string Ulica { get; set; } = null!;

    public string KodPocztowy { get; set; } = null!;

    public virtual Uzytkownik Uzytkownik { get; set; } = null!;

    public virtual ICollection<Zamowienie> Zamowienie { get; set; } = new List<Zamowienie>();
}
