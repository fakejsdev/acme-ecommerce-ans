FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

COPY ACME.Contracts/ACME.Contracts.csproj ACME.Contracts/
COPY ACME.Core/ACME.Core.csproj ACME.Core/
RUN dotnet restore ACME.Core/ACME.Core.csproj

COPY ACME.Contracts/ ACME.Contracts/
COPY ACME.Core/ ACME.Core/
RUN dotnet publish ACME.Core/ACME.Core.csproj -c Release -o /app/publish --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime
WORKDIR /app
COPY --from=build /app/publish .
ENV ASPNETCORE_URLS=http://+:5000
EXPOSE 5000
ENTRYPOINT ["dotnet", "ACME.Core.dll"]
