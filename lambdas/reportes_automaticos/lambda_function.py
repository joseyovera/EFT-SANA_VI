"""
Función 5 - Reportes automáticos (punto 2.4 de la propuesta)

Se activa a fin de mes (Amazon EventBridge), cuenta las citas y el
inventario del mes y guarda el reporte en Amazon S3.
"""
import json
import os
from datetime import datetime, timedelta, timezone

import boto3

dynamodb = boto3.resource("dynamodb")
s3 = boto3.client("s3")

TABLA_CITAS = dynamodb.Table(os.environ["TABLA_CITAS"])
TABLA_INVENTARIO = dynamodb.Table(os.environ["TABLA_INVENTARIO"])
BUCKET_REPORTES = os.environ["BUCKET_REPORTES"]

ZONA_CHILE = timezone(timedelta(hours=-3))


def lambda_handler(event, context):
    ahora = datetime.now(ZONA_CHILE)
    mes = ahora.strftime("%Y-%m")

    citas = TABLA_CITAS.scan().get("Items", [])
    inventario = TABLA_INVENTARIO.scan().get("Items", [])

    citas_del_mes = [c for c in citas if str(c.get("fecha", "")).startswith(mes)]
    stock_bajo = [i for i in inventario if int(i.get("stock", 0)) < int(i.get("minimo", 0))]

    reporte = {
        "mes": mes,
        "generado": ahora.isoformat(),
        "citas_del_mes": len(citas_del_mes),
        "citas_canceladas": sum(1 for c in citas_del_mes if c.get("estado") == "cancelada"),
        "productos_en_inventario": len(inventario),
        "productos_con_stock_bajo": len(stock_bajo),
    }

    clave = f"reportes/reporte-{mes}.json"
    s3.put_object(
        Bucket=BUCKET_REPORTES,
        Key=clave,
        Body=json.dumps(reporte, ensure_ascii=False, indent=2),
        ContentType="application/json",
    )

    print(f"Reporte guardado en s3://{BUCKET_REPORTES}/{clave}")
    return reporte
