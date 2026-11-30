import pyodbc

from ..models.historial_model import Historial
from ..schemas.historial_esquema import HistorialActualizar, HistorialCrear

COLUMNAS_HISTORIAL = (
    "h.id, h.usuario_id, h.mascota_id, h.veterinario_id, "
    "m.nombre AS mascota_nombre, h.fecha, v.nombre_mostrado AS doctor, "
    "h.motivo, h.diagnostico, h.tratamiento, h.receta, h.creado_en"
)

CONSULTA_BASE = f"""
    SELECT {COLUMNAS_HISTORIAL}
    FROM dbo.historial h
    JOIN dbo.mascotas m ON m.id = h.mascota_id
    LEFT JOIN dbo.veterinarios v ON v.usuario_id = h.veterinario_id
"""


def _fila_a_historial(fila: pyodbc.Row) -> Historial:
    return Historial(
        id=fila.id,
        usuario_id=fila.usuario_id,
        mascota_id=fila.mascota_id,
        veterinario_id=fila.veterinario_id,
        mascota_nombre=fila.mascota_nombre,
        fecha=fila.fecha,
        doctor=fila.doctor,
        motivo=fila.motivo,
        diagnostico=fila.diagnostico,
        tratamiento=fila.tratamiento,
        receta=fila.receta,
        creado_en=fila.creado_en,
    )


class HistorialRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def listar(
        self,
        usuario_id: int | None = None,
        mascota_id: int | None = None,
    ) -> list[Historial]:
        consulta = f"{CONSULTA_BASE} WHERE 1 = 1"
        parametros: list[object] = []

        if usuario_id is not None:
            consulta += " AND h.usuario_id = ?"
            parametros.append(usuario_id)

        if mascota_id is not None:
            consulta += " AND h.mascota_id = ?"
            parametros.append(mascota_id)

        consulta += " ORDER BY h.fecha DESC, h.id DESC"

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            filas = cursor.fetchall()
        finally:
            cursor.close()

        return [_fila_a_historial(fila) for fila in filas]

    def obtener(
        self, historial_id: int, usuario_id: int | None = None
    ) -> Historial | None:
        consulta = f"{CONSULTA_BASE} WHERE h.id = ?"
        parametros: list[object] = [historial_id]

        if usuario_id is not None:
            consulta += " AND h.usuario_id = ?"
            parametros.append(usuario_id)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_historial(fila) if fila else None

    def crear(
        self,
        datos: HistorialCrear,
        usuario_id: int,
        veterinario_id: int | None,
    ) -> Historial:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.historial
                    (usuario_id, mascota_id, veterinario_id, fecha, motivo,
                     diagnostico, tratamiento, receta)
                OUTPUT INSERTED.id
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                usuario_id,
                datos.mascota_id,
                veterinario_id,
                datos.fecha,
                datos.motivo,
                datos.diagnostico,
                datos.tratamiento,
                datos.receta,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        if fila is None:
            raise RuntimeError("No se pudo recuperar el registro de historial")

        historial = self.obtener(int(fila[0]))
        if historial is None:
            raise RuntimeError("No se pudo recuperar el registro de historial")

        return historial

    def actualizar(
        self,
        historial_id: int,
        datos: HistorialActualizar,
        veterinario_id: int | None,
    ) -> Historial | None:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                UPDATE dbo.historial
                SET fecha = ?, veterinario_id = ?, motivo = ?,
                    diagnostico = ?, tratamiento = ?, receta = ?
                WHERE id = ?
                """,
                datos.fecha,
                veterinario_id,
                datos.motivo,
                datos.diagnostico,
                datos.tratamiento,
                datos.receta,
                historial_id,
            )
            filas = cursor.rowcount
        finally:
            cursor.close()

        if filas == 0:
            return None

        return self.obtener(historial_id)

    def eliminar(self, historial_id: int) -> bool:
        cursor = self.conexion.cursor()

        try:
            cursor.execute("DELETE FROM dbo.historial WHERE id = ?", historial_id)
            filas = cursor.rowcount
        finally:
            cursor.close()

        return filas > 0
