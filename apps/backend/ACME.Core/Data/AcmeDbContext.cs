using System;
using System.Collections.Generic;
using ACME.Core.Data.Entities;
using Microsoft.EntityFrameworkCore;

namespace ACME.Core.Data;

public partial class AcmeDbContext : DbContext
{
    public AcmeDbContext(DbContextOptions<AcmeDbContext> options)
        : base(options)
    {
    }

    public virtual DbSet<Adres> Adres { get; set; }

    public virtual DbSet<ArchiwumKoszyka> ArchiwumKoszyka { get; set; }

    public virtual DbSet<HistoriaCen> HistoriaCen { get; set; }

    public virtual DbSet<Kategoria> Kategoria { get; set; }

    public virtual DbSet<LogiAudytowe> LogiAudytowe { get; set; }

    public virtual DbSet<Opinia> Opinia { get; set; }

    public virtual DbSet<Platnosc> Platnosc { get; set; }

    public virtual DbSet<PozycjaZamowienia> PozycjaZamowienia { get; set; }

    public virtual DbSet<Produkt> Produkt { get; set; }

    public virtual DbSet<Przesylka> Przesylka { get; set; }

    public virtual DbSet<Rola> Rola { get; set; }

    public virtual DbSet<Uzytkownik> Uzytkownik { get; set; }

    public virtual DbSet<VwKlienciVip> VwKlienciVip { get; set; }

    public virtual DbSet<VwRaportSprzedazyKategorii> VwRaportSprzedazyKategorii { get; set; }

    public virtual DbSet<WariantProduktu> WariantProduktu { get; set; }

    public virtual DbSet<Zamowienie> Zamowienie { get; set; }

    public virtual DbSet<ZdjecieProduktu> ZdjecieProduktu { get; set; }

    public virtual DbSet<Zwrot> Zwrot { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Adres>(entity =>
        {
            entity.HasIndex(e => e.UzytkownikId, "IX_Adres_Uzytkownik_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.KodPocztowy)
                .HasMaxLength(10)
                .HasColumnName("kod_pocztowy");
            entity.Property(e => e.Miasto)
                .HasMaxLength(100)
                .HasColumnName("miasto");
            entity.Property(e => e.Ulica)
                .HasMaxLength(150)
                .HasColumnName("ulica");
            entity.Property(e => e.UzytkownikId).HasColumnName("Uzytkownik_id");

            entity.HasOne(d => d.Uzytkownik).WithMany(p => p.Adres)
                .HasForeignKey(d => d.UzytkownikId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Adres_Uzytkownik");
        });

        modelBuilder.Entity<ArchiwumKoszyka>(entity =>
        {
            entity.ToTable("Archiwum_Koszyka");

            entity.HasIndex(e => e.UzytkownikId, "IX_Archiwum_Koszyka_Uzytkownik_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.DataZapisu)
                .HasPrecision(0)
                .HasDefaultValueSql("(getdate())", "DF_Archiwum_Koszyka_DataZapisu")
                .HasColumnName("data_zapisu");
            entity.Property(e => e.RedisPayload).HasColumnName("redis_payload");
            entity.Property(e => e.UzytkownikId).HasColumnName("Uzytkownik_id");

            entity.HasOne(d => d.Uzytkownik).WithMany(p => p.ArchiwumKoszyka)
                .HasForeignKey(d => d.UzytkownikId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Archiwum_Koszyka_Uzytkownik");
        });

        modelBuilder.Entity<HistoriaCen>(entity =>
        {
            entity.ToTable("Historia_Cen");

            entity.HasIndex(e => e.WariantId, "IX_Historia_Cen_Wariant_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.CenaNowa)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("cena_nowa");
            entity.Property(e => e.CenaStara)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("cena_stara");
            entity.Property(e => e.DataZmiany)
                .HasPrecision(0)
                .HasDefaultValueSql("(getdate())", "DF_Historia_Cen_DataZmiany")
                .HasColumnName("data_zmiany");
            entity.Property(e => e.WariantId).HasColumnName("Wariant_id");

            entity.HasOne(d => d.Wariant).WithMany(p => p.HistoriaCen)
                .HasForeignKey(d => d.WariantId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Historia_Cen_Wariant");
        });

        modelBuilder.Entity<Kategoria>(entity =>
        {
            entity.HasIndex(e => e.Nazwa, "UQ_Kategoria_Nazwa").IsUnique();

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.Nazwa)
                .HasMaxLength(150)
                .HasColumnName("nazwa");
        });

        modelBuilder.Entity<LogiAudytowe>(entity =>
        {
            entity.ToTable("Logi_Audytowe");

            entity.HasIndex(e => e.UzytkownikId, "IX_Logi_Audytowe_Uzytkownik_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.Akcja)
                .HasMaxLength(50)
                .HasColumnName("akcja");
            entity.Property(e => e.DataAkcji)
                .HasPrecision(0)
                .HasDefaultValueSql("(getdate())", "DF_Logi_Audytowe_DataAkcji")
                .HasColumnName("data_akcji");
            entity.Property(e => e.NowyStan).HasColumnName("nowy_stan");
            entity.Property(e => e.StaryStan).HasColumnName("stary_stan");
            entity.Property(e => e.TabelaDocelowa)
                .HasMaxLength(50)
                .HasColumnName("tabela_docelowa");
            entity.Property(e => e.UzytkownikId).HasColumnName("Uzytkownik_id");

            entity.HasOne(d => d.Uzytkownik).WithMany(p => p.LogiAudytowe)
                .HasForeignKey(d => d.UzytkownikId)
                .HasConstraintName("FK_Logi_Audytowe_Uzytkownik");
        });

        modelBuilder.Entity<Opinia>(entity =>
        {
            entity.HasIndex(e => e.ProduktId, "IX_Opinia_Produkt_id");

            entity.HasIndex(e => e.UzytkownikId, "IX_Opinia_Uzytkownik_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.Ocena).HasColumnName("ocena");
            entity.Property(e => e.ProduktId).HasColumnName("Produkt_id");
            entity.Property(e => e.Tresc).HasColumnName("tresc");
            entity.Property(e => e.UzytkownikId).HasColumnName("Uzytkownik_id");

            entity.HasOne(d => d.Produkt).WithMany(p => p.Opinia)
                .HasForeignKey(d => d.ProduktId)
                .HasConstraintName("FK_Opinia_Produkt");

            entity.HasOne(d => d.Uzytkownik).WithMany(p => p.Opinia)
                .HasForeignKey(d => d.UzytkownikId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Opinia_Uzytkownik");
        });

        modelBuilder.Entity<Platnosc>(entity =>
        {
            entity.HasIndex(e => e.ZamowienieId, "IX_Platnosc_Zamowienie_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.Kwota)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("kwota");
            entity.Property(e => e.StatusPlatnosci)
                .HasMaxLength(50)
                .HasDefaultValue("Oczekujaca", "DF_Platnosc_Status")
                .HasColumnName("status_platnosci");
            entity.Property(e => e.ZamowienieId).HasColumnName("Zamowienie_id");

            entity.HasOne(d => d.Zamowienie).WithMany(p => p.Platnosc)
                .HasForeignKey(d => d.ZamowienieId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Platnosc_Zamowienie");
        });

        modelBuilder.Entity<PozycjaZamowienia>(entity =>
        {
            entity.ToTable("Pozycja_Zamowienia", tb => tb.HasTrigger("tr_PozycjaZamowienia_MagazynISuma"));

            entity.HasIndex(e => e.WariantId, "IX_Pozycja_Zamowienia_Wariant_id");

            entity.HasIndex(e => e.ZamowienieId, "IX_Pozycja_Zamowienia_Zamowienie_id");

            entity.HasIndex(e => new { e.ZamowienieId, e.WariantId }, "UQ_Pozycja_Zamowienia_Wariant").IsUnique();

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.CenaZakupu)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("cena_zakupu");
            entity.Property(e => e.Ilosc).HasColumnName("ilosc");
            entity.Property(e => e.WariantId).HasColumnName("Wariant_id");
            entity.Property(e => e.ZamowienieId).HasColumnName("Zamowienie_id");

            entity.HasOne(d => d.Wariant).WithMany(p => p.PozycjaZamowienia)
                .HasForeignKey(d => d.WariantId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Pozycja_Zamowienia_Wariant");

            entity.HasOne(d => d.Zamowienie).WithMany(p => p.PozycjaZamowienia)
                .HasForeignKey(d => d.ZamowienieId)
                .HasConstraintName("FK_Pozycja_Zamowienia_Zamowienie");
        });

        modelBuilder.Entity<Produkt>(entity =>
        {
            entity.HasIndex(e => e.KategoriaId, "IX_Produkt_Kategoria_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.KategoriaId).HasColumnName("Kategoria_id");
            entity.Property(e => e.Nazwa)
                .HasMaxLength(255)
                .HasColumnName("nazwa");
            entity.Property(e => e.Opis).HasColumnName("opis");

            entity.HasOne(d => d.Kategoria).WithMany(p => p.Produkt)
                .HasForeignKey(d => d.KategoriaId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Produkt_Kategoria");
        });

        modelBuilder.Entity<Przesylka>(entity =>
        {
            entity.HasIndex(e => e.ZamowienieId, "IX_Przesylka_Zamowienie_id");

            entity.HasIndex(e => e.NrListu, "UQ_Przesylka_NrListu").IsUnique();

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.Kurier)
                .HasMaxLength(50)
                .HasColumnName("kurier");
            entity.Property(e => e.NrListu)
                .HasMaxLength(100)
                .HasColumnName("nr_listu");
            entity.Property(e => e.ZamowienieId).HasColumnName("Zamowienie_id");

            entity.HasOne(d => d.Zamowienie).WithMany(p => p.Przesylka)
                .HasForeignKey(d => d.ZamowienieId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Przesylka_Zamowienie");
        });

        modelBuilder.Entity<Rola>(entity =>
        {
            entity.HasIndex(e => e.Nazwa, "UQ_Rola_Nazwa").IsUnique();

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.Nazwa)
                .HasMaxLength(50)
                .HasColumnName("nazwa");
        });

        modelBuilder.Entity<Uzytkownik>(entity =>
        {
            entity.HasIndex(e => e.RolaId, "IX_Uzytkownik_Rola_id");

            entity.HasIndex(e => e.Email, "UQ_Uzytkownik_Email").IsUnique();

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.Email)
                .HasMaxLength(255)
                .HasColumnName("email");
            entity.Property(e => e.HasloHash)
                .HasMaxLength(255)
                .HasColumnName("haslo_hash");
            entity.Property(e => e.RolaId).HasColumnName("Rola_id");
            entity.Property(e => e.Utworzono)
                .HasPrecision(0)
                .HasDefaultValueSql("(getdate())", "DF_Uzytkownik_Utworzono")
                .HasColumnName("utworzono");

            entity.HasOne(d => d.Rola).WithMany(p => p.Uzytkownik)
                .HasForeignKey(d => d.RolaId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Uzytkownik_Rola");
        });

        modelBuilder.Entity<VwKlienciVip>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_KlienciVIP");

            entity.Property(e => e.Email)
                .HasMaxLength(255)
                .HasColumnName("email");
            entity.Property(e => e.LaczneWydatki)
                .HasColumnType("decimal(38, 2)")
                .HasColumnName("laczne_wydatki");
            entity.Property(e => e.LiczbaZamowien).HasColumnName("liczba_zamowien");
            entity.Property(e => e.LiczbaZwrotow).HasColumnName("liczba_zwrotow");
            entity.Property(e => e.Rola)
                .HasMaxLength(50)
                .HasColumnName("rola");
            entity.Property(e => e.SredniaWartoscZamowienia)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("srednia_wartosc_zamowienia");
            entity.Property(e => e.UzytkownikId).HasColumnName("uzytkownik_id");
        });

        modelBuilder.Entity<VwRaportSprzedazyKategorii>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_RaportSprzedazyKategorii");

            entity.Property(e => e.Kategoria)
                .HasMaxLength(150)
                .HasColumnName("kategoria");
            entity.Property(e => e.KategoriaId).HasColumnName("kategoria_id");
            entity.Property(e => e.LiczbaProduktow).HasColumnName("liczba_produktow");
            entity.Property(e => e.PrzychodBrutto)
                .HasColumnType("decimal(38, 2)")
                .HasColumnName("przychod_brutto");
            entity.Property(e => e.SprzedaneSztuki).HasColumnName("sprzedane_sztuki");
            entity.Property(e => e.SredniaOcenaKategorii)
                .HasColumnType("decimal(3, 2)")
                .HasColumnName("srednia_ocena_kategorii");
            entity.Property(e => e.UdzialProcentowy)
                .HasColumnType("decimal(5, 2)")
                .HasColumnName("udzial_procentowy");
        });

        modelBuilder.Entity<WariantProduktu>(entity =>
        {
            entity.ToTable("Wariant_Produktu", tb => tb.HasTrigger("tr_Wariant_HistoriaCen"));

            entity.HasIndex(e => e.ProduktId, "IX_Wariant_Produktu_Produkt_id");

            entity.HasIndex(e => e.Sku, "UQ_Wariant_Produktu_Sku").IsUnique();

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.CenaAktualna)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("cena_aktualna");
            entity.Property(e => e.Kolor)
                .HasMaxLength(50)
                .HasDefaultValue("Czarny", "DF_Wariant_Kolor")
                .HasColumnName("kolor");
            entity.Property(e => e.ProduktId).HasColumnName("Produkt_id");
            entity.Property(e => e.Rozmiar)
                .HasMaxLength(20)
                .HasDefaultValue("ONE SIZE", "DF_Wariant_Rozmiar")
                .HasColumnName("rozmiar");
            entity.Property(e => e.Sku)
                .HasMaxLength(50)
                .HasColumnName("sku");
            entity.Property(e => e.StanMagazynowy).HasColumnName("stan_magazynowy");

            entity.HasOne(d => d.Produkt).WithMany(p => p.WariantProduktu)
                .HasForeignKey(d => d.ProduktId)
                .HasConstraintName("FK_Wariant_Produktu_Produkt");
        });

        modelBuilder.Entity<Zamowienie>(entity =>
        {
            entity.ToTable(tb => tb.HasTrigger("tr_Zamowienie_AudytStatusu"));

            entity.HasIndex(e => e.AdresId, "IX_Zamowienie_Adres_id");

            entity.HasIndex(e => e.UzytkownikId, "IX_Zamowienie_Uzytkownik_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.AdresId).HasColumnName("Adres_id");
            entity.Property(e => e.DataZlozenia)
                .HasPrecision(0)
                .HasDefaultValueSql("(getdate())", "DF_Zamowienie_DataZlozenia")
                .HasColumnName("data_zlozenia");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .HasDefaultValue("Oczekuje_na_platnosc", "DF_Zamowienie_Status")
                .HasColumnName("status");
            entity.Property(e => e.SumaCalkowita)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("suma_calkowita");
            entity.Property(e => e.UzytkownikId).HasColumnName("Uzytkownik_id");

            entity.HasOne(d => d.Adres).WithMany(p => p.Zamowienie)
                .HasForeignKey(d => d.AdresId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Zamowienie_Adres");

            entity.HasOne(d => d.Uzytkownik).WithMany(p => p.Zamowienie)
                .HasForeignKey(d => d.UzytkownikId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Zamowienie_Uzytkownik");
        });

        modelBuilder.Entity<ZdjecieProduktu>(entity =>
        {
            entity.ToTable("Zdjecie_Produktu");

            entity.HasIndex(e => e.ProduktId, "IX_Zdjecie_Produktu_Produkt_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.ProduktId).HasColumnName("Produkt_id");
            entity.Property(e => e.UrlPlik)
                .HasMaxLength(255)
                .HasColumnName("url_plik");

            entity.HasOne(d => d.Produkt).WithMany(p => p.ZdjecieProduktu)
                .HasForeignKey(d => d.ProduktId)
                .HasConstraintName("FK_Zdjecie_Produktu_Produkt");
        });

        modelBuilder.Entity<Zwrot>(entity =>
        {
            entity.ToTable(tb => tb.HasTrigger("tr_Zwrot_PrzywrocMagazyn"));

            entity.HasIndex(e => e.ZamowienieId, "IX_Zwrot_Zamowienie_id");

            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.Powod).HasColumnName("powod");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .HasDefaultValue("Zgloszony", "DF_Zwrot_Status")
                .HasColumnName("status");
            entity.Property(e => e.ZamowienieId).HasColumnName("Zamowienie_id");

            entity.HasOne(d => d.Zamowienie).WithMany(p => p.Zwrot)
                .HasForeignKey(d => d.ZamowienieId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Zwrot_Zamowienie");
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}
