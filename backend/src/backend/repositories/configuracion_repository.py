import pyodbc

from ..models.configuracion_model import Configuracion
from ..schemas.configuracion_esquema import ConfiguracionActualizar
from .catalogos import obtener_o_crear_sede

COLUMNAS_CONFIGURACION = (
    "c.usuario_id, s.nombre AS sede, c.notificaciones_citas, "
    "c.notificaciones_vacunas, c.notificaciones_pagos, c.actualizado_en"
)

CONSULTA_BASE = f"""
    SELECT {COLUMNAS_CONFIGURACION}
    FROM dbo.configuracion_usuario c
    LEFT JOIN dbo.sedes s ON s.id = c.sede_id
"""


def _fila_a_configuracion(fila: pyodbc.Row) -> Configuracion:
    return Configuracion(
        usuario_id=fila.usuario_id,
        sede=fila.sede,
        notificaciones_citas=bool(fila.notificaciones_citas),
        notificaciones_vacunas=bool(fila.notificaciones_vacunas),
        notificaciones_pagos=bool(fila.notificaciones_pagos),
        actualizado_en=fila.actualizado_en,
    )


class ConfiguracionRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def obtener(self, usuario_id: int) -> Configuracion | None:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                f"{CONSULTA_BASE} WHERE c.usuario_id = ?",
                usuario_id,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_configuracion(fila) if fila else None

    def guardar(
        self, usuario_id: int, datos: ConfiguracionActualizar
    ) -> Configuracion:
        """Upsert: crea la fila la primera vez y actualiza en las siguientes."""
        sede_id = obtener_o_crear_sede(self.conexion, datos.sede)

        consulta = """
            MERGE dbo.configuracion_usuario AS destino
            USING (SELECT ? AS usuario_id) AS origen
            ON destino.usuario_id = origen.usuario_id
            WHEN MATCHED THEN
                UPDATE SET sede_id = ?, notificaciones_citas = ?,
                           notificaciones_vacunas = ?, notificaciones_pagos = ?,
                           actualizado_en = SYSUTCDATETIME()
            WHEN NOT MATCHED THEN
                INSERT (usuario_id, sede_id, notificaciones_citas,
                        notificaciones_vacunas, notificaciones_pagos)
                VALUES (?, ?, ?, ?, ?)
            OUTPUT INSERTED.usuario_id;
        """

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                consulta,
                usuario_id,
                sede_id,
                datos.notificaciones_citas,
                datos.notificaciones_vacunas,
                datos.notificaciones_pagos,
                usuario_id,
                sede_id,
                datos.notificaciones_citas,
                datos.notificaciones_vacunas,
                datos.notificaciones_pagos,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        if fila is None:
            raise RuntimeError("No se pudo guardar la configuración")

        configuracion = self.obtener(usuario_id)
        if configuracion is None:
            raise RuntimeError("No se pudo guardar la configuración")

        return configuracion
