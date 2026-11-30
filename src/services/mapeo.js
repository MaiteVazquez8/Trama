/* --------------------------------------------------------------------------
   Trama - Traducción de nombres de campos entre Supabase y la app
   --------------------------------------------------------------------------
   Supabase devuelve columnas en snake_case (cantidad_kg, tipo_residuo...),
   mientras que la app y los datos de prueba usan camelCase (cantidadKg,
   tipoResiduo...). Este módulo normaliza LAS DOS DIRECCIONES en un único
   lugar, para que las vistas no tengan que conocer el esquema de la BD.
-------------------------------------------------------------------------- */

const A_CAMEL = {
  tipo_residuo: 'tipoResiduo',
  cantidad_kg: 'cantidadKg',
  registrado_por: 'registradoPor',
  motivo_cancelacion: 'motivoCancelacion',
  cancelado_en: 'canceladoEn',
  creado_en: 'creadoEn',
  actualizado_en: 'actualizadoEn',
  fecha_inicio: 'fechaInicio',
  fecha_fin: 'fechaFin',
  publicado_por: 'publicadoPor',
  fecha_prevista: 'fechaPrevista',
  peso_total_kg: 'pesoTotalKg',
  recibido_por: 'recibidoPor',
  reportado_por: 'reportadoPor',
  resuelto_en: 'resueltoEn',
  creado_por: 'creadoPor',
}

const A_SNAKE = Object.fromEntries(
  Object.entries(A_CAMEL).map(([snake, camel]) => [camel, snake])
)

function convertir(valor, mapa) {
  if (Array.isArray(valor)) return valor.map((item) => convertir(item, mapa))
  if (valor && typeof valor === 'object' && !(valor instanceof Date)) {
    const resultado = {}
    for (const [clave, contenido] of Object.entries(valor)) {
      resultado[mapa[clave] || clave] = convertir(contenido, mapa)
    }
    return resultado
  }
  return valor
}

/** snake_case (Supabase) -> camelCase (app) */
export function normalizar(dato) {
  return convertir(dato, A_CAMEL)
}

/** camelCase (app) -> snake_case (Supabase) */
export function aSupabase(dato) {
  return convertir(dato, A_SNAKE)
}
