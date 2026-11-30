from datetime import date, time

import pyodbc

from ..models.cita_model import Cita
from ..schemas.cita_esquema import CitaActualizar, CitaCrear
from .catalogos import obtener_id, obtener_o_crear_sede

COLUMNAS_CITA = (
    "c.id, c.usuario_id, c.mascota_id, c.veterinario_id, "
    "m.nombre AS mascota_nombre, c.motivo, v.nombre_mostrado AS doctor, "
    "esp.nombre AS especialidad, c.fecha, c.hora, s.nombre AS sede, "
    "s.direccion, ec.nombre AS estado, c.indicaciones, c.creado_en"
)

CONSULTA_BASE = f"""
    SELECT {COLUMNAS_CITA}
    FROM dbo.citas c
    JOIN dbo.mascotas m ON m.id = c.mascota_id
    LEFT JOIN dbo.veterinarios v ON v.usuario_id = c.veterinario_id
    LEFT JOIN dbo.especialidades esp ON esp.id = v.especialidad_id
    LEFT JOIN dbo.sedes s ON s.id = c.sede_id
    JOIN dbo.estados_cita ec ON ec.id = c.estado_id
"""


def _hora_a_texto(valor) -> str:
    if isinstance(valor, time):
        return valor.strftime("%H:%M")
    if valor is None:
        return ""
    return str(valor)[:5]


def _fila_a_cita(fila: pyodbc.Row) -> Cita:
    return Cita(
        id=fila.id,
        usuario_id=fila.usuario_id,
        mascota_id=fila.mascota_id,
        veterinario_id=fila.veterinario_id,
        mascota_nombre=fila.mascota_nombre,
        motivo=fila.motivo,
        doctor=fila.doctor,
        especialidad=fila.especialidad,
        fecha=fila.fecha,
        hora=_hora_a_texto(fila.hora),
        sede=fila.sede,
        direccion=fila.direccion,
        estado=fila.estado,
        indicaciones=fila.indicaciones,
        creado_en=fila.creado_en,
    )


class CitaRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def listar(
        self,
        usuario_id: int | None = None,
        desde: date | None = None,
        hasta: date | None = None,
    ) -> list[Cita]:
        consulta = f"{CONSULTA_BASE} WHERE 1 = 1"
        parametros: list[object] = []

        if usuario_id is not None:
            consulta += " AND c.usuario_id = ?"
            parametros.append(usuario_id)

        if desde is not None:
            consulta += " AND c.fecha >= ?"
            parametros.append(desde)

        if hasta is not None:
            consulta += " AND c.fecha <= ?"
            parametros.append(hasta)

        consulta += " ORDER BY c.fecha DESC, c.hora DESC"

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            filas = cursor.fetchall()
        finally:
            cursor.close()

        return [_fila_a_cita(fila) for fila in filas]

    def obtener(
        self, cita_id: int, usuario_id: int | None = None
    ) -> Cita | None:
        consulta = f"{CONSULTA_BASE} WHERE c.id = ?"
        parametros: list[object] = [cita_id]

        if usuario_id is not None:
            consulta += " AND c.usuario_id = ?"
            parametros.append(usuario_id)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_cita(fila) if fila else None

    def crear(
        self,
        datos: CitaCrear,
        usuario_id: int,
        veterinario_id: int | None,
        sede: str | None,
        direccion: str | None,
    ) -> Cita:
        sede_id = obtener_o_crear_sede(self.conexion, sede, direccion)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.citas
                    (usuario_id, mascota_id, veterinario_id, motivo, fecha,
                     hora, sede_id, estado_id)
                OUTPUT INSERTED.id
                VALUES (?, ?, ?, ?, ?, ?, ?,
                        (SELECT id FROM dbo.estados_cita
                         WHERE nombre = N'Pendiente'))
                """,
                usuario_id,
                datos.mascota_id,
                veterinario_id,
                datos.motivo,
                datos.fecha,
                datos.hora,
                sede_id,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        if fila is None:
            raise RuntimeError("No se pudo recuperar la cita creada")

        cita = self.obtener(int(fila[0]))
        if cita is None:
            raise RuntimeError("No se pudo recuperar la cita creada")

        return cita

    def actualizar(
        self,
        cita_id: int,
        datos: CitaActualizar,
        veterinario_id: int | None,
    ) -> Cita | None:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                UPDATE dbo.citas
                SET motivo = ?, veterinario_id = ?, fecha = ?, hora = ?
                WHERE id = ?
                """,
                datos.motivo,
                veterinario_id,
                datos.fecha,
                datos.hora,
                cita_id,
            )
            filas = cursor.rowcount
        finally:
            cursor.close()

        if filas == 0:
            return None

        return self.obtener(cita_id)

    def cambiar_estado(self, cita_id: int, estado: str) -> Cita | None:
        estado_id = obtener_id(self.conexion, "estados_cita", estado)

        if estado_id is None:
            return None

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                "UPDATE dbo.citas SET estado_id = ? WHERE id = ?",
                estado_id,
                cita_id,
            )
            filas = cursor.rowcount
        finally:
            cursor.close()

        if filas == 0:
            return None

        return self.obtener(cita_id)

    def eliminar(self, cita_id: int) -> bool:
        cursor = self.conexion.cursor()

        try:
            cursor.execute("DELETE FROM dbo.citas WHERE id = ?", cita_id)
            filas = cursor.rowcount
        finally:
            cursor.close()

        return filas > 0
