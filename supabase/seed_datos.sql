-- ============================================================================
-- Trama - Carga completa de los datos de prueba (equivalente a datosPrueba.js)
-- ----------------------------------------------------------------------------
-- SOLO PARA DESARROLLO / DEMOSTRACIÓN. NO ejecutar en producción.
--
-- Ejecutalo en el SQL Editor DESPUÉS de:
--   1) inicial.sql
--   2) correccion_rls.sql
--   3) seed.sql  (comisiones, tipos de residuo y tachos)
--
-- Crea usuarios de Auth de prueba con la contraseña: trama1234
-- Es idempotente: podés volver a ejecutarlo sin duplicar registros.
-- ============================================================================

-- --------------------------------------------------------------------------
-- 1. Usuarios de Auth + perfiles (equivalente a PERFILES en datosPrueba.js)
--    IDs fijos para poder referenciarlos desde el resto de las tablas.
-- --------------------------------------------------------------------------
do $$
declare
  u record;
begin
  for u in
    select * from (values
      ('a0000000-0000-4000-8000-000000000001'::uuid, 'admin@trama.edu',        'Administrador Sistema',  'administrador'),
      ('a0000000-0000-4000-8000-000000000002'::uuid, 'registro@trama.edu',     'Integrante Registro',    'integrante'),
      ('a0000000-0000-4000-8000-000000000003'::uuid, 'mantenimiento@trama.edu','Integrante Mantenimiento','integrante'),
      ('a0000000-0000-4000-8000-000000000004'::uuid, 'organizacion@trama.edu', 'Integrante Organización', 'integrante'),
      ('a0000000-0000-4000-8000-000000000005'::uuid, 'comunidad@trama.edu',    'Comunidad Educativa',    'comunidad')
    ) as x(id, email, nombre, rol)
  loop
    -- auth.users no tiene constraint único sobre email (Supabase indexa
    -- lower(email)), así que se comprueba la existencia antes de insertar.
    if not exists (select 1 from auth.users where lower(email) = lower(u.email)) then
      insert into auth.users (
        instance_id, id, aud, role, email,
        encrypted_password, email_confirmed_at, created_at, updated_at
      )
      values (
        '00000000-0000-0000-0000-000000000000',
        u.id, 'authenticated', 'authenticated', u.email,
        crypt('trama1234', gen_salt('bf')), now(), now(), now()
      );
    end if;

    insert into perfiles (id, email, nombre, rol, comision, activo)
    select id, email, u.nombre, u.rol, null, true
    from auth.users where lower(email) = lower(u.email)
    on conflict (id) do nothing;
  end loop;
end $$;

-- El admin real creado antes (admin@gmail.com) ya tiene un UUID aleatorio;
-- lo tomamos de Auth en vez de asumir uno fijo.
insert into perfiles (id, email, nombre, rol, activo)
select id, email, 'Administrador', 'administrador', true
from auth.users where lower(email) = lower('admin@gmail.com')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 2. Registros de residuo (REGISTROS_RESIDUO)
-- --------------------------------------------------------------------------
insert into registros_residuo
  (id, tipo_residuo, cantidad_kg, lugar, fecha, registrado_por, estado, motivo_cancelacion, cancelado_en, creado_en)
values
  ('b0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', 12.5, 'Patio central',       current_date - 5,  'a0000000-0000-4000-8000-000000000002', 'activo',    null, null, now() - interval '5 days'),
  ('b0000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000002',  8.0, 'Pasillo planta baja', current_date - 4,  'a0000000-0000-4000-8000-000000000002', 'activo',    null, null, now() - interval '4 days'),
  ('b0000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000006',  5.5, 'Cerca del kiosco',    current_date - 3,  'a0000000-0000-4000-8000-000000000002', 'activo',    null, null, now() - interval '3 days'),
  ('b0000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000001',  6.2, 'Patio central',       current_date - 2,  'a0000000-0000-4000-8000-000000000002', 'activo',    null, null, now() - interval '2 days'),
  ('b0000000-0000-4000-8000-000000000005', 'd0000000-0000-4000-8000-000000000004',  3.0, 'Taller escolar',      current_date - 1,  'a0000000-0000-4000-8000-000000000002', 'activo',    null, null, now() - interval '1 day'),
  ('b0000000-0000-4000-8000-000000000006', 'd0000000-0000-4000-8000-000000000002',  7.5, 'Pasillo planta baja', current_date,      'a0000000-0000-4000-8000-000000000002', 'activo',    null, null, now()),
  ('b0000000-0000-4000-8000-000000000007', 'd0000000-0000-4000-8000-000000000001',  4.0, 'Patio central',       current_date - 10, 'a0000000-0000-4000-8000-000000000002', 'cancelado', 'Registro duplicado por error de captura', now() - interval '8 days', now() - interval '10 days'),
  ('b0000000-0000-4000-8000-000000000008', 'd0000000-0000-4000-8000-000000000005',  2.5, 'Comedor',             current_date - 6,  'a0000000-0000-4000-8000-000000000002', 'activo',    null, null, now() - interval '6 days'),
  -- Historial simulado de meses anteriores
  ('b0000000-0000-4000-8000-000000000009', 'd0000000-0000-4000-8000-000000000001',  9.0, 'Patio central',       (date_trunc('month', current_date) - interval '2 months')::date + 2,  'a0000000-0000-4000-8000-000000000002', 'activo', null, null, now() - interval '70 days'),
  ('b0000000-0000-4000-8000-000000000010', 'd0000000-0000-4000-8000-000000000002',  6.5, 'Pasillo planta baja', (date_trunc('month', current_date) - interval '2 months')::date + 10, 'a0000000-0000-4000-8000-000000000002', 'activo', null, null, now() - interval '62 days'),
  ('b0000000-0000-4000-8000-000000000011', 'd0000000-0000-4000-8000-000000000004',  2.0, 'Taller escolar',      (date_trunc('month', current_date) - interval '2 months')::date + 17, 'a0000000-0000-4000-8000-000000000002', 'activo', null, null, now() - interval '55 days'),
  ('b0000000-0000-4000-8000-000000000012', 'd0000000-0000-4000-8000-000000000001', 11.0, 'Patio central',       (date_trunc('month', current_date) - interval '1 month')::date + 4,  'a0000000-0000-4000-8000-000000000002', 'activo', null, null, now() - interval '33 days'),
  ('b0000000-0000-4000-8000-000000000013', 'd0000000-0000-4000-8000-000000000002',  9.5, 'Pasillo planta baja', (date_trunc('month', current_date) - interval '1 month')::date + 11, 'a0000000-0000-4000-8000-000000000002', 'activo', null, null, now() - interval '26 days'),
  ('b0000000-0000-4000-8000-000000000014', 'd0000000-0000-4000-8000-000000000003',  4.0, 'Kiosco',              (date_trunc('month', current_date) - interval '1 month')::date + 15, 'a0000000-0000-4000-8000-000000000002', 'activo', null, null, now() - interval '22 days'),
  ('b0000000-0000-4000-8000-000000000015', 'd0000000-0000-4000-8000-000000000005',  3.5, 'Comedor',             (date_trunc('month', current_date) - interval '1 month')::date + 19, 'a0000000-0000-4000-8000-000000000002', 'activo', null, null, now() - interval '18 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 3. Tareas (TAREAS)
-- --------------------------------------------------------------------------
insert into tareas
  (id, titulo, descripcion, comision, responsable, fecha, estado, motivo_cancelacion, cancelado_en, creado_en)
values
  ('f0000000-0000-4000-8000-000000000001', 'Revisar estado de tachos del patio',      'Verificar que los tachos estén en su lugar y con carteles visibles.', 'c0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000003', current_date + 2,  'pendiente',  null, null, now() - interval '3 days'),
  ('f0000000-0000-4000-8000-000000000002', 'Registro semanal de residuos',            'Cargar las cantidades recolectadas durante la semana.',              'c0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000002', current_date + 5,  'pendiente',  null, null, now() - interval '5 days'),
  ('f0000000-0000-4000-8000-000000000003', 'Campaña de concientización en cursos',    'Explicar el funcionamiento de los tachos en 3 cursos.',                'c0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000002', current_date - 1,  'completada', null, null, now() - interval '10 days'),
  ('f0000000-0000-4000-8000-000000000004', 'Coordinar entrega a cooperativa externa', 'Acordar día de retiro de materiales acumulados.',                    'c0000000-0000-4000-8000-000000000005', 'a0000000-0000-4000-8000-000000000004', current_date + 10, 'pendiente',  null, null, now() - interval '2 days'),
  ('f0000000-0000-4000-8000-000000000005', 'Reparar cartel del tacho de plásticos',   'El cartel está roto; reimprimir y colocar.',                         'c0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000003', current_date - 8,  'cancelada',  'Se resolvió con cartel de repuesto', now() - interval '12 days', now() - interval '15 days'),
  -- Historial simulado de meses anteriores
  ('f0000000-0000-4000-8000-000000000006', 'Pesaje de residuos',                'Control mensual de materiales recuperados.', 'c0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000002', (date_trunc('month', current_date) - interval '2 months')::date + 27, 'completada', null, null, now() - interval '75 days'),
  ('f0000000-0000-4000-8000-000000000007', 'Recorrida de tachos del patio',     'Verificación quincenal de ubicación y cartelería.', 'c0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000003', (date_trunc('month', current_date) - interval '2 months')::date + 20, 'completada', null, null, now() - interval '70 days'),
  ('f0000000-0000-4000-8000-000000000008', 'Registro mensual',                  'Consolidar los pesajes y registros del mes.', 'c0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000002', (date_trunc('month', current_date) - interval '2 months')::date + 13, 'completada', null, null, now() - interval '68 days'),
  ('f0000000-0000-4000-8000-000000000009', 'Pesaje de residuos del mes',        'Control mensual de materiales recuperados.', 'c0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000002', (date_trunc('month', current_date) - interval '1 month')::date + 24,  'completada', null, null, now() - interval '35 days'),
  ('f0000000-0000-4000-8000-000000000010', 'Mantenimiento de tachos de pasillos','Ajuste de ubicación y carteles de pasillos.', 'c0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000003', (date_trunc('month', current_date) - interval '1 month')::date + 17,  'completada', null, null, now() - interval '30 days'),
  ('f0000000-0000-4000-8000-000000000011', 'Charla de concientización',         'Explicación del sistema de separación.',      'c0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000004', (date_trunc('month', current_date) - interval '1 month')::date + 8,   'pendiente',  null, null, now() - interval '25 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 4. Campañas (CAMPANIAS)
-- --------------------------------------------------------------------------
insert into "campañas" (id, titulo, descripcion, fecha_inicio, fecha_fin, estado, publicado_por, creado_en)
values
  ('10000000-0000-4000-8000-000000000001', 'Separa bien tu residuo',     'Campaña informativa sobre qué va en cada tacho.',                 current_date - 15, current_date + 15, 'activa',    'a0000000-0000-4000-8000-000000000004', now() - interval '20 days'),
  ('10000000-0000-4000-8000-000000000002', 'Menos residuos mezclados',   'Concientización sobre la reducción de residuos comunes.',        current_date + 1,  current_date + 20, 'programada','a0000000-0000-4000-8000-000000000004', now() - interval '5 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 5. Reuniones (REUNIONES)
-- --------------------------------------------------------------------------
insert into reuniones (id, fecha, temas, asistentes, creado_en)
values
  ('20000000-0000-4000-8000-000000000001', current_date - 20, 'Organización de comisiones y cronograma mensual.', '4 integrantes', now() - interval '21 days'),
  ('20000000-0000-4000-8000-000000000002', current_date - 10, 'Revisión de registros de residuos y primeros KPI.', '5 integrantes', now() - interval '11 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 6. Acuerdos (ACUERDOS)
-- Nota: en el mock `responsable` era una comisión; acá se guarda un perfil
-- (FK a perfiles), así que se usa el integrante de Organización.
-- --------------------------------------------------------------------------
insert into acuerdos (id, reunion, tema, decision, responsable, fecha_prevista, creado_en)
values
  ('30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 'Días de retiro de materiales', 'Los martes y viernes por la mañana.',          'a0000000-0000-4000-8000-000000000004', current_date + 8,  now() - interval '20 days'),
  ('30000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002', 'Señalización de tachos',       'Reforzar carteles con ejemplos de residuos.', 'a0000000-0000-4000-8000-000000000004', current_date + 12, now() - interval '10 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 7. Entregas (ENTREGAS)
-- --------------------------------------------------------------------------
insert into entregas (id, fecha, materiales, peso_total_kg, recibido_por, estado, creado_en)
values
  ('40000000-0000-4000-8000-000000000001', current_date - 7,  'Papel y cartón, plásticos', 22.0, 'Cooperativa externa - Reciclado Norte', 'completada', now() - interval '8 days'),
  ('40000000-0000-4000-8000-000000000002', current_date + 12, 'Metales',                    null, 'Pendiente de confirmar',             'programada', now() - interval '2 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 8. Problemas de tacho (PROBLEMAS_TACHO)
-- --------------------------------------------------------------------------
insert into problemas_tacho (id, tacho, tipo, descripcion, reportado_por, fecha, estado, resuelto_en, creado_en)
values
  ('50000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000002', 'lleno', 'El tacho de plásticos está lleno y debe vaciarse.',        'a0000000-0000-4000-8000-000000000003', current_date - 3,  'abierto', null,                       now() - interval '3 days'),
  ('50000000-0000-4000-8000-000000000002', 'e0000000-0000-4000-8000-000000000003', 'roto',  'La tapa del tacho de residuos comunes está rota.',      'a0000000-0000-4000-8000-000000000003', current_date - 12, 'cerrado', now() - interval '10 days', now() - interval '13 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 9. Actividades (ACTIVIDADES)
-- --------------------------------------------------------------------------
insert into actividades (id, titulo, tipo, fecha, participantes, creado_por, creado_en)
values
  ('60000000-0000-4000-8000-000000000001', 'Taller de separación en 5°A',                 'concientizacion', current_date - 12, 25, 'a0000000-0000-4000-8000-000000000004', now() - interval '14 days'),
  ('60000000-0000-4000-8000-000000000002', 'Recolección semanal del patio',               'recoleccion',     current_date - 5,   4, 'a0000000-0000-4000-8000-000000000002', now() - interval '7 days'),
  ('60000000-0000-4000-8000-000000000003', 'Taller de separación en 4A',                  'concientizacion', (date_trunc('month', current_date) - interval '2 months')::date + 18, 22, 'a0000000-0000-4000-8000-000000000004', now() - interval '66 days'),
  ('60000000-0000-4000-8000-000000000004', 'Jornada de recuperación',                     'recoleccion',     (date_trunc('month', current_date) - interval '1 month')::date + 14,  12, 'a0000000-0000-4000-8000-000000000002', now() - interval '30 days')
on conflict (id) do nothing;

-- ============================================================================
-- Fin del script
-- ============================================================================
