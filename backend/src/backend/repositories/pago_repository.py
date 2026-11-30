from datetime import date

import pyodbc

from ..models.pago_model import Pago
from .catalogos import obtener_id, obtener_o_crear_id

COLUMNAS_PAGO = (
    "p.id, p.usuario_id, p.codigo, p.concepto, p.fecha, p.monto, "
    "mp.nombre AS metodo, ep.nombre AS estado, m.nombre AS mascota_nombre, "
    "p.creado_en"
)

CONSULTA_BASE = f"""
    SELECT {COLUMNAS_PAGO}
    FROM dbo.pagos p
    LEFT JOIN dbo.metodos_pago mp ON mp.id = p.metodo_id
    JOIN dbo.estados_pago ep ON ep.id = p.estado_id
    LEFT JOIN dbo.mascotas m ON m.id = p.mascota_id
"""


def _fila_a_pago(fila: pyodbc.Row) -> Pago:
    return Pago(
        id=fila.id,
        usuario_id=fila.usuario_id,
        codigo=fila.codigo,
        concepto=fila.concepto,
        fecha=fila.fecha,
        monto=float(fila.monto),
        metodo=fila.metodo,
        estado=fila.estado,
        mascota_nombre=fila.mascota_nombre,
        creado_en=fila.creado_en,
    )


class PagoRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def listar(self, usuario_id: int | None = None) -> list[Pago]:
        consulta = f"{CONSULTA_BASE} WHERE 1 = 1"
        parametros: list[object] = []

        if usuario_id is not None:
            consulta += " AND p.usuario_id = ?"
            parametros.append(usuario_id)

        consulta += " ORDER BY p.fecha DESC, p.id DESC"

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            filas = cursor.fetchall()
        finally:
            cursor.close()

        return [_fila_a_pago(fila) for fila in filas]

    def obtener(
        self, pago_id: int, usuario_id: int | None = None
    ) -> Pago | None:
        consulta = f"{CONSULTA_BASE} WHERE p.id = ?"
        parametros: list[object] = [pago_id]

        if usuario_id is not None:
            consulta += " AND p.usuario_id = ?"
            parametros.append(usuario_id)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta, parametros)
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_pago(fila) if fila else None

    def siguiente_codigo(self) -> str:
        cursor = self.conexion.cursor()

        try:
            cursor.execute("SELECT COUNT(*) FROM dbo.pagos")
            total = cursor.fetchone()[0]
        finally:
            cursor.close()

        return f"PAG-{total + 1:04d}"

    def _mascota_id(self, mascota_nombre: str | None) -> int | None:
        if not mascota_nombre:
            return None

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                "SELECT TOP 1 id FROM dbo.mascotas WHERE nombre = ? "
                "ORDER BY id",
                mascota_nombre.strip(),
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return int(fila[0]) if fila else None

    def crear(
        self,
        usuario_id: int,
        codigo: str,
        concepto: str,
        fecha: date,
        monto: float,
        metodo: str | None,
        estado: str,
        mascota_nombre: str | None = None,
        mascota_id: int | None = None,
    ) -> Pago:
        metodo_id = obtener_o_crear_id(self.conexion, "metodos_pago", metodo)
        estado_id = obtener_id(self.conexion, "estados_pago", estado)
        if estado_id is None:
            estado_id = obtener_id(self.conexion, "estados_pago", "Pendiente")

        if mascota_id is None:
            mascota_id = self._mascota_id(mascota_nombre)

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.pagos
                    (usuario_id, mascota_id, codigo, concepto, fecha, monto,
                     metodo_id, estado_id)
                OUTPUT INSERTED.id
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                usuario_id,
                mascota_id,
                codigo,
                concepto,
                fecha,
                monto,
                metodo_id,
                estado_id,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        if fila is None:
            raise RuntimeError("No se pudo recuperar el pago creado")

        pago = self.obtener(int(fila[0]))
        if pago is None:
            raise RuntimeError("No se pudo recuperar el pago creado")

        return pago

    def crear_detalle(
        self,
        pago_id: int,
        producto_id: int,
        cantidad: int,
        precio_unitario: float,
    ) -> None:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.pago_detalle
                    (pago_id, producto_id, cantidad, precio_unitario)
                VALUES (?, ?, ?, ?)
                """,
                pago_id,
                producto_id,
                cantidad,
                precio_unitario,
            )
        finally:
            cursor.close()

    def marcar_pagado(
        self, pago_id: int, usuario_id: int | None = None
    ) -> Pago | None:
        consulta = """
            UPDATE dbo.pagos
            SET estado_id = (SELECT id FROM dbo.estados_pago
                             WHERE nombre = N'Pagado')
            WHERE id = ?
        """
        parametros: list[object] = [pago_id]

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

        return self.obtener(pago_id)
