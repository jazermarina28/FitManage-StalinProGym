-- Datos ficticios para una base inicializada de ensayo. No se ejecuta en producción.
SET XACT_ABORT ON;
IF LEFT(DB_NAME(),18) <> 'StalinProGym_Test_' THROW 51140,'Seleccione una base StalinProGym_Test_.',1;
BEGIN TRANSACTION;
DECLARE @sede bigint=(SELECT MIN(SedeId) FROM gym.Sede WHERE Habilitada=1);
IF @sede IS NULL THROW 51141,'Inicialice al menos una sede.',1;
IF NOT EXISTS(SELECT 1 FROM gym.Producto WHERE Nombre=N'Agua de muestra' AND SedeId=@sede)
    INSERT gym.Producto(SedeId,Nombre,Precio,Stock,Minimo) VALUES(@sede,N'Agua de muestra',2.50,12,3);
IF NOT EXISTS(SELECT 1 FROM gym.Producto WHERE Nombre=N'Toalla de muestra' AND SedeId=@sede)
    INSERT gym.Producto(SedeId,Nombre,Precio,Stock,Minimo) VALUES(@sede,N'Toalla de muestra',15.00,2,2);
COMMIT;
