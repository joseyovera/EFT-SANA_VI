"""
Función 1 - Notificar cita (punto 2.4 de la propuesta)

Se activa sola cuando se crea o cambia una cita en DynamoDB (DynamoDB Streams)
y avisa al paciente por Amazon SNS (correo o SMS).
"""
import json
import os

import boto3

sns = boto3.client("sns")
TOPICO_PACIENTES = os.environ["TOPICO_PACIENTES"]


def leer(imagen, campo):
    """DynamoDB entrega cada dato como {"S": "texto"} o {"N": "número"}."""
    valor = imagen.get(campo, {})
    return valor.get("S") or valor.get("N") or "sin dato"


def lambda_handler(event, context):
    enviados = 0

    for registro in event.get("Records", []):
        tipo = registro.get("eventName")  # INSERT (nueva) o MODIFY (cambio)
        if tipo not in ("INSERT", "MODIFY"):
            continue

        cita = registro["dynamodb"].get("NewImage", {})
        accion = "agendada" if tipo == "INSERT" else "actualizada"

        mensaje = (
            f"Hola {leer(cita, 'paciente')}, tu cita fue {accion}.\n"
            f"Especialidad: {leer(cita, 'especialidad')}\n"
            f"Fecha: {leer(cita, 'fecha')} a las {leer(cita, 'hora')}\n"
            f"Estado: {leer(cita, 'estado')}\n"
            f"Código de cita: {leer(cita, 'id_cita')}"
        )

        sns.publish(
            TopicArn=TOPICO_PACIENTES,
            Subject=f"SanaVI - Cita {accion}",
            Message=mensaje,
        )
        enviados += 1
        print(f"Aviso enviado: cita {leer(cita, 'id_cita')} {accion}")

    return {"avisos_enviados": enviados}
