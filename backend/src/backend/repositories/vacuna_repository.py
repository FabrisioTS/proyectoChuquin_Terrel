import pyodbc

from ..models.vacuna_model import Vacuna
from ..schemas.vacuna_esquema import VacunaActualizar, VacunaCrear
from .catalogos import obtener_id

COLUMNAS_VACUNA = (
    "v.id, v.usuario_id, v.mascota_id, m.nombre AS mascota_nombre, v.nombre, "
    "t.nombre AS tipo, v.fecha_aplicacion, v.proxima_dosis, v.lote, "
    "v.observaciones, v.creado_en"
)

CONSULTA_BASE = f"""
    SELECT {COLUMNAS_VACUNA}
    FROM dbo.vacunas v
    JOIN dbo.mascotas m ON m.id = v.mascota_id
    JOIN dbo.tipos_registro t ON t.id = v.tipo_id
"""


def _fila_a_vacuna(fila: pyodbc.Row) -> Vacuna:
    return Vacuna(
        id=fila.id,
        usuario_id=fila.usuario_id,
        mascota_id=fila.mascota_id,
        mascota_nombre=fila.mascota_nombre,
        nombre=fila.nombre,
        tipo=fila.tipo,
        fecha_aplicacion=fila.fecha_aplicacion,
        proxima_dosis=fila.proxima_dosis,
        lote=fila.lote,
        observaciones=fila.observaciones,
        creado_en=fila.creado_en,
    )


class VacunaRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def _tipo_id(self, tipo: str | None) -> int:
        tipo_id = obtener_id(self.conexion, "tipos_registro", tipo)
        if tipo_id is None:
            tipo_id = obtener_id(self.conexion, "tipos_registro", "Vacuna")
        if tipo_id is None:
            raise RuntimeError(f"Tipo de registro no configurado: {tipo!r}")
        return tipo_id

    def listar(
        self,
        usuario_id: int | None = None,
        mascota_id: int | None = None,
    ) -> list[Vacuna]:
        consulta = f"{CONSULTA_BASE} WHERE 1 = 1"
        parametros: list[object] = []

        if usuario_id is not None:
            consulta += " AND v.usuario_id = ?"
            parametros.append(usuario_id)

        if mascota_id is not None:
            consulta += " AND v.mascota_id = ?"
            parametros.append(mascota_id)

        consulta += " ORDER BY v.fecha_aplicacion DESC, v.id DESC"

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            filas = cursor.fetchall()
        finally:
            cursor.close()

        return [_fila_a_vacuna(fila) for fila in filas]

    def obtener(
        self, vacuna_id: int, usuario_id: int | None = None
    ) -> Vacuna | None:
        consulta = f"{CONSULTA_BASE} WHERE v.id = ?"
        parametros: list[object] = [vacuna_id]

        if usuario_id is not None:
            consulta += " AND v.usuario_id = ?"
            parametros.append(usuario_id)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_vacuna(fila) if fila else None

    def crear(
        self,
        datos: VacunaCrear,
        usuario_id: int,
        veterinario_id: int | None = None,
    ) -> Vacuna:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.vacunas
                    (usuario_id, mascota_id, veterinario_id, nombre, tipo_id,
                     fecha_aplicacion, proxima_dosis, lote, observaciones)
                OUTPUT INSERTED.id
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                usuario_id,
                datos.mascota_id,
                veterinario_id,
                datos.nombre,
                self._tipo_id(datos.tipo),
                datos.fecha_aplicacion,
                datos.proxima_dosis,
                datos.lote,
                datos.observaciones,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        if fila is None:
            raise RuntimeError("No se pudo recuperar el registro sanitario")

        vacuna = self.obtener(int(fila[0]))
        if vacuna is None:
            raise RuntimeError("No se pudo recuperar el registro sanitario")

        return vacuna

    def actualizar(
        self, vacuna_id: int, datos: VacunaActualizar
    ) -> Vacuna | None:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                UPDATE dbo.vacunas
                SET nombre = ?, tipo_id = ?, fecha_aplicacion = ?,
                    proxima_dosis = ?, lote = ?, observaciones = ?
                WHERE id = ?
                """,
                datos.nombre,
                self._tipo_id(datos.tipo),
                datos.fecha_aplicacion,
                datos.proxima_dosis,
                datos.lote,
                datos.observaciones,
                vacuna_id,
            )
            filas = cursor.rowcount
        finally:
            cursor.close()

        if filas == 0:
            return None

        return self.obtener(vacuna_id)

    def eliminar(self, vacuna_id: int) -> bool:
        cursor = self.conexion.cursor()

        try:
            cursor.execute("DELETE FROM dbo.vacunas WHERE id = ?", vacuna_id)
            filas = cursor.rowcount
        finally:
            cursor.close()

        return filas > 0
