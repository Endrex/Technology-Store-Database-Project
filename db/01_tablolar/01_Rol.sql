CREATE TABLE dbo.Rol (
    RolID             INT IDENTITY(1,1) NOT NULL,
    RolAdi            NVARCHAR(30)      NOT NULL,
    OkumaYetkisi      BIT NOT NULL CONSTRAINT DF_Rol_OkumaYetkisi      DEFAULT 0,
    EklemeYetkisi     BIT NOT NULL CONSTRAINT DF_Rol_EklemeYetkisi     DEFAULT 0,
    GuncellemeYetkisi BIT NOT NULL CONSTRAINT DF_Rol_GuncellemeYetkisi DEFAULT 0,
    SilmeYetkisi      BIT NOT NULL CONSTRAINT DF_Rol_SilmeYetkisi      DEFAULT 0,
    CONSTRAINT PK_Rol        PRIMARY KEY (RolID),
    CONSTRAINT UQ_Rol_RolAdi UNIQUE (RolAdi)
);
GO
