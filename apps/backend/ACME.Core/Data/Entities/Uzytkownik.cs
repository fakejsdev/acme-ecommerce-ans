using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Uzytkownik
{
    public int Id { get; set; }

    public int RolaId { get; set; }

    public string Email { get; set; } = null!;

    public string HasloHash { get; set; } = null!;

    public DateTime Utworzono { get; set; }

    public virtual ICollection<Adres> Adres { get; set; } = new List<Adres>();

    public virtual ICollection<ArchiwumKoszyka> ArchiwumKoszyka { get; set; } = new List<ArchiwumKoszyka>();

    public virtual ICollection<LogiAudytowe> LogiAudytowe { get; set; } = new List<LogiAudytowe>();

    public virtual ICollection<Opinia> Opinia { get; set; } = new List<Opinia>();

    public virtual Rola Rola { get; set; } = null!;

    public virtual ICollection<Zamowienie> Zamowienie { get; set; } = new List<Zamowienie>();
}
