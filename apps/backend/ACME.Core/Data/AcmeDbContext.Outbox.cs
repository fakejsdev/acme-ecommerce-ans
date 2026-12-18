using ACME.Core.Data.Entities;
using Microsoft.EntityFrameworkCore;

namespace ACME.Core.Data;

public partial class AcmeDbContext
{
    public virtual DbSet<OutboxMessage> OutboxMessages { get; set; }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<OutboxMessage>(entity =>
        {
            entity.ToTable("OutboxMessages", "infra");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Type).HasMaxLength(100);
        });

        modelBuilder.Entity<PozycjaZamowienia>()
            .ToTable("Pozycja_Zamowienia", tb => tb.HasTrigger("tr_PozycjaZamowienia_MagazynISuma"));

        modelBuilder.Entity<Zamowienie>()
            .ToTable("Zamowienie", tb => tb.HasTrigger("tr_Zamowienie_AudytStatusu"));

        modelBuilder.Entity<Zwrot>()
            .ToTable("Zwrot", tb => tb.HasTrigger("tr_Zwrot_PrzywrocMagazyn"));

        modelBuilder.Entity<WariantProduktu>()
            .ToTable("Wariant_Produktu", tb => tb.HasTrigger("tr_Wariant_HistoriaCen"));
    }
}
