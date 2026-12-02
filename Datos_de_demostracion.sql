-- Conjunto ficticio para la demostración de FitManage. Requiere las migraciones 001 a 007.
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF LEFT(DB_NAME(),18) <> 'StalinProGym_Test_' THROW 51140,'Seleccione una base de ensayo StalinProGym_Test_.',1;
BEGIN TRANSACTION;
DECLARE @lock int;
EXEC @lock=sys.sp_getapplock @Resource='FitManage:demo:v2', @LockMode='Exclusive', @LockOwner='Transaction';
IF @lock<0 THROW 51141,'Otra carga mantiene el bloqueo.',1;
DECLARE @sede bigint=(SELECT MIN(SedeId) FROM gym.Sede WHERE Habilitada=1),
 @actor bigint=(SELECT TOP(1) UsuarioId FROM gym.UsuarioPersonal WHERE Habilitado=1 ORDER BY CASE WHEN IdentificadorAcceso='recepcion.demo' THEN 0 ELSE 1 END,UsuarioId),
 @medio bigint=(SELECT MIN(MedioPagoId) FROM gym.MedioPago WHERE Habilitado=1),
 @ahora datetimeoffset(3)=TODATETIMEOFFSET(SYSUTCDATETIME(),'+00:00');
IF @sede IS NULL OR @actor IS NULL OR @medio IS NULL THROW 51142,'Inicialice una sede, un usuario y un medio de pago.',1;
DECLARE @productos TABLE(nombre nvarchar(120),precio decimal(10,2),stock int,minimo int);
INSERT @productos VALUES (N'Agua de muestra',2.50,18,3),(N'Toalla de muestra',15,7,2),
 (N'Banda elástica demo',18,9,3),(N'Guantes demo',32,3,3),(N'Botella reutilizable demo',24,10,3),
 (N'Soga de salto demo',25,8,2),(N'Bebida isotónica demo',5,15,4),(N'Colchoneta demo',45,4,2);
INSERT gym.Producto(SedeId,Nombre,Precio,Stock,Minimo)
 SELECT @sede,nombre,precio,stock,minimo FROM @productos p
 WHERE NOT EXISTS(SELECT 1 FROM gym.Producto x WHERE x.Nombre=p.nombre AND x.SedeId=@sede);
DECLARE @planes TABLE(n int,nombre nvarchar(100) COLLATE Latin1_General_100_CI_AS_SC,meses int,precio decimal(10,2));
INSERT @planes VALUES(0,N'Demo · Fuerza mensual',1,90),(1,N'Demo · Cardio mensual',1,70),(2,N'Demo · Integral trimestral',3,210);
INSERT gym.[Plan](Nombre,TipoOferta,Descripcion,DuracionMeses,PrecioActual,Moneda,Disponible,CreadoPorId,CreadoEn,ActualizadoPorId,ActualizadoEn)
 SELECT nombre,'Regular',N'Oferta de demostración',meses,precio,'PEN',1,@actor,@ahora,@actor,@ahora FROM @planes p
 WHERE NOT EXISTS(SELECT 1 FROM gym.[Plan] x WHERE x.Nombre=p.nombre);
DECLARE @i int=1,@clave varchar(32),@socio bigint,@plan bigint,@meses int,@precio decimal(10,2),@nombre nvarchar(200),
 @fecha datetimeoffset(3),@inicio date,@membresia bigint,@cobro bigint,@completo bit,@venta bigint,@operacion uniqueidentifier,@producto bigint;
WHILE @i<=24
BEGIN
 SET @clave=CONCAT('DEMO-S16-',RIGHT(CONCAT('00',@i),2));
 SELECT @plan=PlanId,@meses=DuracionMeses,@precio=PrecioActual,@nombre=x.Nombre FROM gym.[Plan] x JOIN @planes p ON x.Nombre=p.nombre WHERE p.n=@i%3;
 SET @fecha=DATEADD(day,-CASE WHEN @i%6=0 THEN 98 WHEN @i%6=1 THEN 26 ELSE @i%12 END,@ahora);
 SET @inicio=CONVERT(date,SWITCHOFFSET(@fecha,'-05:00'));
 SET @completo=CASE WHEN @i%4 IN (0,1) THEN 1 ELSE 0 END;
 IF NOT EXISTS(SELECT 1 FROM gym.Socio WHERE CodigoSocio=@clave)
 BEGIN
  INSERT gym.Socio(CodigoSocio,NombreCompleto,CreadoEn,CreadoPorId)
   VALUES(@clave,CONCAT(CHOOSE((@i-1)%8+1,N'Alba',N'Bruno',N'Camila',N'Diego',N'Elena',N'Fabio',N'Inés',N'Mateo'),' ',CHOOSE((@i-1)/8+1,N'Ríos',N'Luna',N'Campos'),N' (demo)'),@fecha,@actor);
  SET @socio=SCOPE_IDENTITY();
  INSERT gym.Membresia(SocioId,PlanId,SedeContratacionId,NombrePlanContratado,VersionOfertaContratada,DuracionMesesContratada,ImporteAcordado,Moneda,ZonaHorariaContratada,FechaInicio,FechaFinExclusiva,DiaReferenciaMensual,EstadoAdministrativo,HabilitadaDesde,CreadaPorId,CreadaEn,ClaveOperacion,HuellaOperacion)
   VALUES(@socio,@plan,@sede,@nombre,1,@meses,@precio,'PEN','America/Lima',@inicio,DATEADD(month,@meses,@inicio),DAY(@inicio),IIF(@completo=1,'Habilitada','PendienteHabilitacion'),IIF(@completo=1,@fecha,NULL),@actor,@fecha,@clave,HASHBYTES('SHA2_256',@clave));
  SET @membresia=SCOPE_IDENTITY();
  INSERT gym.MembresiaSedePermitida VALUES(@membresia,@sede,1);
  IF @i%4<>3
  BEGIN
   INSERT gym.Cobro(MembresiaId,SedeId,UsuarioRegistroId,RegistradoEn,ClaveOperacion,HuellaOperacion) VALUES(@membresia,@sede,@actor,@fecha,@clave,HASHBYTES('SHA2_256',@clave));
   SET @cobro=SCOPE_IDENTITY();
   INSERT gym.Pago(CobroId,MedioPagoId,NumeroLinea,Importe,FechaHoraPago,OrigenRegistro) VALUES(@cobro,@medio,1,IIF(@completo=1,@precio,@precio/2),@fecha,'CobroOriginal');
  END;
  IF @completo=1
   INSERT gym.Asistencia(MembresiaId,SedeId,IngresadoEn,RegistradoEn,UsuarioRegistroId,SaldoEvaluado,ClaveOperacion,HuellaOperacion)
    VALUES(@membresia,@sede,@fecha,@fecha,@actor,0,@clave,HASHBYTES('SHA2_256',@clave));
 END;
 IF @i<=8
 BEGIN
  SET @operacion=CONVERT(uniqueidentifier,CONVERT(binary(16),HASHBYTES('SHA2_256',CONCAT('venta-demo-',@i))));
  IF NOT EXISTS(SELECT 1 FROM gym.Venta WHERE Operacion=@operacion)
  BEGIN
   SELECT @producto=ProductoId FROM gym.Producto WHERE SedeId=@sede AND Nombre=CHOOSE((@i-1)%4+1,N'Agua de muestra',N'Toalla de muestra',N'Banda elástica demo',N'Bebida isotónica demo');
   UPDATE gym.Producto SET Stock=Stock-1 WHERE ProductoId=@producto AND Stock>=1;
   IF @@ROWCOUNT<>1 THROW 51143,'Stock insuficiente para la muestra.',1;
   INSERT gym.Venta(SedeId,UsuarioId,Fecha,Operacion,Huella) VALUES(@sede,@actor,DATEADD(day,1-@i,@ahora),@operacion,HASHBYTES('SHA2_256',CONCAT('venta-demo-',@i)));
   SET @venta=SCOPE_IDENTITY();
   INSERT gym.VentaDetalle(VentaId,ProductoId,Nombre,Cantidad,Precio) SELECT @venta,ProductoId,Nombre,1,Precio FROM gym.Producto WHERE ProductoId=@producto;
  END;
 END;
 SET @i+=1;
END;
COMMIT;
SELECT DB_NAME() AS Base, (SELECT COUNT(*) FROM gym.Socio WHERE CodigoSocio LIKE 'DEMO-S16-%') AS Socios,
 (SELECT COUNT(*) FROM gym.Membresia WHERE ClaveOperacion LIKE 'DEMO-S16-%') AS Membresias,
 (SELECT COUNT(*) FROM gym.Cobro WHERE ClaveOperacion LIKE 'DEMO-S16-%') AS Cobros,
 (SELECT COUNT(*) FROM gym.Asistencia WHERE ClaveOperacion LIKE 'DEMO-S16-%') AS Asistencias, (SELECT COUNT(*) FROM gym.Producto x JOIN @productos p ON x.Nombre=p.nombre WHERE x.SedeId=@sede) AS Productos, (SELECT COUNT(*) FROM gym.Venta WHERE Operacion IN (SELECT CONVERT(uniqueidentifier,CONVERT(binary(16),HASHBYTES('SHA2_256',CONCAT('venta-demo-',n)))) FROM (VALUES(1),(2),(3),(4),(5),(6),(7),(8)) v(n))) AS Ventas;
