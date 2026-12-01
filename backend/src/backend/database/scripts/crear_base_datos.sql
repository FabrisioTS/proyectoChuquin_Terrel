-- ==========================================================
-- Esquema normalizado de la base de datos veterinaria_db
-- SQL Server (autenticación de Windows)
--
-- Idempotente: se puede ejecutar varias veces sin borrar datos
-- ni duplicar objetos. Funciona tanto en una base nueva como en
-- una base creada con el esquema anterior.
--
-- Orden recomendado desde Python:
--   1) bootstrap_usuarios.sql
--   2) insertar usuarios y perfiles de veterinarios
--   3) este script
-- ==========================================================

-- ==========================================================
-- 1. CATÁLOGOS
-- ==========================================================

IF OBJECT_ID(N'dbo.roles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.roles (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(100)     NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_roles_activo DEFAULT (1),
        CONSTRAINT PK_roles PRIMARY KEY (id),
        CONSTRAINT UX_roles_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.roles WHERE nombre = N'propietario')
    INSERT INTO dbo.roles (nombre) VALUES (N'propietario');
IF NOT EXISTS (SELECT 1 FROM dbo.roles WHERE nombre = N'veterinario')
    INSERT INTO dbo.roles (nombre) VALUES (N'veterinario');
IF NOT EXISTS (SELECT 1 FROM dbo.roles WHERE nombre = N'admin')
    INSERT INTO dbo.roles (nombre) VALUES (N'admin');
GO

IF OBJECT_ID(N'dbo.especies', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.especies (
        id               INT IDENTITY(1,1) NOT NULL,
        codigo           NVARCHAR(20)      NOT NULL,
        nombre           NVARCHAR(50)      NOT NULL,
        codigo_solicitud NVARCHAR(20)      NOT NULL,
        activo           BIT               NOT NULL CONSTRAINT DF_especies_activo DEFAULT (1),
        CONSTRAINT PK_especies PRIMARY KEY (id),
        CONSTRAINT UX_especies_codigo UNIQUE (codigo),
        CONSTRAINT UX_especies_codigo_solicitud UNIQUE (codigo_solicitud)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.especies WHERE codigo = N'CANINO')
    INSERT INTO dbo.especies (codigo, nombre, codigo_solicitud)
    VALUES (N'CANINO', N'Perro', N'perro');
IF NOT EXISTS (SELECT 1 FROM dbo.especies WHERE codigo = N'FELINO')
    INSERT INTO dbo.especies (codigo, nombre, codigo_solicitud)
    VALUES (N'FELINO', N'Gato', N'gato');
IF NOT EXISTS (SELECT 1 FROM dbo.especies WHERE codigo = N'OTRO')
    INSERT INTO dbo.especies (codigo, nombre, codigo_solicitud)
    VALUES (N'OTRO', N'Otro', N'otro');
GO

IF OBJECT_ID(N'dbo.categorias_producto', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.categorias_producto (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(100)     NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_categorias_activo DEFAULT (1),
        CONSTRAINT PK_categorias_producto PRIMARY KEY (id),
        CONSTRAINT UX_categorias_producto_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.categorias_producto WHERE nombre = N'Alimentos')
    INSERT INTO dbo.categorias_producto (nombre) VALUES (N'Alimentos');
IF NOT EXISTS (SELECT 1 FROM dbo.categorias_producto WHERE nombre = N'Juguetes')
    INSERT INTO dbo.categorias_producto (nombre) VALUES (N'Juguetes');
IF NOT EXISTS (SELECT 1 FROM dbo.categorias_producto WHERE nombre = N'Higiene')
    INSERT INTO dbo.categorias_producto (nombre) VALUES (N'Higiene');
IF NOT EXISTS (SELECT 1 FROM dbo.categorias_producto WHERE nombre = N'Salud')
    INSERT INTO dbo.categorias_producto (nombre) VALUES (N'Salud');
IF NOT EXISTS (SELECT 1 FROM dbo.categorias_producto WHERE nombre = N'Accesorios')
    INSERT INTO dbo.categorias_producto (nombre) VALUES (N'Accesorios');
GO

IF OBJECT_ID(N'dbo.estados_cita', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.estados_cita (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(50)      NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_estados_cita_activo DEFAULT (1),
        CONSTRAINT PK_estados_cita PRIMARY KEY (id),
        CONSTRAINT UX_estados_cita_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.estados_cita WHERE nombre = N'Confirmada')
    INSERT INTO dbo.estados_cita (nombre) VALUES (N'Confirmada');
IF NOT EXISTS (SELECT 1 FROM dbo.estados_cita WHERE nombre = N'Pendiente')
    INSERT INTO dbo.estados_cita (nombre) VALUES (N'Pendiente');
IF NOT EXISTS (SELECT 1 FROM dbo.estados_cita WHERE nombre = N'Cancelada')
    INSERT INTO dbo.estados_cita (nombre) VALUES (N'Cancelada');
IF NOT EXISTS (SELECT 1 FROM dbo.estados_cita WHERE nombre = N'Atendida')
    INSERT INTO dbo.estados_cita (nombre) VALUES (N'Atendida');
GO

IF OBJECT_ID(N'dbo.estados_pago', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.estados_pago (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(50)      NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_estados_pago_activo DEFAULT (1),
        CONSTRAINT PK_estados_pago PRIMARY KEY (id),
        CONSTRAINT UX_estados_pago_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.estados_pago WHERE nombre = N'Pagado')
    INSERT INTO dbo.estados_pago (nombre) VALUES (N'Pagado');
IF NOT EXISTS (SELECT 1 FROM dbo.estados_pago WHERE nombre = N'Pendiente')
    INSERT INTO dbo.estados_pago (nombre) VALUES (N'Pendiente');
IF NOT EXISTS (SELECT 1 FROM dbo.estados_pago WHERE nombre = N'Vencido')
    INSERT INTO dbo.estados_pago (nombre) VALUES (N'Vencido');
GO

IF OBJECT_ID(N'dbo.metodos_pago', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.metodos_pago (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(100)     NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_metodos_pago_activo DEFAULT (1),
        CONSTRAINT PK_metodos_pago PRIMARY KEY (id),
        CONSTRAINT UX_metodos_pago_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.metodos_pago WHERE nombre = N'Tarjeta')
    INSERT INTO dbo.metodos_pago (nombre) VALUES (N'Tarjeta');
IF NOT EXISTS (SELECT 1 FROM dbo.metodos_pago WHERE nombre = N'Efectivo')
    INSERT INTO dbo.metodos_pago (nombre) VALUES (N'Efectivo');
IF NOT EXISTS (SELECT 1 FROM dbo.metodos_pago WHERE nombre = N'Yape')
    INSERT INTO dbo.metodos_pago (nombre) VALUES (N'Yape');
IF NOT EXISTS (SELECT 1 FROM dbo.metodos_pago WHERE nombre = N'Plin')
    INSERT INTO dbo.metodos_pago (nombre) VALUES (N'Plin');
IF NOT EXISTS (SELECT 1 FROM dbo.metodos_pago WHERE nombre = N'Transferencia')
    INSERT INTO dbo.metodos_pago (nombre) VALUES (N'Transferencia');
GO

IF OBJECT_ID(N'dbo.tipos_registro', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tipos_registro (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(50)      NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_tipos_registro_activo DEFAULT (1),
        CONSTRAINT PK_tipos_registro PRIMARY KEY (id),
        CONSTRAINT UX_tipos_registro_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.tipos_registro WHERE nombre = N'Vacuna')
    INSERT INTO dbo.tipos_registro (nombre) VALUES (N'Vacuna');
IF NOT EXISTS (SELECT 1 FROM dbo.tipos_registro WHERE nombre = N'Tratamiento')
    INSERT INTO dbo.tipos_registro (nombre) VALUES (N'Tratamiento');
IF NOT EXISTS (SELECT 1 FROM dbo.tipos_registro WHERE nombre = N'Desparasitación')
    INSERT INTO dbo.tipos_registro (nombre) VALUES (N'Desparasitación');
GO

IF OBJECT_ID(N'dbo.servicios', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.servicios (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(120)     NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_servicios_activo DEFAULT (1),
        CONSTRAINT PK_servicios PRIMARY KEY (id),
        CONSTRAINT UX_servicios_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.servicios WHERE nombre = N'Consulta Preventiva')
    INSERT INTO dbo.servicios (nombre) VALUES (N'Consulta Preventiva');
IF NOT EXISTS (SELECT 1 FROM dbo.servicios WHERE nombre = N'Inmunización & Vacunas')
    INSERT INTO dbo.servicios (nombre) VALUES (N'Inmunización & Vacunas');
IF NOT EXISTS (SELECT 1 FROM dbo.servicios WHERE nombre = N'Dermatología Especializada')
    INSERT INTO dbo.servicios (nombre) VALUES (N'Dermatología Especializada');
IF NOT EXISTS (SELECT 1 FROM dbo.servicios WHERE nombre = N'Odontología Canina')
    INSERT INTO dbo.servicios (nombre) VALUES (N'Odontología Canina');
IF NOT EXISTS (SELECT 1 FROM dbo.servicios WHERE nombre = N'Cirugía Programada')
    INSERT INTO dbo.servicios (nombre) VALUES (N'Cirugía Programada');
IF NOT EXISTS (SELECT 1 FROM dbo.servicios WHERE nombre = N'Spa & Grooming Médico')
    INSERT INTO dbo.servicios (nombre) VALUES (N'Spa & Grooming Médico');
GO

IF OBJECT_ID(N'dbo.especialidades', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.especialidades (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(100)     NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_especialidades_activo DEFAULT (1),
        CONSTRAINT PK_especialidades PRIMARY KEY (id),
        CONSTRAINT UX_especialidades_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.especialidades WHERE nombre = N'Medicina General')
    INSERT INTO dbo.especialidades (nombre) VALUES (N'Medicina General');
IF NOT EXISTS (SELECT 1 FROM dbo.especialidades WHERE nombre = N'Cirugía')
    INSERT INTO dbo.especialidades (nombre) VALUES (N'Cirugía');
IF NOT EXISTS (SELECT 1 FROM dbo.especialidades WHERE nombre = N'Dermatología')
    INSERT INTO dbo.especialidades (nombre) VALUES (N'Dermatología');
GO

IF OBJECT_ID(N'dbo.sedes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.sedes (
        id        INT IDENTITY(1,1) NOT NULL,
        nombre    NVARCHAR(100)     NOT NULL,
        direccion NVARCHAR(200)     NULL,
        activo    BIT               NOT NULL CONSTRAINT DF_sedes_activo DEFAULT (1),
        CONSTRAINT PK_sedes PRIMARY KEY (id),
        CONSTRAINT UX_sedes_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.sedes WHERE nombre = N'Sede Central - San Carlos')
    INSERT INTO dbo.sedes (nombre, direccion)
    VALUES (N'Sede Central - San Carlos', N'Av. Francisco Solano 640, Huancayo');
IF NOT EXISTS (SELECT 1 FROM dbo.sedes WHERE nombre = N'Sede Central Parque Túpac')
    INSERT INTO dbo.sedes (nombre, direccion)
    VALUES (N'Sede Central Parque Túpac', N'Parque Túpac Amaru, Huancayo');
GO

IF OBJECT_ID(N'dbo.estados_solicitud', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.estados_solicitud (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(50)      NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_estados_solicitud_activo DEFAULT (1),
        CONSTRAINT PK_estados_solicitud PRIMARY KEY (id),
        CONSTRAINT UX_estados_solicitud_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.estados_solicitud WHERE nombre = N'Pendiente')
    INSERT INTO dbo.estados_solicitud (nombre) VALUES (N'Pendiente');
IF NOT EXISTS (SELECT 1 FROM dbo.estados_solicitud WHERE nombre = N'Atendida')
    INSERT INTO dbo.estados_solicitud (nombre) VALUES (N'Atendida');
IF NOT EXISTS (SELECT 1 FROM dbo.estados_solicitud WHERE nombre = N'Rechazada')
    INSERT INTO dbo.estados_solicitud (nombre) VALUES (N'Rechazada');
IF NOT EXISTS (SELECT 1 FROM dbo.estados_solicitud WHERE nombre = N'Convertida')
    INSERT INTO dbo.estados_solicitud (nombre) VALUES (N'Convertida');
GO

IF OBJECT_ID(N'dbo.turnos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.turnos (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(100)     NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_turnos_activo DEFAULT (1),
        CONSTRAINT PK_turnos PRIMARY KEY (id),
        CONSTRAINT UX_turnos_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.turnos WHERE nombre = N'Mañana (8:00 AM - 12:00 PM)')
    INSERT INTO dbo.turnos (nombre) VALUES (N'Mañana (8:00 AM - 12:00 PM)');
IF NOT EXISTS (SELECT 1 FROM dbo.turnos WHERE nombre = N'Tarde (12:00 PM - 5:00 PM)')
    INSERT INTO dbo.turnos (nombre) VALUES (N'Tarde (12:00 PM - 5:00 PM)');
IF NOT EXISTS (SELECT 1 FROM dbo.turnos WHERE nombre = N'Noche (5:00 PM - 9:00 PM)')
    INSERT INTO dbo.turnos (nombre) VALUES (N'Noche (5:00 PM - 9:00 PM)');
GO

IF OBJECT_ID(N'dbo.planes_cobertura', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.planes_cobertura (
        id     INT IDENTITY(1,1) NOT NULL,
        nombre NVARCHAR(100)     NOT NULL,
        activo BIT               NOT NULL CONSTRAINT DF_planes_cobertura_activo DEFAULT (1),
        CONSTRAINT PK_planes_cobertura PRIMARY KEY (id),
        CONSTRAINT UX_planes_cobertura_nombre UNIQUE (nombre)
    );
END
GO
IF NOT EXISTS (SELECT 1 FROM dbo.planes_cobertura WHERE nombre = N'Plan Preventivo')
    INSERT INTO dbo.planes_cobertura (nombre) VALUES (N'Plan Preventivo');
IF NOT EXISTS (SELECT 1 FROM dbo.planes_cobertura WHERE nombre = N'Plan Preventivo Senior')
    INSERT INTO dbo.planes_cobertura (nombre) VALUES (N'Plan Preventivo Senior');
IF NOT EXISTS (SELECT 1 FROM dbo.planes_cobertura WHERE nombre = N'Plan Esencial Felino')
    INSERT INTO dbo.planes_cobertura (nombre) VALUES (N'Plan Esencial Felino');
GO

-- ==========================================================
-- 2. TABLAS BASE
-- ==========================================================

IF OBJECT_ID(N'dbo.usuarios', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.usuarios (
        id            INT IDENTITY(1,1) NOT NULL,
        nombres       NVARCHAR(100)     NOT NULL,
        apellidos     NVARCHAR(100)     NOT NULL,
        email         NVARCHAR(150)     NOT NULL,
        telefono      NVARCHAR(20)      NOT NULL,
        dni           NVARCHAR(20)      NOT NULL,
        password_hash NVARCHAR(255)     NOT NULL,
        rol_id        INT               NOT NULL,
        CONSTRAINT PK_usuarios PRIMARY KEY (id),
        CONSTRAINT FK_usuarios_rol FOREIGN KEY (rol_id)
            REFERENCES dbo.roles(id) ON DELETE NO ACTION
    );
END
GO

IF OBJECT_ID(N'dbo.veterinarios', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.veterinarios (
        usuario_id         INT               NOT NULL,
        especialidad_id    INT               NOT NULL,
        nombre_mostrado    NVARCHAR(120)     NOT NULL,
        numero_colegiatura NVARCHAR(50)      NULL,
        activo             BIT               NOT NULL CONSTRAINT DF_veterinarios_activo DEFAULT (1),
        CONSTRAINT PK_veterinarios PRIMARY KEY (usuario_id),
        CONSTRAINT FK_veterinarios_usuario FOREIGN KEY (usuario_id)
            REFERENCES dbo.usuarios(id) ON DELETE CASCADE,
        CONSTRAINT FK_veterinarios_especialidad FOREIGN KEY (especialidad_id)
            REFERENCES dbo.especialidades(id) ON DELETE NO ACTION
    );
END
GO

IF OBJECT_ID(N'dbo.productos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.productos (
        id           INT IDENTITY(1,1) NOT NULL,
        nombre       NVARCHAR(150)     NOT NULL,
        categoria_id INT               NOT NULL,
        precio       DECIMAL(10,2)     NOT NULL,
        stock        INT               NOT NULL CONSTRAINT DF_productos_stock DEFAULT (0),
        descripcion  NVARCHAR(600)     NULL,
        emoji        NVARCHAR(20)      NULL,
        imagen       NVARCHAR(300)     NULL,
        activo       BIT               NOT NULL CONSTRAINT DF_productos_activo DEFAULT (1),
        creado_en    DATETIME2(0)      NOT NULL CONSTRAINT DF_productos_creado DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_productos PRIMARY KEY (id),
        CONSTRAINT FK_productos_categoria FOREIGN KEY (categoria_id)
            REFERENCES dbo.categorias_producto(id) ON DELETE NO ACTION,
        CONSTRAINT CK_productos_precio CHECK (precio >= 0),
        CONSTRAINT CK_productos_stock CHECK (stock >= 0)
    );
END
GO

IF OBJECT_ID(N'dbo.mascotas', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.mascotas (
        id           INT IDENTITY(1,1) NOT NULL,
        usuario_id   INT               NULL,
        nombre       NVARCHAR(100)     NOT NULL,
        especie_id   INT               NOT NULL,
        raza         NVARCHAR(80)      NULL,
        edad         INT               NULL,
        sexo         NVARCHAR(20)      NULL,
        peso         DECIMAL(6,2)      NULL,
        cobertura_id INT               NULL,
        foto         NVARCHAR(300)     NULL,
        activo       BIT               NOT NULL CONSTRAINT DF_mascotas_activo DEFAULT (1),
        creado_en    DATETIME2(0)      NOT NULL CONSTRAINT DF_mascotas_creado DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_mascotas PRIMARY KEY (id),
        CONSTRAINT FK_mascotas_usuario FOREIGN KEY (usuario_id)
            REFERENCES dbo.usuarios(id) ON DELETE SET NULL,
        CONSTRAINT FK_mascotas_especie FOREIGN KEY (especie_id)
            REFERENCES dbo.especies(id) ON DELETE NO ACTION,
        CONSTRAINT FK_mascotas_cobertura FOREIGN KEY (cobertura_id)
            REFERENCES dbo.planes_cobertura(id) ON DELETE NO ACTION,
        CONSTRAINT CK_mascotas_edad CHECK (edad IS NULL OR edad >= 0),
        CONSTRAINT CK_mascotas_peso CHECK (peso IS NULL OR peso >= 0)
    );
END
GO

IF OBJECT_ID(N'dbo.citas', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.citas (
        id             INT IDENTITY(1,1) NOT NULL,
        usuario_id     INT               NULL,
        mascota_id     INT               NOT NULL,
        veterinario_id INT               NULL,
        servicio_id    INT               NULL,
        motivo         NVARCHAR(200)     NOT NULL,
        fecha          DATE              NOT NULL,
        hora           TIME(0)           NOT NULL,
        sede_id        INT               NULL,
        estado_id      INT               NOT NULL,
        indicaciones   NVARCHAR(500)     NULL,
        creado_en      DATETIME2(0)      NOT NULL CONSTRAINT DF_citas_creado DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_citas PRIMARY KEY (id),
        CONSTRAINT FK_citas_usuario FOREIGN KEY (usuario_id)
            REFERENCES dbo.usuarios(id) ON DELETE SET NULL,
        CONSTRAINT FK_citas_mascota FOREIGN KEY (mascota_id)
            REFERENCES dbo.mascotas(id) ON DELETE NO ACTION,
        CONSTRAINT FK_citas_veterinario FOREIGN KEY (veterinario_id)
            REFERENCES dbo.usuarios(id) ON DELETE NO ACTION,
        CONSTRAINT FK_citas_servicio FOREIGN KEY (servicio_id)
            REFERENCES dbo.servicios(id) ON DELETE NO ACTION,
        CONSTRAINT FK_citas_sede FOREIGN KEY (sede_id)
            REFERENCES dbo.sedes(id) ON DELETE NO ACTION,
        CONSTRAINT FK_citas_estado FOREIGN KEY (estado_id)
            REFERENCES dbo.estados_cita(id) ON DELETE NO ACTION
    );
END
GO

IF OBJECT_ID(N'dbo.vacunas', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.vacunas (
        id               INT IDENTITY(1,1) NOT NULL,
        usuario_id       INT               NULL,
        mascota_id       INT               NOT NULL,
        veterinario_id   INT               NULL,
        nombre           NVARCHAR(150)     NOT NULL,
        tipo_id          INT               NOT NULL,
        fecha_aplicacion DATE              NOT NULL,
        proxima_dosis    DATE              NULL,
        lote             NVARCHAR(50)      NULL,
        observaciones    NVARCHAR(500)     NULL,
        creado_en        DATETIME2(0)      NOT NULL CONSTRAINT DF_vacunas_creado DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_vacunas PRIMARY KEY (id),
        CONSTRAINT FK_vacunas_usuario FOREIGN KEY (usuario_id)
            REFERENCES dbo.usuarios(id) ON DELETE SET NULL,
        CONSTRAINT FK_vacunas_mascota FOREIGN KEY (mascota_id)
            REFERENCES dbo.mascotas(id) ON DELETE NO ACTION,
        CONSTRAINT FK_vacunas_veterinario FOREIGN KEY (veterinario_id)
            REFERENCES dbo.usuarios(id) ON DELETE NO ACTION,
        CONSTRAINT FK_vacunas_tipo FOREIGN KEY (tipo_id)
            REFERENCES dbo.tipos_registro(id) ON DELETE NO ACTION
    );
END
GO

IF OBJECT_ID(N'dbo.historial', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.historial (
        id             INT IDENTITY(1,1) NOT NULL,
        usuario_id     INT               NULL,
        mascota_id     INT               NOT NULL,
        veterinario_id INT               NULL,
        fecha          DATE              NOT NULL,
        motivo         NVARCHAR(200)     NULL,
        diagnostico    NVARCHAR(500)     NULL,
        tratamiento    NVARCHAR(500)     NULL,
        receta         NVARCHAR(1000)    NULL,
        creado_en      DATETIME2(0)      NOT NULL CONSTRAINT DF_historial_creado DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_historial PRIMARY KEY (id),
        CONSTRAINT FK_historial_usuario FOREIGN KEY (usuario_id)
            REFERENCES dbo.usuarios(id) ON DELETE SET NULL,
        CONSTRAINT FK_historial_mascota FOREIGN KEY (mascota_id)
            REFERENCES dbo.mascotas(id) ON DELETE NO ACTION,
        CONSTRAINT FK_historial_veterinario FOREIGN KEY (veterinario_id)
            REFERENCES dbo.usuarios(id) ON DELETE NO ACTION
    );
END
GO

IF OBJECT_ID(N'dbo.pagos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.pagos (
        id          INT IDENTITY(1,1) NOT NULL,
        usuario_id  INT               NULL,
        mascota_id  INT               NULL,
        codigo      NVARCHAR(30)      NOT NULL,
        concepto    NVARCHAR(200)     NOT NULL,
        fecha       DATE              NOT NULL,
        monto       DECIMAL(10,2)     NOT NULL,
        metodo_id   INT               NULL,
        estado_id   INT               NOT NULL,
        creado_en   DATETIME2(0)      NOT NULL CONSTRAINT DF_pagos_creado DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_pagos PRIMARY KEY (id),
        CONSTRAINT FK_pagos_usuario FOREIGN KEY (usuario_id)
            REFERENCES dbo.usuarios(id) ON DELETE SET NULL,
        CONSTRAINT FK_pagos_mascota FOREIGN KEY (mascota_id)
            REFERENCES dbo.mascotas(id) ON DELETE NO ACTION,
        CONSTRAINT FK_pagos_metodo FOREIGN KEY (metodo_id)
            REFERENCES dbo.metodos_pago(id) ON DELETE NO ACTION,
        CONSTRAINT FK_pagos_estado FOREIGN KEY (estado_id)
            REFERENCES dbo.estados_pago(id) ON DELETE NO ACTION,
        CONSTRAINT CK_pagos_monto CHECK (monto >= 0)
    );
END
GO

IF OBJECT_ID(N'dbo.pago_detalle', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.pago_detalle (
        id              INT IDENTITY(1,1) NOT NULL,
        pago_id         INT               NOT NULL,
        producto_id     INT               NOT NULL,
        cantidad        INT               NOT NULL,
        precio_unitario DECIMAL(10,2)     NOT NULL,
        subtotal        AS (cantidad * precio_unitario) PERSISTED,
        CONSTRAINT PK_pago_detalle PRIMARY KEY (id),
        CONSTRAINT FK_pago_detalle_pago FOREIGN KEY (pago_id)
            REFERENCES dbo.pagos(id) ON DELETE CASCADE,
        CONSTRAINT FK_pago_detalle_producto FOREIGN KEY (producto_id)
            REFERENCES dbo.productos(id) ON DELETE NO ACTION,
        CONSTRAINT CK_pago_detalle_cantidad CHECK (cantidad > 0),
        CONSTRAINT CK_pago_detalle_precio CHECK (precio_unitario >= 0),
        CONSTRAINT UX_pago_detalle_pago_producto UNIQUE (pago_id, producto_id)
    );
END
GO

IF OBJECT_ID(N'dbo.configuracion_usuario', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.configuracion_usuario (
        usuario_id             INT NOT NULL,
        sede_id                INT NULL,
        notificaciones_citas   BIT NOT NULL CONSTRAINT DF_conf_citas DEFAULT (1),
        notificaciones_vacunas BIT NOT NULL CONSTRAINT DF_conf_vacunas DEFAULT (1),
        notificaciones_pagos   BIT NOT NULL CONSTRAINT DF_conf_pagos DEFAULT (0),
        actualizado_en         DATETIME2(0) NOT NULL CONSTRAINT DF_conf_actualizado DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_configuracion_usuario PRIMARY KEY (usuario_id),
        CONSTRAINT FK_conf_usuario FOREIGN KEY (usuario_id)
            REFERENCES dbo.usuarios(id) ON DELETE CASCADE,
        CONSTRAINT FK_conf_sede FOREIGN KEY (sede_id)
            REFERENCES dbo.sedes(id) ON DELETE NO ACTION
    );
END
GO

IF OBJECT_ID(N'dbo.solicitudes_cita', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.solicitudes_cita (
        id                 INT IDENTITY(1,1) NOT NULL,
        especie_id         INT               NOT NULL,
        nombre_propietario NVARCHAR(100)     NOT NULL,
        telefono           NVARCHAR(20)      NOT NULL,
        nombre_mascota     NVARCHAR(100)     NOT NULL,
        servicio_id        INT               NOT NULL,
        fecha_deseada      DATE              NULL,
        turno_id           INT               NULL,
        notas              NVARCHAR(500)     NULL,
        estado_id          INT               NOT NULL,
        mascota_id         INT               NULL,
        creado_en          DATETIME2(0)      NOT NULL CONSTRAINT DF_solicitudes_creado DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_solicitudes_cita PRIMARY KEY (id),
        CONSTRAINT FK_solicitudes_especie FOREIGN KEY (especie_id)
            REFERENCES dbo.especies(id) ON DELETE NO ACTION,
        CONSTRAINT FK_solicitudes_servicio FOREIGN KEY (servicio_id)
            REFERENCES dbo.servicios(id) ON DELETE NO ACTION,
        CONSTRAINT FK_solicitudes_turno FOREIGN KEY (turno_id)
            REFERENCES dbo.turnos(id) ON DELETE NO ACTION,
        CONSTRAINT FK_solicitudes_estado FOREIGN KEY (estado_id)
            REFERENCES dbo.estados_solicitud(id) ON DELETE NO ACTION,
        CONSTRAINT FK_solicitudes_mascota FOREIGN KEY (mascota_id)
            REFERENCES dbo.mascotas(id) ON DELETE SET NULL
    );
END
GO

-- ==========================================================
-- 2.1 SHIM DE COLUMNAS ANTIGUAS
-- Se agregan (solo si faltan) para que los lotes de migración
-- puedan compilar tanto en una base nueva como en una antigua.
-- Se eliminan de nuevo en la sección 3.6.
-- ==========================================================

IF COL_LENGTH('dbo.usuarios', 'rol') IS NULL
    ALTER TABLE dbo.usuarios ADD rol NVARCHAR(20) NULL;
GO
IF COL_LENGTH('dbo.productos', 'categoria') IS NULL
    ALTER TABLE dbo.productos ADD categoria NVARCHAR(40) NULL;
GO
IF COL_LENGTH('dbo.mascotas', 'especie') IS NULL
    ALTER TABLE dbo.mascotas ADD especie NVARCHAR(20) NULL;
GO
IF COL_LENGTH('dbo.mascotas', 'cobertura') IS NULL
    ALTER TABLE dbo.mascotas ADD cobertura NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.mascotas', 'diagnostico') IS NULL
    ALTER TABLE dbo.mascotas ADD diagnostico NVARCHAR(300) NULL;
GO
IF COL_LENGTH('dbo.citas', 'mascota_nombre') IS NULL
    ALTER TABLE dbo.citas ADD mascota_nombre NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.citas', 'doctor') IS NULL
    ALTER TABLE dbo.citas ADD doctor NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.citas', 'especialidad') IS NULL
    ALTER TABLE dbo.citas ADD especialidad NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.citas', 'sede') IS NULL
    ALTER TABLE dbo.citas ADD sede NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.citas', 'direccion') IS NULL
    ALTER TABLE dbo.citas ADD direccion NVARCHAR(200) NULL;
GO
IF COL_LENGTH('dbo.citas', 'estado') IS NULL
    ALTER TABLE dbo.citas ADD estado NVARCHAR(20) NULL;
GO
IF COL_LENGTH('dbo.vacunas', 'mascota_nombre') IS NULL
    ALTER TABLE dbo.vacunas ADD mascota_nombre NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.vacunas', 'tipo') IS NULL
    ALTER TABLE dbo.vacunas ADD tipo NVARCHAR(30) NULL;
GO
IF COL_LENGTH('dbo.historial', 'mascota_nombre') IS NULL
    ALTER TABLE dbo.historial ADD mascota_nombre NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.historial', 'doctor') IS NULL
    ALTER TABLE dbo.historial ADD doctor NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.pagos', 'mascota_nombre') IS NULL
    ALTER TABLE dbo.pagos ADD mascota_nombre NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.pagos', 'metodo') IS NULL
    ALTER TABLE dbo.pagos ADD metodo NVARCHAR(50) NULL;
GO
IF COL_LENGTH('dbo.pagos', 'estado') IS NULL
    ALTER TABLE dbo.pagos ADD estado NVARCHAR(20) NULL;
GO
IF COL_LENGTH('dbo.configuracion_usuario', 'sede') IS NULL
    ALTER TABLE dbo.configuracion_usuario ADD sede NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'tipo_mascota') IS NULL
    ALTER TABLE dbo.solicitudes_cita ADD tipo_mascota NVARCHAR(20) NULL;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'servicio') IS NULL
    ALTER TABLE dbo.solicitudes_cita ADD servicio NVARCHAR(100) NULL;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'turno') IS NULL
    ALTER TABLE dbo.solicitudes_cita ADD turno NVARCHAR(50) NULL;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'estado') IS NULL
    ALTER TABLE dbo.solicitudes_cita ADD estado NVARCHAR(20) NULL;
GO

-- ==========================================================
-- 3. MIGRACIONES PARA BASES CREADAS CON EL ESQUEMA ANTERIOR
-- ==========================================================

-- 3.1 Catalogar los valores de texto existentes
IF COL_LENGTH('dbo.usuarios', 'rol') IS NOT NULL
BEGIN
    INSERT INTO dbo.roles (nombre)
    SELECT DISTINCT u.rol FROM dbo.usuarios u
    WHERE u.rol IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.roles r WHERE r.nombre = u.rol);
END
GO
IF COL_LENGTH('dbo.productos', 'categoria') IS NOT NULL
BEGIN
    INSERT INTO dbo.categorias_producto (nombre)
    SELECT DISTINCT p.categoria FROM dbo.productos p
    WHERE p.categoria IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.categorias_producto c WHERE c.nombre = p.categoria);
END
GO
IF COL_LENGTH('dbo.mascotas', 'especie') IS NOT NULL
BEGIN
    INSERT INTO dbo.especies (codigo, nombre, codigo_solicitud)
    SELECT DISTINCT m.especie,
           CASE m.especie WHEN N'CANINO' THEN N'Perro'
                          WHEN N'FELINO' THEN N'Gato' ELSE N'Otro' END,
           LOWER(m.especie)
    FROM dbo.mascotas m
    WHERE m.especie IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.especies e WHERE e.codigo = m.especie);
END
GO
IF COL_LENGTH('dbo.mascotas', 'cobertura') IS NOT NULL
BEGIN
    INSERT INTO dbo.planes_cobertura (nombre)
    SELECT DISTINCT m.cobertura FROM dbo.mascotas m
    WHERE m.cobertura IS NOT NULL AND LTRIM(RTRIM(m.cobertura)) <> ''
      AND NOT EXISTS (SELECT 1 FROM dbo.planes_cobertura p WHERE p.nombre = m.cobertura);
END
GO
IF COL_LENGTH('dbo.citas', 'estado') IS NOT NULL
BEGIN
    INSERT INTO dbo.estados_cita (nombre)
    SELECT DISTINCT c.estado FROM dbo.citas c
    WHERE c.estado IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.estados_cita e WHERE e.nombre = c.estado);
END
GO
IF COL_LENGTH('dbo.citas', 'especialidad') IS NOT NULL
BEGIN
    INSERT INTO dbo.especialidades (nombre)
    SELECT DISTINCT c.especialidad FROM dbo.citas c
    WHERE c.especialidad IS NOT NULL AND LTRIM(RTRIM(c.especialidad)) <> ''
      AND NOT EXISTS (SELECT 1 FROM dbo.especialidades e WHERE e.nombre = c.especialidad);
END
GO
IF COL_LENGTH('dbo.citas', 'sede') IS NOT NULL
BEGIN
    INSERT INTO dbo.sedes (nombre, direccion)
    SELECT c.sede, MAX(c.direccion)
    FROM dbo.citas c
    WHERE c.sede IS NOT NULL AND LTRIM(RTRIM(c.sede)) <> ''
      AND NOT EXISTS (SELECT 1 FROM dbo.sedes s WHERE s.nombre = c.sede)
    GROUP BY c.sede;
END
GO
IF COL_LENGTH('dbo.vacunas', 'tipo') IS NOT NULL
BEGIN
    INSERT INTO dbo.tipos_registro (nombre)
    SELECT DISTINCT v.tipo FROM dbo.vacunas v
    WHERE v.tipo IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.tipos_registro t WHERE t.nombre = v.tipo);
END
GO
IF COL_LENGTH('dbo.pagos', 'estado') IS NOT NULL
BEGIN
    INSERT INTO dbo.estados_pago (nombre)
    SELECT DISTINCT p.estado FROM dbo.pagos p
    WHERE p.estado IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.estados_pago e WHERE e.nombre = p.estado);
END
GO
IF COL_LENGTH('dbo.pagos', 'metodo') IS NOT NULL
BEGIN
    INSERT INTO dbo.metodos_pago (nombre)
    SELECT DISTINCT p.metodo FROM dbo.pagos p
    WHERE p.metodo IS NOT NULL AND LTRIM(RTRIM(p.metodo)) <> ''
      AND NOT EXISTS (SELECT 1 FROM dbo.metodos_pago m WHERE m.nombre = p.metodo);
END
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'servicio') IS NOT NULL
BEGIN
    INSERT INTO dbo.servicios (nombre)
    SELECT DISTINCT s.servicio FROM dbo.solicitudes_cita s
    WHERE s.servicio IS NOT NULL AND LTRIM(RTRIM(s.servicio)) <> ''
      AND NOT EXISTS (SELECT 1 FROM dbo.servicios v WHERE v.nombre = s.servicio);
END
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'turno') IS NOT NULL
BEGIN
    INSERT INTO dbo.turnos (nombre)
    SELECT DISTINCT s.turno FROM dbo.solicitudes_cita s
    WHERE s.turno IS NOT NULL AND LTRIM(RTRIM(s.turno)) <> ''
      AND NOT EXISTS (SELECT 1 FROM dbo.turnos t WHERE t.nombre = s.turno);
END
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'estado') IS NOT NULL
BEGIN
    INSERT INTO dbo.estados_solicitud (nombre)
    SELECT DISTINCT s.estado FROM dbo.solicitudes_cita s
    WHERE s.estado IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.estados_solicitud e WHERE e.nombre = s.estado);
END
GO
IF COL_LENGTH('dbo.configuracion_usuario', 'sede') IS NOT NULL
BEGIN
    INSERT INTO dbo.sedes (nombre)
    SELECT DISTINCT c.sede FROM dbo.configuracion_usuario c
    WHERE c.sede IS NOT NULL AND LTRIM(RTRIM(c.sede)) <> ''
      AND NOT EXISTS (SELECT 1 FROM dbo.sedes s WHERE s.nombre = c.sede);
END
GO

-- 3.2 Agregar columnas nuevas
IF COL_LENGTH('dbo.usuarios', 'rol_id') IS NULL
    ALTER TABLE dbo.usuarios ADD rol_id INT NULL;
GO
IF COL_LENGTH('dbo.mascotas', 'activo') IS NULL
    ALTER TABLE dbo.mascotas
        ADD activo BIT NOT NULL CONSTRAINT DF_mascotas_activo DEFAULT (1);
GO
IF COL_LENGTH('dbo.citas', 'veterinario_id') IS NULL
    ALTER TABLE dbo.citas ADD veterinario_id INT NULL;
GO
IF COL_LENGTH('dbo.historial', 'veterinario_id') IS NULL
    ALTER TABLE dbo.historial ADD veterinario_id INT NULL;
GO
IF COL_LENGTH('dbo.productos', 'categoria_id') IS NULL
    ALTER TABLE dbo.productos ADD categoria_id INT NULL;
GO
IF COL_LENGTH('dbo.mascotas', 'especie_id') IS NULL
    ALTER TABLE dbo.mascotas ADD especie_id INT NULL;
GO
IF COL_LENGTH('dbo.mascotas', 'cobertura_id') IS NULL
    ALTER TABLE dbo.mascotas ADD cobertura_id INT NULL;
GO
IF COL_LENGTH('dbo.citas', 'servicio_id') IS NULL
    ALTER TABLE dbo.citas ADD servicio_id INT NULL;
GO
IF COL_LENGTH('dbo.citas', 'sede_id') IS NULL
    ALTER TABLE dbo.citas ADD sede_id INT NULL;
GO
IF COL_LENGTH('dbo.citas', 'estado_id') IS NULL
    ALTER TABLE dbo.citas ADD estado_id INT NULL;
GO
IF COL_LENGTH('dbo.vacunas', 'veterinario_id') IS NULL
    ALTER TABLE dbo.vacunas ADD veterinario_id INT NULL;
GO
IF COL_LENGTH('dbo.vacunas', 'tipo_id') IS NULL
    ALTER TABLE dbo.vacunas ADD tipo_id INT NULL;
GO
IF COL_LENGTH('dbo.pagos', 'mascota_id') IS NULL
    ALTER TABLE dbo.pagos ADD mascota_id INT NULL;
GO
IF COL_LENGTH('dbo.pagos', 'metodo_id') IS NULL
    ALTER TABLE dbo.pagos ADD metodo_id INT NULL;
GO
IF COL_LENGTH('dbo.pagos', 'estado_id') IS NULL
    ALTER TABLE dbo.pagos ADD estado_id INT NULL;
GO
IF COL_LENGTH('dbo.configuracion_usuario', 'sede_id') IS NULL
    ALTER TABLE dbo.configuracion_usuario ADD sede_id INT NULL;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'especie_id') IS NULL
    ALTER TABLE dbo.solicitudes_cita ADD especie_id INT NULL;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'servicio_id') IS NULL
    ALTER TABLE dbo.solicitudes_cita ADD servicio_id INT NULL;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'turno_id') IS NULL
    ALTER TABLE dbo.solicitudes_cita ADD turno_id INT NULL;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'estado_id') IS NULL
    ALTER TABLE dbo.solicitudes_cita ADD estado_id INT NULL;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'mascota_id') IS NULL
    ALTER TABLE dbo.solicitudes_cita ADD mascota_id INT NULL;
GO

-- 3.3 Rellenar los IDs desde los textos antiguos
IF COL_LENGTH('dbo.usuarios', 'rol') IS NOT NULL
BEGIN
    UPDATE u SET u.rol_id = r.id
    FROM dbo.usuarios u JOIN dbo.roles r ON r.nombre = u.rol
    WHERE u.rol_id IS NULL;

    UPDATE dbo.usuarios
    SET rol_id = (SELECT TOP 1 id FROM dbo.roles WHERE nombre = N'propietario')
    WHERE rol_id IS NULL;

    ALTER TABLE dbo.usuarios ALTER COLUMN rol_id INT NOT NULL;
END
GO
IF COL_LENGTH('dbo.productos', 'categoria') IS NOT NULL
BEGIN
    UPDATE p SET p.categoria_id = c.id
    FROM dbo.productos p JOIN dbo.categorias_producto c ON c.nombre = p.categoria
    WHERE p.categoria_id IS NULL;

    UPDATE dbo.productos
    SET categoria_id = (SELECT TOP 1 id FROM dbo.categorias_producto WHERE nombre = N'Accesorios')
    WHERE categoria_id IS NULL;

    ALTER TABLE dbo.productos ALTER COLUMN categoria_id INT NOT NULL;
END
GO
IF COL_LENGTH('dbo.mascotas', 'especie') IS NOT NULL
BEGIN
    UPDATE m SET m.especie_id = e.id
    FROM dbo.mascotas m JOIN dbo.especies e ON e.codigo = m.especie
    WHERE m.especie_id IS NULL;

    UPDATE dbo.mascotas
    SET especie_id = (SELECT TOP 1 id FROM dbo.especies WHERE codigo = N'OTRO')
    WHERE especie_id IS NULL;

    ALTER TABLE dbo.mascotas ALTER COLUMN especie_id INT NOT NULL;
END
GO
IF COL_LENGTH('dbo.mascotas', 'cobertura') IS NOT NULL
BEGIN
    UPDATE m SET m.cobertura_id = p.id
    FROM dbo.mascotas m JOIN dbo.planes_cobertura p ON p.nombre = m.cobertura
    WHERE m.cobertura_id IS NULL;
END
GO
IF COL_LENGTH('dbo.citas', 'estado') IS NOT NULL
BEGIN
    UPDATE c SET c.estado_id = e.id
    FROM dbo.citas c JOIN dbo.estados_cita e ON e.nombre = c.estado
    WHERE c.estado_id IS NULL;

    UPDATE dbo.citas
    SET estado_id = (SELECT TOP 1 id FROM dbo.estados_cita WHERE nombre = N'Pendiente')
    WHERE estado_id IS NULL;

    ALTER TABLE dbo.citas ALTER COLUMN estado_id INT NOT NULL;
END
GO
IF COL_LENGTH('dbo.citas', 'sede') IS NOT NULL
BEGIN
    UPDATE c SET c.sede_id = s.id
    FROM dbo.citas c JOIN dbo.sedes s ON s.nombre = c.sede
    WHERE c.sede_id IS NULL;
END
GO
IF COL_LENGTH('dbo.citas', 'doctor') IS NOT NULL
BEGIN
    UPDATE c SET c.veterinario_id = v.usuario_id
    FROM dbo.citas c JOIN dbo.veterinarios v ON v.nombre_mostrado = c.doctor
    WHERE c.veterinario_id IS NULL;
END
GO
IF COL_LENGTH('dbo.vacunas', 'tipo') IS NOT NULL
BEGIN
    UPDATE v SET v.tipo_id = t.id
    FROM dbo.vacunas v JOIN dbo.tipos_registro t ON t.nombre = v.tipo
    WHERE v.tipo_id IS NULL;

    UPDATE dbo.vacunas
    SET tipo_id = (SELECT TOP 1 id FROM dbo.tipos_registro WHERE nombre = N'Vacuna')
    WHERE tipo_id IS NULL;

    ALTER TABLE dbo.vacunas ALTER COLUMN tipo_id INT NOT NULL;
END
GO
IF COL_LENGTH('dbo.historial', 'doctor') IS NOT NULL
BEGIN
    UPDATE h SET h.veterinario_id = v.usuario_id
    FROM dbo.historial h JOIN dbo.veterinarios v ON v.nombre_mostrado = h.doctor
    WHERE h.veterinario_id IS NULL;
END
GO
IF COL_LENGTH('dbo.pagos', 'estado') IS NOT NULL
BEGIN
    UPDATE p SET p.estado_id = e.id
    FROM dbo.pagos p JOIN dbo.estados_pago e ON e.nombre = p.estado
    WHERE p.estado_id IS NULL;

    UPDATE dbo.pagos
    SET estado_id = (SELECT TOP 1 id FROM dbo.estados_pago WHERE nombre = N'Pendiente')
    WHERE estado_id IS NULL;

    ALTER TABLE dbo.pagos ALTER COLUMN estado_id INT NOT NULL;
END
GO
IF COL_LENGTH('dbo.pagos', 'metodo') IS NOT NULL
BEGIN
    UPDATE p SET p.metodo_id = m.id
    FROM dbo.pagos p JOIN dbo.metodos_pago m ON m.nombre = p.metodo
    WHERE p.metodo_id IS NULL;
END
GO
IF COL_LENGTH('dbo.pagos', 'mascota_nombre') IS NOT NULL
BEGIN
    UPDATE p SET p.mascota_id = x.id
    FROM dbo.pagos p
    OUTER APPLY (
        SELECT TOP 1 m.id FROM dbo.mascotas m
        WHERE m.nombre = p.mascota_nombre ORDER BY m.id
    ) x
    WHERE p.mascota_id IS NULL AND x.id IS NOT NULL;
END
GO
IF COL_LENGTH('dbo.configuracion_usuario', 'sede') IS NOT NULL
BEGIN
    UPDATE c SET c.sede_id = s.id
    FROM dbo.configuracion_usuario c JOIN dbo.sedes s ON s.nombre = c.sede
    WHERE c.sede_id IS NULL;
END
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'tipo_mascota') IS NOT NULL
BEGIN
    UPDATE s SET s.especie_id = e.id
    FROM dbo.solicitudes_cita s
    JOIN dbo.especies e ON e.codigo_solicitud = LOWER(s.tipo_mascota)
    WHERE s.especie_id IS NULL;

    UPDATE dbo.solicitudes_cita
    SET especie_id = (SELECT TOP 1 id FROM dbo.especies WHERE codigo_solicitud = N'otro')
    WHERE especie_id IS NULL;

    ALTER TABLE dbo.solicitudes_cita ALTER COLUMN especie_id INT NOT NULL;
END
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'servicio') IS NOT NULL
BEGIN
    UPDATE s SET s.servicio_id = v.id
    FROM dbo.solicitudes_cita s JOIN dbo.servicios v ON v.nombre = s.servicio
    WHERE s.servicio_id IS NULL;

    UPDATE dbo.solicitudes_cita
    SET servicio_id = (SELECT TOP 1 id FROM dbo.servicios WHERE nombre = N'Consulta Preventiva')
    WHERE servicio_id IS NULL;

    ALTER TABLE dbo.solicitudes_cita ALTER COLUMN servicio_id INT NOT NULL;
END
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'turno') IS NOT NULL
BEGIN
    UPDATE s SET s.turno_id = t.id
    FROM dbo.solicitudes_cita s JOIN dbo.turnos t ON t.nombre = s.turno
    WHERE s.turno_id IS NULL;
END
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'estado') IS NOT NULL
BEGIN
    UPDATE s SET s.estado_id = e.id
    FROM dbo.solicitudes_cita s JOIN dbo.estados_solicitud e ON e.nombre = s.estado
    WHERE s.estado_id IS NULL;

    UPDATE dbo.solicitudes_cita
    SET estado_id = (SELECT TOP 1 id FROM dbo.estados_solicitud WHERE nombre = N'Pendiente')
    WHERE estado_id IS NULL;

    ALTER TABLE dbo.solicitudes_cita ALTER COLUMN estado_id INT NOT NULL;
END
GO

-- 3.4 Crear las llaves foráneas nuevas
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_usuarios_rol')
    ALTER TABLE dbo.usuarios ADD CONSTRAINT FK_usuarios_rol
        FOREIGN KEY (rol_id) REFERENCES dbo.roles(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_productos_categoria')
    ALTER TABLE dbo.productos ADD CONSTRAINT FK_productos_categoria
        FOREIGN KEY (categoria_id) REFERENCES dbo.categorias_producto(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_mascotas_especie')
    ALTER TABLE dbo.mascotas ADD CONSTRAINT FK_mascotas_especie
        FOREIGN KEY (especie_id) REFERENCES dbo.especies(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_mascotas_cobertura')
    ALTER TABLE dbo.mascotas ADD CONSTRAINT FK_mascotas_cobertura
        FOREIGN KEY (cobertura_id) REFERENCES dbo.planes_cobertura(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_citas_servicio')
    ALTER TABLE dbo.citas ADD CONSTRAINT FK_citas_servicio
        FOREIGN KEY (servicio_id) REFERENCES dbo.servicios(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_citas_sede')
    ALTER TABLE dbo.citas ADD CONSTRAINT FK_citas_sede
        FOREIGN KEY (sede_id) REFERENCES dbo.sedes(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_citas_estado')
    ALTER TABLE dbo.citas ADD CONSTRAINT FK_citas_estado
        FOREIGN KEY (estado_id) REFERENCES dbo.estados_cita(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_vacunas_veterinario')
    ALTER TABLE dbo.vacunas ADD CONSTRAINT FK_vacunas_veterinario
        FOREIGN KEY (veterinario_id) REFERENCES dbo.usuarios(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_vacunas_tipo')
    ALTER TABLE dbo.vacunas ADD CONSTRAINT FK_vacunas_tipo
        FOREIGN KEY (tipo_id) REFERENCES dbo.tipos_registro(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_pagos_mascota')
    ALTER TABLE dbo.pagos ADD CONSTRAINT FK_pagos_mascota
        FOREIGN KEY (mascota_id) REFERENCES dbo.mascotas(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_pagos_metodo')
    ALTER TABLE dbo.pagos ADD CONSTRAINT FK_pagos_metodo
        FOREIGN KEY (metodo_id) REFERENCES dbo.metodos_pago(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_pagos_estado')
    ALTER TABLE dbo.pagos ADD CONSTRAINT FK_pagos_estado
        FOREIGN KEY (estado_id) REFERENCES dbo.estados_pago(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_conf_sede')
    ALTER TABLE dbo.configuracion_usuario ADD CONSTRAINT FK_conf_sede
        FOREIGN KEY (sede_id) REFERENCES dbo.sedes(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_solicitudes_especie')
    ALTER TABLE dbo.solicitudes_cita ADD CONSTRAINT FK_solicitudes_especie
        FOREIGN KEY (especie_id) REFERENCES dbo.especies(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_solicitudes_servicio')
    ALTER TABLE dbo.solicitudes_cita ADD CONSTRAINT FK_solicitudes_servicio
        FOREIGN KEY (servicio_id) REFERENCES dbo.servicios(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_solicitudes_turno')
    ALTER TABLE dbo.solicitudes_cita ADD CONSTRAINT FK_solicitudes_turno
        FOREIGN KEY (turno_id) REFERENCES dbo.turnos(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_solicitudes_estado')
    ALTER TABLE dbo.solicitudes_cita ADD CONSTRAINT FK_solicitudes_estado
        FOREIGN KEY (estado_id) REFERENCES dbo.estados_solicitud(id) ON DELETE NO ACTION;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_solicitudes_mascota')
    ALTER TABLE dbo.solicitudes_cita ADD CONSTRAINT FK_solicitudes_mascota
        FOREIGN KEY (mascota_id) REFERENCES dbo.mascotas(id) ON DELETE SET NULL;
GO

-- 3.5 Conservar el diagnóstico de mascotas como una entrada de historial
IF COL_LENGTH('dbo.mascotas', 'diagnostico') IS NOT NULL
BEGIN
    INSERT INTO dbo.historial
        (usuario_id, mascota_id, veterinario_id, mascota_nombre, fecha, doctor,
         motivo, diagnostico, tratamiento, receta)
    SELECT m.usuario_id, m.id, NULL, m.nombre, CAST(GETDATE() AS DATE), NULL,
           N'Diagnóstico registrado', m.diagnostico, NULL, NULL
    FROM dbo.mascotas m
    WHERE m.diagnostico IS NOT NULL
      AND LTRIM(RTRIM(m.diagnostico)) <> ''
      AND NOT EXISTS (
          SELECT 1 FROM dbo.historial h
          WHERE h.mascota_id = m.id AND h.diagnostico = m.diagnostico
      );
END
GO

-- 3.6 Eliminar constraints, índices y columnas antiguas
IF OBJECT_ID(N'CK_usuarios_rol', N'C') IS NOT NULL
    ALTER TABLE dbo.usuarios DROP CONSTRAINT CK_usuarios_rol;
GO
IF OBJECT_ID(N'DF_usuarios_rol', N'D') IS NOT NULL
    ALTER TABLE dbo.usuarios DROP CONSTRAINT DF_usuarios_rol;
GO
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_usuarios_rol' AND object_id = OBJECT_ID(N'dbo.usuarios'))
    DROP INDEX IX_usuarios_rol ON dbo.usuarios;
GO
IF COL_LENGTH('dbo.usuarios', 'rol') IS NOT NULL
    ALTER TABLE dbo.usuarios DROP COLUMN rol;
GO

IF OBJECT_ID(N'CK_productos_categoria', N'C') IS NOT NULL
    ALTER TABLE dbo.productos DROP CONSTRAINT CK_productos_categoria;
GO
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_productos_categoria' AND object_id = OBJECT_ID(N'dbo.productos'))
    DROP INDEX IX_productos_categoria ON dbo.productos;
GO
IF COL_LENGTH('dbo.productos', 'categoria') IS NOT NULL
    ALTER TABLE dbo.productos DROP COLUMN categoria;
GO

IF OBJECT_ID(N'CK_mascotas_especie', N'C') IS NOT NULL
    ALTER TABLE dbo.mascotas DROP CONSTRAINT CK_mascotas_especie;
GO
IF COL_LENGTH('dbo.mascotas', 'especie') IS NOT NULL
    ALTER TABLE dbo.mascotas DROP COLUMN especie;
GO
IF COL_LENGTH('dbo.mascotas', 'cobertura') IS NOT NULL
    ALTER TABLE dbo.mascotas DROP COLUMN cobertura;
GO
IF COL_LENGTH('dbo.mascotas', 'diagnostico') IS NOT NULL
    ALTER TABLE dbo.mascotas DROP COLUMN diagnostico;
GO
IF COL_LENGTH('dbo.mascotas', 'microchip') IS NOT NULL
    ALTER TABLE dbo.mascotas DROP COLUMN microchip;
GO

IF OBJECT_ID(N'CK_citas_estado', N'C') IS NOT NULL
    ALTER TABLE dbo.citas DROP CONSTRAINT CK_citas_estado;
GO
IF OBJECT_ID(N'DF_citas_estado', N'D') IS NOT NULL
    ALTER TABLE dbo.citas DROP CONSTRAINT DF_citas_estado;
GO
IF COL_LENGTH('dbo.citas', 'mascota_nombre') IS NOT NULL
    ALTER TABLE dbo.citas DROP COLUMN mascota_nombre;
GO
IF COL_LENGTH('dbo.citas', 'doctor') IS NOT NULL
    ALTER TABLE dbo.citas DROP COLUMN doctor;
GO
IF COL_LENGTH('dbo.citas', 'especialidad') IS NOT NULL
    ALTER TABLE dbo.citas DROP COLUMN especialidad;
GO
IF COL_LENGTH('dbo.citas', 'sede') IS NOT NULL
    ALTER TABLE dbo.citas DROP COLUMN sede;
GO
IF COL_LENGTH('dbo.citas', 'direccion') IS NOT NULL
    ALTER TABLE dbo.citas DROP COLUMN direccion;
GO
IF COL_LENGTH('dbo.citas', 'estado') IS NOT NULL
    ALTER TABLE dbo.citas DROP COLUMN estado;
GO

IF OBJECT_ID(N'CK_vacunas_tipo', N'C') IS NOT NULL
    ALTER TABLE dbo.vacunas DROP CONSTRAINT CK_vacunas_tipo;
GO
IF COL_LENGTH('dbo.vacunas', 'mascota_nombre') IS NOT NULL
    ALTER TABLE dbo.vacunas DROP COLUMN mascota_nombre;
GO
IF COL_LENGTH('dbo.vacunas', 'tipo') IS NOT NULL
    ALTER TABLE dbo.vacunas DROP COLUMN tipo;
GO

IF COL_LENGTH('dbo.historial', 'mascota_nombre') IS NOT NULL
    ALTER TABLE dbo.historial DROP COLUMN mascota_nombre;
GO
IF COL_LENGTH('dbo.historial', 'doctor') IS NOT NULL
    ALTER TABLE dbo.historial DROP COLUMN doctor;
GO

IF OBJECT_ID(N'CK_pagos_estado', N'C') IS NOT NULL
    ALTER TABLE dbo.pagos DROP CONSTRAINT CK_pagos_estado;
GO
IF OBJECT_ID(N'DF_pagos_estado', N'D') IS NOT NULL
    ALTER TABLE dbo.pagos DROP CONSTRAINT DF_pagos_estado;
GO
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_pagos_estado' AND object_id = OBJECT_ID(N'dbo.pagos'))
    DROP INDEX IX_pagos_estado ON dbo.pagos;
GO
IF COL_LENGTH('dbo.pagos', 'mascota_nombre') IS NOT NULL
    ALTER TABLE dbo.pagos DROP COLUMN mascota_nombre;
GO
IF COL_LENGTH('dbo.pagos', 'metodo') IS NOT NULL
    ALTER TABLE dbo.pagos DROP COLUMN metodo;
GO
IF COL_LENGTH('dbo.pagos', 'estado') IS NOT NULL
    ALTER TABLE dbo.pagos DROP COLUMN estado;
GO

IF COL_LENGTH('dbo.configuracion_usuario', 'sede') IS NOT NULL
    ALTER TABLE dbo.configuracion_usuario DROP COLUMN sede;
GO

IF OBJECT_ID(N'DF_solicitudes_estado', N'D') IS NOT NULL
    ALTER TABLE dbo.solicitudes_cita DROP CONSTRAINT DF_solicitudes_estado;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'tipo_mascota') IS NOT NULL
    ALTER TABLE dbo.solicitudes_cita DROP COLUMN tipo_mascota;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'servicio') IS NOT NULL
    ALTER TABLE dbo.solicitudes_cita DROP COLUMN servicio;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'turno') IS NOT NULL
    ALTER TABLE dbo.solicitudes_cita DROP COLUMN turno;
GO
IF COL_LENGTH('dbo.solicitudes_cita', 'estado') IS NOT NULL
    ALTER TABLE dbo.solicitudes_cita DROP COLUMN estado;
GO

-- ==========================================================
-- 4. ÍNDICES
-- ==========================================================

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_usuarios_rol_id' AND object_id = OBJECT_ID(N'dbo.usuarios'))
    CREATE INDEX IX_usuarios_rol_id ON dbo.usuarios(rol_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_productos_categoria_id' AND object_id = OBJECT_ID(N'dbo.productos'))
    CREATE INDEX IX_productos_categoria_id ON dbo.productos(categoria_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_mascotas_usuario' AND object_id = OBJECT_ID(N'dbo.mascotas'))
    CREATE INDEX IX_mascotas_usuario ON dbo.mascotas(usuario_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_mascotas_especie_id' AND object_id = OBJECT_ID(N'dbo.mascotas'))
    CREATE INDEX IX_mascotas_especie_id ON dbo.mascotas(especie_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_citas_usuario' AND object_id = OBJECT_ID(N'dbo.citas'))
    CREATE INDEX IX_citas_usuario ON dbo.citas(usuario_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_citas_fecha' AND object_id = OBJECT_ID(N'dbo.citas'))
    CREATE INDEX IX_citas_fecha ON dbo.citas(fecha, hora);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_citas_mascota' AND object_id = OBJECT_ID(N'dbo.citas'))
    CREATE INDEX IX_citas_mascota ON dbo.citas(mascota_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_citas_veterinario' AND object_id = OBJECT_ID(N'dbo.citas'))
    CREATE INDEX IX_citas_veterinario ON dbo.citas(veterinario_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_citas_estado_id' AND object_id = OBJECT_ID(N'dbo.citas'))
    CREATE INDEX IX_citas_estado_id ON dbo.citas(estado_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_citas_sede_id' AND object_id = OBJECT_ID(N'dbo.citas'))
    CREATE INDEX IX_citas_sede_id ON dbo.citas(sede_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_vacunas_mascota' AND object_id = OBJECT_ID(N'dbo.vacunas'))
    CREATE INDEX IX_vacunas_mascota ON dbo.vacunas(mascota_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_vacunas_proxima_dosis' AND object_id = OBJECT_ID(N'dbo.vacunas'))
    CREATE INDEX IX_vacunas_proxima_dosis ON dbo.vacunas(proxima_dosis);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_vacunas_tipo_id' AND object_id = OBJECT_ID(N'dbo.vacunas'))
    CREATE INDEX IX_vacunas_tipo_id ON dbo.vacunas(tipo_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_vacunas_veterinario' AND object_id = OBJECT_ID(N'dbo.vacunas'))
    CREATE INDEX IX_vacunas_veterinario ON dbo.vacunas(veterinario_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_historial_mascota' AND object_id = OBJECT_ID(N'dbo.historial'))
    CREATE INDEX IX_historial_mascota ON dbo.historial(mascota_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_historial_fecha' AND object_id = OBJECT_ID(N'dbo.historial'))
    CREATE INDEX IX_historial_fecha ON dbo.historial(fecha);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_historial_veterinario' AND object_id = OBJECT_ID(N'dbo.historial'))
    CREATE INDEX IX_historial_veterinario ON dbo.historial(veterinario_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_pagos_codigo' AND object_id = OBJECT_ID(N'dbo.pagos'))
    CREATE UNIQUE INDEX UX_pagos_codigo ON dbo.pagos(codigo);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_pagos_usuario' AND object_id = OBJECT_ID(N'dbo.pagos'))
    CREATE INDEX IX_pagos_usuario ON dbo.pagos(usuario_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_pagos_estado_id' AND object_id = OBJECT_ID(N'dbo.pagos'))
    CREATE INDEX IX_pagos_estado_id ON dbo.pagos(estado_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_pagos_metodo_id' AND object_id = OBJECT_ID(N'dbo.pagos'))
    CREATE INDEX IX_pagos_metodo_id ON dbo.pagos(metodo_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_pagos_mascota' AND object_id = OBJECT_ID(N'dbo.pagos'))
    CREATE INDEX IX_pagos_mascota ON dbo.pagos(mascota_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_pago_detalle_pago' AND object_id = OBJECT_ID(N'dbo.pago_detalle'))
    CREATE INDEX IX_pago_detalle_pago ON dbo.pago_detalle(pago_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_pago_detalle_producto' AND object_id = OBJECT_ID(N'dbo.pago_detalle'))
    CREATE INDEX IX_pago_detalle_producto ON dbo.pago_detalle(producto_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_conf_sede' AND object_id = OBJECT_ID(N'dbo.configuracion_usuario'))
    CREATE INDEX IX_conf_sede ON dbo.configuracion_usuario(sede_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_solicitudes_creado' AND object_id = OBJECT_ID(N'dbo.solicitudes_cita'))
    CREATE INDEX IX_solicitudes_creado ON dbo.solicitudes_cita(creado_en DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_solicitudes_estado_id' AND object_id = OBJECT_ID(N'dbo.solicitudes_cita'))
    CREATE INDEX IX_solicitudes_estado_id ON dbo.solicitudes_cita(estado_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_solicitudes_servicio_id' AND object_id = OBJECT_ID(N'dbo.solicitudes_cita'))
    CREATE INDEX IX_solicitudes_servicio_id ON dbo.solicitudes_cita(servicio_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_solicitudes_especie_id' AND object_id = OBJECT_ID(N'dbo.solicitudes_cita'))
    CREATE INDEX IX_solicitudes_especie_id ON dbo.solicitudes_cita(especie_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_solicitudes_mascota' AND object_id = OBJECT_ID(N'dbo.solicitudes_cita'))
    CREATE INDEX IX_solicitudes_mascota ON dbo.solicitudes_cita(mascota_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_veterinarios_especialidad' AND object_id = OBJECT_ID(N'dbo.veterinarios'))
    CREATE INDEX IX_veterinarios_especialidad ON dbo.veterinarios(especialidad_id);
GO
