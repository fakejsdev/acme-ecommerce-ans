using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Zamowienie
{
    public int Id { get; set; }

    public int UzytkownikId { get; set; }

    public int AdresId { get; set; }

    public DateTime DataZlozenia { get; set; }

    public string Status { get; set; } = null!;

    public decimal SumaCalkowita { get; set; }

    public virtual Adres Adres { get; set; } = null!;

    public virtual ICollection<Platnosc> Platnosc { get; set; } = new List<Platnosc>();

    public virtual ICollection<PozycjaZamowienia> PozycjaZamowienia { get; set; } = new List<PozycjaZamowienia>();

    public virtual ICollection<Przesylka> Przesylka { get; set; } = new List<Przesylka>();

    public virtual Uzytkownik Uzytkownik { get; set; } = null!;

    public virtual ICollection<Zwrot> Zwrot { get; set; } = new List<Zwrot>();
}
