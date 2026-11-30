"""Resolución de valores de catálogo a sus identificadores.

Las tablas y columnas se eligen de una lista blanca interna; los valores
siempre se envían como parámetros para evitar inyección SQL.
"""

import pyodbc

# clave interna -> (tabla, columna)
_CATALOGOS: dict[str, tuple[str, str]] = {
    "roles": ("roles", "nombre"),
    "especies_codigo": ("especies", "codigo"),
    "especies_solicitud": ("especies", "codigo_solicitud"),
    "categorias_producto": ("categorias_producto", "nombre"),
    "estados_cita": ("estados_cita", "nombre"),
    "estados_pago": ("estados_pago", "nombre"),
    "metodos_pago": ("metodos_pago", "nombre"),
    "tipos_registro": ("tipos_registro", "nombre"),
    "servicios": ("servicios", "nombre"),
    "especialidades": ("especialidades", "nombre"),
    "sedes": ("sedes", "nombre"),
    "estados_solicitud": ("estados_solicitud", "nombre"),
    "turnos": ("turnos", "nombre"),
    "planes_cobertura": ("planes_cobertura", "nombre"),
}


def _destino(clave: str) -> tuple[str, str]:
    try:
        return _CATALOGOS[clave]
    except KeyError as error:
        raise ValueError(f"Catálogo no permitido: {clave!r}") from error


def obtener_id(
    conexion: pyodbc.Connection, clave: str, valor: str | None
) -> int | None:
    """Devuelve el id de un valor de catálogo, o None si no existe."""
    if valor is None:
        return None

    tabla, columna = _destino(clave)
    cursor = conexion.cursor()

    try:
        cursor.execute(
            f"SELECT id FROM dbo.{tabla} WHERE {columna} = ?",
            valor,
        )
        fila = cursor.fetchone()
    finally:
        cursor.close()

    return int(fila[0]) if fila else None


def obtener_o_crear_id(
    conexion: pyodbc.Connection, clave: str, valor: str | None
) -> int | None:
    """Devuelve el id del valor y lo crea en el catálogo si aún no existe."""
    if valor is None:
        return None

    valor = str(valor).strip()
    if not valor:
        return None

    existente = obtener_id(conexion, clave, valor)
    if existente is not None:
        return existente

    tabla, columna = _destino(clave)
    cursor = conexion.cursor()

    try:
        cursor.execute(
            f"INSERT INTO dbo.{tabla} ({columna}) OUTPUT INSERTED.id VALUES (?)",
            valor,
        )
        fila = cursor.fetchone()
    finally:
        cursor.close()

    if fila is None:
        raise RuntimeError(f"No se pudo crear el valor {valor!r} en {tabla}")

    return int(fila[0])


def obtener_o_crear_sede(
    conexion: pyodbc.Connection,
    nombre: str | None,
    direccion: str | None = None,
) -> int | None:
    """Resuelve una sede por nombre y completa su dirección si está vacía."""
    if nombre is None:
        return None

    nombre = nombre.strip()
    if not nombre:
        return None

    sede_id = obtener_id(conexion, "sedes", nombre)
    cursor = conexion.cursor()

    try:
        if sede_id is not None:
            if direccion:
                cursor.execute(
                    "UPDATE dbo.sedes SET direccion = ? "
                    "WHERE id = ? "
                    "AND (direccion IS NULL OR LTRIM(RTRIM(direccion)) = '')",
                    direccion,
                    sede_id,
                )
            return sede_id

        cursor.execute(
            "INSERT INTO dbo.sedes (nombre, direccion) "
            "OUTPUT INSERTED.id VALUES (?, ?)",
            nombre,
            direccion,
        )
        fila = cursor.fetchone()
    finally:
        cursor.close()

    if fila is None:
        raise RuntimeError(f"No se pudo crear la sede {nombre!r}")

    return int(fila[0])
