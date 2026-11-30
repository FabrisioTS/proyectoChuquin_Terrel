import pyodbc

from ..models.mascota_model import Mascota
from ..schemas.mascota_esquema import MascotaActualizar, MascotaCrear
from .catalogos import obtener_id, obtener_o_crear_id

COLUMNAS_MASCOTA = (
    "m.id, m.usuario_id, m.nombre, e.codigo AS especie, m.raza, m.edad, "
    "m.sexo, m.peso, m.microchip, d.diagnostico, pc.nombre AS cobertura, "
    "m.foto, m.activo, m.creado_en"
)

# El diagnóstico vigente se lee del historial clínico (última entrada).
CONSULTA_BASE = f"""
    SELECT {COLUMNAS_MASCOTA}
    FROM dbo.mascotas m
    JOIN dbo.especies e ON e.id = m.especie_id
    LEFT JOIN dbo.planes_cobertura pc ON pc.id = m.cobertura_id
    OUTER APPLY (
        SELECT TOP 1 h.diagnostico
        FROM dbo.historial h
        WHERE h.mascota_id = m.id
          AND h.diagnostico IS NOT NULL
          AND LTRIM(RTRIM(h.diagnostico)) <> ''
        ORDER BY h.fecha DESC, h.id DESC
    ) d
"""


def _fila_a_mascota(fila: pyodbc.Row) -> Mascota:
    return Mascota(
        id=fila.id,
        usuario_id=fila.usuario_id,
        nombre=fila.nombre,
        especie=fila.especie,
        raza=fila.raza,
        edad=fila.edad,
        sexo=fila.sexo,
        peso=float(fila.peso) if fila.peso is not None else None,
        microchip=fila.microchip,
        diagnostico=fila.diagnostico,
        cobertura=fila.cobertura,
        foto=fila.foto,
        activo=bool(fila.activo),
        creado_en=fila.creado_en,
    )


class MascotaRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def _especie_id(self, codigo: str | None) -> int:
        especie_id = obtener_id(self.conexion, "especies_codigo", codigo)
        if especie_id is None:
            especie_id = obtener_id(self.conexion, "especies_codigo", "OTRO")
        if especie_id is None:
            raise RuntimeError(f"Especie no configurada: {codigo!r}")
        return especie_id

    def _registrar_diagnostico(
        self, mascota_id: int, usuario_id: int | None, diagnostico: str | None
    ) -> None:
        """Guarda el diagnóstico como una entrada nueva del historial."""
        if diagnostico is None:
            return

        texto = diagnostico.strip()
        if not texto:
            return

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                "SELECT TOP 1 diagnostico FROM dbo.historial "
                "WHERE mascota_id = ? ORDER BY fecha DESC, id DESC",
                mascota_id,
            )
            fila = cursor.fetchone()

            if fila and (fila[0] or "").strip() == texto:
                return

            cursor.execute(
                """
                INSERT INTO dbo.historial
                    (usuario_id, mascota_id, veterinario_id, fecha, motivo,
                     diagnostico)
                VALUES (?, ?, NULL, CAST(GETDATE() AS DATE),
                        N'Diagnóstico registrado', ?)
                """,
                usuario_id,
                mascota_id,
                texto,
            )
        finally:
            cursor.close()

    def listar(self, usuario_id: int | None = None) -> list[Mascota]:
        consulta = f"{CONSULTA_BASE} WHERE m.activo = 1"
        parametros: list[object] = []

        if usuario_id is not None:
            consulta += " AND m.usuario_id = ?"
            parametros.append(usuario_id)

        consulta += " ORDER BY m.nombre"

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            filas = cursor.fetchall()
        finally:
            cursor.close()

        return [_fila_a_mascota(fila) for fila in filas]

    def obtener(
        self, mascota_id: int, usuario_id: int | None = None
    ) -> Mascota | None:
        consulta = f"{CONSULTA_BASE} WHERE m.id = ? AND m.activo = 1"
        parametros: list[object] = [mascota_id]

        if usuario_id is not None:
            consulta += " AND m.usuario_id = ?"
            parametros.append(usuario_id)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_mascota(fila) if fila else None

    def buscar_por_nombre(self, nombre: str) -> Mascota | None:
        """Resuelve una mascota por nombre exacto (para comprobantes de pago)."""
        if not nombre:
            return None

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                f"{CONSULTA_BASE} WHERE m.nombre = ? ORDER BY m.id",
                nombre.strip(),
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_mascota(fila) if fila else None

    def crear(self, datos: MascotaCrear, usuario_id: int) -> Mascota:
        consulta = """
            INSERT INTO dbo.mascotas
                (usuario_id, nombre, especie_id, raza, edad, sexo, peso,
                 microchip, cobertura_id, foto, activo)
            OUTPUT INSERTED.id
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)
        """

        cobertura_id = obtener_o_crear_id(
            self.conexion, "planes_cobertura", datos.cobertura
        )
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                consulta,
                usuario_id,
                datos.nombre,
                self._especie_id(datos.especie),
                datos.raza,
                datos.edad,
                datos.sexo,
                datos.peso,
                datos.microchip,
                cobertura_id,
                datos.foto,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        if fila is None:
            raise RuntimeError("No se pudo recuperar la mascota creada")

        mascota_id = int(fila[0])
        self._registrar_diagnostico(mascota_id, usuario_id, datos.diagnostico)

        mascota = self.obtener(mascota_id)
        if mascota is None:
            raise RuntimeError("No se pudo recuperar la mascota creada")

        return mascota

    def actualizar(
        self,
        mascota_id: int,
        datos: MascotaActualizar,
        usuario_id: int | None = None,
    ) -> Mascota | None:
        consulta = """
            UPDATE dbo.mascotas
            SET nombre = ?, especie_id = ?, raza = ?, edad = ?, sexo = ?,
                peso = ?, microchip = ?, cobertura_id = ?, foto = ?
            WHERE id = ? AND activo = 1
        """
        cobertura_id = obtener_o_crear_id(
            self.conexion, "planes_cobertura", datos.cobertura
        )
        parametros: list[object] = [
            datos.nombre,
            self._especie_id(datos.especie),
            datos.raza,
            datos.edad,
            datos.sexo,
            datos.peso,
            datos.microchip,
            cobertura_id,
            datos.foto,
            mascota_id,
        ]

        if usuario_id is not None:
            consulta += " AND usuario_id = ?"
            parametros.append(usuario_id)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            filas = cursor.rowcount
        finally:
            cursor.close()

        if filas == 0:
            return None

        self._registrar_diagnostico(mascota_id, usuario_id, datos.diagnostico)

        return self.obtener(mascota_id)

    def eliminar(self, mascota_id: int, usuario_id: int | None = None) -> bool:
        """Baja lógica: conserva el historial clínico asociado."""
        consulta = "UPDATE dbo.mascotas SET activo = 0 WHERE id = ? AND activo = 1"
        parametros: list[object] = [mascota_id]

        if usuario_id is not None:
            consulta += " AND usuario_id = ?"
            parametros.append(usuario_id)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            filas = cursor.rowcount
        finally:
            cursor.close()

        return filas > 0
