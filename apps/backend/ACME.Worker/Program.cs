using ACME.Worker.Services;
using MassTransit;

var builder = Host.CreateApplicationBuilder(args);

builder.Services.AddHttpClient("trace", client =>
{
    client.Timeout = TimeSpan.FromSeconds(2);
});
builder.Services.AddSingleton<TraceForwarder>();

builder.Services.AddMassTransit(x =>
{
    x.AddConsumers(typeof(Program).Assembly);

    x.UsingRabbitMq((context, cfg) =>
    {
        var host = builder.Configuration["RabbitMQ:Host"] ?? "localhost";
        var user = builder.Configuration["RabbitMQ:Username"] ?? "acme";
        var pass = builder.Configuration["RabbitMQ:Password"] ?? "elotroelomorelo3310XD!";

        cfg.Host(host, "/", h =>
        {
            h.Username(user);
            h.Password(pass);
        });

        cfg.ConfigureEndpoints(context);
    });
});

var host = builder.Build();
host.Run();
