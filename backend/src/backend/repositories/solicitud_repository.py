import pyodbc

from ..models.solicitud_model import SolicitudCita
from ..schemas.solicitud_esquema import SolicitudCitaCrear
from .catalogos import obtener_id, obtener_o_crear_id

COLUMNAS_SOLICITUD = (
    "s.id, e.codigo_solicitud AS tipo_mascota, s.nombre_propietario, "
    "s.telefono, s.nombre_mascota, sv.nombre AS servicio, s.fecha_deseada, "
    "t.nombre AS turno, s.notas, es.nombre AS estado, s.creado_en"
)

CONSULTA_BASE = f"""
    SELECT {COLUMNAS_SOLICITUD}
    FROM dbo.solicitudes_cita s
    JOIN dbo.especies e ON e.id = s.especie_id
    JOIN dbo.servicios sv ON sv.id = s.servicio_id
    LEFT JOIN dbo.turnos t ON t.id = s.turno_id
    JOIN dbo.estados_solicitud es ON es.id = s.estado_id
"""


def _fila_a_solicitud(fila: pyodbc.Row) -> SolicitudCita:
    return SolicitudCita(
        id=fila.id,
        tipo_mascota=fila.tipo_mascota,
        nombre_propietario=fila.nombre_propietario,
        telefono=fila.telefono,
        nombre_mascota=fila.nombre_mascota,
        servicio=fila.servicio,
        fecha_deseada=fila.fecha_deseada,
        turno=fila.turno,
        notas=fila.notas,
        estado=fila.estado,
        creado_en=fila.creado_en,
    )


class SolicitudRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def _especie_id(self, tipo_mascota: str | None) -> int:
        especie_id = obtener_id(
            self.conexion, "especies_solicitud", tipo_mascota
        )
        if especie_id is None:
            especie_id = obtener_id(self.conexion, "especies_solicitud", "otro")
        if especie_id is None:
            raise RuntimeError(
                f"Especie de solicitud no configurada: {tipo_mascota!r}"
            )
        return especie_id

    def crear(self, datos: SolicitudCitaCrear) -> SolicitudCita:
        servicio_id = obtener_o_crear_id(
            self.conexion, "servicios", datos.servicio
        )
        turno_id = obtener_o_crear_id(self.conexion, "turnos", datos.turno)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.solicitudes_cita
                    (especie_id, nombre_propietario, telefono, nombre_mascota,
                     servicio_id, fecha_deseada, turno_id, notas, estado_id)
                OUTPUT INSERTED.id
                VALUES (?, ?, ?, ?, ?, ?, ?, ?,
                        (SELECT id FROM dbo.estados_solicitud
                         WHERE nombre = N'Pendiente'))
                """,
                self._especie_id(datos.tipo_mascota),
                datos.nombre_propietario,
                datos.telefono,
                datos.nombre_mascota,
                servicio_id,
                datos.fecha_deseada,
                turno_id,
                datos.notas,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        if fila is None:
            raise RuntimeError("No se pudo registrar la solicitud de cita")

        solicitud = self.obtener(int(fila[0]))
        if solicitud is None:
            raise RuntimeError("No se pudo registrar la solicitud de cita")

        return solicitud

    def obtener(self, solicitud_id: int) -> SolicitudCita | None:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                f"{CONSULTA_BASE} WHERE s.id = ?", solicitud_id
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_solicitud(fila) if fila else None

    def listar(self) -> list[SolicitudCita]:
        consulta = f"{CONSULTA_BASE} ORDER BY s.creado_en DESC"
        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta)
            filas = cursor.fetchall()
        finally:
            cursor.close()

        return [_fila_a_solicitud(fila) for fila in filas]
