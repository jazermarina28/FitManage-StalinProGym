# FitManage · StalinProGym

Entrega final de Taller de Software I, semana 16. Aplicación web local para gestionar socios, membresías, cobros, asistencias, personal, inventario y ventas. Versión 6.0.0.

## Ejecutar una demostración en Windows

Se necesitan el SDK .NET 10, SQL Server Express y la herramienta sqlcmd. La cuenta de Windows debe poder crear una base en la instancia de ensayo. En GitHub, descargue Fuentes.zip y extraiga su contenido. Abra PowerShell en la carpeta donde aparece StalinProGym.sln y ejecute:

```powershell
dotnet publish src/StalinProGym.Web -c Release -o app
.\demostracion\Preparar_demo.ps1 -Servidor '.\SQLEXPRESS'
```

Abra http://localhost:5196/Cuenta/Login. La consola genera credenciales temporales para dueño y recepción y carga 24 socios, 24 membresías, 18 cobros, 12 asistencias, ocho productos y ocho ventas ficticias. Cada ejecución crea una base de ensayo nueva. Desde **Tienda y reportes**, registre una venta, revise el nuevo stock y consulte sus ingresos por fecha.

## Revisar el proyecto

- **src/** contiene la aplicación ASP.NET Core Razor Pages, la lógica de negocio y el acceso a datos.
- **database/** contiene siete migraciones ordenadas y los guiones de datos de muestra y restauración.
- **tests/** contiene cinco proyectos de comprobación. El ensayo de la entrega utiliza dos roles y ejecuta 13 controles con SQL Server.
- **evidencias/pruebas_integracion_6.json** registra los resultados medidos. Los tiempos corresponden a una ejecución local.
- Para una base que ya tenía las migraciones 001–006, aplique database/007_operaciones.sql antes de iniciar la versión 6.0.0.

El piloto con el personal y su conformidad se documentan en el gimnasio.
