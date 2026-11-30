"""Inicialización automática de la base de datos.

Crea (si faltan) la base veterinaria_db, los catálogos, las tablas e índices
del esquema normalizado, los usuarios de prueba, los perfiles de veterinarios,
el catálogo de productos y datos de demostración.

Orden de arranque (importante para migrar bases antiguas):
    1) bootstrap_usuarios.sql  (roles, especialidades, usuarios, veterinarios)
    2) usuarios de prueba + roles + perfiles de veterinarios
    3) crear_base_datos.sql    (esquema normalizado y migración de datos)
    4) productos, datos demo y detalle de pagos históricos

Es idempotente: se puede ejecutar en cada arranque sin duplicar datos.
"""

import logging
import re
from datetime import date, timedelta
from pathlib import Path

import pyodbc

from ..core.config import DB_DRIVER, DB_NAME, DB_SERVER, DB_TIMEOUT
from ..core.segurity import hash_password
from ..repositories.catalogos import obtener_id, obtener_o_crear_id
from .semillas import MASCOTAS_DEMO, PRODUCTOS_SEMILLA

logger = logging.getLogger(__name__)

DIRECTORIO_SQL = Path(__file__).resolve().parent / "scripts"
RUTA_SQL = DIRECTORIO_SQL / "crear_base_datos.sql"
RUTA_BOOTSTRAP = DIRECTORIO_SQL / "bootstrap_usuarios.sql"

USUARIOS_PRUEBA = (
    {
        "nombres": "Administrador",
        "apellidos": "Veterinaria",
        "email": "admin@veterinaria.com",
        "telefono": "987654321",
        "dni": "10000001",
        "password": "Admin1234",
        "rol": "admin",
    },
    {
        "nombres": "Ana",
        "apellidos": "Perez",
        "email": "ana.perez@correo.com",
        "telefono": "987654322",
        "dni": "10000002",
        "password": "Clave1234",
        "rol": "propietario",
    },
    {
        "nombres": "Luis",
        "apellidos": "Gomez",
        "email": "luis.gomez@correo.com",
        "telefono": "987654323",
        "dni": "10000003",
        "password": "Clave1234",
        "rol": "propietario",
    },
    {
        "nombres": "Mariana",
        "apellidos": "Pariona",
        "email": "mariana.pariona@veterinaria.com",
        "telefono": "987654324",
        "dni": "10000004",
        "password": "Vet12345",
        "rol": "veterinario",
    },
    {
        "nombres": "Alonso",
        "apellidos": "Requena",
        "email": "alonso.requena@veterinaria.com",
        "telefono": "987654325",
        "dni": "10000005",
        "password": "Vet12345",
        "rol": "veterinario",
    },
    {
        "nombres": "Lucía",
        "apellidos": "Mendoza",
        "email": "lucia.mendoza@veterinaria.com",
        "telefono": "987654326",
        "dni": "10000006",
        "password": "Vet12345",
        "rol": "veterinario",
    },
)

# (email, nombre_mostrado, especialidad)
VETERINARIOS_PRUEBA = (
    (
        "mariana.pariona@veterinaria.com",
        "Dra. Mariana Pariona",
        "Medicina General",
    ),
    ("alonso.requena@veterinaria.com", "Dr. Alonso Requena", "Dermatología"),
    ("lucia.mendoza@veterinaria.com", "Dra. Lucía Mendoza", "Medicina General"),
)


def _cadena_conexion(base: str) -> str:
    return (
        f"DRIVER={{{DB_DRIVER}}};"
        f"SERVER={DB_SERVER};"
        f"DATABASE={base};"
        "Trusted_Connection=yes;"
        "TrustServerCertificate=yes;"
    )


def _dividir_bloques(sql: str) -> list[str]:
    """Separa el script en lotes usando las líneas GO (como SSMS)."""
    bloques = re.split(r"(?im)^\s*GO\s*$", sql)
    return [bloque.strip() for bloque in bloques if bloque.strip()]


def _ejecutar_bloques(conexion: pyodbc.Connection, sql: str) -> None:
    cursor = conexion.cursor()

    try:
        for bloque in _dividir_bloques(sql):
            try:
                cursor.execute(bloque)
            except pyodbc.Error as error:
                # Si dos arranques ocurren a la vez, el otro proceso pudo
                # crear el objeto primero: se continúa sin romper el arranque.
                mensaje = str(error).lower()
                if "already exists" in mensaje or "ya existe" in mensaje:
                    logger.debug("Objeto ya existente, se continúa: %s", mensaje)
                    continue
                raise
    finally:
        cursor.close()


def _validar_nombre_base() -> str:
    if not re.fullmatch(r"[A-Za-z0-9_]+", DB_NAME):
        raise ValueError(f"Nombre de base de datos inválido: {DB_NAME!r}")
    return DB_NAME


def _insertar_usuarios_prueba(conexion: pyodbc.Connection) -> int:
    """Inserta solo los usuarios de prueba cuyo email todavía no exista."""
    insertados = 0

    for usuario in USUARIOS_PRUEBA:
        cursor = conexion.cursor()

        try:
            cursor.execute(
                "SELECT 1 FROM dbo.usuarios WHERE email = ?",
                usuario["email"],
            )

            if cursor.fetchone() is not None:
                continue

            cursor.execute(
                """
                INSERT INTO dbo.usuarios
                    (nombres, apellidos, email, telefono, dni, password_hash,
                     rol_id)
                VALUES (?, ?, ?, ?, ?, ?,
                        (SELECT id FROM dbo.roles WHERE nombre = ?))
                """,
                usuario["nombres"],
                usuario["apellidos"],
                usuario["email"],
                usuario["telefono"],
                usuario["dni"],
                hash_password(usuario["password"]),
                usuario["rol"],
            )
            insertados += 1
        except pyodbc.IntegrityError:
            # Otro proceso insertó el mismo email/DNI al mismo tiempo.
            continue
        finally:
            cursor.close()

    return insertados


def _asignar_roles(conexion: pyodbc.Connection) -> None:
    """Corrige el rol de los usuarios de prueba ya existentes."""
    cursor = conexion.cursor()

    try:
        for usuario in USUARIOS_PRUEBA:
            cursor.execute(
                """
                UPDATE dbo.usuarios
                SET rol_id = (SELECT id FROM dbo.roles WHERE nombre = ?)
                WHERE email = ?
                """,
                usuario["rol"],
                usuario["email"],
            )
    finally:
        cursor.close()


def _seed_veterinarios(conexion: pyodbc.Connection) -> None:
    """Crea/actualiza el perfil 1:1 de los veterinarios de prueba."""
    for email, nombre_mostrado, especialidad in VETERINARIOS_PRUEBA:
        usuario_id = _obtener_id_usuario(conexion, email)
        especialidad_id = obtener_id(conexion, "especialidades", especialidad)

        if usuario_id is None or especialidad_id is None:
            continue

        cursor = conexion.cursor()

        try:
            cursor.execute(
                "SELECT 1 FROM dbo.veterinarios WHERE usuario_id = ?",
                usuario_id,
            )

            if cursor.fetchone() is not None:
                cursor.execute(
                    """
                    UPDATE dbo.veterinarios
                    SET especialidad_id = ?, nombre_mostrado = ?
                    WHERE usuario_id = ?
                    """,
                    especialidad_id,
                    nombre_mostrado,
                    usuario_id,
                )
                continue

            cursor.execute(
                """
                INSERT INTO dbo.veterinarios
                    (usuario_id, especialidad_id, nombre_mostrado)
                VALUES (?, ?, ?)
                """,
                usuario_id,
                especialidad_id,
                nombre_mostrado,
            )
        finally:
            cursor.close()


def _insertar_productos(conexion: pyodbc.Connection) -> int:
    """Siembra el catálogo solo si la tabla productos está vacía."""
    cursor = conexion.cursor()

    try:
        cursor.execute("SELECT COUNT(*) FROM dbo.productos")
        if cursor.fetchone()[0] > 0:
            return 0
    finally:
        cursor.close()

    insertados = 0

    for producto in PRODUCTOS_SEMILLA:
        nombre, categoria, precio, stock, descripcion, emoji, imagen = producto
        categoria_id = obtener_o_crear_id(
            conexion, "categorias_producto", categoria
        )
        cursor = conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.productos
                    (nombre, categoria_id, precio, stock, descripcion, emoji,
                     imagen, activo)
                VALUES (?, ?, ?, ?, ?, ?, ?, 1)
                """,
                nombre,
                categoria_id,
                precio,
                stock,
                descripcion,
                emoji,
                imagen,
            )
            insertados += 1
        finally:
            cursor.close()

    return insertados


def _obtener_id_usuario(conexion: pyodbc.Connection, email: str) -> int | None:
    cursor = conexion.cursor()

    try:
        cursor.execute("SELECT id FROM dbo.usuarios WHERE email = ?", email)
        fila = cursor.fetchone()
    finally:
        cursor.close()

    return fila[0] if fila else None


def _insertar_demo(conexion: pyodbc.Connection) -> bool:
    """Crea mascotas, historial, citas, vacunas y pagos de ejemplo.

    Solo se ejecuta si la tabla mascotas está vacía, para no ensuciar una
    base que ya tiene datos reales.
    """
    cursor = conexion.cursor()

    try:
        cursor.execute("SELECT COUNT(*) FROM dbo.mascotas")
        if cursor.fetchone()[0] > 0:
            return False
    finally:
        cursor.close()

    propietario_id = _obtener_id_usuario(conexion, "ana.perez@correo.com")
    mariana_id = _obtener_id_usuario(
        conexion, "mariana.pariona@veterinaria.com"
    )
    alonso_id = _obtener_id_usuario(
        conexion, "alonso.requena@veterinaria.com"
    )

    if propietario_id is None or mariana_id is None or alonso_id is None:
        return False

    doctores = {
        "Dra. Mariana Pariona": mariana_id,
        "Dr. Alonso Requena": alonso_id,
    }

    hoy = date.today()
    mascota_ids: list[int] = []

    for mascota in MASCOTAS_DEMO:
        (
            nombre,
            especie,
            raza,
            edad,
            sexo,
            peso,
            microchip,
            diagnostico,
            cobertura,
            foto,
        ) = mascota

        especie_id = obtener_id(conexion, "especies_codigo", especie)
        cobertura_id = obtener_o_crear_id(
            conexion, "planes_cobertura", cobertura
        )
        cursor = conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.mascotas
                    (usuario_id, nombre, especie_id, raza, edad, sexo, peso,
                     microchip, cobertura_id, foto, activo)
                OUTPUT INSERTED.id
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)
                """,
                propietario_id,
                nombre,
                especie_id,
                raza,
                edad,
                sexo,
                peso,
                microchip,
                cobertura_id,
                foto,
            )
            mascota_id = int(cursor.fetchone()[0])
            mascota_ids.append(mascota_id)

            if diagnostico:
                cursor.execute(
                    """
                    INSERT INTO dbo.historial
                        (usuario_id, mascota_id, veterinario_id, fecha, motivo,
                         diagnostico)
                    VALUES (?, ?, ?, ?, N'Diagnóstico registrado', ?)
                    """,
                    propietario_id,
                    mascota_id,
                    mariana_id,
                    hoy,
                    diagnostico,
                )
        finally:
            cursor.close()

    simba_id, milo_id = mascota_ids[0], mascota_ids[1]

    historial = (
        (
            simba_id,
            hoy - timedelta(days=18),
            "Dra. Mariana Pariona",
            "Consulta por sensibilidad en la piel",
            "Dermatitis alérgica leve por contacto.",
            "Shampoo medicado cada 3 días por 14 días.",
            "Clorexidina 2% shampoo. Prednisolona 5 mg por 5 días.",
        ),
        (
            simba_id,
            hoy - timedelta(days=60),
            "Dra. Mariana Pariona",
            "Control post-operatorio",
            "Herida quirúrgica en correcta evolución.",
            "Limpieza diaria y antibiótico por 7 días.",
            "Amoxicilina 250 mg cada 12 horas por 7 días.",
        ),
        (
            milo_id,
            hoy - timedelta(days=45),
            "Dr. Alonso Requena",
            "Chequeo general y desparasitación",
            "Paciente sano, peso y constantes normales.",
            "Desparasitación interna y externa mensual.",
            "NexGard Spectra 1 tableta mensual. Praziquantel según peso.",
        ),
    )

    for registro in historial:
        cursor = conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.historial
                    (usuario_id, mascota_id, veterinario_id, fecha, motivo,
                     diagnostico, tratamiento, receta)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                propietario_id,
                registro[0],
                doctores.get(registro[2], mariana_id),
                registro[1],
                registro[3],
                registro[4],
                registro[5],
                registro[6],
            )
        finally:
            cursor.close()

    sede_id = obtener_id(
        conexion, "sedes", "Sede Central - San Carlos"
    )
    estado_confirmada = obtener_id(conexion, "estados_cita", "Confirmada")

    citas = (
        (
            simba_id,
            "Control dermatológico",
            hoy + timedelta(days=3),
            "09:30",
        ),
        (
            milo_id,
            "Vacunación anual",
            hoy + timedelta(days=10),
            "11:00",
        ),
    )

    for cita in citas:
        cursor = conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.citas
                    (usuario_id, mascota_id, veterinario_id, motivo, fecha,
                     hora, sede_id, estado_id)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                propietario_id,
                cita[0],
                mariana_id,
                cita[1],
                cita[2],
                cita[3],
                sede_id,
                estado_confirmada,
            )
        finally:
            cursor.close()

    vacunas = (
        (
            simba_id,
            "Rabia",
            "Vacuna",
            hoy - timedelta(days=300),
            hoy + timedelta(days=65),
            "RAB-2025-01",
            "Aplicada sin reacciones adversas.",
        ),
        (
            milo_id,
            "Triple Felina",
            "Vacuna",
            hoy - timedelta(days=340),
            hoy + timedelta(days=25),
            "TF-2025-08",
            "Refuerzo anual programado.",
        ),
    )

    for vacuna in vacunas:
        tipo_id = obtener_id(conexion, "tipos_registro", vacuna[2])
        cursor = conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.vacunas
                    (usuario_id, mascota_id, veterinario_id, nombre, tipo_id,
                     fecha_aplicacion, proxima_dosis, lote, observaciones)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                propietario_id,
                vacuna[0],
                mariana_id,
                vacuna[1],
                tipo_id,
                vacuna[3],
                vacuna[4],
                vacuna[5],
                vacuna[6],
            )
        finally:
            cursor.close()

    pagos = (
        (
            "PAG-0001",
            "Consulta dermatológica",
            hoy - timedelta(days=18),
            80.0,
            "Tarjeta",
            "Pagado",
            simba_id,
        ),
        (
            "PAG-0002",
            "Vacunación anual",
            hoy - timedelta(days=5),
            120.0,
            "Efectivo",
            "Pendiente",
            milo_id,
        ),
    )

    for pago in pagos:
        metodo_id = obtener_o_crear_id(conexion, "metodos_pago", pago[4])
        estado_id = obtener_id(conexion, "estados_pago", pago[5])
        cursor = conexion.cursor()

        try:
            cursor.execute(
                """
                INSERT INTO dbo.pagos
                    (usuario_id, mascota_id, codigo, concepto, fecha, monto,
                     metodo_id, estado_id)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                propietario_id,
                pago[6],
                pago[0],
                pago[1],
                pago[2],
                pago[3],
                metodo_id,
                estado_id,
            )
        finally:
            cursor.close()

    return True


def _migrar_detalle_pagos(conexion: pyodbc.Connection) -> int:
    """Convierte las compras históricas ('Nx Producto') en pago_detalle.

    Es una migración de mejor esfuerzo: los nombres de producto deben seguir
    existiendo en el catálogo. Las líneas que no se reconocen se omiten.
    """
    cursor = conexion.cursor()

    try:
        cursor.execute(
            """
            SELECT p.id, p.concepto
            FROM dbo.pagos p
            WHERE p.concepto LIKE N'Compra de tienda:%'
              AND NOT EXISTS (
                  SELECT 1 FROM dbo.pago_detalle d WHERE d.pago_id = p.id
              )
            """
        )
        pendientes = cursor.fetchall()
    finally:
        cursor.close()

    migrados = 0

    for pago_id, concepto in pendientes:
        texto = concepto.split(":", 1)[1] if ":" in concepto else ""
        lineas: list[tuple[int, int, float]] = []

        for parte in texto.split(","):
            coincidencia = re.match(
                r"^\s*(\d+)\s*x\s*(.+?)\s*$", parte, re.IGNORECASE
            )
            if not coincidencia:
                continue

            cantidad = int(coincidencia.group(1))
            nombre = coincidencia.group(2)

            cursor = conexion.cursor()

            try:
                cursor.execute(
                    "SELECT TOP 1 id, precio FROM dbo.productos "
                    "WHERE nombre = ? ORDER BY id",
                    nombre,
                )
                producto = cursor.fetchone()
            finally:
                cursor.close()

            if producto is None:
                continue

            lineas.append((int(producto[0]), cantidad, float(producto[1])))

        for producto_id, cantidad, precio in lineas:
            cursor = conexion.cursor()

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
                    precio,
                )
                migrados += 1
            except pyodbc.IntegrityError:
                # Línea duplicada: ya fue migrada.
                continue
            finally:
                cursor.close()

    return migrados


def _crear_base_si_no_existe(conexion: pyodbc.Connection, base: str) -> None:
    cursor = conexion.cursor()

    try:
        cursor.execute("SELECT DB_ID(?)", base)

        if cursor.fetchone()[0] is not None:
            return

        try:
            # El nombre se valida antes con _validar_nombre_base(),
            # por lo que es seguro interpolarlo como identificador.
            cursor.execute(f"CREATE DATABASE [{base}]")
        except pyodbc.Error as error:
            # Otro proceso pudo crearla al mismo tiempo.
            mensaje = str(error).lower()
            if "already exists" not in mensaje and "ya existe" not in mensaje:
                raise
    finally:
        cursor.close()


def inicializar_base_datos() -> int:
    """Crea/verifica la base y devuelve cuántos usuarios de prueba insertó."""
    base = _validar_nombre_base()
    sql_bootstrap = RUTA_BOOTSTRAP.read_text(encoding="utf-8")
    sql = RUTA_SQL.read_text(encoding="utf-8")

    # autocommit=True: CREATE DATABASE no puede ejecutarse dentro
    # de una transacción abierta por pyodbc.
    conexion = pyodbc.connect(
        _cadena_conexion("master"), autocommit=True, timeout=DB_TIMEOUT
    )

    try:
        _crear_base_si_no_existe(conexion, base)
    finally:
        conexion.close()

    # El script de esquema se ejecuta dentro de la base destino.
    conexion = pyodbc.connect(
        _cadena_conexion(base), autocommit=True, timeout=DB_TIMEOUT
    )

    try:
        # 1) Catálogos mínimos, usuarios con rol_id y tabla de veterinarios.
        _ejecutar_bloques(conexion, sql_bootstrap)

        # 2) Usuarios y perfiles de veterinarios (antes de migrar citas e
        #    historial, para que los nombres de doctores se resuelvan).
        insertados = _insertar_usuarios_prueba(conexion)
        _asignar_roles(conexion)
        _seed_veterinarios(conexion)

        # 3) Esquema normalizado + migración de datos existentes.
        _ejecutar_bloques(conexion, sql)

        # 4) Semillas y migración de comprobantes históricos.
        productos = _insertar_productos(conexion)
        demo = _insertar_demo(conexion)
        detalles = _migrar_detalle_pagos(conexion)

        logger.info(
            "Semillas: %s usuarios, %s productos, %s líneas de pago, demo=%s",
            insertados,
            productos,
            detalles,
            demo,
        )
        return insertados
    finally:
        conexion.close()
