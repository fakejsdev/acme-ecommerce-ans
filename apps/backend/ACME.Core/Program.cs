using ACME.Core.Data;
using ACME.Core.Services;
using Microsoft.EntityFrameworkCore;
using StackExchange.Redis;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddSingleton<TraceBus>();
builder.Services.AddSingleton<SessionService>();

builder.Services.AddDbContext<AcmeDbContext>(
    option => option.UseSqlServer(builder.Configuration.GetConnectionString("Default"))
);
builder.Services.AddSingleton<IConnectionMultiplexer>(_ =>
    ConnectionMultiplexer.Connect(builder.Configuration.GetConnectionString("Redis")!));

builder.Services.AddCors(opt =>
    opt.AddPolicy("Web", p => p
        .WithOrigins("http://localhost:3000")
        .AllowAnyHeader()
        .AllowAnyMethod()
        .AllowCredentials()));

builder.Services.AddOpenApi();
builder.Services.AddControllers();

var app = builder.Build();

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

app.UseCors("Web");
app.MapControllers();

app.Run();