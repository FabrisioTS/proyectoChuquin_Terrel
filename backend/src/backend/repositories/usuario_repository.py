from typing import Any

import pyodbc

from ..models.usuario_model import Usuario
from ..schemas.usuario_esquema import UsuarioRegistro

# Columnas de la consulta base (rol resuelto desde el catálogo).
COLUMNAS_USUARIO = (
    "u.id, u.nombres, u.apellidos, u.email, u.telefono, u.dni, "
    "u.password_hash, r.nombre AS rol"
)

CONSULTA_BASE = (
    f"SELECT {COLUMNAS_USUARIO} FROM dbo.usuarios u "
    "JOIN dbo.roles r ON r.id = u.rol_id"
)


def _fila_a_usuario(fila: pyodbc.Row) -> Usuario:
    return Usuario(
        id=fila.id,
        nombres=fila.nombres,
        apellidos=fila.apellidos,
        email=fila.email,
        telefono=fila.telefono,
        dni=fila.dni,
        password_hash=fila.password_hash,
        rol=fila.rol,
    )


class UsuarioRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def _buscar_uno(self, condicion: str, valor: Any) -> Usuario | None:
        cursor = self.conexion.cursor()

        try:
            # Consulta parametrizada con "?" (evita inyección SQL).
            cursor.execute(f"{CONSULTA_BASE} WHERE {condicion}", valor)
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return _fila_a_usuario(fila) if fila else None

    def obtener_usuario_por_id(self, usuario_id: int) -> Usuario | None:
        return self._buscar_uno("u.id = ?", usuario_id)

    def obtener_usuario_por_email(self, email: str) -> Usuario | None:
        return self._buscar_uno("u.email = ?", email)

    def obtener_usuario_por_dni(self, dni: str) -> Usuario | None:
        return self._buscar_uno("u.dni = ?", dni)

    def listar_por_rol(self, rol: str | None = None) -> list[Usuario]:
        cursor = self.conexion.cursor()
        try:
            if rol:
                cursor.execute(
                    f"{CONSULTA_BASE} WHERE r.nombre = ? ORDER BY u.apellidos, u.nombres",
                    rol,
                )
            else:
                cursor.execute(
                    f"{CONSULTA_BASE} ORDER BY u.apellidos, u.nombres"
                )
            filas = cursor.fetchall()
            return [_fila_a_usuario(fila) for fila in filas]
        finally:
            cursor.close()

    def crear_usuario(
        self,
        usuario_datos: UsuarioRegistro,
        password_hashed: str,
        rol: str = "propietario",
    ) -> Usuario:
        consulta = """
            INSERT INTO dbo.usuarios
                (nombres, apellidos, email, telefono, dni, password_hash, rol_id)
            OUTPUT INSERTED.id
            VALUES (?, ?, ?, ?, ?, ?, (SELECT id FROM dbo.roles WHERE nombre = ?))
        """

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                consulta,
                usuario_datos.nombres,
                usuario_datos.apellidos,
                usuario_datos.email,
                usuario_datos.telefono,
                usuario_datos.dni,
                password_hashed,
                rol,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        if fila is None:
            raise RuntimeError("No se pudo recuperar el usuario recién creado")

        usuario = self.obtener_usuario_por_id(int(fila[0]))
        if usuario is None:
            raise RuntimeError("No se pudo recuperar el usuario recién creado")

        return usuario

    def actualizar_usuario(
        self,
        usuario_id: int,
        nombres: str,
        apellidos: str,
        email: str,
        telefono: str,
    ) -> Usuario:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                """
                UPDATE dbo.usuarios
                SET nombres = ?, apellidos = ?, email = ?, telefono = ?
                WHERE id = ?
                """,
                nombres,
                apellidos,
                email,
                telefono,
                usuario_id,
            )
        finally:
            cursor.close()

        usuario = self.obtener_usuario_por_id(usuario_id)
        if usuario is None:
            raise RuntimeError("No se pudo recuperar el usuario actualizado")

        return usuario

    def actualizar_password_hash(
        self, usuario_id: int, password_hashed: str
    ) -> None:
        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                "UPDATE dbo.usuarios SET password_hash = ? WHERE id = ?",
                password_hashed,
                usuario_id,
            )
        finally:
            cursor.close()
