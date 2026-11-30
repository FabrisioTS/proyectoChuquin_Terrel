from datetime import date

from fastapi import HTTPException, status

from ..models.pago_model import Pago
from ..models.usuario_model import Usuario
from ..repositories.pago_repository import PagoRepository
from ..repositories.producto_repository import ProductoRepository
from ..schemas.pago_esquema import CheckoutSolicitud, PagoCrearDirecto
from .alcance import usuario_filtro


class PagoService:
    def __init__(
        self,
        pago_repositorio: PagoRepository,
        producto_repositorio: ProductoRepository,
    ):
        self.pago_repositorio = pago_repositorio
        self.producto_repositorio = producto_repositorio

    def listar(self, usuario: Usuario) -> list[Pago]:
        return self.pago_repositorio.listar(usuario_filtro(usuario))

    def checkout(self, usuario: Usuario, datos: CheckoutSolicitud) -> Pago:
        """Valida stock, descuenta y crea el comprobante en una transacción.

        Si cualquier producto no existe o no tiene stock, se lanza un 400 y
        get_db hace rollback de todos los cambios.
        """
        # Se agrupan las líneas repetidas para respetar la unicidad
        # (pago_id, producto_id) de pago_detalle.
        cantidades: dict[int, int] = {}
        for item in datos.items:
            cantidades[item.producto_id] = (
                cantidades.get(item.producto_id, 0) + item.cantidad
            )

        total = 0.0
        detalle: list[str] = []
        lineas: list[tuple[int, int, float]] = []

        for producto_id, cantidad in cantidades.items():
            producto = self.producto_repositorio.obtener(producto_id)

            if not producto or not producto.activo:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail=f"Producto {producto_id} no encontrado",
                )

            if producto.stock < cantidad:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=(
                        f"Stock insuficiente para {producto.nombre}: "
                        f"disponible {producto.stock}"
                    ),
                )

            if not self.producto_repositorio.descontar_stock(
                producto_id, cantidad
            ):
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"No se pudo descontar el stock de {producto.nombre}",
                )

            total += producto.precio * cantidad
            detalle.append(f"{cantidad}x {producto.nombre}")
            lineas.append((producto.id, cantidad, producto.precio))

        concepto = "Compra de tienda: " + ", ".join(detalle)

        pago = self.pago_repositorio.crear(
            usuario_id=usuario.id,
            codigo=self.pago_repositorio.siguiente_codigo(),
            concepto=concepto[:200],
            fecha=date.today(),
            monto=round(total, 2),
            metodo=datos.metodo,
            estado="Pagado",
        )

        for producto_id, cantidad, precio in lineas:
            self.pago_repositorio.crear_detalle(
                pago.id, producto_id, cantidad, precio
            )

        return pago

    def marcar_pagado(self, usuario: Usuario, pago_id: int) -> Pago:
        pago = self.pago_repositorio.marcar_pagado(
            pago_id, usuario_filtro(usuario)
        )

        if not pago:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Pago no encontrado",
            )

        return pago

    def registrar_directo(self, usuario: Usuario, datos: PagoCrearDirecto) -> Pago:
        target_usuario_id = datos.usuario_id or usuario.id
        codigo = self.pago_repositorio.siguiente_codigo()
        return self.pago_repositorio.crear(
            usuario_id=target_usuario_id,
            codigo=codigo,
            concepto=datos.concepto.strip()[:200],
            fecha=date.today(),
            monto=round(datos.monto, 2),
            metodo=datos.metodo,
            estado=datos.estado,
            mascota_nombre=datos.mascota_nombre,
            mascota_id=datos.mascota_id,
        )
