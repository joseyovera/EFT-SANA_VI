"""
Función 2 - Recordatorio de citas (punto 2.4 de la propuesta)

Se activa todos los días a las 8:00 (Amazon EventBridge),
busca las citas del día siguiente y le recuerda a cada paciente por SNS.
"""
import os
from datetime import datetime, timedelta, timezone

import boto3
from boto3.dynamodb.conditions import Attr

dynamodb = boto3.resource("dynamodb")
sns = boto3.client("sns")

TABLA_CITAS = dynamodb.Table(os.environ["TABLA_CITAS"])
TOPICO_PACIENTES = os.environ["TOPICO_PACIENTES"]

# Chile continental en verano: UTC-3
ZONA_CHILE = timezone(timedelta(hours=-3))


def lambda_handler(event, context):
    manana = (datetime.now(ZONA_CHILE) + timedelta(days=1)).strftime("%Y-%m-%d")

    # Busca las citas de mañana que no estén canceladas
    respuesta = TABLA_CITAS.scan(
        FilterExpression=Attr("fecha").eq(manana) & Attr("estado").ne("cancelada")
    )
    citas = respuesta.get("Items", [])

    for cita in citas:
        sns.publish(
            TopicArn=TOPICO_PACIENTES,
            Subject="SanaVI - Recordatorio de tu cita de mañana",
            Message=(
                f"Hola {cita.get('paciente', '')}, te recordamos tu cita de mañana.\n"
                f"Especialidad: {cita.get('especialidad', '')}\n"
                f"Fecha: {cita.get('fecha', '')} a las {cita.get('hora', '')}"
            ),
        )

    print(f"Recordatorios enviados para el {manana}: {len(citas)}")
    return {"fecha": manana, "recordatorios_enviados": len(citas)}
