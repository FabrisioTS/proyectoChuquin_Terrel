-- ==========================================================
-- Bootstrap de usuarios y veterinarios
-- Se ejecuta ANTES del esquema principal para que los usuarios
-- de prueba existan cuando se migren los datos históricos.
-- Es idempotente.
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

IF COL_LENGTH('dbo.usuarios', 'rol_id') IS NULL
BEGIN
    ALTER TABLE dbo.usuarios ADD rol_id INT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_usuarios_rol'
)
BEGIN
    ALTER TABLE dbo.usuarios
        ADD CONSTRAINT FK_usuarios_rol FOREIGN KEY (rol_id)
            REFERENCES dbo.roles(id) ON DELETE NO ACTION;
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'UX_usuarios_email' AND object_id = OBJECT_ID(N'dbo.usuarios')
)
BEGIN
    CREATE UNIQUE INDEX UX_usuarios_email ON dbo.usuarios(email);
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'UX_usuarios_dni' AND object_id = OBJECT_ID(N'dbo.usuarios')
)
BEGIN
    CREATE UNIQUE INDEX UX_usuarios_dni ON dbo.usuarios(dni);
END
GO

IF OBJECT_ID(N'dbo.veterinarios', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.veterinarios (
        usuario_id       INT               NOT NULL,
        especialidad_id  INT               NOT NULL,
        nombre_mostrado  NVARCHAR(120)     NOT NULL,
        numero_colegiatura NVARCHAR(50)    NULL,
        activo           BIT               NOT NULL CONSTRAINT DF_veterinarios_activo DEFAULT (1),
        CONSTRAINT PK_veterinarios PRIMARY KEY (usuario_id),
        CONSTRAINT FK_veterinarios_usuario FOREIGN KEY (usuario_id)
            REFERENCES dbo.usuarios(id) ON DELETE CASCADE,
        CONSTRAINT FK_veterinarios_especialidad FOREIGN KEY (especialidad_id)
            REFERENCES dbo.especialidades(id) ON DELETE NO ACTION
    );
END
GO
