FROM mcr.microsoft.com/dotnet/aspnet:9.0 AS base
WORKDIR /app
EXPOSE 8080

FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
WORKDIR /src
COPY ["src/TiosMonitoringDemo.Api/TiosMonitoringDemo.Api.csproj", "src/TiosMonitoringDemo.Api/"]
RUN dotnet restore "src/TiosMonitoringDemo.Api/TiosMonitoringDemo.Api.csproj"
COPY . .
WORKDIR "/src/src/TiosMonitoringDemo.Api"
RUN dotnet build "TiosMonitoringDemo.Api.csproj" -c Release -o /app/build

FROM build AS publish
RUN dotnet publish "TiosMonitoringDemo.Api.csproj" -c Release -o /app/publish

FROM base AS final
WORKDIR /app
COPY --from=publish /app/publish .

# Create logs directory
RUN mkdir -p /app/logs

ENTRYPOINT ["dotnet", "TiosMonitoringDemo.Api.dll"]