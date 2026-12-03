"""
Función 3 - Alerta de inventario (punto 2.4 de la propuesta)

Se activa sola cuando cambia el inventario en DynamoDB (DynamoDB Streams).
Si el stock de un medicamento baja del mínimo, avisa a farmacia por SNS.
"""
import os

import boto3

sns = boto3.client("sns")
TOPICO_FARMACIA = os.environ["TOPICO_FARMACIA"]


def numero(imagen, campo):
    """Lee un número desde el formato de DynamoDB: {"N": "10"}."""
    return int(imagen.get(campo, {}).get("N", "0"))


def texto(imagen, campo):
    return imagen.get(campo, {}).get("S", "sin dato")


def lambda_handler(event, context):
    alertas = 0

    for registro in event.get("Records", []):
        if registro.get("eventName") not in ("INSERT", "MODIFY"):
            continue

        item = registro["dynamodb"].get("NewImage", {})
        stock = numero(item, "stock")
        minimo = numero(item, "minimo")

        if stock < minimo:
            sns.publish(
                TopicArn=TOPICO_FARMACIA,
                Subject="SanaVI - Alerta de stock bajo",
                Message=(
                    f"Stock bajo en {texto(item, 'hospital')}.\n"
                    f"Producto: {texto(item, 'nombre')} ({texto(item, 'id_item')})\n"
                    f"Stock actual: {stock} · Mínimo: {minimo}\n"
                    f"Se recomienda reponer."
                ),
            )
            alertas += 1
            print(f"Alerta enviada: {texto(item, 'id_item')} stock {stock} < {minimo}")

    return {"alertas_enviadas": alertas}
