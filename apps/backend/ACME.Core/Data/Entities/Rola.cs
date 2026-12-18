using System;
using System.Collections.Generic;

namespace ACME.Core.Data.Entities;

public partial class Rola
{
    public int Id { get; set; }

    public string Nazwa { get; set; } = null!;

    public virtual ICollection<Uzytkownik> Uzytkownik { get; set; } = new List<Uzytkownik>();
}
