-- ============================================================================
-- Trama - Datos base (seed) para Supabase
-- ----------------------------------------------------------------------------
-- Ejecutalo en el SQL Editor DESPUÉS de `inicial.sql` (y de `correccion_rls.sql`).
-- Carga los catálogos que la app necesita para funcionar: comisiones,
-- tipos de residuo y tachos.
--
-- Es idempotente: podés volver a ejecutarlo sin duplicar registros (usa IDs
-- fijos y `on conflict (id) do nothing`).
-- No incluye contraseñas ni datos personales.
-- ============================================================================

-- --------------------------------------------------------------------------
-- Comisiones
-- --------------------------------------------------------------------------
insert into comisiones (id, nombre, descripcion, activo) values
  ('c0000000-0000-4000-8000-000000000001', 'Organización',    'Coordina actividades, reuniones y el funcionamiento general.', true),
  ('c0000000-0000-4000-8000-000000000002', 'Concientización', 'Desarrolla campañas y materiales informativos.', true),
  ('c0000000-0000-4000-8000-000000000003', 'Mantenimiento',   'Controla los tachos, la señalización y su estado.', true),
  ('c0000000-0000-4000-8000-000000000004', 'Registro',        'Registra los residuos y los datos del proyecto.', true),
  ('c0000000-0000-4000-8000-000000000005', 'Vinculación',     'Coordina las entregas con la cooperativa externa.', true)
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- Tipos de residuo
-- --------------------------------------------------------------------------
insert into tipos_residuo (id, nombre, categoria, descripcion) values
  ('d0000000-0000-4000-8000-000000000001', 'Papel y cartón',   'reciclable',    'Hojas, cajas, cuadernos, envases de cartón.'),
  ('d0000000-0000-4000-8000-000000000002', 'Plásticos',        'reciclable',    'Botellas, envases, bolsas plásticas.'),
  ('d0000000-0000-4000-8000-000000000003', 'Vidrio',           'reciclable',    'Botellas y frascos de vidrio.'),
  ('d0000000-0000-4000-8000-000000000004', 'Metales',          'reciclable',    'Latas, envases metálicos.'),
  ('d0000000-0000-4000-8000-000000000005', 'Orgánico',         'compostable',   'Restos de comida, cáscaras de fruta.'),
  ('d0000000-0000-4000-8000-000000000006', 'Residuos comunes', 'no-reciclable', 'Materiales que no se pueden recuperar.')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- Tachos
-- --------------------------------------------------------------------------
insert into tachos (id, nombre, ubicacion, tipo_residuo, activo) values
  ('e0000000-0000-4000-8000-000000000001', 'Tacho Patio - Papel y cartón',    'Patio central',      'd0000000-0000-4000-8000-000000000001', true),
  ('e0000000-0000-4000-8000-000000000002', 'Tacho Pasillo - Plásticos',       'Pasillo planta baja','d0000000-0000-4000-8000-000000000002', true),
  ('e0000000-0000-4000-8000-000000000003', 'Tacho Kiosco - Residuos comunes', 'Cerca del kiosco',   'd0000000-0000-4000-8000-000000000006', true),
  ('e0000000-0000-4000-8000-000000000004', 'Tacho Taller - Metales',          'Taller escolar',     'd0000000-0000-4000-8000-000000000004', true)
on conflict (id) do nothing;

-- ============================================================================
-- Fin del script
-- ============================================================================
