"""Consultas sobre el perfil 1:1 de los veterinarios."""

import re

import pyodbc


class VeterinarioRepository:
    def __init__(self, conexion: pyodbc.Connection):
        self.conexion = conexion

    def resolver_id_por_nombre(self, nombre: str | None) -> int | None:
        """Convierte un nombre visible ("Dra. Ana Pérez") en un usuario_id."""
        if not nombre:
            return None

        nombre = nombre.strip()
        if not nombre:
            return None

        sin_titulo = re.sub(
            r"^(dr\.?|dra\.?)\s+", "", nombre, flags=re.IGNORECASE
        ).strip()

        cursor = self.conexion.cursor()

        try:
            cursor.execute(
                "SELECT usuario_id FROM dbo.veterinarios "
                "WHERE nombre_mostrado = ? "
                "   OR REPLACE(REPLACE(nombre_mostrado, N'Dr. ', N''), "
                "               N'Dra. ', N'') = ?",
                nombre,
                sin_titulo,
            )
            fila = cursor.fetchone()

            if fila:
                return int(fila[0])

            cursor.execute(
                "SELECT id FROM dbo.usuarios "
                "WHERE CONCAT(nombres, N' ', apellidos) = ? "
                "   OR CONCAT(nombres, N' ', apellidos) = ?",
                nombre,
                sin_titulo,
            )
            fila = cursor.fetchone()
        finally:
            cursor.close()

        return int(fila[0]) if fila else None
