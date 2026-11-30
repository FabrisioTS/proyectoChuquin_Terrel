import pyodbc

from ..models.producto_model import Producto
from ..schemas.producto_esquema import ProductoActualizar, ProductoCrear
from .catalogos import obtener_o_crear_id

COLUMNAS_PRODUCTO = (
    "p.id, p.nombre, c.nombre AS categoria, p.precio, p.stock, "
    "p.descripcion, p.emoji, p.imagen, p.activo, p.creado_en"
)

CONSULTA_BASE = (
    f"SELECT {COLUMNAS_PRODUCTO} FROM dbo.productos p "
    "JOIN dbo.categorias_producto c ON c.id = p.categoria_id"
)


def _fila_a_producto(fila: pyodbc.Row) -> Producto:
    return Producto(
        id=fila.id,
        nombre=fila.nombre,
        categoria=fila.categoria,
        precio=float(fila.precio),
        stock=fila.stock,
        descripcion=fila.descripcion,
        emoji=fila.emoji,
        imagen=fila.imagen,
        activo=bool(fila.activo),
        creado_en=fila.creado_en,
    )


class ProductoRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def listar(self, incluir_inactivos: bool = False) -> list[Producto]:
        consulta = CONSULTA_BASE

        if not incluir_inactivos:
            consulta += " WHERE p.activo = 1"

        consulta += " ORDER BY p.nombre"

        cursor = self.conexion.cursor()

        try:
            cursor.execute(consulta)
            filas = cursor.fetchall()
        finally:
            cursor.close()

        return [_fila_a_producto(fila) for fila in filas]

    def obtener(self, producto_id: int) -> Producto | None:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                f"{CONSULTA_BASE} WHERE p.id = ?",
                producto_id,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_producto(fila) if fila else None

    def crear(self, datos: ProductoCrear) -> Producto:
        categoria_id = obtener_o_crear_id(
            self.conexion, "categorias_producto", datos.categoria
        )

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.productos
                    (nombre, categoria_id, precio, stock, descripcion, emoji,
                     imagen, activo)
                OUTPUT INSERTED.id
                VALUES (?, ?, ?, ?, ?, ?, ?, 1)
                """,
                datos.nombre,
                categoria_id,
                datos.precio,
                datos.stock,
                datos.descripcion,
                datos.emoji,
                datos.imagen,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        if fila is None:
            raise RuntimeError("No se pudo recuperar el producto creado")

        producto = self.obtener(int(fila[0]))
        if producto is None:
            raise RuntimeError("No se pudo recuperar el producto creado")

        return producto

    def actualizar(
        self, producto_id: int, datos: ProductoActualizar
    ) -> Producto | None:
        categoria_id = obtener_o_crear_id(
            self.conexion, "categorias_producto", datos.categoria
        )

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                UPDATE dbo.productos
                SET nombre = ?, categoria_id = ?, precio = ?, stock = ?,
                    descripcion = ?, emoji = ?, imagen = ?
                WHERE id = ?
                """,
                datos.nombre,
                categoria_id,
                datos.precio,
                datos.stock,
                datos.descripcion,
                datos.emoji,
                datos.imagen,
                producto_id,
            )
            filas = cursor.rowcount
        finally:
            cursor.close()

        if filas == 0:
            return None

        return self.obtener(producto_id)

    def eliminar(self, producto_id: int) -> bool:
        """Baja lógica para no romper comprobantes históricos."""
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                "UPDATE dbo.productos SET activo = 0 WHERE id = ? AND activo = 1",
                producto_id,
            )
            filas = cursor.rowcount
        finally:
            cursor.close()

        return filas > 0

    def descontar_stock(self, producto_id: int, cantidad: int) -> bool:
        """Descuenta stock solo si alcanza; devuelve False si no hay suficiente."""
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                UPDATE dbo.productos
                SET stock = stock - ?
                WHERE id = ? AND activo = 1 AND stock >= ?
                """,
                cantidad,
                producto_id,
                cantidad,
            )
            filas = cursor.rowcount
        finally:
            cursor.close()

        return filas > 0
