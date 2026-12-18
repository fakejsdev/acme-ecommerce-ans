FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

COPY ACME.Contracts/ACME.Contracts.csproj ACME.Contracts/
COPY ACME.Worker/ACME.Worker.csproj ACME.Worker/
RUN dotnet restore ACME.Worker/ACME.Worker.csproj

COPY ACME.Contracts/ ACME.Contracts/
COPY ACME.Worker/ ACME.Worker/
RUN dotnet publish ACME.Worker/ACME.Worker.csproj -c Release -o /app/publish --no-restore

FROM mcr.microsoft.com/dotnet/runtime:10.0 AS runtime
WORKDIR /app
COPY --from=build /app/publish .
ENTRYPOINT ["dotnet", "ACME.Worker.dll"]
